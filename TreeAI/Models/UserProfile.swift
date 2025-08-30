import Foundation
import CoreData

@objc(UserProfile)
public class UserProfile: NSManagedObject, @unchecked Sendable {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<UserProfile> {
        return NSFetchRequest<UserProfile>(entityName: "UserProfile")
    }

    @NSManaged public var id: UUID
    @NSManaged public var firstName: String
    @NSManaged public var lastName: String
    @NSManaged public var email: String
    @NSManaged public var phone: String?
    @NSManaged public var companyName: String?
    @NSManaged public var address: String?
    @NSManaged public var city: String?
    @NSManaged public var state: String?
    @NSManaged public var zipCode: String?
    @NSManaged public var avatarData: Data?
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date?
    
    // Relationships
    @NSManaged public var businessSettings: BusinessSettings?
}

extension UserProfile: Identifiable {
    
    /// Full name computed property
    var fullName: String {
        return "\(firstName) \(lastName)"
    }
    
    /// Display name (company name if available, otherwise full name)
    var displayName: String {
        return companyName?.isEmpty == false ? companyName! : fullName
    }
    
    /// Full address string
    var fullAddress: String? {
        let components = [address, city, state, zipCode].compactMap { $0?.isEmpty == false ? $0 : nil }
        return components.isEmpty ? nil : components.joined(separator: ", ")
    }
} 