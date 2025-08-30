import SwiftUI
import CoreData

struct ProposalListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Proposal.createdAt, ascending: false)],
        animation: .default)
    private var proposals: FetchedResults<Proposal>
    
    @State private var showingNewProposal = false
    @State private var selectedFilter: ProposalFilter = .all
    @State private var searchText = ""
    @State private var selectedProposal: Proposal?
    @State private var showingActionSheet = false
    @State private var showingDeleteAlert = false
    @State private var showingDuplicateSheet = false
    @State private var showingSuccessMessage = false
    @State private var successMessage = ""
    
    enum ProposalFilter: String, CaseIterable {
        case all = "All"
        case draft = "Draft"
        case sent = "Sent"
        case accepted = "Accepted"
        case active = "Active"
        
        var predicate: NSPredicate? {
            switch self {
            case .all:
                return nil
            case .draft:
                return NSPredicate(format: "status == 'Draft'")
            case .sent:
                return NSPredicate(format: "status == 'Sent'")
            case .accepted:
                return NSPredicate(format: "status == 'Accepted'")
            case .active:
                return NSPredicate(format: "isActive == YES")
            }
        }
    }
    
    var filteredProposals: [Proposal] {
        let filtered = proposals.filter { proposal in
            if let predicate = selectedFilter.predicate {
                return predicate.evaluate(with: proposal)
            }
            return true
        }
        
        if searchText.isEmpty {
            return Array(filtered)
        } else {
            return filtered.filter { proposal in
                proposal.title.localizedCaseInsensitiveContains(searchText) ||
                proposal.proposalNumber.localizedCaseInsensitiveContains(searchText) ||
                proposal.customer?.displayName.localizedCaseInsensitiveContains(searchText) == true
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with stats
            headerSection
            
            // Filters
            filterSection
            
            // Search
            searchSection
            
            // Proposals List
            proposalsList
        }
        .navigationTitle("Proposals")
            .navigationBarTitleDisplayMode(.large)
            .background(Color.appBackground)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingNewProposal = true }) {
                        Image(systemName: "plus")
                            .foregroundColor(.treeGreenLight)
                    }
                }
            }
            .sheet(isPresented: $showingNewProposal) {
                ProposalWizardView()
                    .environment(\.managedObjectContext, viewContext)
            }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                StatCard(
                    title: "Total Proposals",
                    value: "\(proposals.count)",
                    subtitle: "All Time",
                    color: .statusInfo
                )
                
                StatCard(
                    title: "Draft",
                    value: "\(proposals.filter { $0.status == "Draft" }.count)",
                    subtitle: "In Progress",
                    color: .textSecondary
                )
                
                StatCard(
                    title: "Sent",
                    value: "\(proposals.filter { $0.status == "Sent" }.count)",
                    subtitle: "Pending",
                    color: .statusWarning
                )
                
                StatCard(
                    title: "Accepted",
                    value: "\(proposals.filter { $0.status == "Accepted" }.count)",
                    subtitle: "Won",
                    color: .statusSuccess
                )
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 12)
        .background(Color.cardBackground)
        .cornerRadius(12)
        .padding(.horizontal)
        .padding(.top, 8)
    }
    
    // MARK: - Filter Section
    private var filterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(ProposalFilter.allCases, id: \.self) { filter in
                    FilterButton(
                        title: filter.rawValue,
                        isSelected: selectedFilter == filter,
                        action: { selectedFilter = filter }
                    )
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
    }
    
    // MARK: - Search Section
    private var searchSection: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.textSecondary)
            
            TextField("Search proposals...", text: $searchText)
                .textFieldStyle(PlainTextFieldStyle())
                .foregroundColor(.textPrimary)
        }
        .padding(12)
        .background(Color.cardBackground)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.borderGray, lineWidth: 1)
        )
        .padding(.horizontal)
        .padding(.bottom, 8)
    }
    
    // MARK: - Proposals List
    private var proposalsList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(filteredProposals) { proposal in
                    NavigationLink(destination: ProposalDetailView(proposal: proposal)) {
                        ProposalCard(proposal: proposal)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .onLongPressGesture {
                        selectedProposal = proposal
                        showingActionSheet = true
                    }
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 100)
        }
        .actionSheet(isPresented: $showingActionSheet) {
            proposalActionSheet
        }
        .alert("Delete Proposal", isPresented: $showingDeleteAlert) {
            Button("Delete", role: .destructive) {
                deleteProposal()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Are you sure you want to delete this proposal? This action cannot be undone.")
        }
        .sheet(isPresented: $showingDuplicateSheet) {
            ProposalWizardView()
                .environment(\.managedObjectContext, viewContext)
        }
        .alert("Success", isPresented: $showingSuccessMessage) {
            Button("OK") { }
        } message: {
            Text(successMessage)
        }
    }
    
    // MARK: - Action Sheet
    private var proposalActionSheet: ActionSheet {
        guard let proposal = selectedProposal else {
            return ActionSheet(title: Text("Error"))
        }
        
        return ActionSheet(
            title: Text("Proposal Actions"),
            message: Text(proposal.title),
            buttons: [
                .default(Text("📝 Edit")) {
                    // TODO: Navigate to edit mode (future feature)
                    print("📝 Edit proposal feature coming soon")
                },
                .default(Text("📋 Create Copy")) {
                    showingDuplicateSheet = true
                },
                .default(Text("📤 Mark as Sent")) {
                    markProposalAsSent()
                },
                .default(Text("✅ Mark as Accepted")) {
                    markProposalAsAccepted()
                },
                .destructive(Text("🗑️ Delete")) {
                    showingDeleteAlert = true
                },
                .cancel()
            ]
        )
    }
    
    // MARK: - CRUD Methods
    private func markProposalAsSent() {
        guard let proposal = selectedProposal else { return }
        
        proposal.status = "Sent"
        proposal.sentAt = Date()
        proposal.updatedAt = Date()
        
        saveContext()
        
        // Show success message
        successMessage = "📤 Proposal marked as sent successfully!"
        showingSuccessMessage = true
        selectedProposal = nil
    }
    
    private func markProposalAsAccepted() {
        guard let proposal = selectedProposal else { return }
        
        proposal.status = "Accepted"
        proposal.acceptedAt = Date()
        proposal.updatedAt = Date()
        
        saveContext()
        
        // Show success message
        successMessage = "✅ Proposal marked as accepted successfully!"
        showingSuccessMessage = true
        selectedProposal = nil
    }
    
    private func deleteProposal() {
        guard let proposal = selectedProposal else { return }
        
        let proposalTitle = proposal.title
        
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
            
            // Show success message
            successMessage = "🗑️ '\(proposalTitle)' deleted successfully!"
            showingSuccessMessage = true
            selectedProposal = nil
        } catch {
            print("❌ Error deleting proposal: \(error)")
            // Show error message to user
            successMessage = "❌ Failed to delete proposal: \(error.localizedDescription)"
            showingSuccessMessage = true
        }
    }
    
    private func saveContext() {
        do {
            try viewContext.save()
        } catch {
            print("❌ Error saving proposal changes: \(error)")
        }
    }
}

