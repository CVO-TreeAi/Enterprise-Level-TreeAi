import SwiftUI
import CoreData

struct ProjectListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var selectedPhase: ProjectPhaseFilter = .all
    @State private var searchText = ""
    @State private var showingDeleteAlert = false
    @State private var projectToDelete: Project?
    
    var body: some View {
        VStack(spacing: 0) {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.textSecondary)
                    
                    TextField("Search projects...", text: $searchText)
                        .textFieldStyle(PlainTextFieldStyle())
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.cardBackground)
                .cornerRadius(10)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                
                // Phase filter
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(ProjectPhaseFilter.allCases, id: \.self) { phase in
                            PhaseFilterChip(
                                phase: phase,
                                isSelected: selectedPhase == phase,
                                count: countProjects(for: phase)
                            ) {
                                selectedPhase = phase
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 12)
                .background(Color.cardHeaderBackground)
                
                // Project list
                ScrollView {
                    LazyVStack(spacing: 16) {
                        if filteredProjects.isEmpty {
                            emptyStateView
                        } else {
                            ForEach(filteredProjects) { project in
                                ProjectCard(
                                    project: project,
                                    onDelete: {
                                        projectToDelete = project
                                        showingDeleteAlert = true
                                    },
                                    onDuplicate: {
                                        duplicateProject(project)
                                    }
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 100)
                }
                .background(Color.appBackground.ignoresSafeArea())
        }
        .navigationTitle("Projects")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(destination: ProjectWizardView()) {
                    Image(systemName: "plus")
                        .foregroundColor(.treeGreenLight)
                }
            }
        }
        .alert("Delete Project", isPresented: $showingDeleteAlert) {
            Button("Delete", role: .destructive) {
                if let project = projectToDelete {
                    deleteProject(project)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete this project? This action cannot be undone.")
        }
        .onAppear {
            debugProjectsOnAppear()
        }
        .refreshable {
            // Force refresh the view context
            viewContext.refreshAllObjects()
            print("🔄 Manual refresh triggered")
            debugProjectsOnAppear()
        }
    }
    
    // Fetch request with dynamic predicate
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Project.createdAt, ascending: false)],
        animation: .default
    ) private var allProjects: FetchedResults<Project>
    
    private var filteredProjects: [Project] {
        allProjects.filter { project in
            // Phase filter
            let matchesPhase: Bool = {
                switch selectedPhase {
                case .all:
                    return true
                case .setup:
                    return project.projectPhase == "Setup"
                case .active:
                    return project.projectPhase == "Active"
                case .completed:
                    return project.projectPhase == "Completed"
                }
            }()
            
            // Search filter
            let matchesSearch = searchText.isEmpty || 
                project.name.localizedCaseInsensitiveContains(searchText) ||
                project.projectNumber.localizedCaseInsensitiveContains(searchText) ||
                (project.clientName?.localizedCaseInsensitiveContains(searchText) ?? false)
            
            return matchesPhase && matchesSearch
        }
    }
    
    private func countProjects(for phase: ProjectPhaseFilter) -> Int {
        switch phase {
        case .all:
            return allProjects.count
        case .setup:
            return allProjects.filter { $0.projectPhase == "Setup" }.count
        case .active:
            return allProjects.filter { $0.projectPhase == "Active" }.count
        case .completed:
            return allProjects.filter { $0.projectPhase == "Completed" }.count
        }
    }
    
    private func deleteProject(_ project: Project) {
        withAnimation {
            viewContext.delete(project)
            do {
                try viewContext.save()
            } catch {
                print("Error deleting project: \(error)")
            }
        }
    }
    
    private func duplicateProject(_ project: Project) {
        withAnimation {
            let newProject = Project(context: viewContext)
            newProject.id = UUID()
            newProject.name = "\(project.name) (Copy)"
            newProject.projectNumber = generateProjectNumber()
            newProject.projectDescription = project.projectDescription
            newProject.customer = project.customer
            newProject.bidAmount = project.bidAmount
            newProject.contractAmount = project.contractAmount
            newProject.targetProfitMargin = project.targetProfitMargin
            newProject.baselineCost = project.baselineCost
            newProject.originAddress = project.originAddress
            newProject.destinationAddress = project.destinationAddress
            newProject.estimatedDistance = project.estimatedDistance
            newProject.estimatedDuration = project.estimatedDuration
            newProject.projectPhase = "Setup"
            newProject.isActive = false
            newProject.isCompleted = false
            newProject.createdAt = Date()
            newProject.updatedAt = Date()
            
            do {
                try viewContext.save()
            } catch {
                print("Error duplicating project: \(error)")
            }
        }
    }
    
    private func generateProjectNumber() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        let dateString = formatter.string(from: Date())
        let randomNumber = Int.random(in: 1000...9999)
        return "PRJ-\(dateString)-\(randomNumber)"
    }
    
    private func debugProjectsOnAppear() {
        print("🔍 === PROJECT LIST DEBUG ===")
        print("📊 allProjects.count: \(allProjects.count)")
        print("📊 filteredProjects.count: \(filteredProjects.count)")
        print("🔧 selectedPhase: \(selectedPhase)")
        print("🔍 searchText: '\(searchText)'")
        
        if allProjects.isEmpty {
            print("⚠️ NO PROJECTS FOUND IN FETCH REQUEST")
            print("⚠️ This could indicate:")
            print("   - Database is empty")
            print("   - Core Data fetch is failing")
            print("   - Projects were deleted/lost")
        } else {
            print("✅ Projects found in fetch request:")
            for project in allProjects {
                print("  - \(project.name) (\(project.projectNumber))")
                print("    Phase: \(project.projectPhase)")
                print("    Created: \(project.safeCreatedAt.description)")
            }
        }
        print("🔍 === END PROJECT LIST DEBUG ===")
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: selectedPhase == .all ? "folder.badge.plus" : "magnifyingglass")
                .font(.system(size: 64))
                .foregroundColor(.textSecondary)
            
            VStack(spacing: 8) {
                Text(selectedPhase == .all ? "No Projects Yet" : "No \(selectedPhase.rawValue) Projects")
                    .font(.title2)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                
                Text(selectedPhase == .all ? 
                     "Create your first project to start tracking time and managing your tree service work." :
                     "No projects found in the \(selectedPhase.rawValue.lowercased()) phase.")
                    .font(.body)
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            if selectedPhase == .all {
                NavigationLink(destination: ProjectWizardView()) {
                    HStack(spacing: 12) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 20, weight: .medium))
                        
                        Text("Create First Project")
                            .font(.system(size: 16, weight: .medium))
                            .multilineTextAlignment(.center)
                    }
                    .foregroundColor(Color.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Color.treeGreenLight)
                    .cornerRadius(12)
                }
                .frame(maxWidth: 280)
            }
        }
        .padding(.top, 80)
    }
}

