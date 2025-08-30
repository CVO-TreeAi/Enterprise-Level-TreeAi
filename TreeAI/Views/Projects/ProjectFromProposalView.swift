import SwiftUI
import CoreData

struct ProjectFromProposalView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    let proposal: Proposal
    
    @State private var projectPhase: String = "Setup"
    @State private var additionalNotes = ""
    @State private var scheduledStartDate = Date()
    @State private var expectedDuration: Double = 0.0
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Proposal Summary Header
                    proposalSummaryHeader
                    
                    // Project Configuration
                    projectConfigurationSection
                    
                    // Financial Baseline (from Proposal)
                    financialBaselineSection
                    
                    // Project Timeline
                    timelineSection
                    
                    // Additional Notes
                    notesSection
                    
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.bottom, 100)
            }
            .navigationTitle("Create Project")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color.appBackground)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.statusError)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create Project") {
                        createProjectFromProposal()
                    }
                    .foregroundColor(.treeGreenLight)
                    .compatibleFontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
        .alert("Project Creation", isPresented: $showingAlert) {
            Button("OK") { }
        } message: {
            Text(alertMessage)
        }
    }
    
    // MARK: - Proposal Summary Header
    private var proposalSummaryHeader: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Converting Proposal to Project")
                        .font(.headline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Text(proposal.title)
                        .font(.title2)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.treeGreenLight)
                    
                    if let customer = proposal.customer {
                        Text(customer.displayName)
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("$\(String(format: "%.0f", proposal.proposalTotal))")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.treeGreenLight)
                    
                    Text("Proposal Value")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            
            // Key Proposal Metrics
            HStack(spacing: 16) {
                MetricTile(
                    title: "Service Area",
                    value: "\(String(format: "%.1f", proposal.projectSizeAcres)) acres",
                    icon: "leaf.fill"
                )
                
                MetricTile(
                    title: "DBH Package",
                    value: "\(proposal.dbhPackageInches)\" DBH",
                    icon: "circle.dotted"
                )
                
                MetricTile(
                    title: "Travel Time",
                    value: "\(String(format: "%.1f", proposal.estimatedTravelTimeHours))h",
                    icon: "car.fill"
                )
            }
        }
        .padding(20)
        .background(Color.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    // MARK: - Project Configuration
    private var projectConfigurationSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Project Configuration")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                // Project Phase Selection
                VStack(alignment: .leading, spacing: 8) {
                    Text("Project Phase")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    HStack(spacing: 12) {
                        ForEach(["Setup", "Active", "Scheduled"], id: \.self) { phase in
                            Button(action: { projectPhase = phase }) {
                                HStack {
                                    Image(systemName: projectPhase == phase ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(projectPhase == phase ? .treeGreenLight : .textSecondary)
                                    Text(phase)
                                        .foregroundColor(.textPrimary)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(projectPhase == phase ? Color.treeGreenLight.opacity(0.1) : Color.clear)
                                .cornerRadius(8)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        Spacer()
                    }
                }
                
                // Expected Duration (Smart Default from Proposal)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Expected Duration")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    HStack {
                        TextField("Hours", value: $expectedDuration, format: .number.precision(.fractionLength(1)))
                            .textFieldStyle(CustomTextFieldStyle())
                            .keyboardType(.decimalPad)
                            .onAppear {
                                // Smart default based on proposal data
                                expectedDuration = calculateEstimatedDuration()
                            }
                        
                        Text("hours")
                            .foregroundColor(.textSecondary)
                    }
                    
                    Text("Based on proposal scope and historical data")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
        }
        .padding(20)
        .background(Color.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    // MARK: - Financial Baseline
    private var financialBaselineSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Financial Baseline (From Proposal)")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 12) {
                FinancialRow(
                    label: "Contract Amount",
                    value: proposal.proposalTotal,
                    color: .treeGreenLight,
                    note: "Total proposal value"
                )
                
                FinancialRow(
                    label: "Travel Costs",
                    value: proposal.totalTravelCost,
                    color: .statusInfo,
                    note: "Round trip from business address"
                )
                
                FinancialRow(
                    label: "Service Area Cost",
                    value: proposal.projectAreaCost,
                    color: .statusWarning,
                    note: "\(String(format: "%.1f", proposal.projectSizeAcres)) acres × $\(String(format: "%.0f", proposal.dbhPackageBasePrice))"
                )
                
                if let loadout = proposal.loadout {
                    FinancialRow(
                        label: "Estimated Personnel Cost",
                        value: expectedDuration * loadout.personnelCostPerHour,
                        color: .textSecondary,
                        note: "\(String(format: "%.1f", expectedDuration))h × $\(String(format: "%.0f", loadout.personnelCostPerHour))/h"
                    )
                    
                    FinancialRow(
                        label: "Estimated Equipment Cost",
                        value: expectedDuration * loadout.equipmentCostPerHour,
                        color: .textSecondary,
                        note: "\(String(format: "%.1f", expectedDuration))h × $\(String(format: "%.0f", loadout.equipmentCostPerHour))/h"
                    )
                    
                    let totalCosts = proposal.totalTravelCost + (expectedDuration * loadout.totalCostPerHour)
                    let projectedProfit = proposal.proposalTotal - totalCosts
                    let profitMargin = proposal.proposalTotal > 0 ? (projectedProfit / proposal.proposalTotal) * 100 : 0
                    
                    Divider()
                        .background(Color.borderGray)
                    
                    FinancialRow(
                        label: "Projected Profit Margin",
                        value: projectedProfit,
                        color: projectedProfit > 0 ? .statusSuccess : .statusError,
                        note: "\(String(format: "%.1f", profitMargin))% margin"
                    )
                }
            }
        }
        .padding(20)
        .background(Color.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    // MARK: - Timeline Section
    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Project Timeline")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Scheduled Start Date")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    DatePicker("Start Date", selection: $scheduledStartDate, displayedComponents: .date)
                        .datePickerStyle(CompactDatePickerStyle())
                        .accentColor(.treeGreenLight)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Project Phases")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    VStack(spacing: 8) {
                        PhaseRow(phase: "Setup", description: "Site planning, equipment staging", isActive: projectPhase == "Setup")
                        PhaseRow(phase: "Active", description: "On-site work execution", isActive: projectPhase == "Active")
                        PhaseRow(phase: "Completed", description: "Final cleanup and invoicing", isActive: false)
                    }
                }
            }
        }
        .padding(20)
        .background(Color.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    // MARK: - Notes Section
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Project Notes")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 12) {
                if let proposalNotes = proposal.notes, !proposalNotes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("From Proposal:")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textSecondary)
                        
                        Text(proposalNotes)
                            .font(.subheadline)
                            .foregroundColor(.textPrimary)
                            .padding(12)
                            .background(Color.statusInfo.opacity(0.1))
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.statusInfo.opacity(0.3), lineWidth: 1)
                            )
                    }
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Additional Project Notes")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    TextField("Site access, special considerations, crew notes...", text: $additionalNotes)
                        .textFieldStyle(CustomTextFieldStyle())
                        .lineLimit(6)
                }
            }
        }
        .padding(20)
        .background(Color.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    // MARK: - Helper Functions
    
    private func calculateEstimatedDuration() -> Double {
        // Smart estimation based on proposal data
        let baseTimePerAcre = 4.0 // Base hours per acre for forestry mulching
        let dbhMultiplier: Double = {
            switch proposal.dbhPackageInches {
            case 4: return 0.8  // Smaller vegetation = faster
            case 6: return 1.0  // Standard
            case 8: return 1.3  // Larger vegetation = slower
            default: return 1.0
            }
        }()
        
        let estimatedWorkTime = proposal.projectSizeAcres * baseTimePerAcre * dbhMultiplier
        let totalWithTravel = estimatedWorkTime + (proposal.estimatedTravelTimeHours * 2)
        
        return max(4.0, totalWithTravel) // Minimum 4 hours
    }
    
    private func createProjectFromProposal() {
        // Validate required data
        guard let customer = proposal.customer else {
            alertMessage = "Missing customer information in proposal"
            showingAlert = true
            return
        }
        
        guard let loadout = proposal.loadout else {
            alertMessage = "Missing loadout information in proposal"
            showingAlert = true
            return
        }
        
        print("🔄 Creating project from proposal: \(proposal.title)")
        
        let project = Project(context: viewContext)
        
        // Basic Information (from Proposal)
        project.id = UUID()
        project.projectNumber = Project.generateProjectNumber()
        project.name = proposal.title.isEmpty ? "Project from \(customer.displayName)" : proposal.title
        project.projectDescription = proposal.proposalDescription
        
        // Customer Information (from Proposal)
        project.customer = customer
        
        // Location (from Proposal) - safely construct address
        let addressComponents = [
            proposal.projectAddress,
            proposal.projectCity,
            proposal.projectState,
            proposal.projectZipCode
        ].compactMap { $0?.isEmpty == false ? $0 : nil }
        project.destinationAddress = addressComponents.isEmpty ? nil : addressComponents.joined(separator: ", ")
        project.estimatedTravelTime = proposal.estimatedTravelTimeHours
        
        // Financial Baseline (from Proposal) - use safe total calculation
        let proposalTotal = proposal.usesLineItems ? proposal.modernCalculatedTotal : proposal.calculatedTotal
        project.contractAmount = proposalTotal
        project.bidAmount = proposalTotal
        project.estimatedRevenue = proposalTotal
        
        // Loadout Assignment (from Proposal)
        project.loadout = loadout
        
        // Estimated Costs (from Proposal + Duration)
        project.estimatedDuration = expectedDuration
        project.baselinePersonnelCost = expectedDuration * loadout.personnelCostPerHour
        project.baselineEquipmentCost = expectedDuration * loadout.equipmentCostPerHour
        project.baselineTransportCost = proposal.totalTravelCost
        project.baselineCost = project.baselinePersonnelCost + project.baselineEquipmentCost + project.baselineTransportCost
        
        // Profit Projections
        let projectedProfit = proposalTotal - project.baselineCost
        project.targetProfitMargin = proposalTotal > 0 ? projectedProfit / proposalTotal : 0
        
        // Project Status
        project.projectPhase = projectPhase
        project.isActive = projectPhase == "Active"
        project.isCompleted = false
        project.createdAt = Date()
        project.updatedAt = Date()
        project.startedAt = projectPhase == "Active" ? scheduledStartDate : nil
        
        // Copy service line items to project for tracking
        if proposal.usesLineItems {
            for lineItem in proposal.lineItemsArray {
                lineItem.addToProjects(project)
            }
        }
        
        // Link back to Proposal
        proposal.project = project
        proposal.status = "Accepted"
        proposal.acceptedAt = Date()
        proposal.updatedAt = Date()
        
        // Additional Notes
        let combinedNotes = [proposal.notes, additionalNotes].compactMap { $0?.isEmpty == false ? $0 : nil }.joined(separator: "\n\n")
        if !combinedNotes.isEmpty {
            project.projectDescription = combinedNotes
        }
        
        print("📊 Project details before save:")
        print("  - Name: \(project.name)")
        print("  - Customer: \(project.clientName ?? "Unknown")")
        print("  - Contract Amount: $\(String(format: "%.2f", project.contractAmount))")
        print("  - Expected Duration: \(project.estimatedDuration) hours")
        
        do {
            try viewContext.save()
            print("✅ Project created successfully from proposal")
            
            // Show success message and dismiss
            alertMessage = "Project '\(project.name)' created successfully!"
            showingAlert = true
            
            // Dismiss after a moment
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                presentationMode.wrappedValue.dismiss()
            }
            
        } catch {
            print("❌ Failed to create project: \(error)")
            alertMessage = "Failed to create project: \(error.localizedDescription)"
            showingAlert = true
        }
    }
}

