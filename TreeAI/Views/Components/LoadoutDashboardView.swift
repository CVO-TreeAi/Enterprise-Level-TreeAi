import SwiftUI
import CoreData

struct LoadoutDashboardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        entity: Loadout.entity(),
        sortDescriptors: [
            NSSortDescriptor(keyPath: \Loadout.isActive, ascending: false),
            NSSortDescriptor(keyPath: \Loadout.name, ascending: true)
        ]
    ) private var loadouts: FetchedResults<Loadout>
    
    @State private var showingNewLoadout = false
    @State private var selectedLoadout: Loadout?
    @State private var showingLoadoutDetail = false
    @State private var showingEditLoadout = false
    @State private var searchText = ""
    @State private var showingDeleteAlert = false
    @State private var loadoutToDelete: Loadout?
    
    var filteredLoadouts: [Loadout] {
        if searchText.isEmpty {
            return Array(loadouts)
        } else {
            return loadouts.filter { loadout in
                loadout.name.localizedCaseInsensitiveContains(searchText) ||
                loadout.loadoutType.localizedCaseInsensitiveContains(searchText) ||
                (loadout.primaryCategory?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header stats
            LoadoutStatsHeader(loadouts: Array(loadouts))
            
            // Search bar
            SearchBar(text: $searchText, placeholder: "Search loadouts...")
                .padding(.horizontal)
            
            // Content
            if filteredLoadouts.isEmpty {
                if loadouts.isEmpty {
                    emptyState
                } else {
                    noResultsState
                }
            } else {
                loadoutsList
            }
            
            Spacer()
        }
        .navigationTitle("Loadouts")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingNewLoadout = true }) {
                    Image(systemName: "plus")
                        .font(.title2)
                        .foregroundColor(.treeGreenLight)
                }
            }
        }
        .sheet(isPresented: $showingNewLoadout) {
            LoadoutWizardView(loadout: nil)
        }
        .sheet(isPresented: $showingLoadoutDetail) {
            if let loadout = selectedLoadout {
                LoadoutDetailView(loadout: loadout)
            }
        }
        .sheet(isPresented: $showingEditLoadout) {
            if let loadout = selectedLoadout {
                LoadoutWizardView(loadout: loadout)
            }
        }
        .alert("Delete Loadout", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                if let loadout = loadoutToDelete {
                    deleteLoadout(loadout)
                }
            }
        } message: {
            if let loadout = loadoutToDelete {
                Text("Are you sure you want to delete '\(loadout.name)'? This action cannot be undone.")
            }
        }
    }
    
    // MARK: - Content Views
    
    private var loadoutsList: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible())], spacing: 16) {
                ForEach(filteredLoadouts, id: \.id) { loadout in
                    LoadoutCard(
                        loadout: loadout,
                        onTap: {
                            selectedLoadout = loadout
                            showingLoadoutDetail = true
                        },
                        onEdit: {
                            selectedLoadout = loadout
                            showingEditLoadout = true
                        },
                        onDuplicate: {
                            duplicateLoadout(loadout)
                        },
                        onToggleActive: {
                            toggleLoadoutActiveStatus(loadout)
                        },
                        onDelete: {
                            loadoutToDelete = loadout
                            showingDeleteAlert = true
                        }
                    )
                }
            }
            .padding()
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 24) {
            Image(systemName: "person.2.badge.gearshape")
                .font(.system(size: 64))
                .foregroundColor(.gray)
            
            VStack(spacing: 8) {
                Text("No Loadouts Yet")
                    .font(.title2)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                
                Text("Create your first loadout to define crew and equipment combinations for projects")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            Button(action: { showingNewLoadout = true }) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Create First Loadout")
                }
                .font(.headline)
                .foregroundColor(.black)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Color.treeGreenLight)
                .cornerRadius(10)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var noResultsState: some View {
        VStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48))
                .foregroundColor(.gray)
            
            Text("No loadouts match '\(searchText)'")
                .font(.headline)
                .foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - CRUD Operations
    
    private func duplicateLoadout(_ loadout: Loadout) {
        let newLoadout = Loadout(context: viewContext)
        
        // Copy all properties except ID and timestamps
        newLoadout.name = "\(loadout.name) Copy"
        newLoadout.loadoutDescription = loadout.loadoutDescription
        newLoadout.loadoutType = loadout.loadoutType
        newLoadout.primaryCategory = loadout.primaryCategory
        newLoadout.minimumCrewSize = loadout.minimumCrewSize
        newLoadout.canScaleUp = loadout.canScaleUp
        newLoadout.isActive = false // Default new duplicates to inactive
        
        // Copy cost structure
        newLoadout.personnelCostPerHour = loadout.personnelCostPerHour
        newLoadout.equipmentCostPerHour = loadout.equipmentCostPerHour
        newLoadout.equipmentBillingRatePerHour = loadout.equipmentBillingRatePerHour
        newLoadout.recommendedBillingRate = loadout.recommendedBillingRate
        
        // Copy personnel and equipment assignments
        newLoadout.assignedPersonnel = loadout.assignedPersonnel
        newLoadout.assignedEquipment = loadout.assignedEquipment
        
        do {
            try viewContext.save()
        } catch {
            print("Error duplicating loadout: \(error)")
        }
    }
    
    private func toggleLoadoutActiveStatus(_ loadout: Loadout) {
        loadout.isActive.toggle()
        
        do {
            try viewContext.save()
        } catch {
            print("Error toggling loadout status: \(error)")
        }
    }
    
    private func deleteLoadout(_ loadout: Loadout) {
        viewContext.delete(loadout)
        
        do {
            try viewContext.save()
        } catch {
            print("Error deleting loadout: \(error)")
        }
    }
}

