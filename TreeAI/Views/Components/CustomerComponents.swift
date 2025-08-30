import SwiftUI
import CoreData

// MARK: - Reusable Customer Components

// MARK: - Customer Avatar Component
struct CustomerAvatar: View {
    let customer: Customer
    let size: CGFloat
    
    init(customer: Customer, size: CGFloat = 48) {
        self.customer = customer
        self.size = size
    }
    
    var body: some View {
        ZStack {
            Circle()
                .fill(customer.isCompany ? Color.blue.opacity(0.1) : Color.treeGreenLight.opacity(0.1))
                .frame(width: size, height: size)
            
            Image(systemName: customer.isCompany ? "building.2" : "person")
                .foregroundColor(customer.isCompany ? .blue : .treeGreenLight)
                .font(.system(size: size * 0.4, weight: .medium))
        }
    }
}

// MARK: - Customer Status Badge
struct CustomerStatusBadge: View {
    let customer: Customer
    
    var body: some View {
        HStack(spacing: 4) {
            if customer.isBlocked {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.statusError)
                Text("Blocked")
                    .foregroundColor(.statusError)
            } else if !customer.isActive {
                Image(systemName: "pause.circle.fill")
                    .foregroundColor(.statusWarning)
                Text("Inactive")
                    .foregroundColor(.statusWarning)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.statusSuccess)
                Text("Active")
                    .foregroundColor(.statusSuccess)
            }
        }
        .font(.caption)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Customer Info Card (Compact)
struct CustomerInfoCard: View {
    let customer: Customer
    let showFullDetails: Bool
    @State private var showingEditSheet = false
    @State private var showingDeleteAlert = false
    @Environment(\.managedObjectContext) private var viewContext
    
    init(customer: Customer, showFullDetails: Bool = false) {
        self.customer = customer
        self.showFullDetails = showFullDetails
    }
    
    var body: some View {
        HStack(spacing: 12) {
            CustomerAvatar(customer: customer)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(customer.displayName)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    if !customer.isActive || customer.isBlocked {
                        CustomerStatusBadge(customer: customer)
                    }
                }
                
                if let company = customer.companyName, !company.isEmpty, !customer.isCompany {
                    Text(company)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    if let email = customer.email, !email.isEmpty {
                        Text(email)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Text("ID: \(customer.customerNumber)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if showFullDetails {
                    additionalDetails
                }
            }
        }
        .padding(12)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
        .sheet(isPresented: $showingEditSheet) {
            CustomerWizardView(customer: customer)
        }
        .alert("Delete Customer", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteCustomer()
            }
        } message: {
            Text("Are you sure you want to delete '\(customer.displayName)'? This will also remove all associated projects and data.")
        }
        .contextMenu {
            Button(action: { showingEditSheet = true }) {
                Label("Edit Customer", systemImage: "pencil")
            }
            
            if customer.isBlocked {
                Button(action: { unblockCustomer() }) {
                    Label("Unblock Customer", systemImage: "checkmark.circle")
                }
            } else {
                Button(action: { blockCustomer() }) {
                    Label("Block Customer", systemImage: "xmark.circle")
                }
            }
            
            Divider()
            
            Button(role: .destructive, action: { showingDeleteAlert = true }) {
                Label("Delete Customer", systemImage: "trash")
            }
        }
    }
    
    private func deleteCustomer() {
        DispatchQueue.main.async {
            withAnimation {
                viewContext.delete(customer)
                do {
                    try viewContext.save()
                } catch {
                    print("Error deleting customer: \(error)")
                }
            }
        }
    }
    
    private func blockCustomer() {
        DispatchQueue.main.async {
            withAnimation {
                customer.isBlocked = true
                do {
                    try viewContext.save()
                } catch {
                    print("Error blocking customer: \(error)")
                }
            }
        }
    }
    
    private func unblockCustomer() {
        DispatchQueue.main.async {
            withAnimation {
                customer.isBlocked = false
                do {
                    try viewContext.save()
                } catch {
                    print("Error unblocking customer: \(error)")
                }
            }
        }
    }
    
    @ViewBuilder
    private var additionalDetails: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let phone = customer.primaryPhone, !phone.isEmpty {
                HStack {
                    Image(systemName: "phone")
                        .foregroundColor(.secondary)
                        .font(.caption)
                    Text(phone)
                        .font(.caption)
                        .foregroundColor(.primary)
                }
            }
            
            if customer.totalLifetimeValue > 0 {
                HStack {
                    Image(systemName: "dollarsign.circle")
                        .foregroundColor(.green)
                        .font(.caption)
                    Text(String(format: "Total Value: $%.0f", customer.totalLifetimeValue))
                        .font(.caption)
                        .foregroundColor(.primary)
                }
            }
            
            if customer.jobCount > 0 {
                HStack {
                    Image(systemName: "briefcase")
                        .foregroundColor(.blue)
                        .font(.caption)
                    Text("\(customer.jobCount) jobs completed")
                        .font(.caption)
                        .foregroundColor(.primary)
                }
            }
        }
    }
}

