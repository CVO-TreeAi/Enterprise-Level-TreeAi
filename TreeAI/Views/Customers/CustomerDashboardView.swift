import SwiftUI
import CoreData

struct CustomerDashboardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Customer.displayName, ascending: true)],
        animation: .default)
    private var customers: FetchedResults<Customer>
    
    @State private var searchText = ""
    @State private var selectedFilter: CustomerFilter = .all
    @State private var showingAddCustomer = false
    @State private var selectedCustomer: Customer?
    
    enum CustomerFilter: String, CaseIterable {
        case all = "All"
        case active = "Active"
        case inactive = "Inactive"
        case company = "Companies"
        case individual = "Individuals"
        case blocked = "Blocked"
        
        var systemIcon: String {
            switch self {
            case .all: return "person.3"
            case .active: return "checkmark.circle"
            case .inactive: return "pause.circle"
            case .company: return "building.2"
            case .individual: return "person"
            case .blocked: return "xmark.circle"
            }
        }
    }
    
    var filteredCustomers: [Customer] {
        let filtered = customers.filter { customer in
            // Apply search filter
            if !searchText.isEmpty {
                let searchLower = searchText.lowercased()
                return customer.displayName.lowercased().contains(searchLower) ||
                       (customer.companyName?.lowercased().contains(searchLower) ?? false) ||
                       (customer.email?.lowercased().contains(searchLower) ?? false) ||
                       customer.customerNumber.lowercased().contains(searchLower)
            }
            return true
        }.filter { customer in
            // Apply status filter
            switch selectedFilter {
            case .all:
                return true
            case .active:
                return customer.isActive && !customer.isBlocked
            case .inactive:
                return !customer.isActive
            case .company:
                return customer.isCompany
            case .individual:
                return !customer.isCompany
            case .blocked:
                return customer.isBlocked
            }
        }
        
        return Array(filtered)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with metrics
            headerSection
            
            // Search and filter section
            searchAndFilterSection
            
            // Customer list
            customerListSection
        }
        .navigationTitle("Customers")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingAddCustomer = true }) {
                    Image(systemName: "plus")
                        .foregroundColor(.treeGreenLight)
                }
            }
        }
        .sheet(isPresented: $showingAddCustomer) {
            CustomerWizardView()
        }
        .sheet(item: $selectedCustomer) { customer in
            CustomerDetailView(customer: customer)
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 16) {
            // Title
            HStack {
                Text("Customers")
                    .font(.largeTitle)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
                Spacer()
            }
            .padding(.horizontal)
            
            // KPI Cards in 2x2 Grid Layout
            VStack(spacing: 16) {
                HStack(spacing: 16) {
                    EnhancedMetricCard(
                        title: "Total Customers",
                        value: "\(customers.count)",
                        icon: "person.3.fill",
                        color: .treeGreenLight,
                        subtitle: "All customers"
                    )
                    
                    EnhancedMetricCard(
                        title: "Active",
                        value: "\(customers.filter { $0.isActive && !$0.isBlocked }.count)",
                        icon: "checkmark.circle.fill",
                        color: .statusSuccess,
                        subtitle: "Currently active"
                    )
                }
                
                HStack(spacing: 16) {
                    EnhancedMetricCard(
                        title: "Companies",
                        value: "\(customers.filter { $0.isCompany }.count)",
                        icon: "building.2.fill",
                        color: .statusInfo,
                        subtitle: "Business clients"
                    )
                    
                    EnhancedMetricCard(
                        title: "Total Value",
                        value: String(format: "$%.0fK", customers.reduce(0) { $0 + $1.totalLifetimeValue } / 1000),
                        icon: "dollarsign.circle.fill",
                        color: .statusWarning,
                        subtitle: "Lifetime value"
                    )
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 16)
        .background(Color.cardBackground)
    }
    
    // MARK: - Search and Filter Section
    private var searchAndFilterSection: some View {
        VStack(spacing: 12) {
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.textSecondary)
                
                TextField("Search customers...", text: $searchText)
                    .textFieldStyle(PlainTextFieldStyle())
                
                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.textSecondary)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.cardBackground)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.borderGray, lineWidth: 1)
            )
            
            // Filter buttons
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(CustomerFilter.allCases, id: \.self) { filter in
                        CustomerFilterButton(
                            title: filter.rawValue,
                            icon: filter.systemIcon,
                            isSelected: selectedFilter == filter,
                            count: getFilterCount(filter)
                        ) {
                            selectedFilter = filter
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(Color.cardBackground)
    }
    
    // MARK: - Customer List Section
    private var customerListSection: some View {
        Group {
            if filteredCustomers.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.treeGreenLight)
                    
                    Text("No Customers Yet")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Text("Add your first customer to start managing your client relationships.")
                        .font(.body)
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.center)
                    
                    Button(action: { showingAddCustomer = true }) {
                        Text("Add Customer")
                            .compatibleFontWeight(.semibold)
                            .foregroundColor(.black)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.treeGreenLight)
                            .cornerRadius(8)
                    }
                }
                .padding(40)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(filteredCustomers, id: \.id) { customer in
                        CustomerInfoCard(customer: customer)
                            .onTapGesture {
                                selectedCustomer = customer
                            }
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                }
                .listStyle(PlainListStyle())
            }
        }
        .background(Color.appBackground)
    }
    
    // MARK: - Helper Methods
    private func getFilterCount(_ filter: CustomerFilter) -> Int {
        switch filter {
        case .all:
            return customers.count
        case .active:
            return customers.filter { $0.isActive && !$0.isBlocked }.count
        case .inactive:
            return customers.filter { !$0.isActive }.count
        case .company:
            return customers.filter { $0.isCompany }.count
        case .individual:
            return customers.filter { !$0.isCompany }.count
        case .blocked:
            return customers.filter { $0.isBlocked }.count
        }
    }
}

