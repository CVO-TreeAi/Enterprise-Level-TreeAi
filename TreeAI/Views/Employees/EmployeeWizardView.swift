import SwiftUI
import CoreData

struct EmployeeWizardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    let employee: Employee? // Optional employee for editing
    
    // MARK: - State Variables
    @State private var currentStep = 0
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var alertTitle = ""
    
    // Step 1: Basic Info
    @State private var fullName = ""
    @State private var position = "Crew Member"
    @State private var dateOfHire = Date()
    @State private var isActive = true
    
    // Step 2: Contact & Address  
    @State private var phoneNumber = ""
    @State private var email = ""
    @State private var address = ""
    @State private var city = ""
    @State private var state = ""
    @State private var zipCode = ""
    
    // Step 3: Employment Details
    @State private var payType = "Hourly"
    @State private var payRate = 25.0
    @State private var commissionRate = 0.0
    @State private var baseDraw = 0.0
    @State private var paySchedule = "Weekly"
    @State private var specialSkills = ""
    @State private var dualRole = false
    @State private var secondaryPosition = ""
    
    // Step 4: Permissions & Settings
    @State private var clockInOutPermission = true
    @State private var overtimeEligible = true
    @State private var defaultShiftStart = "7:00 AM"
    @State private var defaultShiftEnd = "4:00 PM"
    
    // Step 5: Emergency Contact
    @State private var emergencyContactName = ""
    @State private var emergencyContactPhone = ""
    @State private var emergencyContactRelationship = "Spouse"
    
    // MARK: - Constants
    let totalSteps = 5
    let positions = ["Foreman", "Climber", "Groundsman", "Equipment Operator", "Driver", "Sales Representative", "Office Administrator", "Arborist", "Other"]
    let payTypes = ["Hourly", "Salary", "Commission", "Hourly + Commission"]
    let paySchedules = ["Weekly", "Bi-weekly", "Monthly"]
    let relationships = ["Spouse", "Parent", "Child", "Sibling", "Friend", "Other"]
    let shiftTimes = ["6:00 AM", "6:30 AM", "7:00 AM", "7:30 AM", "8:00 AM", "8:30 AM", "9:00 AM", "3:00 PM", "3:30 PM", "4:00 PM", "4:30 PM", "5:00 PM", "5:30 PM", "6:00 PM"]

    var isEditMode: Bool {
        employee != nil
    }
    
    var stepTitles: [String] {
        ["Basic Info", "Contact & Address", "Employment Details", "Permissions & Schedule", "Emergency Contact"]
    }
    
    var progressPercentage: Double {
        Double(currentStep + 1) / Double(totalSteps)
    }
    
    private var canProceed: Bool {
        switch currentStep {
        case 0: // Basic Info - need name and position
            return !fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case 1: // Contact & Address - need phone and email
            return !phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                   !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case 2: // Employment Details - need pay rate if hourly/salary
            return payRate > 0 || payType == "Commission"
        case 3: // Permissions & Schedule - always can proceed
            return true
        case 4: // Emergency Contact - need name and phone
            return !emergencyContactName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                   !emergencyContactPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        default:
            return true
        }
    }
    
    private var isFormValid: Bool {
        // Final validation for save
        return !fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               payRate > 0 &&
               !emergencyContactName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !emergencyContactPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
            VStack(spacing: 0) {
                // Progress Header
                VStack(spacing: 16) {
                    // Progress Bar
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Step \(currentStep + 1) of \(totalSteps)")
                                .font(.caption)
                                .compatibleFontWeight(.semibold)
                                .foregroundColor(.textPrimary)
                            Spacer()
                            Text("\(Int(progressPercentage * 100))% Complete")
                                .font(.caption)
                                .compatibleFontWeight(.semibold)
                                .foregroundColor(.treeGreenLight)
                        }
                        
                        ProgressView(value: progressPercentage)
                            .progressViewStyle(LinearProgressViewStyle(tint: .treeGreenLight))
                    }
                    
                    // Step Title
                    Text(stepTitles[currentStep])
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                .background(Color.cardHeaderBackground)
                
                // Step Content
                ScrollView {
                    VStack(spacing: 20) {
                        stepContent
                    }
                    .padding()
                }
                
                // Navigation Buttons
                VStack(spacing: 12) {
                    if currentStep < totalSteps - 1 {
                        // Next Button
                        Button(action: nextStep) {
                            HStack {
                                Text("Continue")
                                    .compatibleFontWeight(.semibold)
                                Image(systemName: "arrow.right")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(canProceed ? Color.treeGreenLight : Color.textSecondary.opacity(0.3))
                            .foregroundColor(canProceed ? .black : .textSecondary)
                            .cornerRadius(12)
                        }
                        .disabled(!canProceed)
                    } else {
                        // Save Button
                        Button(action: saveEmployee) {
                            HStack {
                                Image(systemName: "checkmark")
                                Text("Save Employee")
                                    .compatibleFontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(isFormValid ? Color.treeGreenLight : Color.textSecondary.opacity(0.3))
                            .foregroundColor(isFormValid ? .black : .textSecondary)
                            .cornerRadius(12)
                        }
                        .disabled(!isFormValid)
                    }
                    
                    // Back Button (except on first step)
                    if currentStep > 0 {
                        Button(action: previousStep) {
                            HStack {
                                Image(systemName: "arrow.left")
                                Text("Back")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.clear)
                            .foregroundColor(.textPrimary)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.borderGray, lineWidth: 1)
                            )
                        }
                    }
                }
                .padding()
                .background(Color.cardBackground)
            }
            .navigationTitle(isEditMode ? "Edit Employee" : "New Employee")
            .navigationBarTitleDisplayMode(.inline)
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
            .preferredColorScheme(.dark)
            .onAppear {
                loadEmployeeData()
            }
    }
    
    @ViewBuilder
    private var stepContent: some View {
        switch currentStep {
        case 0:
            basicInfoStep
        case 1:
            contactAddressStep
        case 2:
            employmentDetailsStep
        case 3:
            permissionsScheduleStep
        case 4:
            emergencyContactStep
        default:
            EmptyView()
        }
    }
    
    // MARK: - Step 1: Basic Info
    private var basicInfoStep: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Let's start with the basics")
                    .font(.headline)
                Text("Enter the employee's name and primary role")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Full Name")
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        Text("*")
                            .foregroundColor(.red)
                    }
                    TextField("Enter full name", text: $fullName)
                        .textFieldStyle(CustomTextFieldStyle())
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Position")
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        .foregroundColor(.textPrimary)
                    Picker("Position", selection: $position) {
                        ForEach(positions, id: \.self) {
                            Text($0)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color.cardBackground)
                    .cornerRadius(8)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Date of Hire")
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        .foregroundColor(.textPrimary)
                    DatePicker("", selection: $dateOfHire, displayedComponents: .date)
                        .datePickerStyle(CompactDatePickerStyle())
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                Toggle("Active Employee", isOn: $isActive)
                    .toggleStyle(SwitchToggleStyle(tint: .treeGreenLight))
            }
        }
    }
    
    // MARK: - Step 2: Contact & Address
    private var contactAddressStep: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Contact Information")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                Text("How can we reach this employee?")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
            }
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Phone Number")
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        Text("*")
                            .foregroundColor(.red)
                    }
                    TextField("(555) 123-4567", text: $phoneNumber)
                        .textFieldStyle(CustomTextFieldStyle())
                        .keyboardType(.phonePad)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Email Address")
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        Text("*")
                            .foregroundColor(.red)
                    }
                    TextField("employee@company.com", text: $email)
                        .textFieldStyle(CustomTextFieldStyle())
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Address")
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    TextField("Street Address", text: $address)
                        .textFieldStyle(CustomTextFieldStyle())
                }
                
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("City")
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        TextField("City", text: $city)
                            .textFieldStyle(CustomTextFieldStyle())
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("State")
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        TextField("State", text: $state)
                            .textFieldStyle(CustomTextFieldStyle())
                    }
                    .frame(maxWidth: 80)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("ZIP")
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        TextField("12345", text: $zipCode)
                            .textFieldStyle(CustomTextFieldStyle())
                            .keyboardType(.numberPad)
                    }
                    .frame(maxWidth: 100)
                }
            }
        }
    }
    
    // MARK: - Step 3: Employment Details
    private var employmentDetailsStep: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Employment Details")
                    .font(.headline)
                Text("Set up pay structure and role details")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Pay Type")
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    Picker("Pay Type", selection: $payType) {
                        ForEach(payTypes, id: \.self) {
                            Text($0)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                
                if payType == "Hourly" || payType == "Hourly + Commission" {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Hourly Rate")
                                .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                            Text("*")
                                .foregroundColor(.red)
                        }
                        TextField("$25.00", value: $payRate, format: .currency(code: "USD"))
                            .textFieldStyle(CustomTextFieldStyle())
                            .keyboardType(.decimalPad)
                    }
                }
                
                if payType == "Salary" {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Annual Salary")
                                .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                            Text("*")
                                .foregroundColor(.red)
                        }
                        TextField("$50,000", value: $payRate, format: .currency(code: "USD"))
                            .textFieldStyle(CustomTextFieldStyle())
                            .keyboardType(.decimalPad)
                    }
                }
                
                if payType == "Commission" || payType == "Hourly + Commission" {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Commission Rate (%)")
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        TextField("5.0", value: $commissionRate, format: .number)
                            .textFieldStyle(CustomTextFieldStyle())
                            .keyboardType(.decimalPad)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Base Draw")
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        TextField("$1,000", value: $baseDraw, format: .currency(code: "USD"))
                            .textFieldStyle(CustomTextFieldStyle())
                            .keyboardType(.decimalPad)
                    }
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Pay Schedule")
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    Picker("Pay Schedule", selection: $paySchedule) {
                        ForEach(paySchedules, id: \.self) {
                            Text($0)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                
                Toggle("Dual Role Employee", isOn: $dualRole)
                
                if dualRole {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Secondary Position")
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        Picker("Secondary Position", selection: $secondaryPosition) {
                            ForEach(positions, id: \.self) {
                                Text($0)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Special Skills / Certifications")
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    CompatibleTextField(title: "CDL, Arborist Certified, etc.", text: $specialSkills, axis: .vertical)
                        .textFieldStyle(CustomTextFieldStyle())
                        .compatibleLineLimit(3...6)
                }
            }
        }
    }
    
    // MARK: - Step 4: Permissions & Schedule
    private var permissionsScheduleStep: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Permissions & Schedule")
                    .font(.headline)
                Text("Set up system access and default schedule")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            VStack(spacing: 16) {
                VStack(spacing: 12) {
                    Toggle("Clock In/Out Permission", isOn: $clockInOutPermission)
                    Toggle("Overtime Eligible", isOn: $overtimeEligible)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Default Shift Times")
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Start Time")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Picker("Start Time", selection: $defaultShiftStart) {
                                ForEach(shiftTimes.prefix(9), id: \.self) {
                                    Text($0)
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("End Time")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Picker("End Time", selection: $defaultShiftEnd) {
                                ForEach(shiftTimes.suffix(7), id: \.self) {
                                    Text($0)
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Step 5: Emergency Contact
    private var emergencyContactStep: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Emergency Contact")
                    .font(.headline)
                Text("Who should we contact in case of emergency?")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Contact Name")
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        Text("*")
                            .foregroundColor(.red)
                    }
                    TextField("Full Name", text: $emergencyContactName)
                        .textFieldStyle(CustomTextFieldStyle())
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Phone Number")
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        Text("*")
                            .foregroundColor(.red)
                    }
                    TextField("(555) 123-4567", text: $emergencyContactPhone)
                        .textFieldStyle(CustomTextFieldStyle())
                        .keyboardType(.phonePad)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Relationship")
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    Picker("Relationship", selection: $emergencyContactRelationship) {
                        ForEach(relationships, id: \.self) {
                            Text($0)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }
            }
            
            // Summary Card
            VStack(alignment: .leading, spacing: 12) {
                Text("Summary")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Employee:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(fullName)
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    }
                    
                    HStack {
                        Text("Position:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(position)
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    }
                    
                    HStack {
                        Text("Pay:")
                            .foregroundColor(.secondary)
                        Spacer()
                        if payType == "Hourly" {
                            Text("\(payRate, format: .currency(code: "USD"))/hr")
                                .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        } else if payType == "Salary" {
                            Text("\(payRate, format: .currency(code: "USD"))/year")
                                .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        } else {
                            Text("\(commissionRate, format: .number)% Commission")
                                .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                        }
                    }
                    
                    HStack {
                        Text("Emergency Contact:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(emergencyContactName)
                            .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    }
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
    }
    
    // MARK: - Navigation Methods
    private func nextStep() {
        withAnimation(.easeInOut(duration: 0.3)) {
            currentStep += 1
        }
    }
    
    private func previousStep() {
        withAnimation(.easeInOut(duration: 0.3)) {
            currentStep -= 1
        }
    }
    
    // MARK: - Data Methods
    private func loadEmployeeData() {
        guard let employee = employee else { return }
        
        // Step 1: Basic Info
        fullName = employee.fullName
        position = employee.position
        dateOfHire = employee.dateOfHire ?? Date()
        isActive = employee.isActive
        
        // Step 2: Contact & Address
        phoneNumber = employee.phoneNumber
        email = employee.email
        address = employee.address ?? ""
        city = employee.city ?? ""
        state = employee.state ?? ""
        zipCode = employee.zipCode ?? ""
        
        // Step 3: Employment Details
        payType = employee.payType
        payRate = employee.payRate
        commissionRate = employee.commissionRate
        baseDraw = employee.baseDraw
        paySchedule = employee.paySchedule ?? "Weekly"
        specialSkills = employee.specialSkills ?? ""
        dualRole = employee.dualRole
        secondaryPosition = employee.secondaryPosition ?? ""
        
        // Step 4: Permissions & Schedule
        clockInOutPermission = employee.clockInOutPermission
        overtimeEligible = employee.overtimeEligible
        defaultShiftStart = employee.defaultShiftStart ?? "7:00 AM"
        defaultShiftEnd = employee.defaultShiftEnd ?? "4:00 PM"
        
        // Step 5: Emergency Contact
        emergencyContactName = employee.emergencyContactName ?? ""
        emergencyContactPhone = employee.emergencyContactPhone ?? ""
        emergencyContactRelationship = employee.emergencyContactRelationship ?? "Spouse"
    }

    private func saveEmployee() {
        withAnimation {
            let targetEmployee: Employee
            
            if let existingEmployee = employee {
                // Edit mode - update existing employee
                targetEmployee = existingEmployee
            } else {
                // Create mode - create new employee
                targetEmployee = Employee(context: viewContext)
                targetEmployee.id = UUID()
                targetEmployee.createdAt = Date()
            }
            
            // Step 1: Basic Info
            targetEmployee.fullName = fullName
            targetEmployee.position = position
            targetEmployee.dateOfHire = dateOfHire
            targetEmployee.isActive = isActive
            
            // Step 2: Contact & Address
            targetEmployee.phoneNumber = phoneNumber
            targetEmployee.email = email
            targetEmployee.address = address.isEmpty ? nil : address
            targetEmployee.city = city.isEmpty ? nil : city
            targetEmployee.state = state.isEmpty ? nil : state
            targetEmployee.zipCode = zipCode.isEmpty ? nil : zipCode
            
            // Step 3: Employment Details
            targetEmployee.payType = payType
            targetEmployee.payRate = payRate
            targetEmployee.commissionRate = commissionRate
            targetEmployee.baseDraw = baseDraw
            targetEmployee.paySchedule = paySchedule
            targetEmployee.specialSkills = specialSkills.isEmpty ? nil : specialSkills
            targetEmployee.dualRole = dualRole
            targetEmployee.secondaryPosition = secondaryPosition.isEmpty ? nil : secondaryPosition
            
            // Step 4: Permissions & Schedule
            targetEmployee.clockInOutPermission = clockInOutPermission
            targetEmployee.overtimeEligible = overtimeEligible
            targetEmployee.defaultShiftStart = defaultShiftStart
            targetEmployee.defaultShiftEnd = defaultShiftEnd
            
            // Step 5: Emergency Contact
            targetEmployee.emergencyContactName = emergencyContactName.isEmpty ? nil : emergencyContactName
            targetEmployee.emergencyContactPhone = emergencyContactPhone.isEmpty ? nil : emergencyContactPhone
            targetEmployee.emergencyContactRelationship = emergencyContactRelationship
            
            targetEmployee.updatedAt = Date()

            // Save to Core Data
            do {
                try viewContext.save()
                alertTitle = "Success"
                alertMessage = "Employee saved successfully!"
                showingAlert = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    dismiss()
                }
            } catch {
                alertTitle = "Error"
                alertMessage = "Failed to save employee: \(error.localizedDescription)"
                showingAlert = true
            }
        }
    }
}

#Preview {
    EmployeeWizardView(employee: nil)
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 