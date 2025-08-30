import Foundation
import CoreData
import Combine
import CoreLocation
import SwiftUI

@MainActor
class FieldIntelligenceManager: NSObject, ObservableObject {
    static let shared = FieldIntelligenceManager()
    
    // MARK: - Published Properties
    @Published var activeTimers: [ActiveTimer] = []
    @Published var isTracking = false
    @Published var fieldDataLogs: [FieldDataLog] = []
    
    // MARK: - Private Properties
    private let context: NSManagedObjectContext
    private var locationManager = CLLocationManager()
    private var currentLocation: CLLocation?
    private var cancellables = Set<AnyCancellable>()
    
    private override init() {
        self.context = PersistenceController.shared.container.viewContext
        super.init()
        setupLocationManager()
        loadActiveTimers()
    }
    
    // MARK: - Core Time Tracking
    
    /// Start time tracking for an employee on a specific task category
    func startTimer(
        employee: Employee, 
        project: Project, 
        taskCategory: TaskCategory
    ) -> Result<ActiveTimer, FieldIntelligenceError> {
        
        // Enforce single-task per employee rule
        if let existingTimer = activeTimers.first(where: { $0.employee.id == employee.id }) {
            return .failure(.employeeAlreadyTracking(employee, existingTimer.taskCategory))
        }
        
        // Create ActiveTimer
        let activeTimer = ActiveTimer(
            employee: employee,
            project: project,
            taskCategory: taskCategory,
            startLocation: currentLocation
        )
        
        // Create TimeEntry in Core Data
        let timeEntry = TimeEntry(context: context)
        timeEntry.id = UUID()
        timeEntry.startTime = activeTimer.startTime
        timeEntry.employee = employee
        timeEntry.project = project
        timeEntry.taskId = taskCategory.rawValue
        
        // Add location data if available
        if let location = currentLocation {
            timeEntry.startLatitude = location.coordinate.latitude
            timeEntry.startLongitude = location.coordinate.longitude
            timeEntry.startLocationAccuracy = location.horizontalAccuracy
        }
        
        // Link ActiveTimer to TimeEntry
        activeTimer.timeEntry = timeEntry
        
        // Save to Core Data
        do {
            try context.save()
            
            // Add to active timers
            activeTimers.append(activeTimer)
            updateTrackingState()
            
            // Log field data
            logFieldEvent(.taskStarted, timer: activeTimer)
            
            print("✅ Started timer: \(taskCategory.rawValue) for \(employee.fullName)")
            return .success(activeTimer)
            
        } catch {
            return .failure(.coreDataError(error))
        }
    }
    
    /// Stop time tracking for a specific timer
    func stopTimer(_ activeTimer: ActiveTimer) -> Result<TimeEntry, FieldIntelligenceError> {
        
        guard let timeEntry = activeTimer.timeEntry else {
            return .failure(.noTimeEntry)
        }
        
        // Update TimeEntry with end data
        let endTime = Date()
        timeEntry.endTime = endTime
        
        // Calculate final duration from start to end time
        let finalDuration = endTime.timeIntervalSince(activeTimer.startTime)
        timeEntry.duration = finalDuration
        
        print("🔥 TIMER DEBUG: Start: \(activeTimer.startTime), End: \(endTime), Duration: \(finalDuration) seconds")
        
        // Add end location if available
        if let location = currentLocation {
            timeEntry.endLatitude = location.coordinate.latitude
            timeEntry.endLongitude = location.coordinate.longitude
            timeEntry.endLocationAccuracy = location.horizontalAccuracy
            activeTimer.setEndLocation(location)
        }
        
        // Save metadata if any
        if !activeTimer.metadata.isEmpty {
            // Convert metadata to JSON and store
            do {
                let jsonData = try JSONSerialization.data(withJSONObject: activeTimer.metadata)
                timeEntry.notes = String(data: jsonData, encoding: .utf8)
            } catch {
                print("⚠️ Failed to save metadata: \(error)")
            }
        }
        
        // Save to Core Data
        do {
            try context.save()
            
            // Remove from active timers
            activeTimers.removeAll { $0.id == activeTimer.id }
            updateTrackingState()
            
            // Stop the timer
            activeTimer.stop()
            
            // Log field data
            logFieldEvent(.taskCompleted, timer: activeTimer, completedEntry: timeEntry)
            
            print("⏹️ Stopped timer: \(activeTimer.taskCategory.rawValue) for \(activeTimer.employee.fullName)")
            return .success(timeEntry)
            
        } catch {
            return .failure(.coreDataError(error))
        }
    }
    
    /// Stop all active timers for an employee
    func stopAllTimers(for employee: Employee) {
        let employeeTimers = activeTimers.filter { $0.employee.id == employee.id }
        
        for timer in employeeTimers {
            _ = stopTimer(timer)
        }
    }
    
    /// Get active timer for an employee
    func activeTimer(for employee: Employee) -> ActiveTimer? {
        return activeTimers.first { $0.employee.id == employee.id }
    }
    
    /// Check if employee has active timer
    func hasActiveTimer(employee: Employee) -> Bool {
        return activeTimers.contains { $0.employee.id == employee.id }
    }
    