// MARK: - Supporting Views

struct LoadoutStatsHeader: View {
    let loadouts: [Loadout]
    
    private var activeLoadouts: Int {
        loadouts.filter { $0.isActive }.count
    }
    
    private var averageCostPerHour: Double {
        guard !loadouts.isEmpty else { return 0 }
        let total = loadouts.reduce(0) { $0 + $1.totalCostPerHour }
        return total / Double(loadouts.count)
    }
    
    private var averageBillingRate: Double {
        guard !loadouts.isEmpty else { return 0 }
        let total = loadouts.reduce(0) { $0 + $1.recommendedBillingRate }
        return total / Double(loadouts.count)
    }
    
    var body: some View {
        HStack(spacing: 20) {
            StatCard(
                title: "Total",
                value: "\(loadouts.count)",
                subtitle: "Loadout\(loadouts.count == 1 ? "" : "s")",
                color: .accentBlue
            )
            
            StatCard(
                title: "Active",
                value: "\(activeLoadouts)",
                subtitle: "Available",
                color: .treeGreenLight
            )
            
            StatCard(
                title: "Avg Cost",
                value: "$\(Int(averageCostPerHour))",
                subtitle: "Per Hour",
                color: .accentOrange
            )
            
            StatCard(
                title: "Avg Billing",
                value: "$\(Int(averageBillingRate))",
                subtitle: "Per Hour",
                color: .treeGreenLight
            )
        }
        .padding()
        .background(Color.cardBackground)
    }
}

struct LoadoutCard: View {
    let loadout: Loadout
    let onTap: () -> Void
    let onEdit: () -> Void
    let onDuplicate: () -> Void
    let onToggleActive: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 16) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(loadout.name)
                            .font(.headline)
                            .compatibleFontWeight(.semibold)
                            .foregroundColor(.textPrimary)
                            .lineLimit(2)
                        
                        HStack(spacing: 8) {
                            Text(loadout.loadoutType)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(loadoutTypeColor.opacity(0.2))
                                .foregroundColor(loadoutTypeColor)
                                .cornerRadius(4)
                            
                            if let category = loadout.primaryCategory {
                                Text(category)
                                    .font(.caption)
                                    .foregroundColor(.textSecondary)
                            }
                        }
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Circle()
                            .fill(loadout.isActive ? Color.treeGreenLight : Color.gray)
                            .frame(width: 8, height: 8)
                        
                        Text(loadout.isActive ? "Active" : "Inactive")
                            .font(.caption)
                            .foregroundColor(loadout.isActive ? .treeGreenLight : .gray)
                    }
                }
                
                // Cost breakdown
                VStack(spacing: 8) {
                    HStack {
                        Text("Personnel")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Spacer()
                        Text("$\(Int(loadout.personnelCostPerHour))/hr")
                            .font(.caption)
                            .compatibleFontWeight(.medium)
                    }
                    
                    HStack {
                        Text("Equipment")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Spacer()
                        Text("$\(Int(loadout.equipmentCostPerHour))/hr")
                            .font(.caption)
                            .compatibleFontWeight(.medium)
                    }
                    
                    Divider()
                    
                    HStack {
                        Text("Billing Rate")
                            .font(.subheadline)
                            .compatibleFontWeight(.semibold)
                            .foregroundColor(.textPrimary)
                        Spacer()
                        Text("$\(Int(loadout.recommendedBillingRate))/hr")
                            .font(.subheadline)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.treeGreenLight)
                    }
                }
                
                // Personnel count
                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: "person.2")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text("\(loadout.assignedPersonnel.count) crew")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    Spacer()
                    
                    HStack(spacing: 4) {
                        Image(systemName: "wrench.and.screwdriver")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text("\(loadout.assignedEquipment.count) equipment")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                }
            }
            .padding(16)
            .background(Color.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.borderGray, lineWidth: 1)
            )
            .cornerRadius(12)
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            Button(action: onEdit) {
                HStack {
                    Text("Edit")
                    Image(systemName: "pencil")
                }
            }
            
            Button(action: onDuplicate) {
                HStack {
                    Text("Duplicate")
                    Image(systemName: "plus.square.on.square")
                }
            }
            
            Button(action: onToggleActive) {
                HStack {
                    Text(loadout.isActive ? "Deactivate" : "Activate")
                    Image(systemName: loadout.isActive ? "pause.circle" : "play.circle")
                }
            }
            
            Divider()
            
            Button(role: .destructive, action: onDelete) {
                HStack {
                    Text("Delete")
                    Image(systemName: "trash")
                }
            }
        }
    }
    
    private var loadoutTypeColor: Color {
        switch loadout.loadoutType.lowercased() {
        case "light":
            return .treeGreenLight
        case "standard":
            return .accentBlue
        case "heavy":
            return .accentOrange
        case "specialty":
            return .statusError
        default:
            return .gray
        }
    }
}

