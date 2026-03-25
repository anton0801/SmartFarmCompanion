import SwiftUI

struct EggTrackerView: View {
    @EnvironmentObject var eggVM: EggViewModel
    @EnvironmentObject var flockVM: FlockViewModel
    @State private var showAddRecord = false
    @State private var selectedRecord: EggRecord? = nil
    @State private var selectedPeriod: EggPeriod = .week

    enum EggPeriod: String, CaseIterable {
        case week = "7 Days"
        case month = "30 Days"
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Today's summary
                    TodayEggSummary()

                    // Period picker
                    Picker("Period", selection: $selectedPeriod) {
                        ForEach(EggPeriod.allCases, id: \.self) { p in
                            Text(p.rawValue).tag(p)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)

                    // Stats
                    let totalCollected = selectedPeriod == .week ? eggVM.totalCollectedThisWeek() : eggVM.totalCollectedThisMonth()
                    let records = selectedPeriod == .week
                        ? Array(eggVM.last30Days().suffix(7))
                        : eggVM.last30Days()

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(title: "Total Collected", value: "\(totalCollected)", icon: "oval.fill", color: .farmYellow)
                        StatCard(
                            title: "Avg / Day",
                            value: records.isEmpty ? "0" : "\(totalCollected / max(1, records.count))",
                            icon: "chart.bar.fill", color: .farmGreen
                        )
                        let broken = records.reduce(0) { $0 + $1.broken }
                        StatCard(title: "Broken", value: "\(broken)", icon: "exclamationmark.circle.fill", color: .farmRed)
                        let sold = records.reduce(0) { $0 + $1.sold }
                        StatCard(title: "Sold", value: "\(sold)", icon: "dollarsign.circle.fill", color: .farmBlue)
                    }
                    .padding(.horizontal)

                    // Bar chart
                    FarmSectionHeader(title: "Production Chart")
                    EggBarChart(records: records)
                        .padding(.horizontal)

                    // Records list
                    FarmSectionHeader(title: "Records", actionTitle: "+ Log Today") {
                        showAddRecord = true
                    }

                    if eggVM.records.isEmpty {
                        FarmEmptyState(icon: "oval.fill", title: "No Records", message: "Start logging daily egg collections.", buttonTitle: "Log Today") {
                            showAddRecord = true
                        }
                    } else {
                        LazyVStack(spacing: 8) {
                            ForEach(eggVM.records.sorted { $0.date > $1.date }) { record in
                                EggRecordRow(record: record)
                                    .onTapGesture { selectedRecord = record }
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) {
                                            eggVM.deleteRecord(record)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                        .padding(.horizontal)
                    }

                    Spacer(minLength: 20)
                }
                .padding(.top, 8)
            }
            .navigationTitle("Egg Tracker")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddRecord = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(.farmGreen)
                    }
                }
            }
            .sheet(isPresented: $showAddRecord) {
                AddEggRecordView(record: nil)
            }
            .sheet(item: $selectedRecord) { record in
                AddEggRecordView(record: record)
            }
        }
    }
}

struct TodayEggSummary: View {
    @EnvironmentObject var eggVM: EggViewModel

    var body: some View {
        let today = eggVM.todayRecord()
        VStack(spacing: 0) {
            LinearGradient(
                colors: [Color.farmYellow, Color.farmYellowLight, Color(hex: "#FDE68A")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(height: 130)
            .overlay(
                HStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Today's Collection")
                            .font(FarmFont.headline(14))
                            .foregroundColor(.farmBrownDark)
                        Text(today == nil ? "Not logged yet" : "\(today!.collected) eggs")
                            .font(FarmFont.number(36))
                            .foregroundColor(.farmBrownDark)
                        if let r = today {
                            HStack(spacing: 12) {
                                Label("\(r.broken) broken", systemImage: "exclamationmark.circle.fill")
                                Label("\(r.sold) sold", systemImage: "dollarsign.circle")
                            }
                            .font(FarmFont.caption(12))
                            .foregroundColor(.farmBrownDark.opacity(0.7))
                        }
                    }
                    Spacer()
                    Text("🥚")
                        .font(.system(size: 56))
                }
                .padding(20)
            )
        }
        .cornerRadius(20)
        .padding(.horizontal)
    }
}

struct EggBarChart: View {
    let records: [EggRecord]
    @State private var appeared = false

    var maxVal: Int { records.map { $0.collected }.max() ?? 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(records) { record in
                        let h = CGFloat(record.collected) / CGFloat(maxVal) * 100
                        VStack(spacing: 4) {
                            Text("\(record.collected)")
                                .font(FarmFont.caption(9))
                                .foregroundColor(.secondary)
                                .opacity(appeared ? 1 : 0)
                            RoundedRectangle(cornerRadius: 6)
                                .fill(LinearGradient.farmYellowGradient)
                                .frame(width: 28, height: appeared ? h : 0)
                                .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.05), value: appeared)
                            Text(dayLabel(from: record.date))
                                .font(FarmFont.caption(10))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .frame(minWidth: UIScreen.main.bounds.width - 64)
            }
        }
        .farmCard()
        .onAppear { appeared = true }
    }

    func dayLabel(from date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "d/M"
        return f.string(from: date)
    }
}

