import SwiftUI
import CoreData

struct EditLineItemView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    let lineItem: ServiceLineItem
    let onUpdate: () -> Void
    
    @State private var name: String = ""
    @State private var itemDescription: String = ""
    @State private var quantity: Double = 1.0
    @State private var unitPrice: Double = 0.0
    
    // Service-specific state variables
    @State private var serviceSpecificData: [String: Any] = [:]
    
    // Forestry Mulching specific
    @State private var dbhPackage: Int = 6
    @State private var siteComplexity: String = "Moderate"
    @State private var accessDifficulty: String = "Easy"
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    headerSection
                    
                    // Basic Information (hidden for forestry mulching)
                    if lineItem.serviceTypeEnum != .forestryMulching {
                        basicInformationSection
                    }
                    
                    // Service-Specific Configuration
                    serviceSpecificSection
                    
                    // Pricing Section
                    pricingSection
                    
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.bottom, 100)
            }
            .navigationTitle("Edit Line Item")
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
                    Button("Save") {
                        saveChanges()
                    }
                    .foregroundColor(.treeGreenLight)
                    .compatibleFontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            loadCurrentValues()
            
            // Auto-calculate forestry mulching price on load
            if lineItem.serviceTypeEnum == .forestryMulching {
                updateForestryMulchingPrice()
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        HStack {
            Image(systemName: lineItem.serviceTypeEnum.icon)
                .font(.system(size: 32))
                .foregroundColor(.treeGreenLight)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(lineItem.serviceTypeEnum.displayName)
                    .font(.title2)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
            }
            
            Spacer()
        }
        .padding(20)
        .background(Color.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    // MARK: - Basic Information Section
    private var basicInformationSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Basic Information")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                InputField(
                    title: "Service Name",
                    text: $name,
                    placeholder: "Enter service name"
                )
                
                InputField(
                    title: "Description (Optional)",
                    text: $itemDescription,
                    placeholder: "Additional details about this service",
                    isMultiline: true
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
    
    // MARK: - Service-Specific Section
    @ViewBuilder
    private var serviceSpecificSection: some View {
        switch lineItem.serviceTypeEnum {
        case .forestryMulching:
            forestryMulchingSection
        case .treeRemoval:
            treeRemovalSection
        case .landClearing:
            landClearingSection
        case .treeTrimming:
            treeTrimmingSection
        case .stumpGrinding:
            stumpGrindingSection
        case .loadoutRental:
            loadoutRentalSection
        default:
            EmptyView()
        }
    }
    
    // MARK: - Forestry Mulching Section
    private var forestryMulchingSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Forestry Mulching Package")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            // Service Description
            Text("Professional forestry mulching service to clear vegetation at or under the selected DBH limit. All material is mulched in place, creating a clean, professional finish.")
                .font(.subheadline)
                .foregroundColor(.textSecondary)
                .padding(.bottom, 8)
            
            VStack(spacing: 16) {
                // DBH Package Selection
                VStack(alignment: .leading, spacing: 8) {
                    Text("DBH Package Limit")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    Picker("DBH Package", selection: $dbhPackage) {
                        Text("4\" and under").tag(4)
                        Text("6\" and under").tag(6)
                        Text("8\" and under").tag(8)
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .onChange(of: dbhPackage) { _ in
                        updateForestryMulchingPrice()
                    }
                }
                
                // Project Size
                VStack(alignment: .leading, spacing: 8) {
                    Text("Project Size")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    HStack {
                        TextField("1.0", value: $quantity, format: .number.precision(.fractionLength(2)))
                            .textFieldStyle(CustomTextFieldStyle())
                            .keyboardType(.decimalPad)
                            .onChange(of: quantity) { _ in
                                updateForestryMulchingPrice()
                            }
                        
                        Text("acres")
                            .foregroundColor(.textSecondary)
                    }
                }
                
                // Notes Section
                VStack(alignment: .leading, spacing: 8) {
                    Text("Project Notes")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    TextField("Special considerations, access notes, etc...", text: $itemDescription)
                        .textFieldStyle(CustomTextFieldStyle())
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
    
    // MARK: - Tree Removal Section
    private var treeRemovalSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Tree Removal Details")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                HStack(spacing: 16) {
                    InputField(
                        title: "Average DBH (inches)",
                        value: .constant(12.0),
                        placeholder: "12.0"
                    )
                    
                    InputField(
                        title: "Average Height (feet)",
                        value: .constant(50.0),
                        placeholder: "50.0"
                    )
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Access Method")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    Picker("Access Method", selection: .constant("Climbing")) {
                        Text("Climbing").tag("Climbing")
                        Text("Crane").tag("Crane")
                        Text("Bucket Truck").tag("Bucket")
                    }
                    .pickerStyle(SegmentedPickerStyle())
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
    
    // MARK: - Land Clearing Section
    private var landClearingSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Land Clearing Details")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Vegetation Density")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    Picker("Density", selection: .constant("Moderate")) {
                        Text("Light").tag("Light")
                        Text("Moderate").tag("Moderate")
                        Text("Heavy").tag("Heavy")
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Terrain Type")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    Picker("Terrain", selection: .constant("Flat")) {
                        Text("Flat").tag("Flat")
                        Text("Sloped").tag("Sloped")
                        Text("Steep").tag("Steep")
                    }
                    .pickerStyle(SegmentedPickerStyle())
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
    
    // MARK: - Tree Trimming Section
    private var treeTrimmingSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Tree Trimming Details")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Trimming Type")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    Picker("Type", selection: .constant("Crown Cleaning")) {
                        Text("Crown Cleaning").tag("Crown Cleaning")
                        Text("Crown Thinning").tag("Crown Thinning")
                        Text("Crown Reduction").tag("Crown Reduction")
                    }
                    .pickerStyle(MenuPickerStyle())
                }
                
                InputField(
                    title: "Percentage to Remove (%)",
                    value: .constant(25.0),
                    placeholder: "25.0"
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
    
    // MARK: - Stump Grinding Section
    private var stumpGrindingSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Stump Grinding Details")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                HStack(spacing: 16) {
                    InputField(
                        title: "Average Diameter (inches)",
                        value: .constant(18.0),
                        placeholder: "18.0"
                    )
                    
                    InputField(
                        title: "Grind Depth (inches)",
                        value: .constant(6.0),
                        placeholder: "6.0"
                    )
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Root System Complexity")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    Picker("Complexity", selection: .constant("Moderate")) {
                        Text("Simple").tag("Simple")
                        Text("Moderate").tag("Moderate")
                        Text("Complex").tag("Complex")
                    }
                    .pickerStyle(SegmentedPickerStyle())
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
    
    // MARK: - Loadout Rental Section
    private var loadoutRentalSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Loadout Rental Details")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Package Type")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    Picker("Package", selection: .constant("8-Hour")) {
                        Text("6-Hour Package").tag("6-Hour")
                        Text("8-Hour Package").tag("8-Hour")
                        Text("10-Hour Package").tag("10-Hour")
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Operator Included")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    Toggle("Include Operator", isOn: .constant(true))
                        .toggleStyle(SwitchToggleStyle(tint: .treeGreenLight))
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
    
    // MARK: - Pricing Section
    private var pricingSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Total")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                // For forestry mulching, hide the unit price breakdown
                if lineItem.serviceTypeEnum != .forestryMulching {
                    HStack(spacing: 16) {
                        InputField(
                            title: "Quantity",
                            value: $quantity,
                            placeholder: "1.0",
                            unit: lineItem.unit ?? "units"
                        )
                        
                        InputField(
                            title: "Unit Price",
                            value: $unitPrice,
                            placeholder: "0.00",
                            prefix: "$"
                        )
                    }
                }
                
                // Total calculation
                HStack {
                    Text(lineItem.serviceTypeEnum == .forestryMulching ? "Total Package Price:" : "Total:")
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textSecondary)
                    
                    Spacer()
                    
                    Text("$\(String(format: "%.2f", quantity * unitPrice))")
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
    
    // MARK: - Helper Methods
    
    private func loadCurrentValues() {
        quantity = lineItem.quantity
        unitPrice = lineItem.unitPrice
        
        // Load service-specific data
        if lineItem.serviceTypeEnum == .forestryMulching {
            // Load forestry mulching specific data
            if let data = lineItem.forestryMulchingData {
                dbhPackage = data.dbhPackageInches
                siteComplexity = data.siteComplexity
                accessDifficulty = data.accessDifficulty
            }
            itemDescription = lineItem.itemDescription ?? ""
        } else {
            // Load standard service data
            name = lineItem.name ?? "New Service"
            itemDescription = lineItem.itemDescription ?? ""
        }
    }
    
    private func getForestryMulchingBasePrice() -> Double {
        switch dbhPackage {
        case 4:
            return 2250.0
        case 6:
            return 2500.0
        case 8:
            return 2850.0
        default:
            return 2500.0
        }
    }
    
    private func updateForestryMulchingPrice() {
        guard lineItem.serviceTypeEnum == .forestryMulching else { return }
        
        // Calculate base forestry mulching rate per acre
        let baseRatePerAcre = getForestryMulchingBasePrice()
        unitPrice = baseRatePerAcre
        
        // Note: Transport costs are calculated separately at the proposal level
        // This line item only handles the forestry mulching service cost
    }
    
    private func saveChanges() {
        // Set name appropriately based on service type
        if lineItem.serviceTypeEnum == .forestryMulching {
            lineItem.name = "Forestry Mulching (\(dbhPackage)\" DBH Package)"
        } else {
            lineItem.name = name
        }
        
        lineItem.itemDescription = itemDescription.isEmpty ? nil : itemDescription
        lineItem.quantity = quantity
        lineItem.unitPrice = unitPrice
        
        // Save forestry mulching specific data
        if lineItem.serviceTypeEnum == .forestryMulching {
            let mulchingData = ServiceLineItem.ForestryMulchingData(
                dbhPackageInches: dbhPackage,
                acreage: quantity,
                siteComplexity: siteComplexity,
                accessDifficulty: accessDifficulty
            )
            lineItem.forestryMulchingData = mulchingData
        }
        
        lineItem.recalculateTotal()
        
        do {
            try viewContext.save()
            onUpdate()
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Error saving line item changes: \(error)")
        }
    }
}

