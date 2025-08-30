import SwiftUI
import CoreData

struct JobSetupView: View {
    // @ObservedObject var timerManager: JobTimerManager // Disabled - using new FieldIntelligenceManager
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    // Form data
    @State private var clientName = ""
    @State private var clientPhone = ""
    @State private var propertyAddress = ""
    @State private var propertyNickname = ""
    @State private var selectedServiceType: ServiceType = .treeRemoval
    @State private var notes = ""
    @State private var isEmergency = false
    @State private var estimatedHours: Double = 4.0
    @State private var hourlyRate: Double = 150.0
    
    // UI state
    @State private var selectedClientIndex: Int? = nil
    @State private var showingClientPicker = false
    @State private var searchText = ""
    
    // Recent clients
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Customer.lastContactDate, ascending: false)],
        animation: .default
    ) private var recentCustomers: FetchedResults<Customer>
    
    var filteredCustomers: [Customer] {
        if searchText.isEmpty {
            return Array(recentCustomers.prefix(10))
        } else {
            return recentCustomers.filter { customer in
                customer.fullDisplayName.localizedCaseInsensitiveContains(searchText) ||
                customer.primaryPhone?.localizedCaseInsensitiveContains(searchText) == true
            }
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                // Client section
                clientSection
                
                // Property section
                propertySection
                
                // Service section
                serviceSection
                
                // Job details section
                jobDetailsSection
                
                // Notes section
                notesSection
            }
            .navigationTitle("New Job")
            .navigationBarItems(
                leading: cancelButton,
                trailing: startButton
            )
        }
    }
    
    // MARK: - Form Sections
    
    private var clientSection: some View {
        Section(header: Text("Client Information")) {
            // Quick client picker
            if !recentCustomers.isEmpty {
                Button(action: {
                    showingClientPicker = true
                }) {
                    HStack {
                        Image(systemName: "person.circle")
                            .foregroundColor(.treeGreenLight)
                        Text("Select Recent Client")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundColor(.gray)
                    }
                }
            }
            
            HStack {
                Image(systemName: "person.fill")
                    .foregroundColor(.treeGreenLight)
                    .frame(width: 20)
                TextField("Client Name", text: $clientName)
                    .textContentType(.name)
            }
            
            HStack {
                Image(systemName: "phone.fill")
                    .foregroundColor(.treeGreenLight)
                    .frame(width: 20)
                TextField("Phone Number", text: $clientPhone)
                    .textContentType(.telephoneNumber)
                    .keyboardType(.phonePad)
            }
        }
    }
    
    private var propertySection: some View {
        Section(header: Text("Property Information")) {
            HStack {
                Image(systemName: "house.fill")
                    .foregroundColor(.treeGreenLight)
                    .frame(width: 20)
                TextField("Property Address", text: $propertyAddress)
                    .textContentType(.fullStreetAddress)
            }
            
            HStack {
                Image(systemName: "mappin.circle.fill")
                    .foregroundColor(.treeGreenLight)
                    .frame(width: 20)
                TextField("Location Nickname (optional)", text: $propertyNickname)
                    .placeholder(when: propertyNickname.isEmpty) {
                        Text("e.g., Front yard, Back oak tree")
                            .foregroundColor(.gray)
                    }
            }
        }
    }
    
    private var serviceSection: some View {
        Section(header: Text("Service Type")) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 12) {
                ForEach(ServiceType.allCases, id: \.self) { serviceType in
                    ServiceSelectionButton(
                        serviceType: serviceType,
                        isSelected: selectedServiceType == serviceType
                    ) {
                        selectedServiceType = serviceType
                        // Set default rates based on service type
                        updateDefaultRates(for: serviceType)
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }
    
    private var jobDetailsSection: some View {
        Section(header: Text("Job Details")) {
            Toggle(isOn: $isEmergency) {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.statusError)
                        .frame(width: 20)
                    Text("Emergency Job")
                }
            }
            .compatibleOnChange(of: isEmergency) { emergency in
                if emergency {
                    hourlyRate = 200.0 // Emergency rate
                } else {
                    updateDefaultRates(for: selectedServiceType)
                }
            }
            
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "clock.fill")
                        .foregroundColor(.treeGreenLight)
                        .frame(width: 20)
                    Text("Estimated Duration")
                    Spacer()
                    Text(String(format: "%.1f hours", estimatedHours))
                        .foregroundColor(.textSecondary)
                }
                
                Slider(value: $estimatedHours, in: 0.5...12.0, step: 0.5)
                    .accentColor(.treeGreenLight)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "dollarsign.circle.fill")
                        .foregroundColor(.treeGreenLight)
                        .frame(width: 20)
                    Text("Hourly Rate")
                    Spacer()
                    Text(String(format: "$%.0f/hour", hourlyRate))
                        .foregroundColor(.textSecondary)
                }
                
                Slider(value: $hourlyRate, in: 50...300, step: 10)
                    .accentColor(.treeGreenLight)
            }
            
            // Estimated revenue
            HStack {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .foregroundColor(.treeGreenLight)
                    .frame(width: 20)
                Text("Estimated Revenue")
                Spacer()
                Text(String(format: "$%.0f", estimatedHours * hourlyRate))
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.treeGreenLight)
            }
        }
    }
    
    private var notesSection: some View {
        Section(header: Text("Notes (Optional)")) {
            CompatibleTextField(title: "Add any job notes...", text: $notes, axis: .vertical)
                .compatibleLineLimit(3...6)
        }
    }
    
    // MARK: - Navigation Buttons
    
    private var cancelButton: some View {
        Button("Cancel") {
            presentationMode.wrappedValue.dismiss()
        }
    }
    
    private var startButton: some View {
        Button("Start Timer") {
            startNewJob()
        }
        .compatibleFontWeight(.semibold)
        .disabled(!isFormValid)
    }
    
    // MARK: - Helper Methods
    
    private var isFormValid: Bool {
        !clientName.isEmpty && !propertyAddress.isEmpty
    }
    
    private func updateDefaultRates(for serviceType: ServiceType) {
        switch serviceType {
        case .treeRemoval:
            hourlyRate = isEmergency ? 250 : 180
            estimatedHours = 6.0
        case .treeTrimming:
            hourlyRate = isEmergency ? 200 : 150
            estimatedHours = 3.0
        case .stumpGrinding:
            hourlyRate = isEmergency ? 180 : 120
            estimatedHours = 2.0
        case .forestryMulching:
            hourlyRate = isEmergency ? 220 : 160
            estimatedHours = 8.0
        case .emergencyStormWork:
            hourlyRate = 250
            estimatedHours = 8.0
            isEmergency = true
        case .landClearing:
            hourlyRate = isEmergency ? 200 : 140
            estimatedHours = 10.0
        case .debrisHauling:
            hourlyRate = isEmergency ? 150 : 100
            estimatedHours = 2.0
        case .transportation:
            hourlyRate = isEmergency ? 120 : 80
            estimatedHours = 1.0
        case .consultation:
            hourlyRate = isEmergency ? 180 : 120
            estimatedHours = 1.5
        }
    }
    
    private func startNewJob() {
        // NOTE: This functionality has been moved to the new TreeTimeTrackerView
        // The new system requires project and employee selection first
        // This legacy view is maintained for compatibility but functionality is disabled
        
        presentationMode.wrappedValue.dismiss()
    }
    
    private func updateCustomerContact() {
        // Find existing customer and update contact date
        let customers = recentCustomers.filter { customer in
            customer.fullDisplayName.lowercased() == clientName.lowercased() ||
            customer.primaryPhone == clientPhone
        }
        
        if let customer = customers.first {
            customer.lastContactDate = Date()
            customer.recordContact()
        } else if !clientName.isEmpty {
            // Create new customer record
            createNewCustomer()
        }
        
        try? viewContext.save()
    }
    
    private func createNewCustomer() {
        let customer = Customer(context: viewContext)
        customer.displayName = clientName
        customer.primaryPhone = clientPhone
        customer.billingAddressLine1 = propertyAddress
        customer.lastContactDate = Date()
        customer.customerType = "Residential"
        customer.isActive = true
    }
    
    private func selectClient(_ customer: Customer) {
        clientName = customer.fullDisplayName
        clientPhone = customer.primaryPhone ?? ""
        propertyAddress = customer.billingAddressLine1 ?? ""
        showingClientPicker = false
    }
}

