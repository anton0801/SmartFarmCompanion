import SwiftUI

struct FlocksView: View {
    @EnvironmentObject var flockVM: FlockViewModel
    @State private var showAddFlock = false
    @State private var searchText = ""

    var filteredFlocks: [Flock] {
        if searchText.isEmpty { return flockVM.flocks }
        return flockVM.flocks.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.breed.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationView {
            Group {
                if flockVM.flocks.isEmpty {
                    FarmEmptyState(
                        icon: "bird.fill",
                        title: "No Flocks Yet",
                        message: "Add your first flock to start tracking your birds.",
                        buttonTitle: "Add Flock"
                    ) { showAddFlock = true }
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            // Summary bar
                            HStack(spacing: 0) {
                                SummaryPill(value: "\(flockVM.totalBirds)", label: "Birds", icon: "bird.fill", color: .farmGreen)
                                Divider().frame(height: 40)
                                SummaryPill(value: "\(flockVM.flocks.count)", label: "Flocks", icon: "square.stack.fill", color: .farmBrown)
                                Divider().frame(height: 40)
                                SummaryPill(value: "\(flockVM.activeLayers.count)", label: "Layers", icon: "oval.fill", color: .farmYellow)
                            }
                            .farmCard()
                            .padding()

                            // Search
                            HStack {
                                Image(systemName: "magnifyingglass")
                                    .foregroundColor(.secondary)
                                TextField("Search flocks...", text: $searchText)
                                    .font(FarmFont.body())
                                if !searchText.isEmpty {
                                    Button { searchText = "" } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                            .padding(12)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(12)
                            .padding(.horizontal)

                            // Flock list
                            LazyVStack(spacing: 12) {
                                ForEach(filteredFlocks) { flock in
                                    NavigationLink(destination: FlockDetailView(flock: flock)) {
                                        FlockRowCard(flock: flock)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                            .padding()
                        }
                    }
                }
            }
            .navigationTitle("My Flocks")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddFlock = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(.farmGreen)
                    }
                }
            }
            .sheet(isPresented: $showAddFlock) {
                AddEditFlockView(flock: nil)
            }
        }
    }
}

struct SummaryPill: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(color)
            Text(value)
                .font(FarmFont.number(20))
                .foregroundColor(.primary)
            Text(label)
                .font(FarmFont.caption(11))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }
}

struct FlockRowCard: View {
    let flock: Flock
    @EnvironmentObject var flockVM: FlockViewModel

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.farmGreen.opacity(0.12))
                    .frame(width: 56, height: 56)
                Text(flock.type.icon)
                    .font(.system(size: 26))
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(flock.name)
                        .font(FarmFont.headline())
                        .foregroundColor(.primary)
                    Spacer()
                    HealthBadge(status: flockVM.healthStatus(for: flock))
                }
                Text("\(flock.count) \(flock.type.rawValue) • \(flock.breed)")
                    .font(FarmFont.body(13))
                    .foregroundColor(.secondary)
                HStack(spacing: 12) {
                    Label("\(flock.ageInWeeks)w", systemImage: "calendar")
                        .font(FarmFont.caption(12))
                        .foregroundColor(.farmGreen)
                    if flock.type == .layers {
                        Label("~\(flock.predictedEggsPerDay)/day", systemImage: "oval.fill")
                            .font(FarmFont.caption(12))
                            .foregroundColor(.farmYellow)
                    }
                    if !flock.location.isEmpty {
                        Label(flock.location, systemImage: "mappin.circle.fill")
                            .font(FarmFont.caption(12))
                            .foregroundColor(.secondary)
                    }
                }
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary)
        }
        .padding(14)
        .farmCard()
    }
}

// MARK: - Flock Detail
struct FlockDetailView: View {
    @State var flock: Flock
    @EnvironmentObject var flockVM: FlockViewModel
    @State private var showEdit = false
    @State private var showDelete = false
    @State private var showAddHealthCheck = false
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Hero card
                FlockHeroCard(flock: flock)
                    .padding(.horizontal)

