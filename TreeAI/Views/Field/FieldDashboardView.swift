import SwiftUI
import CoreData
import MapKit

struct FieldDashboardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Project.startedAt, ascending: false)],
        predicate: NSPredicate(format: "projectPhase == %@ AND isActive == %@", "Active", NSNumber(value: true)),
        animation: .default)
    private var activeProjects: FetchedResults<Project>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Employee.fullName, ascending: true)],
        predicate: NSPredicate(format: "isActive == %@", NSNumber(value: true)),
        animation: .default)
    private var employees: FetchedResults<Employee>
    
    @State private var selectedProject: Project?
    @State private var showingQuickClockIn = false
    @State private var showingFieldReporting = false
    @State private var showingEmergencyContacts = false
    @State private var showingWeatherAlerts = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Field Operations Header
            fieldHeader
            
            // Quick Action Buttons
            quickActionsGrid
            
            // Active Projects Section
            ScrollView {
                VStack(spacing: 16) {
                    activeProjectsSection
                    
                    // Clock Status Section
                    clockStatusSection
                    
                    // Equipment Status Section
                    equipmentStatusSection
                    
                    // Weather & Safety Section
                    weatherSafetySection
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 100)
            }
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationTitle("Field Operations")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingQuickClockIn) {
            QuickClockInView()
        }
        .sheet(isPresented: $showingFieldReporting) {
            FieldReportingView()
        }
        .sheet(isPresented: $showingEmergencyContacts) {
            EmergencyContactsView()
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Header
    
    private var fieldHeader: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Field Operations")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Text(DateFormatter.fieldDate.string(from: Date()))
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    HStack {
                        Image(systemName: "clock.fill")
                            .foregroundColor(.treeGreenLight)
                            .font(.caption)
                        Text(DateFormatter.timeOnly.string(from: Date()))
                            .font(.headline)
                            .compatibleFontWeight(.semibold)
                            .foregroundColor(.textPrimary)
                    }
                    
                    Text("\(activeProjects.count) Active Projects")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 20)
        }
        .background(Color.cardHeaderBackground)
    }
    
    // MARK: - Quick Actions Grid
    
    private var quickActionsGrid: some View {
        VStack(spacing: 16) {
            Text("Quick Actions")
                .font(.headline)
                .foregroundColor(.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                QuickActionButton(
                    title: "Clock In/Out",
                    icon: "clock.arrow.circlepath",
                    color: .treeGreenLight
                ) {
                    showingQuickClockIn = true
                }
                
                QuickActionButton(
                    title: "Start Job",
                    icon: "play.circle.fill",
                    color: .blue
                ) {
                    // Navigate to project selection
                }
                
                QuickActionButton(
                    title: "Field Report",
                    icon: "doc.text.fill",
                    color: .orange
                ) {
                    showingFieldReporting = true
                }
                
                QuickActionButton(
                    title: "Emergency",
                    icon: "exclamationmark.triangle.fill",
                    color: .statusError
                ) {
                    showingEmergencyContacts = true
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 16)
        .background(Color.cardBackground)
    }
    
    // MARK: - Active Projects Section
    
    private var activeProjectsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Active Projects", systemImage: "folder.fill")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                Spacer()
                
                Text("\(activeProjects.count)")
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.treeGreenLight)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.treeGreenLight.opacity(0.2))
                    .cornerRadius(8)
            }
            
            if activeProjects.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 48))
                        .foregroundColor(.textSecondary)
                    
                    Text("No Active Projects")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    Text("Check with office to start a project")
                        .font(.body)
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
                .background(Color.cardBackground)
                .cornerRadius(12)
            } else {
                ForEach(activeProjects, id: \.id) { project in
                    FieldProjectCard(project: project) {
                        selectedProject = project
                    }
                }
            }
        }
    }
    
    // MARK: - Clock Status Section
    
    private var clockStatusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Crew Clock Status", systemImage: "person.2.fill")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 8) {
                ForEach(employees.prefix(6), id: \.id) { employee in
                    CrewClockStatusRow(employee: employee)
                }
                
                if employees.count > 6 {
                    HStack {
                        Text("+ \(employees.count - 6) more employees")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        
                        Spacer()
                        
                        NavigationLink(destination: FullCrewStatusView()) {
                            Text("View All")
                                .font(.caption)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(.treeGreenLight)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }
            }
            .background(Color.cardBackground)
            .cornerRadius(12)
        }
    }
    
    // MARK: - Equipment Status Section
    
    private var equipmentStatusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Equipment Status", systemImage: "hammer.fill")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            EquipmentStatusOverview()
        }
    }
    
    // MARK: - Weather & Safety Section
    
    private var weatherSafetySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Weather & Safety", systemImage: "cloud.sun.fill")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            WeatherSafetyCard()
        }
    }
}

// MARK: - Supporting Views



struct FieldProjectCard: View {
    let project: Project
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(project.projectNumber)
                            .font(.headline)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.textPrimary)
                        
                        Text(project.name)
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                            .lineLimit(1)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("$\(String(format: "%.0f", project.contractAmount))")
                            .font(.headline)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.treeGreenLight)
                        
                        Text("\(Int(project.progressPercentage))% Complete")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                }
                
                if let clientName = project.clientName {
                    HStack {
                        Image(systemName: "person.fill")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        
                        Text(clientName)
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        
                        Spacer()
                    }
                }
                
                if let address = project.destinationAddress {
                    HStack {
                        Image(systemName: "location.fill")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        
                        Text(address)
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                            .lineLimit(1)
                        
                        Spacer()
                    }
                }
                
                // Progress Bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .foregroundColor(Color.borderGray)
                            .frame(height: 4)
                            .cornerRadius(2)
                        
                        Rectangle()
                            .foregroundColor(Color.treeGreenLight)
                            .frame(
                                width: geometry.size.width * (project.progressPercentage / 100),
                                height: 4
                            )
                            .cornerRadius(2)
                    }
                }
                .frame(height: 4)
                
                HStack {
                    Label("Track Time", systemImage: "timer")
                        .font(.caption)
                        .foregroundColor(.treeGreenLight)
                    
                    Spacer()
                    
                    Text("Started \(RelativeDateTimeFormatter().localizedString(for: project.startedAt ?? Date(), relativeTo: Date()))")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            .padding(16)
            .background(Color.cardBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.treeGreenLight.opacity(0.3), lineWidth: 1))
            )
        }
    }
}

struct CrewClockStatusRow: View {
    let employee: Employee
    
    private var isCurrentlyClockedIn: Bool {
        employee.currentTimeEntry != nil
    }
    
    private var clockInTime: String {
        guard let entry = employee.currentTimeEntry else { return "Not clocked in" }
        return DateFormatter.timeOnly.string(from: entry.startTime)
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(employee.fullName)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                Text(employee.position)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 4) {
                    Circle()
                        .foregroundColor(isCurrentlyClockedIn ? Color.treeGreenLight : Color.borderGray)
                        .frame(width: 8, height: 8)
                    
                    Text(isCurrentlyClockedIn ? "Clocked In" : "Clocked Out")
                        .font(.caption)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(isCurrentlyClockedIn ? .treeGreenLight : .textSecondary)
                }
                
                if isCurrentlyClockedIn {
                    Text("Since \(clockInTime)")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

// MARK: - Extensions

extension DateFormatter {
    static let fieldDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter
    }()
    
} 