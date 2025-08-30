import Foundation
import CoreData

@objc(Proposal)
public class Proposal: NSManagedObject {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Proposal> {
        return NSFetchRequest<Proposal>(entityName: "Proposal")
    }

    // MARK: - Core Identification
    @NSManaged public var id: UUID
    @NSManaged public var proposalNumber: String
    @NSManaged public var title: String
    @NSManaged public var proposalDescription: String?
    
    // MARK: - Service Details
    @NSManaged public var serviceType: String // "Forestry Mulching", "Tree Removal", etc.
    @NSManaged public var projectSizeAcres: Double
    @NSManaged public var dbhPackageInches: Int16 // 4, 6, or 8 inches
    @NSManaged public var estimatedTravelTimeHours: Double
    
    // MARK: - Location
    @NSManaged public var projectAddress: String?
    @NSManaged public var projectCity: String?
    @NSManaged public var projectState: String?
    @NSManaged public var projectZipCode: String?
    @NSManaged public var siteDescription: String?
    
    // MARK: - Pricing Components
    @NSManaged public var dbhPackageBasePrice: Double // $2250, $2500, or $2850
    @NSManaged public var travelCostPerHour: Double
    @NSManaged public var proposalSubtotal: Double
    @NSManaged public var proposalTotal: Double
    @NSManaged public var markupPercentage: Double
    
    // MARK: - Status and Tracking
    @NSManaged public var status: String // "Draft", "Sent", "Accepted", "Declined", "Expired"
    @NSManaged public var isActive: Bool
    @NSManaged public var expirationDate: Date?
    @NSManaged public var notes: String?
    
    // MARK: - Timestamps
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date?
    @NSManaged public var sentAt: Date?
    @NSManaged public var acceptedAt: Date?
    
    // MARK: - Relationships
    @NSManaged public var customer: Customer?
    @NSManaged public var loadout: Loadout?
    @NSManaged public var project: Project? // Created if proposal is accepted
    @NSManaged public var lineItems: NSSet? // Service line items for this proposal
    
    // MARK: - Computed Properties
    
    /// DBH Package options with pricing
    static let dbhPackages: [(inches: Int, price: Double)] = [
        (4, 2250.0),
        (6, 2500.0),
        (8, 2850.0)
    ]
    
    /// Get base price for DBH package
    static func basePrice(for dbhInches: Int) -> Double {
        return dbhPackages.first { $0.inches == dbhInches }?.price ?? 2500.0
    }
    
    /// Calculate total travel cost (round trip)
    var totalTravelCost: Double {
        guard let loadout = loadout else { return 0 }
        return (estimatedTravelTimeHours * 2) * loadout.recommendedBillingRate
    }
    
    /// Calculate project area cost
    var projectAreaCost: Double {
        return dbhPackageBasePrice * projectSizeAcres
    }
    
    /// Calculate proposal subtotal using the formula from screenshots
    /// Formula: ((TravelTime X 2) X billing rate) + ($DBH_PRICE X project Size)
    var calculatedSubtotal: Double {
        return totalTravelCost + projectAreaCost
    }
    
    /// Calculate proposal total with any additional markup
    var calculatedTotal: Double {
        let subtotal = calculatedSubtotal
        return subtotal * (1 + markupPercentage / 100.0)
    }
    
    /// Update pricing based on current parameters
    func recalculatePricing() {
        // If using line items, calculate from line items
        if usesLineItems {
            // Recalculate line item totals
            for lineItem in lineItemsArray {
                lineItem.recalculateTotal()
            }
            proposalSubtotal = modernCalculatedSubtotal
            proposalTotal = modernCalculatedTotal
        } else {
            // Legacy forestry mulching calculation
            // Set DBH package base price
            dbhPackageBasePrice = Proposal.basePrice(for: Int(dbhPackageInches))
            
            // Set travel cost per hour from loadout
            if let loadout = loadout {
                travelCostPerHour = loadout.recommendedBillingRate
            }
            
            // Calculate totals
            proposalSubtotal = calculatedSubtotal
            proposalTotal = calculatedTotal
        }
        updatedAt = Date()
    }
    
    // MARK: - Line Item Support
    
    /// All line items as array
    var lineItemsArray: [ServiceLineItem] {
        return (lineItems?.allObjects as? [ServiceLineItem])?.sorted { $0.sortOrder < $1.sortOrder } ?? []
    }
    
    /// Total from all line items
    var lineItemsSubtotal: Double {
        return lineItemsArray.reduce(0) { $0 + $1.totalPrice }
    }
    
    /// Total with travel costs and line items
    var modernCalculatedSubtotal: Double {
        return totalTravelCost + lineItemsSubtotal
    }
    
    /// Total with markup (using line items)
    var modernCalculatedTotal: Double {
        let subtotal = modernCalculatedSubtotal
        return subtotal * (1 + markupPercentage / 100.0)
    }
    
