import SwiftUI

struct FarmCalendarView: View {
    @EnvironmentObject var calendarVM: FarmCalendarViewModel
    @State private var selectedDate = Date()
    @State private var showAddEvent = false
    @State private var editingEvent: FarmEvent? = nil
    @State private var currentMonth = Date()

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    // Mini calendar
                    CalendarGrid(selectedDate: $selectedDate, currentMonth: $currentMonth, events: calendarVM.events)
                        .padding(.horizontal)

                    // Overdue events
                    if !calendarVM.overdueEvents.isEmpty {
                        FarmSectionHeader(title: "⚠️ Overdue")
                        LazyVStack(spacing: 8) {
                            ForEach(calendarVM.overdueEvents) { event in
                                CalendarEventRow(event: event, onTap: { editingEvent = event },
                                                 onToggle: { calendarVM.toggleComplete(event) },
                                                 onDelete: { calendarVM.deleteEvent(event) })
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Selected day events
                    let dayEvents = calendarVM.eventsFor(date: selectedDate)
                    FarmSectionHeader(
                        title: Calendar.current.isDateInToday(selectedDate) ? "Today" : selectedDate.formatted(date: .abbreviated, time: .omitted),
                        actionTitle: "+ Add"
                    ) { showAddEvent = true }

                    if dayEvents.isEmpty {
                        Text("No events scheduled")
                            .font(FarmFont.body())
                            .foregroundColor(.secondary)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .farmCard()
                            .padding(.horizontal)
                    } else {
                        LazyVStack(spacing: 8) {
                            ForEach(dayEvents) { event in
                                CalendarEventRow(event: event, onTap: { editingEvent = event },
                                                 onToggle: { calendarVM.toggleComplete(event) },
                                                 onDelete: { calendarVM.deleteEvent(event) })
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Upcoming
                    if !calendarVM.upcomingEvents.isEmpty {
                        FarmSectionHeader(title: "Upcoming")
                        LazyVStack(spacing: 8) {
                            ForEach(calendarVM.upcomingEvents) { event in
                                CalendarEventRow(event: event, onTap: { editingEvent = event },
                                                 onToggle: { calendarVM.toggleComplete(event) },
                                                 onDelete: { calendarVM.deleteEvent(event) })
                            }
                        }
                        .padding(.horizontal)
                    }

                    Spacer(minLength: 20)
                }
                .padding(.top, 8)
            }
            .navigationTitle("Farm Calendar")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showAddEvent = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(.farmGreen)
                    }
                }
            }
            .sheet(isPresented: $showAddEvent) {
                AddEditEventView(event: nil, defaultDate: selectedDate)
            }
            .sheet(item: $editingEvent) { event in
                AddEditEventView(event: event, defaultDate: event.date)
            }
        }
    }
}

struct CalendarGrid: View {
    @Binding var selectedDate: Date
    @Binding var currentMonth: Date
    let events: [FarmEvent]

    var calendar: Calendar { Calendar.current }

    var daysInMonth: [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: currentMonth),
              let first = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth)) else { return [] }
        let weekday = calendar.component(.weekday, from: first)
        let padding = (weekday - calendar.firstWeekday + 7) % 7
        var days: [Date?] = Array(repeating: nil, count: padding)
        for i in 0..<range.count {
            days.append(calendar.date(byAdding: .day, value: i, to: first))
        }
        return days
    }

    var monthLabel: String {
        let f = DateFormatter()
        f.dateFormat = "MMMM yyyy"
        return f.string(from: currentMonth)
    }

    let columns = Array(repeating: GridItem(.flexible()), count: 7)
    let weekDays = ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button {
                    currentMonth = calendar.date(byAdding: .month, value: -1, to: currentMonth) ?? currentMonth
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.farmGreen)
                }
                Spacer()
                Text(monthLabel)
                    .font(FarmFont.headline())
                Spacer()
                Button {
                    currentMonth = calendar.date(byAdding: .month, value: 1, to: currentMonth) ?? currentMonth
                } label: {
                    Image(systemName: "chevron.right")
                        .foregroundColor(.farmGreen)
                }
            }

            HStack {
                ForEach(weekDays, id: \.self) { d in
                    Text(d)
                        .font(FarmFont.caption(11))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(Array(daysInMonth.enumerated()), id: \.offset) { _, date in
                    if let date = date {
                        let isToday = calendar.isDateInToday(date)
                        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
                        let hasEvents = !calendarVM_eventsFor(date: date).isEmpty

                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedDate = date
                            }
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(isSelected ? Color.farmGreen : (isToday ? Color.farmYellow.opacity(0.3) : Color.clear))
                                    .frame(width: 34, height: 34)
                                VStack(spacing: 2) {
                                    Text("\(calendar.component(.day, from: date))")
                                        .font(FarmFont.caption(13))
                                        .foregroundColor(isSelected ? .white : .primary)
                                    if hasEvents {
                                        Circle()
                                            .fill(isSelected ? Color.white : Color.farmGreen)
                                            .frame(width: 4, height: 4)
                                    }
                                }
                            }
                        }
                        .frame(height: 40)
                    } else {
                        Color.clear.frame(height: 40)
                    }
                }
            }
        }
        .padding(16)
        .farmCard()
    }

    private func calendarVM_eventsFor(date: Date) -> [FarmEvent] {
        events.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }
}

