import SwiftUI
import UIKit

/// The seller's own mark on a white tile, or its first letters when it has none here.
struct SellerMark: View {
    let slug: String
    let name: String
    var size: CGFloat = 40

    private var image: UIImage? { UIImage(named: "logo-\(slug).png") }
    private var letters: String {
        let words = name.split { " ./-(".contains($0) }.prefix(2)
        return words.compactMap(\.first).map(String.init).joined().uppercased()
    }

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFit().padding(size * 0.1).background(Color.white)
            } else {
                Text(letters).font(.system(size: size * 0.36, weight: .semibold)).foregroundStyle(.secondary)
                    .frame(width: size, height: size).background(Color(.tertiarySystemFill))
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous).strokeBorder(Color(.separator), lineWidth: 0.5))
        .accessibilityHidden(true)
    }
}

/// One seller's line: who, what, how much.
struct OfferRow: View {
    let offer: Offer
    var more = 0
    /// A figure of the screen's own in place of the compared one ("$32 a month").
    var figure: String?
    var note: String?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            SellerMark(slug: offer.seller, name: offer.sellerName)
            VStack(alignment: .leading, spacing: 3) {
                Text(offer.sellerName).font(.subheadline).foregroundStyle(.secondary)
                Text(figure ?? offer.headline).font(.headline).monospacedDigit()
                Text(offer.product).font(.subheadline).lineLimit(2)
                Text(note ?? facts).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private var facts: String {
        var parts = [offer.kindWords, offer.prescription ? "prescription included" : "needs a prescription"]
        if offer.kind == "otc" { parts[1] = "no prescription needed" }
        if more > 0 { parts.append("\(more) more here") }
        return parts.joined(separator: " · ")
    }
}

/// The medicines as a row of chips.
struct MedicineChips: View {
    let medicines: [Medicine]
    @Binding var selected: String

    var body: some View {
        ScrollViewReader { scroller in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(medicines) { medicine in
                        let on = medicine.id == selected
                        Button { selected = medicine.id } label: {
                            Text(medicine.title).font(.subheadline.weight(on ? .semibold : .regular))
                                .padding(.horizontal, 14).padding(.vertical, 8)
                                .background(Capsule().fill(on ? Brand.blue : Color(.secondarySystemGroupedBackground)))
                                .foregroundStyle(on ? Color.white : Color.primary)
                        }
                        .buttonStyle(.plain)
                        .id(medicine.id)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 20)
            }
            .onAppear { scroller.scrollTo(selected, anchor: .center) }
            .onChange(of: selected) { id in withAnimation { scroller.scrollTo(id, anchor: .center) } }
        }
    }
}

/// The reader's state, FDA approval and prescription.
struct FilterSheet: View {
    @Binding var choice: Choice
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Your state", selection: $choice.state) {
                        Text("Any state").tag(String?.none)
                        ForEach(States.all, id: \.code) { Text($0.name).tag(String?.some($0.code)) }
                    }
                    .pickerStyle(.navigationLink)
                } footer: {
                    Text("Leaves out sellers that say they do not serve your state.")
                }
                Section {
                    Toggle("FDA-approved only", isOn: $choice.approvedOnly)
                } footer: {
                    Text("Brand names and FDA-approved generics. Leaves out compounded products, which FDA does not approve.")
                }
                Section {
                    Picker("Prescription", selection: $choice.prescription) {
                        ForEach(Choice.Prescription.allCases) { Text($0.words).tag($0) }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Prescription")
                } footer: {
                    Text("An online clinic includes the visit and, if it is right for you, the prescription. A pharmacy fills one you already have.")
                }
                if !choice.isEmpty {
                    Section { Button("Show everything") { choice = Choice() } }
                }
            }
            .navigationTitle("Your search")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

struct FilterButton: View {
    @Binding var choice: Choice
    @State private var open = false

    var body: some View {
        Button { open = true } label: {
            Label("Filter", systemImage: choice.isEmpty ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
        }
        .sheet(isPresented: $open) { FilterSheet(choice: $choice) }
    }
}

/// What the filters leave out, with a way back.
struct ChoiceLine: View {
    @Binding var choice: Choice
    var body: some View {
        if !choice.isEmpty {
            HStack {
                Text(choice.words.prefix(1).uppercased() + choice.words.dropFirst()).font(.footnote).foregroundStyle(.secondary)
                Spacer()
                Button("Clear") { choice = Choice() }.font(.footnote)
            }
        }
    }
}
