import CoreData

@objc(Holding)
public class Holding: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Holding> {
        NSFetchRequest<Holding>(entityName: "Holding")
    }

    @NSManaged public var id: UUID
    @NSManaged public var symbol: String
    @NSManaged public var buyPrice: Double
    @NSManaged public var buyAt: Date
    @NSManaged public var note: String?
}

extension Holding: Identifiable {}
