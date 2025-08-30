import SwiftUI
import CoreData

struct CustomerWizardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    // Optional customer for editing (nil for creating new)
    let customer: Customer?
    
    // MARK: - Form State
    @State private var currentStep = 0
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var alertTitle = ""
    
    // MARK: - Basic Information
    @State private var customerNumber = ""
    @State private var displayName = ""
    @State private var isCompany = false
    @State private var companyName = ""
    @State private var firstName = ""
    @State private var middleName = ""
    @State private var lastName = ""
    
    // MARK: - Contact Information
    @State private var primaryPhone = ""
    @State private var alternatePhone = ""
    @State private var mobile = ""
    @State private var email = ""
    @State private var website = ""
    
    // MARK: - Billing Address
    @State private var billingAddressLine1 = ""
    @State private var billingAddressLine2 = ""
    @State private var billingCity = ""
    @State private var billingState = ""
    @State private var billingZipCode = ""
    @State private var billingCountry = "United States"
    
    // MARK: - Shipping Address
    @State private var shipToSameAsBilling = true
    @State private var shippingAddressLine1 = ""
    @State private var shippingAddressLine2 = ""
    @State private var shippingCity = ""
    @State private var shippingState = ""
    @State private var shippingZipCode = ""
    @State private var shippingCountry = "United States"
    
    // MARK: - Financial Information
    @State private var customerType = "Residential"
    @State private var paymentTerms = "Net 30"
    @State private var taxable = true
    @State private var taxItemId = ""
    @State private var openBalance: Double = 0
    @State private var openBalanceDate = Date()
    
    // MARK: - Business Information
    @State private var businessType = "Residential"
    @State private var preferredServiceDay = ""
    @State private var serviceArea = ""
    @State private var propertyType = ""
    @State private var emergencyContact = false
    @State private var leadSource = ""
    @State private var salesRepId = ""
    
    // MARK: - Status and Settings
    @State private var isActive = true
    @State private var isBlocked = false
    @State private var blockReason = ""
    @State private var priceLevel = "Standard"
    
    // MARK: - Notes
    @State private var notes = ""
    @State private var customerMessage = ""
    
    private var isEditing: Bool {
        customer != nil
    }
    
    private var title_: String {
        isEditing ? "Edit Customer" : "Add Customer"
    }
    
    private let steps = [
        "Basic Info",
        "Contact",
        "Address",
        "Financial",
        "Business",
        "Settings"
    ]
    
    private let customerTypes = ["Residential", "Commercial", "Municipal", "Government"]
    private let paymentTermsOptions = ["Due on Receipt", "Net 10", "Net 15", "Net 30", "Net 60", "COD"]
    private let businessTypes = ["Residential", "Commercial", "Municipal", "Emergency Services"]
    private let serviceDays = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday", "Weekdays", "Weekends", "Any Day"]
    private let propertyTypes = ["Single Family", "Multi-Family", "Apartment Complex", "Office Building", "Retail Center", "Industrial", "Municipal", "Other"]
    private let priceLevels = ["Standard", "Preferred", "Premium", "Commercial", "Government"]
    
    init(customer: Customer? = nil) {
        self.customer = customer
        
        if let customer = customer {
            _customerNumber = State(initialValue: customer.customerNumber)
            _displayName = State(initialValue: customer.displayName)
            _isCompany = State(initialValue: customer.isCompany)
            _companyName = State(initialValue: customer.companyName ?? "")
            _firstName = State(initialValue: customer.firstName ?? "")
            _middleName = State(initialValue: customer.middleName ?? "")
            _lastName = State(initialValue: customer.lastName ?? "")
            
            _primaryPhone = State(initialValue: customer.primaryPhone ?? "")
            _alternatePhone = State(initialValue: customer.alternatePhone ?? "")
            _mobile = State(initialValue: customer.mobile ?? "")
            _email = State(initialValue: customer.email ?? "")
            _website = State(initialValue: customer.website ?? "")
            
            _billingAddressLine1 = State(initialValue: customer.billingAddressLine1 ?? "")
            _billingAddressLine2 = State(initialValue: customer.billingAddressLine2 ?? "")
            _billingCity = State(initialValue: customer.billingCity ?? "")
            _billingState = State(initialValue: customer.billingState ?? "")
            _billingZipCode = State(initialValue: customer.billingZipCode ?? "")
            _billingCountry = State(initialValue: customer.billingCountry ?? "United States")
            
            _shipToSameAsBilling = State(initialValue: customer.shipToSameAsBilling)
            _shippingAddressLine1 = State(initialValue: customer.shippingAddressLine1 ?? "")
            _shippingAddressLine2 = State(initialValue: customer.shippingAddressLine2 ?? "")
            _shippingCity = State(initialValue: customer.shippingCity ?? "")
            _shippingState = State(initialValue: customer.shippingState ?? "")
            _shippingZipCode = State(initialValue: customer.shippingZipCode ?? "")
            _shippingCountry = State(initialValue: customer.shippingCountry ?? "United States")
            
            _customerType = State(initialValue: customer.customerType ?? "Residential")
            _paymentTerms = State(initialValue: customer.paymentTerms ?? "Net 30")
            _taxable = State(initialValue: customer.taxable)
            _taxItemId = State(initialValue: customer.taxItemId ?? "")
            _openBalance = State(initialValue: customer.openBalance)
            _openBalanceDate = State(initialValue: customer.openBalanceDate ?? Date())
            
            _businessType = State(initialValue: customer.businessType ?? "Residential")
            _preferredServiceDay = State(initialValue: customer.preferredServiceDay ?? "")
            _serviceArea = State(initialValue: customer.serviceArea ?? "")
            _propertyType = State(initialValue: customer.propertyType ?? "")
            _emergencyContact = State(initialValue: customer.emergencyContact)
            _leadSource = State(initialValue: customer.leadSource ?? "")
            _salesRepId = State(initialValue: customer.salesRepId ?? "")
            
            _isActive = State(initialValue: customer.isActive)
            _isBlocked = State(initialValue: customer.isBlocked)
            _blockReason = State(initialValue: customer.blockReason ?? "")
            _priceLevel = State(initialValue: customer.priceLevel ?? "Standard")
            
            _notes = State(initialValue: customer.notes ?? "")
            _customerMessage = State(initialValue: customer.customerMessage ?? "")
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Progress indicator
                CustomerSetupProgressStepper(currentStep: currentStep, steps: steps)
                    .padding(.vertical, 20)
                
                Divider()
                
                // Step content
                ScrollView {
                    VStack(spacing: 24) {
                        switch currentStep {
                        case 0:
                            BasicInfoStep()
                        case 1:
                            ContactStep()
                        case 2:
                            AddressStep()
                        case 3:
                            FinancialStep()
                        case 4:
                            BusinessStep()
                        case 5:
                            SettingsStep()
                        default:
                            EmptyView()
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
                
                Divider()
                
                // Navigation buttons
                HStack(spacing: 16) {
                    if currentStep > 0 {
                        Button(action: previousStep) {
                            HStack(spacing: 8) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 14, weight: .medium))
                                Text("Previous")
                                    .font(.system(size: 16, weight: .medium))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                    
                    if currentStep < steps.count - 1 {
                        Button(action: nextStep) {
                            HStack(spacing: 8) {
                                Text("Next")
                                    .font(.system(size: 16, weight: .medium))
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .medium))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(!canProceed)
                    } else {
                        Button(action: saveCustomer) {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 14, weight: .medium))
                                Text("Save Customer")
                                    .font(.system(size: 16, weight: .medium))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(!isFormValid)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background(Color.appBackground)
            .navigationTitle(title_)
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.treeGreenLight)
                }
            }
            .alert(alertTitle, isPresented: $showingAlert) {
                Button("OK") {}
            } message: {
                Text(alertMessage)
            }
            .onAppear {
                // Customer number will be generated automatically by Core Data
            }
        }
    }
    
    // MARK: - Step Views
    
    @ViewBuilder
    private func BasicInfoStep() -> some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Basic Information")
                .font(.title2)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(alignment: .leading, spacing: 16) {
                // Customer Type Toggle
                VStack(alignment: .leading, spacing: 8) {
                    Text("Customer Type")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    Toggle("Company/Business", isOn: $isCompany)
                        .toggleStyle(SwitchToggleStyle(tint: .treeGreenLight))
                }
                
                Divider()
                
                // Customer Number (Read-only for editing)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Customer Number")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    TextField("Customer Number", text: $customerNumber)
                        .textFieldStyle(CustomTextFieldStyle())
                        .disabled(isEditing)
                }
                
                if isCompany {
                    // Company Information
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Company Name *")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        TextField("Enter company name", text: $companyName)
                            .textFieldStyle(CustomTextFieldStyle())
                            }
                } else {
                    // Individual Information
                    VStack(spacing: 16) {
                        // First Name
                        VStack(alignment: .leading, spacing: 8) {
                            Text("First Name *")
                                .font(.subheadline)
                                .foregroundColor(.textSecondary)
                            TextField("First name", text: $firstName)
                                .textFieldStyle(CustomTextFieldStyle())
                        }
                        
                        HStack(spacing: 16) {
                            // Middle Name
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Middle Name")
                                    .font(.subheadline)
                                    .foregroundColor(.textSecondary)
                                TextField("Middle name", text: $middleName)
                                    .textFieldStyle(CustomTextFieldStyle())
                            }
                            
                            // Last Name
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Last Name *")
                                    .font(.subheadline)
                                    .foregroundColor(.textSecondary)
                                TextField("Last name", text: $lastName)
                                    .textFieldStyle(CustomTextFieldStyle())
                                }
                            }
                        

                    }
                }
                
                // Display Name
                VStack(alignment: .leading, spacing: 8) {
                    Text("Display Name")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    TextField("Display name (optional)", text: $displayName)
                        .textFieldStyle(CustomTextFieldStyle())
                        .placeholder(when: displayName.isEmpty) {
                            Text(computedDisplayName)
                                .foregroundColor(.textSecondary.opacity(0.6))
                        }
                }
            }
        }
    }
    
    @ViewBuilder
    private func ContactStep() -> some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Contact Information")
                .font(.title2)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(alignment: .leading, spacing: 16) {
                // Phone Numbers
                VStack(alignment: .leading, spacing: 8) {
                    Text("Primary Phone")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    TextField("(555) 123-4567", text: $primaryPhone)
                        .textFieldStyle(CustomTextFieldStyle())
                        .keyboardType(.phonePad)
                }
                
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Alternate Phone")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        TextField("(555) 123-4567", text: $alternatePhone)
                            .textFieldStyle(CustomTextFieldStyle())
                            .keyboardType(.phonePad)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Mobile")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        TextField("(555) 123-4567", text: $mobile)
                            .textFieldStyle(CustomTextFieldStyle())
                            .keyboardType(.phonePad)
                    }
                }
                
                Divider()
                
                // Email and Website
                VStack(alignment: .leading, spacing: 8) {
                    Text("Email")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    TextField("email@example.com", text: $email)
                        .textFieldStyle(CustomTextFieldStyle())
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Website")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    TextField("www.example.com", text: $website)
                        .textFieldStyle(CustomTextFieldStyle())
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                }
            }
        }
    }
    
    @ViewBuilder
    private func AddressStep() -> some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Address Information")
                .font(.title2)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(alignment: .leading, spacing: 16) {
                // Billing Address
                Text("Billing Address")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Street Address")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    TextField("123 Main Street", text: $billingAddressLine1)
                        .textFieldStyle(CustomTextFieldStyle())
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Address Line 2")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    TextField("Apt, Suite, Unit, etc. (optional)", text: $billingAddressLine2)
                        .textFieldStyle(CustomTextFieldStyle())
                }
                
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("City")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                    TextField("City", text: $billingCity)
                            .textFieldStyle(CustomTextFieldStyle())
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("State")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                    TextField("State", text: $billingState)
                            .textFieldStyle(CustomTextFieldStyle())
                    }
                    .frame(width: 100)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("ZIP Code")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        TextField("12345", text: $billingZipCode)
                            .textFieldStyle(CustomTextFieldStyle())
                            .keyboardType(.numberPad)
                    }
                    .frame(width: 100)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Country")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    TextField("Country", text: $billingCountry)
                        .textFieldStyle(CustomTextFieldStyle())
                }
                
                Divider()
                
                // Shipping Address
                VStack(alignment: .leading, spacing: 8) {
                    Text("Shipping Address")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    Toggle("Same as billing address", isOn: $shipToSameAsBilling)
                        .toggleStyle(SwitchToggleStyle(tint: .treeGreenLight))
                }
                
                if !shipToSameAsBilling {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Street Address")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        TextField("123 Main Street", text: $shippingAddressLine1)
                            .textFieldStyle(CustomTextFieldStyle())
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Address Line 2")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        TextField("Apt, Suite, Unit, etc. (optional)", text: $shippingAddressLine2)
                            .textFieldStyle(CustomTextFieldStyle())
                    }
                    
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("City")
                                .font(.subheadline)
                                .foregroundColor(.textSecondary)
                            TextField("City", text: $shippingCity)
                                .textFieldStyle(CustomTextFieldStyle())
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("State")
                                .font(.subheadline)
                                .foregroundColor(.textSecondary)
                            TextField("State", text: $shippingState)
                                .textFieldStyle(CustomTextFieldStyle())
                        }
                        .frame(width: 100)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("ZIP Code")
                                .font(.subheadline)
                                .foregroundColor(.textSecondary)
                            TextField("12345", text: $shippingZipCode)
                                .textFieldStyle(CustomTextFieldStyle())
                        .keyboardType(.numberPad)
                }
                        .frame(width: 100)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Country")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        TextField("Country", text: $shippingCountry)
                            .textFieldStyle(CustomTextFieldStyle())
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    private func FinancialStep() -> some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Financial Information")
                .font(.title2)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(alignment: .leading, spacing: 16) {
                // Customer Type
                VStack(alignment: .leading, spacing: 8) {
                    Text("Customer Type")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    Menu {
                        ForEach(customerTypes, id: \.self) { type in
                            Button(type) {
                                customerType = type
                            }
                        }
                    } label: {
                        HStack {
                            Text(customerType)
                                .font(.system(size: 16))
                                .foregroundColor(.primary)
                            Spacer()
                            Image(systemName: "chevron.down")
                                .foregroundColor(.secondary)
                        }
                        .padding(12)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                        )
                    }
                }
                
                // Payment Terms
                VStack(alignment: .leading, spacing: 8) {
                    Text("Payment Terms")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    Menu {
                        ForEach(paymentTermsOptions, id: \.self) { terms in
                            Button(terms) {
                                paymentTerms = terms
                            }
                        }
                    } label: {
                        HStack {
                            Text(paymentTerms)
                                .font(.system(size: 16))
                                .foregroundColor(.primary)
                            Spacer()
                            Image(systemName: "chevron.down")
                                .foregroundColor(.secondary)
                        }
                        .padding(12)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                        )
                    }
                }
                
                // Tax Information
                
                VStack(alignment: .leading, spacing: 8) {
                    Toggle("Taxable Customer", isOn: $taxable)
                        .toggleStyle(SwitchToggleStyle(tint: .treeGreenLight))
                    
                    if taxable {
                        Text("Tax Item ID")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        TextField("Tax item identifier (optional)", text: $taxItemId)
                            .textFieldStyle(CustomTextFieldStyle())
                    }
                }
                
                Divider()
                
                // Opening Balance
                Text("Opening Balance")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Amount")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        TextField("0.00", value: $openBalance, format: .currency(code: "USD"))
                            .textFieldStyle(CustomTextFieldStyle())
                            .keyboardType(.decimalPad)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("As of Date")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        DatePicker("", selection: $openBalanceDate, displayedComponents: .date)
                            .labelsHidden()
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    private func BusinessStep() -> some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Business Information")
                .font(.title2)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(alignment: .leading, spacing: 16) {
                // Business Type and Service Information
                VStack(alignment: .leading, spacing: 8) {
                    Text("Business Type")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    Menu {
                        ForEach(businessTypes, id: \.self) { type in
                            Button(type) {
                                businessType = type
                            }
                        }
                    } label: {
                        HStack {
                            Text(businessType.isEmpty ? "Select" : businessType)
                                .font(.system(size: 16))
                                .foregroundColor(businessType.isEmpty ? .secondary : .primary)
                            Spacer()
                            Image(systemName: "chevron.down")
                                .foregroundColor(.secondary)
                        }
                        .padding(12)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                        )
                    }
                }
                
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Property Type")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        Menu {
                            ForEach(propertyTypes, id: \.self) { type in
                                Button(type) {
                                    propertyType = type
                                }
                            }
                        } label: {
                            HStack {
                                Text(propertyType.isEmpty ? "Select" : propertyType)
                                    .font(.system(size: 16))
                                    .foregroundColor(propertyType.isEmpty ? .secondary : .primary)
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .foregroundColor(.secondary)
                            }
                            .padding(12)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Preferred Service Day")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        Menu {
                            ForEach(serviceDays, id: \.self) { day in
                                Button(day) {
                                    preferredServiceDay = day
                                }
                            }
                        } label: {
                            HStack {
                                Text(preferredServiceDay.isEmpty ? "Select" : preferredServiceDay)
                                    .font(.system(size: 16))
                                    .foregroundColor(preferredServiceDay.isEmpty ? .secondary : .primary)
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .foregroundColor(.secondary)
                            }
                            .padding(12)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                        }
                    }
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Service Area")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    TextField("Geographic service area", text: $serviceArea)
                        .textFieldStyle(CustomTextFieldStyle())
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Toggle("Emergency Contact Available", isOn: $emergencyContact)
                        .toggleStyle(SwitchToggleStyle(tint: .treeGreenLight))
                }
                
                Divider()
                
                // Lead and Sales Information
                Text("Lead & Sales Information")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Lead Source")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    TextField("How did you find us?", text: $leadSource)
                        .textFieldStyle(CustomTextFieldStyle())
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Sales Representative ID")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    TextField("Assigned sales rep (optional)", text: $salesRepId)
                        .textFieldStyle(CustomTextFieldStyle())
                }
            }
        }
    }
    
    @ViewBuilder
    private func SettingsStep() -> some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Settings & Notes")
                .font(.title2)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(alignment: .leading, spacing: 16) {
                // Status Settings
                Text("Status Settings")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                VStack(alignment: .leading, spacing: 8) {
                    Toggle("Active Customer", isOn: $isActive)
                        .toggleStyle(SwitchToggleStyle(tint: .treeGreenLight))
                    
                    Toggle("Blocked Customer", isOn: $isBlocked)
                        .toggleStyle(SwitchToggleStyle(tint: .red))
                    
                    if isBlocked {
                        Text("Block Reason")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        TextField("Reason for blocking customer", text: $blockReason)
                            .textFieldStyle(CustomTextFieldStyle())
                    }
                }
                
                // Price Level
                VStack(alignment: .leading, spacing: 8) {
                    Text("Price Level")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    Menu {
                        ForEach(priceLevels, id: \.self) { level in
                            Button(level) {
                                priceLevel = level
                            }
                        }
                    } label: {
                        HStack {
                            Text(priceLevel)
                                .font(.system(size: 16))
                                .foregroundColor(.primary)
                            Spacer()
                            Image(systemName: "chevron.down")
                                .foregroundColor(.secondary)
                        }
                        .padding(12)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                        )
                    }
    }
    
                Divider()
                
                // Notes
                Text("Notes & Messages")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Internal Notes")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    CompatibleTextField(title: "Internal notes about customer...", text: $notes, axis: .vertical)
                        .textFieldStyle(CustomTextFieldStyle())
                        .compatibleLineLimit(3...6)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Customer Message")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    CompatibleTextField(title: "Message to appear on invoices...", text: $customerMessage, axis: .vertical)
                        .textFieldStyle(CustomTextFieldStyle())
                        .compatibleLineLimit(2...4)
                }
            }
        }
    }
    
    // MARK: - Helper Properties
    
    private var computedDisplayName: String {
        if isCompany {
            return companyName.isEmpty ? "New Company" : companyName
        } else {
            let fullName = "\(firstName) \(lastName)".trimmingCharacters(in: .whitespacesAndNewlines)
            return fullName.isEmpty ? "New Customer" : fullName
        }
    }
    
    private var canProceed: Bool {
        switch currentStep {
        case 0: // Basic Info - just need name
            if isCompany {
                return !companyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            } else {
                return !firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                       !lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
        case 1: // Contact Info - require phone and email
            return !primaryPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                   !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case 2: // Address Info - require only street address
            return !billingAddressLine1.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        default:
            return true
        }
    }
    
    private var isFormValid: Bool {
        // Essential fields only: name, phone, email, street address
        let hasName = isCompany ? 
            !companyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty :
            (!firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
             !lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        
        let hasPhone = !primaryPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasEmail = !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasAddress = !billingAddressLine1.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        
        return hasName && hasPhone && hasEmail && hasAddress
    }
    
    // MARK: - Actions
    
    private func nextStep() {
        if currentStep < steps.count - 1 {
            withAnimation(.easeInOut(duration: 0.3)) {
                currentStep += 1
            }
        }
    }
    
    private func previousStep() {
        if currentStep > 0 {
            withAnimation(.easeInOut(duration: 0.3)) {
                currentStep -= 1
            }
        }
    }

    
    private func saveCustomer() {
        let customerToSave: Customer
        
        if let existingCustomer = customer {
            customerToSave = existingCustomer
        } else {
            customerToSave = Customer(context: viewContext)
            // Don't set customerNumber here - let Core Data generate it in awakeFromInsert
        }
        
        // Basic Information
        customerToSave.isCompany = isCompany
        customerToSave.displayName = displayName.isEmpty ? computedDisplayName : displayName
        customerToSave.updatedAt = Date()
        
        if isCompany {
            customerToSave.companyName = companyName.trimmingCharacters(in: .whitespacesAndNewlines)
            customerToSave.firstName = nil
            customerToSave.middleName = nil
            customerToSave.lastName = nil
        } else {
            customerToSave.firstName = firstName.trimmingCharacters(in: .whitespacesAndNewlines)
            customerToSave.middleName = middleName.isEmpty ? nil : middleName.trimmingCharacters(in: .whitespacesAndNewlines)
            customerToSave.lastName = lastName.trimmingCharacters(in: .whitespacesAndNewlines)
            customerToSave.companyName = nil
        }
        
        // Contact Information
        customerToSave.primaryPhone = primaryPhone.isEmpty ? nil : primaryPhone
        customerToSave.alternatePhone = alternatePhone.isEmpty ? nil : alternatePhone
        customerToSave.mobile = mobile.isEmpty ? nil : mobile
        customerToSave.email = email.isEmpty ? nil : email
        customerToSave.website = website.isEmpty ? nil : website
        
        // Billing Address
        customerToSave.billingAddressLine1 = billingAddressLine1.isEmpty ? nil : billingAddressLine1
        customerToSave.billingAddressLine2 = billingAddressLine2.isEmpty ? nil : billingAddressLine2
        customerToSave.billingCity = billingCity.isEmpty ? nil : billingCity
        customerToSave.billingState = billingState.isEmpty ? nil : billingState
        customerToSave.billingZipCode = billingZipCode.isEmpty ? nil : billingZipCode
        customerToSave.billingCountry = billingCountry.isEmpty ? nil : billingCountry
        
        // Shipping Address
        customerToSave.shipToSameAsBilling = shipToSameAsBilling
        if !shipToSameAsBilling {
            customerToSave.shippingAddressLine1 = shippingAddressLine1.isEmpty ? nil : shippingAddressLine1
            customerToSave.shippingAddressLine2 = shippingAddressLine2.isEmpty ? nil : shippingAddressLine2
            customerToSave.shippingCity = shippingCity.isEmpty ? nil : shippingCity
            customerToSave.shippingState = shippingState.isEmpty ? nil : shippingState
            customerToSave.shippingZipCode = shippingZipCode.isEmpty ? nil : shippingZipCode
            customerToSave.shippingCountry = shippingCountry.isEmpty ? nil : shippingCountry
        } else {
            customerToSave.shippingAddressLine1 = nil
            customerToSave.shippingAddressLine2 = nil
            customerToSave.shippingCity = nil
            customerToSave.shippingState = nil
            customerToSave.shippingZipCode = nil
            customerToSave.shippingCountry = nil
        }
        
        // Financial Information
        customerToSave.customerType = customerType
        customerToSave.paymentTerms = paymentTerms
        customerToSave.taxable = taxable
        customerToSave.taxItemId = taxItemId.isEmpty ? nil : taxItemId
        customerToSave.openBalance = openBalance
        customerToSave.openBalanceDate = openBalanceDate
        
        // Business Information
        customerToSave.businessType = businessType
        customerToSave.preferredServiceDay = preferredServiceDay.isEmpty ? nil : preferredServiceDay
        customerToSave.serviceArea = serviceArea.isEmpty ? nil : serviceArea
        customerToSave.propertyType = propertyType.isEmpty ? nil : propertyType
        customerToSave.emergencyContact = emergencyContact
        customerToSave.leadSource = leadSource.isEmpty ? nil : leadSource
        customerToSave.salesRepId = salesRepId.isEmpty ? nil : salesRepId
        
        // Status and Settings
        customerToSave.isActive = isActive
        customerToSave.isBlocked = isBlocked
        customerToSave.blockReason = blockReason.isEmpty ? nil : blockReason
        customerToSave.priceLevel = priceLevel
        
        // Notes
        customerToSave.notes = notes.isEmpty ? nil : notes
        customerToSave.customerMessage = customerMessage.isEmpty ? nil : customerMessage
        
        // Save to Core Data
        do {
            try viewContext.save()
            alertTitle = "Success"
            alertMessage = "Customer saved successfully!"
            showingAlert = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                dismiss()
            }
        } catch {
            alertTitle = "Error"
            alertMessage = "Failed to save customer: \(error.localizedDescription)"
            showingAlert = true
        }
    }
}

