import SwiftUI
import CoreData

struct ProposalDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @ObservedObject var proposal: Proposal
    @State private var showingEditView = false
    @State private var showingDeleteAlert = false
    @State private var showingActionSheet = false
    @State private var showingConvertToProjectAlert = false
    @State private var showingProjectCreation = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header Card
                headerCard
                
                // Customer Information
                if let customer = proposal.customer {
                    customerCard(customer)
                }
                
                // Project Details
                projectDetailsCard
                
                // Service Details
                serviceDetailsCard
                
                // Pricing Breakdown
                pricingCard
                
                // Status & Actions
                statusActionsCard
                
                // Notes
                if let notes = proposal.notes, !notes.isEmpty {
                    notesCard(notes)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 100)
        }
        .navigationTitle("Proposal")
        .navigationBarTitleDisplayMode(.inline)
        .background(Color.appBackground)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingActionSheet = true }) {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.treeGreenLight)
                }
            }
        }
        .actionSheet(isPresented: $showingActionSheet) {
            ActionSheet(
                title: Text("Proposal Actions"),
                buttons: [
                    .default(Text("Edit Proposal")) {
                        showingEditView = true
                    },
                    .default(Text("Duplicate Proposal")) {
                        duplicateProposal()
                    },
                    .destructive(Text("Delete Proposal")) {
                        showingDeleteAlert = true
                    },
                    .cancel()
                ]
            )
        }
        .alert("Delete Proposal", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteProposal()
            }
        } message: {
            Text("Are you sure you want to delete this proposal? This action cannot be undone.")
        }
        .sheet(isPresented: $showingProjectCreation) {
            ProjectFromProposalView(proposal: proposal)
                .environment(\.managedObjectContext, viewContext)
        }
        .sheet(isPresented: $showingEditView) {
            // TODO: ProposalEditView(proposal: proposal)
            Text("Edit functionality coming soon")
                .foregroundColor(.textPrimary)
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Header Card
    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(proposal.title)
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Text(proposal.proposalNumber)
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("$\(String(format: "%.0f", proposal.proposalTotal))")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.treeGreenLight)
                    
                    StatusBadge(status: proposal.status)
                }
            }
            
            if let description = proposal.proposalDescription {
                Text(description)
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.leading)
            }
            
            // Key Metrics
            HStack(spacing: 24) {
                MetricItem(
                    icon: "calendar",
                    label: "Created",
                    value: DateFormatter.mediumDate.string(from: proposal.createdAt)
                )
                
                MetricItem(
                    icon: "clock",
                    label: "Expires",
                    value: proposal.expirationDate.map { DateFormatter.mediumDate.string(from: $0) } ?? "No expiration"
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
    
    // MARK: - Customer Card
    private func customerCard(_ customer: Customer) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "person.crop.circle.fill")
                    .foregroundColor(.statusInfo)
                    .font(.title2)
                
                Text("Customer Information")
                    .font(.headline)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
                
                Spacer()
            }
            
            VStack(spacing: 12) {
                InfoRow(label: "Name", value: customer.displayName)
                
                if let phone = customer.primaryPhone {
                    InfoRow(label: "Phone", value: phone)
                }
                
                if let email = customer.email {
                    InfoRow(label: "Email", value: email)
                }
                
                if let address = customer.billingAddressLine1 {
                    InfoRow(label: "Billing Address", value: "\(address), \(customer.billingCity ?? ""), \(customer.billingState ?? "")")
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
    
    // MARK: - Project Details Card
    private var projectDetailsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "location.fill")
                    .foregroundColor(.statusWarning)
                    .font(.title2)
                
                Text("Project Details")
                    .font(.headline)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
                
                Spacer()
            }
            
            VStack(spacing: 12) {
                InfoRow(label: "Address", value: proposal.formattedAddress)
                
                if let siteDescription = proposal.siteDescription {
                    InfoRow(label: "Site Description", value: siteDescription)
                }
                
                InfoRow(label: "Project Size", value: "\(String(format: "%.1f", proposal.projectSizeAcres)) acres")
                
                InfoRow(label: "Travel Time", value: "\(String(format: "%.1f", proposal.estimatedTravelTimeHours)) hours each way")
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
    
    // MARK: - Service Details Card
    private var serviceDetailsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "leaf.fill")
                    .foregroundColor(.treeGreenLight)
                    .font(.title2)
                
                Text("Service Details")
                    .font(.headline)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
                
                Spacer()
            }
            
            VStack(spacing: 12) {
                InfoRow(label: "Service Type", value: proposal.serviceType)
                
                InfoRow(label: "DBH Package", value: "\(proposal.dbhPackageInches)\" DBH Package")
                
                InfoRow(label: "Description", value: proposal.dbhPackageDescription)
                
                if let loadout = proposal.loadout {
                    InfoRow(label: "Loadout", value: "\(loadout.name) - $\(String(format: "%.0f", loadout.recommendedBillingRate))/hr")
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
    
    // MARK: - Pricing Card
    private var pricingCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "dollarsign.circle.fill")
                    .foregroundColor(.statusSuccess)
                    .font(.title2)
                
                Text("Pricing Breakdown")
                    .font(.headline)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
                
                Spacer()
            }
            
            VStack(spacing: 12) {
                // Travel Cost
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Travel Cost")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        
                        Text("(\(String(format: "%.1f", proposal.estimatedTravelTimeHours)) hrs × 2 × $\(String(format: "%.0f", proposal.travelCostPerHour)))")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    Spacer()
                    
                    Text("$\(String(format: "%.0f", proposal.totalTravelCost))")
                        .font(.subheadline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.statusInfo)
                }
                
                // Area Cost
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Area Cost")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        
                        Text("(\(String(format: "%.1f", proposal.projectSizeAcres)) acres × $\(String(format: "%.0f", proposal.dbhPackageBasePrice)))")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    Spacer()
                    
                    Text("$\(String(format: "%.0f", proposal.projectAreaCost))")
                        .font(.subheadline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.statusWarning)
                }
                
                Divider()
                    .background(Color.borderGray)
                
                // Subtotal
                HStack {
                    Text("Subtotal")
                        .font(.headline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                    
                    Spacer()
                    
                    Text("$\(String(format: "%.0f", proposal.proposalSubtotal))")
                        .font(.headline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                }
                
                // Additional Markup (if any)
                if proposal.markupPercentage > 0 {
                    HStack {
                        Text("Additional Markup (\(String(format: "%.1f", proposal.markupPercentage))%)")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        
                        Spacer()
                        
                        Text("$\(String(format: "%.0f", proposal.proposalTotal - proposal.proposalSubtotal))")
                            .font(.subheadline)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.statusInfo)
                    }
                }
                
                // Total
                HStack {
                    Text("Total Amount")
                        .font(.title3)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Spacer()
                    
                    Text("$\(String(format: "%.0f", proposal.proposalTotal))")
                        .font(.title3)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.treeGreenLight)
                }
                .padding(.top, 8)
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
    
    // MARK: - Status & Actions Card
    private var statusActionsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(statusColor)
                    .font(.title2)
                
                Text("Status & Actions")
                    .font(.headline)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
                
                Spacer()
            }
            
            VStack(spacing: 16) {
                // Current Status
                HStack {
                    Text("Current Status")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    
                    Spacer()
                    
                    StatusBadge(status: proposal.status)
                }
                
                // Expiration Status
                if let expirationDate = proposal.expirationDate {
                    HStack {
                        Text("Expiration")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        
                        Spacer()
                        
                        Text(DateFormatter.mediumDate.string(from: expirationDate))
                            .font(.subheadline)
                            .foregroundColor(proposal.isExpired ? .statusError : .textSecondary)
                    }
                }
                
                // Action Buttons
                actionButtons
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
    
    // MARK: - Notes Card
    private func notesCard(_ notes: String) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "note.text")
                    .foregroundColor(.textSecondary)
                    .font(.title2)
                
                Text("Notes")
                    .font(.headline)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
                
                Spacer()
            }
            
            Text(notes)
                .font(.subheadline)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.leading)
        }
        .padding(20)
        .background(Color.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    // MARK: - Action Buttons
    @ViewBuilder
    private var actionButtons: some View {
        VStack(spacing: 12) {
            switch proposal.status.lowercased() {
            case "draft":
                Button("Send Proposal") {
                    updateProposalStatus("Sent")
                }
                .buttonStyle(PrimaryButtonStyle())
                
            case "sent":
                HStack(spacing: 12) {
                    Button("Mark Accepted") {
                        showingProjectCreation = true
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    
                    Button("Mark Declined") {
                        updateProposalStatus("Declined")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                
            case "accepted":
                if proposal.project == nil {
                    Button("Convert to Project") {
                        showingProjectCreation = true
                    }
                    .buttonStyle(PrimaryButtonStyle())
                } else if let project = proposal.project {
                    NavigationLink(destination: ProjectDetailView(project: project)) {
                        HStack {
                            Image(systemName: "folder.fill")
                            Text("View Project")
                        }
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.statusInfo)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                        .background(Color.statusInfo.opacity(0.1))
                        .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                
            default:
                EmptyView()
            }
        }
    }
    
    // MARK: - Computed Properties
    
    private var statusColor: Color {
        switch proposal.status.lowercased() {
        case "draft":
            return .textSecondary
        case "sent":
            return .statusInfo
        case "accepted":
            return .statusSuccess
        case "declined":
            return .statusError
        case "expired":
            return .statusWarning
        default:
            return .textSecondary
        }
    }
    
    // MARK: - Helper Functions
    
    private func updateProposalStatus(_ newStatus: String) {
        proposal.status = newStatus
        proposal.updatedAt = Date()
        
        if newStatus == "Sent" {
            proposal.sentAt = Date()
        }
        
        do {
            try viewContext.save()
        } catch {
            print("Error updating proposal status: \(error)")
        }
    }
    

    
    private func duplicateProposal() {
        let newProposal = Proposal(context: viewContext)
        newProposal.title = "\(proposal.title) (Copy)"
        newProposal.proposalDescription = proposal.proposalDescription
        newProposal.customer = proposal.customer
        newProposal.loadout = proposal.loadout
        newProposal.projectSizeAcres = proposal.projectSizeAcres
        newProposal.dbhPackageInches = proposal.dbhPackageInches
        newProposal.estimatedTravelTimeHours = proposal.estimatedTravelTimeHours
        newProposal.projectAddress = proposal.projectAddress
        newProposal.projectCity = proposal.projectCity
        newProposal.projectState = proposal.projectState
        newProposal.projectZipCode = proposal.projectZipCode
        newProposal.siteDescription = proposal.siteDescription
        newProposal.notes = proposal.notes
        
        newProposal.recalculatePricing()
        
        do {
            try viewContext.save()
        } catch {
            print("Error duplicating proposal: \(error)")
        }
    }
    
    private func deleteProposal() {
        do {
            // Check if proposal has relationships that need to be handled
            if let project = proposal.project {
                // Nullify the relationship instead of cascading delete
                project.proposal = nil
            }
            
            // Delete associated line items first (they have cascade delete rule)
            if let lineItems = proposal.lineItems?.allObjects as? [ServiceLineItem] {
                for lineItem in lineItems {
                    viewContext.delete(lineItem)
                }
            }
            
            // Now delete the proposal
            viewContext.delete(proposal)
            try viewContext.save()
            
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("❌ Error deleting proposal: \(error)")
            // Could add alert here if needed
        }
    }
}

// MARK: - Supporting Views

struct MetricItem: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(.textSecondary)
                .frame(width: 16)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                
                Text(value)
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
            }
        }
    }
}



#Preview {
    // Create a sample proposal for preview
    let context = PersistenceController.preview.container.viewContext
    let sampleProposal = Proposal(context: context)
    sampleProposal.title = "Smith Property Forestry Mulching"
    sampleProposal.projectSizeAcres = 1.5
    sampleProposal.dbhPackageInches = 6
    sampleProposal.estimatedTravelTimeHours = 1.0
    sampleProposal.projectAddress = "123 Forest Lane"
    sampleProposal.projectCity = "Tree City"
    sampleProposal.projectState = "TX"
    sampleProposal.projectZipCode = "12345"
    sampleProposal.recalculatePricing()
    
    return NavigationView {
        ProposalDetailView(proposal: sampleProposal)
    }
    .environment(\.managedObjectContext, context)
} 