                // Stats
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    FlockStatTile(label: "Age", value: "\(flock.ageInWeeks) weeks", icon: "calendar", color: .farmGreen)
                    FlockStatTile(label: "Count", value: "\(flock.count)", icon: "number", color: .farmBrown)
                    if flock.type == .layers {
                        FlockStatTile(label: "Laying Rate", value: String(format: "%.0f%%", flock.expectedLayingRate * 100), icon: "percent", color: .farmYellow)
                        FlockStatTile(label: "Predicted/day", value: "\(flock.predictedEggsPerDay)", icon: "oval.fill", color: .farmYellowLight)
                    }
                }
                .padding(.horizontal)

                // Health score
                FarmSectionHeader(title: "Health Overview")
                HealthScoreGauge(score: flockVM.healthScore(for: flock), status: flockVM.healthStatus(for: flock))
                    .padding(.horizontal)

                // Details
                FarmSectionHeader(title: "Details")
                VStack(spacing: 0) {
                    DetailRow(label: "Breed", value: flock.breed, icon: "info.circle.fill")
                    Divider().padding(.leading, 44)
                    DetailRow(label: "Location", value: flock.location.isEmpty ? "Not set" : flock.location, icon: "mappin.circle.fill")
                    Divider().padding(.leading, 44)
                    DetailRow(label: "Type", value: flock.type.rawValue, icon: "bird.fill")
                    if !flock.notes.isEmpty {
                        Divider().padding(.leading, 44)
                        DetailRow(label: "Notes", value: flock.notes, icon: "note.text")
                    }
                }
                .farmCard()
                .padding(.horizontal)

                // Actions
                VStack(spacing: 10) {
                    Button {
                        showAddHealthCheck = true
                    } label: {
                        Label("Log Health Check", systemImage: "heart.circle.fill")
                    }
                    .buttonStyle(FarmPrimaryButton())
                    .padding(.horizontal)

                    Button {
                        showEdit = true
                    } label: {
                        Label("Edit Flock", systemImage: "pencil")
                    }
                    .buttonStyle(FarmSecondaryButton())
                    .padding(.horizontal)

                    Button {
                        showDelete = true
                    } label: {
                        Text("Remove Flock")
                            .font(FarmFont.body())
                            .foregroundColor(.farmRed)
                    }
                    .padding(.top, 4)
                }

                Spacer(minLength: 20)
            }
            .padding(.top, 8)
        }
        .navigationTitle(flock.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showEdit = true } label: {
                    Image(systemName: "pencil")
                }
            }
        }
        .sheet(isPresented: $showEdit) {
            AddEditFlockView(flock: flock)
        }
        .sheet(isPresented: $showAddHealthCheck) {
            AddHealthCheckView(flockId: flock.id)
        }
        .alert("Remove Flock?", isPresented: $showDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) {
                flockVM.deleteFlock(flock)
                presentationMode.wrappedValue.dismiss()
            }
        } message: {
            Text("This will permanently remove \(flock.name) and all its data.")
        }
    }
}

struct FlockHeroCard: View {
    let flock: Flock
    @EnvironmentObject var flockVM: FlockViewModel

    var body: some View {
        HStack(spacing: 16) {
            Text(flock.type.icon)
                .font(.system(size: 52))
                .frame(width: 72, height: 72)
                .background(Color.farmGreen.opacity(0.1))
                .cornerRadius(16)

            VStack(alignment: .leading, spacing: 6) {
                Text(flock.name)
                    .font(FarmFont.title(24))
                    .foregroundColor(.primary)
                Text(flock.breed)
                    .font(FarmFont.body())
                    .foregroundColor(.secondary)
                HStack(spacing: 8) {
                    HealthBadge(status: flockVM.healthStatus(for: flock))
                    Text(flock.type.rawValue)
                        .font(FarmFont.caption(11))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.farmBrown)
                        .cornerRadius(6)
                }
            }
            Spacer()
        }
        .padding(16)
        .farmCard()
    }
}

