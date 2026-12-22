import Foundation

enum Order: String, CaseIterable, Identifiable {
    case recommended = "Recommended", lowest = "Lowest price"
    var id: String { rawValue }
}

enum Buying: String, CaseIterable, Identifiable {
    case visit = "Prescription included", pharmacy = "With your own prescription"
    var id: String { rawValue }
    var included: Bool { self == .visit }
    var note: String {
        self == .visit ? "Online clinics. The price includes the visit, and a clinician decides whether to prescribe." : "Pharmacies that fill a prescription you already have."
    }
}

/// One seller in a list: the offer that stands for it, and how many more it has here.
struct SellerLine: Identifiable, Hashable {
    let offer: Offer
    let more: Int
    var id: String { offer.id }
}

/// Every price the app shows. The copy inside the app opens with no connection; the current one is read from edmedprices.com when there is one.
@MainActor
final class Prices: ObservableObject {
    @Published private(set) var feed: Feed
    private var refreshedAt: Date?

    init() {
        feed = Prices.bundled() ?? Feed(version: Feed.known, readOn: "", medicines: [], offers: [])
        if let kept = Prices.kept(), kept.readOn >= feed.readOn { feed = kept }
    }

    var medicines: [Medicine] { feed.medicines }
    func medicine(_ id: String) -> Medicine? { feed.medicines.first { $0.id == id } }
    func offer(_ id: String) -> Offer? { feed.offers.first { $0.id == id } }

    func offers(_ medicine: String, _ choice: Choice) -> [Offer] {
        feed.offers.filter { $0.medicine == medicine && choice.keeps($0) }
    }

    /// One line per seller, so one pharmacy's pack sizes never fill the screen. The feed is in the Recommended order already.
    func lines(_ medicine: String, _ choice: Choice, _ order: Order) -> [SellerLine] {
        Prices.perSeller(order == .lowest ? Prices.lowestFirst(offers(medicine, choice)) : offers(medicine, choice))
    }

    /// Lowest first, as the two things a reader can buy: a price with the online visit and prescription in it, and a pharmacy's price for a
    /// prescription he already has. One list of both would set a pharmacy's $0.06 against prices that include a clinician.
    func lowest(_ medicine: String, _ choice: Choice) -> [(kind: Buying, lines: [SellerLine])] {
        let all = Prices.lowestFirst(offers(medicine, choice))
        return Buying.allCases.map { kind in (kind, Prices.perSeller(all.filter { $0.prescription == kind.included })) }.filter { !$0.lines.isEmpty }
    }

    /// Combination products by their listed ingredients: a price is only ever set against one with the same list.
    func groups(_ choice: Choice) -> [(name: String, lines: [SellerLine])] {
        let all = offers("combination", choice)
        var names: [String] = []
        for offer in all { if let group = offer.group, !names.contains(group) { names.append(group) } }
        return names.map { name in (name, Prices.perSeller(Prices.lowestFirst(all.filter { $0.group == name }))) }
            .sorted { $0.lines.count > $1.lines.count }
    }

    /// The same seller's other prices for this medicine.
    func others(_ offer: Offer) -> [Offer] {
        Prices.lowestFirst(feed.offers.filter { $0.medicine == offer.medicine && $0.seller == offer.seller && $0.id != offer.id && $0.group == offer.group })
    }

    static func lowestFirst(_ offers: [Offer]) -> [Offer] {
        offers.enumerated().sorted { a, b in
            switch (a.element.cost, b.element.cost) {
            case let (x?, y?): return x == y ? a.offset < b.offset : x < y
            case (_?, nil): return true
            case (nil, _?): return false
            default: return a.offset < b.offset
            }
        }.map(\.element)
    }

    private static func perSeller(_ offers: [Offer]) -> [SellerLine] {
        let counts = Dictionary(grouping: offers, by: \.seller).mapValues(\.count)
        var seen: Set<String> = []
        return offers.compactMap { seen.insert($0.seller).inserted ? SellerLine(offer: $0, more: (counts[$0.seller] ?? 1) - 1) : nil }
    }

    func refresh(force: Bool = false) async {
        if !force, let refreshedAt, Date().timeIntervalSince(refreshedAt) < 3600 { return }
        var request = URLRequest(url: URL(string: "https://edmedprices.com/api/v1/app")!, timeoutInterval: 20)
        request.setValue("EDmedPrices-iOS/1.0 (com.edmedprices.app)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        guard let (raw, response) = try? await URLSession.shared.data(for: request), (response as? HTTPURLResponse)?.statusCode == 200,
              let fresh = try? JSONDecoder().decode(Feed.self, from: raw), fresh.version == Feed.known, fresh.offers.count > 50 else { return }
        feed = fresh
        refreshedAt = Date()
        try? raw.write(to: Prices.file, options: .atomic)
    }

    private static var file: URL { FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("feed.json") }
    private static func kept() -> Feed? {
        guard let raw = try? Data(contentsOf: file), let feed = try? JSONDecoder().decode(Feed.self, from: raw), feed.version == Feed.known else { return nil }
        return feed
    }
    private static func bundled() -> Feed? {
        guard let url = Bundle.main.url(forResource: "feed", withExtension: "json"), let raw = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Feed.self, from: raw)
    }
}
