import Foundation
import CoreData

extension TimeEntry {
    // MARK: - Productivity Data Helpers
    
    /// Get the acres cleared during this time entry
    var acresCleared: Double {
        // This is a computed property accessing the CoreData value
        return self.primitiveValue(forKey: "acresCleared") as? Double ?? 0.0
    }
    
    /// Set acres cleared
    func setAcresCleared(_ acres: Double) {
        self.setPrimitiveValue(acres, forKey: "acresCleared")
    }
    
    /// Get the DBH package size (diameter at breast height)
    var dbhPackage: Double? {
        guard let dbhStr = self.primitiveValue(forKey: "dbhPackage") as? String else {
            return nil
        }
        return Double(dbhStr)
    }
    
    /// Set the DBH package size
    func setDbhPackage(_ dbh: Double) {
        self.setPrimitiveValue(String(dbh), forKey: "dbhPackage")
    }
    
    /// Get conditions notes
    var conditionsNotes: String? {
        return self.primitiveValue(forKey: "conditionsNotes") as? String
    }
    
    /// Set conditions notes
    func setConditionsNotes(_ notes: String) {
        self.setPrimitiveValue(notes, forKey: "conditionsNotes")
    }
    
    // MARK: - Productivity Metrics
    
    /// Calculate productivity rate for this time entry (hours per acre)
    var productivityRate: Double? {
        guard let endTime = endTime, acresCleared > 0 else { return nil }
        
        let hours = duration / 3600.0
        return hours / acresCleared
    }
    
    /// Calculate acres per hour
    var acresPerHour: Double? {
        guard let endTime = endTime, duration > 0 else { return nil }
        
        let hours = duration / 3600.0
        guard hours > 0 else { return nil }
        
        return acresCleared / hours
    }
    
    /// Calculate the efficiency score compared to historical average
    func calculateEfficiencyScore(context: NSManagedObjectContext) -> Double? {
        guard let category = taskCategory, 
              let rate = productivityRate else { return nil }
        
        // Get the average rate for this task category
        guard let avgRate = ProductivityMetricsManager.shared.calculateProductivityRate(
            taskCategory: category,
            dbhPackage: dbhPackage,
            context: context
        ) else { return nil }
        
        // Lower hours per acre is better, so invert the ratio
        return avgRate / rate
    }
    
    // MARK: - Add to Field Intelligence Data
    
    /// Extend field intelligence data with productivity metrics
    var productivityFieldData: [String: Any] {
        var data = fieldIntelligenceData
        
        data["acres_cleared"] = acresCleared
        
        if let dbh = dbhPackage {
            data["dbh_package"] = dbh
        }
        
        if let prodRate = productivityRate {
            data["productivity_rate_hours_per_acre"] = prodRate
        }
        
        if let acresHour = acresPerHour {
            data["productivity_rate_acres_per_hour"] = acresHour
        }
        
        if let notes = conditionsNotes {
            data["conditions_notes"] = notes
        }
        
        return data
    }
} 