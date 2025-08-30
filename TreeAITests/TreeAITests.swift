import XCTest
import CoreData
@testable import TreeAI

final class TreeAITests: XCTestCase {
    
    var persistenceController: PersistenceController!
    var viewContext: NSManagedObjectContext!
    
    override func setUpWithError() throws {
        persistenceController = PersistenceController(inMemory: true)
        viewContext = persistenceController.container.viewContext
    }
    
    override func tearDownWithError() throws {
        persistenceController = nil
        viewContext = nil
    }
    
    // MARK: - Equipment Model Tests
    
    func testEquipmentCreation() throws {
        let equipment = Equipment(context: viewContext)
        equipment.id = UUID()
        equipment.name = "Test Equipment"
        equipment.makeModel = "Test Model"
        equipment.category = "Test Category" 
        equipment.equipmentType = "Owned"
        equipment.assignedTo = "Test Location"
        equipment.status = "Active"
        equipment.isActive = true
        equipment.createdAt = Date()
        equipment.updatedAt = Date()
        
        // Test required financial properties
        equipment.replacementCost = 50000
        equipment.residualValue = 10000
        equipment.serviceLifeYears = 10
        equipment.expectedAnnualHours = 2000
        equipment.utilizationRate = 0.8
        equipment.targetProfitMargin = 0.25
        
        // Test calculated properties
        equipment.annualDepreciation = (equipment.replacementCost - equipment.residualValue) / Double(equipment.serviceLifeYears)
        equipment.costPerBillableHour = equipment.annualDepreciation / (equipment.expectedAnnualHours * equipment.utilizationRate)
        equipment.recommendedBillingRate = equipment.costPerBillableHour * (1 + equipment.targetProfitMargin)
        
        try viewContext.save()
        
        XCTAssertNotNil(equipment.id)
        XCTAssertEqual(equipment.name, "Test Equipment")
        XCTAssertEqual(equipment.annualDepreciation, 4000, accuracy: 0.01)
        XCTAssertGreaterThan(equipment.safeRecommendedBillingRate, 0)
    }
    
    func testEquipmentSafeAccessors() throws {
        let equipment = Equipment(context: viewContext)
        equipment.id = UUID()
        equipment.name = "Test Equipment"
        equipment.makeModel = "Test Model"
        equipment.category = "Test Category"
        equipment.equipmentType = "Owned"
        equipment.assignedTo = "Test Location"
        equipment.status = "Active"
        equipment.isActive = true
        equipment.createdAt = Date()
        equipment.updatedAt = Date()
        
        // Test with invalid values
        equipment.recommendedBillingRate = Double.nan
        equipment.costPerBillableHour = Double.infinity
        
        // Safe accessors should return 0 for invalid values
        XCTAssertEqual(equipment.safeRecommendedBillingRate, 0.0)
        XCTAssertEqual(equipment.safeCostPerBillableHour, 0.0)
        XCTAssertEqual(equipment.safeProfitMarginDollars, 0.0)
    }
    
    // MARK: - Employee Model Tests
    
    func testEmployeeCreation() throws {
        let employee = Employee(context: viewContext)
        employee.id = UUID()
        employee.fullName = "John Doe"
        employee.phoneNumber = "555-0123"
        employee.email = "john@example.com"
        employee.position = "Foreman"
        employee.payType = "hourly"
        employee.payRate = 25.0
        employee.paySchedule = "weekly"
        employee.isActive = true
        employee.clockInOutPermission = true
        employee.overtimeEligible = true
        employee.dateOfHire = Date()
        employee.createdAt = Date()
        employee.updatedAt = Date()
        
        // Test required fields with defaults
        employee.address = "123 Main St"
        employee.city = "Test City"
        employee.state = "TS"
        employee.zipCode = "12345"
        employee.emergencyContactName = "Jane Doe"
        employee.emergencyContactPhone = "555-0124"
        employee.emergencyContactRelationship = "Spouse"
        employee.specialSkills = "Tree climbing"
        
        try viewContext.save()
        
        XCTAssertNotNil(employee.id)
        XCTAssertEqual(employee.fullName, "John Doe")
        XCTAssertEqual(employee.payRate, 25.0)
        XCTAssertTrue(employee.isActive)
    }
    
    // MARK: - Project Model Tests
    
