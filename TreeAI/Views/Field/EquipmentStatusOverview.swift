import SwiftUI
import CoreData

struct EquipmentStatusOverview: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Equipment.status, ascending: true)],
        predicate: NSPredicate(format: "isActive == %@", NSNumber(value: true)),
        animation: .default)
    private var equipment: FetchedResults<Equipment>
    
    private var statusCounts: [String: Int] {
        var counts: [String: Int] = [:]
        for item in equipment {
            counts[item.status, default: 0] += 1
        }
        return counts
    }
    
    private var availableEquipment: [Equipment] {
        equipment.filter { $0.status == "Available" || $0.status == "At Yard" }
    }
    
    private var inFieldEquipment: [Equipment] {
        equipment.filter { $0.status == "In Field" || $0.status == "In Use" }
    }
    
    private var maintenanceEquipment: [Equipment] {
        equipment.filter { $0.status == "In Maintenance" || $0.status == "Down for Repair" }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // Status Summary Cards
            HStack(spacing: 12) {
                EquipmentStatusCard(
                    title: "Available",
                    count: availableEquipment.count,
                    icon: "checkmark.circle.fill",
                    color: .treeGreenLight
                )
                
                EquipmentStatusCard(
                    title: "In Field",
                    count: inFieldEquipment.count,
                    icon: "location.fill",
                    color: .blue
                )
                
                EquipmentStatusCard(
                    title: "Maintenance",
                    count: maintenanceEquipment.count,
                    icon: "wrench.and.screwdriver.fill",
                    color: .statusWarning
                )
            }
            
            // Equipment Lists
            VStack(spacing: 12) {
                // In Field Equipment
                if !inFieldEquipment.isEmpty {
                    EquipmentSection(
                        title: "In Field",
                        equipment: Array(inFieldEquipment.prefix(3)),
                        showAll: inFieldEquipment.count > 3
                    )
                }
                
                // Maintenance Equipment (Priority)
                if !maintenanceEquipment.isEmpty {
                    EquipmentSection(
                        title: "Needs Attention",
                        equipment: Array(maintenanceEquipment),
                        showAll: false,
                        isAlert: true
                    )
                }
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
}

struct EquipmentStatusCard: View {
    let title: String
    let count: Int
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .font(.subheadline)
                
                Spacer()
                
                Text("\(count)")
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
        .background(color.opacity(0.1))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(color.opacity(0.3), lineWidth: 1)
        )
    }
}

struct EquipmentSection: View {
    let title: String
    let equipment: [Equipment]
    let showAll: Bool
    let isAlert: Bool
    
    init(title: String, equipment: [Equipment], showAll: Bool, isAlert: Bool = false) {
        self.title = title
        self.equipment = equipment
        self.showAll = showAll
        self.isAlert = isAlert
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(isAlert ? .statusWarning : .textPrimary)
                
                Spacer()
                
                if showAll {
                    NavigationLink(destination: FullEquipmentStatusView()) {
                        Text("View All")
                            .font(.caption)
                            .foregroundColor(.treeGreenLight)
                    }
                }
            }
            
            VStack(spacing: 6) {
                ForEach(equipment, id: \.id) { item in
                    EquipmentStatusRow(equipment: item)
                }
            }
        }
        .padding(12)
        .background(isAlert ? Color.statusWarning.opacity(0.05) : Color.borderGray.opacity(0.1))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isAlert ? Color.statusWarning.opacity(0.3) : Color.borderGray.opacity(0.3), lineWidth: 1)
        )
    }
}

struct EquipmentStatusRow: View {
    let equipment: Equipment
    
    private var statusColor: Color {
        switch equipment.status {
        case "Available", "At Yard":
            return .treeGreenLight
        case "In Field", "In Use":
            return .blue
        case "In Maintenance":
            return .statusWarning
        case "Down for Repair":
            return .statusError
        default:
            return .textSecondary
        }
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(equipment.name)
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                Text(equipment.category)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 4) {
                    Circle()
                        .foregroundColor(statusColor)
                        .frame(width: 6, height: 6)
                    
                    Text(equipment.status)
                        .font(.caption)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(statusColor)
                }
                
                if let assignedTo = equipment.assignedTo, !assignedTo.isEmpty {
                    Text(assignedTo)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }
}

// Placeholder for full equipment status view
struct FullEquipmentStatusView: View {
    var body: some View {
        Text("Full Equipment Status")
            .navigationTitle("All Equipment")
    }
} 