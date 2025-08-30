import SwiftUI
import CoreData

struct ProposalEstimationView: View {
    @ObservedObject var proposal: Proposal
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var estimatedHours: Double = 0
    @State private var estimatedLaborCost: Double = 0
    @State private var estimatedEquipmentCost: Double = 0
    @State private var totalCost: Double = 0
    @State private var taskBreakdown: [String: Double] = [:]
    @State private var showingBreakdown = false
    @State private var isCalculating = false
    
    var body: some View {
        VStack(spacing: 16) {
            // Proposal header
            VStack(alignment: .leading) {
                Text("Proposal Estimation")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                Text(proposal.name)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.textPrimary)
                
                if let customer = proposal.customer {
                    Text(customer.companyName)
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color.cardBackground)
            .cornerRadius(12)
            
            // Estimation summary
            VStack(spacing: 16) {
                if isCalculating {
                    ProgressView("Calculating estimates...")
                        .padding()
                } else {
                    // Time estimate
                    EstimationItemView(
                        title: "Time Requirement",
                        value: "\(String(format: "%.1f", estimatedHours)) hours",
                        subtitle: "Based on historical productivity rates",
                        icon: "clock"
                    )
                    
                    // Labor cost
                    EstimationItemView(
                        title: "Labor Cost",
                        value: "$\(String(format: "%.2f", estimatedLaborCost))",
                        subtitle: "Based on crew rates & time requirements",
                        icon: "person.2"
                    )
                    
                    // Equipment cost
                    EstimationItemView(
                        title: "Equipment Cost",
                        value: "$\(String(format: "%.2f", estimatedEquipmentCost))",
                        subtitle: "Based on equipment utilization & time",
                        icon: "wrench"
                    )
                    
                    Divider()
                    
                    // Total cost
                    HStack {
                        Text("Total Estimated Cost")
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                        
                        Spacer()
                        
                        Text("$\(String(format: "%.2f", totalCost))")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.treeGreenLight)
                    }
                }
            }
            .padding()
            .background(Color.cardBackground)
            .cornerRadius(12)
            
            // Task breakdown
            Button(action: {
                withAnimation {
                    showingBreakdown.toggle()
                }
            }) {
                HStack {
                    Text(showingBreakdown ? "Hide Task Breakdown" : "Show Task Breakdown")
                        .font(.headline)
                    
                    Spacer()
                    
                    Image(systemName: showingBreakdown ? "chevron.up" : "chevron.down")
                }
                .padding()
                .background(Color.cardBackground)
                .cornerRadius(12)
                .foregroundColor(.textPrimary)
            }
            
            if showingBreakdown {
                TaskBreakdownView(taskBreakdown: taskBreakdown)
            }
            
            // Action buttons
            HStack {
                Button(action: {
                    calculateEstimates()
                }) {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text("Recalculate")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(10)
                    .foregroundColor(.textPrimary)
                }
                
                Button(action: {
                    applyEstimatesToProposal()
                }) {
                    HStack {
                        Image(systemName: "checkmark")
                        Text("Apply Estimates")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.treeGreenLight)
                    .cornerRadius(10)
                    .foregroundColor(.white)
                }
            }
        }
        .padding()
        .navigationTitle("Time & Cost Estimation")
        .onAppear {
            calculateEstimates()
        }
    }
    
    private func calculateEstimates() {
        isCalculating = true
        
        DispatchQueue.global(qos: .userInitiated).async {
            let estimator = ProjectEstimator(context: viewContext)
            let estimates = estimator.generateTimeEstimate(for: proposal)
            
            DispatchQueue.main.async {
                if let hours = estimates["total_estimated_hours"] as? Double {
                    self.estimatedHours = hours
                }
                
                if let laborCost = estimates["estimated_labor_cost"] as? Double {
                    self.estimatedLaborCost = laborCost
                }
                
                if let equipmentCost = estimates["estimated_equipment_cost"] as? Double {
                    self.estimatedEquipmentCost = equipmentCost
                }
                
                if let total = estimates["total_estimated_cost"] as? Double {
                    self.totalCost = total
                }
                
                if let breakdown = estimates["task_breakdown"] as? [String: Double] {
                    self.taskBreakdown = breakdown
                }
                
                self.isCalculating = false
            }
        }
    }
    
    private func applyEstimatesToProposal() {
        // Update proposal with estimated costs
        proposal.estimatedLabor = estimatedHours
        proposal.estimatedLaborCost = estimatedLaborCost
        proposal.estimatedEquipmentCost = estimatedEquipmentCost
        proposal.estimatedTotalCost = totalCost
        
        // If there's a linked project, update its estimates too
        if let project = proposal.project {
            project.estimatedDuration = estimatedHours
            project.baselinePersonnelCost = estimatedLaborCost
            project.baselineEquipmentCost = estimatedEquipmentCost
            project.baselineCost = totalCost
        }
        
        // Update tasks with individual estimates
        let lineItems = proposal.serviceLineItems?.allObjects as? [ServiceLineItem] ?? []
        
        for lineItem in lineItems {
            let tasks = lineItem.tasks?.allObjects as? [ProjectTask] ?? []
            
            for task in tasks {
                if let hours = taskBreakdown[task.name] {
                    task.estimatedHours = hours
                }
            }
        }
        
        // Save changes
        do {
            try viewContext.save()
        } catch {
            print("❌ Error saving estimates: \(error)")
        }
    }
}

struct TaskBreakdownView: View {
    let taskBreakdown: [String: Double]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Task Time Breakdown")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            Divider()
            
            if taskBreakdown.isEmpty {
                Text("No task data available")
                    .foregroundColor(.textSecondary)
                    .padding()
            } else {
                ForEach(taskBreakdown.sorted(by: { $0.value > $1.value }), id: \.key) { task, hours in
                    HStack {
                        Text(task)
                            .font(.subheadline)
                            .foregroundColor(.textPrimary)
                        
                        Spacer()
                        
                        Text("\(String(format: "%.1f", hours)) hours")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
}

struct EstimationItemView: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.treeGreenLight)
                .frame(width: 40, height: 40)
                .background(Color.treeGreenLight.opacity(0.2))
                .cornerRadius(8)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
            
            Spacer()
            
            Text(value)
                .font(.headline)
                .foregroundColor(.textPrimary)
        }
    }
}

struct ProposalEstimationView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ProposalEstimationView(proposal: createPreviewProposal())
                .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
        }
        .preferredColorScheme(.dark)
    }
    
    static func createPreviewProposal() -> Proposal {
        let context = PersistenceController.preview.container.viewContext
        let proposal = Proposal(context: context)
        proposal.name = "Oak Tree Removal Project"
        proposal.id = UUID()
        return proposal
    }
} 