import SwiftUI
import CoreData

struct JobHistoryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    @State private var selectedPeriod: TimePeriod = .thisWeek
    @State private var selectedServiceType: ServiceType? = nil
    @State private var searchText = ""
    
    // Fetch jobs based on selected period
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \JobSession.createdAt, ascending: false)],
        animation: .default
    ) private var allJobs: FetchedResults<JobSession>
    
    enum TimePeriod: String, CaseIterable {
        case today = "Today"
        case thisWeek = "This Week"
        case thisMonth = "This Month"
        case lastMonth = "Last Month"
        case all = "All Time"
        
        var dateRange: (start: Date, end: Date) {
            let calendar = Calendar.current
            let now = Date()
            
            switch self {
            case .today:
                let startOfDay = calendar.startOfDay(for: now)
                let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
                return (startOfDay, endOfDay)
                
            case .thisWeek:
                let startOfWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
                let endOfWeek = calendar.date(byAdding: .day, value: 7, to: startOfWeek)!
                return (startOfWeek, endOfWeek)
                
            case .thisMonth:
                let startOfMonth = calendar.dateInterval(of: .month, for: now)?.start ?? now
                let endOfMonth = calendar.date(byAdding: .month, value: 1, to: startOfMonth)!
                return (startOfMonth, endOfMonth)
                
            case .lastMonth:
                let startOfThisMonth = calendar.dateInterval(of: .month, for: now)?.start ?? now
                let startOfLastMonth = calendar.date(byAdding: .month, value: -1, to: startOfThisMonth)!
                let endOfLastMonth = startOfThisMonth
                return (startOfLastMonth, endOfLastMonth)
                
            case .all:
                return (Date.distantPast, Date.distantFuture)
            }
        }
    }
    
    var filteredJobs: [JobSession] {
        let dateRange = selectedPeriod.dateRange
        var jobs = allJobs.filter { job in
            job.createdAt >= dateRange.start && job.createdAt < dateRange.end
        }
        
        // Filter by service type if selected
        if let serviceType = selectedServiceType {
            jobs = jobs.filter { $0.serviceType == serviceType }
        }
        
        // Filter by search text
        if !searchText.isEmpty {
            jobs = jobs.filter { job in
                job.clientName.localizedCaseInsensitiveContains(searchText) ||
                job.propertyAddress.localizedCaseInsensitiveContains(searchText) ||
                job.serviceType.rawValue.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return jobs
    }
    
    var analytics: JobAnalytics {
        return JobAnalytics(jobs: filteredJobs)
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Analytics summary
                analyticsHeader
                
                // Filters
                filtersSection
                
                // Jobs list
                jobsList
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Job History")
            .navigationBarItems(
                trailing: Button("Done") {
                    presentationMode.wrappedValue.dismiss()
                }
            )
        }
    }
    
    // MARK: - Analytics Header
    
    private var analyticsHeader: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                AnalyticsCard(
                    title: "Total Jobs",
                    value: "\(analytics.totalJobs)",
                    icon: "list.bullet",
                    color: .blue
                )
                
                AnalyticsCard(
                    title: "Total Hours",
                    value: String(format: "%.1f", analytics.totalHours),
                    icon: "clock.fill",
                    color: .orange
                )
                
                AnalyticsCard(
                    title: "Total Revenue",
                    value: String(format: "$%.0f", analytics.totalRevenue),
                    icon: "dollarsign.circle.fill",
                    color: .treeGreenLight
                )
                
                AnalyticsCard(
                    title: "Avg Job",
                    value: String(format: "%.1fh", analytics.averageJobDuration),
                    icon: "chart.bar.fill",
                    color: .purple
                )
                
                AnalyticsCard(
                    title: "Avg Rate",
                    value: String(format: "$%.0f/hr", analytics.averageHourlyRate),
                    icon: "banknote.fill",
                    color: .teal
                )
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 16)
        .background(Color.cardBackground)
    }
    
    // MARK: - Filters Section
    
    private var filtersSection: some View {
        VStack(spacing: 12) {
            // Time period picker
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(TimePeriod.allCases, id: \.self) { period in
                        FilterChip(
                            text: period.rawValue,
                            isSelected: selectedPeriod == period
                        ) {
                            selectedPeriod = period
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            
            // Service type filter
            if !ServiceType.allCases.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        FilterChip(
                            text: "All Services",
                            isSelected: selectedServiceType == nil
                        ) {
                            selectedServiceType = nil
                        }
                        
                        ForEach(ServiceType.allCases, id: \.self) { serviceType in
                            FilterChip(
                                text: serviceType.rawValue,
                                isSelected: selectedServiceType == serviceType
                            ) {
                                selectedServiceType = serviceType
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
        .padding(.vertical, 12)
        .background(Color.cardHeaderBackground)
    }
    
    // MARK: - Jobs List
    
    private var jobsList: some View {
        List {
            if filteredJobs.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "clock.badge.questionmark")
                        .font(.system(size: 48))
                        .foregroundColor(.textSecondary)
                    
                    Text("No jobs found")
                        .font(.headline)
                        .foregroundColor(.textSecondary)
                    
                    Text("Try adjusting your filters or time period")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 60)
                .listRowBackground(Color.clear)
            } else {
                ForEach(groupedJobs, id: \.key) { group in
                    Section(header: Text(group.key).font(.headline).foregroundColor(.textPrimary)) {
                        ForEach(group.value) { job in
                            JobHistoryRow(job: job)
                        }
                    }
                }
            }
        }
        .searchable(text: $searchText, prompt: "Search jobs...")
        .listStyle(PlainListStyle())
    }
    
    // MARK: - Grouped Jobs
    
    private var groupedJobs: [(key: String, value: [JobSession])] {
        let grouped = Dictionary(grouping: filteredJobs) { job in
            DateFormatter.dayFormatter.string(from: job.createdAt)
        }
        
        return grouped.sorted { first, second in
            guard let firstDate = DateFormatter.dayFormatter.date(from: first.key),
                  let secondDate = DateFormatter.dayFormatter.date(from: second.key) else {
                return first.key > second.key
            }
            return firstDate > secondDate
        }
    }
}

// MARK: - Analytics Card

struct AnalyticsCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
            
            Text(value)
                .font(.title2)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.textSecondary)
        }
        .frame(width: 100, height: 80)
        .background(Color.cardHeaderBackground)
        .cornerRadius(12)
    }
}

