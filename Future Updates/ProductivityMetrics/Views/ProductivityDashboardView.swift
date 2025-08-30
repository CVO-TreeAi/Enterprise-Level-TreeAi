import SwiftUI
import CoreData

struct ProductivityDashboardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var selectedPeriod: DateRangePicker.Period = .month
    @State private var dateRange: (start: Date, end: Date) = (
        Date().startOfMonth(),
        Date()
    )
    
    @State private var productivityRates: [TaskCategory: Double] = [:]
    @State private var isLoading = true
    
    var body: some View {
        VStack(spacing: 16) {
            // Period selector
            DateRangePicker(selectedPeriod: $selectedPeriod, dateRange: $dateRange)
                .padding(.horizontal)
            
            // Main content
            if isLoading {
                ProgressView("Calculating productivity metrics...")
            } else {
                ScrollView {
                    VStack(spacing: 24) {
                        // Summary card
                        ProductivitySummaryCard(rates: productivityRates)
                        
                        // Rate breakdown
                        ProductivityRateBreakdown(rates: productivityRates)
                        
                        // Project performance
                        ProjectPerformanceList(dateRange: dateRange)
                    }
                    .padding(.horizontal)
                }
            }
        }
        .navigationTitle("Productivity Metrics")
        .onAppear {
            loadProductivityData()
        }
        .onChange(of: dateRange) { _ in
            loadProductivityData()
        }
    }
    
    private func loadProductivityData() {
        isLoading = true
        
        DispatchQueue.global(qos: .userInitiated).async {
            // Calculate productivity rates for the selected date range
            let metricsManager = ProductivityMetricsManager.shared
            let rates = metricsManager.getAllProductivityRates(context: viewContext)
            
            DispatchQueue.main.async {
                self.productivityRates = rates
                self.isLoading = false
            }
        }
    }
}

// MARK: - Supporting Views

struct ProductivitySummaryCard: View {
    let rates: [TaskCategory: Double]
    
    private var averageRate: Double {
        guard !rates.isEmpty else { return 0 }
        return rates.values.reduce(0, +) / Double(rates.count)
    }
    
