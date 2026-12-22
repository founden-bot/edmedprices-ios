import SwiftUI

struct AboutView: View {
    @EnvironmentObject private var prices: Prices

    var body: some View {
        List {
            Section {
                Text("What US online clinics and pharmacies charge for ED medicines when you pay cash, side by side.")
            }
            Section("Before you order") {
                Text("Talk to a doctor or pharmacist before taking any ED medicine. This app compares prices. It does not say which medicine or dose suits you.")
                Text("FDA's labels say never to take these medicines with nitrates, such as nitroglycerin for chest pain: blood pressure can fall to an unsafe level.")
                ForEach(["sildenafil", "tadalafil", "vardenafil", "avanafil"], id: \.self) { medicine in
                    Link("\(medicine.sentenceStart): side effects and warnings", destination: Brand.page("/drugs/\(medicine)", from: "about"))
                }
            }
            Section("Where the prices come from") {
                Text("Each price is read on the seller's own page and carries the day it was read. A price per dose is the seller's own figure, or its charge divided by the doses it buys.")
                Text("Compounded products are marked. FDA does not approve them.")
                if !prices.feed.readOn.isEmpty {
                    HStack { Text("Latest price read"); Spacer(); Text(dayWords(prices.feed.readOn)).foregroundStyle(.secondary) }
                }
                Link("How we compare", destination: Brand.page("/methodology", from: "about"))
            }
            Section("Who we are") {
                Text("EDmedPrices.com is an independent price comparison. It is not a clinic, a pharmacy or a medical provider, and sells nothing itself.")
                Link("edmedprices.com", destination: Brand.page("/", from: "about"))
                Link("Contact us", destination: Brand.page("/contact", from: "about"))
            }
            Section("Privacy") {
                Text("No account, no ads and no tracking in this app. What you filter, save and set a reminder for stays on this iPhone.")
                Link("Privacy policy", destination: URL(string: "https://edmedprices.com/legal/privacy")!)
            }
        }
        .navigationTitle("About")
    }
}
