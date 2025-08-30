import Foundation
import CoreData
import CoreLocation



// MARK: - TimeEntry Extensions for Field Intelligence

extension TimeEntry {
    
    // MARK: - Task Category Helpers
    
    /// Get the TaskCategory enum from the taskId string
    var taskCategory: TaskCategory? {
        guard let taskId = taskId else { return nil }
        return TaskCategory(rawValue: taskId)
    }
    
    /// Set the task category (stores as taskId string)
    func setTaskCategory(_ category: TaskCategory) {
        taskId = category.rawValue
    }
    
    /// Check if this is production work
    var isProductionWork: Bool {
        return taskCategory?.isProduction ?? false
    }
    
    // MARK: - Duration and Time Helpers
    
    /// Get duration in minutes
    var durationMinutes: Double {
        return duration / 60.0
    }
    
    /// Format duration as HH:MM:SS
    var formattedDuration: String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
    
    /// Format duration as a readable string (e.g., "2h 15m")
    var readableDuration: String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
    
    // MARK: - Location Helpers
    
    /// Calculate distance traveled (if both start and end locations available)
    var distanceTraveled: Double? {
        guard let start = startLocation, let end = endLocation else { return nil }
        return start.distance(from: end) // Distance in meters
    }
    
    // MARK: - Metadata Helpers
    
    /// Parse metadata from notes field (assuming JSON format)
    var metadata: [String: Any]? {
        guard let notes = notes,
              let data = notes.data(using: .utf8) else { return nil }
        
        do {
            return try JSONSerialization.jsonObject(with: data) as? [String: Any]
        } catch {
            return nil
        }
    }
    
    /// Set metadata by storing as JSON in notes field
    func setMetadata(_ metadata: [String: Any]) {
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: metadata)
            notes = String(data: jsonData, encoding: .utf8)
        } catch {
            print("⚠️ Failed to serialize metadata: \(error)")
        }
    }
    
    /// Add a single metadata value
    func addMetadata(key: String, value: Any) {
        var currentMetadata = metadata ?? [:]
        currentMetadata[key] = value
        setMetadata(currentMetadata)
    }
    
    // MARK: - Field Intelligence Data Export
    
    /// Convert to dictionary for AI training data export
    var fieldIntelligenceData: [String: Any] {
        var data: [String: Any] = [
            "entry_id": id.uuidString,
            "employee_name": employee?.fullName ?? "",
            "employee_id": employee?.id.uuidString ?? "",
            "project_name": project?.name ?? "",
            "project_id": project?.id?.uuidString ?? "",
            "task_category": taskId ?? "",
            "is_production": isProductionWork,
            "start_time": startTime.iso8601String,
            "duration_seconds": Int(duration),
            "duration_hours": durationHours,
            "created_at": Date().iso8601String
        ]
        
        // Add end time if completed
        if let endTime = endTime {
            data["end_time"] = endTime.iso8601String
            data["is_completed"] = true
        } else {
            data["is_completed"] = false
        }
        
        // Add location data
        if let startLoc = startLocation {
            data["start_latitude"] = startLoc.coordinate.latitude
            data["start_longitude"] = startLoc.coordinate.longitude
            data["start_accuracy"] = startLocationAccuracy
        }
        
        if let endLoc = endLocation {
            data["end_latitude"] = endLoc.coordinate.latitude
            data["end_longitude"] = endLoc.coordinate.longitude
            data["end_accuracy"] = endLocationAccuracy
        }
        
        // Add distance if available
        if let distance = distanceTraveled {
            data["distance_traveled_meters"] = distance
        }
        
        // Add project-specific data
        if let project = project {
            data["project_bid_amount"] = project.bidAmount
            data["project_estimated_duration"] = project.estimatedDuration
            data["project_phase"] = project.projectPhase
        }
        
        // Add employee-specific data
        if let employee = employee {
            data["employee_pay_rate"] = employee.payRate
            data["employee_position"] = employee.position
            data["estimated_labor_cost"] = durationHours * employee.payRate
        }
        
        // Add any custom metadata
        if let customMetadata = metadata {
            for (key, value) in customMetadata {
                data["meta_\(key)"] = value
            }
        }
        
        return data
    }
    
    // MARK: - Convenience Methods
    
    /// Check if this entry is currently active (no end time)
    var isCurrentlyActive: Bool {
        return endTime == nil
    }
    
    /// Complete the time entry (set end time and calculate duration)
    func complete() {
        endTime = Date()
        
        // Calculate final duration
        duration = endTime!.timeIntervalSince(startTime)
    }
    
    /// Get a human-readable summary of this time entry
    var summary: String {
        let taskName = taskCategory?.rawValue ?? "Unknown Task"
        let employeeName = employee?.fullName ?? "Unknown Employee"
        let durationText = readableDuration
        
        if isCurrentlyActive {
            return "\(employeeName) is working on \(taskName) (started \(DateFormatter.fieldTimeOnly.string(from: startTime)))"
        } else {
            return "\(employeeName) worked on \(taskName) for \(durationText)"
        }
    }
}