// MARK: - Filter Chip

struct FilterChip: View {
    let text: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.caption)
                .compatibleFontWeight(.medium)
                .foregroundColor(isSelected ? .white : .textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isSelected ? Color.treeGreenLight : Color.cardBackground)
                .cornerRadius(16)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Job History Row

struct JobHistoryRow: View {
    let job: JobSession
    @State private var showingDetail = false
    
    var body: some View {
        HStack(spacing: 12) {
            // Service icon
            Image(systemName: job.serviceType.sfSymbol)
                .font(.title3)
                .foregroundColor(.treeGreenLight)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(job.clientName)
                        .font(.subheadline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                    
                    if job.emergencyJob {
                        Text("EMERGENCY")
                            .font(.caption)
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.statusError)
                            .cornerRadius(6)
                    }
                }
                
                Text(job.serviceType.rawValue)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                
                if let nickname = job.propertyNickname, !nickname.isEmpty {
                    Text(nickname)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .italic()
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(job.formattedDuration)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                Text(String(format: "$%.0f", job.estimatedRevenue))
                    .font(.caption)
                    .foregroundColor(.treeGreenLight)
                
                Text(DateFormatter.timeFormatter.string(from: job.createdAt))
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture {
            showingDetail = true
        }
        .sheet(isPresented: $showingDetail) {
            JobDetailView(job: job)
        }
    }
}

// MARK: - Job Analytics

struct JobAnalytics {
    let jobs: [JobSession]
    
