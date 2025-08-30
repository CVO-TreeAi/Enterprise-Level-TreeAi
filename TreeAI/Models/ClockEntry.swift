import Foundation
import CoreData

@objc(ClockEntry)
public class ClockEntry: NSManagedObject, @unchecked Sendable {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<ClockEntry> {
        return NSFetchRequest<ClockEntry>(entityName: "ClockEntry")
    }

    @NSManaged public var id: UUID
    @NSManaged public var clockInTime: Date
    @NSManaged public var clockOutTime: Date?
    @NSManaged public var notes: String?
    
    // Relationships
    @NSManaged public var employee: Employee?
    
    // MARK: - Lifecycle Methods
    
    public override func awakeFromInsert() {
        super.awakeFromInsert()
        id = UUID()
        clockInTime = Date()
    }
    
    public override func willSave() {
        super.willSave()
        // Ensure data integrity
    }
}

extension ClockEntry: Identifiable {
    
    /// Duration of the clock session in seconds
    public var duration: TimeInterval {
        guard let clockOutTime = clockOutTime else {
            // If still clocked in, return duration from clock in to now
            return Date().timeIntervalSince(clockInTime)
        }
        return clockOutTime.timeIntervalSince(clockInTime)
    }
    
    /// Duration in hours
    public var durationInHours: Double {
        return duration / 3600.0
    }
    
    /// Whether the employee is currently clocked in (no clock out time)
    public var isActive: Bool {
        return clockOutTime == nil
    }
    
    /// Formatted duration string
    public var formattedDuration: String {
        let hours = Int(durationInHours)
        let minutes = Int((durationInHours - Double(hours)) * 60)
        return "\(hours)h \(minutes)m"
    }
} 