// MARK: - Fetch Request Helpers

extension TimeEntry {
    
    /// Fetch all active time entries
    static func fetchActiveEntries(in context: NSManagedObjectContext) -> [TimeEntry] {
        let request: NSFetchRequest<TimeEntry> = TimeEntry.fetchRequest()
        request.predicate = NSPredicate(format: "endTime == nil")
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TimeEntry.startTime, ascending: false)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("❌ Error fetching active entries: \(error)")
            return []
        }
    }
    
    /// Fetch time entries for a specific project
    static func fetchEntries(for project: Project, in context: NSManagedObjectContext) -> [TimeEntry] {
        let request: NSFetchRequest<TimeEntry> = TimeEntry.fetchRequest()
        request.predicate = NSPredicate(format: "project == %@", project)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TimeEntry.startTime, ascending: false)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("❌ Error fetching project entries: \(error)")
            return []
        }
    }
    
    /// Fetch time entries for a specific employee
    static func fetchEntries(for employee: Employee, in context: NSManagedObjectContext) -> [TimeEntry] {
        let request: NSFetchRequest<TimeEntry> = TimeEntry.fetchRequest()
        request.predicate = NSPredicate(format: "employee == %@", employee)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TimeEntry.startTime, ascending: false)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("❌ Error fetching employee entries: \(error)")
            return []
        }
    }
    
    /// Fetch completed time entries within a date range
    static func fetchCompletedEntries(
        from startDate: Date,
        to endDate: Date,
        in context: NSManagedObjectContext
    ) -> [TimeEntry] {
        let request: NSFetchRequest<TimeEntry> = TimeEntry.fetchRequest()
        request.predicate = NSPredicate(
            format: "endTime != nil AND startTime >= %@ AND endTime <= %@",
            startDate as NSDate,
            endDate as NSDate
        )
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TimeEntry.startTime, ascending: false)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("❌ Error fetching entries in date range: \(error)")
            return []
        }
    }
    
    /// Fetch entries by task category
    static func fetchEntries(
        for taskCategory: TaskCategory,
        in context: NSManagedObjectContext
    ) -> [TimeEntry] {
        let request: NSFetchRequest<TimeEntry> = TimeEntry.fetchRequest()
        request.predicate = NSPredicate(format: "taskId == %@", taskCategory.rawValue)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \TimeEntry.startTime, ascending: false)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("❌ Error fetching entries for task category: \(error)")
            return []
        }
    }
}

// MARK: - Validation Helpers

extension TimeEntry {
    
    /// Validate that this time entry has required data
    var isValid: Bool {
        // Must have employee, project, and task category
        guard employee != nil,
              project != nil,
              taskId != nil,
              !taskId!.isEmpty else {
            return false
        }
        
        // Start time must be set
        guard startTime <= Date() else {
            return false
        }
        
        // If ended, end time must be after start time
        if let endTime = endTime {
            guard endTime > startTime else {
                return false
            }
        }
        
        return true
    }
    
    /// Get validation errors
    var validationErrors: [String] {
        var errors: [String] = []
        
        if employee == nil {
            errors.append("Missing employee")
        }
        
        if project == nil {
            errors.append("Missing project")
        }
        
        if taskId == nil || taskId!.isEmpty {
            errors.append("Missing task category")
        }
        
        if startTime > Date() {
            errors.append("Start time is in the future")
        }
        
        if let endTime = endTime, endTime <= startTime {
            errors.append("End time must be after start time")
        }
        
        return errors
    }
} 