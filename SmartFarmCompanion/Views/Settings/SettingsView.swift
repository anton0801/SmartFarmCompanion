import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var showConfirmLogout = false
    @State private var showConfirmReset = false
    @State private var notifPermissionDenied = false
    @State private var showSavedToast = false
    @State private var toastMessage = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Profile card
                ProfileCard()
                    .padding(.horizontal)

                // Appearance
                SettingSection(title: "Appearance") {
                    SettingRow(icon: "paintbrush.fill", label: "Theme", iconColor: .farmPurple) {
                        Picker("Theme", selection: Binding(
                            get: { appState.themeMode },
                            set: { appState.themeMode = $0 }
                        )) {
                            ForEach(ThemeMode.allCases, id: \.self) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .frame(width: 180)
                    }
                }

                // Farm Settings
                SettingSection(title: "Farm") {
                    FarmNameSettingRow()
                    Divider().padding(.leading, 52)
                    SettingRow(icon: "thermometer", label: "Temperature", iconColor: .farmOrange) {
                        Picker("Temperature", selection: $appState.temperatureUnit) {
                            Text("°C").tag("C")
                            Text("°F").tag("F")
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .frame(width: 100)
                    }
                    Divider().padding(.leading, 52)
                    SettingRow(icon: "scalemass.fill", label: "Weight Unit", iconColor: .farmBrown) {
                        Picker("Weight", selection: $appState.weightUnit) {
                            Text("kg").tag("kg")
                            Text("lb").tag("lb")
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .frame(width: 100)
                    }
                    Divider().padding(.leading, 52)
                    SettingRow(icon: "dollarsign.circle.fill", label: "Currency", iconColor: .farmBlue) {
                        Picker("Currency", selection: $appState.currencySymbol) {
                            Text("$ USD").tag("$")
                            Text("€ EUR").tag("€")
                            Text("£ GBP").tag("£")
                            Text("₴ UAH").tag("₴")
                        }
                        .pickerStyle(MenuPickerStyle())
                    }
                }

                // Notifications
                SettingSection(title: "Notifications") {
                    SettingRow(icon: "bell.fill", label: "Enable Notifications", iconColor: .farmYellow) {
                        Toggle("", isOn: Binding(
                            get: { appState.notificationsEnabled },
                            set: { newVal in
                                if newVal {
                                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                                        DispatchQueue.main.async {
                                            if granted {
                                                appState.notificationsEnabled = true
                                                showToast("Notifications enabled")
                                            } else {
                                                appState.notificationsEnabled = false
                                                notifPermissionDenied = true
                                            }
                                        }
                                    }
                                } else {
                                    UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
                                    appState.notificationsEnabled = false
                                    showToast("Notifications disabled")
                                }
                            }
                        ))
                        .tint(.farmGreen)
                    }

                    if appState.notificationsEnabled {
                        Divider().padding(.leading, 52)
                        SettingRow(icon: "clock.fill", label: "Daily Reminder", iconColor: .farmGreen) {
                            DatePicker(
                                "",
                                selection: Binding(
                                    get: { Date(timeIntervalSince1970: appState.dailyReminderTimeRaw) },
                                    set: { newDate in
                                        let secs = newDate.timeIntervalSince(Calendar.current.startOfDay(for: newDate))
                                        appState.dailyReminderTimeRaw = secs
                                        scheduleDailyReminder(at: newDate)
                                        showToast("Daily reminder updated")
                                    }
                                ),
                                displayedComponents: .hourAndMinute
                            )
                            .labelsHidden()
                        }
                    }
                }

                // About
                SettingSection(title: "About") {
                    SettingNavRow(icon: "info.circle.fill", label: "App Version", iconColor: .farmBlue, detail: "1.0.0")
                    Divider().padding(.leading, 52)
                    SettingNavRow(icon: "shield.fill", label: "Privacy Policy", iconColor: .farmGreen, action: {
                        if let url = URL(string: "https://farmmind.app/privacy") {
                            UIApplication.shared.open(url)
                        }
                    })
                    Divider().padding(.leading, 52)
                    SettingNavRow(icon: "doc.text.fill", label: "Terms of Service", iconColor: .farmBrown, action: {
                        if let url = URL(string: "https://farmmind.app/terms") {
                            UIApplication.shared.open(url)
                        }
                    })
                    Divider().padding(.leading, 52)
                    SettingNavRow(icon: "star.fill", label: "Rate FarmMind", iconColor: .farmYellow, action: {
                        if let url = URL(string: "https://apps.apple.com/app/id0000000000") {
                            UIApplication.shared.open(url)
                        }
                    })
                }

                // Danger zone
                SettingSection(title: "Account") {
                    Button {
                        showConfirmLogout = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "arrow.backward.circle.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.farmOrange)
                                .frame(width: 32, height: 32)
                            Text("Sign Out")
                                .font(FarmFont.body())
                                .foregroundColor(.farmOrange)
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                    Divider().padding(.leading, 52)
                    Button {
                        showConfirmReset = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "trash.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.farmRed)
                                .frame(width: 32, height: 32)
                            Text("Reset All Farm Data")
                                .font(FarmFont.body())
                                .foregroundColor(.farmRed)
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                }

                Spacer(minLength: 30)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .alert("Sign Out?", isPresented: $showConfirmLogout) {
            Button("Cancel", role: .cancel) {}
            Button("Sign Out", role: .destructive) {
                withAnimation { appState.logout() }
            }
        } message: {
            Text("You will need to sign in again.")
        }
        .alert("Reset All Data?", isPresented: $showConfirmReset) {
            Button("Cancel", role: .cancel) {}
            Button("Reset Everything", role: .destructive) {
                resetAllData()
            }
        } message: {
            Text("This will permanently delete all your farm data. This cannot be undone.")
        }
        .alert("Notifications Blocked", isPresented: $notifPermissionDenied) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Please enable notifications for FarmMind in your iOS Settings to receive farm reminders.")
        }
        .overlay(alignment: .bottom) {
            if showSavedToast {
                ToastView(message: toastMessage)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding(.bottom, 32)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: showSavedToast)
    }

    private func showToast(_ msg: String) {
        toastMessage = msg
        withAnimation { showSavedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation { showSavedToast = false }
        }
    }

    private func scheduleDailyReminder(at date: Date) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["daily-reminder"])
        let content = UNMutableNotificationContent()
        content.title = "Good morning, Farmer! 🌅"
        content.body = "Time to check on your flock and log today's eggs."
        content.sound = .default
        let cal = Calendar.current
        var components = cal.dateComponents([.hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "daily-reminder", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    private func resetAllData() {
        let keys = [
            PersistenceManager.flockKey, PersistenceManager.eggKey,
            PersistenceManager.feedKey, PersistenceManager.eventKey,
            PersistenceManager.saleKey, PersistenceManager.expenseKey,
            PersistenceManager.zoneKey, PersistenceManager.photoKey,
            PersistenceManager.diaryKey, PersistenceManager.healthKey
        ]
        for key in keys { UserDefaults.standard.removeObject(forKey: key) }
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        withAnimation { appState.logout() }
    }
}

// MARK: - Supporting components
struct ProfileCard: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(LinearGradient.farmGreenGradient)
                    .frame(width: 60, height: 60)
                Text(appState.userName.prefix(1).uppercased().isEmpty ? "F" : String(appState.userName.prefix(1).uppercased()))
                    .font(FarmFont.title(24))
                    .foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(appState.userName.isEmpty ? "Farmer" : appState.userName)
                    .font(FarmFont.headline())
                Text(appState.userEmail.isEmpty ? "demo@farmmind.app" : appState.userEmail)
                    .font(FarmFont.caption())
                    .foregroundColor(.secondary)
                Text(appState.farmName)
                    .font(FarmFont.caption(12))
                    .foregroundColor(.farmGreen)
            }
            Spacer()
        }
        .padding(16)
        .farmCard()
    }
}

