import SwiftUI
import CoreData

struct MainTimerView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var fieldManager = FieldIntelligenceManager.shared
    @State private var showingJobSetup = false
    @State private var showingJobHistory = false
    
    // Computed properties for timer state
    private var isRunning: Bool {
        return !fieldManager.activeTimers.isEmpty
    }
    
    private var totalElapsedTime: TimeInterval {
        return fieldManager.activeTimers.reduce(0) { $0 + $1.elapsedTime }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Main Timer Section
                VStack(spacing: 24) {
                    // Timer Display
                    timerDisplaySection
                    
                    // Control Buttons
                    timerControlButtons
                    
                    // Active Timers Info
                    if !fieldManager.activeTimers.isEmpty {
                        activeTimersInfoCard
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
                
                // Stats Section
                if !isRunning {
                    todaysStatsSection
                        .padding(.horizontal, 24)
                        .padding(.top, 30)
                }
                
                Spacer()
            }
            .background(Color.appBackground)
            .navigationTitle("Timer")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("History") {
                        showingJobHistory = true
                    }
                    .foregroundColor(.treeGreenLight)
                }
            }
        }
        .sheet(isPresented: $showingJobSetup) {
            JobSetupView()
        }
        .sheet(isPresented: $showingJobHistory) {
            JobHistoryView()
        }
    }
    
    // MARK: - Timer Display Section
    
    private var timerDisplaySection: some View {
        VStack(spacing: 16) {
            // Large Timer Display
            VStack(spacing: 8) {
                Text(formatElapsedTime(totalElapsedTime))
                    .font(.system(size: 60, weight: .light, design: .monospaced))
                    .foregroundColor(.textPrimary)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                
                if isRunning {
                    Text("TRACKING")
                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                        .foregroundColor(.treeGreenLight)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.treeGreenLight.opacity(0.15))
                        )
                } else {
                    Text("Ready to Start")
                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                        .foregroundColor(.textSecondary)
                }
            }
            .padding(.vertical, 32)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .foregroundColor(Color.cardBackground)
                    .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
            )
        }
    }
    
    // MARK: - Timer Control Buttons
    
    private var timerControlButtons: some View {
        HStack(spacing: 16) {
            if isRunning {
                // Stop All Button
                Button(action: {
                    // Stop all active timers
                    for timer in fieldManager.activeTimers {
                        _ = fieldManager.stopTimer(timer)
                    }
                }) {
                    HStack {
                        Image(systemName: "stop.fill")
                            .font(.system(size: 18, weight: .medium))
                        Text("Stop All")
                            .font(.system(.headline, design: .rounded).weight(.medium))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .foregroundColor(Color.statusError)
                    )
                }
            } else {
                // Start New Task Button
                Button(action: {
                    showingJobSetup = true
                }) {
                    HStack {
                        Image(systemName: "play.fill")
                            .font(.system(size: 20, weight: .medium))
                        Text("Start Task")
                            .font(.system(.headline, design: .rounded).weight(.medium))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .foregroundColor(Color.treeGreenLight)
                    )
                }
            }
        }
    }
    
    // MARK: - Active Timers Info Card
    
    private var activeTimersInfoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Active Tasks")
                    .font(.system(.headline, design: .rounded).weight(.semibold))
                    .foregroundColor(.textPrimary)
                Spacer()
                Text("\(fieldManager.activeTimers.count) running")
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundColor(.treeGreenLight)
            }
            
            ForEach(fieldManager.activeTimers, id: \.id) { timer in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "person.fill")
                            .foregroundColor(.treeGreenLight)
                            .frame(width: 20)
                        Text(timer.employee.fullName)
                            .font(.system(.body, design: .rounded))
                            .foregroundColor(.textPrimary)
                        Spacer()
                        Text(timer.formattedElapsedTime)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.textSecondary)
                    }
                    
                    HStack {
                        Image(systemName: "briefcase.fill")
                            .foregroundColor(.treeGreenLight)
                            .frame(width: 20)
                        Text(timer.taskCategory.rawValue)
                            .font(.system(.caption, design: .rounded))
                            .foregroundColor(.textSecondary)
                    }
                }
                .padding(.vertical, 4)
                
                if timer.id != fieldManager.activeTimers.last?.id {
                    Divider()
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .foregroundColor(Color.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.treeGreenLight.opacity(0.3), lineWidth: 1))
                )
        )
    }
    
    // MARK: - Today's Stats Section
    
    private var todaysStatsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Today's Summary")
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundColor(.textPrimary)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                TimerStatCard(
                    title: "Hours",
                    value: String(format: "%.1f", getTotalHoursToday()),
                    icon: "clock.fill",
                    color: .blue
                )
                
                TimerStatCard(
                    title: "Tasks",
                    value: "\(getTodaysTasksCount())",
                    icon: "list.bullet",
                    color: .orange
                )
                
                TimerStatCard(
                    title: "Active",
                    value: "\(fieldManager.activeTimers.count)",
                    icon: "timer",
                    color: .treeGreenLight
                )
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private func formatElapsedTime(_ timeInterval: TimeInterval) -> String {
        let hours = Int(timeInterval) / 3600
        let minutes = Int(timeInterval) % 3600 / 60
        let seconds = Int(timeInterval) % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    private func getTotalHoursToday() -> Double {
        // This would need to be implemented based on your data requirements
        // For now, return a placeholder
        return 0.0
    }
    
    private func getTodaysTasksCount() -> Int {
        // This would need to be implemented based on your data requirements
        // For now, return a placeholder
        return 0
    }
}

// MARK: - Timer Stat Card Component

struct TimerStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(color)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.system(.title2, design: .rounded).weight(.semibold))
                    .foregroundColor(.textPrimary)
                    .minimumScaleFactor(0.8)
                    .lineLimit(1)
                
                Text(title)
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundColor(.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .foregroundColor(Color.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.borderGray.opacity(0.3), lineWidth: 1))
                )
        )
    }
}

#Preview {
    MainTimerView()
        .preferredColorScheme(.dark)
} 