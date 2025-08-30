import Foundation
import CoreData

public enum BillingType: String, CaseIterable {
    case hourly = "hourly"
    case flatRate = "flat_rate"
    case dayRate = "day_rate"
    
    var displayName: String {
        switch self {
        case .hourly:
            return "Hourly Rate"
        case .flatRate:
            return "Flat Rate"
        case .dayRate:
            return "Day Rate"
        }
    }
    
    var description: String {
        switch self {
        case .hourly:
            return "Bill using loadout hourly rate"
        case .flatRate:
            return "Fixed price per project (contract amount)"
        case .dayRate:
            return "Fixed daily rate regardless of hours"
        }
    }
}

@objc(BusinessSettings)
public class BusinessSettings: NSManagedObject, @unchecked Sendable {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<BusinessSettings> {
        return NSFetchRequest<BusinessSettings>(entityName: "BusinessSettings")
    }

    @NSManaged public var id: UUID
    @NSManaged public var billingTypeRaw: String
    @NSManaged public var markupPercentage: Double // Cost multiplier (e.g., 300.0 = 3x)
    @NSManaged public var taxRate: Double // Tax percentage
    @NSManaged public var currency: String // USD, CAD, etc.
    @NSManaged public var invoicePrefix: String? // Invoice number prefix
    @NSManaged public var paymentTerms: String? // Net 30, etc.
    @NSManaged public var companyLogo: Data?
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date?
    
    // Relationships
    @NSManaged public var userProfile: UserProfile?
}

extension BusinessSettings: Identifiable {
    
    /// Billing type enum
    var billingType: BillingType {
        get {
            return BillingType(rawValue: billingTypeRaw) ?? .hourly
        }
        set {
            billingTypeRaw = newValue.rawValue
        }
    }
    
    /// Calculate project earnings based on billing type
    func calculateEarnings(timeWorked: TimeInterval, contractAmount: Double, loadoutBillingRate: Double) -> Double {
        switch billingType {
        case .hourly:
            let hours = timeWorked / 3600.0
            return hours * loadoutBillingRate
        case .flatRate:
            return contractAmount
        case .dayRate:
            let days = ceil(timeWorked / (8 * 3600.0)) // Assuming 8-hour work days
            // Use loadout rate as base for day rate calculation
            return days * (loadoutBillingRate * 8) // 8 hours per day
        }
    }
    
    /// Get cost multiplier (e.g., 3.0 for 3x markup)
    var costMultiplier: Double {
        return markupPercentage / 100.0
    }
    
    /// Set cost multiplier (e.g., 3.0 becomes 300%)
    func setCostMultiplier(_ multiplier: Double) {
        markupPercentage = multiplier * 100.0
    }
    
    /// Calculate profit from earnings and costs
    func calculateProfit(earnings: Double, employeeCosts: Double, equipmentCosts: Double) -> Double {
        return earnings - employeeCosts - equipmentCosts
    }
    
    /// Format currency amount
    func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        return formatter.string(from: NSNumber(value: amount)) ?? "$\(String(format: "%.2f", amount))"
    }
} 