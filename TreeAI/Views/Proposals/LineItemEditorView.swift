import SwiftUI
import CoreData

struct LineItemEditorView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    let proposal: Proposal
    @State private var lineItems: [ServiceLineItem] = []
    @State private var showingAddLineItem = false
    @State private var editingLineItem: ServiceLineItem?
    @State private var showingDeleteAlert = false
    @State private var lineItemToDelete: ServiceLineItem?
    
    var totalAmount: Double {
        lineItems.reduce(0) { $0 + $1.totalPrice }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header with total
                headerSection
                
                // Line items list
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(lineItems, id: \.id) { lineItem in
                            LineItemRow(
                                lineItem: lineItem,
                                onEdit: { editingLineItem = lineItem },
                                onDelete: { 
                                    lineItemToDelete = lineItem
                                    showingDeleteAlert = true
                                }
                            )
                        }
                        
                        // Add Line Item Button
                        addLineItemButton
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 100)
                }
            }
            .navigationTitle("Service Line Items")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color.appBackground)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        saveChanges()
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.treeGreenLight)
                    .compatibleFontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            loadLineItems()
        }
        .sheet(isPresented: $showingAddLineItem) {
            AddLineItemView(proposal: proposal) { newLineItem in
                lineItems.append(newLineItem)
                reorderLineItems()
            }
        }
        .sheet(item: $editingLineItem) { lineItem in
            EditLineItemView(lineItem: lineItem) {
                loadLineItems() // Refresh after edit
            }
        }
        .alert("Delete Line Item", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                if let lineItem = lineItemToDelete {
                    deleteLineItem(lineItem)
                }
            }
        } message: {
            Text("Are you sure you want to delete this line item? This action cannot be undone.")
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total Services")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    
                    Text("$\(String(format: "%.2f", totalAmount))")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.treeGreenLight)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Line Items")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    
                    Text("\(lineItems.count)")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                }
            }
            
            if lineItems.isEmpty {
                Text("Add service line items to build your proposal")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(20)
        .background(Color.cardBackground)
        .overlay(
            Rectangle()
                .frame(height: 1)
                .foregroundColor(.borderGray),
            alignment: .bottom
        )
    }
    
    // MARK: - Add Line Item Button
    private var addLineItemButton: some View {
        Button(action: { showingAddLineItem = true }) {
            HStack {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.treeGreenLight)
                
                Text("Add Service Line Item")
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
            .padding(16)
            .background(Color.cardBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.borderGray, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - Helper Methods
    
    private func loadLineItems() {
        lineItems = proposal.lineItemsArray
    }
    
    private func reorderLineItems() {
        for (index, lineItem) in lineItems.enumerated() {
            lineItem.sortOrder = Int16(index)
        }
        saveChanges()
    }
    
    private func deleteLineItem(_ lineItem: ServiceLineItem) {
        proposal.removeLineItem(lineItem)
        viewContext.delete(lineItem)
        lineItems.removeAll { $0.id == lineItem.id }
        reorderLineItems()
        saveChanges()
    }
    
    private func saveChanges() {
        do {
            proposal.recalculatePricing()
            try viewContext.save()
        } catch {
            print("Error saving line item changes: \(error)")
        }
    }
}

// MARK: - Line Item Row Component

struct LineItemRow: View {
    let lineItem: ServiceLineItem
    let onEdit: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: lineItem.serviceTypeEnum.icon)
                        .font(.system(size: 16))
                        .foregroundColor(.treeGreenLight)
                        .frame(width: 20)
                    
                    Text(lineItem.name ?? "Unnamed Service")
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                }
                
                Spacer()
                
                Text(lineItem.formattedTotalPrice)
                    .font(.subheadline)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.treeGreenLight)
            }
            
            // Details
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Quantity:")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                    Text(lineItem.quantityDescription)
                        .font(.caption)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    Spacer()
                    
                    Text("Unit Price:")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                    Text(lineItem.formattedUnitPrice)
                        .font(.caption)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                }
                
                if let description = lineItem.itemDescription, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .lineLimit(2)
                }
            }
            
            // Actions
            HStack(spacing: 12) {
                Button("Edit") { onEdit() }
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.statusInfo)
                
                Spacer()
                
                Button("Delete") { onDelete() }
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.statusError)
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

// MARK: - Add Line Item View

struct AddLineItemView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    let proposal: Proposal
    let onAdd: (ServiceLineItem) -> Void
    
    @State private var selectedServiceType: ServiceLineItem.ServiceType = .forestryMulching
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Text("Add Service Line Item")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Text("Choose a service to add to your proposal")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top)
                
                // Service Type Grid
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                    ForEach(ServiceLineItem.ServiceType.allCases, id: \.self) { serviceType in
                        ServiceTypeCard(
                            serviceType: serviceType,
                            isSelected: selectedServiceType == serviceType,
                            onTap: { selectedServiceType = serviceType }
                        )
                    }
                }
                .padding(.horizontal)
                
                Spacer()
                
                // Continue Button
                Button("Continue") {
                    createLineItem()
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal)
                .disabled(false) // Always enabled since we have a default selection
            }
            .background(Color.appBackground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.statusError)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
    
    private func createLineItem() {
        let lineItem = ServiceLineItem.createDefault(serviceType: selectedServiceType, context: viewContext)
        proposal.addLineItem(lineItem)
        
        do {
            try viewContext.save()
            onAdd(lineItem)
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Error creating line item: \(error)")
        }
    }
}

// MARK: - Service Type Card

struct ServiceTypeCard: View {
    let serviceType: ServiceLineItem.ServiceType
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 12) {
                // Icon
                Image(systemName: serviceType.icon)
                    .font(.system(size: 28))
                    .foregroundColor(isSelected ? .treeGreenLight : .textSecondary)
                
                // Name
                Text(serviceType.displayName)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(isSelected ? Color.treeGreenLight.opacity(0.1) : Color.cardBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.treeGreenLight : Color.borderGray, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let sampleProposal = Proposal(context: context)
    sampleProposal.title = "Sample Proposal"
    
    return LineItemEditorView(proposal: sampleProposal)
        .environment(\.managedObjectContext, context)
} 