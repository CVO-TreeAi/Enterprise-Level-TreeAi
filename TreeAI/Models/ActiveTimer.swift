import Foundation
import CoreData
import CoreLocation
import Combine

/// Represents an active time tracking session
@MainActor
class ActiveTimer: ObservableObject, Identifiable {
    let id = UUID()
    
    @Published var employee: Employee
    @Published var project: Project
    @Published var taskCategory: TaskCategory
    @Published var startTime: Date
    @Published var elapsedTime: TimeInterval = 0
    
    // Location tracking
    @Published var startLocation: CLLocation?
    @Published var currentLocation: CLLocation?
    
    // Metadata
    @Published var notes: String = ""
    @Published var metadata: [String: Any] = [:]
    
    // Core Data reference
    var timeEntry: TimeEntry?
    
    private var timer: Timer?
    
    init(employee: Employee, project: Project, taskCategory: TaskCategory, startLocation: CLLocation? = nil) {
        self.employee = employee
        self.project = project
        self.taskCategory = taskCategory
        self.startTime = Date()
        self.startLocation = startLocation
        
        startElapsedTimer()
    }
    
        // MARK: - Timer Management

    private func startElapsedTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateElapsedTime()
            }
        }
        RunLoop.current.add(timer!, forMode: .common)
    }
    
    private func stopElapsedTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    private func updateElapsedTime() {
        elapsedTime = Date().timeIntervalSince(startTime)
    }
    
    // MARK: - Helper Methods
    
    var formattedElapsedTime: String {
        let hours = Int(elapsedTime) / 3600
        let minutes = (Int(elapsedTime) % 3600) / 60
        let seconds = Int(elapsedTime) % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
    
    var totalMinutes: Double {
        return elapsedTime / 60.0
    }
    
    var totalHours: Double {
        return elapsedTime / 3600.0
    }
    
    func stop() {
        stopElapsedTimer()
    }
    
    func addMetadata(key: String, value: Any) {
        metadata[key] = value
    }
    
    func setEndLocation(_ location: CLLocation) {
        currentLocation = location
    }
}

// MARK: - Equatable
extension ActiveTimer: Equatable {
    nonisolated static func == (lhs: ActiveTimer, rhs: ActiveTimer) -> Bool {
        return lhs.id == rhs.id
    }
}

// MARK: - Field Intelligence Data
extension ActiveTimer {
    /// Creates a data log entry for field intelligence
    var fieldDataEntry: [String: Any] {
        var data: [String: Any] = [
            "timer_id": id.uuidString,
            "employee_name": employee.fullName,
            "employee_id": employee.id.uuidString,
            "project_name": project.name,
            "project_id": project.id?.uuidString ?? "",
            "task_category": taskCategory.rawValue,
            "start_time": startTime.iso8601String,
            "elapsed_seconds": Int(elapsedTime),
            "is_production": taskCategory.isProduction
        ]
        
        if let startLoc = startLocation {
            data["start_latitude"] = startLoc.coordinate.latitude
            data["start_longitude"] = startLoc.coordinate.longitude
            data["start_accuracy"] = startLoc.horizontalAccuracy
        }
        
        if let currentLoc = currentLocation {
            data["current_latitude"] = currentLoc.coordinate.latitude
            data["current_longitude"] = currentLoc.coordinate.longitude
            data["current_accuracy"] = currentLoc.horizontalAccuracy
        }
        
        // Add custom metadata
        for (key, value) in metadata {
            data["meta_\(key)"] = value
        }
        
        return data
    }
}

// MARK: - Date Extension
extension Date {
    var iso8601String: String {
        let formatter = ISO8601DateFormatter()
        return formatter.string(from: self)
    }
} 