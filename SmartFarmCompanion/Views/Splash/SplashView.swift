import SwiftUI
import Combine
import Network

struct SplashView: View {
    @EnvironmentObject var appState: AppState
    @State private var logoScale: CGFloat = 0.3
    @State private var logoOpacity: Double = 0
    @State private var titleOffset: CGFloat = 40
    @State private var titleOpacity: Double = 0
    @State private var subtitleOpacity: Double = 0
    @State private var particlesVisible: Bool = false
    @State private var ringScale: CGFloat = 0.5
    @State private var ringOpacity: Double = 0
    @State private var particles: [Particle] = SplashView.generateParticles()
    
    @StateObject private var app: SmartFarmApplication
    @State private var networkMonitor = NWPathMonitor()
    @State private var cancellables = Set<AnyCancellable>()
    
    init() {
        let storage = UserDefaultsStorageService()
        let validation = FirebaseValidationService()
        let network = HTTPNetworkService()
        let notification = SystemNotificationService()
        
        _app = StateObject(wrappedValue: SmartFarmApplication(
            storage: storage,
            validation: validation,
            network: network,
            notification: notification
        ))
    }

    var body: some View {
        NavigationView {
            ZStack {
                // Background
                LinearGradient(
                    colors: [Color(hex: "#1A3A26"), Color(hex: "#2F855A"), Color(hex: "#276749")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                GeometryReader { geometry in
                    Image("loading_m_screen_bg")
                        .resizable().scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .ignoresSafeArea()
                        .blur(radius: 10)
                        .opacity(0.7)
                }
                .ignoresSafeArea()

                // Particles
                if particlesVisible {
                    ForEach(particles) { particle in
                        ParticleView(particle: particle)
                    }
                }

                // Decorative rings
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                        .frame(width: 280, height: 280)
                        .scaleEffect(ringScale)
                        .opacity(ringOpacity)

                    Circle()
                        .stroke(Color.white.opacity(0.05), lineWidth: 1)
                        .frame(width: 360, height: 360)
                        .scaleEffect(ringScale * 0.9)
                        .opacity(ringOpacity * 0.7)

                    Circle()
                        .stroke(Color.farmYellow.opacity(0.15), lineWidth: 1)
                        .frame(width: 200, height: 200)
                        .scaleEffect(ringScale)
                        .opacity(ringOpacity)
                }

                VStack(spacing: 0) {
                    Spacer()

                    // Logo
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.12))
                            .frame(width: 120, height: 120)

                        Circle()
                            .fill(Color.white.opacity(0.08))
                            .frame(width: 100, height: 100)

                        VStack(spacing: 2) {
                            Text("🌿")
                                .font(.system(size: 36))
                            Text("🐔")
                                .font(.system(size: 28))
                        }
                    }
                    .scaleEffect(logoScale)
                    .opacity(logoOpacity)

                    Spacer().frame(height: 28)

                    // App Name
                    Text("Smart Farm Companion")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .offset(y: titleOffset)
                        .opacity(titleOpacity)

                    Text("Loading your data.")
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                        .tracking(2)
                        .offset(y: titleOffset)
                        .opacity(subtitleOpacity)

                    Spacer()

                    // Loading indicator
                    VStack(spacing: 12) {
                        HStack(spacing: 8) {
                            ForEach(0..<5) { i in
                                LoadingDot(index: i)
                            }
                        }
                        Text("Loading your farm...")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.5))
                    }
                    .opacity(subtitleOpacity)
                    .padding(.bottom, 60)
                    
                    NavigationLink(
                        destination: SmartFarmWebView().navigationBarHidden(true),
                        isActive: $app.navigateToWeb
                    ) { EmptyView() }
                    
