import Foundation
import UserNotifications

/// A price the reader saved, as it was that day, with an optional refill date.
struct SavedPrice: Codable, Identifiable, Hashable {
    let offer: Offer
    let savedOn: Date
    var refillOn: Date?
    var id: String { offer.id }
}

/// Saved prices and refill dates. They stay on this iPhone.
@MainActor
final class SavedPrices: ObservableObject {
    @Published private(set) var items: [SavedPrice] = []
    private let key = "saved"

    init() {
        if let raw = UserDefaults.standard.data(forKey: key), let saved = try? JSONDecoder().decode([SavedPrice].self, from: raw) { items = saved }
    }

    func contains(_ offer: Offer) -> Bool { items.contains { $0.id == offer.id } }

    func toggle(_ offer: Offer) {
        if contains(offer) { remove(offer.id) } else {
            items.insert(SavedPrice(offer: offer, savedOn: Date(), refillOn: nil), at: 0)
            write()
        }
    }

    func remove(_ id: String) {
        items.removeAll { $0.id == id }
        Reminder.cancel(id)
        write()
    }

    /// Sets the refill date and its reminder. False when notifications are off for this app, so the screen can say so.
    func setRefill(_ id: String, on date: Date?) async -> Bool {
        guard let at = items.firstIndex(where: { $0.id == id }) else { return true }
        items[at].refillOn = date
        write()
        Reminder.cancel(id)
        guard let date else { return true }
        return await Reminder.set(id, refill: date)
    }

    /// The App Store screenshots' own saved list (launch argument -demoSaved), never written to the phone.
    func showDemo(_ offers: [Offer]) {
        let day: TimeInterval = 86_400
        items = offers.enumerated().map { i, offer in
            SavedPrice(offer: offer, savedOn: Date().addingTimeInterval(-6 * day), refillOn: i == 0 ? Date().addingTimeInterval(23 * day) : nil)
        }
    }

    private func write() {
        if let raw = try? JSONEncoder().encode(items) { UserDefaults.standard.set(raw, forKey: key) }
    }
}

/// Refill reminders, five days before and on the day. The words name no medicine and no seller, since a lock screen is read by others.
enum Reminder {
    static let daysBefore = [5, 0]

    static func set(_ id: String, refill: Date) async -> Bool {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return false }
        let calendar = Calendar.current
        for days in daysBefore {
            guard let day = calendar.date(byAdding: .day, value: -days, to: refill) else { continue }
            var parts = calendar.dateComponents([.year, .month, .day], from: day)
            parts.hour = 10
            guard let fire = calendar.date(from: parts), fire > Date() else { continue }
            let content = UNMutableNotificationContent()
            content.title = "Refill reminder"
            content.body = days == 0 ? "A refill you saved is due today." : "A refill you saved is due in \(days) days."
            content.sound = .default
            try? await center.add(UNNotificationRequest(identifier: "\(id)-\(days)", content: content,
                                                        trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
        }
        return true
    }

    static func cancel(_ id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: daysBefore.map { "\(id)-\($0)" })
    }
}
