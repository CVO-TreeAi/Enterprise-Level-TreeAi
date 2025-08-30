import SwiftUI
import CoreData

struct LoadoutWizardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    // Existing loadout for editing (nil for new)
    let loadout: Loadout?
    
    // Form fields
    @State private var name = ""
    @State private var loadoutDescription = ""
    @State private var loadoutType = "Standard"
    @State private var primaryCategory = "Tree Removal"
    @State private var minimumCrewSize: Int = 2
    @State private var canScaleUp = false
    @State private var isActive = true
    
    // Personnel assignment
    @State private var selectedEmployees: Set<Employee> = []
    @State private var personnelCostPerHour: Double = 0.0
    
    // Equipment assignment  
    @State private var selectedEquipment: Set<Equipment> = []
    @State private var equipmentCostPerHour: Double = 0.0
    
    // Markup configuration
    @State private var markupMultiplier: Double = 3.0
    
    // Fetch data
    @FetchRequest(
        entity: Employee.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \Employee.fullName, ascending: true)],
        predicate: NSPredicate(format: "isActive == true")
    ) private var availableEmployees: FetchedResults<Employee>
    
    @FetchRequest(
        entity: Equipment.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \Equipment.name, ascending: true)],
        predicate: NSPredicate(format: "isActive == true")
    ) private var availableEquipment: FetchedResults<Equipment>
    
    // UI state
    @State private var currentStep = 0
    @State private var isLoading = false
    
    private let loadoutTypes = ["Light", "Standard", "Heavy", "Specialty"]
    private let categories = ["Tree Removal", "Pruning", "Stump Grinding", "Emergency", "Maintenance"]
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Progress indicator
                LoadoutWizardProgressView(currentStep: currentStep, totalSteps: 4)
                
                // Step content
                TabView(selection: $currentStep) {
                    basicInfoStep.tag(0)
                    personnelStep.tag(1)
                    equipmentStep.tag(2)
                    reviewStep.tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                
                // Navigation buttons
                navigationButtons
            }
            .navigationTitle(loadout == nil ? "New Loadout" : "Edit Loadout")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                leading: Button("Cancel") {
                    presentationMode.wrappedValue.dismiss()
                },
                trailing: EmptyView()
            )
        }
        .onAppear {
            if let loadout = loadout {
                populateFieldsForEditing(loadout)
            }
        }
    }
    
    // MARK: - Steps
    
    private var basicInfoStep: some View {
        ScrollView {
            VStack(spacing: 20) {
                FormCard(title: "Basic Information") {
                    VStack(spacing: 16) {
                        CustomTextField(
                            title: "Loadout Name",
                            text: $name,
                            placeholder: "e.g. Standard Tree Removal Crew"
                        )
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Loadout Type")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.textPrimary)
                            
                            Picker("Type", selection: $loadoutType) {
                                ForEach(loadoutTypes, id: \.self) { type in
                                    Text(type).tag(type)
                                }
                            }
                            .pickerStyle(SegmentedPickerStyle())
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Primary Category")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.textPrimary)
                            
                            Picker("Category", selection: $primaryCategory) {
                                ForEach(categories, id: \.self) { category in
                                    Text(category).tag(category)
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Minimum Crew Size")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.textPrimary)
                            
                            Stepper("\(minimumCrewSize) person\(minimumCrewSize == 1 ? "" : "s")", 
                                   value: $minimumCrewSize, 
                                   in: 1...10)
                        }
                        
                        Toggle("Can Scale Up", isOn: $canScaleUp)
                        Toggle("Active", isOn: $isActive)
                        
                        CustomTextField(
                            title: "Description (Optional)",
                            text: $loadoutDescription,
                            placeholder: "Describe when to use this loadout..."
                        )
                    }
                }
            }
            .padding()
        }
    }
    
    private var personnelStep: some View {
        ScrollView {
            VStack(spacing: 20) {
                FormCard(title: "Personnel Assignment") {
                    VStack(spacing: 16) {
                        HStack {
                            Text("Select Crew Members")
                                .font(.headline)
                                .compatibleFontWeight(.medium)
                            
                            Spacer()
                            
                            Text("Total: $\(String(format: "%.0f", personnelCostPerHour))/hr")
                                .font(.subheadline)
                                .compatibleFontWeight(.semibold)
                                .foregroundColor(.treeGreenLight)
                        }
                        
                        LazyVGrid(columns: [GridItem(.flexible())], spacing: 12) {
                            ForEach(availableEmployees, id: \.id) { employee in
                                PersonnelSelectionRow(
                                    employee: employee,
                                    isSelected: selectedEmployees.contains(employee)
                                ) {
                                    toggleEmployeeSelection(employee)
                                }
                            }
                        }
                        
                        if selectedEmployees.isEmpty {
                            InfoCard(
                                icon: "person.2",
                                title: "No Personnel Selected",
                                message: "Select at least \(minimumCrewSize) crew member(s) for this loadout",
                                style: .warning
                            )
                        }
                    }
                }
            }
            .padding()
        }
    }
    
    private var equipmentStep: some View {
        ScrollView {
            VStack(spacing: 20) {
                FormCard(title: "Equipment Assignment") {
                    VStack(spacing: 16) {
                        HStack {
                            Text("Select Equipment")
                                .font(.headline)
                                .compatibleFontWeight(.medium)
                            
                            Spacer()
                            
                            Text("Total: $\(String(format: "%.0f", equipmentCostPerHour))/hr")
                                .font(.subheadline)
                                .compatibleFontWeight(.semibold)
                                .foregroundColor(.treeGreenLight)
                        }
                        
                        LazyVGrid(columns: [GridItem(.flexible())], spacing: 12) {
                            ForEach(availableEquipment, id: \.id) { equipment in
                                EquipmentSelectionRow(
                                    equipment: equipment,
                                    isSelected: selectedEquipment.contains(equipment)
                                ) {
                                    toggleEquipmentSelection(equipment)
                                }
                            }
                        }
                        
                        if selectedEquipment.isEmpty {
                            InfoCard(
                                icon: "wrench.and.screwdriver",
                                title: "No Equipment Selected",
                                message: "Select equipment needed for this loadout",
                                style: .info
                            )
                        }
                    }
                }
            }
            .padding()
        }
    }
    
    private var reviewStep: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Summary
                FormCard(title: "Loadout Summary") {
                    VStack(spacing: 16) {
                        HStack {
                            Text(name)
                                .font(.headline)
                                .compatibleFontWeight(.semibold)
                            Spacer()
                            Text(loadoutType)
                                .font(.subheadline)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(Color.accentBlue.opacity(0.2))
                                .foregroundColor(.accentBlue)
                                .cornerRadius(8)
                        }
                        
                        if !loadoutDescription.isEmpty {
                            Text(loadoutDescription)
                                .font(.subheadline)
                                .foregroundColor(.textSecondary)
                        }
                    }
                }
                
                // Cost breakdown
                FormCard(title: "Cost Breakdown") {
                    VStack(spacing: 12) {
                        CostRow(label: "Personnel", amount: personnelCostPerHour)
                        CostRow(label: "Equipment", amount: equipmentCostPerHour)
                        CostRow(label: "Transport", amount: equipmentCostPerHour * 0.2)
                        
                        Divider()
                        
                        CostRow(
                            label: "Total Cost/Hour", 
                            amount: personnelCostPerHour + equipmentCostPerHour,
                            isTotal: true
                        )
                        
                        // Markup adjustment
                        VStack(spacing: 8) {
                            HStack {
                                Text("Markup Multiplier")
                                    .font(.subheadline)
                                    .compatibleFontWeight(.medium)
                                    .foregroundColor(.textPrimary)
                                
                                Spacer()
                                
                                HStack(spacing: 4) {
                                    TextField("3.0", value: $markupMultiplier, format: .number.precision(.fractionLength(1)))
                                        .keyboardType(.decimalPad)
                                        .multilineTextAlignment(.trailing)
                                        .frame(width: 50)
                                        .textFieldStyle(RoundedBorderTextFieldStyle())
                                    
                                    Text("x")
                                        .font(.subheadline)
                                        .foregroundColor(.textSecondary)
                                }
                            }
                            
                            Stepper("", value: $markupMultiplier, in: 1.0...10.0, step: 0.1)
                                .labelsHidden()
                        }
                        
                        CostRow(
                            label: "Billing Rate (\(String(format: "%.1f", markupMultiplier))x)", 
                            amount: (personnelCostPerHour + equipmentCostPerHour) * markupMultiplier,
                            isTotal: true,
                            color: .treeGreenLight
                        )
                    }
                }
                
                // Personnel list
                if !selectedEmployees.isEmpty {
                    FormCard(title: "Assigned Personnel (\(selectedEmployees.count))") {
                        VStack(spacing: 8) {
                            ForEach(Array(selectedEmployees), id: \.id) { employee in
                                HStack {
                                    Text(employee.fullName)
                                        .font(.subheadline)
                                    Spacer()
                                    Text("$\(String(format: "%.0f", employee.payRate))/hr")
                                        .font(.caption)
                                        .foregroundColor(.textSecondary)
                                }
                            }
                        }
                    }
                }
                
                // Equipment list
                if !selectedEquipment.isEmpty {
                    FormCard(title: "Assigned Equipment (\(selectedEquipment.count))") {
                        VStack(spacing: 8) {
                            ForEach(Array(selectedEquipment), id: \.id) { equipment in
                                HStack {
                                    Text(equipment.name)
                                        .font(.subheadline)
                                    Spacer()
                                    Text("$\(String(format: "%.0f", equipment.hourlyCost))/hr")
                                        .font(.caption)
                                        .foregroundColor(.textSecondary)
                                }
                            }
                        }
                    }
                }
            }
            .padding()
        }
    }
    
    // MARK: - Navigation
    
    private var navigationButtons: some View {
        HStack(spacing: 16) {
            if currentStep > 0 {
                Button("Previous") {
                    withAnimation {
                        currentStep -= 1
                    }
                }
                .foregroundColor(.accentBlue)
            }
            
            Spacer()
            
            if currentStep < 3 {
                Button("Next") {
                    withAnimation {
                        currentStep += 1
                    }
                }
                .disabled(!canProceedToNextStep)
                .foregroundColor(canProceedToNextStep ? .accentBlue : .gray)
            } else {
                Button(loadout == nil ? "Create Loadout" : "Update Loadout") {
                    saveLoadout()
                }
                .disabled(!canCompleteWizard || isLoading)
                .foregroundColor(canCompleteWizard ? .treeGreenLight : .gray)
            }
        }
        .padding()
    }
    
    // MARK: - Validation
    
    private var canProceedToNextStep: Bool {
        switch currentStep {
        case 0: return !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case 1: return selectedEmployees.count >= minimumCrewSize
        case 2: return true // Equipment is optional
        default: return true
        }
    }
    
    private var canCompleteWizard: Bool {
        return !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               selectedEmployees.count >= minimumCrewSize
    }
    
    // MARK: - Actions
    
    private func toggleEmployeeSelection(_ employee: Employee) {
        if selectedEmployees.contains(employee) {
            selectedEmployees.remove(employee)
        } else {
            selectedEmployees.insert(employee)
        }
        updatePersonnelCost()
    }
    
    private func toggleEquipmentSelection(_ equipment: Equipment) {
        if selectedEquipment.contains(equipment) {
            selectedEquipment.remove(equipment)
        } else {
            selectedEquipment.insert(equipment)
        }
        updateEquipmentCost()
    }
    
    private func updatePersonnelCost() {
        personnelCostPerHour = selectedEmployees.reduce(0) { total, employee in
            total + employee.payRate
        }
    }
    
    private func updateEquipmentCost() {
        equipmentCostPerHour = selectedEquipment.reduce(0) { total, equipment in
            total + equipment.hourlyCost
        }
    }
    
    private func saveLoadout() {
        isLoading = true
        
        let targetLoadout: Loadout
        if let existingLoadout = loadout {
            targetLoadout = existingLoadout
        } else {
            targetLoadout = Loadout(context: viewContext)
        }
        
        // Set basic properties
        targetLoadout.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        targetLoadout.loadoutDescription = loadoutDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : loadoutDescription
        targetLoadout.loadoutType = loadoutType
        targetLoadout.primaryCategory = primaryCategory
        targetLoadout.minimumCrewSize = Int16(minimumCrewSize)
        targetLoadout.canScaleUp = canScaleUp
        targetLoadout.isActive = isActive
        
        // Set cost structure
        targetLoadout.personnelCostPerHour = personnelCostPerHour
        targetLoadout.equipmentCostPerHour = equipmentCostPerHour
        targetLoadout.equipmentBillingRatePerHour = equipmentCostPerHour * markupMultiplier
        targetLoadout.recommendedBillingRate = (personnelCostPerHour + equipmentCostPerHour) * markupMultiplier
        
        // Store personnel and equipment assignments
        targetLoadout.assignedPersonnel = Array(selectedEmployees)
        targetLoadout.assignedEquipment = Array(selectedEquipment)
        
        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Error saving loadout: \(error)")
        }
        
        isLoading = false
    }
    
    private func populateFieldsForEditing(_ loadout: Loadout) {
        name = loadout.name
        loadoutDescription = loadout.loadoutDescription ?? ""
        loadoutType = loadout.loadoutType
        primaryCategory = loadout.primaryCategory ?? "Tree Removal"
        minimumCrewSize = Int(loadout.minimumCrewSize)
        canScaleUp = loadout.canScaleUp
        isActive = loadout.isActive
        
        personnelCostPerHour = loadout.personnelCostPerHour
        equipmentCostPerHour = loadout.equipmentCostPerHour
        
        // Calculate existing markup multiplier from billing rate and costs
        let totalCost = personnelCostPerHour + equipmentCostPerHour
        if totalCost > 0 {
            markupMultiplier = loadout.recommendedBillingRate / totalCost
        } else {
            markupMultiplier = 3.0 // Default fallback
        }
        
        selectedEmployees = Set(loadout.assignedPersonnel)
        selectedEquipment = Set(loadout.assignedEquipment)
    }
}

