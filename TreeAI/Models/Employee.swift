import Foundation
import CoreData

@objc(Employee)
public class Employee: NSManagedObject {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Employee> {
        return NSFetchRequest<Employee>(entityName: "Employee")
    }

    @NSManaged public var id: UUID
    @NSManaged public var fullName: String
    @NSManaged public var phoneNumber: String
    @NSManaged public var email: String
    @NSManaged public var position: String
    @NSManaged public var payType: String
    @NSManaged public var payRate: Double
    @NSManaged public var isActive: Bool
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var zipCode: String?
    @NSManaged public var address: String?
    @NSManaged public var city: String?
    @NSManaged public var state: String?
    
    // Properties that were missing from the wizard
    @NSManaged public var emergencyContactName: String?
    @NSManaged public var emergencyContactPhone: String?
    @NSManaged public var emergencyContactRelationship: String?
    @NSManaged public var secondaryPosition: String?
    @NSManaged public var dualRole: Bool
    @NSManaged public var specialSkills: String?
    @NSManaged public var defaultShiftStart: String?
    @NSManaged public var defaultShiftEnd: String?
    @NSManaged public var commissionRate: Double
    @NSManaged public var baseDraw: Double
    @NSManaged public var paySchedule: String?
    @NSManaged public var clockInOutPermission: Bool
    @NSManaged public var overtimeEligible: Bool

    // Data-backed properties for Transformable attributes
    @NSManaged private var certificationsData: Data?
    @NSManaged private var crewAssignmentsData: Data?
    @NSManaged private var modulePermissionsData: Data?

    public var certifications: [String] {
        get {
            guard let data = certificationsData else { return [] }
            return (try? JSONDecoder().decode([String].self, from: data)) ?? []
        }
        set {
            certificationsData = try? JSONEncoder().encode(newValue)
        }
    }

    public var crewAssignments: [String] {
        get {
            guard let data = crewAssignmentsData else { return [] }
            return (try? JSONDecoder().decode([String].self, from: data)) ?? []
        }
        set {
            crewAssignmentsData = try? JSONEncoder().encode(newValue)
        }
    }

    public var modulePermissions: [String] {
        get {
            guard let data = modulePermissionsData else { return [] }
            return (try? JSONDecoder().decode([String].self, from: data)) ?? []
        }
        set {
            modulePermissionsData = try? JSONEncoder().encode(newValue)
        }
    }

    // Relationships
    @NSManaged public var timeEntries: NSSet?
    @NSManaged public var projects: NSSet?
    
    var currentTimeEntry: TimeEntry? {
        let entries = timeEntries?.allObjects as? [TimeEntry] ?? []
        return entries.first { $0.endTime == nil }
    }
    
    /// Get current elapsed time for active time entry (if any)
    var currentElapsedTime: TimeInterval {
        guard let activeEntry = currentTimeEntry else { return 0 }
        return Date().timeIntervalSince(activeEntry.startTime)
    }
    
    /// Formatted current elapsed time (HH:MM:SS)
    var formattedElapsedTime: String {
        let interval = currentElapsedTime
        let hours = Int(interval) / 3600
        let minutes = Int(interval) % 3600 / 60
        let seconds = Int(interval) % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
    
    /// Check if employee is currently tracking time
    var isTrackingTime: Bool {
        return currentTimeEntry != nil
    }

    @NSManaged public var dateOfHire: Date?
}

extension Employee: Identifiable {} 