import SwiftUI
import CoreData

struct ProjectTimeReportView: View {
    let project: Project
    @Environment(\.presentationMode) var presentationMode
    @ObservedObject var fieldManager = FieldIntelligenceManager.shared
    
    @State private var report: ProjectTimeReport?
    @State private var showingExportSheet = false
    @State private var exportedData: [String: Any] = [:]
    
    var body: some View {
        NavigationView {
            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 20) {
                    if let report = report {
                        // Summary Cards
                        summaryCardsView(report: report)
                        
                        // Task Category Breakdown
                        taskCategoryBreakdownView(report: report)
                        
                        // Employee Breakdown
                        employeeBreakdownView(report: report)
                        
                        // Production Analysis
                        productionAnalysisView(report: report)
                        
                        // AI Training Data Preview
                        aiDataPreviewView(report: report)
                        
                    } else {
                        // Loading or no data
                        VStack(spacing: 16) {
                            Image(systemName: "clock.badge.questionmark")
                                .font(.system(size: 48))
                                .foregroundColor(.gray)
                            
                            Text("No time data available")
                                .font(.headline)
                                .foregroundColor(.secondary)
                            
                            Text("Start tracking time to see analytics here")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                    }
                }
                .padding()
            }
            .navigationTitle("Project Report")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .overlay(
                VStack {
                    HStack {
                        Button("Done") {
                            presentationMode.wrappedValue.dismiss()
                        }
                        .foregroundColor(.treeGreenLight)
                        .padding(.leading)
                        
                        Spacer()
                        
                        if report != nil {
                            Button("Export") {
                                exportData()
                            }
                            .foregroundColor(.treeGreenLight)
                            .padding(.trailing)
                        }
                    }
                    .padding(.top, 8)
                    Spacer()
                }
            )
            .onAppear {
                loadReport()
            }
            .sheet(isPresented: $showingExportSheet) {
                ExportDataView(data: exportedData)
            }
        }
    }
    
    // MARK: - Summary Cards
    
    private func summaryCardsView(report: ProjectTimeReport) -> some View {
        VStack(spacing: 16) {
            Text("Project Overview")
                .font(.headline)
                .foregroundColor(.primary)
            
            HStack(spacing: 16) {
                SummaryCard(
                    title: "Total Hours",
                    value: String(format: "%.1f", report.totalHours),
                    subtitle: "across all tasks",
                    color: .treeGreenLight
                )
                
                SummaryCard(
                    title: "Employees",
                    value: "\(report.uniqueEmployees.count)",
                    subtitle: "active on project",
                    color: .blue
                )
            }
            
            HStack(spacing: 16) {
                SummaryCard(
                    title: "Task Types",
                    value: "\(report.taskCategories.count)",
                    subtitle: "categories used",
                    color: .orange
                )
                
                SummaryCard(
                    title: "Labor Cost",
                    value: "$\(String(format: "%.0f", report.totalLaborCost))",
                    subtitle: "estimated total",
                    color: .purple
                )
            }
        }
    }
    
    // MARK: - Task Category Breakdown
    
    private func taskCategoryBreakdownView(report: ProjectTimeReport) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Time by Task Category")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(spacing: 12) {
                ForEach(Array(report.taskCategoryBreakdown.sorted { $0.value > $1.value }), id: \.key) { category, hours in
                    TaskCategoryRow(
                        category: category,
                        hours: hours,
                        percentage: report.taskCategoryPercentages[category] ?? 0,
                        totalHours: report.totalHours
                    )
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // MARK: - Employee Breakdown
    
    private func employeeBreakdownView(report: ProjectTimeReport) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Time by Employee")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(spacing: 12) {
                ForEach(Array(report.employeeBreakdown.sorted { $0.value > $1.value }), id: \.key) { employee, hours in
                    EmployeeTimeRow(
                        employeeName: employee,
                        hours: hours,
                        percentage: (hours / report.totalHours) * 100
                    )
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // MARK: - Production Analysis
    
    private func productionAnalysisView(report: ProjectTimeReport) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Production Analysis")
                .font(.headline)
                .foregroundColor(.primary)
            
            HStack(spacing: 16) {
                ProductionMetricCard(
                    title: "Production Work",
                    value: String(format: "%.1f%%", report.productionPercentage),
                    subtitle: String(format: "%.1f hours", report.productionHours),
                    color: .green
                )
                
                ProductionMetricCard(
                    title: "Support Work",
                    value: String(format: "%.1f%%", report.supportPercentage),
                    subtitle: String(format: "%.1f hours", report.supportHours),
                    color: .orange
                )
            }
            
            // Production efficiency indicator
            ProgressView(value: report.productionPercentage / 100.0) {
                HStack {
                    Text("Production Efficiency")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text("\(String(format: "%.1f", report.productionPercentage))%")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.treeGreenLight)
                }
            }
            .progressViewStyle(LinearProgressViewStyle(tint: .treeGreenLight))
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // MARK: - AI Data Preview
    
    private func aiDataPreviewView(report: ProjectTimeReport) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("AI Training Data")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 8) {
                DataPreviewRow(title: "Time Entries", value: "\(report.timeEntries.count)")
                DataPreviewRow(title: "Avg Task Duration", value: String(format: "%.1f min", (report.timeEntries.reduce(0) { $0 + $1.duration } / Double(report.timeEntries.count)) / 60.0))
                DataPreviewRow(title: "Location Points", value: "\(report.timeEntries.filter { $0.startLatitude != 0 }.count)")
                DataPreviewRow(title: "Task Switches", value: "\((report.efficiencyMetrics["total_task_switches"] as? Int) ?? 0)")
            }
            
            Button("Export Training Data") {
                exportData()
            }
            .foregroundColor(.treeGreenLight)
            .font(.caption)
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // MARK: - Data Loading
    
    private func loadReport() {
        report = fieldManager.generateProjectReport(for: project)
    }
    
    private func exportData() {
        exportedData = fieldManager.exportTrainingData(for: project)
        showingExportSheet = true
    }
}

