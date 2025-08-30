import SwiftUI
import CoreData

struct EquipmentDashboardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Equipment.name, ascending: true)],
        predicate: NSPredicate(format: "isActive == %@", NSNumber(value: true)),
        animation: .default)
    private var equipment: FetchedResults<Equipment>
    
    @State private var selectedFilter: EquipmentFilter = .all
    @State private var showingAddEquipment = false
    @State private var searchText = ""
    @State private var showingTableView = false
    
    enum EquipmentFilter: String, CaseIterable {
        case all = "All"
        case active = "Active"
        case maintenance = "In Maintenance"
        case standby = "Standby"
        case retired = "Retired"
    }
    
    var filteredEquipment: [Equipment] {
        let filtered = equipment.filter { eq in
            if selectedFilter != .all {
                return eq.status.lowercased() == selectedFilter.rawValue.lowercased().replacingOccurrences(of: " ", with: "")
            }
            return true
        }
        
        if searchText.isEmpty {
            return Array(filtered)
        } else {
            return filtered.filter { eq in
                eq.name.localizedCaseInsensitiveContains(searchText) ||
                eq.makeModel.localizedCaseInsensitiveContains(searchText) ||
                eq.category.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header Stats
                equipmentStatsView
                
                // Filter and Search
                VStack(spacing: 12) {
                    // View Toggle and Search Bar
                    HStack(spacing: 12) {
                        // View Toggle
                        HStack(spacing: 0) {
                            Button(action: { showingTableView = false }) {
                                Image(systemName: "rectangle.grid.1x2.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(showingTableView ? .textSecondary : .white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(showingTableView ? Color.clear : Color.treeGreenLight)
                                    .cornerRadius(6, corners: [.topLeft, .bottomLeft])
                            }
                            
                            Button(action: { showingTableView = true }) {
                                Image(systemName: "tablecells.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(showingTableView ? .white : .textSecondary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(showingTableView ? Color.treeGreenLight : Color.clear)
                                    .cornerRadius(6, corners: [.topRight, .bottomRight])
                            }
                        }
                        .background(Color.cardBackground)
                        .cornerRadius(6)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(Color.borderGray, lineWidth: 1)
                        )
                        
                        // Search Bar
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.textSecondary)
                            
                            TextField("Search equipment...", text: $searchText)
                                .textFieldStyle(PlainTextFieldStyle())
                                .foregroundColor(.textPrimary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.cardBackground)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.borderGray, lineWidth: 1)
                        )
                    }
                    
                    // Filter Buttons
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(EquipmentFilter.allCases, id: \.self) { filter in
                                FilterButton(
                                    title: filter.rawValue,
                                    isSelected: selectedFilter == filter
                                ) {
                                    selectedFilter = filter
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.horizontal, 16)
                
                // Equipment List/Table
                if filteredEquipment.isEmpty {
                    emptyStateView
                } else if showingTableView {
                    fleetOverviewTable
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredEquipment, id: \.id) { equipment in
                            EquipmentCard(equipment: equipment)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            .padding(.bottom, 100)
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationTitle("Equipment")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingAddEquipment = true }) {
                    Image(systemName: "plus")
                        .foregroundColor(.treeGreenLight)
                }
            }
        }
        .sheet(isPresented: $showingAddEquipment) {
            EquipmentWizardView()
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Fleet Overview Table
    private var fleetOverviewTable: some View {
        VStack(spacing: 0) {
            // Table Header
            HStack(spacing: 8) {
                Text("Equipment")
                    .font(.caption)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minWidth: 100)
                
                Text("Cost/Hr")
                    .font(.caption)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textSecondary)
                    .frame(width: 60, alignment: .trailing)
                
                Text("Bill/Hr")
                    .font(.caption)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textSecondary)
                    .frame(width: 60, alignment: .trailing)
                
                Text("Profit/Hr")
                    .font(.caption)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textSecondary)
                    .frame(width: 65, alignment: .trailing)
                
                Text("Margin")
                    .font(.caption)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textSecondary)
                    .frame(width: 50, alignment: .trailing)
                
                Text("Util")
                    .font(.caption)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textSecondary)
                    .frame(width: 40, alignment: .trailing)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.cardHeaderBackground)
            .cornerRadius(12, corners: [.topLeft, .topRight])
            
            // Table Rows
            VStack(spacing: 0) {
                ForEach(Array(filteredEquipment.enumerated()), id: \.element.id) { index, equipment in
                    EquipmentTableRow(equipment: equipment, isLast: index == filteredEquipment.count - 1)
                }
            }
            .background(Color.cardBackground)
            .cornerRadius(12, corners: [.bottomLeft, .bottomRight])
        }
        .padding(.horizontal, 16)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    private var equipmentStatsView: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                EquipmentStatCard(
                    title: "Total Equipment",
                    value: "\(equipment.count)",
                    icon: "hammer.fill",
                    color: .treeGreenLight
                )
                
                EquipmentStatCard(
                    title: "Active",
                    value: "\(equipment.filter { $0.status.lowercased() == "active" }.count)",
                    icon: "checkmark.circle.fill",
                    color: .statusSuccess
                )
                
                EquipmentStatCard(
                    title: "Maintenance",
                    value: "\(equipment.filter { $0.status.lowercased().contains("maintenance") }.count)",
                    icon: "wrench.fill",
                    color: .statusWarning
                )
            }
            
            // Fleet Summary Stats
            if !equipment.isEmpty {
                HStack(spacing: 12) {
                    FleetSummaryCard(
                        title: "Fleet Value",
                        value: "$\(String(format: "%.0f", equipment.reduce(0) { $0 + $1.currentValue }))",
                        icon: "banknote.fill",
                        color: .blue
                    )
                    
                    FleetSummaryCard(
                        title: "Avg. Profit Margin",
                        value: "\(String(format: "%.1f", equipment.reduce(0) { $0 + $1.profitMarginPercentage } / Double(equipment.count)))%",
                        icon: "chart.line.uptrend.xyaxis",
                        color: equipment.reduce(0) { $0 + $1.profitMarginPercentage } / Double(equipment.count) >= 25 ? .treeGreenLight : .statusWarning
                    )
                    
                    FleetSummaryCard(
                        title: "Total Hours",
                        value: "\(String(format: "%.0f", equipment.reduce(0) { $0 + $1.totalHoursUsed }))",
                        icon: "clock.fill",
                        color: .purple
                    )
                }
            }
        }
        .padding(.horizontal, 16)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "hammer.badge.plus")
                .font(.system(size: 64))
                .foregroundColor(.textSecondary)
            
            VStack(spacing: 8) {
                Text("No Equipment Found")
                    .font(.title2)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                
                Text(searchText.isEmpty ? "Add your first piece of equipment to get started." : "No equipment matches your search criteria.")
                    .font(.body)
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            if searchText.isEmpty {
                CustomButtonLarge(
                    title: "Add First Equipment",
                    icon: "plus.circle.fill",
                    style: .primary,
                    action: { showingAddEquipment = true }
                )
                .frame(maxWidth: 280)
            }
        }
        .padding(.top, 80)
    }
}