struct FlockStatTile: View {
    let label: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(color)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(FarmFont.headline())
                    .foregroundColor(.primary)
                Text(label)
                    .font(FarmFont.caption())
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .farmCard()
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.farmGreen)
                .frame(width: 20)
            Text(label)
                .font(FarmFont.body(14))
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(FarmFont.body(14))
                .foregroundColor(.primary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

struct HealthScoreGauge: View {
    let score: Int
    let status: HealthStatus
    @State private var progress: CGFloat = 0

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color.secondary.opacity(0.15), style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .frame(width: 120, height: 120)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(status.color, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 120, height: 120)
                    .animation(.spring(response: 1.0, dampingFraction: 0.8).delay(0.2), value: progress)

                VStack(spacing: 2) {
                    Text("\(score)")
                        .font(FarmFont.number(28))
                        .foregroundColor(.primary)
                    Text("Health")
                        .font(FarmFont.caption(11))
                        .foregroundColor(.secondary)
                }
            }

            HealthBadge(status: status)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .farmCard()
        .onAppear {
            progress = CGFloat(score) / 100.0
        }
    }
}

// MARK: - Add/Edit Flock
struct AddEditFlockView: View {
    let flock: Flock?
    @EnvironmentObject var flockVM: FlockViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var name = ""
    @State private var type: FlockType = .layers
    @State private var breed = ""
    @State private var count = ""
    @State private var birthDate = Date()
    @State private var location = ""
    @State private var notes = ""
    @State private var showValidationError = false
    @State private var validationMessage = ""

    var isEditing: Bool { flock != nil }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Flock Name *")
                            .font(FarmFont.caption())
                            .foregroundColor(.secondary)
                        FarmInputField(placeholder: "e.g. Flock A", text: $name, icon: "tag.fill")
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Flock Type *")
                            .font(FarmFont.caption())
                            .foregroundColor(.secondary)
                        Picker("Type", selection: $type) {
                            ForEach(FlockType.allCases, id: \.self) { t in
                                Text("\(t.icon) \(t.rawValue)").tag(t)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .padding(12)
                        .background(Color.secondary.opacity(0.08))
                        .cornerRadius(12)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Breed")
                            .font(FarmFont.caption())
                            .foregroundColor(.secondary)
                        FarmInputField(placeholder: "e.g. Lohmann Brown", text: $breed, icon: "info.circle.fill")
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Number of Birds *")
                            .font(FarmFont.caption())
                            .foregroundColor(.secondary)
                        FarmInputField(placeholder: "e.g. 120", text: $count, icon: "number",
                                       keyboardType: .numberPad)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Hatch / Birth Date *")
                            .font(FarmFont.caption())
                            .foregroundColor(.secondary)
                        DatePicker("", selection: $birthDate, in: ...Date(), displayedComponents: .date)
                            .datePickerStyle(CompactDatePickerStyle())
                            .padding(12)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(12)
                            .labelsHidden()
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Location / Zone")
                            .font(FarmFont.caption())
                            .foregroundColor(.secondary)
                        FarmInputField(placeholder: "e.g. Coop A", text: $location, icon: "mappin.circle.fill")
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Notes")
                            .font(FarmFont.caption())
                            .foregroundColor(.secondary)
                        TextEditor(text: $notes)
                            .font(FarmFont.body())
                            .padding(12)
                            .frame(minHeight: 80)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(12)
                    }

                    if showValidationError {
                        Text(validationMessage)
                            .font(FarmFont.caption())
                            .foregroundColor(.farmRed)
                    }

                    Button {
                        save()
                    } label: {
                        Text(isEditing ? "Save Changes" : "Add Flock")
                    }
                    .buttonStyle(FarmPrimaryButton())

                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle(isEditing ? "Edit Flock" : "New Flock")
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
        guard let f = flock else { return }
        name = f.name
        type = f.type
        breed = f.breed
        count = "\(f.count)"
        birthDate = f.birthDate
        location = f.location
        notes = f.notes
    }

