import Foundation
import CoreData

@objc(Customer)
public class Customer: NSManagedObject {
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Customer> {
        return NSFetchRequest<Customer>(entityName: "Customer")
    }

    // MARK: - Core Identification (QuickBooks Style)
    @NSManaged public var id: UUID
    @NSManaged public var customerNumber: String // QB: Customer ID/Number
    @NSManaged public var displayName: String // QB: Display name as shown in lists

    @NSManaged public var companyName: String? // QB: Company name
    @NSManaged public var isCompany: Bool // QB: Individual vs Company
    
    // MARK: - Primary Contact Information
    @NSManaged public var firstName: String?
    @NSManaged public var middleName: String?
    @NSManaged public var lastName: String?
    
    // MARK: - Contact Details
    @NSManaged public var primaryPhone: String?
    @NSManaged public var alternatePhone: String?
    @NSManaged public var mobile: String?
    @NSManaged public var email: String?
    @NSManaged public var website: String?
    
    // MARK: - Billing Address (QuickBooks Format)
    @NSManaged public var billingAddressLine1: String?
    @NSManaged public var billingAddressLine2: String?
    @NSManaged public var billingCity: String?
    @NSManaged public var billingState: String?
    @NSManaged public var billingZipCode: String?
    @NSManaged public var billingCountry: String?
    
    // MARK: - Shipping Address (QuickBooks Format)
    @NSManaged public var shippingAddressLine1: String?
    @NSManaged public var shippingAddressLine2: String?
    @NSManaged public var shippingCity: String?
    @NSManaged public var shippingState: String?
    @NSManaged public var shippingZipCode: String?
    @NSManaged public var shippingCountry: String?
    @NSManaged public var shipToSameAsBilling: Bool
    
    // MARK: - Financial Information (QuickBooks Style)
    @NSManaged public var customerType: String? // QB: Customer Type (Residential, Commercial, etc.)
    @NSManaged public var paymentTerms: String? // QB: Terms (Net 30, Due on Receipt, etc.)
    @NSManaged public var taxable: Bool // QB: Tax status
    @NSManaged public var taxItemId: String? // QB: Sales tax item
    
    // MARK: - Account Receivable (QuickBooks Style)
    @NSManaged public var accountBalance: Double // QB: Current balance
    @NSManaged public var openBalance: Double // QB: Opening balance
    @NSManaged public var openBalanceDate: Date? // QB: As of date
    @NSManaged public var totalBalance: Double // QB: Total balance including open
    
    // MARK: - Business Information
    @NSManaged public var businessType: String? // Tree service specific: Residential, Commercial, Municipal
    @NSManaged public var preferredServiceDay: String? // Tree service: Mon, Tue, etc.
    @NSManaged public var serviceArea: String? // Tree service: Geographic area
    @NSManaged public var propertyType: String? // Tree service: Single family, Apartment, Office, etc.
    @NSManaged public var emergencyContact: Bool // Tree service: Emergency service availability
    
    // MARK: - Status and Settings (QuickBooks Style)
    @NSManaged public var isActive: Bool // QB: Active status
    @NSManaged public var isBlocked: Bool // QB: Block customer
    @NSManaged public var blockReason: String? // QB: Reason for blocking
    @NSManaged public var jobStatus: String? // QB: Job status for project-based businesses
    @NSManaged public var priceLevel: String? // QB: Price level
    
    // MARK: - Notes and Additional Info (QuickBooks Style)
    @NSManaged public var notes: String? // QB: Notes
    @NSManaged public var customerMessage: String? // QB: Customer message for invoices
    @NSManaged public var customFieldsData: Data? // QB: Additional custom fields as JSON
    
    // MARK: - Tracking and Analytics
    @NSManaged public var leadSource: String? // How customer was acquired
    @NSManaged public var salesRepId: String? // Assigned sales representative
    @NSManaged public var lastContactDate: Date? // Last interaction date
    @NSManaged public var lastServiceDate: Date? // Last service provided
    @NSManaged public var totalLifetimeValue: Double // Total revenue from customer
    @NSManaged public var averageJobValue: Double // Average project value
    @NSManaged public var jobCount: Int32 // Number of completed jobs
    
    // MARK: - Timestamps (QuickBooks Style)
    @NSManaged public var createdAt: Date // QB: Created date
    @NSManaged public var updatedAt: Date // QB: Modified date
    @NSManaged public var lastModifiedBy: String? // QB: Modified by user
    
    // MARK: - Relationships
    @NSManaged public var projects: NSSet? // All projects for this customer
    @NSManaged public var leads: NSSet? // All leads for this customer
    @NSManaged public var invoices: NSSet? // Future: Invoice relationship
    @NSManaged public var trees: NSSet? // Tree inventory for this customer
    
    // MARK: - Computed Properties
    
    /// Full display name combining company and personal name (QuickBooks style)
    var fullDisplayName: String {
        if isCompany {
            return companyName?.isEmpty == false ? companyName! : displayName
        } else {
            let components = [firstName, middleName, lastName].compactMap { $0?.isEmpty == false ? $0 : nil }
            let fullName = components.joined(separator: " ")
            return fullName.isEmpty ? displayName : fullName
        }
    }
    
