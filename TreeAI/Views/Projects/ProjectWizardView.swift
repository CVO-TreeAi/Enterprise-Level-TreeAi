import SwiftUI
import CoreData

struct ProjectWizardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @State private var projectNumber = ""
    @State private var projectDescription = ""
    @State private var selectedEquipmentIds: [String] = []
    @State private var selectedEmployeeIds: [String] = []
    @State private var selectedCustomer: Customer?
    @State private var selectedLoadout: Loadout?
    @State private var showingCustomerSelection = false
    @State private var contractAmount = ""
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Equipment.name, ascending: true)],
        animation: .default)
    private var equipment: FetchedResults<Equipment>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Employee.fullName, ascending: true)],
        animation: .default)
    private var employees: FetchedResults<Employee>
    
    @FetchRequest(
        entity: Loadout.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \Loadout.name, ascending: true)],
        predicate: NSPredicate(format: "isActive == true")
    ) private var loadouts: FetchedResults<Loadout>
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    projectInfoSection
                    customerSection
                    loadoutSection
                }
                .padding()
            }
            .navigationTitle("New Project")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.textPrimary)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        createProject()
                    }
                    .disabled(!canCreateProject)
                    .foregroundColor(canCreateProject ? .treeGreenLight : .textSecondary)
                }
            }
        }
        .sheet(isPresented: $showingCustomerSelection) {
            CustomerSelectionView(selectedCustomer: $selectedCustomer)
        }
    }
    
    private var projectInfoSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Project Information")
                    .font(.headline)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                Spacer()
            }
            
            VStack(spacing: 12) {
                HStack {
                    Text("Project Number")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                        .frame(width: 120, alignment: .leading)
                    
                    TextField("Enter project number", text: $projectNumber)
                        .textFieldStyle(CustomTextFieldStyle())
                }
                
                HStack {
                    Text("Description")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                        .frame(width: 120, alignment: .leading)
                    
                    TextField("Enter project description", text: $projectDescription)
                        .textFieldStyle(CustomTextFieldStyle())
                }
                
                HStack {
                    Text("Contract Amount")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                        .frame(width: 120, alignment: .leading)
                    
                    TextField("$0.00", text: $contractAmount)
                        .textFieldStyle(CustomTextFieldStyle())
                        .keyboardType(.decimalPad)
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    private var customerSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Customer")
                    .font(.headline)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                Spacer()
            }
            
            if let customer = selectedCustomer {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(customer.displayName)
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                        
                        if let email = customer.email, !email.isEmpty {
                            Text(email)
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                        }
                    }
                    
                    Spacer()
                    
                    Button("Change") {
                        showingCustomerSelection = true
                    }
                    .font(.caption)
                    .foregroundColor(.treeGreenLight)
                }
                .padding(12)
                .background(Color.treeGreenLight.opacity(0.1))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.treeGreenLight, lineWidth: 1)
                )
            } else {
                Button(action: {
                    showingCustomerSelection = true
                }) {
                    HStack {
                        Image(systemName: "person.badge.plus")
                            .font(.title2)
                            .foregroundColor(.treeGreenLight)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Select Customer")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.textPrimary)
                            
                            Text("Choose from existing customers")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    .padding(12)
                    .background(Color.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.borderGray, lineWidth: 1)
                    )
                    .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    private var loadoutSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Select Loadout")
                    .font(.headline)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                Spacer()
            }

            if loadouts.isEmpty {
                InfoCard(
                    icon: "person.2.badge.gearshape",
                    title: "No Loadouts Available",
                    message: "Create a loadout first to assign crew and equipment to projects",
                    style: .warning
                )
            } else {
                VStack(spacing: 12) {
                    ForEach(loadouts, id: \.id) { loadout in
                        LoadoutSelectionCard(
                            loadout: loadout,
                            isSelected: selectedLoadout?.id == loadout.id
                        ) {
                            selectedLoadout = loadout
                        }
                    }
                }
            }

            // Fallback: Equipment and Employee assignment if no loadout selected
            if selectedLoadout == nil {
                VStack(spacing: 16) {
                    HStack {
                        Text("Or manually assign:")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        Spacer()
                    }
                    
                    InfoCard(
                        icon: "info.circle",
                        title: "Manual Assignment",
                        message: "Create a loadout first for better project management, or manually select from available resources.",
                        style: .info
                    )
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    private func toggleEquipmentSelection(_ equipmentId: String) {
        if selectedEquipmentIds.contains(equipmentId) {
            selectedEquipmentIds.removeAll { $0 == equipmentId }
        } else {
            selectedEquipmentIds.append(equipmentId)
        }
    }
    
    private func toggleEmployeeSelection(_ employeeId: String) {
        if selectedEmployeeIds.contains(employeeId) {
            selectedEmployeeIds.removeAll { $0 == employeeId }
        } else {
            selectedEmployeeIds.append(employeeId)
        }
    }
    
    private func createProject() {
        let project = Project(context: viewContext)
        project.id = UUID()
        project.name = projectNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        project.projectNumber = projectNumber
        project.projectDescription = projectDescription
        project.customer = selectedCustomer
        project.createdAt = Date()
        project.updatedAt = Date()
        
        // Set contract amount
        if let amount = Double(contractAmount) {
            project.contractAmount = amount
        }
        
        // Set loadout if selected
        project.loadout = selectedLoadout
        
        // Calculate baseline costs based on loadout
        if let loadout = selectedLoadout {
            let estimatedHours = 8.0 // Default 8 hours estimate - TODO: Make this configurable
            project.baselineCost = estimatedHours * loadout.totalCostPerHour
            project.baselinePersonnelCost = estimatedHours * loadout.personnelCostPerHour
            project.baselineEquipmentCost = estimatedHours * loadout.equipmentCostPerHour
            project.baselineTransportCost = estimatedHours * loadout.transportCostPerHour
            project.estimatedDuration = estimatedHours
            // Set estimated revenue based on custom markup
            project.estimatedRevenue = estimatedHours * loadout.recommendedBillingRate
        }
        
        // Loadout assignments are handled through the loadout relationship
        
        // Save to Core Data with enhanced error handling
        print("🔄 Attempting to save new project: \(project.name)")
        print("🔍 Project details before save:")
        print("  - ID: \(project.safeId)")
        print("  - Name: '\(project.name)'")
        print("  - Number: '\(project.projectNumber)'")
        print("  - Customer: \(project.customer?.displayName ?? "None")")
        print("  - Loadout: \(project.loadout?.name ?? "None")")
        
        do {
            try viewContext.save()
            print("✅ Project saved successfully: \(project.name) (\(project.projectNumber))")
            
            // Verify the project was saved by fetching it
            let request = NSFetchRequest<Project>(entityName: "Project")
            request.predicate = NSPredicate(format: "id == %@", project.safeId as CVarArg)
            let savedProjects = try viewContext.fetch(request)
            
            if savedProjects.isEmpty {
                print("🔥 WARNING: Project not found after save!")
            } else {
                print("✅ Project verified in Core Data")
            }
            
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("🔥 Error creating project: \(error)")
            if let nsError = error as NSError? {
                print("🔥 Error details: \(nsError.userInfo)")
            }
        }
    }
    
    private var canCreateProject: Bool {
        let hasValidNumber = !projectNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasLoadout = selectedLoadout != nil
        return hasValidNumber && hasLoadout
    }
}

struct LoadoutSelectionCard: View {
    let loadout: Loadout
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(loadout.name)
                            .font(.subheadline)
                            .compatibleFontWeight(.semibold)
                            .foregroundColor(.textPrimary)
                            .lineLimit(1)

                        Text(loadout.loadoutType)
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.accentBlue.opacity(0.2))
                            .foregroundColor(.accentBlue)
                            .cornerRadius(4)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text("$\(Int(loadout.recommendedBillingRate))/hr")
                            .font(.subheadline)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.treeGreenLight)

                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(isSelected ? .treeGreenLight : .gray)
                            .font(.title3)
                    }
                }

                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: "person.2")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text("\(loadout.assignedPersonnel.count)")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }

                    HStack(spacing: 4) {
                        Image(systemName: "wrench.and.screwdriver")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text("\(loadout.assignedEquipment.count)")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }

                    Spacer()

                    Text("Cost: $\(Int(loadout.totalCostPerHour))/hr")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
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

// EquipmentSelectionRow and EmployeeSelectionRow are defined in LoadoutWizardView.swift

struct ProjectWizardView_Previews: PreviewProvider {
    static var previews: some View {
        ProjectWizardView()
            .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
    }
} 