    private var mostEfficientTask: (TaskCategory, Double)? {
        return rates.min { $0.value < $1.value }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Productivity Summary")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            Divider()
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Average: \(String(format: "%.1f", averageRate)) hours/acre")
                    .font(.subheadline)
                
                if let (task, rate) = mostEfficientTask {
                    Text("Most efficient: \(task.rawValue) (\(String(format: "%.1f", rate)) hours/acre)")
                        .font(.subheadline)
                }
                
                Text("Tracked tasks: \(rates.count)")
                    .font(.subheadline)
            }
            .foregroundColor(.textSecondary)
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct ProductivityRateBreakdown: View {
    let rates: [TaskCategory: Double]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Task Productivity Rates")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            Divider()
            
            if rates.isEmpty {
                Text("No data available for the selected period")
                    .foregroundColor(.textSecondary)
                    .padding()
            } else {
                ForEach(rates.sorted(by: { $0.key.rawValue < $1.key.rawValue }), id: \.key.rawValue) { task, rate in
                    HStack {
                        Text(task.rawValue)
                            .font(.subheadline)
                            .foregroundColor(.textPrimary)
                        
                        Spacer()
                        
                        Text("\(String(format: "%.1f", rate)) hr/acre")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                        
                        Text("(\(String(format: "%.2f", 1/rate)) acre/hr)")
                            .font(.caption)
                            .foregroundColor(.textTertiary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct ProjectPerformanceList: View {
    let dateRange: (start: Date, end: Date)
    
    @FetchRequest private var projects: FetchedResults<Project>
    
    init(dateRange: (start: Date, end: Date)) {
        self.dateRange = dateRange
        
        // Only fetch active or recently completed projects
        self._projects = FetchRequest<Project>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Project.updatedAt, ascending: false)],
            predicate: NSPredicate(format: "(isCompleted == false) OR (completedAt >= %@)", dateRange.start as NSDate)
        )
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Project Performance")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            Divider()
            
            if projects.isEmpty {
                Text("No projects found for the selected period")
                    .foregroundColor(.textSecondary)
                    .padding()
            } else {
                ForEach(projects) { project in
                    ProjectPerformanceRow(project: project)
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct ProjectPerformanceRow: View {
    @ObservedObject var project: Project
    
    // Total time tracked
    private var totalTrackedHours: Double {
        let entries = project.timeEntries?.allObjects as? [TimeEntry] ?? []
        return entries.reduce(0) { total, entry in
            guard let endTime = entry.endTime else { return total }
            return total + (endTime.timeIntervalSince(entry.startTime) / 3600.0)
        }
    }
    
    // Percentage of estimated hours used
    private var progressPercentage: Double {
        guard project.estimatedDuration > 0 else { return 0 }
        return min(totalTrackedHours / project.estimatedDuration, 1.0) * 100.0
    }
    
    // Performance status
    private var performanceStatus: String {
        guard project.estimatedDuration > 0 else { return "No estimate" }
        
        let ratio = totalTrackedHours / project.estimatedDuration
        if ratio < 0.9 {
            return "Under budget"
        } else if ratio <= 1.1 {
            return "On track"
        } else {
            return "Over budget"
        }
    }
    
    private var statusColor: Color {
        guard project.estimatedDuration > 0 else { return .gray }
        
        let ratio = totalTrackedHours / project.estimatedDuration
        if ratio < 0.9 {
            return .treeGreenLight
        } else if ratio <= 1.1 {
            return .blue
        } else {
            return .red
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(project.name)
                .font(.subheadline)
                .foregroundColor(.textPrimary)
            
            HStack {
                Text("\(String(format: "%.1f", totalTrackedHours)) / \(String(format: "%.1f", project.estimatedDuration)) hrs")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                
                Spacer()
                
                Text(performanceStatus)
                    .font(.caption)
                    .foregroundColor(statusColor)
            }
            
            // Progress bar
            ProgressView(value: progressPercentage, total: 100)
                .progressViewStyle(LinearProgressViewStyle(tint: statusColor))
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Date Range Picker

struct DateRangePicker: View {
    enum Period: String, CaseIterable {
        case week = "Week"
        case month = "Month"
        case quarter = "Quarter"
        case year = "Year"
        case custom = "Custom"
    }
    
    @Binding var selectedPeriod: Period
    @Binding var dateRange: (start: Date, end: Date)
    
    var body: some View {
        VStack(spacing: 16) {
            Picker("Period", selection: $selectedPeriod) {
                ForEach(Period.allCases, id: \.self) { period in
                    Text(period.rawValue).tag(period)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            .onChange(of: selectedPeriod) { newPeriod in
                updateDateRange(for: newPeriod)
            }
            
            if selectedPeriod == .custom {
                HStack {
                    DatePicker("Start", selection: $dateRange.start, displayedComponents: .date)
                        .labelsHidden()
                    
                    Text("to")
                    
                    DatePicker("End", selection: $dateRange.end, displayedComponents: .date)
                        .labelsHidden()
                }
            }
        }
    }
    
    private func updateDateRange(for period: Period) {
        let now = Date()
        
        switch period {
        case .week:
            dateRange = (now.startOfWeek(), now)
        case .month:
            dateRange = (now.startOfMonth(), now)
        case .quarter:
            dateRange = (now.startOfQuarter(), now)
        case .year:
            dateRange = (now.startOfYear(), now)
        case .custom:
            // Keep current range
            break
        }
    }
}

// MARK: - Date Extensions

extension Date {
    func startOfWeek() -> Date {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: self)
        return calendar.date(from: components) ?? self
    }
    
    func startOfMonth() -> Date {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: self)
        return calendar.date(from: components) ?? self
    }
    
    func startOfQuarter() -> Date {
        let calendar = Calendar.current
        let month = calendar.component(.month, from: self)
        let quarter = (month - 1) / 3
        let startMonth = quarter * 3 + 1
        
        var components = calendar.dateComponents([.year], from: self)
        components.month = startMonth
        components.day = 1
        return calendar.date(from: components) ?? self
    }
    
    func startOfYear() -> Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year], from: self)
        components.month = 1
        components.day = 1
        return calendar.date(from: components) ?? self
    }
}

// MARK: - Preview

struct ProductivityDashboardView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ProductivityDashboardView()
                .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
        }
        .preferredColorScheme(.dark)
    }
} 