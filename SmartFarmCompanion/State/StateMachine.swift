import Foundation

final class StateMachine {
    private(set) var currentState: AppStateMain = .idle
    private var isTransitioning = false
    
    // private let validTransitions: [AppStateMain: [AppEvent: AppStateMain]] = [:]
    
    func transition(on event: AppEvent, context: TransitionContext) -> AppStateMain? {
        guard !isTransitioning else {
            return nil
        }
        
        isTransitioning = true
        defer { isTransitioning = false }
        
        let newState = computeNextState(from: currentState, on: event, context: context)
        
        guard let nextState = newState else {
            return nil
        }
        
        currentState = nextState
        return nextState
    }
    
    private func computeNextState(
        from state: AppStateMain,
        on event: AppEvent,
        context: TransitionContext
    ) -> AppStateMain? {
        switch (state, event) {
        // From idle
        case (.idle, .initialize):
            return .loading(AppStateMain.LoadingContext(
                tracking: [:],
                navigation: [:],
                hasStoredEndpoint: false
            ))
//            if let endpoint = context.storedEndpoint, !endpoint.isEmpty {
//                return .ready(AppStateMain.ReadyContext(
//                    endpoint: endpoint,
//                    permissionGranted: context.permission.isGranted
//                ))
//            } else {
//                return .loading(AppStateMain.LoadingContext(
//                    tracking: [:],
//                    navigation: [:],
//                    hasStoredEndpoint: false
//                ))
//            }
            
        // From loading
        case (.loading(let ctx), .trackingReceived(let data)):
            let converted = data.mapValues { "\($0)" }
            return .validating(AppStateMain.ValidationContext(
                tracking: converted
            ))
            
        case (.loading(let ctx), .navigationReceived(let data)):
            let converted = data.mapValues { "\($0)" }
            return .loading(AppStateMain.LoadingContext(
                tracking: ctx.tracking,
                navigation: converted,
                hasStoredEndpoint: ctx.hasStoredEndpoint
            ))
            
        case (.loading, .timeout):
            return .failed(AppStateMain.FailureContext(reason: "Timeout"))
            
        // From validating
        case (.validating(let ctx), .validationSucceeded):
            let isOrganic = ctx.tracking["af_status"] == "Organic"
            if isOrganic && context.isFirstLaunch {
                return .fetchingAttribution(AppStateMain.AttributionContext(
                    deviceID: context.deviceID,
                    navigation: [:]
                ))
            } else {
                return .fetchingEndpoint(AppStateMain.EndpointContext(
                    tracking: ctx.tracking
                ))
            }
            
        case (.validating, .validationFailed):
            return .failed(AppStateMain.FailureContext(reason: "Validation failed"))
            
        // From fetchingAttribution
        case (.fetchingAttribution(let ctx), .attributionFetched(let data)):
            let converted = data.mapValues { "\($0)" }
            return .fetchingEndpoint(AppStateMain.EndpointContext(
                tracking: converted
            ))
            
        case (.fetchingAttribution, .attributionFailed):
            return .failed(AppStateMain.FailureContext(reason: "Attribution failed"))
            
        // From fetchingEndpoint
        case (.fetchingEndpoint, .endpointFetched(let url)):
            return .awaitingPermission(AppStateMain.PermissionContext(
                endpoint: url,
                canAskPermission: context.permission.canAsk
            ))
            
        case (.fetchingEndpoint, .endpointFailed):
            return .failed(AppStateMain.FailureContext(reason: "Endpoint failed"))
            
        // From awaitingPermission
        case (.awaitingPermission(let ctx), .permissionGranted):
            return .ready(AppStateMain.ReadyContext(
                endpoint: ctx.endpoint,
                permissionGranted: true
            ))
            
        case (.awaitingPermission(let ctx), .permissionDenied):
            return .ready(AppStateMain.ReadyContext(
                endpoint: ctx.endpoint,
                permissionGranted: false
            ))
            
        case (.awaitingPermission(let ctx), .permissionDeferred):
            return .ready(AppStateMain.ReadyContext(
                endpoint: ctx.endpoint,
                permissionGranted: false
            ))
            
        // Network events (from any state)
        case (_, .networkDisconnected):
            return .offline
            
        case (.offline, .networkConnected):
            return .loading(AppStateMain.LoadingContext(
                tracking: [:],
                navigation: [:],
                hasStoredEndpoint: false
            ))
            
        default:
            return nil
        }
    }
}

// MARK: - Transition Context

struct TransitionContext {
    var storedEndpoint: String?
    var permission: PermissionState
    var isFirstLaunch: Bool
    var deviceID: String
}
