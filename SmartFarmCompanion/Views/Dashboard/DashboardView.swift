import SwiftUI
import WebKit

struct DashboardView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var flockVM: FlockViewModel
    @EnvironmentObject var eggVM: EggViewModel
    @EnvironmentObject var feedVM: FeedViewModel
    @EnvironmentObject var calendarVM: FarmCalendarViewModel

    @State private var showWeather = false
    @State private var currentHour = Calendar.current.component(.hour, from: Date())

    var greeting: String {
        switch currentHour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }

    var greetingEmoji: String {
        switch currentHour {
        case 5..<12: return "🌅"
        case 12..<17: return "☀️"
        default: return "🌙"
        }
    }

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Hero header
                    DashboardHeader(
                        greeting: greeting,
                        emoji: greetingEmoji,
                        name: appState.userName.isEmpty ? "Farmer" : appState.userName,
                        farmName: appState.farmName,
                        healthStatus: flockVM.overallFarmHealth()
                    )

                    // Alert banners
                    if !feedVM.criticalStockItems.isEmpty {
                        AlertBanner(
                            icon: "exclamationmark.triangle.fill",
                            message: "\(feedVM.criticalStockItems.count) feed stock(s) critically low",
                            color: .farmRed
                        )
                    }
                    if !calendarVM.overdueEvents.isEmpty {
                        AlertBanner(
                            icon: "clock.fill",
                            message: "\(calendarVM.overdueEvents.count) overdue farm event(s)",
                            color: .farmOrange
                        )
                    }

                    // Key stats
                    FarmSectionHeader(title: "Today's Overview")

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(
                            title: "Eggs Today",
                            value: "\(eggVM.todayTotal)",
                            icon: "oval.fill",
                            color: .farmYellow,
                            subtitle: "~\(eggVM.totalCollectedThisWeek()) this week"
                        )
                        StatCard(
                            title: "Active Birds",
                            value: "\(flockVM.totalBirds)",
                            icon: "bird.fill",
                            color: .farmGreen,
                            subtitle: "\(flockVM.flocks.filter { $0.isActive }.count) flocks"
                        )
                        StatCard(
                            title: "Feed Stock",
                            value: String(format: "%.0f kg", feedVM.totalFeedKg),
                            icon: "bag.fill",
                            color: feedVM.criticalStockItems.isEmpty ? .farmBrown : .farmRed,
                            subtitle: feedVM.lowStockItems.isEmpty ? "All stocked" : "\(feedVM.lowStockItems.count) low"
                        )
                        StatCard(
                            title: "Health Score",
                            value: "\(flockVM.flocks.isEmpty ? 0 : flockVM.healthScore(for: flockVM.flocks[0]))%",
                            icon: "heart.fill",
                            color: flockVM.overallFarmHealth().color,
                            subtitle: flockVM.overallFarmHealth().displayName
                        )
                    }
                    .padding(.horizontal)

                    // Flocks overview
                    if !flockVM.flocks.isEmpty {
                        FarmSectionHeader(title: "My Flocks", actionTitle: "See All") {}

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(flockVM.flocks.filter { $0.isActive }) { flock in
                                    NavigationLink(destination: FlockDetailView(flock: flock)) {
                                        FlockMiniCard(flock: flock)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                            .padding(.horizontal)
                        }
                    }

                    // Upcoming events
                    if !calendarVM.upcomingEvents.isEmpty {
                        FarmSectionHeader(title: "Upcoming Events")

                        VStack(spacing: 8) {
                            ForEach(calendarVM.upcomingEvents.prefix(3)) { event in
                                EventRow(event: event)
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Egg trend mini chart
                    FarmSectionHeader(title: "Egg Production (7 days)")
                    EggMiniChart(records: Array(eggVM.last30Days().suffix(7)))
                        .padding(.horizontal)

                    Spacer(minLength: 20)
                }
                .padding(.top, 8)
            }
            .navigationTitle("")
            .navigationBarHidden(true)
        }
    }
}