    private func save() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            showValidation("Please enter a name for the flock")
            return
        }
        guard let countInt = Int(count), countInt > 0 else {
            showValidation("Please enter a valid bird count")
            return
        }

        if let existing = flock {
            var updated = existing
            updated.name = name
            updated.type = type
            updated.breed = breed
            updated.count = countInt
            updated.birthDate = birthDate
            updated.location = location
            updated.notes = notes
            flockVM.updateFlock(updated)
        } else {
            let newFlock = Flock(
                name: name, type: type, breed: breed, count: countInt,
                birthDate: birthDate, location: location, notes: notes
            )
            flockVM.addFlock(newFlock)
        }
        presentationMode.wrappedValue.dismiss()
    }

    private func showValidation(_ msg: String) {
        validationMessage = msg
        withAnimation { showValidationError = true }
    }
}

// MARK: - Add Health Check
struct AddHealthCheckView: View {
    let flockId: UUID
    @EnvironmentObject var flockVM: FlockViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var score: Double = 75
    @State private var mortalityRate: Double = 0
    @State private var layingRate: Double = 0.8
    @State private var feedNormal = true
    @State private var behaviorNormal = true
    @State private var featherCondition: FeatherCondition = .good
    @State private var notes = ""

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Health Score: \(Int(score))")
                                .font(FarmFont.headline())
                            Spacer()
                            HealthBadge(status: scoreStatus)
                        }
                        Slider(value: $score, in: 0...100, step: 1)
                            .accentColor(scoreStatus.color)
                    }
                    .padding()
                    .farmCard()

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Mortality Rate: \(String(format: "%.1f%%", mortalityRate))")
                            .font(FarmFont.body())
                        Slider(value: $mortalityRate, in: 0...20, step: 0.1)
                            .accentColor(.farmRed)

                        Text("Laying Rate: \(String(format: "%.0f%%", layingRate * 100))")
                            .font(FarmFont.body())
                        Slider(value: $layingRate, in: 0...1, step: 0.01)
                            .accentColor(.farmYellow)
                    }
                    .padding()
                    .farmCard()

                    VStack(spacing: 0) {
                        Toggle("Feed Consumption Normal", isOn: $feedNormal)
                            .padding()
                        Divider()
                        Toggle("Behavior Normal", isOn: $behaviorNormal)
                            .padding()
                    }
                    .farmCard()

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Feather Condition")
                            .font(FarmFont.body())
                        Picker("Feather Condition", selection: $featherCondition) {
                            ForEach(FeatherCondition.allCases, id: \.self) { fc in
                                Text(fc.rawValue).tag(fc)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                    }
                    .padding()
                    .farmCard()

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Notes")
                            .font(FarmFont.body())
                        TextEditor(text: $notes)
                            .frame(minHeight: 80)
                            .font(FarmFont.body())
                    }
                    .padding()
                    .farmCard()

                    Button { saveCheck() } label: {
                        Text("Save Health Check")
                    }
                    .buttonStyle(FarmPrimaryButton())
                }
                .padding()
            }
            .navigationTitle("Health Check")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                }
            }
        }
    }

    var scoreStatus: HealthStatus {
        switch Int(score) {
        case 80...100: return .healthy
        case 50..<80: return .warning
        default: return .risk
        }
    }

    private func saveCheck() {
        let check = HealthCheck(
            date: Date(), flockId: flockId, score: Int(score),
            mortalityRate: mortalityRate, layingRate: layingRate,
            feedConsumptionNormal: feedNormal, behaviorNormal: behaviorNormal,
            featherCondition: featherCondition, notes: notes
        )
        flockVM.addHealthCheck(check)
        presentationMode.wrappedValue.dismiss()
    }
}
