import Foundation
import CoreData

/// Comprehensive time tracking report for a project
struct ProjectTimeReport {
    let project: Project
    let timeEntries: [TimeEntry]
    let generatedAt: Date
    
    init(project: Project, timeEntries: [TimeEntry]) {
        self.project = project
        self.timeEntries = timeEntries
        self.generatedAt = Date()
    }
    
    // MARK: - Basic Metrics
    
    var totalHours: Double {
        return timeEntries.reduce(0) { total, entry in
            return total + (entry.duration / 3600.0)
        }
    }
    
    var totalMinutes: Double {
        return timeEntries.reduce(0) { total, entry in
            return total + (entry.duration / 60.0)
        }
    }
    
    var uniqueEmployees: [Employee] {
        let employees = timeEntries.compactMap { $0.employee }
        return Array(Set(employees))
    }
    
    var taskCategories: [TaskCategory] {
        let categories: [TaskCategory] = timeEntries.compactMap { entry in
            guard let taskId = entry.taskId else { return nil }
            return TaskCategory(rawValue: taskId)
        }
        return Array(Set(categories))
    }
    
    // MARK: - Task Category Breakdown
    
    var taskCategoryBreakdown: [String: Double] {
        var breakdown: [String: Double] = [:]
        
        for entry in timeEntries {
            guard let taskId = entry.taskId else { continue }
            let hours = entry.duration / 3600.0
            breakdown[taskId, default: 0] += hours
        }
        
        return breakdown
    }
    
    var taskCategoryPercentages: [String: Double] {
        let breakdown = taskCategoryBreakdown
        let total = totalHours
        
        guard total > 0 else { return [:] }
        
        return breakdown.mapValues { hours in
            return (hours / total) * 100
        }
    }
    
    // MARK: - Employee Breakdown
    
    var employeeBreakdown: [String: Double] {
        var breakdown: [String: Double] = [:]
        
        for entry in timeEntries {
            guard let employee = entry.employee else { continue }
            let hours = entry.duration / 3600.0
            breakdown[employee.fullName, default: 0] += hours
        }
        
        return breakdown
    }
    
    var employeeTaskBreakdown: [String: [String: Double]] {
        var breakdown: [String: [String: Double]] = [:]
        
        for entry in timeEntries {
            guard let employee = entry.employee,
                  let taskId = entry.taskId else { continue }
            
            let employeeName = employee.fullName
            let hours = entry.duration / 3600.0
            
            if breakdown[employeeName] == nil {
                breakdown[employeeName] = [:]
            }
            
            breakdown[employeeName]?[taskId, default: 0] += hours
        }
        
        return breakdown
    }
    
    // MARK: - Production Analysis
    
    var productionHours: Double {
        return timeEntries.reduce(0) { total, entry in
            guard let taskId = entry.taskId,
                  let category = TaskCategory(rawValue: taskId),
                  category.isProduction else { return total }
            
            return total + (entry.duration / 3600.0)
        }
    }
    
    var supportHours: Double {
        return totalHours - productionHours
    }
    
    var productionPercentage: Double {
        guard totalHours > 0 else { return 0 }
        return (productionHours / totalHours) * 100
    }
    
    var supportPercentage: Double {
        return 100 - productionPercentage
    }
    
    // MARK: - Efficiency Metrics
    
    var efficiencyMetrics: [String: Any] {
        return [
            "production_ratio": productionPercentage / 100.0,
            "avg_task_duration_hours": averageTaskDuration / 3600.0,
            "total_task_switches": taskSwitches,
            "employees_utilization": employeeUtilization,
            "geographic_spread": geographicSpread
        ]
    }
    
    private var averageTaskDuration: TimeInterval {
        guard !timeEntries.isEmpty else { return 0 }
        return timeEntries.reduce(0) { $0 + $1.duration } / Double(timeEntries.count)
    }
    
    private var taskSwitches: Int {
        var switches = 0
        var lastTaskByEmployee: [String: String] = [:]
        
        let sortedEntries = timeEntries.sorted { $0.startTime < $1.startTime }
        
        for entry in sortedEntries {
            guard let employee = entry.employee,
                  let taskId = entry.taskId else { continue }
            
            let employeeName = employee.fullName
            
            if let lastTask = lastTaskByEmployee[employeeName],
               lastTask != taskId {
                switches += 1
            }
            
            lastTaskByEmployee[employeeName] = taskId
        }
        
        return switches
    }
    