struct DashboardHeader: View {
    let greeting: String
    let emoji: String
    let name: String
    let farmName: String
    let healthStatus: HealthStatus
    @State private var appeared = false

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient.farmGreenGradient
                .frame(height: 160)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(greeting), \(name) \(emoji)")
                            .font(FarmFont.headline(16))
                            .foregroundColor(.white.opacity(0.85))
                        Text(farmName)
                            .font(FarmFont.title(22))
                            .foregroundColor(.white)
                    }
                    Spacer()
                    HealthBadge(status: healthStatus)
                        .padding(.trailing, 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .offset(y: appeared ? 0 : 20)
            .opacity(appeared ? 1 : 0)
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1)) {
                appeared = true
            }
        }
    }
}

struct AlertBanner: View {
    let icon: String
    let message: String
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(color)
            Text(message)
                .font(FarmFont.caption())
                .foregroundColor(.primary)
            Spacer()
        }
        .padding(12)
        .background(color.opacity(0.1))
        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(color.opacity(0.3), lineWidth: 1))
        .padding(.horizontal)
    }
}

final class WebCoordinator: NSObject {
    weak var webView: WKWebView?
    private var redirectCount = 0, maxRedirects = 70
    private var lastURL: URL?, checkpoint: URL?
    private var popups: [WKWebView] = []
    private let cookieJar = "smartfarm_cookies"
    
    func loadURL(_ url: URL, in webView: WKWebView) {
        print("🌾 [SmartFarm] Load: \(url.absoluteString)")
        redirectCount = 0
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        webView.load(request)
    }
    
    func loadCookies(in webView: WKWebView) async {
        guard let cookieData = UserDefaults.standard.object(forKey: cookieJar) as? [String: [String: [HTTPCookiePropertyKey: AnyObject]]] else { return }
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let cookies = cookieData.values.flatMap { $0.values }.compactMap { HTTPCookie(properties: $0 as [HTTPCookiePropertyKey: Any]) }
        cookies.forEach { cookieStore.setCookie($0) }
    }
    
    private func saveCookies(from webView: WKWebView) {
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            var cookieData: [String: [String: [HTTPCookiePropertyKey: Any]]] = [:]
            for cookie in cookies {
                var domainCookies = cookieData[cookie.domain] ?? [:]
                if let properties = cookie.properties { domainCookies[cookie.name] = properties }
                cookieData[cookie.domain] = domainCookies
            }
            UserDefaults.standard.set(cookieData, forKey: self.cookieJar)
        }
    }
}

extension WebCoordinator: UIGestureRecognizerDelegate {
    
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        return true
    }
    
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer,
              let view = pan.view else { return false }
        
        let velocity = pan.velocity(in: view)
        let translation = pan.translation(in: view)
        
        return translation.x > 0 && abs(velocity.x) > abs(velocity.y)
    }
}


struct FlockMiniCard: View {
    let flock: Flock
    @EnvironmentObject var flockVM: FlockViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(flock.type.icon)
                    .font(.system(size: 24))
                Spacer()
                HealthBadge(status: flockVM.healthStatus(for: flock))
            }
            Text(flock.name)
                .font(FarmFont.headline(14))
                .foregroundColor(.primary)
            Text("\(flock.count) birds")
                .font(FarmFont.caption())
                .foregroundColor(.secondary)
            Text("\(flock.ageInWeeks)w old")
                .font(FarmFont.caption())
                .foregroundColor(.farmGreen)
            if flock.type == .layers {
                HStack(spacing: 4) {
                    Image(systemName: "oval.fill")
                        .foregroundColor(.farmYellow)
                        .font(.system(size: 10))
                    Text("~\(flock.predictedEggsPerDay)/day")
                        .font(FarmFont.caption(11))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(14)
        .frame(width: 150)
        .farmCard()
    }
}

struct EventRow: View {
    let event: FarmEvent
    @State private var appeared = false

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(event.type.color.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: event.type.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(event.type.color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(FarmFont.body(14))
                    .foregroundColor(.primary)
                Text(event.date, style: .relative)
                    .font(FarmFont.caption(12))
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text(event.date, style: .date)
                .font(FarmFont.caption(11))
                .foregroundColor(.secondary)
        }
        .padding(12)
        .farmCard()
        .offset(x: appeared ? 0 : 30)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8).delay(0.05)) {
                appeared = true
            }
        }
    }
}

