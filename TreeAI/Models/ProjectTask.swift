import Foundation
import CoreData

@objc(ProjectTask)
public class ProjectTask: NSManagedObject {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<ProjectTask> {
        return NSFetchRequest<ProjectTask>(entityName: "ProjectTask")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var name: String
    @NSManaged public var taskDescription: String?
    @NSManaged public var category: String
    @NSManaged public var estimatedHours: Double
    @NSManaged public var sortOrder: Int16
    @NSManaged public var isActive: Bool
    @NSManaged public var createdAt: Date?
    @NSManaged public var updatedAt: Date?
    
    // Relationships
    @NSManaged public var project: Project?
    @NSManaged public var timeEntries: NSSet?
    @NSManaged public var serviceLineItem: ServiceLineItem?
    
    var actualHours: Double {
        let entries = timeEntries?.allObjects as? [TimeEntry] ?? []
        return entries.reduce(0) { total, entry in
            guard let endTime = entry.endTime else { return total }
            let duration = endTime.timeIntervalSince(entry.startTime) / 3600.0
            return total + duration
        }
    }
    
    var hasActiveTimeEntry: Bool {
        let entries = timeEntries?.allObjects as? [TimeEntry] ?? []
        return entries.contains { $0.endTime == nil }
    }
    
    func activeTimeEntry(for employee: Employee) -> TimeEntry? {
        let entries = timeEntries?.allObjects as? [TimeEntry] ?? []
        return entries.first { $0.employee == employee && $0.endTime == nil }
    }
    
    // Computed properties for safer access to optional core fields
    var safeId: UUID {
        return id ?? UUID()
    }
    
    var safeCreatedAt: Date {
        return createdAt ?? Date()
    }
    
    var safeUpdatedAt: Date {
        return updatedAt ?? Date()
    }
    
    // Ensure required fields are set when creating new tasks
    public override func awakeFromInsert() {
        super.awakeFromInsert()
        
        // Set required fields if they're not already set
        if id == nil {
            id = UUID()
        }
        if createdAt == nil {
            createdAt = Date()
        }
        if updatedAt == nil {
            updatedAt = Date()
        }
        
        // Set default values
        isActive = true
        estimatedHours = 0.0
        sortOrder = 0
    }
}

extension ProjectTask: Identifiable {} 