import SwiftUI
import CoreData

struct CustomerDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var customer: Customer
    
    @State private var isEditing = false
    @State private var showingDeleteAlert = false
    @State private var showingBlockAlert = false
    @State private var showingAddTree = false
    @State private var selectedTree: Tree?
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Header section
                    headerSection
                    
                    // Contact Information
                    contactInformationSection
                    
                    // Address Information
                    addressInformationSection
                    
                    // Financial Information
                    financialInformationSection
                    
                    // Business Information
                    businessInformationSection
                    
                    // Projects and Relationships
                    relationshipsSection
                    
                    // Tree Inventory
                    treeInventorySection
                    
                    // Status and Settings
                    statusSection
                    
                    // Notes section
                    notesSection
                }
                .padding()
            }
            .background(Color.appBackground)
            .navigationTitle(customer.displayName)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundColor(.treeGreenLight)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack {
                        Button("Edit") {
                            isEditing = true
                        }
                        .foregroundColor(.treeGreenLight)
                        
                        Menu {
                            if customer.isBlocked {
                                Button("Unblock Customer", systemImage: "checkmark.circle") {
                                    unblockCustomer()
                                }
                            } else {
                                Button("Block Customer", systemImage: "xmark.circle") {
                                    showingBlockAlert = true
                                }
                            }
                            
                            Divider()
                            
                            Button("Delete Customer", systemImage: "trash") {
                                showingDeleteAlert = true
                            }
                            .foregroundColor(.red)
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .foregroundColor(.treeGreenLight)
                        }
                    }
                }
            }
            .sheet(isPresented: $isEditing) {
                CustomerWizardView(customer: customer)
            }
            .alert("Block Customer", isPresented: $showingBlockAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Block", role: .destructive) {
                    blockCustomer()
                }
            } message: {
                Text("This customer will be blocked from new transactions. You can unblock them later if needed.")
            }
            .alert("Delete Customer", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    deleteCustomer()
                }
            } message: {
                Text("This action cannot be undone. All associated projects and leads will be unlinked from this customer.")
            }
            .sheet(isPresented: $showingAddTree) {
                TreeFormView(customer: customer)
            }
            .sheet(item: $selectedTree) { tree in
                TreeFormView(customer: customer, tree: tree)
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 16) {
            // Customer avatar and basic info
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(customer.isCompany ? Color.blue.opacity(0.1) : Color.treeGreenLight.opacity(0.1))
                        .frame(width: 80, height: 80)
                    
                    Image(systemName: customer.isCompany ? "building.2" : "person")
                        .foregroundColor(customer.isCompany ? .blue : .treeGreenLight)
                        .font(.largeTitle)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text(customer.displayName)
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    if let company = customer.companyName, !company.isEmpty {
                        Text(company)
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        StatusBadge(
                            status: customer.isActive ? "Active" : "Inactive"
                        )
                        
                        if customer.isBlocked {
                            StatusBadge(status: "Blocked")
                        }
                        
                        StatusBadge(
                            status: customer.isCompany ? "Company" : "Individual"
                        )
                        
                        if let priceLevel = customer.priceLevel, !priceLevel.isEmpty {
                            StatusBadge(status: priceLevel)
                        }
                    }
                }
                
                Spacer()
            }
            
            // Key metrics
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
                CustomerMetricItem(
                    title: "Customer ID",
                    value: customer.customerNumber,
                    icon: "number"
                )
                
                CustomerMetricItem(
                    title: "Lifetime Value",
                    value: String(format: "$%.2f", customer.totalLifetimeValue),
                    icon: "dollarsign.circle"
                )
                
                CustomerMetricItem(
                    title: "Total Jobs",
                    value: "\(customer.jobCount)",
                    icon: "briefcase"
                )
                
                CustomerMetricItem(
                    title: "Account Balance",
                    value: String(format: "$%.2f", customer.accountBalance),
                    icon: "creditcard",
                    valueColor: customer.accountBalance > 0 ? .red : (customer.accountBalance < 0 ? .green : .primary)
                )
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
    }
    
    // MARK: - Contact Information Section
    private var contactInformationSection: some View {
        InfoSection(title: "Contact Information") {
            VStack(spacing: 12) {
                if !customer.isCompany {

                    
                    if let firstName = customer.firstName, !firstName.isEmpty {
                        InfoRow(label: "First Name", value: firstName)
                    }
                    
                    if let middleName = customer.middleName, !middleName.isEmpty {
                        InfoRow(label: "Middle Name", value: middleName)
                    }
                    
                    if let lastName = customer.lastName, !lastName.isEmpty {
                        InfoRow(label: "Last Name", value: lastName)
                    }
                    

                }
                

                
                if let phone = customer.primaryPhone, !phone.isEmpty {
                    InfoRow(label: "Primary Phone", value: phone)
                }
                
                if let altPhone = customer.alternatePhone, !altPhone.isEmpty {
                    InfoRow(label: "Alternate Phone", value: altPhone)
                }
                
                if let mobile = customer.mobile, !mobile.isEmpty {
                    InfoRow(label: "Mobile", value: mobile)
                }
                
                if let email = customer.email, !email.isEmpty {
                    InfoRow(label: "Email", value: email)
                }
                
                if let website = customer.website, !website.isEmpty {
                    InfoRow(label: "Website", value: website)
                }
            }
        }
    }
    
    // MARK: - Address Information Section
    private var addressInformationSection: some View {
        InfoSection(title: "Address Information") {
            VStack(spacing: 16) {
                // Billing Address
                if hasValidBillingAddress {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Billing Address")
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                        
                        Text(billingAddressFormatted)
                            .font(.body)
                            .foregroundColor(.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                // Shipping Address
                if hasValidShippingAddress && !customer.shipToSameAsBilling {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Shipping Address")
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                        
                        Text(shippingAddressFormatted)
                            .font(.body)
                            .foregroundColor(.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else if customer.shipToSameAsBilling && hasValidBillingAddress {
                    Text("Shipping address same as billing")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
    
    // MARK: - Financial Information Section
    private var financialInformationSection: some View {
        InfoSection(title: "Financial Information") {
            VStack(spacing: 12) {
                if let terms = customer.paymentTerms, !terms.isEmpty {
                    InfoRow(label: "Payment Terms", value: terms)
                }
                
                if customer.taxable {
                    InfoRow(label: "Taxable", value: "Yes")
                } else {
                    InfoRow(label: "Taxable", value: "No")
                }
                
                if let taxItemId = customer.taxItemId, !taxItemId.isEmpty {
                    InfoRow(label: "Tax Item ID", value: taxItemId)
                }
                
                if customer.openBalance != 0 {
                    InfoRow(label: "Opening Balance", value: String(format: "$%.2f", customer.openBalance))
                    if let openDate = customer.openBalanceDate {
                        InfoRow(label: "As of Date", value: DateFormatter.mediumDate.string(from: openDate))
                    }
                }
                
                InfoRow(label: "Credit Status", value: customer.creditStatus)
            }
        }
    }
    
    // MARK: - Business Information Section
    private var businessInformationSection: some View {
        InfoSection(title: "Business Information") {
            VStack(spacing: 12) {
                if let businessType = customer.businessType, !businessType.isEmpty {
                    InfoRow(label: "Business Type", value: businessType)
                }
                
                if let propertyType = customer.propertyType, !propertyType.isEmpty {
                    InfoRow(label: "Property Type", value: propertyType)
                }
                
                if let serviceDay = customer.preferredServiceDay, !serviceDay.isEmpty {
                    InfoRow(label: "Preferred Service Day", value: serviceDay)
                }
                
                if let serviceArea = customer.serviceArea, !serviceArea.isEmpty {
                    InfoRow(label: "Service Area", value: serviceArea)
                }
                
                InfoRow(label: "Emergency Contact", value: customer.emergencyContact ? "Available" : "Not Available")
                
                if let leadSource = customer.leadSource, !leadSource.isEmpty {
                    InfoRow(label: "Lead Source", value: leadSource)
                }
                
                if let salesRep = customer.salesRepId, !salesRep.isEmpty {
                    InfoRow(label: "Sales Representative", value: salesRep)
                }
                
                if let lastContact = customer.lastContactDate {
                    InfoRow(label: "Last Contact", value: DateFormatter.mediumDate.string(from: lastContact))
                }
                
                if let lastService = customer.lastServiceDate {
                    InfoRow(label: "Last Service", value: DateFormatter.mediumDate.string(from: lastService))
                }
            }
        }
    }
    
    // MARK: - Relationships Section
    private var relationshipsSection: some View {
        InfoSection(title: "Projects & Activity") {
            VStack(spacing: 12) {
                InfoRow(label: "Active Projects", value: "\(customer.activeProjectsCount)")
                InfoRow(label: "Total Jobs Completed", value: "\(customer.jobCount)")
                InfoRow(label: "Average Job Value", value: String(format: "$%.2f", customer.averageJobValue))
                
                if customer.averageServiceFrequency > 0 {
                    InfoRow(label: "Average Service Frequency", value: String(format: "%.0f days", customer.averageServiceFrequency))
                }
                
                if let daysSince = customer.daysSinceLastContact {
                    InfoRow(label: "Days Since Last Contact", value: "\(daysSince)")
                }
            }
        }
    }
    
    // MARK: - Tree Inventory Section
    private var treeInventorySection: some View {
        InfoSection(title: "Tree Inventory") {
            VStack {
                if let trees = customer.trees?.allObjects as? [Tree], !trees.isEmpty {
                    ForEach(trees) { tree in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(tree.species)
                                    .font(.headline)
                                Text("Height: \(tree.height, specifier: "%.1f") ft, Diameter: \(tree.diameter, specifier: "%.1f") in")
                                    .font(.subheadline)
                                Text("Health: \(tree.healthStatus)")
                                    .font(.subheadline)
                            }
                            Spacer()
                            Button {
                                selectedTree = tree
                            } label: {
                                Image(systemName: "pencil")
                            }
                            Button(role: .destructive) {
                                deleteTree(tree)
                            } label: {
                                Image(systemName: "trash")
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } else {
                    Text("No trees recorded")
                        .foregroundColor(.gray)
                }
                Button("Add Tree") {
                    showingAddTree = true
                }
                .foregroundColor(.treeGreenLight)
            }
        }
    }
    
    // MARK: - Status Section
    private var statusSection: some View {
        InfoSection(title: "Status & Settings") {
            VStack(spacing: 12) {
                InfoRow(label: "Customer Status", value: customer.isActive ? "Active" : "Inactive")
                
                if customer.isBlocked {
                    InfoRow(label: "Blocked", value: "Yes")
                    if let reason = customer.blockReason, !reason.isEmpty {
                        InfoRow(label: "Block Reason", value: reason)
                    }
                }
                
                InfoRow(label: "Created", value: DateFormatter.mediumDate.string(from: customer.createdAt))
                InfoRow(label: "Last Modified", value: DateFormatter.shortDateTime.string(from: customer.updatedAt))
                
                if let modifiedBy = customer.lastModifiedBy, !modifiedBy.isEmpty {
                    InfoRow(label: "Modified By", value: modifiedBy)
                }
            }
        }
    }
    
    // MARK: - Notes Section
    private var notesSection: some View {
        InfoSection(title: "Notes & Messages") {
            VStack(spacing: 12) {
                if let notes = customer.notes, !notes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Internal Notes")
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                        Text(notes)
                            .font(.body)
                            .foregroundColor(.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                if let message = customer.customerMessage, !message.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Customer Message (for invoices)")
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                        Text(message)
                            .font(.body)
                            .foregroundColor(.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
    
    // MARK: - Computed Properties
    
    private var hasValidBillingAddress: Bool {
        return customer.billingAddressLine1?.isEmpty == false || customer.billingCity?.isEmpty == false
    }
    
    private var hasValidShippingAddress: Bool {
        return customer.shippingAddressLine1?.isEmpty == false || customer.shippingCity?.isEmpty == false
    }
    
    private var billingAddressFormatted: String {
        let components = [
            customer.billingAddressLine1,
            customer.billingAddressLine2,
            [customer.billingCity, customer.billingState].compactMap { $0 }.joined(separator: ", "),
            customer.billingZipCode,
            customer.billingCountry
        ].compactMap { $0?.isEmpty == false ? $0 : nil }
        return components.joined(separator: "\n")
    }
    
    private var shippingAddressFormatted: String {
        let components = [
            customer.shippingAddressLine1,
            customer.shippingAddressLine2,
            [customer.shippingCity, customer.shippingState].compactMap { $0 }.joined(separator: ", "),
            customer.shippingZipCode,
            customer.shippingCountry
        ].compactMap { $0?.isEmpty == false ? $0 : nil }
        return components.joined(separator: "\n")
    }
    
    // MARK: - Actions
    
    private func blockCustomer() {
        customer.isBlocked = true
        customer.blockReason = "Blocked from customer detail view"
        customer.updatedAt = Date()
        
        do {
            try viewContext.save()
        } catch {
            print("Error blocking customer: \(error)")
        }
    }
    
    private func unblockCustomer() {
        customer.isBlocked = false
        customer.blockReason = nil
        customer.updatedAt = Date()
        
        do {
            try viewContext.save()
        } catch {
            print("Error unblocking customer: \(error)")
        }
    }
    
    private func deleteCustomer() {
        viewContext.delete(customer)
        
        do {
            try viewContext.save()
            dismiss()
        } catch {
            print("Error deleting customer: \(error)")
        }
    }
    
    private func deleteTree(_ tree: Tree) {
        viewContext.delete(tree)
        do {
            try viewContext.save()
        } catch {
            print("Error deleting tree: \(error)")
        }
    }
}

// MARK: - Supporting Views

struct InfoSection<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.headline)
                .compatibleFontWeight(.semibold)
                .foregroundColor(.primary)
            
            content
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
    }
}



struct CustomerMetricItem: View {
    let title: String
    let value: String
    let icon: String
    var valueColor: Color = .textPrimary
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.green)
                    .font(.caption)
                
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
            }
            
            Text(value)
                .font(.headline)
                .compatibleFontWeight(.semibold)
                .foregroundColor(valueColor == .textPrimary ? .primary : valueColor)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
    }
}

#Preview {
    CustomerDetailView(customer: {
        let context = PersistenceController.preview.container.viewContext
        let customer = Customer(context: context)
        customer.displayName = "John Doe"
        customer.customerNumber = "CUST-0001"
        customer.isCompany = false
        customer.firstName = "John"
        customer.lastName = "Doe"
        customer.email = "john@example.com"
        customer.primaryPhone = "(555) 123-4567"
        customer.isActive = true
        customer.totalLifetimeValue = 5000.0
        customer.jobCount = 12
        return customer
    }())
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 