    func testProjectCreation() throws {
        let project = Project(context: viewContext)
        project.id = UUID()
        project.projectNumber = "P001"
        project.name = "Test Project"
        project.projectDescription = "Test Description"
        project.clientName = "Test Client"
        project.bidAmount = 10000
        project.contractAmount = 12000
        project.targetProfitMargin = 0.2
        project.projectPhase = "Setup"
        project.isActive = true
        project.isCompleted = false
        project.createdAt = Date()
        project.updatedAt = Date()
        
        try viewContext.save()
        
        XCTAssertNotNil(project.id)
        XCTAssertEqual(project.projectNumber, "P001")
        XCTAssertEqual(project.contractAmount, 12000)
    }
    
    // MARK: - Lead Model Tests
    
    func testLeadCreation() throws {
        let lead = Lead(context: viewContext)
        lead.id = UUID()
        lead.clientName = "Test Client"
        lead.phoneNumber = "555-0123"
        lead.email = "client@example.com"
        lead.serviceType = "Tree Removal"
        lead.address = "123 Oak St"
        lead.city = "Test City"
        lead.state = "TS"
        lead.zipCode = "12345"
        lead.leadSource = "Website"
        lead.leadStatus = "New"
        lead.isActive = true
        lead.createdAt = Date()
        lead.updatedAt = Date()
        
        try viewContext.save()
        
        XCTAssertNotNil(lead.id)
        XCTAssertEqual(lead.clientName, "Test Client")
        XCTAssertEqual(lead.leadStatus, "New")
    }
    
    // MARK: - Loadout Model Tests
    
    func testLoadoutCreation() throws {
        let loadout = Loadout(context: viewContext)
        loadout.id = UUID()
        loadout.name = "Test Loadout"
        loadout.loadoutType = "Standard"
        loadout.minimumCrewSize = 3
        loadout.isActive = true
        loadout.canScaleUp = true
        loadout.typicalJobDuration = "4-6 hours"
        loadout.personnelCostPerHour = 150.0
        loadout.equipmentCostPerHour = 200.0
        loadout.transportCostPerHour = 50.0
        loadout.totalCostPerHour = 400.0
        loadout.createdAt = Date()
        loadout.updatedAt = Date()
        
        try viewContext.save()
        
        XCTAssertNotNil(loadout.id)
        XCTAssertEqual(loadout.name, "Test Loadout")
        XCTAssertEqual(loadout.totalCostPerHour, 400.0)
    }
    
    // MARK: - Integration Tests
    
    func testProjectWithLoadoutRelationship() throws {
        // Create loadout
        let loadout = Loadout(context: viewContext)
        loadout.id = UUID()
        loadout.name = "Standard Tree Removal"
        loadout.loadoutType = "Standard"
        loadout.minimumCrewSize = 3
        loadout.isActive = true
        loadout.canScaleUp = true
        loadout.typicalJobDuration = "4-6 hours"
        loadout.personnelCostPerHour = 150.0
        loadout.equipmentCostPerHour = 200.0
        loadout.transportCostPerHour = 50.0
        loadout.totalCostPerHour = 400.0
        loadout.createdAt = Date()
        loadout.updatedAt = Date()
        
        // Create project
        let project = Project(context: viewContext)
        project.id = UUID()
        project.projectNumber = "P001"
        project.name = "Oak Tree Removal"
        project.bidAmount = 5000
        project.contractAmount = 5500
        project.targetProfitMargin = 0.2
        project.projectPhase = "Setup"
        project.isActive = true
        project.isCompleted = false
        project.createdAt = Date()
        project.updatedAt = Date()
        
        // Link them
        project.loadout = loadout
        
        try viewContext.save()
        
        XCTAssertNotNil(project.loadout)
        XCTAssertEqual(project.loadout?.name, "Standard Tree Removal")
    }
    
    // MARK: - Error Condition Tests
    
    func testEquipmentWithMissingRequiredFields() throws {
        let equipment = Equipment(context: viewContext)
        equipment.id = UUID()
        // Intentionally missing required fields
        
        // This should not crash, but should handle gracefully
        XCTAssertNoThrow(try viewContext.save())
    }
    