// MARK: - Equipment Table Row
struct EquipmentTableRow: View {
    let equipment: Equipment
    let isLast: Bool
    @State private var showingDetails = false
    @State private var showingEditSheet = false
    @State private var showingDeleteAlert = false
    @Environment(\.managedObjectContext) private var viewContext
    
    var body: some View {
        Button(action: { showingDetails = true }) {
            HStack(spacing: 8) {
                // Equipment Info
                VStack(alignment: .leading, spacing: 2) {
                    Text(equipment.name)
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        .lineLimit(1)
                    
                    HStack(spacing: 4) {
                        Circle()
                            .foregroundColor(statusColor)
                            .frame(width: 6, height: 6)
                        
                        Text(equipment.category)
                            .font(.caption2)
                            .foregroundColor(.textSecondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minWidth: 100)
                
                // Cost/Hr
                Text("$\(String(format: "%.0f", equipment.hourlyCost))")
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                    .frame(width: 60, alignment: .trailing)
                
                // Bill/Hr
                Text("$\(String(format: "%.0f", equipment.hourlyBillingRate))")
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.treeGreenLight)
                    .frame(width: 60, alignment: .trailing)
                
                // Profit/Hr
                Text("$\(String(format: "%.0f", equipment.hourlyProfit))")
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(equipment.hourlyProfit >= 0 ? .treeGreenLight : .statusError)
                    .frame(width: 65, alignment: .trailing)
                
                // Margin %
                Text("\(String(format: "%.0f", equipment.profitMarginPercentage))%")
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(equipment.profitMarginPercentage >= 25 ? .treeGreenLight : equipment.profitMarginPercentage >= 15 ? .statusWarning : .statusError)
                    .frame(width: 50, alignment: .trailing)
                
                // Utilization %
                Text("\(String(format: "%.0f", equipment.utilizationRate))%")
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(equipment.utilizationRate >= 75 ? .treeGreenLight : equipment.utilizationRate >= 50 ? .statusWarning : .statusError)
                    .frame(width: 40, alignment: .trailing)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.cardBackground)
            .overlay(
                Rectangle()
                    .frame(height: isLast ? 0 : 1)
                    .foregroundColor(.borderGray),
                alignment: .bottom
            )
        }
        .buttonStyle(PlainButtonStyle())
        .sheet(isPresented: $showingDetails) {
            EquipmentDetailView(equipment: equipment)
        }
        .sheet(isPresented: $showingEditSheet) {
            EquipmentWizardView(equipment: equipment)
        }
        .alert("Delete Equipment", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteEquipment()
            }
        } message: {
            Text("Are you sure you want to delete '\(equipment.name)'? This action cannot be undone.")
        }
        .contextMenu {
            Button(action: { showingDetails = true }) {
                Label("View Details", systemImage: "info.circle")
            }
            
            Button(action: { showingEditSheet = true }) {
                Label("Edit Equipment", systemImage: "pencil")
            }
            
            Divider()
            
            Button(role: .destructive, action: { showingDeleteAlert = true }) {
                Label("Delete Equipment", systemImage: "trash")
            }
        }
    }
    