struct EggRecordRow: View {
    let record: EggRecord

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(record.date, style: .date)
                    .font(FarmFont.body(14))
                    .foregroundColor(.primary)
                HStack(spacing: 8) {
                    if record.broken > 0 {
                        Text("🔴 \(record.broken) broken")
                            .font(FarmFont.caption(11))
                            .foregroundColor(.secondary)
                    }
                    if record.sold > 0 {
                        Text("🔵 \(record.sold) sold")
                            .font(FarmFont.caption(11))
                            .foregroundColor(.secondary)
                    }
                    if !record.notes.isEmpty {
                        Text("📝")
                            .font(FarmFont.caption(11))
                    }
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(record.collected)")
                    .font(FarmFont.number(24))
                    .foregroundColor(.farmYellow)
                Text("🥚 collected")
                    .font(FarmFont.caption(10))
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .farmCard()
    }
}

// MARK: - Add/Edit Egg Record
struct AddEggRecordView: View {
    let record: EggRecord?
    @EnvironmentObject var eggVM: EggViewModel
    @EnvironmentObject var flockVM: FlockViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var date = Date()
    @State private var collected = ""
    @State private var broken = ""
    @State private var sold = ""
    @State private var notes = ""
    @State private var selectedFlockId: UUID? = nil
    @State private var errorMsg = ""
    @State private var showError = false

    var isEditing: Bool { record != nil }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: .date)
                        .padding()
                        .farmCard()
                        .padding(.horizontal)

                    VStack(spacing: 14) {
                        FarmInputField(placeholder: "Eggs Collected *", text: $collected, icon: "oval.fill", keyboardType: .numberPad)
                        FarmInputField(placeholder: "Broken Eggs", text: $broken, icon: "exclamationmark.circle.fill", keyboardType: .numberPad)
                        FarmInputField(placeholder: "Eggs Sold", text: $sold, icon: "dollarsign.circle.fill", keyboardType: .numberPad)
                    }
                    .padding(.horizontal)

                    if !flockVM.flocks.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Flock (optional)")
                                .font(FarmFont.caption())
                                .foregroundColor(.secondary)
                            Picker("Flock", selection: $selectedFlockId) {
                                Text("All Flocks").tag(nil as UUID?)
                                ForEach(flockVM.flocks) { f in
                                    Text(f.name).tag(f.id as UUID?)
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                            .padding(12)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(12)
                        }
                        .padding(.horizontal)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Notes")
                            .font(FarmFont.caption())
                            .foregroundColor(.secondary)
                        TextEditor(text: $notes)
                            .frame(minHeight: 80)
                            .font(FarmFont.body())
                            .padding(8)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(12)
                    }
                    .padding(.horizontal)

                    if showError {
                        Text(errorMsg)
                            .font(FarmFont.caption())
                            .foregroundColor(.farmRed)
                            .padding(.horizontal)
                    }

                    Button { save() } label: {
                        Text(isEditing ? "Save Changes" : "Log Collection")
                    }
                    .buttonStyle(FarmPrimaryButton())
                    .padding(.horizontal)

                    Spacer(minLength: 20)
                }
                .padding(.top)
            }
            .navigationTitle(isEditing ? "Edit Record" : "Log Eggs")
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
        guard let r = record else { return }
        date = r.date
        collected = "\(r.collected)"
        broken = "\(r.broken)"
        sold = "\(r.sold)"
        notes = r.notes
        selectedFlockId = r.flockId
    }

    private func save() {
        guard let collectedInt = Int(collected), collectedInt >= 0 else {
            errorMsg = "Enter a valid egg count"
            withAnimation { showError = true }
            return
        }
        let brokenInt = Int(broken) ?? 0
        let soldInt = Int(sold) ?? 0
        guard brokenInt + soldInt <= collectedInt else {
            errorMsg = "Broken + Sold cannot exceed total collected"
            withAnimation { showError = true }
            return
        }

        if let existing = record {
            var updated = existing
            updated.date = date
            updated.collected = collectedInt
            updated.broken = brokenInt
            updated.sold = soldInt
            updated.notes = notes
            updated.flockId = selectedFlockId
            eggVM.updateRecord(updated)
        } else {
            let newRecord = EggRecord(
                date: date, flockId: selectedFlockId,
                collected: collectedInt, broken: brokenInt, sold: soldInt, notes: notes
            )
            eggVM.addRecord(newRecord)
        }
        presentationMode.wrappedValue.dismiss()
    }
}