// MARK: - Customer Selection Row (for picking customers)
struct CustomerSelectionRow: View {
    let customer: Customer
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                CustomerAvatar(customer: customer, size: 40)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(customer.displayName)
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    if let company = customer.companyName, !company.isEmpty, !customer.isCompany {
                        Text(company)
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                    }
                    
                    if let email = customer.email, !email.isEmpty {
                        Text(email)
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("ID: \(customer.customerNumber)")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                    
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.treeGreenLight)
                            .font(.title3)
                    }
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(isSelected ? Color.treeGreenLight.opacity(0.1) : Color.clear)
            .cornerRadius(8)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Customer Quick Stats
struct CustomerQuickStats: View {
    let customer: Customer
    
    var body: some View {
        HStack(spacing: 16) {
            StatItem(
                title: "Jobs",
                value: "\(customer.jobCount)",
                icon: "briefcase",
                color: .blue
            )
            
            StatItem(
                title: "Lifetime Value",
                value: String(format: "$%.0f", customer.totalLifetimeValue),
                icon: "dollarsign.circle",
                color: .treeGreenLight
            )
            
            if customer.accountBalance != 0 {
                StatItem(
                    title: "Balance",
                    value: String(format: "$%.2f", customer.accountBalance),
                    icon: customer.accountBalance > 0 ? "exclamationmark.triangle" : "checkmark.circle",
                    color: customer.accountBalance > 0 ? .statusError : .statusSuccess
                )
            }
        }
    }
}

// MARK: - Stat Item (for customer stats)
struct StatItem: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.title3)
            
            Text(value)
                .font(.headline)
                .compatibleFontWeight(.semibold)
                .foregroundColor(.textPrimary)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.textSecondary)
        }
        .frame(minWidth: 60)
    }
}

// MARK: - Customer Form Section (for forms)
struct CustomerFormSection: View {
    @ObservedObject var customer: Customer
    let isEditing: Bool
    
    init(customer: Customer, isEditing: Bool = true) {
        self.customer = customer
        self.isEditing = isEditing
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                CustomerAvatar(customer: customer, size: 60)
                
                VStack(alignment: .leading, spacing: 8) {
                    if isEditing {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Display Name")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                            TextField("Customer Name", text: .constant(customer.displayName))
                                .textFieldStyle(CustomTextFieldStyle())
                        }
                    } else {
                        Text(customer.displayName)
                            .font(.title2)
                            .compatibleFontWeight(.semibold)
                            .foregroundColor(.textPrimary)
                        
                        if let company = customer.companyName, !company.isEmpty {
                            Text(company)
                                .font(.subheadline)
                                .foregroundColor(.textSecondary)
                        }
                    }
                }
                
                Spacer()
                
                CustomerStatusBadge(customer: customer)
            }
            
            if !isEditing {
                CustomerQuickStats(customer: customer)
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.borderGray, lineWidth: 1))
        )
    }
}

// MARK: - Customer Picker Button (for project creation, etc.)
struct CustomerPickerButton: View {
    let selectedCustomer: Customer?
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                if let customer = selectedCustomer {
                    CustomerAvatar(customer: customer, size: 40)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(customer.displayName)
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                        
                        if let company = customer.companyName, !company.isEmpty, !customer.isCompany {
                            Text(company)
                                .font(.subheadline)
                                .foregroundColor(.textSecondary)
                        }
                    }
                    
                    Spacer()
                    
                    Text("ID: \(customer.customerNumber)")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "person.badge.plus")
                            .foregroundColor(.treeGreenLight)
                            .font(.title3)
                        
                        Text("Select Customer")
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .foregroundColor(.textSecondary)
                            .font(.caption)
                    }
                }
            }
            .padding(16)
            .background(Color.cardBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(selectedCustomer != nil ? Color.treeGreenLight : Color.borderGray, lineWidth: 1))
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
} 