// MARK: - Input Field Component

struct InputField: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    var isMultiline: Bool = false
    var prefix: String = ""
    var unit: String = ""
    
    init(title: String, text: Binding<String>, placeholder: String, isMultiline: Bool = false, prefix: String = "", unit: String = "") {
        self.title = title
        self._text = text
        self.placeholder = placeholder
        self.isMultiline = isMultiline
        self.prefix = prefix
        self.unit = unit
    }
    
    init(title: String, value: Binding<Double>, placeholder: String, prefix: String = "", unit: String = "") {
        self.title = title
        self._text = Binding(
            get: { String(format: "%.2f", value.wrappedValue) },
            set: { value.wrappedValue = Double($0) ?? 0.0 }
        )
        self.placeholder = placeholder
        self.isMultiline = false
        self.prefix = prefix
        self.unit = unit
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .compatibleFontWeight(.medium)
                .foregroundColor(.textSecondary)
            
            HStack {
                if !prefix.isEmpty {
                    Text(prefix)
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                if isMultiline {
                    TextField(placeholder, text: $text)
                        .textFieldStyle(CustomTextFieldStyle())
                        .lineLimit(3)
                } else {
                    TextField(placeholder, text: $text)
                        .textFieldStyle(CustomTextFieldStyle())
                        .keyboardType(prefix == "$" ? .decimalPad : .default)
                }
                
                if !unit.isEmpty {
                    Text(unit)
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
            }
        }
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let sampleLineItem = ServiceLineItem.createDefault(serviceType: .forestryMulching, context: context)
    
    return EditLineItemView(lineItem: sampleLineItem) { }
        .environment(\.managedObjectContext, context)
} 