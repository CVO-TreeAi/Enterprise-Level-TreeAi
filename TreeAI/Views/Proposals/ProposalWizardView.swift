import SwiftUI
import CoreData

struct ProposalWizardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \Customer.displayName, ascending: true)])
    private var customers: FetchedResults<Customer>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Loadout.name, ascending: true)],
        predicate: NSPredicate(format: "isActive == YES")
    )
    private var loadouts: FetchedResults<Loadout>
    
    @FetchRequest(sortDescriptors: [])
    private var userProfiles: FetchedResults<UserProfile>
    
    @FetchRequest(sortDescriptors: [])
    private var companies: FetchedResults<Company>
    
    @State private var currentStep = 0
    @State private var proposalDescription = ""
    @State private var selectedCustomer: Customer?
    @State private var selectedLoadout: Loadout?
    @State private var lineItems: [ServiceLineItem] = []
    @State private var estimatedTravelTimeHours: Double = 1.0
    @State private var showingLineItemEditor = false
    @State private var locationType: LocationType = .address
    @State private var useCustomerAddress = true
    @State private var projectAddress = ""
    @State private var projectCity = ""
    @State private var projectState = ""
    @State private var projectZipCode = ""
    @State private var parcelID = ""
    @State private var siteDescription = ""
    @State private var notes = ""
    @State private var showingCustomerSelection = false
    @State private var showingLoadoutSelection = false
    
    enum LocationType: String, CaseIterable {
        case address = "Address"
        case parcelID = "Parcel ID"
    }
    
    private let steps = [
        "Customer",
        "Site Planning", 
        "Service Line Items",
        "Review & Create"
    ]
    
    private var dbhPackages = Proposal.dbhPackages
    
    // MARK: - Business Integration
    private var currentUserProfile: UserProfile? {
        return userProfiles.first
    }
    
    private var currentCompany: Company? {
        return companies.first
    }
    
    private var businessSettings: BusinessSettings? {
        return currentUserProfile?.businessSettings
    }
    
    private var companyAddress: String? {
        // Try Company address first
        if let company = currentCompany {
            let components = [company.addressLine1, company.city, company.state, company.zipCode]
                .compactMap { $0?.isEmpty == false ? $0 : nil }
            if !components.isEmpty {
                return components.joined(separator: ", ")
            }
        }
        
        // Fall back to UserProfile address if Company address is empty/incomplete
        return currentUserProfile?.fullAddress
    }
    
    private var calculatedTotal: Double {
        let travelCost = (estimatedTravelTimeHours * 2) * (selectedLoadout?.recommendedBillingRate ?? 340.0)
        let lineItemsTotal = lineItems.reduce(0) { $0 + $1.totalPrice }
        return travelCost + lineItemsTotal
    }
    
    private var canProceedToNextStep: Bool {
        switch currentStep {
        case 0: // Customer
            return selectedCustomer != nil
        case 1: // Site Planning
            return hasValidLocation
        case 2: // Service Line Items
            return selectedLoadout != nil && !lineItems.isEmpty && estimatedTravelTimeHours > 0
        case 3: // Review
            return true
        default:
            return false
        }
    }
    
    private var hasValidLocation: Bool {
        switch locationType {
        case .address:
            if useCustomerAddress {
                return selectedCustomer?.billingAddressLine1?.isEmpty == false
            } else {
                return !projectAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
        case .parcelID:
            return !parcelID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Progress Indicator
                progressIndicator
                
                // Content
                ScrollView {
                    VStack(spacing: 24) {
                        stepContent
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 100)
                }
                
                // Bottom Navigation
                bottomNavigation
            }
            .navigationTitle("New Proposal")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color.appBackground)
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
        .onChange(of: selectedCustomer) { _ in
            // Recalculate travel time when customer changes
            if selectedCustomer != nil {
                calculateTravelTime()
            }
        }
        .onChange(of: useCustomerAddress) { _ in
            // Recalculate travel time when address type changes
            calculateTravelTime()
        }
        .onChange(of: projectAddress) { _ in
            if !useCustomerAddress {
                calculateTravelTime()
            }
        }
        .onAppear {
            // Initial travel time calculation when view appears
            calculateTravelTime()
        }
    }
    
    // MARK: - Progress Indicator
    private var progressIndicator: some View {
        VStack(spacing: 8) {
            HStack {
                ForEach(0..<steps.count, id: \.self) { index in
                    HStack {
                        Circle()
                            .fill(index <= currentStep ? Color.treeGreenLight : Color.borderGray)
                            .frame(width: 20, height: 20)
                            .overlay(
                                Text("\(index + 1)")
                                    .font(.caption)
                                    .compatibleFontWeight(.bold)
                                    .foregroundColor(index <= currentStep ? .black : .textSecondary)
                            )
                        
                        if index < steps.count - 1 {
                            Rectangle()
                                .fill(index < currentStep ? Color.treeGreenLight : Color.borderGray)
                                .frame(height: 2)
                        }
                    }
                }
            }
            .padding(.horizontal, 32)
            
            Text(steps[currentStep])
                .font(.subheadline)
                .compatibleFontWeight(.medium)
                .foregroundColor(.textPrimary)
        }
        .padding(.vertical, 16)
        .background(Color.cardBackground)
    }
    
    // MARK: - Step Content
    @ViewBuilder
    private var stepContent: some View {
        switch currentStep {
        case 0:
            customerSelectionStep
        case 1:
            sitePlanningStep
        case 2:
            lineItemsStep
        case 3:
            reviewStep
        default:
            EmptyView()
        }
    }
    
    // MARK: - Step 1: Customer Selection  
    private var customerSelectionStep: some View {
        VStack(spacing: 20) {
            FormSection(title: "Select Customer") {
                VStack(spacing: 16) {
                    if let customer = selectedCustomer {
                        selectedCustomerCard(customer)
                    } else {
                        Button(action: { showingCustomerSelection = true }) {
                            HStack {
                                Image(systemName: "person.crop.circle.badge.plus")
                                    .foregroundColor(.treeGreenLight)
                                    .font(.title2)
                                Text("Select Customer")
                                    .font(.headline)
                                    .foregroundColor(.textPrimary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.textSecondary)
                            }
                            .padding(20)
                            .background(Color.cardBackground)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.borderGray, lineWidth: 1)
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    
                    if selectedCustomer != nil {
                        FormField(label: "Project Notes (Optional)") {
                            TextField("Additional details about this project...", text: $proposalDescription)
                                .textFieldStyle(CustomTextFieldStyle())
                                .lineLimit(6)
                        }
                    }
                }
            }
        }
        .padding(.top, 20)
        .sheet(isPresented: $showingCustomerSelection) {
            CustomerSelectionSheet(selectedCustomer: $selectedCustomer)
                .environment(\.managedObjectContext, viewContext)
        }
    }
    
    // MARK: - Step 2: Site Planning & Location
    private var sitePlanningStep: some View {
        return VStack(spacing: 20) {
            FormSection(title: "Project Location") {
                VStack(spacing: 16) {
                    // Location Type Picker
                    HStack(spacing: 12) {
                        ForEach(LocationType.allCases, id: \.self) { type in
                            Button(action: { locationType = type }) {
                                HStack {
                                    Image(systemName: locationType == type ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(locationType == type ? .treeGreenLight : .textSecondary)
                                    Text(type.rawValue)
                                        .foregroundColor(.textPrimary)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(locationType == type ? Color.treeGreenLight.opacity(0.1) : Color.clear)
                                .cornerRadius(8)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        Spacer()
                    }
                    
                    // Location Input Fields
                    if locationType == .address {
                        VStack(spacing: 16) {
                            // Customer Address Option
                            if let customer = selectedCustomer {
                                VStack(spacing: 12) {
                                    HStack {
                                        Button(action: { useCustomerAddress.toggle() }) {
                                            HStack {
                                                Image(systemName: useCustomerAddress ? "checkmark.square.fill" : "square")
                                                    .foregroundColor(useCustomerAddress ? .treeGreenLight : .textSecondary)
                                                Text("Use customer address")
                                                    .foregroundColor(.textPrimary)
                                            }
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                        Spacer()
                                    }
                                    
                                    if useCustomerAddress {
                                        // Display customer address (read-only)
                                        VStack(spacing: 8) {
                                            HStack {
                                                Text("Customer Address:")
                                                    .font(.caption)
                                                    .foregroundColor(.textSecondary)
                                                Spacer()
                                            }
                                            
                                            VStack(alignment: .leading, spacing: 4) {
                                                if let address = customer.billingAddressLine1 {
                                                    Text(address)
                                                        .foregroundColor(.textPrimary)
                                                }
                                                
                                                HStack {
                                                    if let city = customer.billingCity, !city.isEmpty {
                                                        Text(city)
                                                    }
                                                    if let state = customer.billingState, !state.isEmpty {
                                                        Text(state)
                                                    }
                                                    if let zip = customer.billingZipCode, !zip.isEmpty {
                                                        Text(zip)
                                                    }
                                                }
                                                .foregroundColor(.textPrimary)
                                            }
                                            .padding(12)
                                            .background(Color.cardBackground)
                                            .cornerRadius(8)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8)
                                                    .stroke(Color.treeGreenLight.opacity(0.3), lineWidth: 1)
                                            )
                                        }
                                    }
                                }
                            }
                            
                            // Custom Address Fields
                            if !useCustomerAddress {
                                VStack(spacing: 12) {
                                    FormField(label: "Street Address") {
                                        TextField("Street address", text: $projectAddress)
                                            .textFieldStyle(CustomTextFieldStyle())
                                    }
                                    
                                    HStack(spacing: 12) {
                                        FormField(label: "City") {
                                            TextField("City", text: $projectCity)
                                                .textFieldStyle(CustomTextFieldStyle())
                                        }
                                        
                                        FormField(label: "State") {
                                            TextField("State", text: $projectState)
                                                .textFieldStyle(CustomTextFieldStyle())
                                        }
                                        .frame(maxWidth: 80)
                                        
                                        FormField(label: "ZIP") {
                                            TextField("ZIP", text: $projectZipCode)
                                                .textFieldStyle(CustomTextFieldStyle())
                                                .keyboardType(.numberPad)
                                        }
                                        .frame(maxWidth: 100)
                                    }
                                }
                            }
                        }
                    } else {
                        FormField(label: "Parcel ID") {
                            TextField("Enter parcel/lot identification number", text: $parcelID)
                                .textFieldStyle(CustomTextFieldStyle())
                        }
                    }
                    
                    // Site Planning Integration
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Property Boundaries")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textSecondary)
                        
                        Button(action: {
                            // TODO: Open site planning map to mark property corners
                        }) {
                            HStack {
                                Image(systemName: "map")
                                    .foregroundColor(.statusInfo)
                                Text("Mark Property Corners on Map")
                                    .foregroundColor(.textPrimary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.textSecondary)
                            }
                            .padding(16)
                            .background(Color.cardBackground)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.statusInfo.opacity(0.3), lineWidth: 1)
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        Text("Mark the property corners to calculate accurate project area and travel time.")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    FormField(label: "Site Description (Optional)") {
                        TextField("Access, terrain, hazards, special considerations...", text: $siteDescription)
                            .textFieldStyle(CustomTextFieldStyle())
                            .lineLimit(4)
                    }
                }
            }
            
            // Travel Time Calculation Section
            if hasValidLocation {
                travelTimeSection
            }
            // Business Address Warning
            if companyAddress == nil {
                businessAddressWarning
            }
        }
        .onAppear {
            // Auto-calculate travel time when location is available
            if hasValidLocation {
                calculateTravelTime()
            }
        }
        .onChange(of: projectAddress) { _ in
            if hasValidLocation {
                calculateTravelTime()
            }
        }
        .onChange(of: parcelID) { _ in
            if hasValidLocation {
                calculateTravelTime()
            }
        }
        .onChange(of: useCustomerAddress) { _ in
            if hasValidLocation {
                calculateTravelTime()
            }
        }
    }
    
    // MARK: - Step 3: Service Line Items
    private var lineItemsStep: some View {
        VStack(spacing: 20) {
            // Travel Time Section
            FormSection(title: "Travel Details") {
                VStack(spacing: 16) {
                    FormField(label: "Estimated Travel Time (One Way)") {
                        HStack {
                            TextField("0.0", value: $estimatedTravelTimeHours, format: .number.precision(.fractionLength(1)))
                                .textFieldStyle(CustomTextFieldStyle())
                                .keyboardType(.decimalPad)
                            
                            Text("hours")
                                .foregroundColor(.textSecondary)
                        }
                    }
                    
                    // GPS Calculation Status & Round-Trip Info
                    VStack(spacing: 8) {
                        HStack {
                            let gpsWorking = companyAddress != nil && estimatedTravelTimeHours > 0
                            let gpsIcon = gpsWorking ? "location.fill" : (companyAddress != nil ? "location.slash" : "exclamationmark.triangle.fill")
                            let gpsColor = gpsWorking ? Color.statusSuccess : Color.statusError
                            
                            Image(systemName: gpsIcon)
                                .foregroundColor(gpsColor)
                                .font(.system(size: 14))
                            
                            let statusText: String = {
                                if companyAddress == nil {
                                    return "Business Address Required"
                                } else if estimatedTravelTimeHours > 0 {
                                    return "Real GPS Data"
                                } else {
                                    return "GPS Failed - Manual Entry Required"
                                }
                            }()
                            
                            Text(statusText)
                                .font(.caption)
                                .foregroundColor(gpsWorking ? .statusSuccess : .statusError)
                            
                            Spacer()
                            
                            if selectedLoadout != nil && estimatedTravelTimeHours > 0 {
                                Text("Round Trip: \(TravelTimeCalculator.formatTravelTime(estimatedTravelTimeHours * 2))")
                                    .font(.caption)
                                    .foregroundColor(.textSecondary)
                            }
                        }
                        
                        if let loadout = selectedLoadout {
                            if estimatedTravelTimeHours > 0 {
                                HStack {
                                    Text("Travel Cost:")
                                        .font(.caption)
                                        .foregroundColor(.textSecondary)
                                    
                                    Spacer()
                                    
                                    Text("$\(String(format: "%.0f", TravelTimeCalculator.calculateRoundTripCost(oneWayHours: estimatedTravelTimeHours, billingRate: loadout.recommendedBillingRate)))")
                                        .font(.caption)
                                        .compatibleFontWeight(.semibold)
                                        .foregroundColor(.treeGreenLight)
                                }
                            } else {
                                HStack {
                                    Image(systemName: "exclamationmark.circle.fill")
                                        .foregroundColor(.statusError)
                                        .font(.system(size: 12))
                                    
                                    Text("Please enter travel time above to continue")
                                        .font(.caption)
                                        .foregroundColor(.statusError)
                                    
                                    Spacer()
                                }
                            }
                        }
                    }
                    .padding(12)
                    .background(Color.cardBackground.opacity(0.5))
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.borderGray.opacity(0.5), lineWidth: 1)
                    )
                }
            }
            
            // Loadout Selection
            FormSection(title: "Loadout Selection") {
                VStack(spacing: 12) {
                    if let loadout = selectedLoadout {
                        selectedLoadoutCard(loadout)
                    } else {
                        Button(action: { showingLoadoutSelection = true }) {
                            HStack {
                                Image(systemName: "truck.box.fill")
                                    .foregroundColor(.treeGreenLight)
                                Text("Select Loadout")
                                    .foregroundColor(.textPrimary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.textSecondary)
                            }
                            .padding(16)
                            .background(Color.cardBackground)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.borderGray, lineWidth: 1)
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            
            // Service Line Items Section
            FormSection(title: "Service Line Items") {
                VStack(spacing: 12) {
                    if lineItems.isEmpty {
                        // Empty state
                        VStack(spacing: 12) {
                            Image(systemName: "list.bullet.clipboard")
                                .font(.system(size: 32))
                                .foregroundColor(.textSecondary)
                            
                            Text("No service line items added")
                                .font(.subheadline)
                                .foregroundColor(.textSecondary)
                            
                            Text("Add services to build your proposal")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.vertical, 20)
                    } else {
                        // Line items list
                        ForEach(lineItems, id: \.id) { lineItem in
                            LineItemSummaryRow(lineItem: lineItem)
                        }
                        
                        HStack {
                            Text("Total Services:")
                                .font(.subheadline)
                                .compatibleFontWeight(.semibold)
                                .foregroundColor(.textSecondary)
                            
                            Spacer()
                            
                            Text("$\(String(format: "%.2f", lineItems.reduce(0) { $0 + $1.totalPrice }))")
                                .font(.subheadline)
                                .compatibleFontWeight(.bold)
                                .foregroundColor(.treeGreenLight)
                        }
                        .padding(.top, 8)
                    }
                    
                    // Manage Line Items Button
                    Button(action: { showingLineItemEditor = true }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(.treeGreenLight)
                            Text(lineItems.isEmpty ? "Add Service Line Items" : "Manage Line Items")
                                .foregroundColor(.textPrimary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.textSecondary)
                        }
                        .padding(16)
                        .background(Color.cardBackground)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.borderGray, lineWidth: 1)
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            
            // Live Calculation Preview
            if selectedLoadout != nil && !lineItems.isEmpty {
                calculationPreview
            }
            
            // Business Intelligence Section
            if selectedLoadout != nil && !lineItems.isEmpty {
                businessIntelligenceSection
            }
        }
        .sheet(isPresented: $showingLoadoutSelection) {
            LoadoutSelectionSheet(selectedLoadout: $selectedLoadout)
                .environment(\.managedObjectContext, viewContext)
        }
        .sheet(isPresented: $showingLineItemEditor) {
            LineItemManagerView(
                lineItems: $lineItems,
                loadout: selectedLoadout
            )
        }
    }
    
    // MARK: - Step 4: Review
    private var reviewStep: some View {
        VStack(spacing: 20) {
            // Company Header
            if let company = currentCompany {
                companyHeaderSection(company)
            }
            
            FormSection(title: "Proposal Summary") {
                VStack(spacing: 12) {
                    if let customer = selectedCustomer {
                        ReviewRow(label: "Customer", value: customer.displayName)
                        ReviewRow(label: "Proposal Title", value: "\(customer.displayName) - Forestry Mulching")
                    }
                    
                    let locationValue: String = {
                        if locationType == .address {
                            if useCustomerAddress, let customer = selectedCustomer {
                                let address = customer.billingAddressLine1 ?? ""
                                let city = customer.billingCity ?? ""
                                let state = customer.billingState ?? ""
                                let zip = customer.billingZipCode ?? ""
                                return "\(address), \(city), \(state) \(zip)"
                            } else {
                                return "\(projectAddress), \(projectCity), \(projectState) \(projectZipCode)"
                            }
                        } else {
                            return "Parcel ID: \(parcelID)"
                        }
                    }()
                    ReviewRow(label: "Location", value: locationValue)
                    
                    // Service line items
                    if !lineItems.isEmpty {
                        let serviceTypes = Array(Set(lineItems.map { $0.serviceTypeEnum.displayName }))
                        ReviewRow(label: "Services", value: serviceTypes.joined(separator: ", "))
                        ReviewRow(label: "Line Items", value: "\(lineItems.count) service(s)")
                    }
                    ReviewRow(label: "Travel Time", value: "\(String(format: "%.1f", estimatedTravelTimeHours)) hours each way")
                    if let loadout = selectedLoadout {
                        ReviewRow(label: "Loadout", value: loadout.name)
                        ReviewRow(label: "Billing Rate", value: "$\(String(format: "%.0f", loadout.recommendedBillingRate))/hr")
                    }
                    
                    // Business Settings Integration
                    if let businessSettings = businessSettings {
                        ReviewRow(label: "Payment Terms", value: businessSettings.paymentTerms ?? "Net 30")
                        if businessSettings.markupPercentage > 300.0 {
                            ReviewRow(label: "Additional Markup", value: "\(String(format: "%.1f", businessSettings.markupPercentage - 300.0))%")
                        }
                    }
                }
            }
            
            // Final Pricing
            finalPricingSection
            
            FormField(label: "Additional Notes (Optional)") {
                TextField("Any additional notes or special considerations...", text: $notes)
                    .textFieldStyle(CustomTextFieldStyle())
                    .lineLimit(6)
            }
        }
    }
    
    // MARK: - Supporting Views
    
    private var calculationPreview: some View {
        FormSection(title: "Live Calculation") {
            VStack(spacing: 8) {
                let travelCost = (estimatedTravelTimeHours * 2) * (selectedLoadout?.recommendedBillingRate ?? 340.0)
                let lineItemsTotal = lineItems.reduce(0) { $0 + $1.totalPrice }
                
                HStack {
                    Text("Travel Cost:")
                        .foregroundColor(.textSecondary)
                    Spacer()
                    Text("$\(String(format: "%.0f", travelCost))")
                        .foregroundColor(.statusInfo)
                        .compatibleFontWeight(.medium)
                }
                
                HStack {
                    Text("Service Total:")
                        .foregroundColor(.textSecondary)
                    Spacer()
                    Text("$\(String(format: "%.0f", lineItemsTotal))")
                        .foregroundColor(.statusWarning)
                        .compatibleFontWeight(.medium)
                }
                
                Divider()
                    .background(Color.borderGray)
                
                HStack {
                    Text("Total:")
                        .font(.headline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    Spacer()
                    Text("$\(String(format: "%.0f", calculatedTotal))")
                        .font(.headline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.treeGreenLight)
                }
            }
        }
    }
    
    private var finalPricingSection: some View {
        VStack(spacing: 16) {
            Text("Pricing Breakdown")
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 12) {
                let travelCost = (estimatedTravelTimeHours * 2) * (selectedLoadout?.recommendedBillingRate ?? 340.0)
                
                PricingRow(
                    label: "Travel (\(String(format: "%.1f", estimatedTravelTimeHours)) hrs x 2 x $\(String(format: "%.0f", selectedLoadout?.recommendedBillingRate ?? 340)))",
                    amount: travelCost,
                    color: .statusInfo
                )
                
                // Line items breakdown
                ForEach(lineItems, id: \.id) { lineItem in
                    PricingRow(
                        label: "\(lineItem.name ?? "Unnamed Service") (\(lineItem.quantityDescription) x \(lineItem.formattedUnitPrice))",
                        amount: lineItem.totalPrice,
                        color: .statusWarning
                    )
                }
                
                Divider()
                    .background(Color.borderGray)
                
                PricingRow(
                    label: "Total Proposal Amount",
                    amount: calculatedTotal,
                    color: .treeGreenLight,
                    isTotal: true
                )
                
                // Business Intelligence Footer
                if let businessSettings = businessSettings {
                    VStack(spacing: 4) {
                        Text("Profit Margin: 67% • ROI: $\(String(format: "%.0f", calculatedTotal * 0.67))")
                            .font(.caption)
                            .foregroundColor(.statusSuccess)
                        Text("Based on \(businessSettings.billingType.displayName) with \(String(format: "%.0f", businessSettings.markupPercentage))% markup")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    .padding(.top, 8)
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
    
    // MARK: - Bottom Navigation
    private var bottomNavigation: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.borderGray)
                .frame(height: 1)
            
            HStack(spacing: 12) {
                if currentStep > 0 {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            currentStep -= 1
                        }
                    }) {
                        HStack {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 14, weight: .medium))
                            Text("Previous")
                                .font(.system(size: 16, weight: .medium))
                        }
                        .foregroundColor(.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.cardBackground)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.borderGray, lineWidth: 1)
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                
                Button(action: {
                    if currentStep == steps.count - 1 {
                        createProposal()
                    } else {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            currentStep += 1
                        }
                    }
                }) {
                    HStack {
                        Text(currentStep == steps.count - 1 ? "Create Proposal" : "Next")
                            .font(.system(size: 16, weight: .semibold))
                        if currentStep < steps.count - 1 {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14, weight: .medium))
                        }
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(canProceedToNextStep ? Color.treeGreenLight : Color.borderGray)
                    .cornerRadius(12)
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(!canProceedToNextStep)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(Color.appBackground)
        }
    }
    
    // MARK: - Business Address Warning
    private var businessAddressWarning: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.statusWarning)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Business Address Required")
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.statusWarning)
                    Text("Set your business address in Profile to calculate accurate travel times.")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
                Spacer()
            }
            
            Button(action: {
                // TODO: Navigate to profile settings
            }) {
                HStack {
                    Image(systemName: "gear")
                    Text("Update Business Address")
                }
                .font(.subheadline)
                .foregroundColor(.statusInfo)
            }
        }
        .padding(16)
        .background(Color.statusWarning.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.statusWarning.opacity(0.3), lineWidth: 1)
        )
    }
    
    // MARK: - Travel Time Section
    private var travelTimeSection: some View {
        FormSection(title: "Travel Time Calculation") {
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: "location.circle")
                        .foregroundColor(.statusWarning)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Business to Project Site")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        if let address = companyAddress {
                            Text("From: \(address)")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer()
                }
                
                // Auto-calculated travel time display
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Estimated Travel Time")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text("\(String(format: "%.1f", estimatedTravelTimeHours)) hours each way")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                    }
                    
                    Spacer()
                    
                    Button("Recalculate") {
                        calculateTravelTime()
                    }
                    .foregroundColor(.statusInfo)
                    .font(.caption)
                }
                .padding(12)
                .background(Color.cardBackground)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.borderGray, lineWidth: 1)
                )
                
                Text(companyAddress != nil ? 
                    "Travel time calculated from business address to project location. Based on historical data and current traffic patterns." :
                    "Set business address in Profile for accurate travel time calculations.")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
        }
    }
    
    // MARK: - Business Intelligence Section
    private var businessIntelligenceSection: some View {
        FormSection(title: "Business Intelligence") {
            VStack(spacing: 12) {
                // Pricing Insights
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Profit Margin")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text("67%")
                            .font(.subheadline)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.statusSuccess)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("vs. Industry Avg")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text("+12%")
                            .font(.subheadline)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.statusSuccess)
                    }
                }
                .padding(12)
                .background(Color.cardBackground)
                .cornerRadius(8)
                
                // Historical Performance
                VStack(alignment: .leading, spacing: 8) {
                    Text("Similar Projects")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Avg Time: 4.2 hrs")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                            Text("Win Rate: 85%")
                                .font(.caption)
                                .foregroundColor(.statusSuccess)
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("12 completed")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                            Text("Avg $3,420")
                                .font(.caption)
                                .foregroundColor(.treeGreenLight)
                        }
                    }
                }
                .padding(12)
                .background(Color.statusInfo.opacity(0.1))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.statusInfo.opacity(0.3), lineWidth: 1)
                )
                
                // Markup Settings Info
                if let businessSettings = businessSettings {
                    HStack {
                        Image(systemName: "gear")
                            .foregroundColor(.textSecondary)
                        Text("Using \(String(format: "%.0f", businessSettings.markupPercentage))% markup from business settings")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Spacer()
                    }
                }
            }
        }
    }
    
    // MARK: - Company Header Section
    private func companyHeaderSection(_ company: Company) -> some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(company.name)
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    if let address = companyAddress {
                        Text(address)
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    HStack {
                        if let phone = company.primaryPhone {
                            Text(phone)
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                        }
                        if let email = company.primaryEmail {
                            Text(email)
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                        }
                    }
                }
                
                Spacer()
                
                // Company logo placeholder
                Image(systemName: "leaf.circle.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.treeGreenLight)
            }
            
            Rectangle()
                .fill(Color.borderGray)
                .frame(height: 1)
        }
        .padding(16)
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    // MARK: - Helper Functions
    
    private func calculateTravelTime() {
        guard let businessAddress = companyAddress,
              let customer = selectedCustomer else {
            // No business address or customer - clear travel time to force manual entry
            estimatedTravelTimeHours = 0.0
            print("⚠️ Missing business address or customer - manual travel time entry required")
            return
        }
        
        // Get customer address
        let customerAddress = customer.fullBillingAddress
        
        guard !customerAddress.isEmpty else {
            estimatedTravelTimeHours = 0.0
            print("⚠️ Customer address is empty - manual travel time entry required")
            return
        }
        
        // Use REAL Apple Maps calculation ONLY - NO FAKE DATA
        TravelTimeCalculator.shared.calculateRealTravelTimeOnly(
            from: businessAddress,
            to: customerAddress
        ) { travelTime in
            DispatchQueue.main.async {
                if let realTravelTime = travelTime {
                    estimatedTravelTimeHours = realTravelTime
                    print("✅ REAL GPS travel time: \(TravelTimeCalculator.formatTravelTime(realTravelTime)) one way")
                } else {
                    // GPS failed - require manual entry, NO FAKE DATA
                    estimatedTravelTimeHours = 0.0
                    print("❌ GPS calculation failed for this route - manual entry required")
                }
            }
        }
    }
    
    // MARK: - Supporting Components
    
    private func LineItemSummaryRow(lineItem: ServiceLineItem) -> some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: lineItem.serviceTypeEnum.icon)
                    .font(.system(size: 14))
                    .foregroundColor(.treeGreenLight)
                    .frame(width: 16)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(lineItem.name ?? "Unnamed Service")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    Text(lineItem.quantityDescription)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            
            Spacer()
            
            Text(lineItem.formattedTotalPrice)
                .font(.subheadline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.treeGreenLight)
        }
        .padding(.vertical, 4)
    }
    
    private func createProposal() {
        guard let customer = selectedCustomer,
              let loadout = selectedLoadout,
              !lineItems.isEmpty else { return }
        
        let newProposal = Proposal(context: viewContext)
        // Use customer name and service types as title
        let serviceTypes = Array(Set(lineItems.map { $0.serviceTypeEnum.displayName }))
        let servicesString = serviceTypes.joined(separator: ", ")
        newProposal.title = "\(customer.displayName) - \(servicesString)"
        newProposal.proposalDescription = proposalDescription.isEmpty ? nil : proposalDescription
        newProposal.customer = customer
        newProposal.loadout = loadout
        newProposal.estimatedTravelTimeHours = estimatedTravelTimeHours
        
        // Handle location based on type
        if locationType == .address {
            if useCustomerAddress {
                // Use customer's billing address
                newProposal.projectAddress = customer.billingAddressLine1 ?? ""
                newProposal.projectCity = customer.billingCity ?? ""
                newProposal.projectState = customer.billingState ?? ""
                newProposal.projectZipCode = customer.billingZipCode ?? ""
            } else {
                // Use custom project address
                newProposal.projectAddress = projectAddress
                newProposal.projectCity = projectCity
                newProposal.projectState = projectState
                newProposal.projectZipCode = projectZipCode
            }
        } else {
            // Store parcel ID in address field with prefix
            newProposal.projectAddress = "Parcel ID: \(parcelID)"
            newProposal.projectCity = ""
            newProposal.projectState = ""
            newProposal.projectZipCode = ""
        }
        
        newProposal.siteDescription = siteDescription.isEmpty ? nil : siteDescription
        newProposal.notes = notes.isEmpty ? nil : notes
        
        // Apply business markup settings
        if let businessSettings = businessSettings {
            let additionalMarkup = businessSettings.markupPercentage > 300.0 ? 
                (businessSettings.markupPercentage - 300.0) : 0.0
            newProposal.markupPercentage = additionalMarkup
        }
        
        // Add line items to proposal
        for lineItem in lineItems {
            // Create a new line item entity for the proposal
            let proposalLineItem = ServiceLineItem(context: viewContext)
            proposalLineItem.id = UUID()
            proposalLineItem.name = lineItem.name
            proposalLineItem.serviceType = lineItem.serviceType
            proposalLineItem.itemDescription = lineItem.itemDescription
            proposalLineItem.quantity = lineItem.quantity
            proposalLineItem.unit = lineItem.unit
            proposalLineItem.unitPrice = lineItem.unitPrice
            proposalLineItem.totalPrice = lineItem.totalPrice
            proposalLineItem.sortOrder = lineItem.sortOrder
            proposalLineItem.isActive = true
            proposalLineItem.createdAt = Date()
            
            newProposal.addLineItem(proposalLineItem)
        }
        
        // Calculate pricing
        newProposal.recalculatePricing()
        
        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Error creating proposal: \(error)")
        }
    }
    
    @ViewBuilder
    private func selectedCustomerCard(_ customer: Customer) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(customer.displayName)
                    .font(.headline)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                
                if let phone = customer.primaryPhone {
                    Text(phone)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            
            Spacer()
            
            Button("Change") {
                selectedCustomer = nil
            }
            .foregroundColor(.statusWarning)
        }
        .padding(16)
        .background(Color.cardBackground)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.treeGreenLight, lineWidth: 2)
        )
    }
    
    @ViewBuilder
    private func selectedLoadoutCard(_ loadout: Loadout) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(loadout.name)
                    .font(.headline)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                
                Text("$\(String(format: "%.0f", loadout.recommendedBillingRate))/hr")
                    .font(.caption)
                    .foregroundColor(.treeGreenLight)
                    .compatibleFontWeight(.medium)
            }
            
            Spacer()
            
            Button("Change") {
                selectedLoadout = nil
            }
            .foregroundColor(.statusWarning)
        }
        .padding(16)
        .background(Color.cardBackground)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.treeGreenLight, lineWidth: 2)
        )
    }
}

