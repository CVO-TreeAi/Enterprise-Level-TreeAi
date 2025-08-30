import SwiftUI
import CoreData

struct ClockInOutView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Employee.fullName, ascending: true)],
        predicate: NSPredicate(format: "isActive == true")
    ) private var employees: FetchedResults<Employee>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \ClockEntry.clockInTime, ascending: false)]
    ) private var clockEntries: FetchedResults<ClockEntry>
    
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var selectedDate = Date()
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "clock.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.treeGreenLight)
                        
                        Text("Clock In/Out")
                            .font(.largeTitle)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.textPrimary)
                        
                        Text("Track daily work hours for all employees")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 20)
                    
                    // Date Selector
                    VStack(spacing: 12) {
                        Text("View Date")
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                        
                        DatePicker("Select Date", selection: $selectedDate, displayedComponents: .date)
                            .datePickerStyle(GraphicalDatePickerStyle())
                            .padding()
                            .background(Color.cardBackground)
                            .cornerRadius(12)
                    }
                    .padding(.horizontal)
                    
                    // Current Status Overview
                    currentStatusOverview
                    
                    // Employee Clock In/Out List
                    LazyVStack(spacing: 16) {
                        ForEach(employees, id: \.id) { employee in
                            EmployeeClockCard(
                                employee: employee,
                                selectedDate: selectedDate,
                                clockEntries: Array(clockEntries)
                            )
                        }
                    }
                    .padding(.horizontal)
                    
                    Spacer()
                }
            }
        }
        .navigationTitle("Clock In/Out")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
        .alert("Clock Status", isPresented: $showingAlert) {
            Button("OK") { }
        } message: {
            Text(alertMessage)
        }
    }
    
    private var currentStatusOverview: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Today's Status")
                .font(.headline)
                .foregroundColor(.textPrimary)
                .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    StatusCard(
                        title: "Clocked In",
                        value: "\(currentlyClockedInCount)",
                        icon: "person.fill.checkmark",
                        color: .treeGreenLight
                    )
                    
                    StatusCard(
                        title: "Clocked Out",
                        value: "\(currentlyClockedOutCount)",
                        icon: "person.fill.xmark",
                        color: .orange
                    )
                    
                    StatusCard(
                        title: "Total Hours",
                        value: String(format: "%.1f", totalHoursToday),
                        icon: "clock.fill",
                        color: .blue
                    )
                    
                    StatusCard(
                        title: "Active Staff",
                        value: "\(employees.count)",
                        icon: "person.2.fill",
                        color: .purple
                    )
                }
                .padding(.horizontal)
            }
        }
    }
    
    // MARK: - Computed Properties
    
    private var currentlyClockedInCount: Int {
        employees.filter { employee in
            isEmployeeClockedIn(employee: employee, date: Calendar.current.isDate(selectedDate, inSameDayAs: Date()) ? Date() : selectedDate)
        }.count
    }
    
    private var currentlyClockedOutCount: Int {
        employees.count - currentlyClockedInCount
    }
    
    private var totalHoursToday: Double {
        employees.reduce(0.0) { total, employee in
            total + getHoursWorked(for: employee, on: selectedDate)
        }
    }
    
    // MARK: - Helper Functions
    
    private func isEmployeeClockedIn(employee: Employee, date: Date) -> Bool {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let todayEntries = clockEntries.filter { entry in
            entry.employee == employee &&
            entry.clockInTime >= startOfDay &&
            entry.clockInTime < endOfDay
        }.sorted { $0.clockInTime > $1.clockInTime }
        
        guard let latestEntry = todayEntries.first else { return false }
        return latestEntry.clockOutTime == nil
    }
    
    private func getHoursWorked(for employee: Employee, on date: Date) -> Double {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let dayEntries = clockEntries.filter { entry in
            entry.employee == employee &&
            entry.clockInTime >= startOfDay &&
            entry.clockInTime < endOfDay
        }
        
        return dayEntries.reduce(0.0) { total, entry in
            let clockOut = entry.clockOutTime ?? (Calendar.current.isDate(date, inSameDayAs: Date()) ? Date() : endOfDay)
            let duration = clockOut.timeIntervalSince(entry.clockInTime)
            return total + (duration / 3600.0) // Convert to hours
        }
    }
}

// MARK: - Employee Clock Card

