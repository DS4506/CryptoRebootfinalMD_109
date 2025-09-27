import Foundation

public struct PriceQuote: Identifiable, Codable, Hashable {
    public var id: String { symbol }
    public let symbol: String
    public let price: Double
    public let asOf: Date

    public init(symbol: String, price: Double, asOf: Date) {
        self.symbol = symbol
        self.price = price
        self.asOf = asOf
    }
}