    private func deleteEquipment() {
        DispatchQueue.main.async {
            withAnimation {
                viewContext.delete(equipment)
                do {
                    try viewContext.save()
                } catch {
                    print("Error deleting equipment: \(error)")
                }
            }
        }
    }
    
    private var statusColor: Color {
        switch equipment.status.lowercased() {
        case "available", "active":
            return .treeGreenLight
        case "in use":
            return .blue
        case "maintenance":
            return .statusWarning
        case "out of service":
            return .statusError
        default:
            return .borderGray
        }
    }
}

// MARK: - Fleet Summary Card
struct FleetSummaryCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(color)
                
                Spacer()
                
                Text(value)
                    .font(.subheadline)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
            }
            
            Text(title)
                .font(.caption2)
                .foregroundColor(.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .background(Color.cardBackground)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
}

struct EquipmentStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(color)
                
                Spacer()
                
                Text(value)
                    .font(.title2)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
            }
            
            Text(title)
                .font(.caption)
                .foregroundColor(.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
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



struct EquipmentCard: View {
    let equipment: Equipment
    @State private var showingDetails = false
    @State private var showingEditSheet = false
    @State private var showingDeleteAlert = false
    @Environment(\.managedObjectContext) private var viewContext
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(equipment.name)
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    Text("\(equipment.makeModel) • \(equipment.category)")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    StatusBadge(status: equipment.status)
                    
                    if let nextMaintenance = equipment.lastMaintenanceDate {
                        let daysUntil = Calendar.current.dateComponents([.day], from: Date(), to: nextMaintenance).day ?? 0
                        Text(daysUntil > 0 ? "\(daysUntil)d until service" : "Service overdue")
                            .font(.caption2)
                            .foregroundColor(daysUntil > 0 ? .textSecondary : .statusError)
                    }
                }
            }
            
            // Key Metrics
            HStack(spacing: 16) {
                MetricView(
                    title: "Usage Hours",
                    value: String(format: "%.0f", equipment.usageHours),
                    icon: "clock.fill"
                )
                
                MetricView(
                    title: "Cost/Hour",
                    value: "$\(String(format: "%.0f", equipment.hourlyOperatingCost))",
                    icon: "dollarsign.circle.fill"
                )
                
                MetricView(
                    title: "Utilization",
                    value: "\(String(format: "%.0f", equipment.utilizationRate))%",
                    icon: "chart.bar.fill"
                )
            }
            
            // Action Buttons
            HStack(spacing: 12) {
                Button(action: { showingDetails = true }) {
                    CustomButton(
                        title: "View Details",
                        icon: "info.circle.fill",
                        style: .secondary
                    )
                }
                
                Button(action: { /* Schedule Maintenance */ }) {
                    CustomButton(
                        title: "Schedule Service",
                        icon: "wrench.fill",
                        style: .tertiary
                    )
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
        .sheet(isPresented: $showingDetails) {
            EquipmentDetailView(equipment: equipment)
        }
        .sheet(isPresented: $showingEditSheet) {
            EquipmentWizardView(equipment: equipment)
        }
        .alert("Delete Equipment", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteEquipment()
            }
        } message: {
            Text("Are you sure you want to delete '\(equipment.name)'? This action cannot be undone.")
        }
        .contextMenu {
            Button(action: { showingDetails = true }) {
                Label("View Details", systemImage: "info.circle")
            }
            
            Button(action: { showingEditSheet = true }) {
                Label("Edit Equipment", systemImage: "pencil")
            }
            
            Divider()
            
            Button(role: .destructive, action: { showingDeleteAlert = true }) {
                Label("Delete Equipment", systemImage: "trash")
            }
        }
    }
    
    private func deleteEquipment() {
        DispatchQueue.main.async {
            withAnimation {
                viewContext.delete(equipment)
                do {
                    try viewContext.save()
                } catch {
                    print("Error deleting equipment: \(error)")
                }
            }
        }
    }
}

// StatusBadge moved to SharedComponents.swift

struct MetricView: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundColor(.treeGreenLight)
                
                Text(value)
                    .font(.caption)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
            }
            
            Text(title)
                .font(.caption2)
                .foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Corner Radius Extension
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

#Preview {
    NavigationView {
        EquipmentDashboardView()
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 