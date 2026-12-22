import SwiftUI

struct SavedView: View {
    @EnvironmentObject private var prices: Prices
    @EnvironmentObject private var saved: SavedPrices
    let browse: () -> Void
    @State private var editing: SavedPrice?

    var body: some View {
        List {
            if saved.items.isEmpty {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Save a price to follow it").font(.headline)
                        Text("Saved prices show whether they went up or down since you saved them. Add a refill date and your iPhone reminds you, without naming the medicine.")
                            .font(.subheadline).foregroundStyle(.secondary)
                        Button("Browse prices", action: browse).buttonStyle(.borderedProminent).padding(.top, 4)
                    }
                    .padding(.vertical, 8)
                }
            }
            ForEach(saved.items) { item in
                Section {
                    NavigationLink(value: prices.offer(item.id) ?? item.offer) {
                        OfferRow(offer: prices.offer(item.id) ?? item.offer, note: change(item))
                    }
                    .swipeActions(allowsFullSwipe: false) { remove(item) }
                    Button { editing = item } label: {
                        Label(item.refillOn.map { "Refill due \(dayWords($0))" } ?? "Add a refill reminder", systemImage: "bell")
                    }
                    .swipeActions(allowsFullSwipe: false) { remove(item) }
                }
            }
            if !saved.items.isEmpty {
                Section {} footer: { Text("Swipe left to remove one. Saved prices and dates stay on this iPhone.") }
            }
        }
        .listSectionSpacingCompact()
        .navigationTitle("Saved")
        .navigationDestination(for: Offer.self) { OfferView(offer: $0, choice: Choice.load()) }
        .refreshable { await prices.refresh(force: true) }
        .sheet(item: $editing) { RefillSheet(item: $0) }
    }

    private func remove(_ item: SavedPrice) -> some View {
        Button("Remove", role: .destructive) { saved.remove(item.id) }
    }

    private func change(_ item: SavedPrice) -> String {
        guard let now = prices.offer(item.id) else { return "No longer listed. Saved \(dayWords(item.savedOn))" }
        if now.price == item.offer.price { return "Same price as when you saved it, \(dayWords(item.savedOn))" }
        guard let was = item.offer.cost, let cost = now.cost, was != cost else { return "Was \(item.offer.headline) on \(dayWords(item.savedOn))" }
        return "\(cost < was ? "Down" : "Up") from \(item.offer.headline) on \(dayWords(item.savedOn))"
    }
}

struct RefillSheet: View {
    @EnvironmentObject private var saved: SavedPrices
    @Environment(\.dismiss) private var dismiss
    let item: SavedPrice
    @State private var date: Date
    @State private var blocked = false

    init(item: SavedPrice) {
        self.item = item
        _date = State(initialValue: item.refillOn ?? Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Refill due", selection: $date, in: Date()..., displayedComponents: .date)
                } footer: {
                    Text("You are reminded five days before and on the day, at 10 in the morning. The reminder names no medicine and no seller.")
                }
                if item.refillOn != nil {
                    Section {
                        Button("Remove the reminder", role: .destructive) {
                            Task { _ = await saved.setRefill(item.id, on: nil); dismiss() }
                        }
                    }
                }
            }
            .navigationTitle("Refill reminder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task { if await saved.setRefill(item.id, on: date) { dismiss() } else { blocked = true } }
                    }
                }
            }
            .alert("Notifications are off", isPresented: $blocked) {
                Button("OK") { dismiss() }
            } message: {
                Text("The date is saved. To be reminded, allow notifications for EDmedPrices in the Settings app.")
            }
        }
        .presentationDetents([.medium])
    }
}
