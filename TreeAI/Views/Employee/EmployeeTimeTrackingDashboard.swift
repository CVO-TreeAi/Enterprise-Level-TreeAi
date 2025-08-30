import SwiftUI
import CoreData

struct EmployeeTimeTrackingDashboard: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var fieldManager = FieldIntelligenceManager.shared
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Header
                Text("Employee Time Tracking")
                    .font(.title)
                    .fontWeight(.bold)
                    .padding()
                
                if fieldManager.activeTimers.isEmpty {
                    // Show message when no active tracking
                    noActiveTimersView
                } else {
                    // Show active timers
                    activeTimersSection
                }
                
                Spacer()
                
                // Instructions
                Text("Use the Project Time Tracker from within each project for time tracking.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding()
            }
            .navigationTitle("Time Tracking")
        }
    }
    
    private var activeTimersSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Active Timers")
                .font(.headline)
                .padding(.horizontal)
            
            ForEach(fieldManager.activeTimers) { timer in
                SimpleTimerCard(timer: timer)
            }
        }
        .padding(.bottom)
    }
    
    private var noActiveTimersView: some View {
        VStack(spacing: 16) {
            Image(systemName: "clock")
                .font(.system(size: 48))
                .foregroundColor(.gray)
            
            Text("No Active Time Tracking")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Time tracking is started from within individual projects.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding(.vertical, 40)
    }
}

struct SimpleTimerCard: View {
    let timer: ActiveTimer
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(timer.employee.fullName)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text(timer.formattedElapsedTime)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.treeGreenLight)
                    .monospacedDigit()
            }
            
            HStack {
                Text("Project: \(timer.project.name)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Text("Task: \(timer.taskCategory.rawValue)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
        .padding(.horizontal)
    }
}

#Preview {
    EmployeeTimeTrackingDashboard()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
        .preferredColorScheme(.dark)
} 