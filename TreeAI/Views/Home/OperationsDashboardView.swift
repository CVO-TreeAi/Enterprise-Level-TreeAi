import SwiftUI

struct OperationsDashboardView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "gearshape.2.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.treeGreenLight)
                    
                    Text("Operations")
                        .font(.largeTitle)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Text("Manage your team, equipment, and loadout configurations")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)
                
                // Operations Grid
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 16) {
                    
                    NavigationLink(destination: EmployeeDashboardView()) {
                        OperationsCard(
                            icon: "person.2.fill",
                            title: "Employees",
                            subtitle: "Team management & scheduling",
                            color: .blue,
                            description: "Manage crew members, roles, certifications, and availability"
                        )
                    }
                    
                    NavigationLink(destination: EquipmentDashboardView()) {
                        OperationsCard(
                            icon: "hammer.fill",
                            title: "Equipment",
                            subtitle: "Asset tracking & maintenance",
                            color: .orange,
                            description: "Track tools, vehicles, and equipment status"
                        )
                    }
                    
                    NavigationLink(destination: LoadoutDashboardView()) {
                        OperationsCard(
                            icon: "person.2.badge.gearshape.fill",
                            title: "Loadouts",
                            subtitle: "Crew & equipment combinations",
                            color: .green,
                            description: "Manage standard crew and equipment configurations for projects"
                        )
                    }
                    
                    NavigationLink(destination: ClockInOutView()) {
                        OperationsCard(
                            icon: "clock.fill",
                            title: "Clock In/Out",
                            subtitle: "Employee work hours",
                            color: .treeGreenLight,
                            description: "Simple clock in and clock out system for tracking employee work hours"
                        )
                    }
                    

                    
                    // Operations Analytics/Reports Card
                    NavigationLink(destination: OperationsReportsView()) {
                        OperationsCard(
                            icon: "chart.bar.fill",
                            title: "Reports",
                            subtitle: "Operations analytics",
                            color: .green,
                            description: "Performance metrics and operational insights"
                        )
                    }
                }
                .padding(.horizontal)
                
                // Quick Actions Section
                VStack(alignment: .leading, spacing: 16) {
                    Text("Quick Actions")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                        .padding(.horizontal)
                    
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        
                        NavigationLink(destination: EmployeeWizardView(employee: nil)) {
                            QuickActionCard(
                                icon: "person.badge.plus",
                                title: "Add Employee",
                                color: .blue
                            )
                        }
                        
                        NavigationLink(destination: EquipmentWizardView()) {
                            QuickActionCard(
                                icon: "plus.circle.fill",
                                title: "Add Equipment",
                                color: .orange
                            )
                        }
                        

                    }
                    .padding(.horizontal)
                }
                .padding(.top, 20)
                
                // Tools Section
                VStack(alignment: .leading, spacing: 16) {
                    Text("TreeAI Tools")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                        .padding(.horizontal)
                    
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        
                        NavigationLink(destination: LogWeightView()) {
                            OperationsCard(
                                icon: "scalemass.fill",
                                title: "LogWeight",
                                subtitle: "Calculate log weights",
                                color: .green,
                                description: "Professional log weight calculator for crane operations and hauling"
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.top, 20)
                
                Spacer()
            }
        }
        .navigationTitle("Operations")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
    }
}

struct OperationsCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let description: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(color)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundColor(.textSecondary)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
            }
            
            Spacer()
        }
        .padding()
        .frame(height: 120)
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.borderGray, lineWidth: 0.5)
        )
    }
}

struct QuickActionCard: View {
    let icon: String
    let title: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .compatibleFontWeight(.medium)
                .foregroundColor(.textPrimary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(Color.cardBackground)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.borderGray, lineWidth: 0.5)
        )
    }
}