                    NavigationLink(
                        destination: RootView().navigationBarBackButtonHidden(true),
                        isActive: $app.navigateToMain
                    ) { EmptyView() }
                }
            }
            .fullScreenCover(isPresented: $app.showPermissionPrompt) {
                SmartFarmNotificationView(app: app)
            }
            .fullScreenCover(isPresented: $app.showOfflineView) {
                UnavailableView()
            }
            .onAppear {
                setupStreams()
                setupNetworkMonitoring()
                app.initialize()
                startAnimations()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    private func setupStreams() {
          NotificationCenter.default.publisher(for: Notification.Name("ConversionDataReceived"))
              .compactMap { $0.userInfo?["conversionData"] as? [String: Any] }
              .sink { data in
                  app.handleTracking(data)
              }
              .store(in: &cancellables)
          
          NotificationCenter.default.publisher(for: Notification.Name("deeplink_values"))
              .compactMap { $0.userInfo?["deeplinksData"] as? [String: Any] }
              .sink { data in
                  app.handleNavigation(data)
              }
              .store(in: &cancellables)
      }
      
      private func setupNetworkMonitoring() {
          networkMonitor.pathUpdateHandler = { path in
              Task { @MainActor in
                  app.networkStatusChanged(path.status == .satisfied)
              }
          }
          networkMonitor.start(queue: .global(qos: .background))
      }

    private func startAnimations() {
        withAnimation(.spring(response: 0.7, dampingFraction: 0.6).delay(0.2)) {
            logoScale = 1.0
            logoOpacity = 1.0
        }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.6)) {
            ringScale = 1.0
            ringOpacity = 1.0
        }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.7)) {
            titleOffset = 0
            titleOpacity = 1.0
        }
        withAnimation(.easeIn(duration: 0.4).delay(0.9)) {
            subtitleOpacity = 1.0
            particlesVisible = true
        }
    }

    static func generateParticles() -> [Particle] {
        (0..<25).map { _ in Particle() }
    }
}

struct Particle: Identifiable {
    let id = UUID()
    let x: CGFloat = CGFloat.random(in: 0...1)
    let y: CGFloat = CGFloat.random(in: 0...1)
    let size: CGFloat = CGFloat.random(in: 2...6)
    let opacity: Double = Double.random(in: 0.1...0.4)
    let animDuration: Double = Double.random(in: 2...5)
    let delay: Double = Double.random(in: 0...2)
    let emoji: String = ["🌱","✨","🌿","⭐","🍃"].randomElement() ?? "✨"
}

struct ParticleView: View {
    let particle: Particle
    @State private var offset: CGFloat = 0
    @State private var opacity: Double = 0

    var body: some View {
        GeometryReader { geo in
            Text(particle.emoji)
                .font(.system(size: particle.size * 3))
                .opacity(opacity)
                .position(
                    x: particle.x * geo.size.width,
                    y: particle.y * geo.size.height + offset
                )
                .onAppear {
                    withAnimation(
                        .easeInOut(duration: particle.animDuration)
                        .repeatForever(autoreverses: true)
                        .delay(particle.delay)
                    ) {
                        offset = -20
                        opacity = particle.opacity
                    }
                }
        }
    }
}

struct LoadingDot: View {
    let index: Int
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0.3

    var body: some View {
        Circle()
            .fill(Color.farmYellow)
            .frame(width: 8, height: 8)
            .scaleEffect(scale)
            .opacity(opacity)
            .onAppear {
                withAnimation(
                    .easeInOut(duration: 0.6)
                    .repeatForever(autoreverses: true)
                    .delay(Double(index) * 0.12)
                ) {
                    scale = 1.0
                    opacity = 1.0
                }
            }
    }
}

struct SmartFarmNotificationView: View {
    let app: SmartFarmApplication
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                Image("notifications_screen_bg")
                    .resizable().scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea().opacity(0.9)
                
                VStack(spacing: 12) {
                    Spacer()
                    titleText
                    subtitleText
                    actionButtons
                }
                .padding(.bottom, 24)
            }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
    }
    
    private var titleText: some View {
        Text("ALLOW NOTIFICATIONS ABOUT BONUSES AND PROMOS")
            .font(.system(size: 24, weight: .heavy))
            .foregroundColor(.white)
            .padding(.horizontal, 12)
            .multilineTextAlignment(.center)
    }
    
    private var subtitleText: some View {
        Text("STAY TUNED WITH BEST OFFERS FROM OUR CASINO")
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(.white.opacity(0.7))
            .padding(.horizontal, 12)
            .multilineTextAlignment(.center)
    }
    
    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                app.requestPermission()
            } label: {
                Image("claim_btn")
                    .resizable()
                    .frame(width: 300, height: 55)
            }
            
            Button {
                app.deferPermission()
            } label: {
                Text("Skip")
                    .font(.headline)
                    .foregroundColor(.white)
                    .opacity(0.8)
            }
        }
        .padding(.horizontal, 12)
    }
}

struct UnavailableView: View {
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                Image("wifi_alert_bg")
                    .resizable().scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea()
                    .blur(radius: 10)
                    .opacity(0.7)
                
                Image("wifi_alert")
                    .resizable()
                    .frame(width: 250, height: 220)
            }
        }
        .ignoresSafeArea()
    }
}

#Preview {
    SplashView()
}
