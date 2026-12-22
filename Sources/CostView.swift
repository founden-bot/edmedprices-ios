import SwiftUI

/// What a number of doses a month adds up to at every seller, lowest first.
struct CostView: View {
    @EnvironmentObject private var prices: Prices
    @Binding var choice: Choice
    @State private var medicine = Launch.medicine
    @State private var doses = Launch.value("-doses").flatMap(Int.init) ?? 8

    /// The medicines priced by the dose: a daily plan and a combination are not a number of doses.
    private var medicines: [Medicine] { prices.medicines.filter { !$0.isDaily && !$0.isCombination } }

    private struct Line: Identifiable {
        let offer: Offer
        let month: Double
        var id: String { offer.id }
    }

    private func lines(_ kind: Buying) -> [Line] {
        var seen: Set<String> = []
        return prices.offers(medicine, choice)
            .filter { $0.prescription == kind.included }
            .compactMap { offer in offer.perDose.map { Line(offer: offer, month: $0 * Double(doses)) } }
            .sorted { $0.month < $1.month }
            .filter { seen.insert($0.offer.seller).inserted }
    }

    var body: some View {
        let parts = Buying.allCases.map { (kind: $0, lines: lines($0)) }.filter { !$0.lines.isEmpty }
        List {
            Section {
                MedicineChips(medicines: medicines, selected: $medicine)
                    .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            }
            Section {
                Stepper(value: $doses, in: 1...30) {
                    Text(doses == 1 ? "1 dose a month" : "\(doses) doses a month").font(.headline)
                }
                ChoiceLine(choice: $choice)
            } footer: {
                Text("How many doses you use is between you and your clinician. This only adds up the price.")
            }
            if parts.isEmpty {
                Section { Text("No seller with a price per dose fits this search.").foregroundStyle(.secondary) }
            }
            ForEach(parts, id: \.kind) { part in
                Section {
                    ForEach(part.lines) { line in
                        NavigationLink(value: line.offer) {
                            OfferRow(offer: line.offer, figure: money(line.offer, line.month) + " a month", note: note(line))
                        }
                    }
                } header: {
                    Text(part.kind.rawValue)
                } footer: {
                    Text(part.kind.note + " Lowest first: the price of one dose times the doses you chose. Sellers ship fixed quantities, so an order can be larger.")
                }
            }
            if let daily = prices.lines("daily-tadalafil", choice, .lowest).first?.offer, let cost = daily.cost, medicine == "tadalafil" {
                Section("Taken every day instead") {
                    NavigationLink(value: daily) {
                        OfferRow(offer: daily, figure: money(daily, cost) + " a month", note: "Low-dose tadalafil every day · " + daily.kindWords)
                    }
                }
            }
        }
        .listSectionSpacingCompact()
        .navigationTitle("Monthly cost")
        .toolbar { ToolbarItem(placement: .primaryAction) { FilterButton(choice: $choice) } }
        .navigationDestination(for: Offer.self) { OfferView(offer: $0, choice: choice) }
        .refreshable { await prices.refresh(force: true) }
    }

    private func money(_ offer: Offer, _ value: Double) -> String {
        (offer.isStarting ? "from " : "") + usd((value * 100).rounded() / 100)
    }

    private func note(_ line: Line) -> String {
        var parts = ["\(money(line.offer, line.month * 12)) a year", line.offer.kindWords]
        if line.offer.visitFeeUsd > 0 { parts.append("plus a \(usd(line.offer.visitFeeUsd)) visit") }
        return parts.joined(separator: " · ")
    }
}
