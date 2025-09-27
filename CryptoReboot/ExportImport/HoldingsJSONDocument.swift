import SwiftUI
import UniformTypeIdentifiers

struct HoldingTransfer: Codable, Hashable {
    let symbol: String
    let buyPrice: Double
    let buyAtISO: String
    let currentPrice: Double?
    let currentAtISO: String?
    let note: String?
}

struct HoldingsJSONDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var items: [HoldingTransfer]

    init(items: [HoldingTransfer]) {
        self.items = items
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            self.items = []
            return
        }
        self.items = try JSONDecoder().decode([HoldingTransfer].self, from: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = try JSONEncoder().encode(items)
        return .init(regularFileWithContents: data)
    }
}