    /// Full name for formal documents (QuickBooks style)
    var formalName: String {
        return fullDisplayName
    }
    
    /// Complete billing address formatted (QuickBooks style)
    var formattedBillingAddress: String {
        let components = [
            billingAddressLine1,
            billingAddressLine2,
            [billingCity, billingState].compactMap { $0 }.joined(separator: ", "),
            billingZipCode,
            billingCountry
        ].compactMap { $0?.isEmpty == false ? $0 : nil }
        return components.joined(separator: "\n")
    }
    
    /// Complete shipping address formatted (QuickBooks style)
    var formattedShippingAddress: String {
        if shipToSameAsBilling {
            return formattedBillingAddress
        }
        let components = [
            shippingAddressLine1,
            shippingAddressLine2,
            [shippingCity, shippingState].compactMap { $0 }.joined(separator: ", "),
            shippingZipCode,
            shippingCountry
        ].compactMap { $0?.isEmpty == false ? $0 : nil }
        return components.joined(separator: "\n")
    }
    
    /// Customer credit status (QuickBooks style)
    var creditStatus: String {
        if isBlocked {
            return "Blocked"
        } else if accountBalance > 0 {
            return "Outstanding Balance"
        } else {
            return "Good Standing"
        }
    }
    
    /// Days since last contact
    var daysSinceLastContact: Int? {
        guard let lastContact = lastContactDate else { return nil }
        return Calendar.current.dateComponents([.day], from: lastContact, to: Date()).day
    }
    
    /// Customer acquisition cost effectiveness
    var customerLifetimeRatio: Double {
        guard averageJobValue > 0 else { return 0 }
        return totalLifetimeValue / averageJobValue
    }
    
    /// Active projects count
    var activeProjectsCount: Int {
        let projectsArray = projects?.allObjects as? [Project] ?? []
        return projectsArray.filter { $0.isActive && !$0.isCompleted }.count
    }
    
    /// Service frequency (average days between jobs)
    var averageServiceFrequency: Double {
        guard jobCount > 1, let lastService = lastServiceDate else { return 0 }
        let daysSinceFirstJob = Calendar.current.dateComponents([.day], from: createdAt, to: lastService).day ?? 0
        return Double(daysSinceFirstJob) / Double(jobCount - 1)
    }
    
    var treeCount: Int {
        return trees?.count ?? 0
    }
    
    // MARK: - Lifecycle Methods
    
    public override func awakeFromInsert() {
        super.awakeFromInsert()
        
        id = UUID()
        createdAt = Date()
        updatedAt = Date()
        isActive = true
        isBlocked = false
        isCompany = false
        shipToSameAsBilling = true
        taxable = true
        emergencyContact = false
        accountBalance = 0.0
        openBalance = 0.0
        totalBalance = 0.0
        totalLifetimeValue = 0.0
        averageJobValue = 0.0
        jobCount = 0
        
        // Generate customer number after ID is set
        customerNumber = generateCustomerNumber()
        
        // Default display name
        displayName = "New Customer"
    }
    
    public override func willSave() {
        super.willSave()
        // DO NOT modify the object in willSave to avoid recursive dirtying
        // All calculations should be done before saving
    }
    
    // MARK: - Helper Methods
    
    /// Generates a unique customer number (simple UUID-based)
    private func generateCustomerNumber() -> String {
        return "CUST-\(String(id.uuidString.prefix(8)).uppercased())"
    }
    
    /// Updates customer statistics when a project is completed
    func updateStatisticsForCompletedProject(_ project: Project) {
        jobCount += 1
        totalLifetimeValue += project.contractAmount
        averageJobValue = totalLifetimeValue / Double(jobCount)
        lastServiceDate = project.completedAt
        updatedAt = Date()
    }
    
    /// Blocks customer with reason (QuickBooks style)
    func blockCustomer(reason: String) {
        isBlocked = true
        blockReason = reason
        updatedAt = Date()
    }
    
    /// Unblocks customer (QuickBooks style)
    func unblockCustomer() {
        isBlocked = false
        blockReason = nil
        updatedAt = Date()
    }
    
    /// Updates last contact date
    func recordContact() {
        lastContactDate = Date()
        updatedAt = Date()
    }
    
    /// Returns the full billing address as a formatted string for GPS/MapKit
    var fullBillingAddress: String {
        let components = [
            billingAddressLine1,
            billingAddressLine2,
            billingCity,
            billingState,
            billingZipCode
        ].compactMap { $0?.isEmpty == false ? $0 : nil }
        
        return components.joined(separator: ", ")
    }
    
    /// Validates required QuickBooks fields
    func validateRequiredFields() -> [String] {
        var errors: [String] = []
        
        if displayName.isEmpty {
            errors.append("Display name is required")
        }
        
        if isCompany && (companyName?.isEmpty ?? true) {
            errors.append("Company name is required for company customers")
        }
        
        if !isCompany && (firstName?.isEmpty ?? true) && (lastName?.isEmpty ?? true) {
            errors.append("First name or last name is required for individual customers")
        }
        
        return errors
    }
}