    func testEmployeeWithMissingRequiredFields() throws {
        let employee = Employee(context: viewContext)
        employee.id = UUID()
        // Intentionally missing required fields
        
        // This should not crash, but should handle gracefully  
        XCTAssertNoThrow(try viewContext.save())
    }
    
    // MARK: - Data Persistence Tests
    
    func testDataPersistence() throws {
        // Create and save equipment
        let equipment = Equipment(context: viewContext)
        equipment.id = UUID()
        equipment.name = "Persistent Equipment"
        equipment.makeModel = "Test Model"
        equipment.category = "Test Category"
        equipment.equipmentType = "Owned"
        equipment.assignedTo = "Test Location"
        equipment.status = "Active"
        equipment.isActive = true
        equipment.createdAt = Date()
        equipment.updatedAt = Date()
        equipment.replacementCost = 25000
        equipment.residualValue = 5000
        equipment.serviceLifeYears = 8
        
        try viewContext.save()
        let equipmentId = equipment.id
        
        // Clear context
        viewContext.reset()
        
        // Fetch equipment back
        let fetchRequest: NSFetchRequest<Equipment> = Equipment.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "id == %@", equipmentId as CVarArg)
        
        let results = try viewContext.fetch(fetchRequest)
        
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.name, "Persistent Equipment")
    }
}

// MARK: - Comprehensive Issue Detection Tests

extension TreeAITests {
    
    func testAllCriticalPropertiesExist() throws {
        // Test Equipment model has all required properties
        let equipment = Equipment(context: viewContext)
        
        // These should not crash
        XCTAssertNoThrow(equipment.safeRecommendedBillingRate)
        XCTAssertNoThrow(equipment.safeCostPerBillableHour)
        XCTAssertNoThrow(equipment.safeProfitMarginDollars)
        
        // Test Employee model has all required properties
        let employee = Employee(context: viewContext)
        XCTAssertNoThrow(employee.fullName)
        XCTAssertNoThrow(employee.position)
        XCTAssertNoThrow(employee.paySchedule)
        XCTAssertNoThrow(employee.clockInOutPermission)
        XCTAssertNoThrow(employee.overtimeEligible)
        XCTAssertNoThrow(employee.dateOfHire)
        
        // Test Project computed properties
        let project = Project(context: viewContext)
        project.bidAmount = 10000
        project.contractAmount = 12000
        project.targetProfitMargin = 0.2
        
        XCTAssertNoThrow(project.totalHours)
        XCTAssertNoThrow(project.actualTotalCost)
        XCTAssertNoThrow(project.profitMargin)
        XCTAssertNoThrow(project.progressPercentage)
        XCTAssertNoThrow(project.isOverBudget)
        XCTAssertNoThrow(project.costVariance)
    }
    
    func testStringFormattingDoesNotCrash() throws {
        let equipment = Equipment(context: viewContext)
        equipment.recommendedBillingRate = Double.nan
        equipment.costPerBillableHour = Double.infinity
        
        // These should not crash when formatting
        let billingRateString = String(format: "%.2f", equipment.safeRecommendedBillingRate)
        let costString = String(format: "%.2f", equipment.safeCostPerBillableHour)
        
        XCTAssertEqual(billingRateString, "0.00")
        XCTAssertEqual(costString, "0.00")
    }
    
    func testAllViewModelsHandleNilData() throws {
        // Test that views can handle empty/nil data gracefully
        
        // Equipment with minimal data
        let equipment = Equipment(context: viewContext)
        equipment.id = UUID()
        equipment.name = ""
        equipment.makeModel = ""
        equipment.category = ""
        equipment.equipmentType = ""
        equipment.status = ""
        equipment.isActive = true
        equipment.createdAt = Date()
        equipment.updatedAt = Date()
        
        // Should not crash
        XCTAssertNoThrow(equipment.safeRecommendedBillingRate)
        XCTAssertEqual(equipment.safeRecommendedBillingRate, 0.0)
        
        // Employee with minimal data  
        let employee = Employee(context: viewContext)
        employee.id = UUID()
        employee.fullName = ""
        employee.position = ""
        employee.payType = ""
        employee.paySchedule = ""
        employee.isActive = true
        employee.createdAt = Date()
        employee.updatedAt = Date()
        
        XCTAssertNoThrow(employee.fullName)
        XCTAssertEqual(employee.fullName, "")
    }
} 