// MARK: - Supporting Views



struct ProposalCard: View {
    let proposal: Proposal
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(proposal.title)
                        .font(.headline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                        .lineLimit(1)
                    
                    if let customer = proposal.customer {
                        Text(customer.displayName)
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                            .lineLimit(1)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("$\(String(format: "%.0f", proposal.proposalTotal))")
                        .font(.headline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.treeGreenLight)
                    
                    StatusBadge(status: proposal.status)
                }
            }
            
            // Details
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "number")
                        .foregroundColor(.textSecondary)
                        .frame(width: 16)
                    Text(proposal.proposalNumber)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                    
                    Spacer()
                    
                    Image(systemName: "calendar")
                        .foregroundColor(.textSecondary)
                        .frame(width: 16)
                    Text(DateFormatter.mediumDate.string(from: proposal.createdAt))
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
                
                HStack {
                    Image(systemName: "leaf.fill")
                        .foregroundColor(.treeGreenLight)
                        .frame(width: 16)
                    Text(proposal.dbhPackageDescription)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .lineLimit(1)
                }
                
                if !proposal.formattedAddress.isEmpty {
                    HStack {
                        Image(systemName: "location")
                            .foregroundColor(.textSecondary)
                            .frame(width: 16)
                        Text(proposal.formattedAddress)
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
            
            // Progress indicator for pricing breakdown
            if proposal.estimatedTravelTimeHours > 0 {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Travel: $\(String(format: "%.0f", proposal.totalTravelCost))")
                            .font(.caption)
                            .foregroundColor(.statusInfo)
                        
                        Spacer()
                        
                        Text("Area: $\(String(format: "%.0f", proposal.projectAreaCost))")
                            .font(.caption)
                            .foregroundColor(.statusWarning)
                    }
                    
                    // Visual breakdown bar
                    GeometryReader { geometry in
                        HStack(spacing: 1) {
                            Rectangle()
                                .fill(Color.statusInfo.opacity(0.6))
                                .frame(width: geometry.size.width * (proposal.totalTravelCost / proposal.proposalSubtotal))
                            
                            Rectangle()
                                .fill(Color.statusWarning.opacity(0.6))
                                .frame(width: geometry.size.width * (proposal.projectAreaCost / proposal.proposalSubtotal))
                        }
                    }
                    .frame(height: 4)
                    .cornerRadius(2)
                }
            }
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

#Preview {
    ProposalListView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 