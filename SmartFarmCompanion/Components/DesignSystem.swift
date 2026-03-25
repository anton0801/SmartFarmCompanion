import SwiftUI

// MARK: - Color Palette
extension Color {
    static let farmGreen = Color(hex: "#2F855A")
    static let farmGreenLight = Color(hex: "#38A169")
    static let farmGreenDark = Color(hex: "#276749")
    static let farmCream = Color(hex: "#F7F3E9")
    static let farmYellow = Color(hex: "#F6C453")
    static let farmYellowLight = Color(hex: "#FAD57C")
    static let farmBrown = Color(hex: "#8B5E3C")
    static let farmBrownLight = Color(hex: "#A0714F")
    static let farmBrownDark = Color(hex: "#6B4226")
    static let farmRed = Color(hex: "#C53030")
    static let farmOrange = Color(hex: "#DD6B20")
    static let farmBlue = Color(hex: "#2B6CB0")
    static let farmPurple = Color(hex: "#6B46C1")

    static let cardBackground = Color("CardBackground")
    static let primaryBackground = Color("PrimaryBackground")
    static let secondaryBackground = Color("SecondaryBackground")
    static let primaryText = Color("PrimaryText")
    static let secondaryText = Color("SecondaryText")
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Gradients
extension LinearGradient {
    static let farmGreenGradient = LinearGradient(
        colors: [Color.farmGreen, Color.farmGreenLight],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let farmYellowGradient = LinearGradient(
        colors: [Color.farmYellow, Color.farmYellowLight],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let farmBrownGradient = LinearGradient(
        colors: [Color.farmBrown, Color.farmBrownLight],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let farmSunriseGradient = LinearGradient(
        colors: [Color(hex: "#FBBF24"), Color(hex: "#F97316"), Color(hex: "#EF4444")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let farmSkyGradient = LinearGradient(
        colors: [Color(hex: "#D1FAE5"), Color(hex: "#A7F3D0")],
        startPoint: .top,
        endPoint: .bottom
    )
}

// MARK: - Typography
struct FarmFont {
    static func title(_ size: CGFloat = 28) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }
    static func headline(_ size: CGFloat = 18) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }
    static func body(_ size: CGFloat = 15) -> Font {
        .system(size: size, weight: .regular, design: .rounded)
    }
    static func caption(_ size: CGFloat = 12) -> Font {
        .system(size: size, weight: .medium, design: .rounded)
    }
    static func number(_ size: CGFloat = 32) -> Font {
        .system(size: size, weight: .heavy, design: .rounded)
    }
}

// MARK: - Card Style
struct FarmCard: ViewModifier {
    @Environment(\.colorScheme) var colorScheme

    func body(content: Content) -> some View {
        content
            .background(colorScheme == .dark ? Color(hex: "#1C2B20") : Color.white)
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.3 : 0.08), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func farmCard() -> some View {
        modifier(FarmCard())
    }
}

// MARK: - Primary Button Style
struct FarmPrimaryButton: ButtonStyle {
    var color: Color = .farmGreen
    var isFullWidth: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(FarmFont.headline())
            .foregroundColor(.white)
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            .padding(.vertical, 16)
            .padding(.horizontal, 24)
            .background(color)
            .cornerRadius(14)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct FarmSecondaryButton: ButtonStyle {
    var color: Color = .farmGreen

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(FarmFont.headline())
            .foregroundColor(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 24)
            .background(color.opacity(0.12))
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(color.opacity(0.3), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Text Field Style
struct FarmTextFieldStyle: TextFieldStyle {
    @Environment(\.colorScheme) var colorScheme

    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .font(FarmFont.body())
            .padding(14)
            .background(colorScheme == .dark ? Color(hex: "#1C2B20") : Color(hex: "#F0EDE6"))
            .cornerRadius(12)
    }
}

// MARK: - Stat Card
struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    var subtitle: String = ""

    @State private var appeared = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(color)
                Spacer()
            }
            Text(value)
                .font(FarmFont.number(28))
                .foregroundColor(.primary)
            Text(title)
                .font(FarmFont.caption())
                .foregroundColor(.secondary)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(FarmFont.caption(11))
                    .foregroundColor(color)
            }
        }
        .padding(16)
        .farmCard()
        .scaleEffect(appeared ? 1 : 0.9)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7).delay(0.1)) {
                appeared = true
            }
        }
    }
}

// MARK: - Section Header
struct FarmSectionHeader: View {
    let title: String
    var actionTitle: String = ""
    var action: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(FarmFont.headline())
                .foregroundColor(.primary)
            Spacer()
            if let action = action, !actionTitle.isEmpty {
                Button(actionTitle, action: action)
                    .font(FarmFont.caption())
                    .foregroundColor(.farmGreen)
            }
        }
        .padding(.horizontal)
    }
}

// MARK: - Health Badge
struct HealthBadge: View {
    let status: HealthStatus

    var body: some View {
        Text(status.displayName)
            .font(FarmFont.caption(11))
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(status.color)
            .cornerRadius(8)
    }
}

// MARK: - Empty State
struct FarmEmptyState: View {
    let icon: String
    let title: String
    let message: String
    var buttonTitle: String = ""
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 56))
                .foregroundColor(.farmGreen.opacity(0.4))
            Text(title)
                .font(FarmFont.headline())
                .foregroundColor(.primary)
            Text(message)
                .font(FarmFont.body())
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            if let action = action, !buttonTitle.isEmpty {
                Button(buttonTitle, action: action)
                    .buttonStyle(FarmPrimaryButton(isFullWidth: false))
                    .padding(.top, 8)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity)
    }
}
