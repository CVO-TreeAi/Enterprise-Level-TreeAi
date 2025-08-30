import SwiftUI
import CoreData
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    @Published var location: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func requestLocationPermission() {
        DispatchQueue.global(qos: .utility).async {
            DispatchQueue.main.async {
                self.manager.requestWhenInUseAuthorization()
            }
        }
    }
    
    func requestLocation() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            return
        }
        manager.requestLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        location = locations.first
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error.localizedDescription)")
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            requestLocation()
        }
    }
}

struct QuickClockInView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Employee.fullName, ascending: true)],
        predicate: NSPredicate(format: "isActive == %@ AND clockInOutPermission == %@", NSNumber(value: true), NSNumber(value: true)),
        animation: .default)
    private var employees: FetchedResults<Employee>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Project.projectNumber, ascending: true)],
        predicate: NSPredicate(format: "projectPhase == %@ AND isActive == %@", "Active", NSNumber(value: true)),
        animation: .default)
    private var activeProjects: FetchedResults<Project>
    
    @State private var selectedEmployee: Employee?
    @State private var selectedProject: Project?
    @State private var clockAction: ClockAction = .clockIn
    @State private var notes = ""
    @State private var isLoading = false
    @StateObject private var locationManager = LocationManager()
    @State private var errorMessage = ""
    @State private var showingError = false
    
    enum ClockAction: String, CaseIterable {
        case clockIn = "Clock In"
        case clockOut = "Clock Out"
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                quickClockHeader
                
                // Content
                ScrollView {
                    VStack(spacing: 24) {
                        // Employee Selection
                        employeeSelectionSection
                        
                        // Clock Action Selection
                        clockActionSection
                        
                        // Project Selection (for clock in)
                        if clockAction == .clockIn {
                            projectSelectionSection
                        }
                        
                        // Location Information
                        locationSection
                        
                        // Notes Section
                        notesSection
                        
                        // Clock In/Out Button
                        clockActionButton
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 100)
                }
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Quick Clock")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.textSecondary)
                }
            }
        }
        .onAppear {
            locationManager.requestLocationPermission()
            
            // Auto-detect appropriate action for employees
            updateClockActionBasedOnEmployeeStatus()
        }
        .onChange(of: selectedEmployee) { _ in
            updateClockActionBasedOnEmployeeStatus()
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Header
    
    private var quickClockHeader: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Quick Clock In/Out")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Text("Fast time tracking for field crews")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(DateFormatter.timeOnly.string(from: Date()))
                        .font(.title3)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.treeGreenLight)
                    
                    Text(DateFormatter.fieldDate.string(from: Date()))
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 20)
        }
        .background(Color.cardHeaderBackground)
    }
    
    // MARK: - Employee Selection Section
    
    private var employeeSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Select Employee", systemImage: "person.fill")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 8) {
                ForEach(employees, id: \.id) { employee in
                    EmployeeClockRow(
                        employee: employee,
                        isSelected: selectedEmployee?.id == employee.id,
                        onSelect: {
                            selectedEmployee = employee
                        }
                    )
                }
            }
            .background(Color.cardBackground)
            .cornerRadius(12)
        }
    }
    
    // MARK: - Clock Action Section
    
    private var clockActionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Action", systemImage: "clock.arrow.circlepath")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            HStack(spacing: 12) {
                ForEach(ClockAction.allCases, id: \.self) { action in
                    Button(action: { clockAction = action }) {
                        HStack {
                            Image(systemName: action == .clockIn ? "clock.badge.checkmark" : "clock.badge.xmark")
                                .font(.subheadline)
                            
                            Text(action.rawValue)
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                        }
                        .foregroundColor(clockAction == action ? .white : .textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(clockAction == action ? Color.treeGreenLight : Color.cardBackground)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(clockAction == action ? Color.treeGreenLight : Color.borderGray, lineWidth: 1)
                        )
                    }
                }
            }
        }
    }
    
    // MARK: - Project Selection Section
    
    private var projectSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Select Project", systemImage: "folder.fill")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            if activeProjects.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "folder.badge.plus")
                        .font(.title2)
                        .foregroundColor(.textSecondary)
                    
                    Text("No Active Projects")
                        .font(.subheadline)
                        .foregroundColor(.textPrimary)
                    
                    Text("Contact office to start a project")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .background(Color.cardBackground)
                .cornerRadius(12)
            } else {
                VStack(spacing: 8) {
                    ForEach(activeProjects, id: \.id) { project in
                        ProjectClockRow(
                            project: project,
                            isSelected: selectedProject?.id == project.id,
                            onSelect: {
                                selectedProject = project
                            }
                        )
                    }
                }
                .background(Color.cardBackground)
                .cornerRadius(12)
            }
        }
    }
    
    // MARK: - Location Section
    
    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Location", systemImage: "location.fill")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            VStack(alignment: .leading, spacing: 8) {
                if let location = locationManager.location {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.treeGreenLight)
                            .font(.subheadline)
                        
                        Text("Location captured")
                            .font(.subheadline)
                            .foregroundColor(.textPrimary)
                        
                        Spacer()
                        
                        Text("±\(Int(location.horizontalAccuracy))m")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    Text("Lat: \(String(format: "%.6f", location.coordinate.latitude)), Lng: \(String(format: "%.6f", location.coordinate.longitude))")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .padding(.top, 4)
                } else {
                    HStack {
                        Image(systemName: "location.slash")
                            .foregroundColor(.statusWarning)
                            .font(.subheadline)
                        
                        Text("Location not available")
                            .font(.subheadline)
                            .foregroundColor(.statusWarning)
                        
                        Spacer()
                        
                        Button("Retry") {
                            locationManager.requestLocation()
                        }
                        .font(.caption)
                        .foregroundColor(.treeGreenLight)
                    }
                }
            }
            .padding(12)
            .background(Color.cardBackground)
            .cornerRadius(12)
        }
    }
    
    // MARK: - Notes Section
    
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Notes (Optional)", systemImage: "note.text")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            CompatibleTextField(title: "Add notes about this clock in/out...", text: $notes, axis: .vertical)
                .compatibleLineLimit(3...6)
        }
    }
    
    // MARK: - Clock Action Button
    
    private var clockActionButton: some View {
        VStack(spacing: 16) {
            Button(action: performClockAction) {
                HStack {
                    if isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: clockAction == .clockIn ? "clock.badge.checkmark.fill" : "clock.badge.xmark.fill")
                            .font(.title3)
                    }
                    
                    Text(isLoading ? "Processing..." : clockAction.rawValue)
                        .font(.headline)
                        .compatibleFontWeight(.semibold)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    clockAction == .clockIn ? Color.treeGreenLight : Color.statusError
                )
                .cornerRadius(12)
            }
            .disabled(isLoading || selectedEmployee == nil || (clockAction == .clockIn && selectedProject == nil))
            .opacity((selectedEmployee != nil && (clockAction == .clockOut || selectedProject != nil)) ? 1.0 : 0.6)
            
            if let employee = selectedEmployee {
                VStack(spacing: 4) {
                    Text("Selected: \(employee.fullName)")
                        .font(.subheadline)
                        .foregroundColor(.textPrimary)
                    
                    if let project = selectedProject, clockAction == .clockIn {
                        Text("Project: \(project.projectNumber)")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    if let entry = employee.currentTimeEntry, clockAction == .clockOut {
                        Text("Currently clocked in since \(DateFormatter.timeOnly.string(from: entry.startTime))")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func updateClockActionBasedOnEmployeeStatus() {
        guard let employee = selectedEmployee else { return }
        
        if employee.currentTimeEntry != nil {
            clockAction = .clockOut
        } else {
            clockAction = .clockIn
        }
    }
    
    private func performClockAction() {
        guard let employee = selectedEmployee else {
            showError("Please select an employee")
            return
        }
        
        isLoading = true
        
        withAnimation {
            if clockAction == .clockIn {
                performClockIn(employee: employee)
            } else {
                performClockOut(employee: employee)
            }
        }
        
        isLoading = false
    }
    
    private func performClockIn(employee: Employee) {
        guard let project = selectedProject else {
            showError("Please select a project")
            return
        }
        
        // Check if employee is already clocked in
        if employee.currentTimeEntry != nil {
            showError("\(employee.fullName) is already clocked in")
            return
        }
        
        let timeEntry = TimeEntry(context: viewContext)
        timeEntry.id = UUID()
        timeEntry.startTime = Date()
        timeEntry.employee = employee
        timeEntry.project = project
        
        // Add location if available
        if let location = locationManager.location {
            // Store location data (you might want to add location fields to TimeEntry model)
            timeEntry.notes = "Location: \(location.coordinate.latitude), \(location.coordinate.longitude)"
        }
        
        // Add notes if provided
        if !notes.isEmpty {
            if timeEntry.notes?.isEmpty ?? true {
                timeEntry.notes = notes
            } else {
                timeEntry.notes! += "\nNotes: \(notes)"
            }
        }
        
        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            showError("Failed to clock in: \(error.localizedDescription)")
        }
    }
    
    private func performClockOut(employee: Employee) {
        guard let timeEntry = employee.currentTimeEntry else {
            showError("\(employee.fullName) is not currently clocked in")
            return
        }
        
        timeEntry.endTime = Date()
        
        // Add location if available
        if let location = locationManager.location {
            let locationNote = "Clock out location: \(location.coordinate.latitude), \(location.coordinate.longitude)"
            if timeEntry.notes?.isEmpty ?? true {
                timeEntry.notes = locationNote
            } else {
                timeEntry.notes! += "\n\(locationNote)"
            }
        }
        
        // Add notes if provided
        if !notes.isEmpty {
            if timeEntry.notes?.isEmpty ?? true {
                timeEntry.notes = notes
            } else {
                timeEntry.notes! += "\nClock out notes: \(notes)"
            }
        }
        
        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            showError("Failed to clock out: \(error.localizedDescription)")
        }
    }
    
    private func showError(_ message: String) {
        errorMessage = message
        showingError = true
    }
}

// MARK: - Supporting Views

struct EmployeeClockRow: View {
    let employee: Employee
    let isSelected: Bool
    let onSelect: () -> Void
    
    private var isCurrentlyClockedIn: Bool {
        employee.currentTimeEntry != nil
    }
    
    var body: some View {
        Button(action: onSelect) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(employee.fullName)
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    Text(employee.position)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(isCurrentlyClockedIn ? Color.treeGreenLight : Color.borderGray)
                            .frame(width: 6, height: 6)
                        
                        Text(isCurrentlyClockedIn ? "Clocked In" : "Clocked Out")
                            .font(.caption)
                            .foregroundColor(isCurrentlyClockedIn ? .treeGreenLight : .textSecondary)
                    }
                    
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.treeGreenLight)
                            .font(.caption)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(isSelected ? Color.treeGreenLight.opacity(0.1) : Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.treeGreenLight : Color.clear, lineWidth: 1)
            )
            .cornerRadius(8)
        }
    }
}

struct ProjectClockRow: View {
    let project: Project
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(project.projectNumber)
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    Text(project.name)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .lineLimit(1)
                    
                    if let client = project.clientName {
                        Text(client)
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("$\(String(format: "%.0f", project.contractAmount))")
                        .font(.caption)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.treeGreenLight)
                    
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.treeGreenLight)
                            .font(.caption)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(isSelected ? Color.treeGreenLight.opacity(0.1) : Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.treeGreenLight : Color.clear, lineWidth: 1)
            )
            .cornerRadius(8)
        }
    }
} 