import SwiftUI

struct AuthView: View {
    @EnvironmentObject var appState: AppState
    @State private var isLogin = true
    @State private var email = ""
    @State private var password = ""
    @State private var name = ""
    @State private var farmName = ""
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var showError = false
    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header
                ZStack {
                    LinearGradient.farmGreenGradient
                        .ignoresSafeArea()

                    VStack(spacing: 12) {
                        Text("🌿🐔")
                            .font(.system(size: 48))
                            .scaleEffect(appeared ? 1 : 0.5)
                            .opacity(appeared ? 1 : 0)
                            .animation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.1), value: appeared)

                        Text("FarmMind")
                            .font(FarmFont.title(32))
                            .foregroundColor(.white)
                            .opacity(appeared ? 1 : 0)
                            .animation(.easeIn(duration: 0.4).delay(0.3), value: appeared)
                    }
                    .padding(.vertical, 48)
                }
                .frame(height: 200)

                // Form
                VStack(spacing: 20) {
                    // Tab selector
                    HStack(spacing: 0) {
                        TabButton(title: "Sign In", isSelected: isLogin) {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                isLogin = true
                                errorMessage = ""
                            }
                        }
                        TabButton(title: "Create Account", isSelected: !isLogin) {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                isLogin = false
                                errorMessage = ""
                            }
                        }
                    }
                    .background(Color.secondary.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal)

                    // Fields
                    VStack(spacing: 14) {
                        if !isLogin {
                            FarmInputField(placeholder: "Your Name", text: $name, icon: "person.fill")
                            FarmInputField(placeholder: "Farm Name", text: $farmName, icon: "house.fill")
                        }
                        FarmInputField(placeholder: "Email Address", text: $email, icon: "envelope.fill",
                                       keyboardType: .emailAddress)
                        FarmInputField(placeholder: "Password", text: $password, icon: "lock.fill",
                                       isSecure: true)
                    }
                    .padding(.horizontal)

                    // Error
                    if showError {
                        Text(errorMessage)
                            .font(FarmFont.caption())
                            .foregroundColor(.farmRed)
                            .padding(.horizontal)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    // Submit button
                    Button {
                        handleAuth()
                    } label: {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            }
                            Text(isLogin ? "Sign In" : "Create Account")
                        }
                    }
                    .buttonStyle(FarmPrimaryButton())
                    .padding(.horizontal)
                    .disabled(isLoading)

                    // Divider
                    HStack {
                        Rectangle().fill(Color.secondary.opacity(0.3)).frame(height: 1)
                        Text("or").font(FarmFont.caption()).foregroundColor(.secondary)
                        Rectangle().fill(Color.secondary.opacity(0.3)).frame(height: 1)
                    }
                    .padding(.horizontal)

                    // Demo / Quick access
                    Button {
                        loginAsDemo()
                    } label: {
                        HStack {
                            Text("🚜")
                            Text("Continue as Demo Farmer")
                        }
                    }
                    .buttonStyle(FarmSecondaryButton())
                    .padding(.horizontal)

                    if isLogin {
                        Button("Forgot Password?") {
                            // Show forgot password UI
                        }
                        .font(FarmFont.caption())
                        .foregroundColor(.farmGreen)
                    }
                }
                .padding(.top, 28)
                .padding(.bottom, 48)
            }
        }
        .onAppear { appeared = true }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: isLogin)
    }

    private func handleAuth() {
        withAnimation { showError = false }
        guard !email.trimmingCharacters(in: .whitespaces).isEmpty else {
            showFieldError("Please enter your email address")
            return
        }
        guard email.contains("@") else {
            showFieldError("Please enter a valid email address")
            return
        }
        guard password.count >= 6 else {
            showFieldError("Password must be at least 6 characters")
            return
        }
        if !isLogin {
            guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
                showFieldError("Please enter your name")
                return
            }
        }

        isLoading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            isLoading = false
            if !isLogin {
                appState.userName = name
                appState.farmName = farmName.isEmpty ? "\(name)'s Farm" : farmName
            }
            appState.userEmail = email
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                appState.isLoggedIn = true
            }
        }
    }

    private func loginAsDemo() {
        isLoading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            isLoading = false
            appState.userName = "Demo Farmer"
            appState.farmName = "Demo Farm"
            appState.userEmail = "demo@farmmind.app"
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                appState.isLoggedIn = true
            }
        }
    }

    private func showFieldError(_ msg: String) {
        errorMessage = msg
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            showError = true
        }
    }
}

struct TabButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(FarmFont.body(14))
                .foregroundColor(isSelected ? .white : .secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(isSelected ? Color.farmGreen : Color.clear)
                .cornerRadius(10)
                .padding(3)
        }
    }
}

struct FarmInputField: View {
    let placeholder: String
    @Binding var text: String
    var icon: String = ""
    var isSecure: Bool = false
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        HStack(spacing: 12) {
            if !icon.isEmpty {
                Image(systemName: icon)
                    .foregroundColor(.farmGreen)
                    .frame(width: 20)
            }
            if isSecure {
                SecureField(placeholder, text: $text)
                    .font(FarmFont.body())
            } else {
                TextField(placeholder, text: $text)
                    .font(FarmFont.body())
                    .keyboardType(keyboardType)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
        }
        .padding(14)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.farmGreen.opacity(0.2), lineWidth: 1))
    }
}
