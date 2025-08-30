import Foundation
import CoreData

class ProjectEstimator {
    let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    /// Generate time estimate for a proposal
    func generateTimeEstimate(for proposal: Proposal) -> [String: Any] {
        var estimates: [String: Any] = [:]
        let lineItems = proposal.serviceLineItems?.allObjects as? [ServiceLineItem] ?? []
        
        var totalHours = 0.0
        var breakdownByTask: [String: Double] = [:]
        
        for lineItem in lineItems {
            let tasks = lineItem.tasks?.allObjects as? [ProjectTask] ?? []
            
            for task in tasks {
                guard let acres = task.acres, acres > 0 else { continue }
                guard let dbh = task.dbhPackage else { continue }
                
                if let categoryEnum = TaskCategory(rawValue: task.category) {
                    let hours = ProductivityMetricsManager.shared.estimateHours(
                        forTask: categoryEnum,
                        acres: acres,
                        dbhPackage: dbh,
                        context: context
                    ) ?? (ProductivityMetricsManager.shared.defaultProductivityRate(for: categoryEnum, dbhPackage: dbh) * acres)
                    
                    breakdownByTask[task.name] = hours
                    totalHours += hours
                }
            }
        }
        
        estimates["total_estimated_hours"] = totalHours
        estimates["task_breakdown"] = breakdownByTask
        
        // Calculate labor costs
        let laborRate = getAverageLaborRate()
        estimates["estimated_labor_cost"] = totalHours * laborRate
        
        // Add equipment costs
        let equipmentRate = getAverageEquipmentRate()
        estimates["estimated_equipment_cost"] = totalHours * equipmentRate
        
        // Total costs
        estimates["total_estimated_cost"] = (totalHours * laborRate) + (totalHours * equipmentRate)
        
        return estimates
    }
    
    /// Generate time estimate for a project
    func generateTimeEstimate(for project: Project) -> [String: Any] {
        var estimates: [String: Any] = [:]
        let tasks = project.tasks?.allObjects as? [ProjectTask] ?? []
        
        var totalHours = 0.0
        var breakdownByTask: [String: Double] = [:]
        
        for task in tasks {
            // For existing projects, use the estimatedHours directly if available
            if task.estimatedHours > 0 {
                breakdownByTask[task.name] = task.estimatedHours
                totalHours += task.estimatedHours
                continue
            }
            
            // Otherwise estimate based on acres and DBH
            guard let acres = task.acres, acres > 0 else { continue }
            guard let dbh = task.dbhPackage else { continue }
            
            if let categoryEnum = TaskCategory(rawValue: task.category) {
                let hours = ProductivityMetricsManager.shared.estimateHours(
                    forTask: categoryEnum,
                    acres: acres,
                    dbhPackage: dbh,
                    context: context
                ) ?? (ProductivityMetricsManager.shared.defaultProductivityRate(for: categoryEnum, dbhPackage: dbh) * acres)
                
                breakdownByTask[task.name] = hours
                totalHours += hours
            }
        }
        
        estimates["total_estimated_hours"] = totalHours
        estimates["task_breakdown"] = breakdownByTask
        
        // Calculate costs
        let laborRate = getAverageLaborRate()
        let equipmentRate = getAverageEquipmentRate()
        
        estimates["estimated_labor_cost"] = totalHours * laborRate
        estimates["estimated_equipment_cost"] = totalHours * equipmentRate
        estimates["total_estimated_cost"] = (totalHours * laborRate) + (totalHours * equipmentRate)
        
        return estimates
    }
    
    private func getAverageLaborRate() -> Double {
        // Get average labor rate from business settings or defaults
        let request = NSFetchRequest<BusinessSettings>(entityName: "BusinessSettings")
        
        do {
            let settings = try context.fetch(request).first
            return settings?.defaultLaborRate ?? 75.0
        } catch {
            return 75.0 // Default
        }
    }
    
    private func getAverageEquipmentRate() -> Double {
        // Get average equipment rate from business settings or defaults
        let request = NSFetchRequest<BusinessSettings>(entityName: "BusinessSettings")
        
        do {
            let settings = try context.fetch(request).first
            return settings?.defaultEquipmentRate ?? 50.0
        } catch {
            return 50.0 // Default
        }
    }
} 