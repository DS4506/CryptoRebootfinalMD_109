import Foundation

enum APIError: LocalizedError {
    case missingKey
    case badURL
    case badStatus(Int)
    case decoding
    case transport(Error)

    var errorDescription: String? {
        switch self {
        case .missingKey: return "API key missing. Add FREECRYPTO_API_KEY to Info.plist."
        case .badURL: return "Could not build request."
        case .badStatus(let c): return "Server returned status \(c)."
        case .decoding: return "Could not decode server response."
        case .transport(let e): return e.localizedDescription
        }
    }
}

struct APIClient {
    private let apiKey: String

    init() throws {
        guard
            let k = Bundle.main.object(forInfoDictionaryKey: "FREECRYPTO_API_KEY") as? String,
            !k.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { throw APIError.missingKey }
        apiKey = k
    }

    struct WireQuote: Decodable {
        let symbol: String
        let price: Double
        let timestamp: Double  // epoch seconds
    }

    // Example endpoint shape; adapt if your account uses a different host/path.
    func quotes(for symbols: [String]) async throws -> [PriceQuote] {
        var comps = URLComponents()
        comps.scheme = "https"
        comps.host = "api.freecryptoapi.com"
        comps.path = "/api/v1/prices"
        comps.queryItems = [
            URLQueryItem(name: "symbols", value: symbols.joined(separator: ",")),
            URLQueryItem(name: "currency", value: "USD"),
            URLQueryItem(name: "apikey", value: apiKey)
        ]
        guard let url = comps.url else { throw APIError.badURL }

        var req = URLRequest(url: url)
        req.timeoutInterval = 20

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else { throw APIError.badStatus(-1) }
            guard 200..<300 ~= http.statusCode else { throw APIError.badStatus(http.statusCode) }

            let wire = try JSONDecoder().decode([WireQuote].self, from: data)
            return wire.map { w in
                PriceQuote(symbol: w.symbol, price: w.price, asOf: Date(timeIntervalSince1970: w.timestamp))
            }
        } catch let e as APIError {
            throw e
        } catch {
            if (error as NSError).domain == NSCocoaErrorDomain { throw APIError.decoding }
            throw APIError.transport(error)
        }
    }
}
