import SwiftUI

struct AddHoldingView: View {
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var symbol = ""
    @State private var price: Double = 0
    @State private var date = Date()
    @State private var note = ""

    var body: some View {
        Form {
            Section("Symbol") {
                TextField("BTC", text: $symbol)
                    .textInputAutocapitalization(.characters)
            }
            Section("Buy") {
                TextField("Price", value: $price, format: .number)
                    .keyboardType(.decimalPad)
                DatePicker("Date", selection: $date, displayedComponents: [.date, .hourAndMinute])
            }
            Section("Note") {
                TextField("Optional", text: $note)
            }
            Section {
                Button("Save") { save() }
                    .disabled(symbol.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .navigationTitle("Add Holding")
    }

    private func save() {
        let h = Holding(context: context)
        h.id = UUID()
        h.symbol = symbol.uppercased()
        h.buyPrice = price
        h.buyAt = date
        h.note = note.isEmpty ? nil : note
        try? context.save()
        dismiss()
    }
}

#if DEBUG
struct AddHoldingView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ThemeView { AddHoldingView() }
        }
        .environment(\.managedObjectContext, {
            Persistence.seedPreviewData()
            return Persistence.previewContainer.viewContext
        }())
        .preferredColorScheme(.dark)
    }
}
#endif
