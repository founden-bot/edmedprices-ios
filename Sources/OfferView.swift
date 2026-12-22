import SwiftUI

/// One product at one seller: its price, what it is, who it serves, and the way to its page.
struct OfferView: View {
    @EnvironmentObject private var prices: Prices
    @EnvironmentObject private var saved: SavedPrices
    @Environment(\.openURL) private var openURL
    let offer: Offer
    let choice: Choice
    @State private var doses = 8

    /// The current price of this product, when the feed has moved since the list was drawn.
    private var now: Offer { prices.offer(offer.id) ?? offer }

    var body: some View {
        List {
            Section {
                HStack(spacing: 14) {
                    SellerMark(slug: now.seller, name: now.sellerName, size: 52)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(now.sellerName).font(.headline)
                        Text(now.product).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
                VStack(alignment: .leading, spacing: 4) {
                    Text(now.headlineLine).font(.title2.weight(.semibold)).monospacedDigit()
                    if now.figure != nil, now.figure != now.price { Text(now.price).font(.subheadline) }
                    if now.visitFeeUsd > 0 { Text("Plus a \(usd(now.visitFeeUsd)) online visit").font(.subheadline) }
                    Text("Read on the seller's page \(dayWords(now.readOn))").font(.footnote).foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            Section {
                Button { openURL(Brand.page(for: now, state: choice.state, from: "offer")) } label: {
                    Text("See this price").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            } footer: {
                Text("Opens \(now.sellerName) on edmedprices.com, with its fees, terms and how to order. Prices can change, so check the total before you pay.")
            }
            Section("What it is") {
                Text(now.details)
                switch now.kind {
                case "compounded":
                    Text("Made by a pharmacy for each prescription. FDA does not approve compounded products or check them before they are sold.")
                case "generic":
                    Text("An FDA-approved generic: the same active ingredient and strength as the brand.")
                case "brand":
                    Text("The brand-name product, approved by FDA.")
                default:
                    Text("Sold without a prescription.")
                }
                if now.kind != "otc" {
                    Text(now.prescription ? "The seller includes an online visit. A licensed clinician decides whether to prescribe." : "A pharmacy price: you need a prescription from your own doctor or an online visit first.")
                }
                Text(serves)
                if let medicine = prices.medicine(now.medicine), let guide = medicine.guide {
                    Link("Side effects and warnings", destination: Brand.page(guide, from: "offer_guide"))
                }
            }
            if let perDose = now.perDose {
                Section {
                    Stepper("\(doses) doses a month", value: $doses, in: 1...30)
                    figure("A month", perDose * Double(doses))
                    figure("A year", perDose * Double(doses) * 12)
                } header: {
                    Text("What it adds up to")
                } footer: {
                    Text("At this price per dose. Sellers ship fixed quantities, so your order can be larger.")
                }
            }
            let others = prices.others(now)
            if !others.isEmpty {
                Section("More at \(now.sellerName)") {
                    ForEach(others) { other in
                        NavigationLink(value: other) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(other.headlineLine).font(.headline).monospacedDigit()
                                Text(other.product).font(.subheadline)
                                Text(other.figure == nil || other.figure == other.price ? other.kindWords : other.price).font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(now.sellerName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { saved.toggle(now) } label: {
                    Label(saved.contains(now) ? "Saved" : "Save", systemImage: saved.contains(now) ? "bookmark.fill" : "bookmark")
                }
            }
        }
    }

    private var serves: String {
        if let state = choice.state, !now.statesUnknown, !now.notIn.contains(state) {
            return now.unstated.contains(state) ? "The seller does not say whether it serves \(States.name(state)). Check before you order." : "The seller says it serves \(States.name(state))."
        }
        if now.statesUnknown { return "The seller does not list the states it serves. Check yours before you order." }
        if now.notIn.isEmpty { return now.unstated.isEmpty ? "The seller says it serves every state." : "Available in most states. Set yours in Filter to check it." }
        return "Not available in " + now.notIn.map(States.name).formatted(.list(type: .and).locale(Locale(identifier: "en_US"))) + "."
    }

    private func figure(_ label: String, _ value: Double) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text((now.isStarting ? "from " : "") + usd((value * 100).rounded() / 100)).font(.body.weight(.semibold)).monospacedDigit()
        }
    }
}
