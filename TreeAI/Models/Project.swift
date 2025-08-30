import Foundation
import CoreData

@objc(Project)
public class Project: NSManagedObject {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Project> {
        return NSFetchRequest<Project>(entityName: "Project")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var projectNumber: String
    @NSManaged public var name: String
    @NSManaged public var projectDescription: String?
    
    // Financial fields
    @NSManaged public var bidAmount: Double
    @NSManaged public var contractAmount: Double
    @NSManaged public var estimatedRevenue: Double
    @NSManaged public var targetProfitMargin: Double
    
    // Cost baseline
    @NSManaged public var baselineCost: Double
    @NSManaged public var baselinePersonnelCost: Double
    @NSManaged public var baselineEquipmentCost: Double
    @NSManaged public var baselineTransportCost: Double
    @NSManaged public var estimatedDuration: Double // in hours
    
    // Location and transport
    @NSManaged public var originAddress: String?
    @NSManaged public var destinationAddress: String?
    @NSManaged public var estimatedDistance: Double
    @NSManaged public var estimatedTravelTime: Double
    
    // Status and dates
    @NSManaged public var projectPhase: String // "Setup", "Active", "Completed"
    @NSManaged public var isActive: Bool
    @NSManaged public var isCompleted: Bool
    @NSManaged public var createdAt: Date?
    @NSManaged public var startedAt: Date?
    @NSManaged public var completedAt: Date?
    @NSManaged public var updatedAt: Date?
    
    // Relationships
    @NSManaged public var customer: Customer?
    @NSManaged public var timeEntries: NSSet?
    @NSManaged public var tasks: NSSet?
    @NSManaged public var loadout: Loadout?
    @NSManaged public var proposal: Proposal?
    // Equipment and crew assignments (simplified)
    @NSManaged public var assignedEquipmentIds: String?
    @NSManaged public var assignedEmployeeIds: String?
    @NSManaged public var serviceLineItems: NSSet?
    
    @NSManaged public var dbhPackage: String?
    @NSManaged public var totalAcres: Double
    @NSManaged public var totalHours: Double
    @NSManaged public var assignedEmployee: Employee?
    

    
    // Computed properties
    var actualTotalCost: Double {
        guard let loadout = loadout else {
            return totalHours * 125.0 // Fallback if no loadout assigned
        }
        return totalHours * loadout.totalCostPerHour
    }
    
    var profitMargin: Double {
        guard contractAmount > 0 else { return 0 }
        return (contractAmount - actualTotalCost) / contractAmount
    }
    
    // MARK: - Forestry Mulching Production Rate Tracking
    
    /// Calculate forestry mulching production rate: I-A/h = Package Size × Acres Cleared ÷ Mulching Hours
    /// Returns inch-acres per hour for forestry mulching projects
    var forestryMulchingProductionRate: Double? {
        // Get forestry mulching line items from proposal
        guard let proposal = proposal,
              proposal.usesLineItems else { return nil }
        
        let forestryMulchingItems = proposal.lineItemsArray.filter { 
            $0.serviceTypeEnum == .forestryMulching 
        }
        
        guard !forestryMulchingItems.isEmpty else { return nil }
        
        let totalMulchingHours = totalHours // TODO: Filter to only mulching time entries
        guard totalMulchingHours > 0 else { return nil }
        
        // Calculate total inch-acres for all forestry mulching work
        var totalInchAcres: Double = 0
        for item in forestryMulchingItems {
            if let data = item.forestryMulchingData {
                let packageSize = Double(data.dbhPackageInches)
                let acresCleared = data.acreage
                totalInchAcres += packageSize * acresCleared
            }
        }
        
        return totalInchAcres / totalMulchingHours
    }
    
