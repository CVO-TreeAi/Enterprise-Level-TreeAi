import Foundation
import CoreData

@objc(Company)
public class Company: NSManagedObject {
    
}

extension Company {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Company> {
        return NSFetchRequest<Company>(entityName: "Company")
    }
    
    // Core company info
    @NSManaged public var id: UUID
    @NSManaged public var name: String
    @NSManaged public var businessNumber: String?
    @NSManaged public var industry: String?
    
    // Contact information
    @NSManaged public var primaryEmail: String?
    @NSManaged public var primaryPhone: String?
    @NSManaged public var website: String?
    
    // Address
    @NSManaged public var addressLine1: String?
    @NSManaged public var addressLine2: String?
    @NSManaged public var city: String?
    @NSManaged public var state: String?
    @NSManaged public var zipCode: String?
    @NSManaged public var country: String?
    
    // Settings
    @NSManaged public var isActive: Bool
    @NSManaged public var settings: Data?
    
    // Timestamps
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    
    // Relationships
    @NSManaged public var users: NSSet?
}

// MARK: - Generated accessors for users
extension Company {
    
    @objc(addUsersObject:)
    @NSManaged public func addToUsers(_ value: User)
    
    @objc(removeUsersObject:)
    @NSManaged public func removeFromUsers(_ value: User)
    
    @objc(addUsers:)
    @NSManaged public func addToUsers(_ values: NSSet)
    
    @objc(removeUsers:)
    @NSManaged public func removeFromUsers(_ values: NSSet)
}

// MARK: - Convenience Methods
extension Company {
    
    static func createNew(context: NSManagedObjectContext, name: String, email: String) -> Company {
        let company = Company(context: context)
        company.id = UUID()
        company.name = name
        company.primaryEmail = email
        company.isActive = true
        company.createdAt = Date()
        company.updatedAt = Date()
        return company
    }
    
    var userCount: Int {
        return users?.count ?? 0
    }
    
    var activeUsers: [User] {
        return (users?.allObjects as? [User] ?? []).filter { $0.isActive }
    }
}