// MARK: - Core Data Generated Accessors

extension Customer {
    
    @objc(addProjectsObject:)
    @NSManaged public func addToProjects(_ value: Project)

    @objc(removeProjectsObject:)
    @NSManaged public func removeFromProjects(_ value: Project)

    @objc(addProjects:)
    @NSManaged public func addToProjects(_ values: NSSet)

    @objc(removeProjects:)
    @NSManaged public func removeFromProjects(_ values: NSSet)
    
    // Lead functionality removed - simplified to direct customer management
    
    @objc(addTreesObject:)
    @NSManaged public func addToTrees(_ value: Tree)
    
    @objc(removeTreesObject:)
    @NSManaged public func removeFromTrees(_ value: Tree)
    
    @objc(addTrees:)
    @NSManaged public func addToTrees(_ values: NSSet)
    
    @objc(removeTrees:)
    @NSManaged public func removeFromTrees(_ values: NSSet)
}

// MARK: - Identifiable

extension Customer: Identifiable {
    
}

// MARK: - Sample Data Creation

extension Customer {
    
    static func createSampleData(in context: NSManagedObjectContext) {
        
        // Clear existing customers
        let fetchRequest: NSFetchRequest<NSFetchRequestResult> = Customer.fetchRequest()
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: fetchRequest)
        _ = try? context.execute(deleteRequest)
        
        // Create sample customers with QuickBooks-style data
        let customerData: [(
            displayName: String,
            isCompany: Bool,
            companyName: String?,
            firstName: String?,
            lastName: String?,
            email: String?,
            phone: String?,
            customerType: String,
            businessType: String
        )] = [
            ("Smith Tree Care LLC", true, "Smith Tree Care LLC", nil, nil, "info@smithtreecare.com", "(555) 123-4567", "Commercial", "Commercial"),
            ("Johnson, Robert", false, nil, "Robert", "Johnson", "robert.johnson@email.com", "(555) 234-5678", "Residential", "Residential"),
            ("Greenwood Apartments", true, "Greenwood Property Management", nil, nil, "maintenance@greenwood.com", "(555) 345-6789", "Commercial", "Commercial"),
            ("Davis, Sarah M.", false, nil, "Sarah", "Davis", "sarah.davis@email.com", "(555) 456-7890", "Residential", "Residential"),
            ("City of Westfield", true, "City of Westfield Parks Department", nil, nil, "parks@westfield.gov", "(555) 567-8901", "Municipal", "Municipal")
        ]
        
        for data in customerData {
            let customer = Customer(context: context)
            customer.displayName = data.displayName
            customer.isCompany = data.isCompany
            customer.companyName = data.companyName
            customer.firstName = data.firstName
            customer.lastName = data.lastName
            customer.email = data.email
            customer.primaryPhone = data.phone
            customer.customerType = data.customerType
            customer.businessType = data.businessType
            
            // Sample addresses
            customer.billingAddressLine1 = "\(Int.random(in: 100...9999)) \(["Main St", "Oak Ave", "Pine Rd", "Elm Dr"].randomElement()!)"
            customer.billingCity = ["Springfield", "Riverside", "Franklin", "Georgetown"].randomElement()!
            customer.billingState = "IL"
            customer.billingZipCode = String(format: "%05d", Int.random(in: 60000...62999))
            
            // Sample financial data
            customer.paymentTerms = ["Net 30", "Net 15", "Due on Receipt", "Net 45"].randomElement()!
            
            // Sample business data
            customer.totalLifetimeValue = Double.random(in: 1000...25000)
            customer.jobCount = Int32.random(in: 1...15)
            customer.averageJobValue = customer.totalLifetimeValue / Double(customer.jobCount)
            customer.lastServiceDate = Calendar.current.date(byAdding: .day, value: -Int.random(in: 30...365), to: Date())
            customer.lastContactDate = Calendar.current.date(byAdding: .day, value: -Int.random(in: 1...90), to: Date())
        }
        
        _ = try? context.save()
    }
}

// MARK: - QuickBooks Export/Import Helper

extension Customer {
    
    /// Export customer data in QuickBooks IIF format structure
    func toQuickBooksFormat() -> [String: Any] {
        return [
            "Name": displayName,
            "CompanyName": companyName ?? "",
            "FirstName": firstName ?? "",
            "LastName": lastName ?? "",
            "BillAddr1": billingAddressLine1 ?? "",
            "BillAddr2": billingAddressLine2 ?? "",
            "BillCity": billingCity ?? "",
            "BillState": billingState ?? "",
            "BillZip": billingZipCode ?? "",
            "Phone": primaryPhone ?? "",
            "Email": email ?? "",
            "CustomerType": customerType ?? "",
            "Terms": paymentTerms ?? "",
            "IsActive": isActive,
            "Notes": notes ?? ""
        ]
    }
} 