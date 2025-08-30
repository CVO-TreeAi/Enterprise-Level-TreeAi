import SwiftUI
import CoreData

struct EmployeeDashboardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Employee.fullName, ascending: true)],
        predicate: NSPredicate(format: "isActive == %@", NSNumber(value: true)),
        animation: .default)
    private var employees: FetchedResults<Employee>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \ClockEntry.clockInTime, ascending: false)]
    ) private var clockEntries: FetchedResults<ClockEntry>
    
    @State private var showingAddEmployee = false
    @State private var searchText = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with stats
            employeeStatsHeader
            
            // Search bar
            searchBar
            
            // Content
            ScrollView {
                LazyVStack(spacing: 12) {
                    if filteredEmployees.isEmpty {
                        emptyStateView
                    } else {
                        ForEach(filteredEmployees) { employee in
                            CompactEmployeeCard(
                                employee: employee, 
                                viewContext: viewContext,
                                clockEntries: Array(clockEntries),
                                isEmployeeClockedIn: isEmployeeClockedIn
                            )
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 100)
            }
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationTitle("Employees")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingAddEmployee = true }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.treeGreenLight)
                }
            }
        }
        .sheet(isPresented: $showingAddEmployee) {
            EmployeeWizardView(employee: nil)
        }
        .preferredColorScheme(.dark)
    }
    
    private var employeeStatsHeader: some View {
        VStack(spacing: 16) {
            // Top bar
            HStack {
                Text("Employees")
                    .font(.title)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            
            // Quick stats
            HStack(spacing: 12) {
                EmployeeStatCard(
                    title: "Total",
                    value: "\(employees.count)",
                    icon: "person.2.fill",
                    color: .treeGreenLight
                )
                
                EmployeeStatCard(
                    title: "Clocked In",
                    value: "\(currentlyClockedInCount)",
                    icon: "clock.fill",
                    color: .statusSuccess
                )
                
                EmployeeStatCard(
                    title: "Available",
                    value: "\(employees.count - currentlyClockedInCount)",
                    icon: "person.fill",
                    color: .statusInfo
                )
            }
            .padding(.horizontal, 16)
        }
        .padding(.bottom, 16)
        .background(Color.cardHeaderBackground)
    }
    
    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.textSecondary)
            
            TextField("Search employees...", text: $searchText)
                .textFieldStyle(PlainTextFieldStyle())
                .foregroundColor(.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.cardBackground)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.borderGray, lineWidth: 1)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }
    
    private var filteredEmployees: [Employee] {
        if searchText.isEmpty {
            return Array(employees)
        } else {
            return employees.filter { employee in
                employee.fullName.localizedCaseInsensitiveContains(searchText) ||
                employee.position.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    private var currentlyClockedInCount: Int {
        employees.filter { employee in
            isEmployeeClockedIn(employee: employee)
        }.count
    }
    
    // MARK: - Helper Functions
    
    private func isEmployeeClockedIn(employee: Employee) -> Bool {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let todayEntries = clockEntries.filter { entry in
            entry.employee == employee &&
            entry.clockInTime >= startOfDay &&
            entry.clockInTime < endOfDay
        }.sorted { $0.clockInTime > $1.clockInTime }
        
        guard let latestEntry = todayEntries.first else { return false }
        return latestEntry.clockOutTime == nil
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: searchText.isEmpty ? "person.2.badge.plus" : "person.crop.circle.badge.questionmark")
                .font(.system(size: 64))
                .foregroundColor(.textSecondary)
            
            VStack(spacing: 8) {
                Text(searchText.isEmpty ? "No Employees Yet" : "No Results Found")
                    .font(.title2)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                
                Text(searchText.isEmpty ? "Add your first employee to start managing your team." : "Try adjusting your search terms.")
                    .font(.body)
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            if searchText.isEmpty {
                CustomButtonLarge(
                    title: "Add First Employee",
                    icon: "person.badge.plus.fill",
                    style: .primary,
                    action: { showingAddEmployee = true }
                )
                .frame(maxWidth: 280)
            }
        }
        .padding(.top, 80)
    }
}

struct EmployeeStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(color)
            
            Text(value)
                .font(.title2)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
                    .background(Color.cardBackground)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.borderGray, lineWidth: 1)
            )
    }
}

