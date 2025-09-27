import SwiftUI
import CoreData

struct EditHoldingsListView: View {
    @Environment(\.managedObjectContext) private var context

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Holding.buyAt, ascending: false)],
        animation: .default
    )
    private var holdings: FetchedResults<Holding>

    var body: some View {
        List {
            ForEach(holdings, id: \.objectID) { h in
                HStack {
                    VStack(alignment: .leading) {
                        Text(h.symbol).font(.headline)
                        Text(h.buyAt, style: .date).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(h.buyPrice, format: .currency(code: "USD")).monospacedDigit()
                }
                .padding(.vertical, 6)
            }
            .onDelete(perform: delete)
        }
        .navigationTitle("Edit Holdings")
        .toolbar { EditButton() }
    }

    private func delete(at offsets: IndexSet) {
        offsets.map { holdings[$0] }.forEach(context.delete)
        try? context.save()
    }
}

#if DEBUG
struct EditHoldingsListView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView { ThemeView { EditHoldingsListView() } }
            .environment(\.managedObjectContext, {
                Persistence.seedPreviewData()
                return Persistence.previewContainer.viewContext
            }())
            .preferredColorScheme(.dark)
    }
}
#endif
