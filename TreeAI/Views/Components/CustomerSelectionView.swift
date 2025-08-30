import SwiftUI
import CoreData

struct CustomerSelectionView: View {
    @Environment(\.dismiss) private var dismiss
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Customer.displayName, ascending: true)],
        predicate: NSPredicate(format: "isActive == %@ AND isBlocked == %@", NSNumber(value: true), NSNumber(value: false))
    ) private var customers: FetchedResults<Customer>
    
    @State private var searchText = ""
    @Binding var selectedCustomer: Customer?
    
    var filteredCustomers: [Customer] {
        if searchText.isEmpty {
            return Array(customers)
        } else {
            let searchLower = searchText.lowercased()
            return customers.filter { customer in
                customer.displayName.lowercased().contains(searchLower) ||
                (customer.companyName?.lowercased().contains(searchLower) ?? false) ||
                (customer.email?.lowercased().contains(searchLower) ?? false) ||
                customer.customerNumber.lowercased().contains(searchLower)
            }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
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
                .padding()
                .background(Color.cardBackground)
                .cornerRadius(12)
                .padding()
                
                // Customer list
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(filteredCustomers, id: \.id) { customer in
                            CustomerSelectionRow(
                                customer: customer,
                                isSelected: selectedCustomer?.id == customer.id,
                                action: {
                                    selectedCustomer = customer
                                    dismiss()
                                }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                
                if filteredCustomers.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 48))
                            .foregroundColor(.textSecondary)
                        
                        Text(searchText.isEmpty ? "No customers found" : "No customers match your search")
                            .font(.headline)
                            .foregroundColor(.textSecondary)
                        
                        Text("Add customers from the Customer tab first")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    Spacer()
                }
            }
            .navigationTitle("Select Customer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.treeGreenLight)
                }
            }
        }
    }
}



#Preview {
    CustomerSelectionView(selectedCustomer: .constant(nil))
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 