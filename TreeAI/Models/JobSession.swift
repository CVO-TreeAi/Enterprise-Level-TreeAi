import Foundation
import CoreData

// Service types enum for better type safety
public enum ServiceType: String, CaseIterable, Codable {
    case treeRemoval = "Tree Removal"
    case treeTrimming = "Tree Trimming/Pruning"
    case stumpGrinding = "Stump Grinding"
    case forestryMulching = "Forestry Mulching"
    case emergencyStormWork = "Emergency Storm Work"
    case landClearing = "Land Clearing"
    case debrisHauling = "Debris Hauling"
    case transportation = "Transportation"
    case consultation = "Consultation/Assessment"
    
    var sfSymbol: String {
        switch self {
        case .treeRemoval: return "tree.fill"
        case .treeTrimming: return "scissors"
        case .stumpGrinding: return "circle.grid.cross"
        case .forestryMulching: return "leaf.fill"
        case .emergencyStormWork: return "bolt.fill"
        case .landClearing: return "square.grid.3x3.fill"
        case .debrisHauling: return "truck.box.fill"
        case .transportation: return "car.fill"
        case .consultation: return "person.fill.questionmark"
        }
    }
    
    var colorName: String {
        switch self {
        case .treeRemoval: return "red"
        case .treeTrimming: return "green"
        case .stumpGrinding: return "brown"
        case .forestryMulching: return "orange"
        case .emergencyStormWork: return "yellow"
        case .landClearing: return "purple"
        case .debrisHauling: return "blue"
        case .transportation: return "gray"
        case .consultation: return "teal"
        }
    }
}

@objc(JobSession)
public class JobSession: NSManagedObject {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<JobSession> {
        return NSFetchRequest<JobSession>(entityName: "JobSession")
    }

    // Core identification
    @NSManaged public var id: UUID
    @NSManaged public var jobNumber: String
    
    // Client and location
    @NSManaged public var clientName: String
    @NSManaged public var clientPhone: String?
    @NSManaged public var propertyAddress: String
    @NSManaged public var propertyNickname: String? // "Front yard", "Back oak tree", etc.
    
    // Service details
    @NSManaged public var serviceTypeRaw: String
    @NSManaged public var notes: String?
    @NSManaged public var emergencyJob: Bool
    
    // Time tracking
    @NSManaged public var startTime: Date?
    @NSManaged public var endTime: Date?
    @NSManaged public var isActive: Bool // Currently timing
    @NSManaged public var isPaused: Bool
    @NSManaged public var pausedDuration: TimeInterval // Total time paused
    
    // Basic financial (optional)
    @NSManaged public var estimatedDuration: Double // in hours
    @NSManaged public var hourlyRate: Double
    
    // Metadata
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var completedAt: Date?
    
    // Relationships
    @NSManaged public var customer: Customer?
    @NSManaged public var assignedEmployees: NSSet?
    @NSManaged public var timeEntries: NSSet?
    
    // Computed properties
    var serviceType: ServiceType {
        get {
            return ServiceType(rawValue: serviceTypeRaw) ?? .treeRemoval
        }
        set {
            serviceTypeRaw = newValue.rawValue
        }
    }
    
    var totalDuration: TimeInterval {
        guard let start = startTime else { return 0 }
        let end = endTime ?? Date()
        return end.timeIntervalSince(start) - pausedDuration
    }
    
    var totalHours: Double {
        return totalDuration / 3600.0
    }
    
    var estimatedRevenue: Double {
        return totalHours * hourlyRate
    }
    
    var isOverEstimate: Bool {
        guard estimatedDuration > 0 else { return false }
        return totalHours > estimatedDuration
    }
    
    var statusText: String {
        if isActive && !isPaused {
            return "ACTIVE"
        } else if isActive && isPaused {
            return "PAUSED"
        } else if endTime != nil {
            return "COMPLETED"
        } else {
            return "SCHEDULED"
        }
    }
    