    /// Get forestry mulching summary for this project
    var forestryMulchingSummary: String? {
        guard let proposal = proposal,
              proposal.usesLineItems else { return nil }
        
        let forestryMulchingItems = proposal.lineItemsArray.filter { 
            $0.serviceTypeEnum == .forestryMulching 
        }
        
        guard !forestryMulchingItems.isEmpty else { return nil }
        
        var summaries: [String] = []
        for item in forestryMulchingItems {
            if let data = item.forestryMulchingData {
                summaries.append("\(data.dbhPackageInches)\" DBH - \(String(format: "%.1f", data.acreage)) acres")
            }
        }
        
        return summaries.joined(separator: ", ")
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
    
    // MARK: - Customer Convenience Properties
    
    /// Client name from the associated customer
    var clientName: String? {
        return customer?.displayName
    }
    
    /// Client phone from the associated customer  
    var clientPhone: String? {
        return customer?.primaryPhone
    }
    
    /// Client email from the associated customer
    var clientEmail: String? {
        return customer?.email
    }
    
    /// Customer ID as string
    var customerId: String? {
        return customer?.id.uuidString
    }
    
    // Ensure required fields are set when creating new projects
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
        isCompleted = false
        projectPhase = "Setup"
        targetProfitMargin = 0.3
    }
    
    var isOverBudget: Bool {
        return actualTotalCost > baselineCost
    }
    
    var costVariance: Double {
        return actualTotalCost - baselineCost
    }
    
    var progressPercentage: Double {
        guard estimatedDuration > 0 else { return 0 }
        return (totalHours / estimatedDuration) * 100
    }
    
    var canCompleteProject: Bool {
        return projectPhase == "Active"
    }
    
    // Create default tasks for the project
    func createDefaultTasks(context: NSManagedObjectContext) {
        // Don't create tasks if they already exist
        let existingTasks = tasks?.allObjects as? [ProjectTask] ?? []
        if !existingTasks.isEmpty { return }
        
        let defaultTasks = [
            ("Transport", "Travel to and from job site", "Transport", 1.0, 0),
            ("Tree Removal", "Remove trees as specified", "Tree Service", 4.0, 1),
            ("Tree Trimming", "Trim and prune trees", "Tree Service", 2.0, 2),
            ("Stump Grinding", "Grind stumps to below grade", "Stump Service", 1.5, 3),
            ("Forestry Mulching", "Clear vegetation with mulching equipment", "Land Clearing", 3.0, 4),
            ("Land Clearing", "Clear land of vegetation and debris", "Land Clearing", 6.0, 5),
            ("Debris Hauling", "Remove and haul debris from site", "Cleanup", 2.0, 6),
            ("Maintenance", "Equipment maintenance and setup", "General", 0.5, 7)
        ]
        
        for (name, description, category, estimatedHours, sortOrder) in defaultTasks {
            let task = ProjectTask(context: context)
            task.id = UUID()
            task.name = name
            task.taskDescription = description
            task.category = category
            task.estimatedHours = estimatedHours
            task.sortOrder = Int16(sortOrder)
            task.isActive = true
            task.createdAt = Date()
            task.updatedAt = Date()
            task.project = self
        }
    }
    
    var actualPersonnelCost: Double {
        guard let loadout = loadout else {
            return totalHours * 50.0 // Fallback if no loadout assigned
        }
        return totalHours * loadout.personnelCostPerHour
    }
    
    var actualEquipmentCost: Double {
        guard let loadout = loadout else {
            return totalHours * 50.0 // Fallback if no loadout assigned
        }
        return totalHours * loadout.equipmentCostPerHour
    }
    
    var actualTransportCost: Double {
        guard let loadout = loadout else {
            return totalHours * 25.0 // Fallback if no loadout assigned
        }
        return totalHours * loadout.transportCostPerHour
    }
    
    var billingAmount: Double {
        guard let loadout = loadout else {
            return totalHours * 375.0 // Fallback: 125 * 3 markup
        }
        return totalHours * loadout.recommendedBillingRate
    }
    
    var actualProfitMargin: Double {
        let revenue = billingAmount
        let cost = actualTotalCost
        guard revenue > 0 else { return 0 }
        return (revenue - cost) / revenue
    }
    
    /// Generate a new project number
    static func generateProjectNumber() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        let dateString = formatter.string(from: Date())
        let randomSuffix = String(format: "%03d", Int.random(in: 1...999))
        return "PROJ-\(dateString)-\(randomSuffix)"
    }
}

extension Project: Identifiable {} 