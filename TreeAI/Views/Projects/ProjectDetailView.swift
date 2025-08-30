import SwiftUI
import CoreData

struct ProjectDetailView: View {
    let project: Project
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @State private var showingSitePlanning = false
    
    @FetchRequest var timeEntries: FetchedResults<TimeEntry>
    
    init(project: Project) {
        self.project = project
        _timeEntries = FetchRequest(
            entity: TimeEntry.entity(),
            sortDescriptors: [NSSortDescriptor(keyPath: \TimeEntry.startTime, ascending: false)],
            predicate: NSPredicate(format: "project == %@", project)
        )
    }
    
    // Calculate total time worked
    private var totalTimeWorked: TimeInterval {
        timeEntries.compactMap { entry in
            guard let end = entry.endTime else { return nil }
            return end.timeIntervalSince(entry.startTime)
        }.reduce(0, +)
    }
    
    // Get business settings for billing calculation
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \BusinessSettings.createdAt, ascending: true)]
    ) private var businessSettings: FetchedResults<BusinessSettings>
    
    private var defaultBusinessSettings: BusinessSettings? {
        businessSettings.first
    }
    
    // Calculate total employee costs
    private var totalEmployeeCosts: Double {
        let hours = totalTimeWorked / 3600
        let employeeCostRate = project.loadout?.personnelCostPerHour ?? 85.0
        return hours * employeeCostRate
    }
    
    // Calculate total equipment costs  
    private var totalEquipmentCosts: Double {
        let hours = totalTimeWorked / 3600
        let equipmentCostRate = project.loadout?.equipmentCostPerHour ?? 40.0
        return hours * equipmentCostRate
    }
    
    // Calculate total costs
    private var totalCosts: Double {
        return totalEmployeeCosts + totalEquipmentCosts
    }
    
    // Calculate total earnings based on billing type
    private var totalEarnings: Double {
        let hours = totalTimeWorked / 3600
        
        guard let settings = defaultBusinessSettings else {
            // Fallback calculation using loadout billing rate
            let billingRate = project.loadout?.recommendedBillingRate ?? project.loadout?.billingRateWithMarkup ?? 255.0
            return hours * billingRate
        }
        
        return settings.calculateEarnings(
            timeWorked: totalTimeWorked,
            contractAmount: project.contractAmount,
            loadoutBillingRate: project.loadout?.recommendedBillingRate ?? project.loadout?.billingRateWithMarkup ?? 255.0
        )
    }
    
    // Calculate profit
    private var totalProfit: Double {
        return totalEarnings - totalCosts
    }
    
    private func formatDuration(_ timeInterval: TimeInterval) -> String {
        let hours = Int(timeInterval) / 3600
        let minutes = Int(timeInterval) % 3600 / 60
        return String(format: "%dh %02dm", hours, minutes)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .short
        return formatter.string(from: date)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Basic Project Information
                VStack(alignment: .leading, spacing: 12) {
                    Text("Project Details")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    HStack {
                        Text("Name:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(project.name)
                            .fontWeight(.medium)
                    }
                    
                    HStack {
                        Text("Project Number:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(project.projectNumber)
                            .fontWeight(.medium)
                    }
                    
                    HStack {
                        Text("Status:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(project.projectPhase)
                            .fontWeight(.medium)
                    }
                    
                    if let description = project.projectDescription {
                        HStack {
                            Text("Description:")
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(description)
                                .fontWeight(.medium)
                        }
                    }
                    
                    HStack {
                        Text("Contract Amount:")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("$\(String(format: "%.2f", project.contractAmount))")
                            .fontWeight(.medium)
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(10)
                
                // Site Planning Section
                if project.hasSitePlan {
                    sitePlanSummaryCard
                } else {
                    createSitePlanCard
                }
                
                // Time Summary and Financial Breakdown
                if !timeEntries.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Time Summary")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        // Time Information
                        VStack(spacing: 8) {
                            HStack {
                                Text("Total Time Worked:")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(formatDuration(totalTimeWorked))
                                    .fontWeight(.medium)
                                    .foregroundColor(.green)
                            }
                            
                            HStack {
                                Text("Total Sessions:")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("\(timeEntries.count)")
                                    .fontWeight(.medium)
                            }
                        }
                        
                        Divider()
                        
                        // Financial Breakdown
                        Text("Financial Breakdown")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        VStack(spacing: 8) {
                            // Earnings
                            HStack {
                                Text("Total Earnings:")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("$\(String(format: "%.2f", totalEarnings))")
                                    .fontWeight(.medium)
                                    .foregroundColor(.blue)
                            }
                            
                            // Costs Breakdown
                            HStack {
                                Text("Employee Costs:")
                                    .foregroundColor(.secondary)
                                    .font(.subheadline)
                                Spacer()
                                Text("$\(String(format: "%.2f", totalEmployeeCosts))")
                                    .fontWeight(.medium)
                                    .foregroundColor(.orange)
                                    .font(.subheadline)
                            }
                            
                            HStack {
                                Text("Equipment Costs:")
                                    .foregroundColor(.secondary)
                                    .font(.subheadline)
                                Spacer()
                                Text("$\(String(format: "%.2f", totalEquipmentCosts))")
                                    .fontWeight(.medium)
                                    .foregroundColor(.orange)
                                    .font(.subheadline)
                            }
                            
                            HStack {
                                Text("Total Costs:")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("$\(String(format: "%.2f", totalCosts))")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.red)
                            }
                            
                            Divider()
                            
                            // Profit
                            HStack {
                                Text("Net Profit:")
                                    .foregroundColor(.primary)
                                    .fontWeight(.semibold)
                                Spacer()
                                Text("$\(String(format: "%.2f", totalProfit))")
                                    .fontWeight(.bold)
                                    .foregroundColor(totalProfit >= 0 ? .green : .red)
                            }
                            
                            // Forestry Mulching Production Rate KPI
                            if let productionRate = project.forestryMulchingProductionRate,
                               let summary = project.forestryMulchingSummary {
                                Divider()
                                
                                Text("Forestry Mulching Performance")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.treeGreenLight)
                                
                                VStack(spacing: 8) {
                                    HStack {
                                        Text("Production Rate:")
                                            .foregroundColor(.secondary)
                                        Spacer()
                                        Text("\(String(format: "%.1f", productionRate)) I-A/h")
                                            .fontWeight(.medium)
                                            .foregroundColor(.treeGreenLight)
                                    }
                                    
                                    HStack {
                                        Text("Work Completed:")
                                            .foregroundColor(.secondary)
                                            .font(.subheadline)
                                        Spacer()
                                        Text(summary)
                                            .fontWeight(.medium)
                                            .foregroundColor(.textPrimary)
                                            .font(.subheadline)
                                    }
                                    
                                    HStack {
                                        Text("Total Mulching Time:")
                                            .foregroundColor(.secondary)
                                            .font(.subheadline)
                                        Spacer()
                                        Text(formatDuration(totalTimeWorked))
                                            .fontWeight(.medium)
                                            .foregroundColor(.textPrimary)
                                            .font(.subheadline)
                                    }
                                }
                            }
                            
                            // Billing Information
                            if let settings = defaultBusinessSettings {
                                HStack {
                                    Text("Billing Type:")
                                        .foregroundColor(.secondary)
                                        .font(.caption)
                                    Spacer()
                                    Text(settings.billingType.displayName)
                                        .fontWeight(.medium)
                                        .foregroundColor(.secondary)
                                        .font(.caption)
                                }
                            }
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                }
                
                // Proposal vs Actual Comparison (if project came from proposal)
                if let proposal = project.proposal {
                    proposalComparisonSection(proposal: proposal)
                }
                
                // Time Tracking History
                if !timeEntries.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Time Tracking History")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        LazyVStack(spacing: 8) {
                            ForEach(timeEntries, id: \.objectID) { entry in
                                TimeEntryRow(entry: entry)
                            }
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "clock")
                            .font(.system(size: 40))
                            .foregroundColor(.gray)
                        Text("No Time Tracked Yet")
                            .font(.headline)
                            .foregroundColor(.gray)
                        Text("Start tracking time to see your sessions here")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                }
                
                Spacer()
            }
            .padding()
        }
        .navigationTitle(project.name)
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showingSitePlanning) {
            SitePlanningView(project: project)
        }
    }
    
    // MARK: - Site Planning Views
    
    private var createSitePlanCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "map")
                    .foregroundColor(.treeGreenLight)
                    .font(.title2)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Site Planning")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    Text("Create a detailed site plan with measurements, tree locations, and hazard mapping")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
            }
            
            Button {
                showingSitePlanning = true
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Create Site Plan")
                        .fontWeight(.medium)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.treeGreenLight)
                .cornerRadius(8)
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 2)
    }
    
    private var sitePlanSummaryCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "map.fill")
                    .foregroundColor(.treeGreenLight)
                    .font(.title2)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Site Plan")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    if let summary = project.sitePlanSummary {
                        Text("\(summary.totalAnnotations) annotations • \(summary.formattedArea) measured")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                    }
                }
                
                Spacer()
                
                Button {
                    showingSitePlanning = true
                } label: {
                    Text("View")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.treeGreenLight)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.treeGreenLight.opacity(0.1))
                        .cornerRadius(8)
                }
            }
            
            if let summary = project.sitePlanSummary {
                HStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(summary.treeCount)")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.green)
                        Text("Trees")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(summary.hazardCount)")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.orange)
                        Text("Hazards")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(summary.formattedArea)
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.purple)
                        Text("Area")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(String(format: "%.0f ft", summary.totalMeasuredDistance * 3.28084))
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.blue)
                        Text("Distance")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    Spacer()
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 2)
    }
    
    // MARK: - Proposal Comparison Section
    @ViewBuilder
    private func proposalComparisonSection(proposal: Proposal) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Estimate vs Actual Performance")
                .font(.title2)
                .compatibleFontWeight(.bold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                // Time Performance
                timePerformanceCard(proposal: proposal)
                
                // Financial Performance
                financialPerformanceCard(proposal: proposal)
                
                // Accuracy Insights
                accuracyInsightsCard(proposal: proposal)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
    
    @ViewBuilder
    private func timePerformanceCard(proposal: Proposal) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "clock.fill")
                    .foregroundColor(.statusInfo)
                Text("Time Analysis")
                    .font(.headline)
                    .compatibleFontWeight(.semibold)
                Spacer()
            }
            
            let actualHours = totalTimeWorked / 3600
            let estimatedHours = project.estimatedDuration
            let timeVariance = actualHours - estimatedHours
            let timeVariancePercent = estimatedHours > 0 ? (timeVariance / estimatedHours) * 100 : 0
            
            VStack(spacing: 8) {
                PerformanceRow(
                    label: "Estimated Duration",
                    estimatedValue: "\(String(format: "%.1f", estimatedHours))h",
                    actualValue: "\(String(format: "%.1f", actualHours))h",
                    isPositiveVariance: timeVariance <= 0
                )
                
                PerformanceRow(
                    label: "Travel Time",
                    estimatedValue: "\(String(format: "%.1f", proposal.estimatedTravelTimeHours))h",
                    actualValue: "Track travel",
                    isPositiveVariance: nil
                )
            }
            
            // Time Variance Summary
            HStack {
                Text("Time Variance:")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                Spacer()
                
                Text("\(timeVariance >= 0 ? "+" : "")\(String(format: "%.1f", timeVariance))h (\(String(format: "%.0f", timeVariancePercent))%)")
                    .font(.subheadline)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(timeVariance <= 0 ? .statusSuccess : .statusError)
            }
            .padding(.top, 8)
        }
        .padding(16)
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
    
    @ViewBuilder
    private func financialPerformanceCard(proposal: Proposal) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "dollarsign.circle.fill")
                    .foregroundColor(.treeGreenLight)
                Text("Financial Analysis")
                    .font(.headline)
                    .compatibleFontWeight(.semibold)
                Spacer()
            }
            
            let estimatedProfit = proposal.proposalTotal - proposal.calculatedSubtotal
            let actualProfit = totalProfit
            
            VStack(spacing: 8) {
                PerformanceRow(
                    label: "Revenue",
                    estimatedValue: "$\(String(format: "%.0f", proposal.proposalTotal))",
                    actualValue: "$\(String(format: "%.0f", totalEarnings))",
                    isPositiveVariance: totalEarnings >= proposal.proposalTotal
                )
                
                PerformanceRow(
                    label: "Total Costs",
                    estimatedValue: "$\(String(format: "%.0f", proposal.calculatedSubtotal))",
                    actualValue: "$\(String(format: "%.0f", totalCosts))",
                    isPositiveVariance: totalCosts <= proposal.calculatedSubtotal
                )
                
                PerformanceRow(
                    label: "Profit",
                    estimatedValue: "$\(String(format: "%.0f", estimatedProfit))",
                    actualValue: "$\(String(format: "%.0f", actualProfit))",
                    isPositiveVariance: actualProfit >= estimatedProfit
                )
            }
            
            Divider()
                .background(Color.borderGray)
            
            // Profit Margin Comparison
            let estimatedMargin = proposal.proposalTotal > 0 ? (estimatedProfit / proposal.proposalTotal) * 100 : 0
            let actualMargin = totalEarnings > 0 ? (actualProfit / totalEarnings) * 100 : 0
            
            HStack {
                Text("Profit Margin:")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Est: \(String(format: "%.1f", estimatedMargin))% → Act: \(String(format: "%.1f", actualMargin))%")
                        .font(.subheadline)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(actualMargin >= estimatedMargin ? .statusSuccess : .statusWarning)
                    
                    Text("\(actualMargin >= estimatedMargin ? "+" : "")\(String(format: "%.1f", actualMargin - estimatedMargin))%")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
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
    }
    
    @ViewBuilder
    private func accuracyInsightsCard(proposal: Proposal) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .foregroundColor(.statusWarning)
                Text("Estimation Insights")
                    .font(.headline)
                    .compatibleFontWeight(.semibold)
                Spacer()
            }
            
            let actualHours = totalTimeWorked / 3600
            let estimatedHours = project.estimatedDuration
            let timeAccuracy = estimatedHours > 0 ? (1 - abs(actualHours - estimatedHours) / estimatedHours) * 100 : 0
            
            let estimatedProfit = proposal.proposalTotal - proposal.calculatedSubtotal
            let profitAccuracy = estimatedProfit > 0 ? (1 - abs(totalProfit - estimatedProfit) / abs(estimatedProfit)) * 100 : 0
            
            VStack(spacing: 12) {
                // Accuracy Metrics
                HStack(spacing: 16) {
                    AccuracyMetric(
                        title: "Time Accuracy",
                        percentage: max(0, timeAccuracy),
                        color: timeAccuracy >= 80 ? .statusSuccess : timeAccuracy >= 60 ? .statusWarning : .statusError
                    )
                    
                    AccuracyMetric(
                        title: "Profit Accuracy",
                        percentage: max(0, profitAccuracy),
                        color: profitAccuracy >= 80 ? .statusSuccess : profitAccuracy >= 60 ? .statusWarning : .statusError
                    )
                }
                
                Divider()
                    .background(Color.borderGray)
                
                // Key Learnings
                VStack(alignment: .leading, spacing: 6) {
                    Text("Key Learnings:")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textSecondary)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        if timeAccuracy < 80 {
                            InsightRow(
                                icon: "clock.arrow.circlepath",
                                text: "Improve time estimation for \(proposal.dbhPackageInches)\" DBH projects",
                                color: .statusWarning
                            )
                        }
                        
                        if profitAccuracy < 80 {
                            InsightRow(
                                icon: "dollarsign.arrow.circlepath",
                                text: "Review cost estimation for \(String(format: "%.1f", proposal.projectSizeAcres)) acre sites",
                                color: .statusInfo
                            )
                        }
                        
                        if timeAccuracy >= 80 && profitAccuracy >= 80 {
                            InsightRow(
                                icon: "checkmark.circle.fill",
                                text: "Excellent estimation accuracy! Apply this methodology to future proposals",
                                color: .statusSuccess
                            )
                        }
                    }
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
    }
}