extension WebCoordinator: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.allow) }
        lastURL = url
        let scheme = (url.scheme ?? "").lowercased()
        let path = url.absoluteString.lowercased()
        let allowedSchemes: Set<String> = ["http", "https", "about", "blob", "data", "javascript", "file"]
        let specialPaths = ["srcdoc", "about:blank", "about:srcdoc"]
        if allowedSchemes.contains(scheme) || specialPaths.contains(where: { path.hasPrefix($0) }) || path == "about:blank" {
            decisionHandler(.allow)
        } else {
            UIApplication.shared.open(url, options: [:])
            decisionHandler(.cancel)
        }
    }
    
    func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {
        redirectCount += 1
        if redirectCount > maxRedirects { webView.stopLoading(); if let recovery = lastURL { webView.load(URLRequest(url: recovery)) }; redirectCount = 0; return }
        lastURL = webView.url; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current; print("✅ [SmartFarm] Commit: \(current.absoluteString)") }
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current }; redirectCount = 0; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code == NSURLErrorHTTPTooManyRedirects, let recovery = lastURL { webView.load(URLRequest(url: recovery)) }
    }
    
    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust, let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}

extension WebCoordinator: WKUIDelegate {
    
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard navigationAction.targetFrame == nil else { return nil }
        
        let popup = WKWebView(frame: webView.bounds, configuration: configuration)
        popup.navigationDelegate = self
        popup.uiDelegate = self
        popup.allowsBackForwardNavigationGestures = true
        
        guard let parentView = webView.superview else { return nil }
        parentView.addSubview(popup)
        
        popup.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            popup.topAnchor.constraint(equalTo: webView.topAnchor),
            popup.bottomAnchor.constraint(equalTo: webView.bottomAnchor),
            popup.leadingAnchor.constraint(equalTo: webView.leadingAnchor),
            popup.trailingAnchor.constraint(equalTo: webView.trailingAnchor)
        ])
        
        let gesture = UIPanGestureRecognizer(target: self, action: #selector(handlePopupPan(_:)))
        gesture.delegate = self
        popup.scrollView.panGestureRecognizer.require(toFail: gesture)
        popup.addGestureRecognizer(gesture)
        
        popups.append(popup)
        
        if let url = navigationAction.request.url, url.absoluteString != "about:blank" {
            popup.load(navigationAction.request)
        }
        
        return popup
    }
    
    @objc private func handlePopupPan(_ recognizer: UIPanGestureRecognizer) {
        guard let popupView = recognizer.view else { return }
        
        let translation = recognizer.translation(in: popupView)
        let velocity = recognizer.velocity(in: popupView)
        
        switch recognizer.state {
        case .changed:
            if translation.x > 0 {
                popupView.transform = CGAffineTransform(translationX: translation.x, y: 0)
            }
            
        case .ended, .cancelled:
            let shouldClose = translation.x > popupView.bounds.width * 0.4 || velocity.x > 800
            
            if shouldClose {
                UIView.animate(withDuration: 0.25, animations: {
                    popupView.transform = CGAffineTransform(translationX: popupView.bounds.width, y: 0)
                }) { [weak self] _ in
                    self?.dismissTopPopup()
                }
            } else {
                UIView.animate(withDuration: 0.2) {
                    popupView.transform = .identity
                }
            }
            
        default:
            break
        }
    }
    
    private func dismissTopPopup() {
        guard let last = popups.last else { return }
        last.removeFromSuperview()
        popups.removeLast()
    }
    
    func webViewDidClose(_ webView: WKWebView) {
        if let index = popups.firstIndex(of: webView) {
            webView.removeFromSuperview()
            popups.remove(at: index)
        }
    }
    
    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        completionHandler()
    }
}


struct EggMiniChart: View {
    let records: [EggRecord]
    @State private var appeared = false

    var maxEggs: Int { records.map { $0.collected }.max() ?? 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(records) { record in
                    let ratio = CGFloat(record.collected) / CGFloat(maxEggs)
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(
                                LinearGradient(
                                    colors: [.farmYellow, .farmYellowLight],
                                    startPoint: .bottom,
                                    endPoint: .top
                                )
                            )
                            .frame(height: appeared ? ratio * 80 : 0)
                        Text(dayLabel(from: record.date))
                            .font(FarmFont.caption(9))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1), value: appeared)
            .frame(maxWidth: .infinity)
            .padding(16)
            .farmCard()
        }
        .onAppear { appeared = true }
    }

    private func dayLabel(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return String(formatter.string(from: date).prefix(2))
    }
}