struct LoadoutDetailView: View {
    @Environment(\.presentationMode) var presentationMode
    let loadout: Loadout
    
    @State private var showingEditLoadout = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header info
                FormCard(title: "Loadout Information") {
                    VStack(spacing: 12) {
                        InfoRow(label: "Name", value: loadout.name)
                        InfoRow(label: "Type", value: loadout.loadoutType)
                        if let category = loadout.primaryCategory {
                            InfoRow(label: "Category", value: category)
                        }
                        InfoRow(label: "Min Crew Size", value: "\(loadout.minimumCrewSize)")
                        InfoRow(label: "Can Scale Up", value: loadout.canScaleUp ? "Yes" : "No")
                        InfoRow(label: "Status", value: loadout.isActive ? "Active" : "Inactive")
                        
                        if let description = loadout.loadoutDescription {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Description")
                                    .font(.caption)
                                    .foregroundColor(.textSecondary)
                                Text(description)
                                    .font(.subheadline)
                                    .foregroundColor(.textPrimary)
                            }
                        }
                    }
                }
                
                // Cost breakdown
                FormCard(title: "Financial Summary") {
                    VStack(spacing: 12) {
                        CostRow(label: "Personnel Cost", amount: loadout.personnelCostPerHour)
                        CostRow(label: "Equipment Cost", amount: loadout.equipmentCostPerHour)
                        CostRow(label: "Transport Cost", amount: loadout.transportCostPerHour)
                        
                        Divider()
                        
                        CostRow(
                            label: "Total Cost/Hour", 
                            amount: loadout.totalCostPerHour,
                            isTotal: true
                        )
                        
                        CostRow(
                            label: "Billing Rate", 
                            amount: loadout.recommendedBillingRate,
                            isTotal: true,
                            color: .treeGreenLight
                        )
                        
                        CostRow(
                            label: "Profit/Hour", 
                            amount: loadout.profitMarginPerHour,
                            isTotal: true,
                            color: .treeGreenLight
                        )
                        
                        InfoRow(
                            label: "Profit Margin", 
                            value: "\(Int(loadout.profitMarginPercentage))%"
                        )
                    }
                }
                
                // Personnel
                if !loadout.assignedPersonnel.isEmpty {
                    FormCard(title: "Assigned Personnel (\(loadout.assignedPersonnel.count))") {
                        VStack(spacing: 8) {
                            ForEach(loadout.assignedPersonnel, id: \.id) { employee in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(employee.fullName)
                                            .font(.subheadline)
                                            .compatibleFontWeight(.medium)
                                        Text(employee.position)
                                            .font(.caption)
                                            .foregroundColor(.textSecondary)
                                    }
                                    Spacer()
                                    Text("$\(Int(employee.payRate))/hr")
                                        .font(.subheadline)
                                        .compatibleFontWeight(.semibold)
                                        .foregroundColor(.treeGreenLight)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
                
                // Equipment
                if !loadout.assignedEquipment.isEmpty {
                    FormCard(title: "Assigned Equipment (\(loadout.assignedEquipment.count))") {
                        VStack(spacing: 8) {
                            ForEach(loadout.assignedEquipment, id: \.id) { equipment in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(equipment.name)
                                            .font(.subheadline)
                                            .compatibleFontWeight(.medium)
                                        Text(equipment.category)
                                            .font(.caption)
                                            .foregroundColor(.textSecondary)
                                    }
                                    Spacer()
                                    Text("$\(Int(equipment.hourlyCost))/hr")
                                        .font(.subheadline)
                                        .compatibleFontWeight(.semibold)
                                        .foregroundColor(.treeGreenLight)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Loadout Details")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarItems(
            leading: Button("Close") {
                presentationMode.wrappedValue.dismiss()
            },
            trailing: Button("Edit") {
                showingEditLoadout = true
            }
        )
        .sheet(isPresented: $showingEditLoadout) {
            LoadoutWizardView(loadout: loadout)
        }
    }
}

// InfoRow moved to SharedComponents to avoid conflicts 