struct TimeEntryRow: View {
    let entry: TimeEntry
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
    
    private func formatDuration(_ entry: TimeEntry) -> String {
        if entry.endTime == nil { return "In Progress" }
        
        // Use the stored duration from the time entry (calculated when stopped)
        let duration = entry.duration
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        return String(format: "%dh %02dm", hours, minutes)
    }
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading) {
                    Text(formatDate(entry.startTime))
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    // Show task category name (new system uses taskId)
                    if let taskId = entry.taskId, let taskCategory = TaskCategory(rawValue: taskId) {
                        Text(taskCategory.rawValue)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else if let task = entry.task {
                        // Fallback for old system
                        Text(task.name)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else if let notes = entry.notes, !notes.isEmpty {
                        Text(notes)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    HStack {
                        Text(formatTime(entry.startTime))
                        Text("-")
                        if let endTime = entry.endTime {
                            Text(formatTime(endTime))
                        } else {
                            Text("In Progress")
                                .foregroundColor(.orange)
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    
                    Text(formatDuration(entry))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(entry.endTime == nil ? .orange : .green)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color(.systemBackground))
        .cornerRadius(8)
    }
}

// MARK: - Overview Tab

struct OverviewTab: View {
    let project: Project
    
    private func formatDate(_ date: Date?) -> String {
        guard let date = date else { return "Not started" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Project Info Card
                SectionCard(title: "Project Information", icon: "info.circle.fill") {
                    VStack(spacing: 12) {
                        InfoRow(label: "Status", value: project.projectPhase)
                        InfoRow(label: "Started", value: formatDate(project.startedAt))
                        InfoRow(label: "Duration", value: "\(Int(project.estimatedDuration)) hours")
                        if let customer = project.clientName {
                            InfoRow(label: "Customer", value: customer)
                        }
                        if let address = project.destinationAddress {
                            InfoRow(label: "Address", value: address)
                        }
                    }
                }
                
                // Progress Card
                SectionCard(title: "Progress", icon: "chart.bar.fill") {
                    VStack(spacing: 12) {
                        InfoRow(label: "Hours Worked", value: String(format: "%.1f", project.totalHours))
                        InfoRow(label: "Estimated Hours", value: String(format: "%.0f", project.estimatedDuration))
                        
                        let progress = project.estimatedDuration > 0 ? project.totalHours / project.estimatedDuration : 0
                        
                        HStack {
                            Text("Completion")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(Int(progress * 100))%")
                                .font(.subheadline)
                                .compatibleFontWeight(.medium)
                        }
                        
                        ProgressView(value: min(progress, 1.0))
                            .progressViewStyle(LinearProgressViewStyle(tint: .green))
                    }
                }
                
                // Financial Overview
                SectionCard(title: "Financial Overview", icon: "dollarsign.circle.fill") {
                    VStack(spacing: 12) {
                        InfoRow(label: "Contract Amount", value: String(format: "$%.2f", project.contractAmount))
                        InfoRow(label: "Actual Cost", value: String(format: "$%.2f", project.actualTotalCost))
                        InfoRow(label: "Current Margin", value: String(format: "%.1f%%", project.profitMargin * 100))
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - Equipment Tab

struct EquipmentTab: View {
    let project: Project
    @Environment(\.managedObjectContext) private var viewContext
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                SectionCard(title: "Equipment", icon: "hammer.fill") {
                    VStack(spacing: 12) {
                        Text("Equipment assignments will be shown here")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .padding()
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - Tasks Tab

struct TasksTab: View {
    let project: Project
    let tasks: [ProjectTask]
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                SectionCard(title: "Tasks", icon: "list.bullet") {
                    VStack(spacing: 12) {
                        if tasks.isEmpty {
                            Text("No tasks created yet")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding()
                        } else {
                            ForEach(tasks, id: \.id) { task in
                                TaskRow(task: task)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - Financials Tab

struct FinancialsTab: View {
    let project: Project
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                SectionCard(title: "Cost Breakdown", icon: "chart.pie.fill") {
                    VStack(spacing: 12) {
                        InfoRow(label: "Personnel Cost", value: String(format: "$%.2f", project.actualPersonnelCost))
                        InfoRow(label: "Equipment Cost", value: String(format: "$%.2f", project.actualEquipmentCost))
                        InfoRow(label: "Transport Cost", value: String(format: "$%.2f", project.actualTransportCost))
                        Divider()
                        InfoRow(label: "Total Cost", value: String(format: "$%.2f", project.actualTotalCost))
                    }
                }
                
                SectionCard(title: "Revenue & Margin", icon: "dollarsign.circle") {
                    VStack(spacing: 12) {
                        InfoRow(label: "Contract Value", value: String(format: "$%.2f", project.contractAmount))
                        InfoRow(label: "Expected Profit", value: String(format: "$%.2f", project.contractAmount - project.actualTotalCost))
                        InfoRow(label: "Profit Margin", value: String(format: "%.1f%%", project.profitMargin * 100))
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - Supporting Components

struct SectionCard<Content: View>: View {
    let title: String
    let icon: String
    let content: Content
    
    init(title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.treeGreenLight)
                    .font(.title2)
                
                Text(title)
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                Spacer()
            }
            
            content
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 2)
    }
}

struct TaskRow: View {
    let task: ProjectTask
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(task.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if let description = task.taskDescription, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(Int(task.estimatedHours))h")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.blue)
                
                Text("Category: \(task.category)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Proposal Comparison Supporting Views

struct PerformanceRow: View {
    let label: String
    let estimatedValue: String
    let actualValue: String
    let isPositiveVariance: Bool?
    
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(label)
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                Spacer()
            }
            
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Estimated")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                    Text(estimatedValue)
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.statusInfo)
                }
                
                Image(systemName: "arrow.right")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Actual")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                    
                    HStack(spacing: 4) {
                        Text(actualValue)
                            .font(.subheadline)
                            .compatibleFontWeight(.medium)
                            .foregroundColor(.textPrimary)
                        
                        if let isPositive = isPositiveVariance {
                            Image(systemName: isPositive ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundColor(isPositive ? .statusSuccess : .statusWarning)
                        }
                    }
                }
                
                Spacer()
            }
        }
        .padding(.vertical, 4)
    }
}

struct AccuracyMetric: View {
    let title: String
    let percentage: Double
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.caption)
                .compatibleFontWeight(.medium)
                .foregroundColor(.textSecondary)
            
            ZStack {
                Circle()
                    .stroke(Color.borderGray, lineWidth: 3)
                    .frame(width: 50, height: 50)
                
                Circle()
                    .trim(from: 0, to: percentage / 100)
                    .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 50, height: 50)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 1.0), value: percentage)
                
                Text("\(Int(percentage))%")
                    .font(.caption)
                    .compatibleFontWeight(.bold)
                    .foregroundColor(color)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct InsightRow: View {
    let icon: String
    let text: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(color)
                .frame(width: 16)
            
            Text(text)
                .font(.caption)
                .foregroundColor(.textPrimary)
                .multilineTextAlignment(.leading)
            
            Spacer()
        }
    }
}


