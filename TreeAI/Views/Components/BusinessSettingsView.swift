import SwiftUI
import CoreData

struct BusinessSettingsView: View {
    let businessSettings: BusinessSettings
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @State private var selectedBillingType: BillingType
    @State private var costMultiplier: String
    @State private var taxRate: String
    @State private var currency: String
    @State private var invoicePrefix: String
    @State private var paymentTerms: String
    
    init(businessSettings: BusinessSettings) {
        self.businessSettings = businessSettings
        _selectedBillingType = State(initialValue: businessSettings.billingType)
        _costMultiplier = State(initialValue: String(format: "%.2f", businessSettings.costMultiplier))
        _taxRate = State(initialValue: String(format: "%.2f", businessSettings.taxRate))
        _currency = State(initialValue: businessSettings.currency)
        _invoicePrefix = State(initialValue: businessSettings.invoicePrefix ?? "INV")
        _paymentTerms = State(initialValue: businessSettings.paymentTerms ?? "Net 30")
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    
                    // Billing Type Selection
                    billingTypeSection
                    
                    // Business Configuration
                    businessConfigurationSection
                    
                    // Invoice Settings
                    invoiceSettingsSection
                    
                    Spacer()
                }
                .padding()
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Business Settings")
            .navigationBarTitleDisplayMode(.large)
            .navigationBarItems(
                leading: Button("Cancel") {
                    presentationMode.wrappedValue.dismiss()
                },
                trailing: Button("Save") {
                    saveSettings()
                }
                .foregroundColor(.treeGreenLight)
            )
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Billing Type Section
    
    private var billingTypeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Billing Type")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.textPrimary)
            
            Text("Choose how you want to bill your clients by default")
                .font(.caption)
                .foregroundColor(.textSecondary)
            
            VStack(spacing: 8) {
                ForEach(BillingType.allCases, id: \.self) { type in
                    BillingTypeCard(
                        billingType: type,
                        isSelected: selectedBillingType == type,
                        onSelect: { selectedBillingType = type }
                    )
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    

    
    // MARK: - Business Configuration Section
    
    private var businessConfigurationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Business Configuration")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.textPrimary)
            
            Text("Rates are set by loadouts only. Configure billing preferences and cost multipliers here.")
                .font(.caption)
                .foregroundColor(.textSecondary)
            
            VStack(spacing: 16) {
                SettingsTextField(
                    title: "Cost Multiplier",
                    placeholder: "3.00",
                    text: $costMultiplier,
                    keyboardType: .decimalPad,
                    suffix: "x"
                )
                
                SettingsTextField(
                    title: "Tax Rate",
                    placeholder: "8.50",
                    text: $taxRate,
                    keyboardType: .decimalPad,
                    suffix: "%"
                )
                
                SettingsTextField(
                    title: "Currency",
                    placeholder: "USD",
                    text: $currency,
                    keyboardType: .default
                )
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // MARK: - Invoice Settings Section
    
    private var invoiceSettingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Invoice Settings")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                SettingsTextField(
                    title: "Invoice Prefix",
                    placeholder: "INV",
                    text: $invoicePrefix,
                    keyboardType: .default
                )
                
                SettingsTextField(
                    title: "Payment Terms",
                    placeholder: "Net 30",
                    text: $paymentTerms,
                    keyboardType: .default
                )
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // MARK: - Helper Methods
    
    private func saveSettings() {
        businessSettings.billingType = selectedBillingType
        // Set cost multiplier (convert from multiplier format like 3.0 to percentage like 300.0)
        businessSettings.setCostMultiplier(Double(costMultiplier) ?? 3.0)
        businessSettings.taxRate = Double(taxRate) ?? 8.5
        businessSettings.currency = currency
        businessSettings.invoicePrefix = invoicePrefix.isEmpty ? nil : invoicePrefix
        businessSettings.paymentTerms = paymentTerms.isEmpty ? nil : paymentTerms
        businessSettings.updatedAt = Date()
        
        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Error saving business settings: \(error)")
        }
    }
}

// MARK: - Billing Type Card

struct BillingTypeCard: View {
    let billingType: BillingType
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                Circle()
                    .fill(isSelected ? Color.treeGreenLight : Color.borderGray)
                    .frame(width: 20, height: 20)
                    .overlay(
                        Circle()
                            .stroke(Color.borderGray, lineWidth: 1)
                    )
                    .overlay(
                        Circle()
                            .fill(Color.white)
                            .frame(width: 8, height: 8)
                            .opacity(isSelected ? 1 : 0)
                    )
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(billingType.displayName)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    Text(billingType.description)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
            }
            .padding()
            .background(Color.gray.opacity(isSelected ? 0.3 : 0.1))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.treeGreenLight : Color.borderGray, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Settings Text Field

struct SettingsTextField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let keyboardType: UIKeyboardType
    var prefix: String? = nil
    var suffix: String? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.textPrimary)
            
            HStack {
                if let prefix = prefix {
                    Text(prefix)
                        .foregroundColor(.textSecondary)
                }
                
                TextField(placeholder, text: $text)
                    .keyboardType(keyboardType)
                    .foregroundColor(.textPrimary)
                
                if let suffix = suffix {
                    Text(suffix)
                        .foregroundColor(.textSecondary)
                }
            }
            .padding()
            .background(Color.gray.opacity(0.2))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.borderGray, lineWidth: 1)
            )
        }
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let settings = BusinessSettings(context: context)
    settings.id = UUID()
    settings.billingTypeRaw = "hourly"
    settings.markupPercentage = 300.0 // 3x multiplier
    settings.taxRate = 8.5
    settings.currency = "USD"
    settings.createdAt = Date()
    
    return BusinessSettingsView(businessSettings: settings)
} 