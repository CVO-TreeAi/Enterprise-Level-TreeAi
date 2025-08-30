import SwiftUI
import CoreData

struct ProjectSetupWizardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @State private var projectName = ""
    @State private var clientName = ""
    @State private var clientPhone = ""
    @State private var clientEmail = ""
    @State private var projectDescription = ""
    @State private var destinationAddress = ""
    @State private var estimatedDuration: Double = 8.0
    @State private var contractAmount: Double = 0.0
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section("Project Information") {
                    TextField("Project Name", text: $projectName)
                    CompatibleTextField(title: "Description", text: $projectDescription, axis: .vertical)
                        .compatibleLineLimit(3...6)
                }
                
                Section("Client Information") {
                    TextField("Client Name", text: $clientName)
                    TextField("Phone", text: $clientPhone)
                    TextField("Email", text: $clientEmail)
                        .keyboardType(.emailAddress)
                    CompatibleTextField(title: "Job Site Address", text: $destinationAddress, axis: .vertical)
                        .compatibleLineLimit(2...4)
                }
                
                Section("Project Details") {
                    HStack {
                        Text("Estimated Duration")
                        Spacer()
                        TextField("Hours", value: $estimatedDuration, format: .number)
                            .textFieldStyle(CustomTextFieldStyle())
                            .frame(width: 80)
                        Text("hours")
                    }
                    
                    HStack {
                        Text("Contract Amount")
                        Spacer()
                        TextField("Amount", value: $contractAmount, format: .currency(code: "USD"))
                            .textFieldStyle(CustomTextFieldStyle())
                            .frame(width: 120)
                    }
                }
                
                Section("Cost Estimate") {
                    HStack {
                        Text("Estimated Total Cost")
                        Spacer()
                        Text(String(format: "$%.2f", calculateBaselineCost()))
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Estimated Profit")
                        Spacer()
                        Text(String(format: "$%.2f", estimatedProfit))
                            .foregroundColor(estimatedProfit > 0 ? .green : .red)
                    }
                }
            }
            .navigationTitle("New Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        createProject()
                    }
                    .disabled(!canCreateProject)
                }
            }
            .alert("Error", isPresented: $showingAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    private var canCreateProject: Bool {
        !projectName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !clientName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        estimatedDuration > 0 &&
        contractAmount > 0
    }
    
    private var estimatedProfit: Double {
        contractAmount - calculateBaselineCost()
    }
    
    private func calculateBaselineCost() -> Double {
        // Simplified cost calculation - $125/hour default rate
        return estimatedDuration * 125.0
    }
    
    private func createProject() {
        let project = Project(context: viewContext)
        
        // Basic information
        project.id = UUID()
        project.name = projectName.trimmingCharacters(in: .whitespacesAndNewlines)
        project.projectDescription = projectDescription.isEmpty ? nil : projectDescription
        project.projectNumber = generateProjectNumber()
        
        // Create or find customer
        let customer = Customer(context: viewContext)
        customer.id = UUID()
        customer.displayName = clientName.trimmingCharacters(in: .whitespacesAndNewlines)
        customer.primaryPhone = clientPhone.isEmpty ? nil : clientPhone
        customer.email = clientEmail.isEmpty ? nil : clientEmail
        customer.createdAt = Date()
        
        // Link customer to project
        project.customer = customer
        project.destinationAddress = destinationAddress.isEmpty ? nil : destinationAddress
        
        // Project details
        project.estimatedDuration = estimatedDuration
        project.contractAmount = contractAmount
        project.bidAmount = contractAmount
        project.estimatedRevenue = contractAmount
        
        // Simplified baseline costs
        let baselineCost = calculateBaselineCost()
        project.baselineCost = baselineCost
        project.baselinePersonnelCost = baselineCost * 0.4  // 40% personnel
        project.baselineEquipmentCost = baselineCost * 0.4  // 40% equipment
        project.baselineTransportCost = baselineCost * 0.2  // 20% transport
        
        // Status and dates
        project.projectPhase = "Setup"
        project.isActive = false
        project.isCompleted = false
        project.createdAt = Date()
        project.updatedAt = Date()
        
        // Financial calculations
        project.targetProfitMargin = (contractAmount - baselineCost) / contractAmount
        
        // Default values
        project.estimatedDistance = 0.0
        project.estimatedTravelTime = 0.0
        
        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            alertMessage = "Failed to create project: \(error.localizedDescription)"
            showingAlert = true
        }
    }
    
    private func generateProjectNumber() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy"
        let year = formatter.string(from: Date())
        
        // Simple counter - in production, this would be more sophisticated
        let count = (try? viewContext.count(for: Project.fetchRequest())) ?? 0
        return "\(year)-\(String(format: "%03d", count + 1))"
    }
}

struct ProjectSetupWizardView_Previews: PreviewProvider {
    static var previews: some View {
        ProjectSetupWizardView()
            .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
    }
}

 