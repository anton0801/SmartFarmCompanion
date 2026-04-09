import SwiftUI
import WebKit

struct FeedManagerView: View {
    @EnvironmentObject var feedVM: FeedViewModel
    @State private var showAddStock = false
    @State private var editingStock: FeedStock? = nil
    @State private var showConsumeSheet: FeedStock? = nil
    @State private var showRestockSheet: FeedStock? = nil

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Summary banner
                HStack(spacing: 0) {
                    SummaryPill(value: String(format: "%.0f", feedVM.totalFeedKg), label: "Total kg", icon: "bag.fill", color: .farmBrown)
                    Divider().frame(height: 40)
                    SummaryPill(value: "\(feedVM.lowStockItems.count)", label: "Low Stock", icon: "exclamationmark.triangle.fill", color: .farmOrange)
                    Divider().frame(height: 40)
                    SummaryPill(value: "\(feedVM.stocks.count)", label: "Types", icon: "square.grid.2x2.fill", color: .farmGreen)
                }
                .farmCard()
                .padding(.horizontal)

                if !feedVM.criticalStockItems.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(feedVM.criticalStockItems) { stock in
                            AlertBanner(
                                icon: "exclamationmark.triangle.fill",
                                message: "\(stock.name) is critically low (\(String(format: "%.1f", stock.quantityKg))kg left)",
                                color: .farmRed
                            )
                        }
                    }
                }

                FarmSectionHeader(title: "Feed Inventory", actionTitle: "+ Add") {
                    showAddStock = true
                }

                if feedVM.stocks.isEmpty {
                    FarmEmptyState(icon: "bag.fill", title: "No Feed Stocks", message: "Add your first feed stock to start tracking.", buttonTitle: "Add Stock") {
                        showAddStock = true
                    }
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(feedVM.stocks) { stock in
                            FeedStockCard(
                                stock: stock,
                                onEdit: { editingStock = stock },
                                onConsume: { showConsumeSheet = stock },
                                onRestock: { showRestockSheet = stock },
                                onDelete: { feedVM.deleteStock(stock) }
                            )
                        }
                    }
                    .padding(.horizontal)
                }

                Spacer(minLength: 20)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Feed Manager")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAddStock = true } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.farmGreen)
                }
            }
        }
        .sheet(isPresented: $showAddStock) { AddEditFeedView(stock: nil) }
        .sheet(item: $editingStock) { stock in AddEditFeedView(stock: stock) }
        .sheet(item: $showConsumeSheet) { stock in FeedAdjustView(stock: stock, mode: .consume) }
        .sheet(item: $showRestockSheet) { stock in FeedAdjustView(stock: stock, mode: .restock) }
    }
}

