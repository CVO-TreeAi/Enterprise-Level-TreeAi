import Foundation
import CoreData
import CoreLocation

@objc(TimeEntry)
public class TimeEntry: NSManagedObject, @unchecked Sendable {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<TimeEntry> {
        return NSFetchRequest<TimeEntry>(entityName: "TimeEntry")
    }

    @NSManaged public var id: UUID
    @NSManaged public var startTime: Date
    @NSManaged public var endTime: Date?
    @NSManaged public var taskId: String?
    @NSManaged public var notes: String?
    
    // GPS Location Fields
    @NSManaged public var startLatitude: Double
    @NSManaged public var startLongitude: Double
    @NSManaged public var startLocationAccuracy: Double
    @NSManaged public var endLatitude: Double
    @NSManaged public var endLongitude: Double
    @NSManaged public var endLocationAccuracy: Double
    
    // Relationships
    @NSManaged public var employee: Employee?
    @NSManaged public var equipment: Equipment?
    @NSManaged public var project: Project?
    @NSManaged public var task: ProjectTask?
    
    // Add inside public class TimeEntry: NSManagedObject, before // MARK: - Computed Properties
    @NSManaged public var duration: Double
    @NSManaged public var pauseDuration: Double
    @NSManaged public var dbhPackage: String?
    @NSManaged public var acresCleared: Double
    @NSManaged public var conditionsNotes: String?
    
    // MARK: - Lifecycle
    
    public override func awakeFromInsert() {
        super.awakeFromInsert()
        
        id = UUID()
        startTime = Date()
        
        // Initialize GPS fields with invalid values
        startLatitude = 0.0
        startLongitude = 0.0
        startLocationAccuracy = -1.0
        endLatitude = 0.0
        endLongitude = 0.0
        endLocationAccuracy = -1.0
    }
    
    // MARK: - Computed Properties
    
    /// Whether this time entry is currently active (no end time)
    var isActive: Bool {
        return endTime == nil
    }
    
    /// Current elapsed time (live calculation)
    var elapsedTime: TimeInterval {
        let end = endTime ?? Date()
        return end.timeIntervalSince(startTime)
    }
    
    /// Formatted elapsed time (HH:MM:SS)
    var formattedElapsedTime: String {
        let interval = elapsedTime
        let hours = Int(interval) / 3600
        let minutes = Int(interval) % 3600 / 60
        let seconds = Int(interval) % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
    
    /// Duration in hours (for completed entries)
    var durationHours: Double {
        guard let end = endTime else { return 0 }
        return end.timeIntervalSince(startTime) / 3600.0
    }
    
    /// Start location if GPS was captured
    var startLocation: CLLocation? {
        guard startLatitude != 0.0 || startLongitude != 0.0 else { return nil }
        return CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: startLatitude, longitude: startLongitude),
            altitude: 0,
            horizontalAccuracy: startLocationAccuracy,
            verticalAccuracy: -1,
            timestamp: startTime
        )
    }
    
    /// End location if GPS was captured
    var endLocation: CLLocation? {
        guard let endTime = endTime,
              endLatitude != 0.0 || endLongitude != 0.0 else { return nil }
        return CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: endLatitude, longitude: endLongitude),
            altitude: 0,
            horizontalAccuracy: endLocationAccuracy,
            verticalAccuracy: -1,
            timestamp: endTime
        )
    }
    
    /// Whether GPS location was captured for start
    var hasStartLocation: Bool {
        return startLocationAccuracy > 0 && (startLatitude != 0.0 || startLongitude != 0.0)
    }
    
    /// Whether GPS location was captured for end
    var hasEndLocation: Bool {
        return endLocationAccuracy > 0 && (endLatitude != 0.0 || endLongitude != 0.0)
    }
    
    /// Set start location from CLLocation
    func setStartLocation(_ location: CLLocation) {
        startLatitude = location.coordinate.latitude
        startLongitude = location.coordinate.longitude
        startLocationAccuracy = location.horizontalAccuracy
    }
    
    /// Set end location from CLLocation
    func setEndLocation(_ location: CLLocation) {
        endLatitude = location.coordinate.latitude
        endLongitude = location.coordinate.longitude
        endLocationAccuracy = location.horizontalAccuracy
    }
    
    /// Stop this time entry with optional location
    func stop(at location: CLLocation? = nil) {
        endTime = Date()
        if let location = location {
            setEndLocation(location)
        }
    }
}

extension TimeEntry: Identifiable {} 