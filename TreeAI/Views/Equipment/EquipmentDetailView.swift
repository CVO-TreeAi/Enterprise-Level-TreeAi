import SwiftUI
import CoreData

struct EquipmentDetailView: View {
    @ObservedObject var equipment: Equipment
    @Environment(\.presentationMode) var presentationMode
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingQuickEditSheet = false
    @State private var showingEditSheet = false
    @State private var showingDeleteAlert = false
    
    var body: some View {
        VStack(spacing: 0) {
            headerSection
            
            ScrollView {
                VStack(spacing: 20) {
                    financialFoundationSection
                    hourlyBreakdownSection
                    performanceMetricsSection
                    maintenanceSection
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 100)
            }
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationTitle(equipment.name)
        .navigationBarTitleDisplayMode(.large)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.treeGreenLight)
                }
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button(action: { showingEditSheet = true }) {
                        Label("Edit Equipment", systemImage: "pencil")
                    }
                    
                    Button(action: { showingDeleteAlert = true }) {
                        Label("Delete Equipment", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.treeGreenLight)
                }
            }
        }
        .sheet(isPresented: $showingQuickEditSheet) {
            QuickRateEditView(equipment: equipment)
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
            Text("Are you sure you want to delete this equipment? This action cannot be undone.")
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 16) {
            // Equipment Info
            VStack(spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(equipment.name)
                            .font(.title2)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.textPrimary)
                        
                        Text("\(equipment.makeModel) • \(equipment.category)")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                    }
                    
                    Spacer()
                    
                    StatusBadge(status: equipment.status)
                }
                
                if let serialNumber = equipment.serialNumber {
                    HStack {
                        Text("Serial: \(serialNumber)")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Spacer()
                    }
                }
            }
            
            // Quick Rate Edit Bar
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Current Rate")
                        .font(.caption2)
                        .foregroundColor(.textSecondary)
                    
                    Text("$\(String(format: "%.0f", equipment.hourlyBillingRate))/hr")
                        .font(.title3)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.treeGreenLight)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Total Cost")
                        .font(.caption2)
                        .foregroundColor(.textSecondary)
                    
                    Text("$\(String(format: "%.2f", equipment.hourlyCost))/hr")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                }
                
                Button(action: { showingQuickEditSheet = true }) {
                    Text("Adjust Costs")
                        .font(.caption)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.treeGreenLight)
                        .cornerRadius(6)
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
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
    
    // MARK: - Financial Foundation Section
    private var financialFoundationSection: some View {
        VStack(spacing: 16) {
            // Section Header
            HStack {
                Text("FINANCIAL FOUNDATION")
                    .font(.caption)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textSecondary)
                
                Spacer()
            }
            
            // Foundation Content
            VStack(spacing: 0) {
                foundationRow(
                    leftTitle: "Purchase Cost",
                    leftValue: equipment.purchasePrice > 0 ? "$\(String(format: "%.0f", equipment.purchasePrice))" : "$0",
                    rightTitle: "Current Value",
                    rightValue: equipment.currentValue > 0 ? "$\(String(format: "%.0f", equipment.currentValue))" : "$0"
                )
                
                Divider()
                
                foundationRow(
                    leftTitle: "Expected Life",
                    leftValue: "\(String(format: "%.0f", equipment.expectedLifeHours)) hrs",
                    rightTitle: "Residual Value",
                    rightValue: "$\(String(format: "%.0f", equipment.residualValue))"
                )
                
                Divider()
                
                foundationRow(
                    leftTitle: "Usage Hours",
                    leftValue: "\(String(format: "%.0f", equipment.totalHoursUsed))",
                    rightTitle: "Utilization",
                    rightValue: "\(String(format: "%.1f", equipment.utilizationRate))%"
                )
            }
            .background(Color.cardBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.borderGray, lineWidth: 1)
            )
        }
    }
    
    // MARK: - Hourly Breakdown Section
    private var hourlyBreakdownSection: some View {
        VStack(spacing: 16) {
            // Section Header
            HStack {
                Text("HOURLY ECONOMICS")
                    .font(.caption)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textSecondary)
                
                Spacer()
            }
            
            // Breakdown Content
            VStack(spacing: 12) {
                // Operating Cost
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Operating Cost")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                        
                        Text("Fuel, insurance, labor")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    Spacer()
                    
                    Text("$\(String(format: "%.2f", equipment.hourlyOperatingCost))/hr")
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                }
                
                // Depreciation
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Depreciation")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                        
                        Text("Asset value decline")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    Spacer()
                    
                    Text("$\(String(format: "%.2f", equipment.depreciationPerHour))/hr")
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                }
                
                // Maintenance
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Maintenance")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                        
                        Text("Annual: $\(String(format: "%.0f", equipment.maintenanceCostPerYear))")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    Spacer()
                    
                    Text("$\(String(format: "%.2f", equipment.maintenanceCostPerYear / 2000))/hr")
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                }
                
                Divider()
                
                // Total Cost
                HStack {
                    Text("Total Cost")
                        .font(.headline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Spacer()
                    
                    Text("$\(String(format: "%.2f", equipment.hourlyCost))/hr")
                        .font(.headline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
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
    
    // MARK: - Performance Metrics Section
    private var performanceMetricsSection: some View {
        VStack(spacing: 16) {
            // Section Header
            HStack {
                Text("PERFORMANCE METRICS")
                    .font(.caption)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textSecondary)
                
                Spacer()
            }
            
            // Show content even with zero values to prevent blank sections
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    EquipmentMetricCard(
                        title: "Total Revenue",
                        value: equipment.totalRevenue > 0 ? "$\(String(format: "%.0f", equipment.totalRevenue))" : "$0",
                        icon: "dollarsign.circle.fill",
                        color: .treeGreenLight
                    )
                    
                    EquipmentMetricCard(
                        title: "Net Profit",
                        value: "$\(String(format: "%.0f", equipment.netProfit))",
                        icon: "chart.line.uptrend.xyaxis",
                        color: equipment.netProfit >= 0 ? .treeGreenLight : .statusError
                    )
                }
                
                HStack(spacing: 12) {
                    EquipmentMetricCard(
                        title: "Usage Hours",
                        value: "\(String(format: "%.0f", equipment.totalHoursUsed)) hrs",
                        icon: "clock.fill",
                        color: .blue
                    )
                    
                    EquipmentMetricCard(
                        title: "Condition",
                        value: equipment.condition.isEmpty ? "Not Set" : equipment.condition,
                        icon: "checkmark.shield.fill",
                        color: equipment.condition == "Excellent" ? .treeGreenLight : equipment.condition == "Good" ? .blue : .statusWarning
                    )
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
    
    // MARK: - Maintenance Section
    private var maintenanceSection: some View {
        VStack(spacing: 16) {
            // Section Header
            HStack {
                Text("MAINTENANCE STATUS")
                    .font(.caption)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textSecondary)
                
                Spacer()
            }
            
            // Maintenance Content
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Next Service")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                        
                        if equipment.isMaintenanceDue {
                            Text("Service Overdue")
                                .font(.caption)
                                .foregroundColor(.statusError)
                        } else if equipment.hoursUntilMaintenance > 0 {
                            Text("In \(String(format: "%.0f", equipment.hoursUntilMaintenance)) hours")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                        } else {
                            Text("Not scheduled")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                        }
                    }
                    
                    Spacer()
                    
                    Circle()
                        .foregroundColor(equipment.isMaintenanceDue ? Color.statusError : Color.treeGreenLight)
                        .frame(width: 12, height: 12)
                }
                
                if let lastMaintenance = equipment.lastMaintenanceDate {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Last Service")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.textPrimary)
                            
                            Text(DateFormatter.short.string(from: lastMaintenance))
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                        }
                        
                        Spacer()
                    }
                }
                
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Service Interval")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                        
                        Text("Every \(equipment.maintenanceIntervalHours) hours")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    Spacer()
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
    
    // MARK: - Helper Views
    private func foundationRow(leftTitle: String, leftValue: String, rightTitle: String, rightValue: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(leftTitle)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                
                Text(leftValue)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(rightTitle)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                
                Text(rightValue)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
    
    // MARK: - Actions
    private func deleteEquipment() {
        viewContext.delete(equipment)
        
        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Error deleting equipment: \(error)")
        }
    }
}

