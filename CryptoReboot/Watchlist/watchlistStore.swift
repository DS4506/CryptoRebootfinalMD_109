import Foundation

final class WatchlistStore: ObservableObject {
    private let key = "watchlistSymbols"
    @Published var symbols: [String] {
        didSet { persist() }
    }

    init() {
        let saved = UserDefaults.standard.stringArray(forKey: key) ?? ["BTC","ETH","SOL"]
        symbols = Array(saved.prefix(4))
    }

    func setFromCSV(_ csv: String) {
        let parts = csv
            .uppercased()
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        symbols = Array(parts.prefix(4))
    }

    private func persist() {
        UserDefaults.standard.set(symbols, forKey: key)
    }
}
