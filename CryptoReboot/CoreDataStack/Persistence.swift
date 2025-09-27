import CoreData

/// Core Data stack for CryptoMagic.
/// The model is defined in code so there is no .xcdatamodel dependency.
enum Persistence {

    // MARK: App runtime container (SQLite on device / simulator)
    static let container: NSPersistentContainer = {
        let model = makeModel()
        let c = NSPersistentContainer(name: "CryptoMagic", managedObjectModel: model)
        c.loadPersistentStores { _, error in
            if let error { fatalError("Store load failed: \(error)") }
        }
        c.viewContext.automaticallyMergesChangesFromParent = true
        return c
    }()

    /// Programmatically builds the NSManagedObjectModel for the "Holding" entity.
    static func makeModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        let holding = NSEntityDescription()
        holding.name = "Holding"
        holding.managedObjectClassName = NSStringFromClass(Holding.self)

        let id = NSAttributeDescription()
        id.name = "id"
        id.attributeType = .UUIDAttributeType
        id.isOptional = false

        let symbol = NSAttributeDescription()
        symbol.name = "symbol"
        symbol.attributeType = .stringAttributeType
        symbol.isOptional = false

        let buyPrice = NSAttributeDescription()
        buyPrice.name = "buyPrice"
        buyPrice.attributeType = .doubleAttributeType
        buyPrice.isOptional = false

        let buyAt = NSAttributeDescription()
        buyAt.name = "buyAt"
        buyAt.attributeType = .dateAttributeType
        buyAt.isOptional = false

        let note = NSAttributeDescription()
        note.name = "note"
        note.attributeType = .stringAttributeType
        note.isOptional = true

        holding.properties = [id, symbol, buyPrice, buyAt, note]
        model.entities = [holding]
        return model
    }
}

#if DEBUG
// MARK: - Preview-only helpers (in-memory store)
extension Persistence {
    /// Disposable, in-memory container for SwiftUI previews.
    static let previewContainer: NSPersistentContainer = {
        let model = makeModel()
        let c = NSPersistentContainer(name: "CryptoMagic", managedObjectModel: model)
        let desc = NSPersistentStoreDescription()
        desc.type = NSInMemoryStoreType
        c.persistentStoreDescriptions = [desc]
        c.loadPersistentStores { _, error in
            if let error { fatalError("Preview store failed: \(error)") }
        }
        return c
    }()

    /// Clears and seeds a few sample holdings so previews look alive.
    static func seedPreviewData() {
        let ctx = previewContainer.viewContext
        let fetch: NSFetchRequest<NSFetchRequestResult> = NSFetchRequest(entityName: "Holding")
        _ = try? ctx.execute(NSBatchDeleteRequest(fetchRequest: fetch))

        func add(_ s: String, _ p: Double, daysAgo: Int, note: String? = nil) {
            let h = Holding(context: ctx)
            h.id = UUID()
            h.symbol = s
            h.buyPrice = p
            h.buyAt = Calendar.current.date(byAdding: .day, value: -daysAgo, to: Date())!
            h.note = note
        }
        add("BTC", 42000, daysAgo: 9,  note: "Starter position")
        add("ETH", 2500,  daysAgo: 5)
        add("SOL", 135,   daysAgo: 2,  note: "Scalp")
        try? ctx.save()
    }
}
#endif