// Comprehensive Operations Reports View
struct OperationsReportsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var selectedPeriod: ReportPeriod = .monthly
    @State private var selectedReport: ReportType = .overview
    
    enum ReportPeriod: String, CaseIterable {
        case weekly = "Weekly"
        case monthly = "Monthly" 
        case quarterly = "Quarterly"
        case yearly = "Yearly"
    }
    
    enum ReportType: String, CaseIterable {
        case overview = "Overview"
        case projects = "Projects"
        case finance = "Finance"
        case productivity = "Productivity"
        case time = "Time Tracking"
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                headerSection
                
                // Period and Report Type Selectors
                periodSelectionSection
                
                // Main Report Content
                reportContentSection
            }
            .padding()
        }
        .navigationTitle("Reports")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "chart.bar.doc.horizontal.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.treeGreenLight)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Business Reports")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Text("Track performance, finances, and productivity")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
            }
        }
    }
    
    // MARK: - Period Selection Section
    private var periodSelectionSection: some View {
        VStack(spacing: 16) {
            // Period Selector
            VStack(alignment: .leading, spacing: 8) {
                Text("Time Period")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                HStack(spacing: 8) {
                    ForEach(ReportPeriod.allCases, id: \.self) { period in
                        Button(action: { selectedPeriod = period }) {
                            Text(period.rawValue)
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(selectedPeriod == period ? .textPrimary : .textSecondary)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(selectedPeriod == period ? Color.treeGreenLight : Color.clear)
                                .cornerRadius(20)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(selectedPeriod == period ? Color.clear : Color.borderGray, lineWidth: 1)
                                )
                        }
                    }
                }
            }
            
            // Report Type Selector
            VStack(alignment: .leading, spacing: 8) {
                Text("Report Type")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(ReportType.allCases, id: \.self) { reportType in
                            Button(action: { selectedReport = reportType }) {
                                HStack(spacing: 6) {
                                    Image(systemName: iconForReportType(reportType))
                                        .font(.system(size: 14))
                                    
                                    Text(reportType.rawValue)
                                        .font(.subheadline)
                                        .compatibleFontWeight(.medium)
                                }
                                .foregroundColor(selectedReport == reportType ? .textPrimary : .textSecondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(selectedReport == reportType ? Color.treeGreenLight : Color.clear)
                                .cornerRadius(16)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(selectedReport == reportType ? Color.clear : Color.borderGray, lineWidth: 1)
                                )
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
    
    // MARK: - Report Content Section
    private var reportContentSection: some View {
        Group {
            switch selectedReport {
            case .overview:
                OverviewReportView(period: selectedPeriod)
            case .projects:
                ProjectReportView(period: selectedPeriod)
            case .finance:
                FinanceReportView(period: selectedPeriod)
            case .productivity:
                ProductivityReportView(period: selectedPeriod)
            case .time:
                TimeTrackingReportView(period: selectedPeriod)
            }
        }
    }
    
    private func iconForReportType(_ type: ReportType) -> String {
        switch type {
        case .overview: return "chart.pie.fill"
        case .projects: return "folder.fill"
        case .finance: return "dollarsign.circle.fill"
        case .productivity: return "speedometer"
        case .time: return "clock.fill"
        }
    }
}

// MARK: - Overview Report View
struct OverviewReportView: View {
    let period: OperationsReportsView.ReportPeriod
    @Environment(\.managedObjectContext) private var viewContext
    
    // Fetch requests for data
    @FetchRequest(sortDescriptors: [])
    private var projects: FetchedResults<Project>
    
    @FetchRequest(sortDescriptors: [])
    private var employees: FetchedResults<Employee>
    
    @FetchRequest(sortDescriptors: [])
    private var timeEntries: FetchedResults<TimeEntry>
    
    var body: some View {
        VStack(spacing: 20) {
            // Key Metrics Grid
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                
                MetricReportCard(
                    title: "Total Revenue",
                    value: formatCurrency(totalRevenue),
                    icon: "dollarsign.circle.fill",
                    color: .statusSuccess,
                    trend: "+12.5%",
                    isPositive: true
                )
                
                MetricReportCard(
                    title: "Active Projects",
                    value: "\(activeProjectsCount)",
                    icon: "folder.fill",
                    color: .statusInfo,
                    trend: "+3",
                    isPositive: true
                )
                
                MetricReportCard(
                    title: "Total Hours",
                    value: "\(Int(totalHours))",
                    icon: "clock.fill",
                    color: .statusWarning,
                    trend: "+8.2%",
                    isPositive: true
                )
                
                MetricReportCard(
                    title: "Team Efficiency",
                    value: "\(Int(teamEfficiency))%",
                    icon: "speedometer",
                    color: .treeGreenLight,
                    trend: "+2.1%",
                    isPositive: true
                )
            }
            
            // Charts Section
            VStack(alignment: .leading, spacing: 16) {
                Text("Performance Overview")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                // Revenue Chart Placeholder
                RevenueChartView(period: period)
                
                // Projects Status Chart
                ProjectStatusChartView()
            }
        }
    }
    
    // MARK: - Computed Properties
    private var totalRevenue: Double {
        // Calculate based on completed projects and time entries
        timeEntries.filter { entry in
            entry.endTime != nil && isInCurrentPeriod(entry.startTime)
        }.reduce(0.0) { (total: Double, entry: TimeEntry) -> Double in
            guard let endTime = entry.endTime else { return total }
            let durationSeconds = endTime.timeIntervalSince(entry.startTime)
            let hours = durationSeconds / 3600 // Convert seconds to hours
            let rate = entry.employee?.payRate ?? 0
            return total + (hours * rate)
        }
    }
    
    private var activeProjectsCount: Int {
        projects.filter { !$0.isCompleted }.count
    }
    
    private var totalHours: Double {
        timeEntries.filter { entry in
            isInCurrentPeriod(entry.startTime)
        }.reduce(0.0) { (total: Double, entry: TimeEntry) -> Double in
            guard let endTime = entry.endTime else {
                // For active entries, calculate current duration
                let durationSeconds = Date().timeIntervalSince(entry.startTime)
                return total + (durationSeconds / 3600)
            }
            let durationSeconds = endTime.timeIntervalSince(entry.startTime)
            return total + (durationSeconds / 3600)
        }
    }
    
    private var teamEfficiency: Double {
        // Simple efficiency calculation
        let completedProjects = projects.filter { 
            $0.isCompleted && ($0.createdAt != nil ? isInCurrentPeriod($0.createdAt!) : false)
        }.count
        let totalProjects = projects.filter { 
            $0.createdAt != nil ? isInCurrentPeriod($0.createdAt!) : false
        }.count
        guard totalProjects > 0 else { return 0 }
        return Double(completedProjects) / Double(totalProjects) * 100
    }
    
    private func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: NSNumber(value: amount)) ?? "$0"
    }
    
    private func isInCurrentPeriod(_ date: Date) -> Bool {
        let calendar = Calendar.current
        let now = Date()
        
        switch period {
        case .weekly:
            return calendar.isDate(date, equalTo: now, toGranularity: .weekOfYear)
        case .monthly:
            return calendar.isDate(date, equalTo: now, toGranularity: .month)
        case .quarterly:
            let quarter = calendar.component(.quarter, from: now)
            let dateQuarter = calendar.component(.quarter, from: date)
            return quarter == dateQuarter && calendar.isDate(date, equalTo: now, toGranularity: .year)
        case .yearly:
            return calendar.isDate(date, equalTo: now, toGranularity: .year)
        }
    }
}

