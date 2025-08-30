import SwiftUI
import CoreData

struct QuickTimerView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingTimeEntry = false
    @State private var selectedProject: Project?
    
    // Fetch active projects
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Project.startedAt, ascending: false)],
        predicate: NSPredicate(format: "projectPhase == %@", "Active"),
        animation: .default
    ) private var activeProjects: FetchedResults<Project>
    
    // Fetch recent time entries
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \TimeEntry.startTime, ascending: false)],
        predicate: NSPredicate(format: "endTime == nil"),
        animation: .default
    ) private var activeTimeEntries: FetchedResults<TimeEntry>
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with current status
            headerSection
            
            // Active time tracking section
            if !activeTimeEntries.isEmpty {
                activeTrackingSection
            }
            
            // Active projects section
            if !activeProjects.isEmpty {
                activeProjectsSection
            } else {
                emptyStateSection
            }
            
            Spacer()
        }
        .background(Color.appBackground)
        .navigationTitle("Quick Timer")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showingTimeEntry) {
            if let project = selectedProject {
                ProjectTimeTrackingView(project: project)
            }
        }
        .onAppear {
            debugActiveProjects()
        }
    }
    
    // MARK: - Debug Helper
    
    private func debugActiveProjects() {
        print("🔍 === QUICK TIMER DEBUG ===")
        print("📊 activeProjects.count: \(activeProjects.count)")
        print("📊 activeTimeEntries.count: \(activeTimeEntries.count)")
        
        if activeProjects.isEmpty {
            print("⚠️ NO ACTIVE PROJECTS FOUND IN QUICK TIMER")
            print("⚠️ Fetch predicate: projectPhase == 'Active'")
            
            // Let's also check what projects exist at all
            let allProjectsRequest = NSFetchRequest<Project>(entityName: "Project")
            do {
                let allProjects = try viewContext.fetch(allProjectsRequest)
                print("📋 Total projects in database: \(allProjects.count)")
                for project in allProjects {
                    print("  - \(project.name) (\(project.projectNumber)) - Phase: '\(project.projectPhase)'")
                }
            } catch {
                print("🔥 Error fetching all projects: \(error)")
            }
        } else {
            print("✅ Active projects found:")
            for project in activeProjects {
                print("  - \(project.name) (\(project.projectNumber)) - Phase: '\(project.projectPhase)'")
            }
        }
        print("🔍 === END QUICK TIMER DEBUG ===")
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            // Status indicator
            HStack {
                Image(systemName: activeTimeEntries.isEmpty ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(activeTimeEntries.isEmpty ? .textSecondary : .treeGreenLight)
                
                Text(activeTimeEntries.isEmpty ? "No Active Timers" : "Timer Running")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                Spacer()
                
                if !activeTimeEntries.isEmpty {
                    Text("\(activeTimeEntries.count)")
                        .font(.caption)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.white)
                        .frame(width: 20, height: 20)
                        .background(Color.treeGreenLight)
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            
            // Quick stats
            if !activeTimeEntries.isEmpty {
                quickStatsView
            }
        }
        .background(Color.cardBackground)
    }
    
    private var quickStatsView: some View {
        HStack(spacing: 20) {
            StatItem(
                title: "Active Time",
                value: totalActiveTime,
                icon: "clock.fill",
                color: .treeGreenLight
            )
            
            StatItem(
                title: "Estimated",
                value: estimatedEarnings,
                icon: "dollarsign.circle.fill",
                color: .statusSuccess
            )
            
            StatItem(
                title: "Projects",
                value: "\(activeProjects.count)",
                icon: "briefcase.fill",
                color: .blue
            )
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 16)
    }
    
    // MARK: - Active Tracking Section
    
    private var activeTrackingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Currently Tracking")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                Spacer()
                Button("View All") {
                    // Navigate to full time tracking view
                }
                .font(.caption)
                .foregroundColor(.treeGreenLight)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(activeTimeEntries) { timeEntry in
                        ActiveTimeCard(timeEntry: timeEntry) {
                            stopTimeEntry(timeEntry)
                        }
                    }
                }
                .padding(.horizontal, 20)
            }
        }
        .background(Color.cardBackground)
    }
    
    // MARK: - Active Projects Section
    
    private var activeProjectsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Active Projects")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                Spacer()
                NavigationLink("View All", destination: ProjectListView())
                    .font(.caption)
                    .foregroundColor(.treeGreenLight)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            
            LazyVStack(spacing: 12) {
                ForEach(activeProjects.prefix(5)) { project in
                    ProjectTimerCard(project: project) {
                        selectedProject = project
                        showingTimeEntry = true
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }
    
    // MARK: - Empty State
    
    private var emptyStateSection: some View {
        VStack(spacing: 20) {
            Image(systemName: "timer")
                .font(.system(size: 60, weight: .light))
                .foregroundColor(.textSecondary)
            
            Text("No Active Projects")
                .font(.title2)
                .compatibleFontWeight(.medium)
                .foregroundColor(.textPrimary)
            
            Text("Start a project to begin time tracking")
                .font(.body)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)
            
            NavigationLink(destination: ProjectListView()) {
                CustomButton(
                    title: "View Projects",
                    icon: "folder.fill",
                    style: .primary
                )
            }
            .frame(maxWidth: 200)
        }
        .padding(.top, 60)
        .padding(.horizontal, 40)
    }
    
    // MARK: - Helper Properties
    
    private var totalActiveTime: String {
        let totalSeconds = activeTimeEntries.reduce(0.0) { total, entry in
            return total + Date().timeIntervalSince(entry.startTime)
        }
        
        let hours = Int(totalSeconds) / 3600
        let minutes = Int(totalSeconds) % 3600 / 60
        
        if hours > 0 {
            return String(format: "%dh %02dm", hours, minutes)
        } else {
            return String(format: "%dm", minutes)
        }
    }
    
    private var estimatedEarnings: String {
        let totalEarnings = activeTimeEntries.reduce(0.0) { total, entry in
            guard let project = entry.project else { return total }
            
            let hoursWorked = Date().timeIntervalSince(entry.startTime) / 3600.0
            let hourlyRate = project.estimatedRevenue > 0 ? (project.estimatedRevenue / project.estimatedDuration) : 150.0
            return total + (hoursWorked * hourlyRate)
        }
        
        return String(format: "$%.0f", totalEarnings)
    }
    
    // MARK: - Actions
    
    private func stopTimeEntry(_ timeEntry: TimeEntry) {
        timeEntry.endTime = Date()
        
        do {
            try viewContext.save()
        } catch {
            print("Error stopping time entry: \(error)")
        }
    }
}