    var totalJobs: Int {
        jobs.count
    }
    
    var totalHours: Double {
        jobs.reduce(0) { $0 + $1.totalHours }
    }
    
    var totalRevenue: Double {
        jobs.reduce(0) { $0 + $1.estimatedRevenue }
    }
    
    var averageJobDuration: Double {
        guard !jobs.isEmpty else { return 0 }
        return totalHours / Double(jobs.count)
    }
    
    var averageHourlyRate: Double {
        guard totalHours > 0 else { return 0 }
        return totalRevenue / totalHours
    }
    
    var serviceBreakdown: [ServiceType: Int] {
        Dictionary(grouping: jobs, by: \.serviceType)
            .mapValues(\.count)
    }
    
    var topService: ServiceType? {
        serviceBreakdown.max(by: { $0.value < $1.value })?.key
    }
}

// MARK: - Job Detail View

struct JobDetailView: View {
    let job: JobSession
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Job Information")) {
                    InfoRow(label: "Job Number", value: job.jobNumber)
                    InfoRow(label: "Client", value: job.clientName)
                    InfoRow(label: "Service", value: job.serviceType.rawValue)
                    InfoRow(label: "Status", value: job.statusText)
                    
                    if job.emergencyJob {
                        HStack {
                            Text("Emergency Job")
                            Spacer()
                            Text("EMERGENCY")
                                .font(.caption)
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.statusError)
                                .cornerRadius(6)
                        }
                    }
                }
                
                Section(header: Text("Location")) {
                    InfoRow(label: "Address", value: job.propertyAddress)
                    
                    if let nickname = job.propertyNickname, !nickname.isEmpty {
                        InfoRow(label: "Location", value: nickname)
                    }
                }
                
                Section(header: Text("Time Tracking")) {
                    if let startTime = job.startTime {
                        InfoRow(label: "Started", value: DateFormatter.fullFormatter.string(from: startTime))
                    }
                    
                    if let endTime = job.endTime {
                        InfoRow(label: "Completed", value: DateFormatter.fullFormatter.string(from: endTime))
                    }
                    
                    InfoRow(label: "Duration", value: job.formattedDuration)
                    InfoRow(label: "Estimated", value: String(format: "%.1f hours", job.estimatedDuration))
                    
                    if job.isOverEstimate {
                        HStack {
                            Text("Over Estimate")
                                .foregroundColor(.statusWarning)
                            Spacer()
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.statusWarning)
                        }
                    }
                }
                
                Section(header: Text("Financial")) {
                    InfoRow(label: "Hourly Rate", value: String(format: "$%.0f/hour", job.hourlyRate))
                    InfoRow(label: "Total Revenue", value: String(format: "$%.2f", job.estimatedRevenue))
                    
                    if job.totalHours > job.estimatedDuration {
                        let overageHours = job.totalHours - job.estimatedDuration
                        let overageRevenue = overageHours * job.hourlyRate
                        InfoRow(label: "Overage", value: String(format: "+$%.2f", overageRevenue))
                    }
                }
                
                if let notes = job.notes, !notes.isEmpty {
                    Section(header: Text("Notes")) {
                        Text(notes)
                            .foregroundColor(.textPrimary)
                    }
                }
            }
            .navigationTitle("Job Details")
            .navigationBarItems(
                trailing: Button("Done") {
                    presentationMode.wrappedValue.dismiss()
                }
            )
        }
    }
}

// MARK: - Date Formatters

extension DateFormatter {
    static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter
    }()
    
    static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter
    }()
    
    static let fullFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}

// MARK: - Preview

struct JobHistoryView_Previews: PreviewProvider {
    static var previews: some View {
        JobHistoryView()
            .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
    }
} 