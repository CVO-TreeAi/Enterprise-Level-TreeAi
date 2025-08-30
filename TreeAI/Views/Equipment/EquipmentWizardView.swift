import SwiftUI
import CoreData

struct EquipmentWizardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    // Optional equipment for editing
    let equipment: Equipment?
    
    init(equipment: Equipment? = nil) {
        self.equipment = equipment
    }
    
    // Basic Information
    @State private var name = ""
    @State private var makeModel = ""
    @State private var category = "Pickup Truck"
    @State private var equipmentType = "Owned Outright"
    @State private var serialNumber = ""
    @State private var purchaseDate = Date()
    @State private var assignedTo = ""
    @State private var status = "Active"
    
    // Financial Information
    @State private var replacementCost: Double = 0
    @State private var residualValue: Double = 0
    @State private var serviceLifeYears: Int = 5
    @State private var expectedAnnualHours: Double = 2000
    @State private var utilizationRate: Double = 0.75
    
    // Annual Costs
    @State private var fuelCostPerYear: Double = 0
    @State private var insuranceCostPerYear: Double = 0
    @State private var financingCostPerYear: Double = 0
    @State private var scheduledMaintenanceCostPerYear: Double = 0
    @State private var repairsCostPerYear: Double = 0
    @State private var consumablesCostPerYear: Double = 0
    @State private var storageCostPerYear: Double = 0
    @State private var transportationCostPerYear: Double = 0
    @State private var trainingCostPerYear: Double = 0
    @State private var otherCostPerYear: Double = 0
    
    // Maintenance
    @State private var maintenanceIntervalHours: Int = 250
    @State private var maintenanceIntervalMonths: Int = 6
    @State private var nextMaintenanceDate = Date().addingTimeInterval(86400 * 30)
    @State private var criticalSpareParts = ""
    
    @State private var notes = ""
    @State private var isLoading = false
    @State private var currentStep = 0
    
    let categories = [
        // Climbing & Aerial Access
        "Bucket Truck", "Crane Truck", "Spider Lift", "Climbing Gear",
        
        // Processing Equipment
        "Wood Chipper", "Stump Grinder", "Tub Grinder", "Horizontal Grinder",
        
        // Heavy Machinery
        "Excavator", "Wheel Loader", "Skid Steer", "Mini Skid", "Dozer", "Bulldozer",
        
        // Vehicles & Transport
        "Pickup Truck", "Dump Truck", "Log Truck", "Flatbed Truck", "Service Truck",
        
        // Trailers & Hauling
        "Equipment Trailer", "Chip Trailer", "Log Trailer", "Gooseneck Trailer",
        
        // Cutting & Hand Tools
        "Chainsaw", "Pole Saw", "Hand Tools", "Rigging Equipment",
        
        // Specialized Equipment
        "Grapple Truck", "Grapple Saw", "Mulcher", "Brush Hog", "Forestry Mulcher",
        
        // Safety & Support
        "Safety Equipment", "Generator", "Compressor", "Winch"
    ]
    let equipmentTypes = ["Owned Outright", "Financed", "Leased", "Rental", "Contract/Subcontractor"]
    let statusOptions = ["Active", "In Field", "At Yard", "In Maintenance", "Down for Repair", "Standby", "Seasonal Storage", "Retired", "Sold"]
    
    var totalAnnualCosts: Double {
        let depreciation = (replacementCost - residualValue) / Double(serviceLifeYears)
        return depreciation + financingCostPerYear + fuelCostPerYear + insuranceCostPerYear + 
        scheduledMaintenanceCostPerYear + repairsCostPerYear + consumablesCostPerYear +
        storageCostPerYear + transportationCostPerYear + trainingCostPerYear + otherCostPerYear
    }
    
    var costPerHour: Double {
        guard expectedAnnualHours > 0 else { return 0 }
        let billableHours = Double(expectedAnnualHours) * utilizationRate
        return totalAnnualCosts / billableHours
    }
    
    var recommendedBillingRate: Double {
        costPerHour // Just the cost - no profit markup for equipment alone
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Compact Header
                wizardHeader
                
                // Progress Steps
                compactProgressIndicator
                
                // Content
                ScrollView {
                    VStack(spacing: 16) {
                        switch currentStep {
                        case 0:
                            basicInformationStep
                        case 1:
                            financialAnalysisStep
                        case 2:
                            annualCostsStep
                        case 3:
                            maintenanceScheduleStep
                        default:
                            basicInformationStep
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 100)
                }
                
                // Sticky Bottom Navigation
                bottomNavigationBar
            }
            .background(Color.appBackground.ignoresSafeArea())
            .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                EmptyView()
            }
        }
        .navigationBarBackButtonHidden(true)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if let equipment = equipment {
                populateFieldsForEditing(equipment)
            }
        }
    }
    
    private var wizardHeader: some View {
        VStack(spacing: 12) {
            HStack {
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    Text("Cancel")
                        .font(.subheadline)
                        .foregroundColor(.treeGreenLight)
                }
                
                Spacer()
                
                Text(equipment == nil ? "Add Equipment" : "Edit Equipment")
                    .font(.headline)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                
                Spacer()
                
                Button(action: {
                    if equipment == nil {
                        addEquipment()
                    } else {
                        updateEquipment()
                    }
                }) {
                    Text("Save")
                        .font(.subheadline)
                        .foregroundColor(canCompleteWizard ? .treeGreenLight : .textSecondary)
                }
                .disabled(!canCompleteWizard)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .background(Color.cardHeaderBackground)
    }
    
    private var compactProgressIndicator: some View {
        HStack(spacing: 0) {
            ForEach(0..<4) { step in
                VStack(spacing: 6) {
                    Circle()
                        .fill(step <= currentStep ? Color.treeGreenLight : Color.borderGray)
                        .frame(width: 8, height: 8)
                    
                    Text(stepTitles[step])
                        .font(.caption2)
                        .foregroundColor(step <= currentStep ? .treeGreenLight : .textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                
                if step < 3 {
                    Rectangle()
                        .fill(step < currentStep ? Color.treeGreenLight : Color.borderGray)
                        .frame(height: 1)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.cardBackground)
    }
    
    private let stepTitles = ["Basic Info", "Financial Analysis", "Annual Costs", "Maintenance"]
    
    private var basicInformationStep: some View {
        VStack(spacing: 16) {
            // Essential Details
            WizardSection(title: "Essential Details", icon: "info.circle.fill") {
                VStack(spacing: 12) {
                    CompactTextField(title: "Equipment Name", text: $name, placeholder: "e.g., CAT 265 XPS", isRequired: true)
                    CompactTextField(title: "Make & Model", text: $makeModel, placeholder: "e.g., Caterpillar 265", isRequired: true)
                    CompactTextField(title: "Serial Number", text: $serialNumber, placeholder: "Optional")
                }
            }
            
            // Classification
            WizardSection(title: "Classification", icon: "tag.fill") {
                VStack(spacing: 12) {
                    CompactPicker(title: "Category", selection: $category, options: categories)
                    CompactPicker(title: "Equipment Type", selection: $equipmentType, options: equipmentTypes)
                    CompactPicker(title: "Status", selection: $status, options: statusOptions)
                }
            }
            
            // Assignment & Purchase
            WizardSection(title: "Assignment & Purchase", icon: "calendar.circle.fill") {
                VStack(spacing: 12) {
                    CompactTextField(title: "Assigned To", text: $assignedTo, placeholder: "Location or crew")
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Purchase Date")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                        
                        DatePicker("", selection: $purchaseDate, displayedComponents: .date)
                            .datePickerStyle(CompactDatePickerStyle())
                            .accentColor(.treeGreenLight)
                    }
                }
            }
        }
    }
    
    private var financialAnalysisStep: some View {
        VStack(spacing: 16) {
            // Investment Details
            WizardSection(title: "Investment Details", icon: "dollarsign.circle.fill") {
                VStack(spacing: 12) {
                    CompactCurrencyField(title: "Replacement Cost", value: $replacementCost, isRequired: true)
                    CompactCurrencyField(title: "Residual Value", value: $residualValue)
                    CompactIntegerField(title: "Service Life (Years)", value: $serviceLifeYears, range: 1...50)
                }
            }
            
            // Utilization Analysis
            WizardSection(title: "Utilization Analysis", icon: "chart.bar.fill") {
                VStack(spacing: 12) {
                    CompactDoubleField(title: "Expected Annual Hours", value: $expectedAnnualHours, range: 100...8760)
                    CompactPercentageField(title: "Utilization Rate", value: $utilizationRate)
                }
            }
            
            // Real-time Analysis
            if replacementCost > 0 && expectedAnnualHours > 0 {
                WizardSection(title: "Cost Analysis", icon: "calculator.fill") {
                    VStack(spacing: 8) {
                        AnalysisRow(label: "Annual Depreciation", value: "$\(String(format: "%.0f", (replacementCost - residualValue) / Double(serviceLifeYears)))")
                        AnalysisRow(label: "Cost per Billable Hour", value: "$\(String(format: "%.2f", costPerHour))")
                        AnalysisRow(label: "Recommended Billing Rate", value: "$\(String(format: "%.2f", recommendedBillingRate))", isHighlighted: true)
                    }
                }
            }
        }
    }
    
    private var annualCostsStep: some View {
        VStack(spacing: 16) {
            // Operating Costs
            WizardSection(title: "Operating Costs", icon: "fuelpump.fill") {
                VStack(spacing: 12) {
                    CompactCurrencyField(title: "Fuel", value: $fuelCostPerYear)
                    CompactCurrencyField(title: "Insurance", value: $insuranceCostPerYear)
                    CompactCurrencyField(title: "Financing", value: $financingCostPerYear)
                }
            }
            
            // Maintenance Costs
            WizardSection(title: "Maintenance Costs", icon: "wrench.fill") {
                VStack(spacing: 12) {
                    CompactCurrencyField(title: "Scheduled Maintenance", value: $scheduledMaintenanceCostPerYear)
                    CompactCurrencyField(title: "Repairs", value: $repairsCostPerYear)
                    CompactCurrencyField(title: "Consumables", value: $consumablesCostPerYear)
                }
            }
            
            // Additional Costs
            WizardSection(title: "Additional Costs", icon: "plus.circle.fill") {
                VStack(spacing: 12) {
                    CompactCurrencyField(title: "Storage", value: $storageCostPerYear)
                    CompactCurrencyField(title: "Transportation", value: $transportationCostPerYear)
                    CompactCurrencyField(title: "Training", value: $trainingCostPerYear)
                    CompactCurrencyField(title: "Other", value: $otherCostPerYear)
                }
            }
            
            // Cost Summary
            if totalAnnualCosts > 0 {
                WizardSection(title: "Cost Summary", icon: "sum") {
                    VStack(spacing: 8) {
                        AnalysisRow(label: "Total Annual Costs", value: "$\(String(format: "%.0f", totalAnnualCosts))", isHighlighted: true)
                        if expectedAnnualHours > 0 {
                            AnalysisRow(label: "Cost per Hour", value: "$\(String(format: "%.2f", costPerHour))")
                            AnalysisRow(label: "Recommended Rate", value: "$\(String(format: "%.2f", recommendedBillingRate))")
                        }
                    }
                }
            }
        }
    }
    
    private var maintenanceScheduleStep: some View {
        VStack(spacing: 16) {
            // Maintenance Schedule
            WizardSection(title: "Maintenance Schedule", icon: "calendar.badge.clock") {
                VStack(spacing: 12) {
                    CompactIntegerField(title: "Interval (Hours)", value: $maintenanceIntervalHours, range: 10...2000)
                    CompactIntegerField(title: "Interval (Months)", value: $maintenanceIntervalMonths, range: 1...24)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Next Maintenance Date")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                        
                        DatePicker("", selection: $nextMaintenanceDate, displayedComponents: .date)
                            .datePickerStyle(CompactDatePickerStyle())
                            .accentColor(.treeGreenLight)
                    }
                }
            }
            
            // Spare Parts & Notes
            WizardSection(title: "Spare Parts & Notes", icon: "doc.text.fill") {
                VStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Critical Spare Parts")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                        
                        CompatibleTextField(title: "List critical spare parts...", text: $criticalSpareParts, axis: .vertical)
                            .textFieldStyle(PlainTextFieldStyle())
                            .padding(12)
                            .background(Color.cardBackground)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.borderGray, lineWidth: 1)
                            )
                            .foregroundColor(.textPrimary)
                            .compatibleLineLimit(3...6)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Additional Notes")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                        
                        CompatibleTextField(title: "Any additional notes...", text: $notes, axis: .vertical)
                            .compatibleLineLimit(3...6)
                    }
                }
            }
            
            // Final Summary
            WizardSection(title: "Equipment Summary", icon: "checkmark.circle.fill") {
                VStack(spacing: 8) {
                    AnalysisRow(label: "Equipment", value: "\(name) - \(makeModel)")
                    AnalysisRow(label: "Category", value: "\(category) (\(equipmentType))")
                    if replacementCost > 0 {
                        AnalysisRow(label: "Investment", value: "$\(String(format: "%.0f", replacementCost))")
                    }
                    if totalAnnualCosts > 0 {
                        AnalysisRow(label: "Annual Costs", value: "$\(String(format: "%.0f", totalAnnualCosts))")
                        AnalysisRow(label: "Billing Rate", value: "$\(String(format: "%.2f", recommendedBillingRate))/hr", isHighlighted: true)
                    }
                }
            }
        }
    }
    
    private var bottomNavigationBar: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.borderGray)
                .frame(height: 1)
            
            HStack(spacing: 12) {
                if currentStep > 0 {
                    Button(action: { 
                        withAnimation(.easeInOut(duration: 0.2)) {
                            currentStep -= 1
                        }
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 14, weight: .medium))
                            Text("Previous")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                        }
                        .foregroundColor(.textSecondary)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color.cardBackground)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.borderGray, lineWidth: 1)
                        )
                    }
                }
                
                Spacer()
                
                Button(action: { 
                    if currentStep < 3 {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            currentStep += 1
                        }
                    } else {
                        addEquipment()
                    }
                }) {
                    HStack(spacing: 8) {
                        Text(currentStep < 3 ? "Next" : (isLoading ? "Adding..." : "Add Equipment"))
                            .font(.subheadline)
                            .compatibleFontWeight(.semibold)
                        
                        if !isLoading {
                            Image(systemName: currentStep < 3 ? "chevron.right" : "plus.circle.fill")
                                .font(.system(size: 14, weight: .medium))
                        }
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(canProceedFromCurrentStep ? Color.treeGreenLight : Color.textSecondary)
                    .cornerRadius(8)
                }
                .disabled(!canProceedFromCurrentStep || isLoading)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.cardHeaderBackground)
        }
    }
    
    private var canProceedFromCurrentStep: Bool {
        switch currentStep {
        case 0:
            return !name.isEmpty && !makeModel.isEmpty
        case 1:
            return replacementCost > 0 && expectedAnnualHours > 0
        case 2, 3:
            return true
        default:
            return false
        }
    }
    
    private var canCompleteWizard: Bool {
        !name.isEmpty && !makeModel.isEmpty && replacementCost > 0 && expectedAnnualHours > 0
    }
    
    private func addEquipment() {
        guard canCompleteWizard else { return }
        
        isLoading = true
        
        withAnimation {
            let newEquipment = Equipment(context: viewContext)
            newEquipment.id = UUID()
            newEquipment.name = name
            newEquipment.makeModel = makeModel
            newEquipment.category = category
            // newEquipment.equipmentType = equipmentType // Property removed in new model
            newEquipment.serialNumber = serialNumber.isEmpty ? nil : serialNumber
            newEquipment.purchaseDate = purchaseDate
            newEquipment.purchasePrice = replacementCost
            newEquipment.currentValue = replacementCost
            newEquipment.assignedTo = assignedTo
            newEquipment.status = status
            
            // Set simplified properties (many old properties removed in new model)
            newEquipment.residualValue = residualValue
            newEquipment.expectedLifeHours = expectedAnnualHours * Double(serviceLifeYears)
            // newEquipment.utilizationRate = utilizationRate // Property is computed in new model
            // newEquipment.profitMarginTarget = targetProfitMargin // Property removed in new model
            
            // Set simplified maintenance cost (combining multiple old properties)
            let combinedMaintenanceCost = scheduledMaintenanceCostPerYear + repairsCostPerYear
            newEquipment.maintenanceCostPerYear = combinedMaintenanceCost
            
            // Set maintenance details (simplified in new model)
            newEquipment.maintenanceIntervalHours = Int16(maintenanceIntervalHours)
            newEquipment.lastMaintenanceDate = nextMaintenanceDate
            newEquipment.notes = notes.isEmpty ? nil : notes
            
            newEquipment.isActive = true
            newEquipment.createdAt = Date()
            newEquipment.updatedAt = Date()
            newEquipment.usageHours = 0
            
            // Calculate and set derived values with proper cost breakdown
            let calculatedHourlyOperatingCost = (fuelCostPerYear + insuranceCostPerYear + scheduledMaintenanceCostPerYear + repairsCostPerYear) / expectedAnnualHours
            
            // Calculate depreciation per hour
            let totalLifeHours = expectedAnnualHours * Double(serviceLifeYears)
            let hourlyDepreciation = (replacementCost - residualValue) / totalLifeHours
            
            // Calculate total cost per hour (operating + depreciation)
            let totalCostPerHour = calculatedHourlyOperatingCost + hourlyDepreciation
            
            // Set billing rate to the actual cost (no profit markup for equipment alone)
            let calculatedHourlyBillingRate = totalCostPerHour
            
            // Set the values
            newEquipment.hourlyOperatingCost = calculatedHourlyOperatingCost
            newEquipment.hourlyBillingRate = calculatedHourlyBillingRate
            newEquipment.expectedLifeHours = totalLifeHours
            
            do {
                try viewContext.save()
                presentationMode.wrappedValue.dismiss()
            } catch {
                print("Error saving equipment: \(error)")
            }
        }
        
        isLoading = false
    }
    
    private func updateEquipment() {
        guard let equipment = equipment, canCompleteWizard else { return }
        
        isLoading = true
        
        withAnimation {
            // Update existing equipment
            equipment.name = name
            equipment.makeModel = makeModel
            equipment.category = category
            equipment.serialNumber = serialNumber.isEmpty ? nil : serialNumber
            equipment.purchaseDate = purchaseDate
            equipment.purchasePrice = replacementCost
            equipment.currentValue = replacementCost
            equipment.assignedTo = assignedTo
            equipment.status = status
            
            // Update financial properties
            equipment.residualValue = residualValue
            equipment.expectedLifeHours = expectedAnnualHours * Double(serviceLifeYears)
            
            // Update maintenance properties
            let combinedMaintenanceCost = scheduledMaintenanceCostPerYear + repairsCostPerYear
            equipment.maintenanceCostPerYear = combinedMaintenanceCost
            equipment.maintenanceIntervalHours = Int16(maintenanceIntervalHours)
            equipment.lastMaintenanceDate = nextMaintenanceDate
            equipment.notes = notes.isEmpty ? nil : notes
            
            // Update operational costs with proper cost breakdown
            let calculatedHourlyOperatingCost = (fuelCostPerYear + insuranceCostPerYear + scheduledMaintenanceCostPerYear + repairsCostPerYear) / expectedAnnualHours
            
            // Calculate depreciation per hour
            let totalLifeHours = expectedAnnualHours * Double(serviceLifeYears)
            let hourlyDepreciation = (replacementCost - residualValue) / totalLifeHours
            
            // Calculate total cost per hour (operating + depreciation)
            let totalCostPerHour = calculatedHourlyOperatingCost + hourlyDepreciation
            
            // Set billing rate to the actual cost (no profit markup for equipment alone)
            let calculatedHourlyBillingRate = totalCostPerHour
            
            // Set the values
            equipment.hourlyOperatingCost = calculatedHourlyOperatingCost
            equipment.hourlyBillingRate = calculatedHourlyBillingRate
            equipment.expectedLifeHours = totalLifeHours
            
            equipment.updatedAt = Date()
            
            do {
                try viewContext.save()
                presentationMode.wrappedValue.dismiss()
            } catch {
                print("Error updating equipment: \(error)")
            }
        }
        
        isLoading = false
    }
    
    private func populateFieldsForEditing(_ equipment: Equipment) {
        name = equipment.name
        makeModel = equipment.makeModel
        category = equipment.category
        serialNumber = equipment.serialNumber ?? ""
        purchaseDate = equipment.purchaseDate
        assignedTo = equipment.assignedTo ?? ""
        status = equipment.status
        
        // Financial fields
        replacementCost = equipment.purchasePrice
        residualValue = equipment.residualValue
        serviceLifeYears = Int(equipment.expectedLifeHours / 2000) // Estimate based on 2000 hours/year
        expectedAnnualHours = 2000 // Default estimate
        utilizationRate = 0.75 // Default estimate
        
        // Maintenance fields
        scheduledMaintenanceCostPerYear = equipment.maintenanceCostPerYear
        repairsCostPerYear = 0 // Default since it's combined
        maintenanceIntervalHours = Int(equipment.maintenanceIntervalHours)
        nextMaintenanceDate = equipment.lastMaintenanceDate ?? Date().addingTimeInterval(86400 * 30)
        notes = equipment.notes ?? ""
        
        // Operational costs - reverse calculate from existing hourly rates
        fuelCostPerYear = equipment.hourlyOperatingCost * expectedAnnualHours * 0.6 // Estimate 60% fuel
        insuranceCostPerYear = equipment.hourlyOperatingCost * expectedAnnualHours * 0.4 // Estimate 40% insurance
    }
}

