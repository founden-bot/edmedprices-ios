import SwiftUI

struct CompareView: View {
    @EnvironmentObject private var prices: Prices
    @Binding var choice: Choice
    @State private var medicine = Launch.medicine
    @State private var order = Launch.order
    @State private var path: Offer?
    @State private var opened = false

    private var current: Medicine? { prices.medicine(medicine) }

    var body: some View {
        List {
            Section {
                MedicineChips(medicines: prices.medicines, selected: $medicine)
                    .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            } footer: {
                if let current { Text(current.about).padding(.top, 2) }
            }
            if current?.isCombination == true { combinations } else { sellers }
        }
        .listSectionSpacingCompact()
        .navigationTitle("ED med prices")
        .toolbar { ToolbarItem(placement: .primaryAction) { FilterButton(choice: $choice) } }
        .navigationDestination(for: Offer.self) { OfferView(offer: $0, choice: choice) }
        .navigationDestination(isPresented: $opened) { if let path { OfferView(offer: path, choice: choice) } }
        .refreshable { await prices.refresh(force: true) }
        .onAppear {
            guard Launch.open, path == nil, let first = prices.lines(medicine, choice, order).first?.offer else { return }
            path = first
            opened = true
        }
    }

    @ViewBuilder private var sellers: some View {
        let lines = order == .recommended ? prices.lines(medicine, choice, order) : []
        let lowest = order == .lowest ? prices.lowest(medicine, choice) : []
        Section {
            Picker("Order", selection: $order) { ForEach(Order.allCases) { Text($0.rawValue).tag($0) } }
                .pickerStyle(.segmented)
            ChoiceLine(choice: $choice)
            if lines.isEmpty && lowest.isEmpty { nothing }
        }
        if !lines.isEmpty {
            Section { rows(lines) } header: { Text(lines.count == 1 ? "1 seller" : "\(lines.count) sellers") } footer: { footer }
        }
        ForEach(lowest, id: \.kind) { part in
            Section {
                rows(part.lines)
            } header: {
                Text(part.kind.rawValue)
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text(part.kind.note)
                    if part.kind == lowest.last?.kind { footer }
                }
            }
        }
    }

    private func rows(_ lines: [SellerLine]) -> some View {
        ForEach(lines) { line in
            NavigationLink(value: line.offer) { OfferRow(offer: line.offer, more: line.more) }
        }
    }

    @ViewBuilder private var combinations: some View {
        let groups = prices.groups(choice)
        Section {
            ChoiceLine(choice: $choice)
            if groups.isEmpty { nothing }
            ForEach(groups, id: \.name) { group in
                NavigationLink { GroupView(name: group.name, lines: group.lines, choice: choice) } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(group.name.sentenceStart).font(.body)
                        Text(groupFacts(group.lines)).font(.footnote).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
        } header: {
            Text("By listed ingredients")
        } footer: {
            footer
        }
    }

    private func groupFacts(_ lines: [SellerLine]) -> String {
        let sellers = lines.count == 1 ? lines[0].offer.sellerName : "\(lines.count) sellers"
        guard let lowest = lines.first(where: { $0.offer.cost != nil })?.offer, let figure = lowest.figure else { return sellers }
        let words = figure.replacingOccurrences(of: "from ", with: "").replacingOccurrences(of: "about ", with: "")
        return "\(sellers) · from \(words)"
    }

    private var nothing: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("No seller fits this search").font(.headline)
            Text("Clear a filter to see the sellers it leaves out.").font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Prices for people paying cash, read on each seller's own page. The day is on each price.")
            Text(Brand.partnerLine)
        }
        .padding(.top, 4)
    }
}

/// One ingredient list's products, lowest first.
struct GroupView: View {
    let name: String
    let lines: [SellerLine]
    let choice: Choice

    var body: some View {
        List {
            Section {
                ForEach(lines) { line in NavigationLink(value: line.offer) { OfferRow(offer: line.offer, more: line.more) } }
            } header: {
                Text("Lowest price first")
            } footer: {
                Text("The same listed ingredients do not mean the same doses. Compounded products are not FDA-approved.")
            }
        }
        .navigationTitle(name.sentenceStart)
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension View {
    /// Tighter space between sections where the system offers it (iOS 17).
    @ViewBuilder func listSectionSpacingCompact() -> some View {
        if #available(iOS 17.0, *) { listSectionSpacing(.compact) } else { self }
    }
}