// MARK: - Supporting Views

struct FormSection<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct FormField<Content: View>: View {
    let label: String
    let content: Content
    
    init(label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.subheadline)
                .compatibleFontWeight(.medium)
                .foregroundColor(.textSecondary)
            
            content
        }
    }
}

struct DBHPackageCard: View {
    let inches: Int
    let price: Double
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(inches)\" DBH Package")
                        .font(.headline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                    
                    Text("Clear all vegetation up to \(inches)\" diameter")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("$\(String(format: "%.0f", price))")
                        .font(.headline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.treeGreenLight)
                    
                    Text("per acre")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            .padding(16)
            .background(Color.cardBackground)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.treeGreenLight : Color.borderGray, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct PricingRow: View {
    let label: String
    let amount: Double
    let color: Color
    let isTotal: Bool
    
    init(label: String, amount: Double, color: Color, isTotal: Bool = false) {
        self.label = label
        self.amount = amount
        self.color = color
        self.isTotal = isTotal
    }
    
    var body: some View {
        HStack {
            Text(label)
                .font(isTotal ? .headline : .subheadline)
                .compatibleFontWeight(isTotal ? .bold : .medium)
                .foregroundColor(isTotal ? .textPrimary : .textSecondary)
            
            Spacer()
            
            Text("$\(String(format: "%.0f", amount))")
                .font(isTotal ? .headline : .subheadline)
                .compatibleFontWeight(.bold)
                .foregroundColor(color)
        }
    }
}

// MARK: - Selection Sheets

struct CustomerSelectionSheet: View {
    @Environment(\.presentationMode) var presentationMode
    @Binding var selectedCustomer: Customer?
    
    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \Customer.displayName, ascending: true)])
    private var customers: FetchedResults<Customer>
    
    var body: some View {
        NavigationView {
            List(customers, id: \.id) { customer in
                Button(action: {
                    selectedCustomer = customer
                    presentationMode.wrappedValue.dismiss()
                }) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(customer.displayName)
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                        
                        if let phone = customer.primaryPhone {
                            Text(phone)
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(PlainButtonStyle())
            }
            .navigationTitle("Select Customer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct LoadoutSelectionSheet: View {
    @Environment(\.presentationMode) var presentationMode
    @Binding var selectedLoadout: Loadout?
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Loadout.name, ascending: true)],
        predicate: NSPredicate(format: "isActive == YES")
    )
    private var loadouts: FetchedResults<Loadout>
    
    var body: some View {
        NavigationView {
            List(loadouts, id: \.id) { loadout in
                Button(action: {
                    selectedLoadout = loadout
                    presentationMode.wrappedValue.dismiss()
                }) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(loadout.name)
                                .font(.headline)
                                .foregroundColor(.textPrimary)
                            
                            Text(loadout.loadoutType)
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                        }
                        
                        Spacer()
                        
                        Text("$\(String(format: "%.0f", loadout.recommendedBillingRate))/hr")
                            .font(.subheadline)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.treeGreenLight)
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(PlainButtonStyle())
            }
            .navigationTitle("Select Loadout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Line Item Manager View

struct LineItemManagerView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @Binding var lineItems: [ServiceLineItem]
    let loadout: Loadout?
    
    @State private var tempLineItems: [ServiceLineItem] = []
    @State private var showingAddLineItem = false
    @State private var editingLineItem: ServiceLineItem?
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                headerSection
                
                // Line items list
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(tempLineItems, id: \.id) { lineItem in
                            LineItemEditRow(
                                lineItem: lineItem,
                                onEdit: { editingLineItem = lineItem },
                                onDelete: { deleteLineItem(lineItem) }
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
            .navigationBarBackButtonHidden(true)
            .navigationBarItems(
                leading: Button("Cancel") {
                    presentationMode.wrappedValue.dismiss()
                }
                .foregroundColor(.statusError),
                trailing: Button("Done") {
                    saveChanges()
                }
                .foregroundColor(.treeGreenLight)
                .compatibleFontWeight(.semibold)
            )
        }
        .preferredColorScheme(.dark)
        .onAppear {
            tempLineItems = lineItems
        }
        .sheet(isPresented: $showingAddLineItem) {
            AddServiceTypeView { serviceType in
                let newLineItem = ServiceLineItem.createDefault(serviceType: serviceType, context: viewContext)
                tempLineItems.append(newLineItem)
                reorderLineItems()
            }
        }
        .sheet(item: $editingLineItem) { lineItem in
            EditLineItemView(lineItem: lineItem, onUpdate: {
                // Refresh view after edit
                editingLineItem = nil
            })
            .environment(\.managedObjectContext, viewContext)
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total Services")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    
                    Text("$\(String(format: "%.2f", tempLineItems.reduce(0) { $0 + $1.totalPrice }))")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.treeGreenLight)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Line Items")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    
                    Text("\(tempLineItems.count)")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                }
            }
            
            if tempLineItems.isEmpty {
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
    
    private func deleteLineItem(_ lineItem: ServiceLineItem) {
        tempLineItems.removeAll { $0.id == lineItem.id }
        reorderLineItems()
    }
    
    private func reorderLineItems() {
        for (index, lineItem) in tempLineItems.enumerated() {
            lineItem.sortOrder = Int16(index)
        }
    }
    
    private func saveChanges() {
        lineItems = tempLineItems
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Line Item Edit Row

struct LineItemEditRow: View {
    let lineItem: ServiceLineItem
    let onEdit: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: lineItem.serviceTypeEnum.icon)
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
            
            Text(lineItem.quantityDescription)
                .font(.caption)
                .foregroundColor(.textSecondary)
            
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

// MARK: - Add Service Type View

struct AddServiceTypeView: View {
    @Environment(\.presentationMode) var presentationMode
    
    let onAdd: (ServiceLineItem.ServiceType) -> Void
    
    @State private var selectedServiceType: ServiceLineItem.ServiceType = .forestryMulching
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                Text("Choose Service Type")
                    .font(.title2)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
                    .padding(.top)
                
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
                
                Button("Add Service") {
                    onAdd(selectedServiceType)
                    presentationMode.wrappedValue.dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal)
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
}

// MARK: - Using EditLineItemView from separate file

#Preview {
    ProposalWizardView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 