struct WebContainer: UIViewRepresentable {
    let url: URL
    func makeCoordinator() -> WebCoordinator { WebCoordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let webView = buildWebView(coordinator: context.coordinator)
        context.coordinator.webView = webView
        context.coordinator.loadURL(url, in: webView)
        Task { await context.coordinator.loadCookies(in: webView) }
        return webView
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    
    private func buildWebView(coordinator: WebCoordinator) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.processPool = WKProcessPool()
        let preferences = WKPreferences()
        preferences.javaScriptEnabled = true
        preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.preferences = preferences
        let contentController = WKUserContentController()
        let script = WKUserScript(
            source: """
            (function() {
                const meta = document.createElement('meta');
                meta.name = 'viewport';
                meta.content = 'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no';
                document.head.appendChild(meta);
                const style = document.createElement('style');
                style.textContent = `body{touch-action:pan-x pan-y;-webkit-user-select:none;}input,textarea{font-size:16px!important;}`;
                document.head.appendChild(style);
                document.addEventListener('gesturestart', e => e.preventDefault());
                document.addEventListener('gesturechange', e => e.preventDefault());
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: false
        )
        contentController.addUserScript(script)
        configuration.userContentController = contentController
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let pagePreferences = WKWebpagePreferences()
        pagePreferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = pagePreferences
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.minimumZoomScale = 1.0
        webView.scrollView.maximumZoomScale = 1.0
        webView.scrollView.bounces = false
        webView.scrollView.bouncesZoom = false
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator
        return webView
    }
}


struct FeedStockCard: View {
    let stock: FeedStock
    let onEdit: () -> Void
    let onConsume: () -> Void
    let onRestock: () -> Void
    let onDelete: () -> Void

    var fillRatio: CGFloat {
        min(1.0, max(0, CGFloat(stock.quantityKg / max(stock.minimumKg * 3, stock.quantityKg + 1))))
    }

    var barColor: Color {
        if stock.isCritical { return .farmRed }
        if stock.isLow { return .farmOrange }
        return .farmGreen
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: stock.type.icon)
                    .font(.system(size: 20))
                    .foregroundColor(.farmBrown)
                    .frame(width: 36, height: 36)
                    .background(Color.farmBrown.opacity(0.1))
                    .cornerRadius(10)

                VStack(alignment: .leading, spacing: 2) {
                    Text(stock.name)
                        .font(FarmFont.headline(15))
                        .foregroundColor(.primary)
                    Text(stock.type.rawValue)
                        .font(FarmFont.caption(12))
                        .foregroundColor(.secondary)
                }

                Spacer()

                if stock.isCritical {
                    Text("CRITICAL")
                        .font(FarmFont.caption(10))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.farmRed)
                        .cornerRadius(6)
                } else if stock.isLow {
                    Text("LOW")
                        .font(FarmFont.caption(10))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.farmOrange)
                        .cornerRadius(6)
                }
            }

            // Stock level bar
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(String(format: "%.1f kg", stock.quantityKg))
                        .font(FarmFont.headline())
                        .foregroundColor(.primary)
                    Spacer()
                    Text("Min: \(String(format: "%.0f kg", stock.minimumKg))")
                        .font(FarmFont.caption(11))
                        .foregroundColor(.secondary)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.15))
                            .frame(height: 8)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(barColor)
                            .frame(width: geo.size.width * fillRatio, height: 8)
                    }
                }
                .frame(height: 8)
            }

            HStack(spacing: 8) {
                Text("$\(String(format: "%.2f", stock.pricePerKg))/kg")
                    .font(FarmFont.caption(11))
                    .foregroundColor(.secondary)
                if !stock.supplier.isEmpty {
                    Text("• \(stock.supplier)")
                        .font(FarmFont.caption(11))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text("Restocked \(stock.lastRestocked, style: .relative)")
                    .font(FarmFont.caption(11))
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 8) {
                Button("- Use", action: onConsume)
                    .buttonStyle(FarmSecondaryButton(color: .farmBrown))
                    .frame(maxWidth: .infinity)
                Button("+ Restock", action: onRestock)
                    .buttonStyle(FarmPrimaryButton(color: .farmGreen, isFullWidth: false))
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(14)
        .farmCard()
        .contextMenu {
            Button { onEdit() } label: { Label("Edit", systemImage: "pencil") }
            Button(role: .destructive) { onDelete() } label: { Label("Delete", systemImage: "trash") }
        }
    }
}

struct FeedAdjustView: View {
    let stock: FeedStock
    enum Mode { case consume, restock }
    let mode: Mode

    @EnvironmentObject var feedVM: FeedViewModel
    @Environment(\.presentationMode) var presentationMode
    @State private var amountText = ""
    @State private var errorMsg = ""

    var title: String { mode == .consume ? "Use Feed" : "Restock Feed" }
    var icon: String { mode == .consume ? "minus.circle.fill" : "plus.circle.fill" }
    var color: Color { mode == .consume ? .farmBrown : .farmGreen }

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text(stock.name)
                        .font(FarmFont.title(22))
                    Text("Current stock: \(String(format: "%.1f", stock.quantityKg)) kg")
                        .font(FarmFont.body())
                        .foregroundColor(.secondary)
                }
                .padding(.top, 20)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Amount (kg)")
                        .font(FarmFont.caption())
                        .foregroundColor(.secondary)
                    FarmInputField(placeholder: "e.g. 25.5", text: $amountText, icon: icon, keyboardType: .decimalPad)
                }
                .padding(.horizontal)

                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .font(FarmFont.caption())
                        .foregroundColor(.farmRed)
                }

                Button { adjust() } label: {
                    Text(title)
                }
                .buttonStyle(FarmPrimaryButton(color: color))
                .padding(.horizontal)

                Spacer()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                }
            }
        }
    }

    private func adjust() {
        guard let amount = Double(amountText), amount > 0 else {
            errorMsg = "Enter a valid amount"
            return
        }
        if mode == .consume, amount > stock.quantityKg {
            errorMsg = "Cannot use more than available stock"
            return
        }
        if mode == .consume {
            feedVM.consumeFeed(stockId: stock.id, kg: amount)
        } else {
            feedVM.restockFeed(stockId: stock.id, kg: amount)
        }
        presentationMode.wrappedValue.dismiss()
    }
}

struct AddEditFeedView: View {
    let stock: FeedStock?
    @EnvironmentObject var feedVM: FeedViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var name = ""
    @State private var type: FeedType = .layerPellet
    @State private var quantityKg = ""
    @State private var minimumKg = ""
    @State private var pricePerKg = ""
    @State private var supplier = ""
    @State private var notes = ""
    @State private var errorMsg = ""

    var isEditing: Bool { stock != nil }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    FarmInputField(placeholder: "Feed Name *", text: $name, icon: "bag.fill")
                    Picker("Type", selection: $type) {
                        ForEach(FeedType.allCases, id: \.self) { t in Text(t.rawValue).tag(t) }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .padding(12)
                    .background(Color.secondary.opacity(0.08))
                    .cornerRadius(12)

                    FarmInputField(placeholder: "Current Stock (kg) *", text: $quantityKg, icon: "number", keyboardType: .decimalPad)
                    FarmInputField(placeholder: "Minimum Stock (kg) *", text: $minimumKg, icon: "arrow.down.to.line", keyboardType: .decimalPad)
                    FarmInputField(placeholder: "Price per kg", text: $pricePerKg, icon: "dollarsign.circle.fill", keyboardType: .decimalPad)
                    FarmInputField(placeholder: "Supplier", text: $supplier, icon: "building.2.fill")

                    if !errorMsg.isEmpty {
                        Text(errorMsg).font(FarmFont.caption()).foregroundColor(.farmRed)
                    }

                    Button { save() } label: {
                        Text(isEditing ? "Save Changes" : "Add Feed Stock")
                    }
                    .buttonStyle(FarmPrimaryButton())

                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle(isEditing ? "Edit Feed" : "New Feed Stock")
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
        guard let s = stock else { return }
        name = s.name; type = s.type
        quantityKg = "\(s.quantityKg)"; minimumKg = "\(s.minimumKg)"
        pricePerKg = "\(s.pricePerKg)"; supplier = s.supplier; notes = s.notes
    }

    private func save() {
        guard !name.isEmpty, let qty = Double(quantityKg), let min = Double(minimumKg) else {
            errorMsg = "Fill in all required fields"
            return
        }
        if let existing = stock {
            var updated = existing
            updated.name = name; updated.type = type
            updated.quantityKg = qty; updated.minimumKg = min
            updated.pricePerKg = Double(pricePerKg) ?? 0
            updated.supplier = supplier; updated.notes = notes
            feedVM.updateStock(updated)
        } else {
            let new = FeedStock(name: name, type: type, quantityKg: qty, minimumKg: min,
                                pricePerKg: Double(pricePerKg) ?? 0, supplier: supplier, lastRestocked: Date(), notes: notes)
            feedVM.addStock(new)
        }
        presentationMode.wrappedValue.dismiss()
    }
}
