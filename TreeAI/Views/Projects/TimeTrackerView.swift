import SwiftUI
import CoreData
import Combine

struct TimeTrackerView: View {
    @ObservedObject var project: Project
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    // Fetch project tasks
    @FetchRequest private var projectTasks: FetchedResults<ProjectTask>
    
    // Fetch employees from project loadout
    @State private var loadoutEmployees: [Employee] = []
    
    @ObservedObject var fieldManager = FieldIntelligenceManager.shared
    
    init(project: Project) {
        self.project = project
        self._projectTasks = FetchRequest<ProjectTask>(
            sortDescriptors: [NSSortDescriptor(keyPath: \ProjectTask.sortOrder, ascending: true)],
            predicate: NSPredicate(format: "project == %@", project)
        )
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Project header
            ProjectInfoHeader(project: project)
            
            // Real-time metrics
            RealTimeMetricsBar(
                project: project,
                sessionCost: currentSessionCostCalculated
            )
            
            // Main content
            ScrollView {
                VStack(spacing: 24) {
                    // Active employees section
                    ActiveEmployeesSection(
                        employees: loadoutEmployees.filter { $0.isTrackingTime },
                        project: project
                    )
                    
                    // Task tracking grid
                    TaskTrackingSection(
                        tasks: Array(projectTasks),
                        employees: loadoutEmployees,
                        project: project,
                        onTaskToggle: handleTaskToggle
                    )
                }
                .padding()
            }
            .background(Color.appBackground)
        }
        .navigationTitle("Time Tracker")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Complete Project") {
                    completeProject()
                }
                .foregroundColor(.treeGreenLight)
                .disabled(!project.canCompleteProject)
            }
        }
        .onAppear {
            loadEmployees()
        }
    }
    
    // MARK: - Helper Methods
    
    private func loadEmployees() {
        // Load employees from project loadout if available, otherwise all active employees
        if let loadout = project.loadout {
            DispatchQueue.main.async {
                self.loadoutEmployees = loadout.assignedPersonnel
            }
        } else {
            // Fallback: Load all active employees
            let request = NSFetchRequest<Employee>(entityName: "Employee")
            request.predicate = NSPredicate(format: "isActive == true")
            request.sortDescriptors = [NSSortDescriptor(keyPath: \Employee.fullName, ascending: true)]
            
            // Fetch employees in background to avoid main thread I/O
            PersistenceController.shared.fetchInBackground(request) { result in
                switch result {
                case .success(let employees):
                    self.loadoutEmployees = employees
                case .failure(let error):
                    print("Error loading employees: \(error)")
                }
            }
        }
    }
    
    private func handleTaskToggle(task: ProjectTask, employee: Employee) {
        if task.activeTimeEntry(for: employee) != nil {
            // Stop the task
            stopTask(for: employee)
        } else if employee.currentTimeEntry == nil {
            // Start the task
            startTask(task: task, employee: employee)
        } else {
            // Employee is working on something else, switch to this task
            switchTask(task: task, employee: employee)
        }
    }
    
    private func startTask(task: ProjectTask, employee: Employee) {
        // NOTE: This legacy view has been disabled
        // Time tracking is now handled by TreeTimeTrackerView with the new FieldIntelligenceManager
        print("⚠️ Legacy time tracking disabled - use TreeTimeTrackerView instead")
    }
    
    private func stopTask(for employee: Employee) {
        // NOTE: This legacy view has been disabled
        // Time tracking is now handled by TreeTimeTrackerView with the new FieldIntelligenceManager
        print("⚠️ Legacy time tracking disabled - use TreeTimeTrackerView instead")
    }
    
    private func switchTask(task: ProjectTask, employee: Employee) {
        // NOTE: This legacy view has been disabled
        // Time tracking is now handled by TreeTimeTrackerView with the new FieldIntelligenceManager
        print("⚠️ Legacy time tracking disabled - use TreeTimeTrackerView instead")
    }
    
    private var currentSessionCostCalculated: Double {
        var totalCost: Double = 0
        
        // Calculate cost for all active time entries
        for employee in loadoutEmployees {
            if let activeEntry = employee.currentTimeEntry,
               activeEntry.project == project {
                let duration = Date().timeIntervalSince(activeEntry.startTime) / 3600.0
                totalCost += employee.payRate * duration
            }
        }
        
        return totalCost
    }
    
    private func completeProject() {
        // NOTE: This legacy functionality has been disabled
        // Project completion now handled by TreeTimeTrackerView with the new FieldIntelligenceManager
        print("⚠️ Legacy project completion disabled - use TreeTimeTrackerView instead")
        
        // Then complete the project
        project.projectPhase = "Completed"
        project.isActive = false
        project.isCompleted = true
        project.completedAt = Date()
        project.updatedAt = Date()
        
        do {
            try viewContext.save()
            print("✅ Project completed successfully")
            dismiss()
        } catch {
            print("Error completing project: \(error)")
        }
    }
}

