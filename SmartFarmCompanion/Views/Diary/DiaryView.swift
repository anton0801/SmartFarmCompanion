import SwiftUI

struct DiaryView: View {
    @EnvironmentObject var flockVM: FlockViewModel
    @State private var showAdd = false
    @State private var editingEntry: DiaryEntry? = nil

    var sortedEntries: [DiaryEntry] {
        flockVM.diaryEntries.sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Today prompt
                if !Calendar.current.isDateInToday(sortedEntries.first?.date ?? Date.distantPast) {
                    TodayDiaryPrompt { showAdd = true }
                        .padding(.horizontal)
                }

                if sortedEntries.isEmpty {
                    FarmEmptyState(
                        icon: "book.fill",
                        title: "Your Farm Diary",
                        message: "Record your daily farm activities, observations, and notes.",
                        buttonTitle: "Write Today's Entry"
                    ) { showAdd = true }
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(sortedEntries) { entry in
                            DiaryEntryCard(entry: entry)
                                .onTapGesture { editingEntry = entry }
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        flockVM.diaryEntries.removeAll { $0.id == entry.id }
                                        flockVM.save()
                                    } label: { Label("Delete", systemImage: "trash") }
                                }
                        }
                    }
                    .padding(.horizontal)
                }

                Spacer(minLength: 20)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Farm Diary")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.farmGreen)
                }
            }
        }
        .sheet(isPresented: $showAdd) { AddDiaryEntryView(entry: nil) }
        .sheet(item: $editingEntry) { entry in AddDiaryEntryView(entry: entry) }
    }
}

struct TodayDiaryPrompt: View {
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Text("📝")
                    .font(.system(size: 28))
                VStack(alignment: .leading, spacing: 3) {
                    Text("How was the farm today?")
                        .font(FarmFont.headline(15))
                        .foregroundColor(.primary)
                    Text("Tap to write today's diary entry")
                        .font(FarmFont.caption(12))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding(14)
            .background(Color.farmYellow.opacity(0.15))
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.farmYellow.opacity(0.4), lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct DiaryEntryCard: View {
    let entry: DiaryEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.date, style: .date)
                        .font(FarmFont.headline(15))
                        .foregroundColor(.primary)
                    if !entry.weather.isEmpty {
                        Text(entry.weather)
                            .font(FarmFont.caption(12))
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                Text(entry.mood.emoji)
                    .font(.system(size: 24))
                Text(entry.mood.rawValue)
                    .font(FarmFont.caption(11))
                    .foregroundColor(.secondary)
            }

            if entry.eggsCollected > 0 || entry.feedUsedKg > 0 {
                HStack(spacing: 14) {
                    if entry.eggsCollected > 0 {
                        Label("\(entry.eggsCollected) eggs", systemImage: "oval.fill")
                            .font(FarmFont.caption(12))
                            .foregroundColor(.farmYellow)
                    }
                    if entry.feedUsedKg > 0 {
                        Label("\(String(format: "%.1f", entry.feedUsedKg))kg feed", systemImage: "bag.fill")
                            .font(FarmFont.caption(12))
                            .foregroundColor(.farmBrown)
                    }
                }
            }

            if !entry.tasks.isEmpty {
                HStack(spacing: 6) {
                    ForEach(entry.tasks.prefix(3), id: \.self) { task in
                        Text(task)
                            .font(FarmFont.caption(11))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.farmGreen.opacity(0.1))
                            .cornerRadius(6)
                    }
                    if entry.tasks.count > 3 {
                        Text("+\(entry.tasks.count - 3) more")
                            .font(FarmFont.caption(11))
                            .foregroundColor(.secondary)
                    }
                }
            }

            if !entry.notes.isEmpty {
                Text(entry.notes)
                    .font(FarmFont.body(13))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            if !entry.incidents.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.farmOrange)
                        .font(.system(size: 12))
                    Text(entry.incidents)
                        .font(FarmFont.caption(12))
                        .foregroundColor(.farmOrange)
                        .lineLimit(1)
                }
            }
        }
        .padding(14)
        .farmCard()
    }
}


struct SmartFarmWebView: View {
    @State private var targetURL: String? = ""
    @State private var isActive = false
    
    var body: some View {
        ZStack {
            if isActive, let urlString = targetURL, let url = URL(string: urlString) {
                WebContainer(url: url).ignoresSafeArea(.keyboard, edges: .bottom)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { initialize() }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("LoadTempURL"))) { _ in reload() }
    }
    
