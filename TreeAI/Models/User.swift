import Foundation
import CoreData

@objc(User)
public class User: NSManagedObject {
    
}

extension User {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<User> {
        return NSFetchRequest<User>(entityName: "User")
    }
    
    // Core user info
    @NSManaged public var id: UUID
    @NSManaged public var email: String
    @NSManaged public var fullName: String
    @NSManaged public var phoneNumber: String?
    @NSManaged public var profileImageData: Data?
    
    // Company & Role
    @NSManaged public var companyId: UUID?
    @NSManaged public var role: String
    @NSManaged public var departmentId: String?
    
    // Status
    @NSManaged public var isActive: Bool
    @NSManaged public var lastLoginAt: Date?
    
    // Timestamps
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    
    // Relationships
    @NSManaged public var company: Company?
}

// MARK: - User Roles
extension User {
    
    enum Role: String, CaseIterable {
        case owner = "owner"
        case manager = "manager"
        case employee = "employee"
        case fieldWorker = "fieldWorker"
        
        var displayName: String {
            switch self {
            case .owner: return "Owner"
            case .manager: return "Manager"
            case .employee: return "Employee"
            case .fieldWorker: return "Field Worker"
            }
        }
        
        var permissions: [Permission] {
            switch self {
            case .owner:
                return Permission.allCases
            case .manager:
                return [.viewProjects, .editProjects, .viewEmployees, .editEmployees, 
                       .viewCustomers, .editCustomers, .viewEquipment, .editEquipment,
                       .viewReports, .manageTimeEntries, .clockInOut]
            case .employee:
                return [.viewProjects, .viewEmployees, .viewCustomers, .viewEquipment,
                       .manageTimeEntries, .clockInOut]
            case .fieldWorker:
                return [.viewProjects, .viewEquipment, .manageTimeEntries, .clockInOut]
            }
        }
    }
    
    enum Permission: String, CaseIterable {
        case viewProjects = "view_projects"
        case editProjects = "edit_projects"
        case deleteProjects = "delete_projects"
        case viewEmployees = "view_employees"
        case editEmployees = "edit_employees"
        case deleteEmployees = "delete_employees"
        case viewCustomers = "view_customers"
        case editCustomers = "edit_customers"
        case deleteCustomers = "delete_customers"
        case viewEquipment = "view_equipment"
        case editEquipment = "edit_equipment"
        case deleteEquipment = "delete_equipment"
        case viewReports = "view_reports"
        case manageCompany = "manage_company"
        case manageTimeEntries = "manage_time_entries"
        case clockInOut = "clock_in_out"
        case viewFinancials = "view_financials"
        case editFinancials = "edit_financials"
    }
}

// MARK: - Convenience Methods
extension User {
    
    static func createNew(context: NSManagedObjectContext, 
                         email: String,
                         fullName: String,
                         role: Role,
                         company: Company? = nil) -> User {
        let user = User(context: context)
        user.id = UUID()
        user.email = email
        user.fullName = fullName
        user.role = role.rawValue
        user.company = company
        user.companyId = company?.id
        user.isActive = true
        user.createdAt = Date()
        user.updatedAt = Date()
        return user
    }
    
    var userRole: Role {
        return Role(rawValue: role) ?? .fieldWorker
    }
    
    var permissions: [Permission] {
        return userRole.permissions
    }
    
    func hasPermission(_ permission: Permission) -> Bool {
        return permissions.contains(permission)
    }
    
    var isOwner: Bool {
        return userRole == .owner
    }
    
    var isManager: Bool {
        return userRole == .manager || userRole == .owner
    }
    
    func updateLastLogin() {
        lastLoginAt = Date()
        updatedAt = Date()
    }
} 