struct FarmNameSettingRow: View {
    @EnvironmentObject var appState: AppState
    @State private var isEditing = false
    @State private var draftName = ""

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "house.fill")
                .font(.system(size: 16))
                .foregroundColor(.farmGreen)
                .frame(width: 32, height: 32)
                .background(Color.farmGreen.opacity(0.1))
                .cornerRadius(8)
            Text("Farm Name")
                .font(FarmFont.body())
            Spacer()
            if isEditing {
                TextField("Farm name", text: $draftName)
                    .font(FarmFont.body(14))
                    .multilineTextAlignment(.trailing)
                    .frame(width: 130)
                    .onSubmit {
                        if !draftName.trimmingCharacters(in: .whitespaces).isEmpty {
                            appState.farmName = draftName
                        }
                        isEditing = false
                    }
                Button("Save") {
                    if !draftName.trimmingCharacters(in: .whitespaces).isEmpty {
                        appState.farmName = draftName
                    }
                    isEditing = false
                }
                .font(FarmFont.caption(12))
                .foregroundColor(.farmGreen)
            } else {
                Text(appState.farmName)
                    .font(FarmFont.body(14))
                    .foregroundColor(.secondary)
                Button {
                    draftName = appState.farmName
                    isEditing = true
                } label: {
                    Image(systemName: "pencil")
                        .foregroundColor(.farmGreen)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isEditing)
    }
}

struct SettingSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(FarmFont.caption(12))
                .foregroundColor(.secondary)
                .padding(.horizontal, 20)

            VStack(spacing: 0) {
                content
            }
            .farmCard()
            .padding(.horizontal)
        }
    }
}

struct SettingRow<Control: View>: View {
    let icon: String
    let label: String
    let iconColor: Color
    @ViewBuilder let control: Control

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(iconColor)
                .frame(width: 32, height: 32)
                .background(iconColor.opacity(0.1))
                .cornerRadius(8)
            Text(label)
                .font(FarmFont.body())
            Spacer()
            control
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

struct SettingNavRow: View {
    let icon: String
    let label: String
    let iconColor: Color
    var detail: String = ""
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            action?()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(iconColor)
                    .frame(width: 32, height: 32)
                    .background(iconColor.opacity(0.1))
                    .cornerRadius(8)
                Text(label)
                    .font(FarmFont.body())
                    .foregroundColor(.primary)
                Spacer()
                if !detail.isEmpty {
                    Text(detail)
                        .font(FarmFont.caption())
                        .foregroundColor(.secondary)
                }
                if action != nil {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
}

struct ToastView: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.farmGreen)
            Text(message)
                .font(FarmFont.body(14))
                .foregroundColor(.primary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.regularMaterial)
        .cornerRadius(24)
        .shadow(color: .black.opacity(0.15), radius: 10)
    }
}