// MARK: - Supporting Views

struct MetricTile: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundColor(.treeGreenLight)
                .font(.system(size: 16))
            
            Text(value)
                .font(.subheadline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.appBackground)
        .cornerRadius(8)
    }
}

struct FinancialRow: View {
    let label: String
    let value: Double
    let color: Color
    let note: String
    
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(label)
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                
                Spacer()
                
                Text("$\(String(format: "%.0f", value))")
                    .font(.subheadline)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(color)
            }
            
            HStack {
                Text(note)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                Spacer()
            }
        }
    }
}

struct PhaseRow: View {
    let phase: String
    let description: String
    let isActive: Bool
    
    var body: some View {
        HStack {
            Image(systemName: isActive ? "checkmark.circle.fill" : "circle")
                .foregroundColor(isActive ? .treeGreenLight : .textSecondary)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(phase)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let sampleProposal = Proposal(context: context)
    sampleProposal.title = "Smith Property Forestry Mulching"
    sampleProposal.projectSizeAcres = 1.5
    sampleProposal.dbhPackageInches = 6
    sampleProposal.estimatedTravelTimeHours = 1.0
    sampleProposal.recalculatePricing()
    
    return ProjectFromProposalView(proposal: sampleProposal)
        .environment(\.managedObjectContext, context)
} 