// MARK: - Active Time Card Component

struct ActiveTimeCard: View {
    let timeEntry: TimeEntry
    let onStop: () -> Void
    @State private var elapsedTime: TimeInterval = 0
    @State private var timer: Timer?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(timeEntry.project?.name ?? "Unknown Project")
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                    .lineLimit(1)
                
                Spacer()
                
                Button(action: onStop) {
                    Image(systemName: "stop.circle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.statusError)
                }
            }
            
            Text(formattedElapsedTime)
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .foregroundColor(.treeGreenLight)
            
            Text(timeEntry.project?.clientName ?? "No Client")
                .font(.caption)
                .foregroundColor(.textSecondary)
                .lineLimit(1)
        }
        .padding(12)
        .frame(width: 160)
        .background(Color.cardHeaderBackground)
        .cornerRadius(8)
        .onAppear {
            startTimer()
        }
        .onDisappear {
            stopTimer()
        }
    }
    
    private var formattedElapsedTime: String {
        let hours = Int(elapsedTime) / 3600
        let minutes = Int(elapsedTime) % 3600 / 60
        let seconds = Int(elapsedTime) % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    private func startTimer() {
        updateElapsedTime()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            updateElapsedTime()
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    private func updateElapsedTime() {
        elapsedTime = Date().timeIntervalSince(timeEntry.startTime)
    }
}

// MARK: - Project Timer Card Component

struct ProjectTimerCard: View {
    let project: Project
    let onStartTimer: () -> Void
    
    private var hasActiveTimer: Bool {
        let timeEntries = project.timeEntries?.allObjects as? [TimeEntry] ?? []
        return timeEntries.contains { $0.endTime == nil }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Project info
            VStack(alignment: .leading, spacing: 4) {
                Text(project.name)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                    .lineLimit(1)
                
                Text(project.clientName ?? "No Client")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                
                HStack(spacing: 8) {
                    Text("Phase: \(project.projectPhase)")
                        .font(.caption2)
                        .foregroundColor(.textSecondary)
                    
                    if hasActiveTimer {
                        HStack(spacing: 2) {
                            Circle()
                                .foregroundColor(Color.treeGreenLight)
                                .frame(width: 6, height: 6)
                            Text("Active")
                                .font(.caption2)
                                .foregroundColor(.treeGreenLight)
                        }
                    }
                }
            }
            
            Spacer()
            
            // Timer button
            Button(action: onStartTimer) {
                HStack(spacing: 6) {
                    Image(systemName: hasActiveTimer ? "pause.fill" : "play.fill")
                        .font(.system(size: 14, weight: .medium))
                    Text(hasActiveTimer ? "Manage" : "Start")
                        .font(.caption)
                        .compatibleFontWeight(.medium)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(hasActiveTimer ? Color.statusWarning : Color.treeGreenLight)
                .cornerRadius(16)
            }
        }
        .padding(12)
        .background(Color.cardBackground)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.borderGray, lineWidth: 1)
        )
        .onAppear {
            print("🎯 ProjectTimerCard appearing for: \(project.name) - Phase: '\(project.projectPhase)'")
        }
    }
}

#Preview {
    NavigationView {
        QuickTimerView()
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 