// MARK: - Customer Row View
struct CustomerRowView: View {
    let customer: Customer
    
    var body: some View {
        HStack(spacing: 12) {
            // Customer avatar/icon
            ZStack {
                Circle()
                    .fill(customer.isCompany ? Color.blue.opacity(0.1) : Color.treeGreenLight.opacity(0.1))
                    .frame(width: 48, height: 48)
                
                Image(systemName: customer.isCompany ? "building.2" : "person")
                    .foregroundColor(customer.isCompany ? .blue : .treeGreenLight)
                    .font(.title3)
            }
            
            // Customer info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(customer.displayName)
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    if customer.isBlocked {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.statusError)
                            .font(.caption)
                    } else if !customer.isActive {
                        Image(systemName: "pause.circle.fill")
                            .foregroundColor(.statusWarning)
                            .font(.caption)
                    }
                    
                    Spacer()
                }
                
                if let company = customer.companyName, !company.isEmpty, !customer.isCompany {
                    Text(company)
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                HStack {
                    if let email = customer.email, !email.isEmpty {
                        Text(email)
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    Spacer()
                    
                    Text("ID: \(customer.customerNumber)")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            
            // Customer metrics
            VStack(alignment: .trailing, spacing: 4) {
                Text(String(format: "$%.0f", customer.totalLifetimeValue))
                    .font(.headline)
                    .foregroundColor(.treeGreenLight)
                
                Text("\(customer.jobCount) jobs")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                
                if customer.accountBalance != 0 {
                    Text(String(format: "$%.2f", customer.accountBalance))
                        .font(.caption)
                        .foregroundColor(customer.accountBalance > 0 ? .statusError : .treeGreenLight)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Filter Button (Customer-specific version)
struct CustomerFilterButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let count: Int
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                
                Text(title)
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                
                Text("(\(count))")
                    .font(.caption2)
                    .opacity(0.7)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isSelected ? Color.treeGreenLight : Color.cardBackground)
            .foregroundColor(isSelected ? .black : .textPrimary)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.borderGray.opacity(isSelected ? 0 : 1), lineWidth: 1)
            )
        }
    }
}

#Preview {
    CustomerDashboardView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 