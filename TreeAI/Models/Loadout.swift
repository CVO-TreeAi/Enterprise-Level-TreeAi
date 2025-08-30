import Foundation
import CoreData

@objc(Loadout)
public class Loadout: NSManagedObject {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Loadout> {
        return NSFetchRequest<Loadout>(entityName: "Loadout")
    }

    @NSManaged public var id: UUID
    @NSManaged public var name: String
    @NSManaged public var loadoutDescription: String?
    @NSManaged public var loadoutType: String
    @NSManaged public var primaryCategory: String?
    @NSManaged public var minimumCrewSize: Int16
    @NSManaged public var isActive: Bool
    @NSManaged public var canScaleUp: Bool
    @NSManaged public var performanceRating: Double
    
    // Cost structure
    @NSManaged public var personnelCostPerHour: Double
    @NSManaged public var equipmentCostPerHour: Double
    @NSManaged public var equipmentBillingRatePerHour: Double
    @NSManaged public var recommendedBillingRate: Double
    
    // Data storage for complex relationships
    @NSManaged private var personnelData: Data?
    @NSManaged private var equipmentData: Data?
    @NSManaged private var pricingData: Data?
    @NSManaged private var performanceData: Data?
    @NSManaged private var seasonAvailabilityData: Data?
    
    // Timestamps
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date?
    
    // Relationships
    @NSManaged public var projects: NSSet?
    
    // MARK: - Computed Properties
    
    /// Total cost per hour (personnel + equipment)
    var totalCostPerHour: Double {
        return personnelCostPerHour + equipmentCostPerHour
    }
    
    /// Transport cost per hour (included in equipment cost)
    var transportCostPerHour: Double {
        return equipmentCostPerHour * 0.2 // 20% of equipment cost for transport
    }
    
    /// Typical job duration as hours
    var typicalJobDuration: String {
        switch loadoutType.lowercased() {
        case "light":
            return "2-4 hours"
        case "standard":
            return "4-6 hours"
        case "heavy":
            return "6-8 hours"
        case "specialty":
            return "8+ hours"
        default:
            return "4-6 hours"
        }
    }
    
    /// Billing rate with markup (3x cost)
    var billingRateWithMarkup: Double {
        return totalCostPerHour * 3.0
    }
    
    /// Profit margin per hour
    var profitMarginPerHour: Double {
        return billingRateWithMarkup - totalCostPerHour
    }
    
    /// Profit margin percentage
    var profitMarginPercentage: Double {
        guard billingRateWithMarkup > 0 else { return 0 }
        return (profitMarginPerHour / billingRateWithMarkup) * 100
    }
    
    // MARK: - Personnel Management
    
    var assignedPersonnel: [Employee] {
        get {
            guard let data = personnelData,
                  let context = managedObjectContext else { return [] }
            do {
                let employeeIds = try JSONDecoder().decode([String].self, from: data)
                let request: NSFetchRequest<Employee> = Employee.fetchRequest()
                request.predicate = NSPredicate(format: "id IN %@", employeeIds.compactMap { UUID(uuidString: $0) })
                return try context.fetch(request)
            } catch {
                print("Error fetching personnel: \(error)")
                return []
            }
        }
        set {
            do {
                let employeeIds = newValue.map { $0.id.uuidString }
                personnelData = try JSONEncoder().encode(employeeIds)
            } catch {
                print("Error encoding personnel data: \(error)")
            }
        }
    }
    
    // MARK: - Equipment Management
    
    var assignedEquipment: [Equipment] {
        get {
            guard let data = equipmentData,
                  let context = managedObjectContext else { return [] }
            do {
                let equipmentIds = try JSONDecoder().decode([String].self, from: data)
                let request: NSFetchRequest<Equipment> = Equipment.fetchRequest()
                request.predicate = NSPredicate(format: "id IN %@", equipmentIds.compactMap { UUID(uuidString: $0) })
                return try context.fetch(request)
            } catch {
                print("Error fetching equipment: \(error)")
                return []
            }
        }
        set {
            do {
                let equipmentIds = newValue.map { $0.id.uuidString }
                equipmentData = try JSONEncoder().encode(equipmentIds)
            } catch {
                print("Error encoding equipment data: \(error)")
            }
        }
    }
    
    // MARK: - Lifecycle Methods
    
    public override func awakeFromInsert() {
        super.awakeFromInsert()
        
        id = UUID()
        createdAt = Date()
        isActive = true
        canScaleUp = false
        performanceRating = 5.0
        minimumCrewSize = 2
        personnelCostPerHour = 0.0
        equipmentCostPerHour = 0.0
        equipmentBillingRatePerHour = 0.0
        recommendedBillingRate = 0.0
        loadoutType = "Standard"
    }
    
    public override func willSave() {
        super.willSave()
        
        // Only update timestamp if the object has actual changes
        if hasChanges && !changedValues().keys.contains("updatedAt") {
            updatedAt = Date()
        }
    }
    
    // MARK: - Helper Methods
    
    /// Updates costs based on assigned personnel and equipment
    func recalculateCosts() {
        // Calculate personnel costs
        personnelCostPerHour = assignedPersonnel.reduce(0) { total, employee in
            total + employee.payRate
        }
        
        // Calculate equipment costs
        equipmentCostPerHour = assignedEquipment.reduce(0) { total, equipment in
            total + equipment.hourlyCost
        }
        
        // Set equipment billing rate (recommendedBillingRate is set separately during creation)
        equipmentBillingRatePerHour = equipmentCostPerHour * 3.0
    }
    
    /// Validates loadout configuration
    func validateConfiguration() -> [String] {
        var issues: [String] = []
        
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            issues.append("Loadout name is required")
        }
        
        if assignedPersonnel.count < minimumCrewSize {
            issues.append("Insufficient crew size - minimum \(minimumCrewSize) required")
        }
        
        if totalCostPerHour <= 0 {
            issues.append("Invalid cost configuration")
        }
        
        return issues
    }
}

extension Loadout: Identifiable {} 