// MARK: - Project Info Header

struct ProjectInfoHeader: View {
    @ObservedObject var project: Project
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(project.name)
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    Text("#\(project.projectNumber)")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
                
                // Simplified cost calculation without loadout system
                if true {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Standard Crew")
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.treeGreenLight)
                        
                        Text("Active employees")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                }
            }
            
            // Progress bar
            ProgressBar(
                current: project.totalHours,
                total: project.estimatedDuration,
                label: "Project Progress"
            )
        }
        .padding()
        .background(Color.cardHeaderBackground)
    }
}

// MARK: - Real-time Metrics Bar

struct RealTimeMetricsBar: View {
    let project: Project
    let sessionCost: Double
    
    private var hourlyBurnRate: Double {
        guard let loadout = project.loadout else {
            return 125.0 // Fallback default $125/hour
        }
        return loadout.totalCostPerHour
    }
    
    var body: some View {
        HStack(spacing: 20) {
            MetricPill(
                icon: "clock.fill",
                value: String(format: "%.1f hrs", project.totalHours),
                label: "Total Time",
                color: .blue
            )
            
            MetricPill(
                icon: "dollarsign.circle.fill",
                value: String(format: "$%.2f", sessionCost),
                label: "Session Cost",
                color: .statusWarning
            )
            
            MetricPill(
                icon: "flame.fill",
                value: String(format: "$%.0f/hr", hourlyBurnRate),
                label: "Burn Rate",
                color: project.isOverBudget ? .statusError : .treeGreenLight
            )
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(Color.cardBackground)
    }
}

// MARK: - Active Employees Section

struct ActiveEmployeesSection: View {
    let employees: [Employee]
    let project: Project
    
    var activeEmployees: [Employee] {
        employees.filter { employee in
            employee.currentTimeEntry?.project == project
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Active Employees", systemImage: "person.2.fill")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                Spacer()
                
                Text("\(activeEmployees.count) of \(employees.count)")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
            }
            
            if activeEmployees.isEmpty {
                Text("No employees currently working")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
            } else {
                ForEach(activeEmployees, id: \.id) { employee in
                    ActiveEmployeeRow(employee: employee)
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
}

struct ActiveEmployeeRow: View {
    let employee: Employee
    @State private var refreshTrigger = 0
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(employee.fullName)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                if let entry = employee.currentTimeEntry,
                   let task = entry.task {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.treeGreenLight)
                            .frame(width: 6, height: 6)
                        Text(task.name)
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                } else if employee.currentTimeEntry != nil {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.treeGreenLight)
                            .frame(width: 6, height: 6)
                        Text("General Work")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(employee.formattedElapsedTime)
                    .font(.system(.subheadline, design: .monospaced))
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.treeGreenLight)
                    .id(refreshTrigger) // Force refresh when this changes
                
                Text(String(format: "$%.2f/hr", employee.payRate))
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
        }
        .padding(.vertical, 8)
        .onAppear {
            startPeriodicRefresh()
        }
        .onReceive(Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()) { _ in
            // Light refresh trigger to update the display every second
            // This doesn't create/store timers, just triggers UI refresh
            if employee.isTrackingTime {
                refreshTrigger += 1
            }
        }
    }
    
    private func startPeriodicRefresh() {
        // Just trigger an initial refresh, the onReceive handles the rest
        refreshTrigger += 1
    }
}

// MARK: - Task Tracking Section

struct TaskTrackingSection: View {
    let tasks: [ProjectTask]
    let employees: [Employee]
    let project: Project
    let onTaskToggle: (ProjectTask, Employee) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Project Tasks", systemImage: "checklist")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            if tasks.isEmpty {
                Text("No tasks available for this project")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                    .background(Color.cardBackground)
                    .cornerRadius(12)
            } else {
                VStack(spacing: 16) {
                    ForEach(tasks) { task in
                        TaskTrackingCard(
                            task: task,
                            employees: employees,
                            onToggle: { employee in
                                onTaskToggle(task, employee)
                            }
                        )
                    }
                }
            }
        }
    }
}

struct TaskTrackingCard: View {
    @ObservedObject var task: ProjectTask
    let employees: [Employee]
    let onToggle: (Employee) -> Void
    
    @State private var isExpanded = false
    