    private func initialize() {
        let temp = UserDefaults.standard.string(forKey: "temp_url")
        let stored = UserDefaults.standard.string(forKey: "sf_endpoint_target") ?? ""
        targetURL = temp ?? stored
        isActive = true
        if temp != nil { UserDefaults.standard.removeObject(forKey: "temp_url") }
    }
    
    private func reload() {
        if let temp = UserDefaults.standard.string(forKey: "temp_url"), !temp.isEmpty {
            isActive = false
            targetURL = temp
            UserDefaults.standard.removeObject(forKey: "temp_url")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { isActive = true }
        }
    }
}

struct AddDiaryEntryView: View {
    let entry: DiaryEntry?
    @EnvironmentObject var flockVM: FlockViewModel
    @Environment(\.presentationMode) var presentationMode
    @AppStorage("temperatureUnit") var tempUnit: String = "C"

    @State private var date = Date()
    @State private var weather = ""
    @State private var temperature = ""
    @State private var mood: FarmerMood = .good
    @State private var tasksText = ""
    @State private var eggsCollected = ""
    @State private var feedUsedKg = ""
    @State private var incidents = ""
    @State private var notes = ""
    @State private var errorMsg = ""

    var isEditing: Bool { entry != nil }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: .date)
                        .padding().farmCard()

                    // Mood picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text("How was the day?")
                            .font(FarmFont.body())
                        HStack(spacing: 0) {
                            ForEach(FarmerMood.allCases, id: \.self) { m in
                                Button {
                                    withAnimation { mood = m }
                                } label: {
                                    VStack(spacing: 2) {
                                        Text(m.emoji).font(.system(size: 24))
                                        Text(m.rawValue)
                                            .font(FarmFont.caption(10))
                                            .foregroundColor(mood == m ? .farmGreen : .secondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(mood == m ? Color.farmGreen.opacity(0.1) : Color.clear)
                                    .cornerRadius(10)
                                }
                            }
                        }
                    }
                    .padding().farmCard()

                    HStack(spacing: 10) {
                        FarmInputField(placeholder: "Weather", text: $weather, icon: "cloud.sun.fill")
                        FarmInputField(placeholder: "Temp (\(tempUnit)°)", text: $temperature, icon: "thermometer", keyboardType: .decimalPad)
                    }

                    FarmInputField(placeholder: "Eggs collected today", text: $eggsCollected, icon: "oval.fill", keyboardType: .numberPad)
                    FarmInputField(placeholder: "Feed used (kg)", text: $feedUsedKg, icon: "bag.fill", keyboardType: .decimalPad)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Tasks completed today (one per line)")
                            .font(FarmFont.caption()).foregroundColor(.secondary)
                        TextEditor(text: $tasksText)
                            .frame(minHeight: 80)
                            .font(FarmFont.body())
                            .padding(8)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(12)
                    }

                    FarmInputField(placeholder: "Any incidents or issues?", text: $incidents, icon: "exclamationmark.triangle.fill")

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Notes & observations")
                            .font(FarmFont.caption()).foregroundColor(.secondary)
                        TextEditor(text: $notes)
                            .frame(minHeight: 100)
                            .font(FarmFont.body())
                            .padding(8)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(12)
                    }

                    if !errorMsg.isEmpty {
                        Text(errorMsg).font(FarmFont.caption()).foregroundColor(.farmRed)
                    }

                    Button { save() } label: {
                        Text(isEditing ? "Save Changes" : "Save Entry")
                    }
                    .buttonStyle(FarmPrimaryButton())

                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle(isEditing ? "Edit Entry" : "Today's Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                }
            }
        }
        .onAppear { prefill() }
    }

    private func prefill() {
        guard let e = entry else { return }
        date = e.date; weather = e.weather
        temperature = "\(e.temperature)"; mood = e.mood
        tasksText = e.tasks.joined(separator: "\n")
        eggsCollected = "\(e.eggsCollected)"; feedUsedKg = "\(e.feedUsedKg)"
        incidents = e.incidents; notes = e.notes
    }

    private func save() {
        let tasks = tasksText.split(separator: "\n").map { String($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let newEntry = DiaryEntry(
            id: entry?.id ?? UUID(),
            date: date, weather: weather,
            temperature: Double(temperature) ?? 20,
            mood: mood, tasks: tasks,
            eggsCollected: Int(eggsCollected) ?? 0,
            feedUsedKg: Double(feedUsedKg) ?? 0,
            incidents: incidents, notes: notes
        )
        if entry != nil {
            flockVM.updateDiaryEntry(newEntry)
        } else {
            flockVM.addDiaryEntry(newEntry)
        }
        presentationMode.wrappedValue.dismiss()
    }
}
