import Foundation
import Combine
import AppsFlyerLib

@MainActor
final class SmartFarmApplication: ObservableObject {
    
    @Published var showPermissionPrompt = false
    @Published var showOfflineView = false
    @Published var navigateToMain = false
    @Published var navigateToWeb = false
    
    private let stateMachine = StateMachine()
    private let storage: StorageService
    private let validation: ValidationService
    private let network: NetworkService
    private let notification: NotificationService
    
    private var permission: PermissionState = .initial
    private var isFirstLaunch = true
    private var timeoutTask: Task<Void, Never>?
    
    init(
        storage: StorageService,
        validation: ValidationService,
        network: NetworkService,
        notification: NotificationService
    ) {
        self.storage = storage
        self.validation = validation
        self.network = network
        self.notification = notification
    }
    
    // MARK: - Public API
    
    func initialize() {
        let stored = storage.loadState()
        permission = stored.permission
        isFirstLaunch = stored.isFirstLaunch
        
        let context = TransitionContext(
            storedEndpoint: stored.endpoint,
            permission: permission,
            isFirstLaunch: isFirstLaunch,
            deviceID: AppsFlyerLib.shared().getAppsFlyerUID()
        )
        
        if let newState = stateMachine.transition(on: .initialize, context: context) {
            handleStateChange(newState)
        }
        
        // Schedule timeout only if not ready
        if case .ready = stateMachine.currentState {
            // Already ready, no timeout needed
        } else {
            scheduleTimeout()
        }
    }
    
    func handleTracking(_ data: [String: Any]) {
        storage.saveTracking(data.mapValues { "\($0)" })
        
        let context = makeContext()
        if let newState = stateMachine.transition(on: .trackingReceived(data), context: context) {
            handleStateChange(newState)
        }
    }
    
    func handleNavigation(_ data: [String: Any]) {
        storage.saveNavigation(data.mapValues { "\($0)" })
        
        let context = makeContext()
        if let newState = stateMachine.transition(on: .navigationReceived(data), context: context) {
            handleStateChange(newState)
        }
    }
    
    func requestPermission() {
        notification.requestPermission { [weak self] granted in
            Task { @MainActor in
                guard let self = self else { return }
                
                if granted {
                    self.permission = PermissionState(isGranted: true, isDenied: false, lastAsked: Date())
                    self.notification.registerForPush()
                } else {
                    self.permission = PermissionState(isGranted: false, isDenied: true, lastAsked: Date())
                }
                
                self.storage.savePermissions(self.permission)
                
                let context = self.makeContext()
                let event: AppEvent = granted ? .permissionGranted : .permissionDenied
                if let newState = self.stateMachine.transition(on: event, context: context) {
                    self.handleStateChange(newState)
                }
            }
        }
    }
    
    func deferPermission() {
        permission = PermissionState(isGranted: false, isDenied: false, lastAsked: Date())
        storage.savePermissions(permission)
        
        let context = makeContext()
        if let newState = stateMachine.transition(on: .permissionDeferred, context: context) {
            handleStateChange(newState)
        }
    }
    
    func networkStatusChanged(_ isConnected: Bool) {
        let context = makeContext()
        let event: AppEvent = isConnected ? .networkConnected : .networkDisconnected
        if let newState = stateMachine.transition(on: event, context: context) {
            handleStateChange(newState)
        }
    }
    
    // MARK: - State Change Handler
    
    private func handleStateChange(_ state: AppStateMain) {
        switch state {
        case .idle:
            break
            
        case .loading:
            break
            
        case .validating(let ctx):
            Task {
                await performValidation()
            }
            
        case .fetchingAttribution(let ctx):
            Task {
                await fetchAttribution(deviceID: ctx.deviceID, navigation: ctx.navigation)
            }
            
        case .fetchingEndpoint(let ctx):
            Task {
                await fetchEndpoint(tracking: ctx.tracking)
            }
            
        case .awaitingPermission(let ctx):
            storage.saveEndpoint(ctx.endpoint)
            storage.saveMode("Active")
            storage.markLaunched()
            timeoutTask?.cancel()
            
            if ctx.canAskPermission {
                showPermissionPrompt = true
            } else {
                navigateToWeb = true
            }
            
        case .ready(let ctx):
            showPermissionPrompt = false
            navigateToWeb = true
            
        case .failed:
            timeoutTask?.cancel()
            navigateToMain = true
            
        case .offline:
            showOfflineView = true
        }
    }
    
    // MARK: - Side Effects
    
    private func scheduleTimeout() {
        timeoutTask = Task {
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            await MainActor.run {
                let context = self.makeContext()
                if let newState = self.stateMachine.transition(on: .timeout, context: context) {
                    self.handleStateChange(newState)
                }
            }
        }
    }
    
    private func performValidation() async {
        do {
            let isValid = try await validation.validate()
            let context = makeContext()
            let event: AppEvent = isValid ? .validationSucceeded : .validationFailed
            if let newState = stateMachine.transition(on: event, context: context) {
                handleStateChange(newState)
            }
        } catch {
            let context = makeContext()
            if let newState = stateMachine.transition(on: .validationFailed, context: context) {
                handleStateChange(newState)
            }
        }
    }
    
    private func fetchAttribution(deviceID: String, navigation: [String: String]) async {
        // 5 second delay for organic
        try? await Task.sleep(nanoseconds: 5_000_000_000)
        
        do {
            var fetched = try await network.fetchAttribution(deviceID: deviceID)
            
            // Merge navigation
            for (key, value) in navigation {
                if fetched[key] == nil {
                    fetched[key] = value
                }
            }
            
            storage.saveTracking(fetched.mapValues { "\($0)" })
            
            let context = makeContext()
            if let newState = stateMachine.transition(on: .attributionFetched(fetched), context: context) {
                handleStateChange(newState)
            }
        } catch {
            let context = makeContext()
            if let newState = stateMachine.transition(on: .attributionFailed, context: context) {
                handleStateChange(newState)
            }
        }
    }
    
    private func fetchEndpoint(tracking: [String: String]) async {
        // Check temp_url shortcut
        if let temp = UserDefaults.standard.string(forKey: "temp_url"), !temp.isEmpty {
            let context = makeContext()
            if let newState = stateMachine.transition(on: .endpointFetched(temp), context: context) {
                handleStateChange(newState)
            }
            return
        }
        
        do {
            let trackingDict = tracking.mapValues { $0 as Any }
            let endpoint = try await network.fetchEndpoint(tracking: trackingDict)
            
            let context = makeContext()
            if let newState = stateMachine.transition(on: .endpointFetched(endpoint), context: context) {
                handleStateChange(newState)
            }
        } catch {
            let context = makeContext()
            if let newState = stateMachine.transition(on: .endpointFailed, context: context) {
                handleStateChange(newState)
            }
        }
    }
    
    private func makeContext() -> TransitionContext {
        TransitionContext(
            storedEndpoint: nil,
            permission: permission,
            isFirstLaunch: isFirstLaunch,
            deviceID: AppsFlyerLib.shared().getAppsFlyerUID()
        )
    }
}