// MARK: - Service Selection Button

struct ServiceSelectionButton: View {
    let serviceType: ServiceType
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: serviceType.sfSymbol)
                    .font(.title2)
                    .foregroundColor(isSelected ? .white : .treeGreenLight)
                
                Text(serviceType.rawValue)
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                    .multilineTextAlignment(.center)
                    .foregroundColor(isSelected ? .white : .textPrimary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .background(isSelected ? Color.treeGreenLight : Color.cardHeaderBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(isSelected ? Color.treeGreenLight : Color.borderGray, lineWidth: isSelected ? 2 : 1))
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Client Picker Sheet

struct ClientPickerSheet: View {
    @Binding var isPresented: Bool
    let customers: [Customer]
    let onSelect: (Customer) -> Void
    @State private var searchText = ""
    
    var filteredCustomers: [Customer] {
        if searchText.isEmpty {
            return customers
        } else {
            return customers.filter { customer in
                customer.fullDisplayName.localizedCaseInsensitiveContains(searchText) ||
                customer.primaryPhone?.localizedCaseInsensitiveContains(searchText) == true
            }
        }
    }
    
    var body: some View {
        NavigationView {
            List {
                ForEach(filteredCustomers) { customer in
                    Button(action: {
                        onSelect(customer)
                    }) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(customer.fullDisplayName)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.textPrimary)
                            
                            if let phone = customer.primaryPhone {
                                Text(phone)
                                    .font(.caption)
                                    .foregroundColor(.textSecondary)
                            }
                            
                            if let address = customer.billingAddressLine1 {
                                Text(address)
                                    .font(.caption)
                                    .foregroundColor(.textSecondary)
                            }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search clients...")
            .navigationTitle("Select Client")
            .navigationBarItems(
                trailing: Button("Cancel") {
                    isPresented = false
                }
            )
        }
    }
}

// Note: placeholder extension already exists in CustomerWizardView.swift

// MARK: - Preview

struct JobSetupView_Previews: PreviewProvider {
    static var previews: some View {
        JobSetupView()
            .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
    }
} 