struct CalendarEventRow: View {
    let event: FarmEvent
    let onTap: () -> Void
    let onToggle: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: event.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(event.isCompleted ? .farmGreen : .secondary)
            }

            ZStack {
                Circle()
                    .fill(event.type.color.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: event.type.icon)
                    .font(.system(size: 14))
                    .foregroundColor(event.type.color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(FarmFont.body(14))
                    .foregroundColor(event.isCompleted ? .secondary : .primary)
                    .strikethrough(event.isCompleted)
                HStack(spacing: 6) {
                    Text(event.date, style: .time)
                    if event.isOverdue {
                        Text("• Overdue")
                            .foregroundColor(.farmRed)
                    }
                }
                .font(FarmFont.caption(11))
                .foregroundColor(.secondary)
            }
            Spacer()
            Text(event.type.rawValue)
                .font(FarmFont.caption(10))
                .foregroundColor(event.type.color)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(event.type.color.opacity(0.12))
                .cornerRadius(6)
        }
        .padding(12)
        .farmCard()
        .opacity(event.isCompleted ? 0.7 : 1.0)
        .onTapGesture { onTap() }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

// MARK: - Add/Edit Event
struct AddEditEventView: View {
    let event: FarmEvent?
    let defaultDate: Date
    @EnvironmentObject var calendarVM: FarmCalendarViewModel
    @EnvironmentObject var flockVM: FlockViewModel
    @Environment(\.presentationMode) var presentationMode
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = true

    @State private var title = ""
    @State private var type: EventType = .other
    @State private var date = Date()
    @State private var notes = ""
    @State private var selectedFlockId: UUID? = nil
    @State private var errorMsg = ""

    var isEditing: Bool { event != nil }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    FarmInputField(placeholder: "Event Title *", text: $title, icon: "calendar")

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Event Type")
                            .font(FarmFont.caption())
                            .foregroundColor(.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(EventType.allCases, id: \.self) { t in
                                    Button {
                                        withAnimation { type = t }
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: t.icon)
                                            Text(t.rawValue)
                                                .font(FarmFont.caption(12))
                                        }
                                        .foregroundColor(type == t ? .white : t.color)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(type == t ? t.color : t.color.opacity(0.1))
                                        .cornerRadius(10)
                                    }
                                }
                            }
                        }
                    }

                    DatePicker("Date & Time", selection: $date, displayedComponents: [.date, .hourAndMinute])
                        .padding()
                        .farmCard()

                    if !flockVM.flocks.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Related Flock (optional)")
                                .font(FarmFont.caption())
                                .foregroundColor(.secondary)
                            Picker("Flock", selection: $selectedFlockId) {
                                Text("All").tag(nil as UUID?)
                                ForEach(flockVM.flocks) { f in
                                    Text(f.name).tag(f.id as UUID?)
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                            .padding(12)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(12)
                        }
                    }

                    TextEditor(text: $notes)
                        .frame(minHeight: 80)
                        .font(FarmFont.body())
                        .padding(8)
                        .background(Color.secondary.opacity(0.08))
                        .cornerRadius(12)
                        .overlay(
                            Text(notes.isEmpty ? "Notes..." : "")
                                .foregroundColor(.secondary)
                                .font(FarmFont.body())
                                .padding(12),
                            alignment: .topLeading
                        )

                    if !errorMsg.isEmpty {
                        Text(errorMsg).font(FarmFont.caption()).foregroundColor(.farmRed)
                    }

                    Button { save() } label: {
                        Text(isEditing ? "Save Changes" : "Schedule Event")
                    }
                    .buttonStyle(FarmPrimaryButton())

                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle(isEditing ? "Edit Event" : "New Event")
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
        if let e = event {
            title = e.title; type = e.type; date = e.date; notes = e.notes; selectedFlockId = e.flockId
        } else {
            date = defaultDate
        }
    }

    private func save() {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMsg = "Please enter an event title"
            return
        }
        if notificationsEnabled {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        }
        if let existing = event {
            var updated = existing
            updated.title = title; updated.type = type; updated.date = date
            updated.notes = notes; updated.flockId = selectedFlockId
            calendarVM.updateEvent(updated)
        } else {
            let newEvent = FarmEvent(title: title, type: type, date: date,
                                    flockId: selectedFlockId, notes: notes)
            calendarVM.addEvent(newEvent, scheduleNotification: notificationsEnabled)
        }
        presentationMode.wrappedValue.dismiss()
    }
}
