import Foundation
import CoreData

class ProductivityMetricsManager {
    static let shared = ProductivityMetricsManager()
    
    private init() {}
    
    // MARK: - Productivity Rate Calculation
    
    /// Calculate productivity rate (hours per acre) for a specific task category
    func calculateProductivityRate(
        taskCategory: TaskCategory,
        dbhPackage: Double? = nil,
        context: NSManagedObjectContext
    ) -> Double? {
        // Fetch all completed time entries for this task category
        let entries = TimeEntry.fetchEntries(for: taskCategory, in: context)
            .filter { $0.endTime != nil && $0.acresCleared > 0 }
        
        guard !entries.isEmpty else { return nil }
        
        // If dbh package specified, filter by it
        let filteredEntries = dbhPackage != nil ? 
            entries.filter { $0.dbhPackage == dbhPackage } : entries
        
        guard !filteredEntries.isEmpty else { return nil }
        
        // Calculate total hours and acres
        let totalHours = filteredEntries.reduce(0) { $0 + ($1.duration / 3600.0) }
        let totalAcres = filteredEntries.reduce(0) { $0 + $1.acresCleared }
        
        // Calculate hours per acre
        return totalHours / totalAcres
    }
    
    /// Get productivity rates for all task categories
    func getAllProductivityRates(context: NSManagedObjectContext) -> [TaskCategory: Double] {
        var rates: [TaskCategory: Double] = [:]
        
        for category in TaskCategory.productionCategories {
            if let rate = calculateProductivityRate(taskCategory: category, context: context) {
                rates[category] = rate
            }
        }
        
        return rates
    }
    
    // MARK: - Project Estimation
    
    /// Estimate hours required for a project based on acres and DBH package
    func estimateHours(
        forTask taskCategory: TaskCategory,
        acres: Double,
        dbhPackage: Double? = nil,
        context: NSManagedObjectContext
    ) -> Double? {
        guard let productivityRate = calculateProductivityRate(
            taskCategory: taskCategory,
            dbhPackage: dbhPackage,
            context: context
        ) else {
            return nil
        }
        
        // Hours = Rate (hours/acre) * Acres
        return productivityRate * acres
    }
    
    /// Estimate total hours for multiple tasks
    func estimateTotalHours(
        forTasks tasks: [(TaskCategory, Double, Double?)], // [(category, acres, dbh)]
        context: NSManagedObjectContext
    ) -> Double {
        var totalHours = 0.0
        
        for (category, acres, dbhPackage) in tasks {
            if let hours = estimateHours(
                forTask: category,
                acres: acres,
                dbhPackage: dbhPackage,
                context: context
            ) {
                totalHours += hours
            } else {
                // Use default productivity estimates if no historical data
                let defaultRate = defaultProductivityRate(for: category, dbhPackage: dbhPackage)
                totalHours += defaultRate * acres
            }
        }
        
        return totalHours
    }
    
    // MARK: - Default Rates (when historical data not available)
    
    /// Get default productivity rate for a task category
    func defaultProductivityRate(for category: TaskCategory, dbhPackage: Double? = nil) -> Double {
        switch category {
        case .forestryMulching:
            // Base rate is 5 hours per acre for 8-inch package
            if let dbh = dbhPackage {
                // Adjust rate based on DBH package size
                return 5.0 * (dbh / 8.0)
            }
            return 5.0
        case .landClearing:
            return 6.0
        case .treeRemoval:
            return 3.0
        case .stumpGrinding:
            return 1.5
        default:
            return 4.0
        }
    }
} 