enum ProjectPhaseFilter: String, CaseIterable {
    case all = "All"
    case setup = "Setup"
    case active = "Active"
    case completed = "Completed"
    
    var icon: String {
        switch self {
        case .all: return "square.grid.2x2"
        case .setup: return "gearshape"
        case .active: return "play.circle"
        case .completed: return "checkmark.circle"
        }
    }
}

struct PhaseFilterChip: View {
    let phase: ProjectPhaseFilter
    let isSelected: Bool
    let count: Int
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: phase.icon)
                    .font(.system(size: 14))
                
                Text(phase.rawValue)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                
                if count > 0 {
                    Text("\(count)")
                        .font(.caption)
                        .compatibleFontWeight(.semibold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(isSelected ? Color.white.opacity(0.2) : Color.gray.opacity(0.1))
                        .cornerRadius(8)
                }
            }
            .foregroundColor(isSelected ? .black : .textSecondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(isSelected ? Color.treeGreenLight : Color.cardBackground)
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(isSelected ? Color.clear : Color.borderGray, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct ProjectCard: View {
    let project: Project
    var onDelete: () -> Void
    var onDuplicate: () -> Void
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingDetail = false
    
    private var phaseColor: Color {
        switch project.projectPhase {
        case "Setup": return .orange
        case "Active": return .treeGreenLight
        case "Completed": return .blue
        default: return .textSecondary
        }
    }
    
    private var profitabilityColor: Color {
        if project.profitMargin >= project.targetProfitMargin {
            return .treeGreenLight
        } else if project.profitMargin >= project.targetProfitMargin * 0.8 {
            return .statusWarning
        } else {
            return .statusError
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header with phase indicator
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(project.name)
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                            .lineLimit(1)
                        
                        // Phase badge
                        Text(project.projectPhase)
                            .font(.caption)
                            .compatibleFontWeight(.semibold)
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(phaseColor)
                            .cornerRadius(12)
                    }
                    
                    HStack(spacing: 12) {
                        Text("#\(project.projectNumber)")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        
                        if let clientName = project.clientName {
                            Text("• \(clientName)")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                                .lineLimit(1)
                        }
                    }
                }
                
                Spacer()
                
                // Budget indicator
                if project.projectPhase != "Setup" {
                    VStack(alignment: .trailing, spacing: 2) {
                        Image(systemName: project.isOverBudget ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                            .foregroundColor(project.isOverBudget ? .statusError : .treeGreenLight)
                            .font(.title3)
                        
                        Text(project.isOverBudget ? "Over Budget" : "On Track")
                            .font(.caption2)
                            .foregroundColor(project.isOverBudget ? .statusError : .treeGreenLight)
                    }
                }
            }
            
            Divider()
                .background(Color.borderGray)
                .padding(.vertical, 12)
            
            // Key metrics
            HStack(spacing: 20) {
                // Time tracking
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text(String(format: "%.1f hrs", project.totalHours))
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                    }
                    
                    Text(String(format: "of %.0f hrs", project.estimatedDuration))
                        .font(.caption2)
                        .foregroundColor(.textSecondary)
                }
                
                // Cost tracking
                if project.projectPhase != "Setup" {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Image(systemName: "dollarsign.circle")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                            Text(String(format: "$%.0f", project.actualTotalCost))
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.textPrimary)
                        }
                        
                        Text(String(format: "of $%.0f", project.baselineCost))
                            .font(.caption2)
                            .foregroundColor(.textSecondary)
                    }
                }
                
                // Profit margin
                if project.contractAmount > 0 && project.projectPhase != "Setup" {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Image(systemName: "chart.line.uptrend.xyaxis")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                            Text("\(Int(project.profitMargin * 100))%")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(profitabilityColor)
                        }
                        
                        Text("margin")
                            .font(.caption2)
                            .foregroundColor(.textSecondary)
                    }
                }
                
                Spacer()
                
                // Loadout indicator
                // Simplified without loadout system
                VStack(alignment: .trailing, spacing: 2) {
                    Image(systemName: "person.2.fill")
                        .font(.caption)
                        .foregroundColor(.treeGreenLight)
                    Text("Standard Crew")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            
            Divider()
                .background(Color.borderGray)
                .padding(.vertical, 12)
            
            // Actions based on phase
            HStack(spacing: 12) {
                switch project.projectPhase {
                case "Setup":
                    Button(action: { startProject() }) {
                        CustomButton(
                            title: "Start Project",
                            icon: "play.fill",
                            style: .primary
                        )
                    }
                    
                    NavigationLink(destination: ProjectDetailView(project: project)) {
                        CustomButton(
                            title: "View Details",
                            icon: "info.circle",
                            style: .secondary
                        )
                    }
                    
                case "Active":
                    NavigationLink(destination: ProjectTimeTrackingView(project: project)) {
                        CustomButton(
                            title: "Track Time",
                            icon: "timer",
                            style: .primary
                        )
                    }
                    
                    Button(action: { completeProject() }) {
                        CustomButton(
                            title: "Complete",
                            icon: "checkmark.circle",
                            style: .secondary
                        )
                    }
                    .disabled(!project.canCompleteProject)
                    
                case "Completed":
                    NavigationLink(destination: ProjectDetailView(project: project)) {
                        CustomButton(
                            title: "View Report",
                            icon: "chart.bar.doc.horizontal",
                            style: .primary
                        )
                    }
                    
                default:
                    EmptyView()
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
        .sheet(isPresented: $showingDetail) {
            ProjectDetailView(project: project)
        }
        .contextMenu {
            Button(action: {
                showingDetail = true
            }) {
                Label("View Details", systemImage: "info.circle")
            }
            
            Button(action: onDuplicate) {
                Label("Duplicate", systemImage: "doc.on.doc")
            }
            
            if project.projectPhase == "Setup" {
                Button(action: { startProject() }) {
                    Label("Start Project", systemImage: "play.fill")
                }
            } else if project.projectPhase == "Active" {
                Button(action: { completeProject() }) {
                    Label("Complete Project", systemImage: "checkmark.circle")
                }
                .disabled(!project.canCompleteProject)
            }
            
            if project.projectPhase == "Completed" {
                Button(action: { reopenProject() }) {
                    Label("Reopen Project", systemImage: "arrow.clockwise")
                }
            }
            
            Divider()
            
            Button(action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
            .foregroundColor(.red)
        }
    }
    
    private func startProject() {
        withAnimation {
            project.projectPhase = "Active"
            project.startedAt = Date()
            project.updatedAt = Date()
            
            // Create default project tasks
            project.createDefaultTasks(context: viewContext)
            
            do {
                try viewContext.save()
            } catch {
                print("Error starting project: \(error)")
            }
        }
    }
    
    private func completeProject() {
        withAnimation {
            // First, stop any active time entries for this project
            let entries = project.timeEntries?.allObjects as? [TimeEntry] ?? []
            let activeEntries = entries.filter { $0.endTime == nil }
            
            for entry in activeEntries {
                entry.endTime = Date()
                print("⏹️ Stopped active time entry for completion")
            }
            
            // Then complete the project
            project.projectPhase = "Completed"
            project.isActive = false
            project.isCompleted = true
            project.completedAt = Date()
            project.updatedAt = Date()
            
            do {
                try viewContext.save()
                print("✅ Project completed successfully")
            } catch {
                print("Error completing project: \(error)")
            }
        }
    }
    
    private func reopenProject() {
        withAnimation {
            project.projectPhase = "Active"
            project.isActive = true
            project.isCompleted = false
            project.completedAt = nil
            project.updatedAt = Date()
            
            do {
                try viewContext.save()
            } catch {
                print("Error reopening project: \(error)")
            }
        }
    }
}

#Preview {
    ProjectListView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 