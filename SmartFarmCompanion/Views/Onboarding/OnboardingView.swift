import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    @State private var currentPage = 0
    @State private var dragOffset: CGFloat = 0

    let pages: [OnboardingPage] = [
        OnboardingPage(
            emoji: "🐔",
            title: "Manage Your Flock",
            subtitle: "Track every bird, breed, and batch. From chicks to layers — your flock data always at hand.",
            color: Color.farmGreen,
            bgColor: Color(hex: "#E8F5EE"),
            darkBgColor: Color(hex: "#1A3A26"),
            interactiveHint: "Tap the egg to see the magic"
        ),
        OnboardingPage(
            emoji: "🥚",
            title: "Track Egg Production",
            subtitle: "Daily collection records, broken eggs, sales tracking and AI-powered production forecasts.",
            color: Color.farmYellow,
            bgColor: Color(hex: "#FEF9EC"),
            darkBgColor: Color(hex: "#3A2E0A"),
            interactiveHint: "Swipe to count your eggs"
        ),
        OnboardingPage(
            emoji: "🗺️",
            title: "Map Your Farm",
            subtitle: "Create a visual 2D map of your farm zones — coops, ranges, storage and more.",
            color: Color.farmBrown,
            bgColor: Color(hex: "#F5EDE6"),
            darkBgColor: Color(hex: "#2E1A0A"),
            interactiveHint: "Drag zones to organize"
        ),
        OnboardingPage(
            emoji: "📊",
            title: "Smart Analytics",
            subtitle: "Health scores, revenue reports and feed management — the full picture of your operation.",
            color: Color.farmBlue,
            bgColor: Color(hex: "#EBF4FF"),
            darkBgColor: Color(hex: "#0A1A2E"),
            interactiveHint: "Your farm intelligence"
        )
    ]

    var body: some View {
        ZStack {
            // Background
            pages[currentPage].bgColor
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.4), value: currentPage)

            VStack(spacing: 0) {
                // Skip button
                HStack {
                    Spacer()
                    Button("Skip") {
                        completeOnboarding()
                    }
                    .font(FarmFont.body())
                    .foregroundColor(.secondary)
                    .padding()
                }

                // Page content with drag
                TabView(selection: $currentPage) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { idx, page in
                        OnboardingPageView(page: page, isActive: currentPage == idx)
                            .tag(idx)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: currentPage)

                // Bottom controls
                VStack(spacing: 24) {
                    // Dot indicators
                    HStack(spacing: 10) {
                        ForEach(0..<pages.count, id: \.self) { i in
                            Capsule()
                                .fill(i == currentPage ? pages[currentPage].color : Color.secondary.opacity(0.3))
                                .frame(width: i == currentPage ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentPage)
                        }
                    }

                    // Next / Get Started button
                    Button {
                        if currentPage < pages.count - 1 {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                currentPage += 1
                            }
                        } else {
                            completeOnboarding()
                        }
                    } label: {
                        HStack {
                            Text(currentPage < pages.count - 1 ? "Next" : "Get Started")
                                .font(FarmFont.headline())
                            Image(systemName: "arrow.right")
                                .font(.system(size: 16, weight: .semibold))
                        }
                    }
                    .buttonStyle(FarmPrimaryButton(color: pages[currentPage].color))
                    .padding(.horizontal, 32)
                    .animation(.easeInOut(duration: 0.2), value: currentPage)
                }
                .padding(.bottom, 48)
            }
        }
        .preferredColorScheme(nil)
    }

    private func completeOnboarding() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
            appState.hasCompletedOnboarding = true
        }
    }
}

struct OnboardingPage {
    let emoji: String
    let title: String
    let subtitle: String
    let color: Color
    let bgColor: Color
    let darkBgColor: Color
    let interactiveHint: String
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    let isActive: Bool
    @State private var bounceOffset: CGFloat = 0
    @State private var interactiveTap: Int = 0
    @State private var scale: CGFloat = 1.0
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Interactive illustration
            ZStack {
                Circle()
                    .fill(page.color.opacity(0.12))
                    .frame(width: 200, height: 200)

                Circle()
                    .fill(page.color.opacity(0.08))
                    .frame(width: 160, height: 160)

                Text(page.emoji)
                    .font(.system(size: 80))
                    .offset(y: bounceOffset)
                    .scaleEffect(scale)
                    .onTapGesture {
                        interactiveTap += 1
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.4)) {
                            scale = 1.3
                        }
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.6).delay(0.1)) {
                            scale = 1.0
                        }
                    }

                // Floating decorations
                if interactiveTap > 0 {
                    ForEach(0..<3) { i in
                        Text("✨")
                            .font(.system(size: 20))
                            .offset(
                                x: CGFloat([-30, 30, 0][i]),
                                y: CGFloat([-50, -40, -60][i])
                            )
                            .transition(.scale.combined(with: .opacity))
                    }
                }
            }
            .frame(height: 220)
            .onAppear {
                if isActive {
                    withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                        bounceOffset = -12
                    }
                }
            }
            .onChange(of: isActive) { active in
                if active {
                    withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                        bounceOffset = -12
                    }
                }
            }

            Spacer().frame(height: 40)

            VStack(spacing: 16) {
                Text(page.title)
                    .font(FarmFont.title(30))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .offset(y: appeared ? 0 : 20)
                    .opacity(appeared ? 1 : 0)

                Text(page.subtitle)
                    .font(FarmFont.body(16))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 32)
                    .offset(y: appeared ? 0 : 20)
                    .opacity(appeared ? 1 : 0)

                Text(page.interactiveHint)
                    .font(FarmFont.caption(12))
                    .foregroundColor(page.color.opacity(0.7))
                    .padding(.top, 4)
                    .offset(y: appeared ? 0 : 20)
                    .opacity(appeared ? 1 : 0)
            }
            .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1), value: appeared)
            .onAppear { appeared = true }

            Spacer()
        }
    }
}
