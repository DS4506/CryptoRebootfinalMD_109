import Foundation

@MainActor
final class PricesViewModel: ObservableObject {
    @Published var quotes: [PriceQuote] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let api: APIClient

    init() {
        // If the API key is missing, network calls will set an error message.
        self.api = (try? APIClient()) ?? { fatalError("Missing FREECRYPTO_API_KEY in Info.plist.") }()
    }

    func refresh(for symbols: [String]) async {
        guard !symbols.isEmpty else {
            quotes = []
            errorMessage = nil
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            let q = try await api.quotes(for: symbols)
            quotes = q.sorted { $0.symbol < $1.symbol }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Network error"
        }
        isLoading = false
    }

    func quote(for symbol: String) -> PriceQuote? {
        quotes.first { $0.symbol.caseInsensitiveCompare(symbol) == .orderedSame }
    }

    func delta(current: Double, buy: Double) -> (Double, Double) {
        let d = current - buy
        let pct = buy == 0 ? 0 : d / buy
        return (d, pct)
    }
}
