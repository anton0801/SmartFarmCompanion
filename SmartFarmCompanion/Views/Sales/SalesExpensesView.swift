import SwiftUI

// MARK: - Sales Tracker
struct SalesTrackerView: View {
    @EnvironmentObject var salesVM: SalesViewModel
    @EnvironmentObject var flockVM: FlockViewModel
    @State private var showAdd = false
    @State private var editingRecord: SaleRecord? = nil
    @State private var selectedPeriod: Period = .month

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Revenue summary
                RevenueSummaryCard(vm: salesVM, period: $selectedPeriod)
                    .padding(.horizontal)

                // Revenue by type
                FarmSectionHeader(title: "By Category")
                RevenueByCategoryChart(vm: salesVM, period: selectedPeriod)
                    .padding(.horizontal)

                // Records
                FarmSectionHeader(title: "Sales Records", actionTitle: "+ Add") { showAdd = true }

                if salesVM.records.isEmpty {
                    FarmEmptyState(icon: "dollarsign.circle.fill", title: "No Sales Yet", message: "Log your first sale.", buttonTitle: "Add Sale") { showAdd = true }
                } else {
                    LazyVStack(spacing: 8) {
                        ForEach(salesVM.records.sorted { $0.date > $1.date }) { record in
                            SaleRow(record: record, currencySymbol: "$")
                                .onTapGesture { editingRecord = record }
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        salesVM.deleteRecord(record)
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
        .navigationTitle("Sales")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: {
                    Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundColor(.farmGreen)
                }
            }
        }
        .sheet(isPresented: $showAdd) { AddEditSaleView(record: nil) }
        .sheet(item: $editingRecord) { r in AddEditSaleView(record: r) }
    }
}

struct RevenueSummaryCard: View {
    let vm: SalesViewModel
    @Binding var period: Period