struct EmployeeClockCard: View {
    let employee: Employee
    let selectedDate: Date
    let clockEntries: [ClockEntry]
    
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        VStack(spacing: 16) {
            // Employee Header
            HStack {
                // Avatar
                ZStack {
                    Circle()
                        .foregroundColor(Color.cardBackground)
                        .frame(width: 50, height: 50)
                        .overlay(
                            Circle()
                                .stroke(isCurrentlyClockedIn ? Color.treeGreenLight : Color.borderGray, lineWidth: 2)
                        )
                    
                    Text(String(employee.fullName.prefix(2)).uppercased())
                        .font(.headline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(employee.fullName)
                        .font(.headline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                    
                    Text(employee.position)
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    
                    HStack(spacing: 4) {
                        Circle()
                            .fill(isCurrentlyClockedIn ? Color.treeGreenLight : Color.orange)
                            .frame(width: 8, height: 8)
                        
                        Text(isCurrentlyClockedIn ? "Clocked In" : "Clocked Out")
                            .font(.caption)
                            .foregroundColor(isCurrentlyClockedIn ? .treeGreenLight : .orange)
                    }
                }
                
                Spacer()
                
                // Hours Worked Today
                VStack(alignment: .trailing, spacing: 4) {
                    Text(String(format: "%.1f hrs", hoursWorkedToday))
                        .font(.headline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Text("today")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            
            // Clock In/Out Button
            if Calendar.current.isDate(selectedDate, inSameDayAs: Date()) {
                Button(action: toggleClockStatus) {
                    HStack {
                        Image(systemName: isCurrentlyClockedIn ? "clock.arrow.circlepath" : "play.circle.fill")
                            .font(.system(size: 18, weight: .semibold))
                        
                        Text(isCurrentlyClockedIn ? "Clock Out" : "Clock In")
                            .font(.headline)
                            .compatibleFontWeight(.semibold)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(isCurrentlyClockedIn ? Color.orange : Color.treeGreenLight)
                    .cornerRadius(10)
                }
            }
            
            // Today's Clock Entries
            if !todayEntries.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Clock History")
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                    
                    ForEach(todayEntries, id: \.objectID) { entry in
                        ClockEntryRow(entry: entry)
                    }
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isCurrentlyClockedIn ? Color.treeGreenLight.opacity(0.3) : Color.borderGray, lineWidth: 1)
        )
        .alert("Clock Status", isPresented: $showingAlert) {
            Button("OK") { }
        } message: {
            Text(alertMessage)
        }
    }
    
    // MARK: - Computed Properties
    
    private var isCurrentlyClockedIn: Bool {
        guard Calendar.current.isDate(selectedDate, inSameDayAs: Date()) else { return false }
        
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: selectedDate)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let todayEntries = clockEntries.filter { entry in
            entry.employee == employee &&
            entry.clockInTime >= startOfDay &&
            entry.clockInTime < endOfDay
        }.sorted { $0.clockInTime > $1.clockInTime }
        
        guard let latestEntry = todayEntries.first else { return false }
        return latestEntry.clockOutTime == nil
    }
    
    private var hoursWorkedToday: Double {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: selectedDate)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let dayEntries = clockEntries.filter { entry in
            entry.employee == employee &&
            entry.clockInTime >= startOfDay &&
            entry.clockInTime < endOfDay
        }
        
        return dayEntries.reduce(0.0) { total, entry in
            let clockOut = entry.clockOutTime ?? (Calendar.current.isDate(selectedDate, inSameDayAs: Date()) ? Date() : endOfDay)
            let duration = clockOut.timeIntervalSince(entry.clockInTime)
            return total + (duration / 3600.0)
        }
    }
    
    private var todayEntries: [ClockEntry] {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: selectedDate)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        return clockEntries.filter { entry in
            entry.employee == employee &&
            entry.clockInTime >= startOfDay &&
            entry.clockInTime < endOfDay
        }.sorted { $0.clockInTime > $1.clockInTime }
    }
    
    // MARK: - Actions
    
    private func toggleClockStatus() {
        if isCurrentlyClockedIn {
            clockOut()
        } else {
            clockIn()
        }
    }
    
    private func clockIn() {
        let clockEntry = ClockEntry(context: viewContext)
        clockEntry.employee = employee
        
        do {
            try viewContext.save()
            alertMessage = "\(employee.fullName) successfully clocked in at \(DateFormatter.timeOnly.string(from: Date()))"
            showingAlert = true
        } catch {
            alertMessage = "Failed to clock in: \(error.localizedDescription)"
            showingAlert = true
        }
    }
    
    private func clockOut() {
        // Find the latest clock in entry without a clock out time
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let activeEntries = clockEntries.filter { entry in
            entry.employee == employee &&
            entry.clockInTime >= startOfDay &&
            entry.clockInTime < endOfDay &&
            entry.clockOutTime == nil
        }.sorted { $0.clockInTime > $1.clockInTime }
        
        guard let activeEntry = activeEntries.first else {
            alertMessage = "No active clock in session found for \(employee.fullName)"
            showingAlert = true
            return
        }
        
        activeEntry.clockOutTime = Date()
        
        do {
            try viewContext.save()
            let duration = Date().timeIntervalSince(activeEntry.clockInTime)
            let hours = duration / 3600.0
            alertMessage = "\(employee.fullName) successfully clocked out. Worked \(String(format: "%.1f", hours)) hours"
            showingAlert = true
        } catch {
            alertMessage = "Failed to clock out: \(error.localizedDescription)"
            showingAlert = true
        }
    }
}

// MARK: - Clock Entry Row

struct ClockEntryRow: View {
    let entry: ClockEntry
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text("In:")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                    
                    Text(DateFormatter.timeOnly.string(from: entry.clockInTime))
                        .font(.caption)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.treeGreenLight)
                }
                
                HStack(spacing: 8) {
                    Text("Out:")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                    
                    if let clockOutTime = entry.clockOutTime {
                        Text(DateFormatter.timeOnly.string(from: clockOutTime))
                            .font(.caption)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.orange)
                    } else {
                        Text("Active")
                            .font(.caption)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.treeGreenLight)
                    }
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                if let clockOutTime = entry.clockOutTime {
                    let duration = clockOutTime.timeIntervalSince(entry.clockInTime)
                    let hours = duration / 3600.0
                    Text(String(format: "%.1f hrs", hours))
                        .font(.caption)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                } else {
                    Text("In Progress")
                        .font(.caption)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.treeGreenLight)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color.cardBackground.opacity(0.5))
        .cornerRadius(8)
    }
}

// MARK: - Status Card

struct StatusCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.1))
                .clipShape(Circle())
            
            Text(value)
                .font(.title2)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(width: 100)
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(0.2), lineWidth: 1)
        )
    }
} 