struct CompactEmployeeCard: View {
    let employee: Employee
    let viewContext: NSManagedObjectContext
    let clockEntries: [ClockEntry]
    let isEmployeeClockedIn: (Employee) -> Bool
    @State private var showingProfile = false
    @State private var showingEditSheet = false
    @State private var showingDeleteAlert = false
    
    var body: some View {
        Button(action: { showingProfile = true }) {
            HStack(spacing: 12) {
                // Avatar and status
                VStack(spacing: 4) {
                    ZStack {
                        Circle()
                            .foregroundColor(Color.cardBackground)
                            .frame(width: 44, height: 44)
                            .overlay(
                                Circle()
                                    .stroke(Color.borderGray, lineWidth: 1)
                            )
                        
                        Text(String(employee.fullName.prefix(1)))
                            .font(.headline)
                            .compatibleFontWeight(.semibold)
                            .foregroundColor(.textPrimary)
                    }
                    
                    Circle()
                        .foregroundColor(isEmployeeClockedIn(employee) ? Color.treeGreenLight : Color.textSecondary)
                        .frame(width: 6, height: 6)
                }
                
                // Employee info
                VStack(alignment: .leading, spacing: 4) {
                    Text(employee.fullName)
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    Text(employee.position)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    if let secondary = employee.secondaryPosition, !secondary.isEmpty {
                        Text("Also: \(secondary)")
                            .font(.caption2)
                            .foregroundColor(.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                
                // Status and pay info
                VStack(alignment: .trailing, spacing: 4) {
                    Text(isEmployeeClockedIn(employee) ? "CLOCKED IN" : "AVAILABLE")
                        .font(.caption2)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(isEmployeeClockedIn(employee) ? .treeGreenLight : .textSecondary)
                    
                    if employee.payType.contains("hourly") {
                        Text("$\(String(format: "%.2f", employee.payRate))/hr")
                            .font(.caption)
                            .foregroundColor(.textPrimary)
                    } else if employee.payType.contains("salary") {
                        Text("$\(String(format: "%.0f", employee.payRate))/yr")
                            .font(.caption)
                            .foregroundColor(.textPrimary)
                    }
                    
                    if employee.payType.contains("commission") {
                        Text("\(String(format: "%.1f", employee.commissionRate))% comm")
                            .font(.caption2)
                            .foregroundColor(.statusWarning)
                    }
                }
                
                // Action button
                VStack {
                    Button(action: { toggleClockStatus(for: employee) }) {
                        Image(systemName: isEmployeeClockedIn(employee) ? "stop.circle.fill" : "play.circle.fill")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(isEmployeeClockedIn(employee) ? .statusError : .treeGreenLight)
                    }
                }
            }
            .padding(12)
            .background(Color.cardBackground)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.borderGray, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .sheet(isPresented: $showingProfile) {
            EmployeeDetailView(employee: employee)
        }
        .sheet(isPresented: $showingEditSheet) {
            EmployeeWizardView(employee: employee)
        }
        .alert("Delete Employee", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteEmployee()
            }
        } message: {
            Text("Are you sure you want to delete '\(employee.fullName)'? This will also remove all their time entries and clock records.")
        }
        .contextMenu {
            Button(action: { showingProfile = true }) {
                Label("View Profile", systemImage: "person.crop.circle")
            }
            
            Button(action: { showingEditSheet = true }) {
                Label("Edit Employee", systemImage: "pencil")
            }
            
            Button(action: { toggleClockStatus(for: employee) }) {
                Label(
                    isEmployeeClockedIn(employee) ? "Clock Out" : "Clock In",
                    systemImage: isEmployeeClockedIn(employee) ? "stop.circle.fill" : "play.circle.fill"
                )
            }
            
            Divider()
            
            Button(role: .destructive, action: { showingDeleteAlert = true }) {
                Label("Delete Employee", systemImage: "trash")
            }
        }
    }
    
    private func toggleClockStatus(for employee: Employee) {
        DispatchQueue.main.async {
            withAnimation {
                let context = viewContext
                
                if isEmployeeClockedIn(employee) {
                // Clock out - find the latest active clock entry
                let calendar = Calendar.current
                let startOfDay = calendar.startOfDay(for: Date())
                let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
                
                let activeEntries = clockEntries.filter { entry in
                    entry.employee == employee &&
                    entry.clockInTime >= startOfDay &&
                    entry.clockInTime < endOfDay &&
                    entry.clockOutTime == nil
                }.sorted { $0.clockInTime > $1.clockInTime }
                
                if let activeEntry = activeEntries.first {
                    activeEntry.clockOutTime = Date()
                }
            } else {
                // Clock in - create new clock entry
                let newEntry = ClockEntry(context: context)
                newEntry.employee = employee
            }
            
            do {
                try context.save()
            } catch {
                print("Error saving clock status: \(error)")
            }
            }
        }
    }
    
    private func deleteEmployee() {
        DispatchQueue.main.async {
            withAnimation {
                viewContext.delete(employee)
                do {
                    try viewContext.save()
                } catch {
                    print("Error deleting employee: \(error)")
                }
            }
        }
    }
}

struct EmployeeDetailView: View {
    let employee: Employee
    @Environment(\.presentationMode) var presentationMode
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingEditView = false
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \ClockEntry.clockInTime, ascending: false)]
    ) private var clockEntries: FetchedResults<ClockEntry>
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Employee header
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .foregroundColor(Color.cardBackground)
                                .frame(width: 80, height: 80)
                                .overlay(
                                    Circle()
                                        .stroke(isEmployeeClockedIn(employee: employee) ? Color.treeGreenLight : Color.borderGray, lineWidth: 3)
                                )
                            
