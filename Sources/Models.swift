import Foundation

/// What edmedprices.com's public feed says (https://edmedprices.com/api/v1/app). The app carries a copy and reads the current one.
struct Feed: Codable {
    static let known = 1
    let version: Int
    let readOn: String
    let medicines: [Medicine]
    let offers: [Offer]
}

struct Medicine: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let short: String
    let unit: String
    let about: String
    let page: String

    /// "Sildenafil", for a chip or a title.
    var title: String { short.sentenceStart }
    /// "generic Viagra", the words in the name's brackets.
    var known: String? {
        guard let open = name.firstIndex(of: "("), let close = name.lastIndex(of: ")"), open < close else { return nil }
        return String(name[name.index(after: open)..<close])
    }
    /// The site's page on the medicine itself: what it is, its side effects and FDA's warnings. None for a mix of several.
    var guide: String? { isCombination ? nil : "/drugs/" + (isDaily ? "tadalafil" : id) }
    var isCombination: Bool { id == "combination" }
    var isDaily: Bool { unit == "month" }
}

struct Offer: Codable, Identifiable, Hashable {
    let id: String
    let medicine: String
    let seller: String
    let sellerName: String
    let product: String
    let kind: String
    let kindWords: String
    let details: String
    let price: String
    let figure: String?
    let cost: Double?
    let perDose: Double?
    let prescription: Bool
    let visitFeeUsd: Double
    let group: String?
    let notIn: [String]
    let unstated: [String]
    let statesUnknown: Bool
    let readOn: String

    var isApproved: Bool { kind == "generic" || kind == "brand" }
    var isStarting: Bool { price.lowercased().hasPrefix("from") }
    /// The figure sellers are compared by, else the price as the seller states it.
    var headline: String { figure ?? price }
    /// The same at the start of a line: "About $2.27 a dose".
    var headlineLine: String { headline.sentenceStart }
}

/// What the reader is looking for. It stays on the phone.
struct Choice: Codable, Equatable {
    enum Prescription: String, Codable, CaseIterable, Identifiable {
        case any, included, have
        var id: String { rawValue }
        var words: String {
            switch self {
            case .any: return "Any"
            case .included: return "I need one"
            case .have: return "I have one"
            }
        }
    }
    var state: String?
    var approvedOnly = false
    var prescription = Prescription.any

    func keeps(_ offer: Offer) -> Bool {
        if let state, offer.notIn.contains(state) { return false }
        if approvedOnly && !offer.isApproved { return false }
        switch prescription {
        case .any: return true
        case .included: return offer.prescription
        case .have: return !offer.prescription
        }
    }

    var isEmpty: Bool { state == nil && !approvedOnly && prescription == .any }
    /// "Ohio, FDA-approved only, prescription included"
    var words: String {
        var parts: [String] = []
        if let state { parts.append(States.name(state)) }
        if approvedOnly { parts.append("FDA-approved only") }
        if prescription == .included { parts.append("prescription included") }
        if prescription == .have { parts.append("you have a prescription") }
        return parts.joined(separator: ", ")
    }

    static let key = "choice"
    static func load() -> Choice {
        guard let raw = UserDefaults.standard.data(forKey: key), let saved = try? JSONDecoder().decode(Choice.self, from: raw) else { return Choice() }
        return saved
    }
    func save() {
        if let raw = try? JSONEncoder().encode(self) { UserDefaults.standard.set(raw, forKey: Choice.key) }
    }
}

enum States {
    static let all: [(code: String, name: String)] = [
        ("AL", "Alabama"), ("AK", "Alaska"), ("AZ", "Arizona"), ("AR", "Arkansas"), ("CA", "California"), ("CO", "Colorado"), ("CT", "Connecticut"),
        ("DE", "Delaware"), ("DC", "District of Columbia"), ("FL", "Florida"), ("GA", "Georgia"), ("HI", "Hawaii"), ("ID", "Idaho"), ("IL", "Illinois"),
        ("IN", "Indiana"), ("IA", "Iowa"), ("KS", "Kansas"), ("KY", "Kentucky"), ("LA", "Louisiana"), ("ME", "Maine"), ("MD", "Maryland"),
        ("MA", "Massachusetts"), ("MI", "Michigan"), ("MN", "Minnesota"), ("MS", "Mississippi"), ("MO", "Missouri"), ("MT", "Montana"), ("NE", "Nebraska"),
        ("NV", "Nevada"), ("NH", "New Hampshire"), ("NJ", "New Jersey"), ("NM", "New Mexico"), ("NY", "New York"), ("NC", "North Carolina"),
        ("ND", "North Dakota"), ("OH", "Ohio"), ("OK", "Oklahoma"), ("OR", "Oregon"), ("PA", "Pennsylvania"), ("PR", "Puerto Rico"), ("RI", "Rhode Island"),
        ("SC", "South Carolina"), ("SD", "South Dakota"), ("TN", "Tennessee"), ("TX", "Texas"), ("UT", "Utah"), ("VT", "Vermont"), ("VA", "Virginia"),
        ("WA", "Washington"), ("WV", "West Virginia"), ("WI", "Wisconsin"), ("WY", "Wyoming"),
    ]
    private static let names = Dictionary(uniqueKeysWithValues: all.map { ($0.code, $0.name) })
    static func name(_ code: String) -> String { names[code] ?? code }
}

extension String {
    /// With its first letter raised: "from $4 a dose" as "From $4 a dose".
    var sentenceStart: String { prefix(1).uppercased() + dropFirst() }
}

func usd(_ value: Double) -> String {
    let whole = value.rounded() == value
    let format = NumberFormatter()
    format.numberStyle = .decimal
    format.locale = Locale(identifier: "en_US")
    format.minimumFractionDigits = whole ? 0 : 2
    format.maximumFractionDigits = whole ? 0 : 2
    return "$" + (format.string(from: NSNumber(value: value)) ?? String(value))
}

/// "2026-12-21" as "Dec 21, 2026".
func dayWords(_ iso: String) -> String {
    let read = DateFormatter()
    read.locale = Locale(identifier: "en_US_POSIX")
    read.dateFormat = "yyyy-MM-dd"
    guard let date = read.date(from: iso) else { return iso }
    return dayWords(date)
}
func dayWords(_ date: Date) -> String {
    let write = DateFormatter()
    write.locale = Locale(identifier: "en_US")
    write.dateFormat = "MMM d, yyyy"
    return write.string(from: date)
}