// MARK: - Supporting Views

struct LoadoutWizardProgressView: View {
    let currentStep: Int
    let totalSteps: Int
    
    private let stepTitles = ["Basic Info", "Personnel", "Equipment", "Review"]
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                ForEach(0..<totalSteps, id: \.self) { step in
                    Circle()
                        .fill(step <= currentStep ? Color.treeGreenLight : Color.gray.opacity(0.3))
                        .frame(width: 12, height: 12)
                    
                    if step < totalSteps - 1 {
                        Rectangle()
                            .fill(step < currentStep ? Color.treeGreenLight : Color.gray.opacity(0.3))
                            .frame(height: 2)
                    }
                }
            }
            
            HStack {
                ForEach(0..<totalSteps, id: \.self) { step in
                    Text(stepTitles[step])
                        .font(.caption)
                        .foregroundColor(step == currentStep ? .treeGreenLight : .textSecondary)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
    }
}

struct PersonnelSelectionRow: View {
    let employee: Employee
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(employee.fullName)
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    Text(employee.position)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("$\(String(format: "%.0f", employee.payRate))/hr")
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.treeGreenLight)
                    
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(isSelected ? .treeGreenLight : .gray)
                }
            }
            .padding(12)
            .background(isSelected ? Color.treeGreenLight.opacity(0.1) : Color.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.treeGreenLight : Color.borderGray, lineWidth: 1)
            )
            .cornerRadius(8)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct EquipmentSelectionRow: View {
    let equipment: Equipment
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(equipment.name)
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    Text(equipment.category)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("$\(String(format: "%.0f", equipment.hourlyCost))/hr")
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.treeGreenLight)
                    
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(isSelected ? .treeGreenLight : .gray)
                }
            }
            .padding(12)
            .background(isSelected ? Color.treeGreenLight.opacity(0.1) : Color.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.treeGreenLight : Color.borderGray, lineWidth: 1)
            )
            .cornerRadius(8)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct CostRow: View {
    let label: String
    let amount: Double
    var isTotal: Bool = false
    var color: Color = .textPrimary
    
    var body: some View {
        HStack {
            Text(label)
                .font(isTotal ? .subheadline : .caption)
                .fontWeight(isTotal ? .semibold : .medium)
                .foregroundColor(isTotal ? color : .textSecondary)
            
            Spacer()
            
            Text("$\(String(format: "%.0f", amount))/hr")
                .font(isTotal ? .subheadline : .caption)
                .fontWeight(isTotal ? .semibold : .medium)
                .foregroundColor(color)
        }
    }
} 