    // MARK: - Location Management
    
    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
    }
    
    func updateLocation(_ location: CLLocation) {
        currentLocation = location
        
        // Update current location for all active timers
        for timer in activeTimers {
            timer.currentLocation = location
        }
    }
    
    // MARK: - Data Management
    
    private func loadActiveTimers() {
        let request: NSFetchRequest<TimeEntry> = TimeEntry.fetchRequest()
        request.predicate = NSPredicate(format: "endTime == nil")
        
        do {
            let activeEntries = try context.fetch(request)
            
            for entry in activeEntries {
                if let employee = entry.employee,
                   let project = entry.project,
                   let taskCategoryRaw = entry.taskId,
                   let taskCategory = TaskCategory(rawValue: taskCategoryRaw) {
                    
                    let timer = ActiveTimer(
                        employee: employee,
                        project: project,
                        taskCategory: taskCategory,
                        startLocation: CLLocation(
                            latitude: entry.startLatitude,
                            longitude: entry.startLongitude
                        )
                    )
                    timer.startTime = entry.startTime
                    timer.timeEntry = entry
                    
                    activeTimers.append(timer)
                }
            }
            
            updateTrackingState()
            
        } catch {
            print("❌ Error loading active timers: \(error)")
        }
    }
    
    private func updateTrackingState() {
        isTracking = !activeTimers.isEmpty
    }
    
    // MARK: - Field Intelligence Logging
    
    private func logFieldEvent(_ event: FieldEventType, timer: ActiveTimer, completedEntry: TimeEntry? = nil) {
        let log = FieldDataLog(
            event: event,
            timer: timer,
            completedEntry: completedEntry,
            location: currentLocation
        )
        
        fieldDataLogs.append(log)
        
        // Keep only last 50 logs to prevent memory issues
        if fieldDataLogs.count > 50 {
            fieldDataLogs.removeFirst()
        }
        
        print("📊 Field Log: \(log.summary)")
    }
    
    // MARK: - Project Reporting
    
    func generateProjectReport(for project: Project) -> ProjectTimeReport {
        let request: NSFetchRequest<TimeEntry> = TimeEntry.fetchRequest()
        request.predicate = NSPredicate(format: "project == %@ AND endTime != nil", project)
        
        do {
            let completedEntries = try context.fetch(request)
            return ProjectTimeReport(project: project, timeEntries: completedEntries)
        } catch {
            print("❌ Error generating project report: \(error)")
            return ProjectTimeReport(project: project, timeEntries: [])
        }
    }
    
    // MARK: - AI Training Data Export
    
    func exportTrainingData(for project: Project) -> [String: Any] {
        let report = generateProjectReport(for: project)
        
        var trainingData: [String: Any] = [
            "project_id": project.id?.uuidString ?? "",
            "project_name": project.name,
            "export_timestamp": Date().iso8601String,
            "total_hours": report.totalHours,
            "total_employees": report.uniqueEmployees.count,
            "task_breakdown": report.taskCategoryBreakdown,
            "efficiency_metrics": report.efficiencyMetrics
        ]
        
        // Add individual time entries
        let entriesData = report.timeEntries.map { entry in
            return [
                "employee_name": entry.employee?.fullName ?? "",
                "task_category": entry.taskId ?? "",
                "duration_hours": entry.duration / 3600.0,
                "start_time": entry.startTime.iso8601String,
                "end_time": entry.endTime?.iso8601String ?? "",
                "location_data": [
                    "start_lat": entry.startLatitude,
                    "start_lng": entry.startLongitude,
                    "end_lat": entry.endLatitude,
                    "end_lng": entry.endLongitude
                ]
            ]
        }
        
        trainingData["time_entries"] = entriesData
        
        return trainingData
    }
}

// MARK: - CLLocationManagerDelegate
extension FieldIntelligenceManager: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            updateLocation(location)
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("❌ Location error: \(error)")
    }
}

// MARK: - Supporting Types

enum FieldIntelligenceError: LocalizedError {
    case employeeAlreadyTracking(Employee, TaskCategory)
    case noTimeEntry
    case coreDataError(Error)
    
    var errorDescription: String? {
        switch self {
        case .employeeAlreadyTracking(let employee, let category):
            return "\(employee.fullName) is already tracking '\(category.rawValue)'"
        case .noTimeEntry:
            return "No time entry found for timer"
        case .coreDataError(let error):
            return "Database error: \(error.localizedDescription)"
        }
    }
}

enum FieldEventType: String {
    case taskStarted = "Task Started"
    case taskCompleted = "Task Completed"
    case locationUpdated = "Location Updated"
    case metadataAdded = "Metadata Added"
}

struct FieldDataLog: Identifiable {
    let id: UUID
    let event: FieldEventType
    let timestamp: Date
    let timer: ActiveTimer
    let completedEntry: TimeEntry?
    let location: CLLocation?
    
    // Cache the values when log is created to avoid MainActor issues
    let employeeName: String
    let taskCategory: String
    let projectName: String
    
    @MainActor init(event: FieldEventType, timer: ActiveTimer, completedEntry: TimeEntry? = nil, location: CLLocation? = nil) {
        self.id = UUID()
        self.event = event
        self.timestamp = Date()
        self.timer = timer
        self.completedEntry = completedEntry
        self.location = location
        
        // Cache the values at creation time (when we're on MainActor)
        self.employeeName = timer.employee.fullName
        self.taskCategory = timer.taskCategory.rawValue
        self.projectName = timer.project.name
    }
    
    var summary: String {
        let timeString = DateFormatter.fieldTimeOnly.string(from: timestamp)
        
        switch event {
        case .taskStarted:
            return "\(timeString) | \(employeeName) started \(taskCategory) on \(projectName)"
        case .taskCompleted:
            let duration = completedEntry?.duration ?? 0
            let hours = Int(duration / 3600)
            let minutes = Int((duration.truncatingRemainder(dividingBy: 3600)) / 60)
            return "\(timeString) | \(employeeName) completed \(taskCategory) (\(hours)h \(minutes)m)"
        case .locationUpdated:
            return "\(timeString) | Location updated for \(employeeName)"
        case .metadataAdded:
            return "\(timeString) | Metadata added for \(employeeName) - \(taskCategory)"
        }
    }
}

// MARK: - DateFormatter Extension
extension DateFormatter {
    static let fieldTimeOnly: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()
} 