// MARK: - Metric Report Card
struct MetricReportCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    let trend: String
    let isPositive: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Image(systemName: icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(color)
                    )
                
                Spacer()
                
                HStack(spacing: 4) {
                    Image(systemName: isPositive ? "arrow.up.right" : "arrow.down.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(isPositive ? .statusSuccess : .statusError)
                    
                    Text(trend)
                        .font(.caption)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(isPositive ? .statusSuccess : .statusError)
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.title2)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(.textPrimary)
                
                Text(title)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: - Chart Views (Placeholders for now)
struct RevenueChartView: View {
    let period: OperationsReportsView.ReportPeriod
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Revenue Trend")
                .font(.subheadline)
                .compatibleFontWeight(.semibold)
                .foregroundColor(.textPrimary)
            
            // Simple chart placeholder
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.cardBackground)
                    .frame(height: 120)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.borderGray, lineWidth: 1)
                    )
                
                VStack(spacing: 8) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 24))
                        .foregroundColor(.treeGreenLight)
                    
                    Text("Revenue trending upward")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
        }
    }
}

struct ProjectStatusChartView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Project Status Distribution")
                .font(.subheadline)
                .compatibleFontWeight(.semibold)
                .foregroundColor(.textPrimary)
            
            HStack(spacing: 16) {
                ProjectStatusItem(status: "Completed", count: 8, color: .statusSuccess)
                ProjectStatusItem(status: "In Progress", count: 5, color: .statusWarning)
                ProjectStatusItem(status: "Planning", count: 3, color: .statusInfo)
            }
        }
    }
}

struct ProjectStatusItem: View {
    let status: String
    let count: Int
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Text("\(count)")
                .font(.title3)
                .compatibleFontWeight(.bold)
                .foregroundColor(color)
            
            Text(status)
                .font(.caption)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Individual Report Views (Simplified for now)
struct ProjectReportView: View {
    let period: OperationsReportsView.ReportPeriod
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Project Analytics - \(period.rawValue)")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            Text("Detailed project performance metrics and timelines will be displayed here.")
                .font(.body)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)
                .padding()
        }
    }
}

struct FinanceReportView: View {
    let period: OperationsReportsView.ReportPeriod
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Financial Reports - \(period.rawValue)")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            Text("Revenue, expenses, profit margins, and financial forecasting will be shown here.")
                .font(.body)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)
                .padding()
        }
    }
}

struct ProductivityReportView: View {
    let period: OperationsReportsView.ReportPeriod
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Productivity Analysis - \(period.rawValue)")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            Text("Team efficiency, project completion rates, and productivity metrics will be displayed here.")
                .font(.body)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)
                .padding()
        }
    }
}

struct TimeTrackingReportView: View {
    let period: OperationsReportsView.ReportPeriod
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Time Tracking Analysis - \(period.rawValue)")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            Text("Detailed time analysis, overtime tracking, and billable hours breakdown will be shown here.")
                .font(.body)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)
                .padding()
        }
    }
}

#Preview {
    NavigationView {
        OperationsDashboardView()
    }
} 