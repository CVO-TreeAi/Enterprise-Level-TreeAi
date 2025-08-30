import Foundation
import CoreData

@objc(Tree)
public class Tree: NSManagedObject {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Tree> {
        return NSFetchRequest<Tree>(entityName: "Tree")
    }

    @NSManaged public var id: UUID
    @NSManaged public var species: String
    @NSManaged public var height: Double
    @NSManaged public var diameter: Double
    @NSManaged public var healthStatus: String
    @NSManaged public var locationNotes: String?
    @NSManaged public var lastServiceDate: Date?
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    
    @NSManaged public var customer: Customer?
    
    public override func awakeFromInsert() {
        super.awakeFromInsert()
        id = UUID()
        createdAt = Date()
        updatedAt = Date()
        healthStatus = "Healthy"
    }
    
    public override func willSave() {
        super.willSave()
        if hasChanges {
            updatedAt = Date()
        }
    }
}
extension Tree: Identifiable {} 