    private var activeEmployees: [Employee] {
        employees.filter { employee in
            task.activeTimeEntry(for: employee) != nil
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Task header
            Button(action: { withAnimation { isExpanded.toggle() } }) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(task.name)
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                        
                        HStack(spacing: 12) {
                            Text(task.category)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Color.treeGreenLight.opacity(0.2))
                                .foregroundColor(.treeGreenLight)
                                .cornerRadius(8)
                            
                            if !activeEmployees.isEmpty {
                                HStack(spacing: 4) {
                                    Image(systemName: "person.fill")
                                        .font(.caption)
                                    Text("\(activeEmployees.count) working")
                                        .font(.caption)
                                }
                                .foregroundColor(.statusWarning)
                            }
                        }
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(String(format: "%.1f / %.1f hrs", task.actualHours, task.estimatedHours))
                            .font(.caption)
                            .foregroundColor(.textPrimary)
                        
                        ProgressBar(
                            current: task.actualHours,
                            total: task.estimatedHours,
                            showLabel: false,
                            height: 4
                        )
                        .frame(width: 80)
                    }
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .padding()
            
            // Employee task buttons (expanded)
            if isExpanded {
                Divider()
                
                VStack(spacing: 0) {
                    ForEach(employees, id: \.id) { employee in
                        EmployeeTaskButton(
                            employee: employee,
                            task: task,
                            onToggle: { onToggle(employee) }
                        )
                        
                        if employee.id != employees.last?.id {
                            Divider()
                                .padding(.horizontal)
                        }
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
}

struct EmployeeTaskButton: View {
    let employee: Employee
    @ObservedObject var task: ProjectTask
    let onToggle: () -> Void
    
    private var isActive: Bool {
        task.activeTimeEntry(for: employee) != nil
    }
    
    private var hasOtherActiveTask: Bool {
        if let currentEntry = employee.currentTimeEntry {
            return currentEntry.task != task
        }
        return false
    }
    
    private var canStart: Bool {
        !hasOtherActiveTask
    }
    
    var body: some View {
        Button(action: {
            if canStart || isActive {
                onToggle()
            }
        }) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(employee.fullName)
                        .font(.subheadline)
                        .foregroundColor(canStart || isActive ? .textPrimary : .textSecondary)
                    
                    if hasOtherActiveTask {
                        if let currentTask = employee.currentTimeEntry?.task {
                            Text("Working on: \(currentTask.name)")
                                .font(.caption)
                                .foregroundColor(.statusWarning)
                        }
                    }
                }
                
                Spacer()
                
                TaskToggleButton(
                    isActive: isActive,
                    isDisabled: !canStart && !isActive
                )
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!canStart && !isActive)
    }
}

struct TaskToggleButton: View {
    let isActive: Bool
    let isDisabled: Bool
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: isActive ? "stop.fill" : "play.fill")
                .font(.system(size: 14))
            
            Text(isActive ? "STOP" : "START")
                .font(.caption)
                .compatibleFontWeight(.semibold)
        }
        .foregroundColor(isDisabled ? .textSecondary : (isActive ? .white : .black))
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(isDisabled ? Color.borderGray : (isActive ? Color.statusError : Color.treeGreenLight))
        )
    }
}

// MARK: - Supporting Views

struct ProgressBar: View {
    let current: Double
    let total: Double
    var label: String? = nil
    var showLabel: Bool = true
    var height: CGFloat = 8
    
    private var percentage: Double {
        guard total > 0 else { return 0 }
        return min(100, (current / total) * 100)
    }
    
    private var color: Color {
        if percentage > 100 {
            return .statusError
        } else if percentage > 80 {
            return .statusWarning
        } else {
            return .treeGreenLight
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if showLabel, let label = label {
                HStack {
                    Text(label)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                    
                    Spacer()
                    
                    Text("\(Int(percentage))%")
                        .font(.caption)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                }
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.borderGray)
                        .frame(height: height)
                        .cornerRadius(height / 2)
                    
                    Rectangle()
                        .fill(color)
                        .frame(width: geometry.size.width * min(1.0, percentage / 100), height: height)
                        .cornerRadius(height / 2)
                }
            }
            .frame(height: height)
        }
    }
}

struct MetricPill: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption)
                Text(value)
                    .font(.subheadline)
                    .compatibleFontWeight(.semibold)
            }
            .foregroundColor(color)
            
            Text(label)
                .font(.caption2)
                .foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(0.1))
        .cornerRadius(20)
    }
}

#Preview {
    let project = Project(context: PersistenceController.preview.container.viewContext)
    project.id = UUID()
    project.projectNumber = "P001"
    project.isActive = true
    project.isCompleted = false
    project.createdAt = Date()
    
    return TimeTrackerView(project: project)
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 