// MARK: - Supporting Views

struct WizardSection<Content: View>: View {
    let title: String
    let icon: String
    let content: Content
    
    init(title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.treeGreenLight)
                
                Text(title)
                    .font(.headline)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                
                Spacer()
            }
            
            content
        }
        .padding(16)
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
}

struct CompactTextField: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    var isRequired: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                if isRequired {
                    Text("*")
                        .font(.subheadline)
                        .foregroundColor(.statusError)
                }
            }
            
            TextField(placeholder, text: $text)
                .textFieldStyle(PlainTextFieldStyle())
                .padding(12)
                .background(Color.cardBackground)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(text.isEmpty && isRequired ? Color.statusError : Color.borderGray, lineWidth: 1)
                )
                .foregroundColor(.textPrimary)
        }
    }
}

struct CompactPicker: View {
    let title: String
    @Binding var selection: String
    let options: [String]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline)
                .compatibleFontWeight(.medium)
                .foregroundColor(.textPrimary)
            
            Menu {
                ForEach(options, id: \.self) { option in
                    Button(option) {
                        selection = option
                    }
                }
            } label: {
                HStack {
                    Text(selection)
                        .foregroundColor(.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.textSecondary)
                }
                .padding(12)
                .background(Color.cardBackground)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.borderGray, lineWidth: 1)
                )
            }
        }
    }
}