// MARK: - Quick Cost Edit View
struct QuickRateEditView: View {
    @ObservedObject var equipment: Equipment
    @Environment(\.presentationMode) var presentationMode
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var newOperatingCost: String = ""
    @State private var newMaintenanceCost: String = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // Current Status
                VStack(spacing: 16) {
                    Text("Current Cost Breakdown")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    VStack(spacing: 12) {
                        HStack {
                            Text("Operating Cost")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.textPrimary)
                            
                            Spacer()
                            
                            Text("$\(String(format: "%.2f", equipment.hourlyOperatingCost))/hr")
                                .font(.subheadline)
                                .compatibleFontWeight(.semibold)
                                .foregroundColor(.textPrimary)
                        }
                        
                        HStack {
                            Text("Depreciation")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.textPrimary)
                            
                            Spacer()
                            
                            Text("$\(String(format: "%.2f", equipment.depreciationPerHour))/hr")
                                .font(.subheadline)
                                .compatibleFontWeight(.semibold)
                                .foregroundColor(.textPrimary)
                        }
                        
                        Divider()
                        
                        HStack {
                            Text("Total Cost")
                                .font(.headline)
                                .compatibleFontWeight(.bold)
                                .foregroundColor(.textPrimary)
                            
                            Spacer()
                            
                            Text("$\(String(format: "%.2f", equipment.hourlyCost))/hr")
                                .font(.headline)
                                .compatibleFontWeight(.bold)
                                .foregroundColor(.treeGreenLight)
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
                
                // Cost Adjustment
                VStack(spacing: 16) {
                    Text("Adjust Operating Costs")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    VStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Hourly Operating Cost")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.textPrimary)
                            
                            Text("Fuel, insurance, labor, etc.")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                            
                            TextField("Enter operating cost per hour", text: $newOperatingCost)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(CustomTextFieldStyle())
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Annual Maintenance Cost")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.textPrimary)
                            
                            Text("Service, repairs, parts")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                            
                            TextField("Enter annual maintenance cost", text: $newMaintenanceCost)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(CustomTextFieldStyle())
                        }
                    }
                }
                
                // Preview
                if hasChanges {
                    previewSection
                }
                
                Spacer()
            }
            .padding(16)
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Adjust Costs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveChanges()
                    }
                    .disabled(!canSave)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            newOperatingCost = String(format: "%.2f", equipment.hourlyOperatingCost)
            newMaintenanceCost = String(format: "%.0f", equipment.maintenanceCostPerYear)
        }
    }
    
    private var previewSection: some View {
        VStack(spacing: 12) {
            Text("Preview")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            let newOperating = Double(newOperatingCost) ?? equipment.hourlyOperatingCost
            let newMaintenance = Double(newMaintenanceCost) ?? equipment.maintenanceCostPerYear
            let annualHours: Double = equipment.expectedLifeHours > 0 ? equipment.expectedLifeHours / 10.0 : 2000.0
            let hourlyMaintenance = annualHours > 0 ? newMaintenance / annualHours : 0
            let newTotalCost = newOperating + equipment.depreciationPerHour + hourlyMaintenance
            
            VStack(spacing: 8) {
                HStack {
                    Text("Operating Cost")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    Spacer()
                    
                    Text("$\(String(format: "%.2f", newOperating))/hr")
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(newOperating != equipment.hourlyOperatingCost ? .treeGreenLight : .textPrimary)
                }
                
                HStack {
                    Text("Maintenance")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    Spacer()
                    
                    Text("$\(String(format: "%.2f", hourlyMaintenance))/hr")
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(newMaintenance != equipment.maintenanceCostPerYear ? .treeGreenLight : .textPrimary)
                }
                
                Divider()
                
                HStack {
                    Text("New Total Cost")
                        .font(.headline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Spacer()
                    
                    Text("$\(String(format: "%.2f", newTotalCost))/hr")
                        .font(.headline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.treeGreenLight)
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
    
    private var hasChanges: Bool {
        let operatingChanged = Double(newOperatingCost) != equipment.hourlyOperatingCost
        let maintenanceChanged = Double(newMaintenanceCost) != equipment.maintenanceCostPerYear
        return operatingChanged || maintenanceChanged
    }
    
    private var canSave: Bool {
        guard let operatingCost = Double(newOperatingCost), operatingCost >= 0 else { return false }
        guard let maintenanceCost = Double(newMaintenanceCost), maintenanceCost >= 0 else { return false }
        return hasChanges
    }
    
    private func saveChanges() {
        guard let operatingCost = Double(newOperatingCost), operatingCost >= 0,
              let maintenanceCost = Double(newMaintenanceCost), maintenanceCost >= 0 else {
            return
        }
        
        equipment.hourlyOperatingCost = operatingCost
        equipment.maintenanceCostPerYear = maintenanceCost
        equipment.updatedAt = Date()
        
        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Error saving equipment: \(error)")
        }
    }
}

// MARK: - Equipment Metric Card (Custom variant for Equipment)
struct EquipmentMetricCard: View {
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
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.headline)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
                
                Text(title)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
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

// MARK: - DateFormatter Extension
private extension DateFormatter {
    static let short: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        return formatter
    }()
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let equipment = Equipment(context: context)
    equipment.name = "Sample Equipment"
    equipment.makeModel = "Test Model"
    equipment.category = "Test Category"
    equipment.hourlyOperatingCost = 25.0
    equipment.purchasePrice = 50000.0
    equipment.currentValue = 40000.0
    equipment.expectedLifeHours = 2000.0
    equipment.residualValue = 5000.0
    equipment.maintenanceCostPerYear = 5000.0
    
    return NavigationView {
        EquipmentDetailView(equipment: equipment)
    }
    .environment(\.managedObjectContext, context)
} 