// MARK: - Supporting Views

struct SummaryCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            Text(subtitle)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

struct TaskCategoryRow: View {
    let category: String
    let hours: Double
    let percentage: Double
    let totalHours: Double
    
    // Convert raw category string to human-readable format
    private var displayName: String {
        if let taskCategory = TaskCategory(rawValue: category) {
            return taskCategory.rawValue // This is already human-readable
        }
        return category // Fallback to raw string
    }
    
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(displayName)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text("\(String(format: "%.1f", hours))h")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.treeGreenLight)
                
                Text("(\(String(format: "%.1f", percentage))%)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            ProgressView(value: hours / totalHours)
                .progressViewStyle(LinearProgressViewStyle(tint: .treeGreenLight))
                .scaleEffect(y: 0.5)
        }
    }
}

struct EmployeeTimeRow: View {
    let employeeName: String
    let hours: Double
    let percentage: Double
    
    var body: some View {
        HStack {
            Text(employeeName)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            Spacer()
            
            Text("\(String(format: "%.1f", hours))h")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.blue)
            
            Text("(\(String(format: "%.1f", percentage))%)")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

struct ProductionMetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            Text(subtitle)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

struct DataPreviewRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.primary)
        }
    }
}

struct ExportDataView: View {
    let data: [String: Any]
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("AI Training Data Export")
                        .font(.headline)
                        .padding()
                    
                    Text("This data can be used to train AI models for:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("• Task duration estimation")
                        Text("• Crew efficiency optimization")
                        Text("• Project cost prediction")
                        Text("• Resource allocation planning")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
                    
                    Divider()
                    
                    Text("Data Summary:")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .padding(.horizontal)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(data.keys.sorted()), id: \.self) { key in
                            HStack {
                                Text(key.replacingOccurrences(of: "_", with: " ").capitalized)
                                    .font(.caption)
                                
                                Spacer()
                                
                                Text("\(data[key] ?? "N/A")")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    Spacer()
                }
            }
            .navigationTitle("Export Data")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.treeGreenLight)
                }
            }
        }
    }
}

// MARK: - Preview

struct ProjectTimeReportView_Previews: PreviewProvider {
    static var previews: some View {
        ProjectTimeReportPreviewContent()
    }
}

private struct ProjectTimeReportPreviewContent: View {
    let project: Project
    
    init() {
        let context = PersistenceController.preview.container.viewContext
        
        let proj = Project(context: context)
        proj.name = "Oak Tree Removal Project"
        proj.id = UUID()
        self.project = proj
    }
    
    var body: some View {
        ProjectTimeReportView(project: project)
            .preferredColorScheme(.dark)
    }
} 