                            Text(String(employee.fullName.prefix(1)))
                                .font(.title)
                                .compatibleFontWeight(.bold)
                                .foregroundColor(.textPrimary)
                        }
                        
                        VStack(spacing: 4) {
                            Text(employee.fullName)
                                .font(.title2)
                                .compatibleFontWeight(.bold)
                                .foregroundColor(.textPrimary)
                            
                            Text(employee.position)
                                .font(.subheadline)
                                .foregroundColor(.textSecondary)
                            
                            if let secondary = employee.secondaryPosition, !secondary.isEmpty {
                                Text("Also: \(secondary)")
                                    .font(.caption)
                                    .foregroundColor(.statusWarning)
                            }
                        }
                        
                        HStack {
                            Circle()
                                .foregroundColor(isEmployeeClockedIn(employee: employee) ? Color.treeGreenLight : Color.textSecondary)
                                .frame(width: 8, height: 8)
                            
                            Text(isEmployeeClockedIn(employee: employee) ? "Currently Clocked In" : "Available")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(isEmployeeClockedIn(employee: employee) ? .treeGreenLight : .textSecondary)
                        }
                    }
                    .padding(.top, 20)
                    
                    // Quick Actions
                    quickActionsSection
                    
                    // Current Status & Today's Work
                    currentStatusSection
                    
                    // Performance Overview
                    performanceOverviewSection
                    
                    // Contact Information
                    contactInformationSection
                    
                    // Employment Details
                    employmentDetailsSection
                    
                    // Recent Activity
                    recentActivitySection
                    
                    // Skills & Certifications
                    skillsSection
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .background(Color.appBackground)
            .navigationTitle("Employee Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.treeGreenLight)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Edit") {
                        print("🔧 Edit button tapped for employee: \(employee.fullName)")
                        print("🔧 Setting showingEditView = true")
                        showingEditView = true
                        print("🔧 showingEditView is now: \(showingEditView)")
                    }
                    .foregroundColor(.treeGreenLight)
                }
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showingEditView) {
            EmployeeWizardView(employee: employee)
        }
    }
    
    // MARK: - Section Views
    
    private var quickActionsSection: some View {
        HStack(spacing: 12) {
            QuickActionButton(
                title: isEmployeeClockedIn(employee: employee) ? "Clock Out" : "Clock In",
                icon: isEmployeeClockedIn(employee: employee) ? "stop.circle.fill" : "play.circle.fill",
                color: isEmployeeClockedIn(employee: employee) ? .statusError : .treeGreenLight
            ) {
                toggleClockStatus()
            }
            
            QuickActionButton(
                title: "Contact",
                icon: "message.fill",
                color: .statusInfo
            ) {
                if let url = URL(string: "tel:\(employee.phoneNumber)") {
                    UIApplication.shared.open(url)
                }
            }
            
            QuickActionButton(
                title: "Email",
                icon: "envelope.fill",
                color: .statusWarning
            ) {
                if let url = URL(string: "mailto:\(employee.email)") {
                    UIApplication.shared.open(url)
                }
            }
        }
        .padding(.horizontal, 4)
    }
    
    private var currentStatusSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Today's Status")
                    .font(.headline)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                
                Spacer()
                
                if let currentEntry = employee.currentTimeEntry {
                    Text("Started: \(DateFormatter.timeOnly.string(from: currentEntry.startTime))")
                        .font(.caption)
                        .foregroundColor(.treeGreenLight)
                }
            }
            
            if let currentEntry = employee.currentTimeEntry {
                VStack(spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Time Worked")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                            Text(formatDuration(from: currentEntry.startTime))
                                .font(.title3)
                                .compatibleFontWeight(.bold)
                                .foregroundColor(.treeGreenLight)
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("Earnings Today")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                            Text("$\(String(format: "%.2f", calculateEarnings(from: currentEntry.startTime)))")
                                .font(.title3)
                                .compatibleFontWeight(.bold)
                                .foregroundColor(.textPrimary)
                        }
                    }
                    
                    if let project = currentEntry.project {
                        HStack {
                            Text("Current Project:")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                            
                            Spacer()
                            
                            Text(project.name)
                                .font(.caption)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.textPrimary)
                        }
                    }
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "clock")
                        .font(.system(size: 24))
                        .foregroundColor(.textSecondary)
                    
                    Text("Not currently clocked in")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                .padding(.vertical, 12)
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
    
    private var performanceOverviewSection: some View {
        VStack(spacing: 16) {
            Text("This Week's Performance")
                .font(.headline)
                .compatibleFontWeight(.semibold)
                .foregroundColor(.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // Calculate real performance data from actual records
            let weeklyStats = calculateWeeklyStats()
            
            if weeklyStats.hasData {
                HStack(spacing: 12) {
                    VStack(spacing: 4) {
                        Text(String(format: "%.1f", weeklyStats.hours))
                            .font(.title2)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.textPrimary)
                        Text("Hours")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.cardHeaderBackground)
                    .cornerRadius(8)
                    
                    VStack(spacing: 4) {
                        Text("$\(String(format: "%.0f", weeklyStats.earnings))")
                            .font(.title2)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.treeGreenLight)
                        Text("Earned")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.cardHeaderBackground)
                    .cornerRadius(8)
                    
                    VStack(spacing: 4) {
                        Text("\(weeklyStats.projects)")
                            .font(.title2)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.statusInfo)
                        Text("Projects")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.cardHeaderBackground)
                    .cornerRadius(8)
                }
            } else {
                // Show empty state when no work has been done
                VStack(spacing: 8) {
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.textSecondary)
                    
                    Text("No activity this week")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    
                    Text("Performance stats will appear after work is logged")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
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
    
    private var contactInformationSection: some View {
        VStack(spacing: 16) {
            Text("Contact Information")
                .font(.headline)
                .compatibleFontWeight(.semibold)
                .foregroundColor(.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 8) {
                EmployeeDetailRow(label: "Email", value: employee.email)
                EmployeeDetailRow(label: "Phone", value: employee.phoneNumber)
                EmployeeDetailRow(label: "Address", value: [employee.address, employee.city, employee.state, employee.zipCode].compactMap { $0 }.joined(separator: ", "))
                
                if let emergencyName = employee.emergencyContactName, !emergencyName.isEmpty {
                    Divider()
                        .background(Color.borderGray)
                    
                    EmployeeDetailRow(label: "Emergency Contact", value: emergencyName)
                    EmployeeDetailRow(label: "Emergency Phone", value: employee.emergencyContactPhone ?? "")
                }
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
    
    private var employmentDetailsSection: some View {
        VStack(spacing: 16) {
            Text("Employment Details")
                .font(.headline)
                .compatibleFontWeight(.semibold)
                .foregroundColor(.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 8) {
                EmployeeDetailRow(label: "Hire Date", value: DateFormatter.shortDate.string(from: employee.dateOfHire ?? Date()))
                EmployeeDetailRow(label: "Full Name", value: employee.fullName)
                EmployeeDetailRow(label: "Position", value: employee.position)
                EmployeeDetailRow(label: "Pay Type", value: employee.payType.capitalized)
                
                if employee.payType.contains("hourly") {
                    EmployeeDetailRow(label: "Hourly Rate", value: "$\(String(format: "%.2f", employee.payRate))")
                } else if employee.payType.contains("salary") {
                    EmployeeDetailRow(label: "Annual Salary", value: "$\(String(format: "%.0f", employee.payRate))")
                }
                
                if employee.payType.contains("commission") {
                    EmployeeDetailRow(label: "Commission Rate", value: "\(String(format: "%.1f", employee.commissionRate))%")
                }
                
                EmployeeDetailRow(label: "Status", value: employee.isActive ? "Active" : "Inactive")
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
    
    private var recentActivitySection: some View {
        VStack(spacing: 16) {
            Text("Recent Activity")
                .font(.headline)
                .compatibleFontWeight(.semibold)
                .foregroundColor(.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // Get real recent activity from clock entries and time entries
            let recentActivity = getRecentActivity()
            
            if recentActivity.isEmpty {
                // Show empty state when no recent activity
                VStack(spacing: 8) {
                    Image(systemName: "clock.badge.questionmark.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.textSecondary)
                    
                    Text("No recent activity")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    
                    Text("Activity will appear after clock-ins and project work")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
            } else {
                VStack(spacing: 8) {
                    ForEach(recentActivity.prefix(3), id: \.id) { activity in
                        RecentActivityRow(
                            icon: activity.icon,
                            title: activity.title,
                            subtitle: activity.subtitle,
                            time: activity.timeText,
                            color: activity.color
                        )
                    }
                }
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
    
    private var skillsSection: some View {
        VStack(spacing: 16) {
            Text("Skills & Certifications")
                .font(.headline)
                .compatibleFontWeight(.semibold)
                .foregroundColor(.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // Check if employee has any real skills or certifications
            let employeeSkills = getEmployeeSkills()
            
            if employeeSkills.isEmpty {
                // Show empty state when no skills are added
                VStack(spacing: 8) {
                    Image(systemName: "person.badge.key.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.textSecondary)
                    
                    Text("No skills or certifications added")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    
                    Text("Skills and certifications can be added when editing the employee")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 8) {
                    ForEach(employeeSkills, id: \.self) { skill in
                        SkillBadge(title: skill, level: "Verified")
                    }
                }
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
    
    // MARK: - Data Models
    
    struct ActivityItem {
        let id: UUID
        let icon: String
        let title: String
        let subtitle: String
        let time: Date
        let timeText: String
        let color: Color
    }
    
    // MARK: - Helper Methods
    
    // Calculate real weekly performance stats
    private func calculateWeeklyStats() -> (hasData: Bool, hours: Double, earnings: Double, projects: Int) {
        let calendar = Calendar.current
        let now = Date()
        let startOfWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        
        // Get this week's clock entries
        let weeklyClockEntries = clockEntries.filter { entry in
            entry.employee == employee &&
            entry.clockInTime >= startOfWeek &&
            entry.clockInTime <= now
        }
        
        // Calculate total hours worked this week
        let totalHours = weeklyClockEntries.reduce(0.0) { total, entry in
            let duration = entry.duration / 3600.0 // Convert to hours
            return total + duration
        }
        
        // Calculate earnings (hours * hourly rate)
        let earnings = totalHours * employee.payRate
        
        // Count unique projects worked on this week (based on time entries)
        let weeklyTimeEntries = employee.timeEntries?.allObjects as? [TimeEntry] ?? []
        let weeklyProjectTimeEntries = weeklyTimeEntries.filter { entry in
            entry.startTime >= startOfWeek && entry.startTime <= now
        }
        let uniqueProjects = Set(weeklyProjectTimeEntries.compactMap { $0.project?.id }).count
        
        let hasData = totalHours > 0 || uniqueProjects > 0
        return (hasData: hasData, hours: totalHours, earnings: earnings, projects: uniqueProjects)
    }
    
    // Get real recent activity
    private func getRecentActivity() -> [ActivityItem] {
        var activities: [ActivityItem] = []
        
        // Add recent clock entries
        let recentClockEntries = clockEntries.filter { entry in
            entry.employee == employee &&
            entry.clockInTime >= Date().addingTimeInterval(-7 * 24 * 3600) // Last 7 days
        }.prefix(5)
        
        for entry in recentClockEntries {
            let clockInActivity = ActivityItem(
                id: UUID(),
                icon: entry.clockOutTime == nil ? "play.circle.fill" : "stop.circle.fill",
                title: entry.clockOutTime == nil ? "Clocked In" : "Work Session",
                subtitle: entry.clockOutTime == nil ? "Currently working" : "Duration: \(formatDuration(entry.duration))",
                time: entry.clockInTime,
                timeText: RelativeDateTimeFormatter().localizedString(for: entry.clockInTime, relativeTo: Date()),
                color: entry.clockOutTime == nil ? .treeGreenLight : .statusSuccess
            )
            activities.append(clockInActivity)
        }
        
        return activities.sorted { $0.time > $1.time }
    }
    
    // Get employee's real skills
    private func getEmployeeSkills() -> [String] {
        guard let skillsString = employee.specialSkills,
              !skillsString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return []
        }
        
        // Split skills by comma and clean them up
        return skillsString
            .components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        
        if hours > 0 {
            return minutes > 0 ? "\(hours)h \(minutes)m" : "\(hours)h"
        } else {
            return "\(minutes)m"
        }
    }
    
    private func isEmployeeClockedIn(employee: Employee) -> Bool {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let todayEntries = clockEntries.filter { entry in
            entry.employee == employee &&
            entry.clockInTime >= startOfDay &&
            entry.clockInTime < endOfDay
        }.sorted { $0.clockInTime > $1.clockInTime }
        
        guard let latestEntry = todayEntries.first else { return false }
        return latestEntry.clockOutTime == nil
    }
    
    private func toggleClockStatus() {
        withAnimation {
            if isEmployeeClockedIn(employee: employee) {
                // Clock out - find the latest active clock entry
                let calendar = Calendar.current
                let startOfDay = calendar.startOfDay(for: Date())
                let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
                
                let activeEntries = clockEntries.filter { entry in
                    entry.employee == employee &&
                    entry.clockInTime >= startOfDay &&
                    entry.clockInTime < endOfDay &&
                    entry.clockOutTime == nil
                }.sorted { $0.clockInTime > $1.clockInTime }
                
                if let activeEntry = activeEntries.first {
                    activeEntry.clockOutTime = Date()
                }
            } else {
                // Clock in - create new clock entry
                let newEntry = ClockEntry(context: viewContext)
                newEntry.employee = employee
            }
            
            do {
                try viewContext.save()
            } catch {
                print("Error toggling clock status: \(error)")
            }
        }
    }
    
    private func formatDuration(from startDate: Date) -> String {
        let duration = Date().timeIntervalSince(startDate)
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        return "\(hours)h \(minutes)m"
    }
    
    private func calculateEarnings(from startDate: Date) -> Double {
        let duration = Date().timeIntervalSince(startDate) / 3600 // hours
        return duration * employee.payRate
    }
}

struct EmployeeDetailRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.textSecondary)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .compatibleFontWeight(.medium)
                .foregroundColor(.textPrimary)
                .multilineTextAlignment(.trailing)
        }
    }
}


struct RecentActivityRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let time: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(color)
                .frame(width: 24, height: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
            
            Spacer()
            
            Text(time)
                .font(.caption2)
                .foregroundColor(.textSecondary)
        }
        .padding(.vertical, 4)
    }
}

struct SkillBadge: View {
    let title: String
    let level: String
    
    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .compatibleFontWeight(.medium)
                .foregroundColor(.textPrimary)
                .multilineTextAlignment(.center)
            
            Text(level)
                .font(.caption2)
                .foregroundColor(.treeGreenLight)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Color.cardHeaderBackground)
        .cornerRadius(6)
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.treeGreenLight.opacity(0.3), lineWidth: 1)
        )
    }
}

// DateFormatter extension moved to SharedComponents.swift

#Preview {
    EmployeeDashboardView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 