    /// Whether this proposal uses the new line item system
    var usesLineItems: Bool {
        return !lineItemsArray.isEmpty
    }
    
    /// Add a new line item to the proposal
    func addLineItem(_ lineItem: ServiceLineItem) {
        lineItem.proposal = self
        lineItem.sortOrder = Int16(lineItemsArray.count)
        let mutableItems = mutableSetValue(forKey: "lineItems")
        mutableItems.add(lineItem)
        recalculatePricing()
    }
    
    /// Remove a line item from the proposal
    func removeLineItem(_ lineItem: ServiceLineItem) {
        let mutableItems = mutableSetValue(forKey: "lineItems")
        mutableItems.remove(lineItem)
        // Reorder remaining items
        for (index, item) in lineItemsArray.enumerated() {
            item.sortOrder = Int16(index)
        }
        recalculatePricing()
    }
    
    /// Generate proposal number
    static func generateProposalNumber() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        let dateString = formatter.string(from: Date())
        let randomSuffix = String(format: "%03d", Int.random(in: 1...999))
        return "PROP-\(dateString)-\(randomSuffix)"
    }
    
    /// Formatted proposal address
    var formattedAddress: String {
        let components = [projectAddress, projectCity, projectState, projectZipCode]
            .compactMap { $0?.isEmpty == false ? $0 : nil }
        return components.joined(separator: ", ")
    }
    
    /// Service description for DBH package
    var dbhPackageDescription: String {
        return "Forestry mulching up to \(dbhPackageInches)\" DBH - \(String(format: "%.1f", projectSizeAcres)) acres"
    }
    
    /// Proposal summary for display
    var proposalSummary: String {
        let travelDescription = estimatedTravelTimeHours > 0 ? 
            "Travel: \(String(format: "%.1f", estimatedTravelTimeHours)) hrs each way" : ""
        let areaDescription = dbhPackageDescription
        
        if travelDescription.isEmpty {
            return areaDescription
        } else {
            return "\(areaDescription)\n\(travelDescription)"
        }
    }
    
    /// Status color for UI
    var statusColor: String {
        switch status.lowercased() {
        case "draft":
            return "gray"
        case "sent":
            return "blue"
        case "accepted":
            return "green"
        case "declined":
            return "red"
        case "expired":
            return "orange"
        default:
            return "gray"
        }
    }
    
    /// Check if proposal is expired
    var isExpired: Bool {
        guard let expirationDate = expirationDate else { return false }
        return Date() > expirationDate
    }
    
    /// Convert to project if accepted
    func convertToProject() -> Project? {
        guard let context = managedObjectContext,
              let customer = customer,
              let loadout = loadout else { return nil }
        
        let newProject = Project(context: context)
        newProject.id = UUID()
        newProject.projectNumber = Project.generateProjectNumber()
        newProject.name = title
        newProject.projectDescription = proposalDescription
        newProject.customer = customer
        newProject.loadout = loadout
        
        // Set financial details
        newProject.bidAmount = proposalTotal
        newProject.contractAmount = proposalTotal
        newProject.estimatedRevenue = proposalTotal
        newProject.targetProfitMargin = 0.67 // 67% based on 3x markup
        
        // Set location details
        newProject.destinationAddress = formattedAddress
        newProject.estimatedTravelTime = estimatedTravelTimeHours
        
        // Set status
        newProject.projectPhase = "Setup"
        newProject.isActive = true
        newProject.isCompleted = false
        newProject.createdAt = Date()
        
        // Link proposal to project
        self.project = newProject
        self.status = "Accepted"
        self.acceptedAt = Date()
        
        return newProject
    }
}

// MARK: - Extension for default values
extension Proposal {
    public override func awakeFromInsert() {
        super.awakeFromInsert()
        
        // Set default values
        id = UUID()
        proposalNumber = Proposal.generateProposalNumber()
        serviceType = "Forestry Mulching"
        dbhPackageInches = 6 // Default to 6" package
        dbhPackageBasePrice = 2500.0 // Default 6" price
        markupPercentage = 0.0 // No additional markup by default
        status = "Draft"
        isActive = true
        createdAt = Date()
        
        // Set expiration to 30 days from creation
        expirationDate = Calendar.current.date(byAdding: .day, value: 30, to: Date())
    }
}

// MARK: - Line Items Collection Extensions
extension Proposal {
    @objc(addLineItemsObject:)
    @NSManaged public func addToLineItems(_ value: ServiceLineItem)
    
    @objc(removeLineItemsObject:)
    @NSManaged public func removeFromLineItems(_ value: ServiceLineItem)
    
    @objc(addLineItems:)
    @NSManaged public func addToLineItems(_ values: NSSet)
    
    @objc(removeLineItems:)
    @NSManaged public func removeFromLineItems(_ values: NSSet)
}

extension Proposal: Identifiable {} 