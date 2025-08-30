import SwiftUI
import CoreData

struct TreeTimeTrackerView: View {
    let project: Project
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @ObservedObject var fieldManager = FieldIntelligenceManager.shared
    
    // Fetch active employees
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Employee.fullName, ascending: true)],
        predicate: NSPredicate(format: "isActive == %@", NSNumber(value: true))
    ) var employees: FetchedResults<Employee>
    
    // State management
    @State private var selectedEmployee: Employee?
    @State private var showingEmployeeSelection = false
    @State private var showingProjectReport = false
    
    // Get available employees for this project
    private var availableEmployees: [Employee] {
        // For now, return all active employees
        return Array(employees)
    }
    
    // Get active timers for this project
    private var projectActiveTimers: [ActiveTimer] {
        return fieldManager.activeTimers.filter { $0.project.id == project.id }
    }
    
    var body: some View {
        NavigationView {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 24) {
                    // Project header
                    projectHeaderView
                    
                    // Active timers overview (if any)
                    if !projectActiveTimers.isEmpty {
                        activeTimersOverview
                    }
                    
                    // Main content: Employee selection or task grid
                    if let employee = selectedEmployee {
                        employeeTaskGridView(for: employee)
                    } else {
                        employeeSelectionView
                    }
                    
                    // Extra padding at bottom
                    Color.clear.frame(height: 50)
                }
                .padding(.horizontal)
                .padding(.top, 10)
            }
            .navigationTitle("Time Tracker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.treeGreenLight)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Report") {
                        showingProjectReport = true
                    }
                    .foregroundColor(.treeGreenLight)
                }
            }
            .sheet(isPresented: $showingProjectReport) {
                ProjectTimeReportView(project: project)
            }
        }
    }
    
    // MARK: - Project Header
    
    private var projectHeaderView: some View {
        VStack(spacing: 12) {
            // Project name
            Text(project.name)
                .font(Font.title2.weight(.bold))
                .foregroundColor(.primary)
            
            // Selected employee info
            if let employee = selectedEmployee {
                HStack {
                    Image(systemName: "person.circle.fill")
                        .foregroundColor(.treeGreenLight)
                        .font(.system(size: 16))
                    
                    Text(employee.fullName)
                        .font(Font.subheadline.weight(.medium))
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Button("Change") {
                        selectedEmployee = nil
                    }
                    .font(Font.caption.weight(.medium))
                    .foregroundColor(.treeGreenLight)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.treeGreenLight.opacity(0.1))
                    .cornerRadius(6)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.cardBackground)
                .cornerRadius(10)
            }
        }
    }
    
    // MARK: - Employee Selection
    
    private var employeeSelectionView: some View {
        VStack(spacing: 20) {
            Text("Select Operator")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            if availableEmployees.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.slash")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                    Text("No operators available")
                        .font(.headline)
                        .foregroundColor(.gray)
                    Text("Add employees to start tracking time")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 16),
                    GridItem(.flexible(), spacing: 16)
                ], spacing: 16) {
                    ForEach(availableEmployees, id: \.id) { employee in
                        EmployeeSelectionTile(
                            employee: employee,
                            hasActiveTimer: fieldManager.hasActiveTimer(employee: employee)
                        ) {
                            selectedEmployee = employee
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Task Grid
    
    private func employeeTaskGridView(for employee: Employee) -> some View {
        VStack(spacing: 20) {
            Text("Select Task Category")
                .font(Font.title2.weight(.semibold))
                .foregroundColor(.primary)
            
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 16) {
                ForEach(TaskCategory.allCases) { category in
                    TaskCategoryTileView(
                        taskCategory: category,
                        employee: employee,
                        project: project,
                        onStart: { timer in
                            // Timer started successfully
                        },
                        onStop: { timer in
                            // Timer stopped successfully
                        }
                    )
                }
            }
        }
    }
    
    // MARK: - Active Timers Overview
    
    private var activeTimersOverview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Active Timers")
                    .font(Font.headline.weight(.semibold))
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text("\(projectActiveTimers.count)")
                    .font(Font.caption.weight(.bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.treeGreenLight)
                    .cornerRadius(8)
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(projectActiveTimers) { timer in
                        ActiveTimerCard(timer: timer) {
                            // Stop this timer
                            _ = fieldManager.stopTimer(timer)
                        }
                    }
                }
                .padding(.horizontal, 1) // Minimal padding
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 12)
        .background(Color.cardBackground.opacity(0.5))
        .cornerRadius(12)
    }
    

}

// MARK: - Supporting Views

struct StatusIndicator: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(Font.title3.weight(.bold))
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct EmployeeSelectionTile: View {
    let employee: Employee
    let hasActiveTimer: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 8) {
                Image(systemName: hasActiveTimer ? "person.circle.fill" : "person.circle")
                    .font(.title2)
                    .foregroundColor(hasActiveTimer ? .orange : .treeGreenLight)
                
                Text(employee.fullName)
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.primary)
                
                if hasActiveTimer {
                    Text("TRACKING")
                        .font(Font.caption2.weight(.bold))
                        .foregroundColor(.orange)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(hasActiveTimer ? Color.orange.opacity(0.1) : Color.treeGreenLight.opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(hasActiveTimer ? Color.orange : Color.treeGreenLight, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct ActiveTimerCard: View {
    let timer: ActiveTimer
    let onStop: () -> Void
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(timer.employee.fullName)
                    .font(Font.caption.weight(.medium))
                
                Spacer()
                
                Button(action: onStop) {
                    Image(systemName: "stop.circle.fill")
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
            
            Text(timer.taskCategory.rawValue)
                .font(.caption2)
                .foregroundColor(.secondary)
            
            Text(timer.formattedElapsedTime)
                .font(Font.caption.weight(.bold))
                .foregroundColor(.treeGreenLight)
                .monospacedDigit()
        }
        .padding(8)
        .background(Color.cardBackground)
        .cornerRadius(8)
        .frame(width: 120)
    }
}

struct FieldDataLogRow: View {
    let log: FieldDataLog
    
    var body: some View {
        Text(log.summary)
            .font(.caption2)
            .foregroundColor(.secondary)
            .padding(.vertical, 2)
    }
}

// MARK: - Preview

struct TreeTimeTrackerView_Previews: PreviewProvider {
    static var previews: some View {
        PreviewContentView()
    }
}

private struct PreviewContentView: View {
    let project: Project
    
    init() {
        let context = PersistenceController.preview.container.viewContext
        
        let proj = Project(context: context)
        proj.name = "Oak Tree Removal Project"
        proj.id = UUID()
        self.project = proj
    }
    
    var body: some View {
        TreeTimeTrackerView(project: project)
            .preferredColorScheme(.dark)
    }
} 