    private var employeeUtilization: [String: Double] {
        let breakdown = employeeBreakdown
        let maxHours = breakdown.values.max() ?? 0
        
        guard maxHours > 0 else { return [:] }
        
        return breakdown.mapValues { hours in
            return hours / maxHours
        }
    }
    
    private var geographicSpread: Double {
        let locations = timeEntries.compactMap { entry -> CLLocation? in
            if entry.startLatitude != 0 && entry.startLongitude != 0 {
                return CLLocation(latitude: entry.startLatitude, longitude: entry.startLongitude)
            }
            return nil
        }
        
        guard locations.count > 1 else { return 0 }
        
        var maxDistance: Double = 0
        
        for i in 0..<locations.count {
            for j in (i+1)..<locations.count {
                let distance = locations[i].distance(from: locations[j])
                maxDistance = max(maxDistance, distance)
            }
        }
        
        return maxDistance // Distance in meters
    }
    
    // MARK: - Time Analysis
    
    var dailyBreakdown: [String: Double] {
        var breakdown: [String: Double] = [:]
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        
        for entry in timeEntries {
            let dayString = dateFormatter.string(from: entry.startTime)
            let hours = entry.duration / 3600.0
            breakdown[dayString, default: 0] += hours
        }
        
        return breakdown
    }
    
    var peakHours: [Int: Double] {
        var hourlyBreakdown: [Int: Double] = [:]
        let calendar = Calendar.current
        
        for entry in timeEntries {
            let hour = calendar.component(.hour, from: entry.startTime)
            let hours = entry.duration / 3600.0
            hourlyBreakdown[hour, default: 0] += hours
        }
        
        return hourlyBreakdown
    }
    
    // MARK: - Cost Analysis (if employee pay rates available)
    
    var totalLaborCost: Double {
        return timeEntries.reduce(0) { total, entry in
            guard let employee = entry.employee else { return total }
            let hours = entry.duration / 3600.0
            let rate = employee.payRate
            return total + (hours * rate)
        }
    }
    
    var costByCategory: [String: Double] {
        var breakdown: [String: Double] = [:]
        
        for entry in timeEntries {
            guard let employee = entry.employee,
                  let taskId = entry.taskId else { continue }
            
            let hours = entry.duration / 3600.0
            let rate = employee.payRate
            let cost = hours * rate
            
            breakdown[taskId, default: 0] += cost
        }
        
        return breakdown
    }
    
    // MARK: - Formatted Output
    
    var summaryText: String {
        let formatter = NumberFormatter()
        formatter.maximumFractionDigits = 1
        
        return """
        Project Time Report: \(project.name)
        Generated: \(DateFormatter.localizedString(from: generatedAt, dateStyle: .medium, timeStyle: .short))
        
        Total Hours: \(formatter.string(from: NSNumber(value: totalHours)) ?? "0")
        Employees: \(uniqueEmployees.count)
        Task Categories: \(taskCategories.count)
        
        Production Work: \(formatter.string(from: NSNumber(value: productionPercentage)) ?? "0")%
        Support Work: \(formatter.string(from: NSNumber(value: supportPercentage)) ?? "0")%
        
        Top Task Categories:
        \(topTaskCategories)
        
        Employee Hours:
        \(employeeHoursSummary)
        """
    }
    
    private var topTaskCategories: String {
        let sorted = taskCategoryBreakdown.sorted { $0.value > $1.value }
        return sorted.prefix(5).map { category, hours in
            let formatter = NumberFormatter()
            formatter.maximumFractionDigits = 1
            return "• \(category): \(formatter.string(from: NSNumber(value: hours)) ?? "0")h"
        }.joined(separator: "\n")
    }
    
    private var employeeHoursSummary: String {
        let sorted = employeeBreakdown.sorted { $0.value > $1.value }
        return sorted.map { name, hours in
            let formatter = NumberFormatter()
            formatter.maximumFractionDigits = 1
            return "• \(name): \(formatter.string(from: NSNumber(value: hours)) ?? "0")h"
        }.joined(separator: "\n")
    }
}

// MARK: - Extensions
import CoreLocation



extension TaskCategory: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(rawValue)
    }
} 