// MARK: - Supporting Views

struct CustomerSetupProgressStepper: View {
    let currentStep: Int
    let steps: [String]
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(0..<steps.count, id: \.self) { index in
                    HStack(spacing: 12) {
                        // Step circle
                        ZStack {
                            Circle()
                                .foregroundColor(index <= currentStep ? Color.treeGreenLight : Color.borderGray)
                                .frame(width: 32, height: 32)
                            
                            if index < currentStep {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.white)
                                    .font(.system(size: 14, weight: .bold))
                            } else {
                                Text("\(index + 1)")
                                    .foregroundColor(index == currentStep ? .white : .textSecondary)
                                    .font(.system(size: 14, weight: .semibold))
                            }
                        }
                        
                        // Step label (only show for current and completed steps on smaller screens)
                        Text(steps[index])
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(index <= currentStep ? .textPrimary : .textSecondary)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                        
                        // Connector line
                        if index < steps.count - 1 {
                            Rectangle()
                                .foregroundColor(index < currentStep ? Color.treeGreenLight : Color.borderGray)
                                .frame(width: 24, height: 2)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

// MARK: - View Extensions
extension View {
    func placeholder<Content: View>(
        when shouldShow: Bool,
        alignment: Alignment = .leading,
        @ViewBuilder placeholder: () -> Content) -> some View {

        ZStack(alignment: alignment) {
            placeholder().opacity(shouldShow ? 1 : 0)
            self
        }
    }
}

#Preview {
    CustomerWizardView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 