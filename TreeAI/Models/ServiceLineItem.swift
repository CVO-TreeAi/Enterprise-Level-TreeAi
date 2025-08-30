import Foundation
import CoreData

@objc(ServiceLineItem)
public class ServiceLineItem: NSManagedObject {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<ServiceLineItem> {
        return NSFetchRequest<ServiceLineItem>(entityName: "ServiceLineItem")
    }
    
    // MARK: - Core Properties
    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var serviceType: String?
    @NSManaged public var itemDescription: String?
    @NSManaged public var quantity: Double
    @NSManaged public var unit: String?
    @NSManaged public var unitPrice: Double
    @NSManaged public var totalPrice: Double
    @NSManaged public var sortOrder: Int16
    @NSManaged public var isActive: Bool
    
    // MARK: - Service-Specific Properties (stored as JSON data for flexibility)
    @NSManaged private var serviceDataJSON: Data?
    
    // MARK: - Timestamps
    @NSManaged public var createdAt: Date?
    @NSManaged public var updatedAt: Date?
    
    // MARK: - Relationships
    @NSManaged public var proposal: Proposal?
    @NSManaged public var projects: NSSet?
    @NSManaged public var tasks: NSSet?
    
    // MARK: - Service Types
    enum ServiceType: String, CaseIterable {
        case forestryMulching = "Forestry Mulching"
        case treeRemoval = "Tree Removal"
        case landClearing = "Land Clearing"
        case treeTrimming = "Tree Trimming"
        case stumpGrinding = "Stump Grinding"
        case debrisRemoval = "Debris Removal"
        case treeAssessment = "Tree Assessment"
        case treeRx = "TreeRX Treatment"
        case loadoutRental = "Loadout Rental"
        case custom = "Custom Service"
        
        var displayName: String {
            return rawValue
        }
        
        var icon: String {
            switch self {
            case .forestryMulching: return "leaf.fill"
            case .treeRemoval: return "scissors"
            case .landClearing: return "rectangle.and.hand.point.up.left.fill"
            case .treeTrimming: return "scissors.badge.ellipsis"
            case .stumpGrinding: return "gear.circle.fill"
            case .debrisRemoval: return "trash.fill"
            case .treeAssessment: return "doc.text.magnifyingglass"
            case .treeRx: return "cross.case.fill"
            case .loadoutRental: return "clock.fill"
            case .custom: return "wrench.and.screwdriver.fill"
            }
        }
        
        var defaultUnit: String {
            switch self {
            case .forestryMulching, .landClearing: return "acres"
            case .treeRemoval, .treeTrimming, .treeAssessment: return "each"
            case .stumpGrinding: return "stumps"
            case .debrisRemoval: return "loads"
            case .treeRx: return "trees"
            case .loadoutRental: return "days"
            case .custom: return "units"
            }
        }
        

    }
    
    // MARK: - Service-Specific Data Models
    
    struct ForestryMulchingData: Codable {
        var dbhPackageInches: Int
        var acreage: Double
        var siteComplexity: String // "Simple", "Moderate", "Complex"
        var accessDifficulty: String // "Easy", "Moderate", "Difficult"
    }
    
    struct TreeRemovalData: Codable {
        var treeCount: Int
        var averageDBH: Double
        var averageHeight: Double
        var speciesType: String
        var proximityToStructures: String // "Clear", "Near", "Tight"
        var accessMethod: String // "Crane", "Climbing", "Bucket"
    }
    
    struct LandClearingData: Codable {
        var acreage: Double
        var vegetationDensity: String // "Light", "Moderate", "Heavy"
        var terrainType: String // "Flat", "Sloped", "Steep"
        var environmentalConstraints: String?
    }
    
    struct TreeTrimmingData: Codable {
        var treeCount: Int
        var trimmingType: String // "Crown Cleaning", "Crown Thinning", "Crown Reduction"
        var percentageToRemove: Double
        var seasonalTiming: String?
    }
    
    struct StumpGrindingData: Codable {
        var stumpCount: Int
        var averageDiameter: Double
        var grindDepth: Double // inches below ground
        var rootSystemComplexity: String // "Simple", "Moderate", "Complex"
    }
    
    struct LoadoutRentalData: Codable {
        var rentalDuration: Double // days
        var packageType: String // "6-Hour", "8-Hour", "10-Hour"
        var includedServices: [String]
        var operatorIncluded: Bool
    }
    
    // MARK: - Computed Properties
    
    var serviceTypeEnum: ServiceType {
        return ServiceType(rawValue: serviceType ?? "") ?? .custom
    }
    
    var formattedTotalPrice: String {
        return String(format: "$%.2f", totalPrice)
    }
    
    var formattedUnitPrice: String {
        return String(format: "$%.2f", unitPrice)
    }
    
    var quantityDescription: String {
        let formatter = NumberFormatter()
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 0
        let quantityStr = formatter.string(from: NSNumber(value: quantity)) ?? "\(quantity)"
        let unitText = unit ?? "units"
        return "\(quantityStr) \(unitText)"
    }
    
    var lineItemSummary: String {
        let nameText = name ?? "Unnamed Service"
        let unitText = unit ?? "units"
        return "\(nameText) - \(quantityDescription) @ \(formattedUnitPrice)/\(unitText)"
    }
    
    // MARK: - Service Data Accessors
    
    var forestryMulchingData: ForestryMulchingData? {
        get { return getServiceData() }
        set { setServiceData(newValue) }
    }
    
    var treeRemovalData: TreeRemovalData? {
        get { return getServiceData() }
        set { setServiceData(newValue) }
    }
    
    var landClearingData: LandClearingData? {
        get { return getServiceData() }
        set { setServiceData(newValue) }
    }
    