    var body: some View {
        VStack(spacing: 12) {
            Picker("Period", selection: $period) {
                Text("This Week").tag(Period.week)
                Text("This Month").tag(Period.month)
                Text("This Year").tag(Period.year)
            }
            .pickerStyle(SegmentedPickerStyle())

            HStack(spacing: 0) {
                VStack {
                    Text("$\(String(format: "%.2f", vm.totalRevenue(in: period)))")
                        .font(FarmFont.number(28))
                        .foregroundColor(.farmBlue)
                    Text("Total Revenue")
                        .font(FarmFont.caption(11))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                Divider().frame(height: 50)
                VStack {
                    Text("$\(String(format: "%.2f", vm.revenue(by: .eggs, period: period)))")
                        .font(FarmFont.headline(18))
                        .foregroundColor(.farmYellow)
                    Text("Egg Sales")
                        .font(FarmFont.caption(11))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(16)
        .farmCard()
    }
}

struct RevenueByCategoryChart: View {
    let vm: SalesViewModel
    let period: Period

    var body: some View {
        HStack(spacing: 16) {
            ForEach(SaleType.allCases, id: \.self) { type in
                let rev = vm.revenue(by: type, period: period)
                if rev > 0 {
                    VStack(spacing: 6) {
                        Image(systemName: type.icon)
                            .font(.system(size: 18))
                            .foregroundColor(.farmBlue)
                        Text("$\(String(format: "%.0f", rev))")
                            .font(FarmFont.caption(12))
                            .foregroundColor(.primary)
                        Text(type.rawValue)
                            .font(FarmFont.caption(10))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(10)
                    .background(Color.farmBlue.opacity(0.07))
                    .cornerRadius(10)
                }
            }
        }
        .padding(14)
        .farmCard()
    }
}

struct SaleRow: View {
    let record: SaleRecord
    let currencySymbol: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: record.type.icon)
                .font(.system(size: 18))
                .foregroundColor(.farmBlue)
                .frame(width: 36, height: 36)
                .background(Color.farmBlue.opacity(0.1))
                .cornerRadius(10)

            VStack(alignment: .leading, spacing: 2) {
                Text(record.type.rawValue)
                    .font(FarmFont.body(14))
                    .foregroundColor(.primary)
                HStack(spacing: 6) {
                    Text(record.date, style: .date)
                    if !record.buyer.isEmpty { Text("• \(record.buyer)") }
                }
                .font(FarmFont.caption(11))
                .foregroundColor(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(currencySymbol)\(String(format: "%.2f", record.total))")
                    .font(FarmFont.headline())
                    .foregroundColor(.farmBlue)
                Text("\(String(format: "%.0f", record.quantity)) \(record.unit)")
                    .font(FarmFont.caption(11))
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .farmCard()
    }
}

struct AddEditSaleView: View {
    let record: SaleRecord?
    @EnvironmentObject var salesVM: SalesViewModel
    @EnvironmentObject var flockVM: FlockViewModel
    @Environment(\.presentationMode) var presentationMode
    @AppStorage("currencySymbol") var currencySymbol: String = "$"

    @State private var date = Date()
    @State private var type: SaleType = .eggs
    @State private var quantity = ""
    @State private var unit = "dozen"
    @State private var pricePerUnit = ""
    @State private var buyer = ""
    @State private var notes = ""
    @State private var errorMsg = ""

    var isEditing: Bool { record != nil }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: .date)
                        .padding().farmCard()

                    Picker("Sale Type", selection: $type) {
                        ForEach(SaleType.allCases, id: \.self) { t in
                            Text("\(t.rawValue)").tag(t)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())

                    FarmInputField(placeholder: "Quantity *", text: $quantity, icon: "number", keyboardType: .decimalPad)
                    FarmInputField(placeholder: "Unit (e.g. dozen, kg, head)", text: $unit, icon: "tag.fill")
                    FarmInputField(placeholder: "Price per unit (\(currencySymbol)) *", text: $pricePerUnit, icon: "dollarsign.circle.fill", keyboardType: .decimalPad)
                    FarmInputField(placeholder: "Buyer / Customer", text: $buyer, icon: "person.fill")
                    TextEditor(text: $notes)
                        .frame(minHeight: 60)
                        .font(FarmFont.body())
                        .padding(8)
                        .background(Color.secondary.opacity(0.08))
                        .cornerRadius(12)

                    if !errorMsg.isEmpty {
                        Text(errorMsg).font(FarmFont.caption()).foregroundColor(.farmRed)
                    }

                    if let qty = Double(quantity), let price = Double(pricePerUnit) {
                        Text("Total: \(currencySymbol)\(String(format: "%.2f", qty * price))")
                            .font(FarmFont.headline())
                            .foregroundColor(.farmBlue)
                    }

                    Button { save() } label: {
                        Text(isEditing ? "Save Changes" : "Log Sale")
                    }
                    .buttonStyle(FarmPrimaryButton(color: .farmBlue))

                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle(isEditing ? "Edit Sale" : "New Sale")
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
        date = r.date; type = r.type
        quantity = "\(r.quantity)"; unit = r.unit
        pricePerUnit = "\(r.pricePerUnit)"; buyer = r.buyer; notes = r.notes
    }

    private func save() {
        guard let qty = Double(quantity), qty > 0, let price = Double(pricePerUnit), price >= 0 else {
            errorMsg = "Enter valid quantity and price"
            return
        }
        if let existing = record {
            var u = existing; u.date = date; u.type = type; u.quantity = qty
            u.unit = unit; u.pricePerUnit = price; u.buyer = buyer; u.notes = notes
            salesVM.updateRecord(u)
        } else {
            salesVM.addRecord(SaleRecord(date: date, type: type, quantity: qty, unit: unit,
                                         pricePerUnit: price, buyer: buyer, notes: notes))
        }
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Expenses View
struct ExpensesView: View {
    @EnvironmentObject var expensesVM: ExpensesViewModel
    @State private var showAdd = false
    @State private var editingRecord: ExpenseRecord? = nil
    @State private var selectedPeriod: Period = .month

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Summary
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(periodLabel) Expenses")
                            .font(FarmFont.caption())
                            .foregroundColor(.secondary)
                        Text("$\(String(format: "%.2f", expensesVM.totalExpenses(in: selectedPeriod)))")
                            .font(FarmFont.number(32))
                            .foregroundColor(.farmOrange)
                    }
                    Spacer()
                    Picker("Period", selection: $selectedPeriod) {
                        Text("Week").tag(Period.week)
                        Text("Month").tag(Period.month)
                        Text("Year").tag(Period.year)
                    }
                    .pickerStyle(MenuPickerStyle())
                }
                .padding(16)
                .farmCard()
                .padding(.horizontal)

                // By category
                FarmSectionHeader(title: "By Category")
                ExpenseByCategoryView(vm: expensesVM, period: selectedPeriod)
                    .padding(.horizontal)

                // Records
                FarmSectionHeader(title: "Expense Records", actionTitle: "+ Add") { showAdd = true }

                if expensesVM.records.isEmpty {
                    FarmEmptyState(icon: "creditcard.fill", title: "No Expenses", message: "Start tracking your farm expenses.", buttonTitle: "Add Expense") { showAdd = true }
                } else {
                    LazyVStack(spacing: 8) {
                        ForEach(expensesVM.records.sorted { $0.date > $1.date }) { record in
                            ExpenseRow(record: record)
                                .onTapGesture { editingRecord = record }
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        expensesVM.deleteRecord(record)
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
        .navigationTitle("Expenses")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: {
                    Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundColor(.farmGreen)
                }
            }
        }
        .sheet(isPresented: $showAdd) { AddEditExpenseView(record: nil) }
        .sheet(item: $editingRecord) { r in AddEditExpenseView(record: r) }
    }

    var periodLabel: String {
        switch selectedPeriod {
        case .week: return "This Week's"
        case .month: return "This Month's"
        case .year: return "This Year's"
        }
    }
}

struct ExpenseByCategoryView: View {
    let vm: ExpensesViewModel
    let period: Period
    @State private var appeared = false

    var items: [(ExpenseCategory, Double)] { vm.expensesByCategory(period: period) }
    var total: Double { items.reduce(0) { $0 + $1.1 } }

    var body: some View {
        VStack(spacing: 8) {
            ForEach(items, id: \.0) { cat, amount in
                let ratio = total > 0 ? CGFloat(amount / total) : 0
                HStack(spacing: 10) {
                    Image(systemName: cat.icon)
                        .foregroundColor(cat.color)
                        .frame(width: 28)
                    Text(cat.rawValue)
                        .font(FarmFont.caption(13))
                        .foregroundColor(.primary)
                        .frame(width: 80, alignment: .leading)
                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(cat.color.opacity(0.7))
                            .frame(width: appeared ? geo.size.width * ratio : 0, height: 8)
                            .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.05), value: appeared)
                    }
                    .frame(height: 8)
                    Text("$\(String(format: "%.0f", amount))")
                        .font(FarmFont.caption(12))
                        .foregroundColor(.secondary)
                        .frame(width: 60, alignment: .trailing)
                }
            }
        }
        .padding(14)
        .farmCard()
        .onAppear { appeared = true }
    }
}

struct ExpenseRow: View {
    let record: ExpenseRecord

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: record.category.icon)
                .font(.system(size: 18))
                .foregroundColor(record.category.color)
                .frame(width: 36, height: 36)
                .background(record.category.color.opacity(0.1))
                .cornerRadius(10)
            VStack(alignment: .leading, spacing: 2) {
                Text(record.description)
                    .font(FarmFont.body(14))
                    .foregroundColor(.primary)
                HStack(spacing: 6) {
                    Text(record.date, style: .date)
                    if !record.vendor.isEmpty { Text("• \(record.vendor)") }
                }
                .font(FarmFont.caption(11))
                .foregroundColor(.secondary)
            }
            Spacer()
            Text("$\(String(format: "%.2f", record.amount))")
                .font(FarmFont.headline())
                .foregroundColor(.farmOrange)
        }
        .padding(12)
        .farmCard()
    }
}