    var formattedDuration: String {
        let hours = Int(totalHours)
        let minutes = Int((totalDuration.truncatingRemainder(dividingBy: 3600)) / 60)
        
        if hours > 0 {
            return String(format: "%dh %02dm", hours, minutes)
        } else {
            return String(format: "%dm", minutes)
        }
    }
    
    var displayName: String {
        if let nickname = propertyNickname, !nickname.isEmpty {
            return "\(clientName) - \(nickname)"
        } else {
            return "\(clientName) - \(serviceType.rawValue)"
        }
    }
    
    // MARK: - Timer Methods
    
    func startTimer() {
        startTime = Date()
        isActive = true
        isPaused = false
        updatedAt = Date()
    }
    
    func pauseTimer() {
        isPaused = true
        updatedAt = Date()
    }
    
    func resumeTimer() {
        isPaused = false
        updatedAt = Date()
    }
    
    func stopTimer() {
        endTime = Date()
        isActive = false
        isPaused = false
        completedAt = Date()
        updatedAt = Date()
    }
    
    func addPausedTime(_ duration: TimeInterval) {
        pausedDuration += duration
    }
    
    // MARK: - Lifecycle
    
    public override func awakeFromInsert() {
        super.awakeFromInsert()
        
        id = UUID()
        createdAt = Date()
        updatedAt = Date()
        isActive = false
        isPaused = false
        pausedDuration = 0
        emergencyJob = false
        estimatedDuration = 4.0 // Default 4 hours
        hourlyRate = 150.0 // Default rate
        
        // Generate job number
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        let dateString = formatter.string(from: Date())
        jobNumber = "J\(dateString)-\(String(format: "%03d", Int.random(in: 1...999)))"
    }
    
    public override func willSave() {
        super.willSave()
        
        if hasChanges && !changedValues().keys.contains("updatedAt") {
            updatedAt = Date()
        }
    }
}

// MARK: - Core Data Relationships
extension JobSession {
    
    @objc(addAssignedEmployeesObject:)
    @NSManaged public func addToAssignedEmployees(_ value: Employee)

    @objc(removeAssignedEmployeesObject:)
    @NSManaged public func removeFromAssignedEmployees(_ value: Employee)

    @objc(addAssignedEmployees:)
    @NSManaged public func addToAssignedEmployees(_ values: NSSet)

    @objc(removeAssignedEmployees:)
    @NSManaged public func removeFromAssignedEmployees(_ values: NSSet)
    
    @objc(addTimeEntriesObject:)
    @NSManaged public func addToTimeEntries(_ value: TimeEntry)

    @objc(removeTimeEntriesObject:)
    @NSManaged public func removeFromTimeEntries(_ value: TimeEntry)

    @objc(addTimeEntries:)
    @NSManaged public func addToTimeEntries(_ values: NSSet)

    @objc(removeTimeEntries:)
    @NSManaged public func removeFromTimeEntries(_ values: NSSet)
}

extension JobSession: Identifiable {}

// MARK: - Sample Data
extension JobSession {
    
    static func createSampleData(in context: NSManagedObjectContext) {
        let sampleJobs: [(client: String, address: String, service: ServiceType, hours: Double)] = [
            ("Smith Family", "123 Oak Street", .treeRemoval, 6.5),
            ("Jones Property", "456 Maple Ave", .treeTrimming, 3.2),
            ("City Parks Dept", "Downtown Park", .stumpGrinding, 2.1),
            ("Wilson Residence", "789 Pine Road", .emergencyStormWork, 8.3),
            ("ABC Construction", "Building Site A", .landClearing, 12.0)
        ]
        
        for (index, data) in sampleJobs.enumerated() {
            let job = JobSession(context: context)
            job.clientName = data.client
            job.propertyAddress = data.address
            job.serviceType = data.service
            job.startTime = Calendar.current.date(byAdding: .day, value: -index, to: Date())
            job.endTime = Calendar.current.date(byAdding: .hour, value: Int(data.hours), to: job.startTime!)
            job.isActive = index == 0 // Make first one active
        }
        
        try? context.save()
    }
} 