    var treeTrimmingData: TreeTrimmingData? {
        get { return getServiceData() }
        set { setServiceData(newValue) }
    }
    
    var stumpGrindingData: StumpGrindingData? {
        get { return getServiceData() }
        set { setServiceData(newValue) }
    }
    
    var loadoutRentalData: LoadoutRentalData? {
        get { return getServiceData() }
        set { setServiceData(newValue) }
    }
    
    // MARK: - Helper Methods
    
    private func getServiceData<T: Codable>() -> T? {
        guard let data = serviceDataJSON, !data.isEmpty else { return nil }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            print("❌ Failed to decode service data: \(error)")
            return nil
        }
    }
    
    private func setServiceData<T: Codable>(_ serviceData: T?) {
        guard let serviceData = serviceData else {
            serviceDataJSON = nil
            return
        }
        do {
            serviceDataJSON = try JSONEncoder().encode(serviceData)
        } catch {
            print("❌ Failed to encode service data: \(error)")
            serviceDataJSON = nil
        }
    }
    
    /// Recalculate total price based on quantity and unit price
    func recalculateTotal() {
        // Safety check for valid numbers
        let safeQuantity = quantity.isFinite ? quantity : 0.0
        let safeUnitPrice = unitPrice.isFinite ? unitPrice : 0.0
        
        totalPrice = safeQuantity * safeUnitPrice
        updatedAt = Date()
        
        print("📊 Recalculated: \(safeQuantity) × $\(safeUnitPrice) = $\(totalPrice)")
    }
    
    /// Create a new line item with default values for the service type
    static func createDefault(serviceType: ServiceType, context: NSManagedObjectContext) -> ServiceLineItem {
        let lineItem = ServiceLineItem(context: context)
        
        // Set required properties
        lineItem.id = UUID()
        lineItem.serviceType = serviceType.rawValue
        lineItem.name = serviceType.displayName
        lineItem.unit = serviceType.defaultUnit
        lineItem.createdAt = Date()
        
        // Set defaults
        lineItem.quantity = 1.0
        lineItem.unitPrice = 0.0
        lineItem.totalPrice = 0.0
        lineItem.sortOrder = 0
        lineItem.isActive = true
        
        // Set default service-specific data
        switch serviceType {
        case .forestryMulching:
            lineItem.forestryMulchingData = ForestryMulchingData(
                dbhPackageInches: 6,
                acreage: 1.0,
                siteComplexity: "Moderate",
                accessDifficulty: "Easy"
            )
            // Set default pricing for 6" DBH package
            lineItem.unitPrice = 2500.0
        case .treeRemoval:
            lineItem.treeRemovalData = TreeRemovalData(
                treeCount: 1,
                averageDBH: 12.0,
                averageHeight: 50.0,
                speciesType: "Mixed Hardwood",
                proximityToStructures: "Clear",
                accessMethod: "Climbing"
            )
        case .landClearing:
            lineItem.landClearingData = LandClearingData(
                acreage: 1.0,
                vegetationDensity: "Moderate",
                terrainType: "Flat",
                environmentalConstraints: nil
            )
        case .treeTrimming:
            lineItem.treeTrimmingData = TreeTrimmingData(
                treeCount: 1,
                trimmingType: "Crown Cleaning",
                percentageToRemove: 25.0,
                seasonalTiming: nil
            )
        case .stumpGrinding:
            lineItem.stumpGrindingData = StumpGrindingData(
                stumpCount: 1,
                averageDiameter: 18.0,
                grindDepth: 6.0,
                rootSystemComplexity: "Moderate"
            )
        case .loadoutRental:
            lineItem.loadoutRentalData = LoadoutRentalData(
                rentalDuration: 1.0,
                packageType: "8-Hour",
                includedServices: ["Equipment Operation", "Basic Maintenance"],
                operatorIncluded: true
            )
        case .debrisRemoval, .treeAssessment, .treeRx, .custom:
            // These don't have specific data structures yet
            break
        }
        
        return lineItem
    }
    
    // MARK: - Core Data Lifecycle
    
    public override func awakeFromInsert() {
        super.awakeFromInsert()
        
        // Set default values only if not already set
        if id == nil {
            id = UUID()
        }
        if createdAt == nil {
            createdAt = Date()
        }
        if name == nil {
            name = "New Service"
        }
        if serviceType == nil {
            serviceType = ServiceType.custom.rawValue
        }
        if unit == nil {
            unit = "units"
        }
        
        // Set scalar defaults
        isActive = true
        sortOrder = 0
        quantity = 1.0
        unitPrice = 0.0
        totalPrice = 0.0
    }
}

// MARK: - Collection Extensions

extension ServiceLineItem {
    @objc(addProjectsObject:)
    @NSManaged public func addToProjects(_ value: Project)
    
    @objc(removeProjectsObject:)
    @NSManaged public func removeFromProjects(_ value: Project)
    
    @objc(addProjects:)
    @NSManaged public func addToProjects(_ values: NSSet)
    
    @objc(removeProjects:)
    @NSManaged public func removeFromProjects(_ values: NSSet)
    
    @objc(addTasksObject:)
    @NSManaged public func addToTasks(_ value: ProjectTask)
    
    @objc(removeTasksObject:)
    @NSManaged public func removeFromTasks(_ value: ProjectTask)
    
    @objc(addTasks:)
    @NSManaged public func addToTasks(_ values: NSSet)
    
    @objc(removeTasks:)
    @NSManaged public func removeFromTasks(_ values: NSSet)
}

extension ServiceLineItem: Identifiable {
    // Identifiable conformance for SwiftUI
} 