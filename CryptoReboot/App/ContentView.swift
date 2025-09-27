import SwiftUI
import CoreData

struct ContentView: View {
    @Environment(\.managedObjectContext) private var context

    @StateObject private var watchlist = WatchlistStore()
    @StateObject private var pricesVM = PricesViewModel()

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Holding.buyAt, ascending: false)],
        animation: .default
    )
    private var holdings: FetchedResults<Holding>

    @State private var exporting = false
    @State private var importing = false
    @State private var lastImportError: String?

    var body: some View {
        ThemeView {
            NavigationView {
                VStack(spacing: 0) {
                    watchlistEditor

                    let listView = List {
                        Section(header: headerView) {
                            if pricesVM.isLoading {
                                ProgressView("Refreshing prices")
                                    .frame(maxWidth: .infinity, alignment: .center)
                            } else if let err = pricesVM.errorMessage {
                                VStack(spacing: 8) {
                                    Text(err).foregroundStyle(.red)
                                    Button("Retry") { Task { await pricesVM.refresh(for: watchlist.symbols) } }
                                }
                                .frame(maxWidth: .infinity, alignment: .center)
                            } else if holdings.isEmpty {
                                Text("No holdings yet. Add one with the + button.")
                                    .foregroundStyle(Theme.textSecondary)
                            } else {
                                ForEach(holdings, id: \.objectID) { h in
                                    holdingRow(h)
                                        .listRowInsets(.init(top: 8, leading: 16, bottom: 8, trailing: 16))
                                        .listRowBackground(Color.clear)
                                        .background(Theme.card.cornerRadius(16))
                                }
                            }
                        }
                    }

                    if #available(iOS 16.0, *) {
                        listView.scrollContentBackground(.hidden)
                    } else {
                        listView
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .navigationTitle("CryptoMagic")
                .toolbar {
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        Button { exporting = true } label: { Label("Export", systemImage: "square.and.arrow.up") }
                        Button { importing = true } label: { Label("Import", systemImage: "square.and.arrow.down") }
                        NavigationLink { EditHoldingsListView() } label: {
                            Label("Edit", systemImage: "slider.horizontal.3")
                        }
                    }
                }
                .onChange(of: watchlist.symbols) { _ in Task { await pricesVM.refresh(for: watchlist.symbols) } }
                .task { await pricesVM.refresh(for: watchlist.symbols) }
                .fileExporter(
                    isPresented: $exporting,
                    document: makeExportDoc(),
                    contentType: .json,
                    defaultFilename: "holdings_export"
                ) { result in
                    if case .failure(let e) = result { lastImportError = e.localizedDescription }
                }
                .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                    do {
                        let url = try result.get()
                        importFromJSON(url: url)        // <- now non-throwing
                    } catch {
                        lastImportError = error.localizedDescription
                    }
                }
                .alert("Import / Export", isPresented: .constant(lastImportError != nil)) {
                    Button("OK") { lastImportError = nil }
                } message: { Text(lastImportError ?? "") }
            }
        }
    }

    // MARK: subviews

    private var headerView: some View {
        HStack {
            Text("Holdings").font(.headline).foregroundStyle(Theme.textPrimary)
            Spacer()
            NavigationLink { AddHoldingView() } label: {
                Label("Add", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
        .textCase(nil)
        .listRowInsets(EdgeInsets())
        .padding(.vertical, 4)
    }

    private var watchlistEditor: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Watchlist")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Button { Task { await pricesVM.refresh(for: watchlist.symbols) } } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(watchlist.symbols.isEmpty)
            }
            HStack(spacing: 8) {
                TextField("BTC, ETH, SOL", text: Binding(
                    get: { watchlist.symbols.joined(separator: ",") },
                    set: { watchlist.setFromCSV($0) }
                ))
                .textInputAutocapitalization(.characters)
                .disableAutocorrection(true)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Theme.card.cornerRadius(12))

                Button {
                    watchlist.symbols.removeAll()
                } label: {
                    Label("Clear", systemImage: "xmark.circle")
                }
                .buttonStyle(.bordered)
                .disabled(watchlist.symbols.isEmpty)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private func holdingRow(_ h: Holding) -> some View {
        let q = pricesVM.quote(for: h.symbol)
        let current = q?.price
        let asOf = q?.asOf

        return HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text(h.symbol).font(.headline).foregroundStyle(Theme.textPrimary)
                Text(h.buyAt, style: .date).font(.caption).foregroundStyle(Theme.textSecondary)
                if let note = h.note, !note.isEmpty {
                    Text(note).font(.caption).foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                if let current {
                    Text(current, format: .currency(code: "USD")).monospacedDigit().font(.headline)
                    let (d, pct) = pricesVM.delta(current: current, buy: h.buyPrice)
                    HStack(spacing: 6) {
                        Image(systemName: d >= 0 ? "arrow.up.right" : "arrow.down.right")
                            .foregroundStyle(d >= 0 ? Theme.accent : Theme.red)
                        Text(d, format: .currency(code: "USD"))
                            .foregroundStyle(d >= 0 ? Theme.accent : Theme.red)
                            .monospacedDigit()
                        Text(pct, format: .percent.precision(.fractionLength(2)))
                            .foregroundStyle(d >= 0 ? Theme.accent : Theme.red)
                            .monospacedDigit()
                    }
                    if let asOf {
                        Text(asOf, style: .time).font(.caption2).foregroundStyle(Theme.textSecondary)
                    }
                } else {
                    Text("—").foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .padding(12)
    }

    // MARK: import / export

    private func makeExportDoc() -> HoldingsJSONDocument {
        let fmt = ISO8601DateFormatter()
        let items = holdings.map { h -> HoldingTransfer in
            let q = pricesVM.quote(for: h.symbol)
            return HoldingTransfer(
                symbol: h.symbol,
                buyPrice: h.buyPrice,
                buyAtISO: fmt.string(from: h.buyAt),
                currentPrice: q?.price,
                currentAtISO: q.map { fmt.string(from: $0.asOf) },
                note: h.note
            )
        }
        return HoldingsJSONDocument(items: items)
    }

    /// Non-throwing helper: handle errors internally and show as alert.
    private func importFromJSON(url: URL) {
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            let items = try decoder.decode([HoldingTransfer].self, from: data)

            let fmt = ISO8601DateFormatter()
            for t in items {
                guard let dt = fmt.date(from: t.buyAtISO) else { continue }
                if let existing = holdings.first(where: { $0.symbol == t.symbol && $0.buyAt == dt }) {
                    existing.buyPrice = t.buyPrice
                    existing.note = t.note
                } else {
                    let h = Holding(context: context)
                    h.id = UUID()
                    h.symbol = t.symbol
                    h.buyPrice = t.buyPrice
                    h.buyAt = dt
                    h.note = t.note
                }
            }
            try context.save()
        } catch {
            lastImportError = error.localizedDescription
        }
    }
}

#if DEBUG
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ThemeView {
            ContentView()
                .environment(\.managedObjectContext, {
                    Persistence.seedPreviewData()
                    return Persistence.previewContainer.viewContext
                }())
        }
        .preferredColorScheme(.dark)
    }
}
#endif