struct CompactCurrencyField: View {
    let title: String
    @Binding var value: Double
    var isRequired: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                if isRequired {
                    Text("*")
                        .font(.subheadline)
                        .foregroundColor(.statusError)
                }
            }
            
            HStack {
                Text("$")
                    .foregroundColor(.textSecondary)
                
                TextField("0", value: $value, format: .number)
                    .textFieldStyle(PlainTextFieldStyle())
                    .foregroundColor(.textPrimary)
                    .keyboardType(.decimalPad)
            }
            .padding(12)
            .background(Color.cardBackground)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(value == 0 && isRequired ? Color.statusError : Color.borderGray, lineWidth: 1)
            )
        }
    }
}

struct CompactIntegerField: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline)
                .compatibleFontWeight(.medium)
                .foregroundColor(.textPrimary)
            
            TextField("", value: $value, formatter: NumberFormatter())
                .textFieldStyle(PlainTextFieldStyle())
                .padding(12)
                .background(Color.cardBackground)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.borderGray, lineWidth: 1)
                )
                .foregroundColor(.textPrimary)
                .keyboardType(.numberPad)
        }
    }
}

struct CompactDoubleField: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline)
                .compatibleFontWeight(.medium)
                .foregroundColor(.textPrimary)

            TextField("", value: $value, format: .number)
                .textFieldStyle(PlainTextFieldStyle())
                .padding(12)
                .background(Color.cardBackground)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.borderGray, lineWidth: 1)
                )
                .foregroundColor(.textPrimary)
                .keyboardType(.decimalPad)
        }
    }
}

struct CompactPercentageField: View {
    let title: String
    @Binding var value: Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline)
                .compatibleFontWeight(.medium)
                .foregroundColor(.textPrimary)
            
            HStack {
                TextField("0", value: $value, format: .percent)
                    .textFieldStyle(PlainTextFieldStyle())
                    .foregroundColor(.textPrimary)
                    .keyboardType(.decimalPad)
            }
            .padding(12)
            .background(Color.cardBackground)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.borderGray, lineWidth: 1)
            )
        }
    }
}

struct AnalysisRow: View {
    let label: String
    let value: String
    var isHighlighted: Bool = false
    
    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.textSecondary)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .fontWeight(isHighlighted ? .bold : .medium)
                .foregroundColor(isHighlighted ? .treeGreenLight : .textPrimary)
        }
    }
}

#Preview {
    EquipmentWizardView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 