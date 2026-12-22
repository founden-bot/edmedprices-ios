import SwiftUI

@main
struct EDmedPricesApp: App {
    @StateObject private var prices = Prices()
    @StateObject private var saved = SavedPrices()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(prices)
                .environmentObject(saved)
                .tint(Brand.blue)
        }
    }
}

enum AppTab: Hashable { case compare, cost, saved, about }

struct RootView: View {
    @EnvironmentObject private var prices: Prices
    @EnvironmentObject private var saved: SavedPrices
    @Environment(\.scenePhase) private var phase
    @State private var tab: AppTab = Launch.tab
    @State private var choice = Launch.choice

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { CompareView(choice: $choice) }
                .tabItem { Label("Compare", systemImage: "list.bullet") }
                .tag(AppTab.compare)
            NavigationStack { CostView(choice: $choice) }
                .tabItem { Label("Cost", systemImage: "dollarsign.circle") }
                .tag(AppTab.cost)
            NavigationStack { SavedView(browse: { tab = .compare }) }
                .tabItem { Label("Saved", systemImage: "bookmark") }
                .tag(AppTab.saved)
            NavigationStack { AboutView() }
                .tabItem { Label("About", systemImage: "info.circle") }
                .tag(AppTab.about)
        }
        .onChange(of: choice) { $0.save() }
        .onChange(of: phase) { if $0 == .active { Task { await prices.refresh() } } }
        .task {
            if Launch.demoSaved { saved.showDemo(Launch.demoOffers(prices)) }
            await prices.refresh()
        }
    }
}

enum Brand {
    /// The brand blue (#1769E8), for buttons and what is selected only; every word stays in the system's own ink.
    static let blue = Color(red: 0x17 / 255, green: 0x69 / 255, blue: 0xE8 / 255)
    static let partnerLine = "Some of the links are from our partners. We might earn a commission if you click one."

    /// A page of edmedprices.com, marked as opened from this app.
    static func page(_ path: String, from place: String, _ extra: [URLQueryItem] = []) -> URL {
        var parts = URLComponents(string: "https://edmedprices.com" + path)!
        parts.queryItems = extra + [
            URLQueryItem(name: "utm_source", value: "ios_app"),
            URLQueryItem(name: "utm_medium", value: "app"),
            URLQueryItem(name: "utm_campaign", value: place),
        ]
        return parts.url!
    }

    /// The seller's page on edmedprices.com with this product chosen.
    static func page(for offer: Offer, state: String?, from place: String) -> URL {
        page("/providers/\(offer.seller)", from: place,
             [URLQueryItem(name: "offer", value: offer.id)] + (state.map { [URLQueryItem(name: "offer_state", value: $0)] } ?? []))
    }
}

/// Launch arguments for the App Store screenshots: -tab cost -medicine tadalafil -lowest -approved -state TX -open -demoSaved
enum Launch {
    static let args = ProcessInfo.processInfo.arguments
    static func value(_ flag: String) -> String? {
        guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    static var tab: AppTab {
        switch value("-tab") {
        case "cost": return .cost
        case "saved": return .saved
        case "about": return .about
        default: return .compare
        }
    }
    static var medicine: String { value("-medicine") ?? "sildenafil" }
    static var order: Order { args.contains("-lowest") ? .lowest : .recommended }
    static var choice: Choice {
        var choice = Choice.load()
        if let state = value("-state") { choice.state = state }
        if args.contains("-approved") { choice.approvedOnly = true }
        if args.contains("-included") { choice.prescription = .included }
        return choice
    }
    static var open: Bool { args.contains("-open") }
    static var demoSaved: Bool { args.contains("-demoSaved") }
    @MainActor static func demoOffers(_ prices: Prices) -> [Offer] {
        ["sildenafil", "daily-tadalafil", "tadalafil"].compactMap { prices.lines($0, Choice(), .recommended).first?.offer }
    }
}
