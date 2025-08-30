import Foundation
import CoreData

extension ProjectTask {
    // MARK: - Productivity Data Helpers
    
    /// Get the DBH package size (diameter at breast height)
    var dbhPackage: Double? {
        return self.primitiveValue(forKey: "dbhPackage") as? Double
    }
    
    /// Set the DBH package size
    func setDbhPackage(_ dbh: Double) {
        self.setPrimitiveValue(dbh, forKey: "dbhPackage")
    }
    
    /// Get the acres for this task
    var acres: Double? {
        return self.primitiveValue(forKey: "acres") as? Double
    }
    
    /// Set the acres for this task
    func setAcres(_ acres: Double) {
        self.setPrimitiveValue(acres, forKey: "acres")
    }
    
    // MARK: - Productivity Metrics
    
    /// Calculate average productivity rate (hours per acre) based on time entries
    var averageProductivityRate: Double? {
        let entries = timeEntries?.allObjects as? [TimeEntry] ?? []
        let relevantEntries = entries.filter { $0.endTime != nil && $0.acresCleared > 0 }
        
        guard !relevantEntries.isEmpty else { return nil }
        
        let totalHours = relevantEntries.reduce(0) { $0 + ($1.duration / 3600.0) }
        let totalAcres = relevantEntries.reduce(0) { $0 + $1.acresCleared }
        
        guard totalAcres > 0 else { return nil }
        
        return totalHours / totalAcres
    }
    
    /// Calculate average acres per hour
    var averageAcresPerHour: Double? {
        guard let rate = averageProductivityRate, rate > 0 else { return nil }
        return 1.0 / rate
    }
    
    /// Estimate hours required for this task based on historical data or defaults
    func estimateHoursRequired() -> Double {
        guard let acres = self.acres, acres > 0 else { return estimatedHours }
        
        // If we already have a productivity rate, use it
        if let rate = averageProductivityRate {
            return rate * acres
        }
        
        // Otherwise use the ProductivityMetricsManager to estimate
        guard let categoryEnum = TaskCategory(rawValue: category),
              let context = managedObjectContext else {
            return estimatedHours
        }
        
        let manager = ProductivityMetricsManager.shared
        return manager.estimateHours(
            forTask: categoryEnum,
            acres: acres,
            dbhPackage: dbhPackage,
            context: context
        ) ?? (manager.defaultProductivityRate(for: categoryEnum, dbhPackage: dbhPackage) * acres)
    }
    
    /// Update estimated hours based on productivity data
    func updateEstimatedHoursFromProductivity() {
        guard let acres = self.acres, acres > 0 else { return }
        
        let newEstimate = estimateHoursRequired()
        if newEstimate > 0 {
            estimatedHours = newEstimate
        }
    }
    
    // MARK: - Task Performance Analysis
    
    /// Compare actual hours to estimated hours
    var performanceRatio: Double? {
        guard estimatedHours > 0 else { return nil }
        return actualHours / estimatedHours
    }
    
    /// Get performance categorization (under budget, on track, over budget)
    var performanceCategory: PerformanceCategory {
        guard let ratio = performanceRatio else { return .unknown }
        
        if ratio < 0.9 {
            return .underBudget
        } else if ratio <= 1.1 {
            return .onTrack
        } else {
            return .overBudget
        }
    }
}

// Performance categories for tasks
enum PerformanceCategory: String {
    case underBudget = "Under Budget"
    case onTrack = "On Track"
    case overBudget = "Over Budget"
    case unknown = "Unknown"
    
    var color: String {
        switch self {
        case .underBudget: return "green"
        case .onTrack: return "blue"
        case .overBudget: return "red"
        case .unknown: return "gray"
        }
    }
} 