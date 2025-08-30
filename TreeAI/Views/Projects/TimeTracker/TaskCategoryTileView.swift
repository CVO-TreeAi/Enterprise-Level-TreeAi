import SwiftUI
import CoreData

struct TaskCategoryTileView: View {
    let taskCategory: TaskCategory
    let employee: Employee
    let project: Project
    let onStart: (ActiveTimer) -> Void
    let onStop: (ActiveTimer) -> Void
    
    @ObservedObject var fieldManager = FieldIntelligenceManager.shared
    
    // Get active timer for this specific task and employee
    private var activeTimer: ActiveTimer? {
        return fieldManager.activeTimers.first { timer in
            timer.employee.id == employee.id && 
            timer.taskCategory == taskCategory &&
            timer.project.id == project.id
        }
    }
    
    // Check if this employee has any active timer (for blocking other tasks)
    private var hasActiveTimer: Bool {
        return fieldManager.hasActiveTimer(employee: employee)
    }
    
    // Check if this specific task is active
    private var isActive: Bool {
        return activeTimer != nil
    }
    
    // Determine tile state
    private var tileState: TileState {
        if isActive {
            return .active
        } else if hasActiveTimer {
            return .blocked
        } else {
            return .available
        }
    }
    
    var body: some View {
        Button(action: {
            handleTileAction()
        }) {
            VStack(spacing: 12) {
                // Icon and status indicator
                ZStack {
                    Circle()
                        .fill(backgroundColorForState)
                        .frame(width: 60, height: 60)
                    
                    Image(systemName: iconForState)
                        .font(.title2)
                        .foregroundColor(iconColorForState)
                }
                
                // Task name
                Text(taskCategory.rawValue)
                    .font(Font.caption.weight(.medium))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.primary)
                    .lineLimit(2)
                
                // Status text
                Text(statusText)
                    .font(Font.caption2.weight(.bold))
                    .foregroundColor(statusTextColor)
                
                // Timer display for active tasks
                if let timer = activeTimer {
                    Text(timer.formattedElapsedTime)
                        .font(Font.caption.weight(.semibold))
                        .foregroundColor(.treeGreenLight)
                        .monospacedDigit()
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: isActive ? 140 : 120) // Taller for better visibility
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(tileBackgroundColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(tileBorderColor, lineWidth: 2)
                    )
            )
            .scaleEffect(isActive ? 1.02 : 1.0) // Slight scale for active state
            .animation(.easeInOut(duration: 0.2), value: isActive)
        }
        .disabled(tileState == .blocked)
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - Actions
    
    private func handleTileAction() {
        switch tileState {
        case .available:
            startTask()
        case .active:
            stopTask()
        case .blocked:
            break // Do nothing - button is disabled
        }
    }
    
    private func startTask() {
        let result = fieldManager.startTimer(
            employee: employee,
            project: project,
            taskCategory: taskCategory
        )
        
        switch result {
        case .success(let timer):
            onStart(timer)
            print("✅ Started: \(taskCategory.rawValue) for \(employee.fullName)")
            
        case .failure(let error):
            print("❌ Failed to start timer: \(error.localizedDescription)")
        }
    }
    
    private func stopTask() {
        guard let timer = activeTimer else { return }
        
        let result = fieldManager.stopTimer(timer)
        
        switch result {
        case .success(_):
            onStop(timer)
            print("⏹️ Stopped: \(taskCategory.rawValue) for \(employee.fullName)")
            
        case .failure(let error):
            print("❌ Failed to stop timer: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Visual Properties
    
    private var iconForState: String {
        switch tileState {
        case .available:
            return "play.circle.fill"
        case .active:
            return "stop.circle.fill"
        case .blocked:
            return "pause.circle.fill"
        }
    }
    
    private var iconColorForState: Color {
        switch tileState {
        case .available:
            return .treeGreenLight
        case .active:
            return .red
        case .blocked:
            return .gray
        }
    }
    
    private var backgroundColorForState: Color {
        switch tileState {
        case .available:
            return .treeGreenLight.opacity(0.2)
        case .active:
            return .red.opacity(0.2)
        case .blocked:
            return .gray.opacity(0.1)
        }
    }
    
    private var statusText: String {
        switch tileState {
        case .available:
            return "TAP TO START"
        case .active:
            return "ACTIVE"
        case .blocked:
            return "BLOCKED"
        }
    }
    
    private var statusTextColor: Color {
        switch tileState {
        case .available:
            return .treeGreenLight
        case .active:
            return .red
        case .blocked:
            return .gray
        }
    }
    
    private var tileBackgroundColor: Color {
        switch tileState {
        case .available:
            return .treeGreenLight.opacity(0.05)
        case .active:
            return .red.opacity(0.05)
        case .blocked:
            return .gray.opacity(0.03)
        }
    }
    
    private var tileBorderColor: Color {
        switch tileState {
        case .available:
            return .treeGreenLight
        case .active:
            return .red
        case .blocked:
            return .gray.opacity(0.3)
        }
    }
}

// MARK: - Supporting Types

enum TileState {
    case available
    case active
    case blocked
}

// MARK: - Preview

struct TaskCategoryTileView_Previews: PreviewProvider {
    static var previews: some View {
        PreviewContent()
    }
}

private struct PreviewContent: View {
    let employee: Employee
    let project: Project
    
    init() {
        let context = PersistenceController.preview.container.viewContext
        
        // Create sample data
        let emp = Employee(context: context)
        emp.fullName = "John Doe"
        emp.id = UUID()
        self.employee = emp
        
        let proj = Project(context: context)
        proj.name = "Oak Tree Removal"
        proj.id = UUID()
        self.project = proj
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // Available state
            TaskCategoryTileView(
                taskCategory: .treeRemoval,
                employee: employee,
                project: project,
                onStart: { _ in },
                onStop: { _ in }
            )
            
            // Different categories
            HStack(spacing: 16) {
                TaskCategoryTileView(
                    taskCategory: .transport,
                    employee: employee,
                    project: project,
                    onStart: { _ in },
                    onStop: { _ in }
                )
                
                TaskCategoryTileView(
                    taskCategory: .debrisCleanup,
                    employee: employee,
                    project: project,
                    onStart: { _ in },
                    onStop: { _ in }
                )
            }
        }
        .padding()
        .background(Color.cardBackground)
        .preferredColorScheme(.dark)
    }
} 