struct AddEditExpenseView: View {
    let record: ExpenseRecord?
    @EnvironmentObject var expensesVM: ExpensesViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var date = Date()
    @State private var category: ExpenseCategory = .feed
    @State private var amount = ""
    @State private var description = ""
    @State private var vendor = ""
    @State private var notes = ""
    @State private var errorMsg = ""

    var isEditing: Bool { record != nil }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: .date)
                        .padding().farmCard()

                    Picker("Category", selection: $category) {
                        ForEach(ExpenseCategory.allCases, id: \.self) { c in
                            Text(c.rawValue).tag(c)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .padding(12)
                    .background(Color.secondary.opacity(0.08))
                    .cornerRadius(12)

                    FarmInputField(placeholder: "Amount ($) *", text: $amount, icon: "dollarsign.circle.fill", keyboardType: .decimalPad)
                    FarmInputField(placeholder: "Description *", text: $description, icon: "text.alignleft")
                    FarmInputField(placeholder: "Vendor / Supplier", text: $vendor, icon: "building.2.fill")

                    if !errorMsg.isEmpty {
                        Text(errorMsg).font(FarmFont.caption()).foregroundColor(.farmRed)
                    }

                    Button { save() } label: {
                        Text(isEditing ? "Save Changes" : "Add Expense")
                    }
                    .buttonStyle(FarmPrimaryButton(color: .farmOrange))

                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle(isEditing ? "Edit Expense" : "New Expense")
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
        date = r.date; category = r.category; amount = "\(r.amount)"
        description = r.description; vendor = r.vendor; notes = r.notes
    }

    private func save() {
        guard let amt = Double(amount), amt > 0, !description.isEmpty else {
            errorMsg = "Enter a valid amount and description"
            return
        }
        if let existing = record {
            var u = existing; u.date = date; u.category = category; u.amount = amt
            u.description = description; u.vendor = vendor; u.notes = notes
            expensesVM.updateRecord(u)
        } else {
            expensesVM.addRecord(ExpenseRecord(date: date, category: category, amount: amt,
                                               description: description, vendor: vendor, notes: notes))
        }
        presentationMode.wrappedValue.dismiss()
    }
}
