import Foundation
import CoreLocation
import MapKit
import Combine

/// Enhanced location manager specifically for site planning with high accuracy GPS tracking
@MainActor
class SitePlanningLocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var location: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var isTrackingLocation = false
    @Published var locationAccuracy: CLLocationAccuracy = 0
    @Published var headingData: CLHeading?
    @Published var errorMessage: String?
    
    // Location history for improved accuracy
    @Published var locationHistory: [CLLocation] = []
    @Published var averagedLocation: CLLocation?
    
    // Direction of travel tracking
    @Published var directionOfTravel: CLLocationDirection = 0.0
    @Published var speed: CLLocationSpeed = 0.0
    @Published var course: CLLocationDirection = 0.0
    
    // GPS track overlay for site planning
    @Published var gpsTrackPoints: [CLLocation] = []
    @Published var isRecordingTrack = false
    @Published var totalDistanceTraveled: CLLocationDistance = 0.0
    
    private let manager = CLLocationManager()
    private var locationUpdateTimer: Timer?
    private let maxLocationHistory = 10
    private let accuracyThreshold: CLLocationAccuracy = 10.0 // 10 meters
    
    override init() {
        super.init()
        setupLocationManager()
    }
    
    private func setupLocationManager() {
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 1.0 // Update every 1 meter
        
        // Enable heading updates for compass functionality
        if CLLocationManager.headingAvailable() {
            manager.headingFilter = 1.0 // Update every 1 degree
        }
        
        authorizationStatus = manager.authorizationStatus
    }
    
    // MARK: - Permission Management
    
    func requestLocationPermission() {
        guard authorizationStatus == .notDetermined else { return }
        
        DispatchQueue.global(qos: .utility).async {
            DispatchQueue.main.async {
                self.manager.requestWhenInUseAuthorization()
            }
        }
    }
    
    func requestAlwaysAuthorization() {
        manager.requestAlwaysAuthorization()
    }
    
    // MARK: - Location Tracking
    
    func startLocationTracking() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            errorMessage = "Location permission not granted"
            return
        }
        
        isTrackingLocation = true
        manager.startUpdatingLocation()
        
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
        
        // Start periodic accuracy updates
        startLocationAccuracyTimer()
        
        print("🎯 Started high-accuracy location tracking for site planning")
    }
    
    func stopLocationTracking() {
        isTrackingLocation = false
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
        stopLocationAccuracyTimer()
        
        print("⏹️ Stopped location tracking")
    }
    
    // MARK: - GPS Track Recording
    
    func startRecordingGPSTrack() {
        isRecordingTrack = true
        gpsTrackPoints.removeAll()
        totalDistanceTraveled = 0.0
        print("🛤️ Started recording GPS track")
    }
    
    func stopRecordingGPSTrack() {
        isRecordingTrack = false
        print("⏸️ Stopped recording GPS track - Total points: \(gpsTrackPoints.count), Distance: \(String(format: "%.1f", totalDistanceTraveled))m")
    }
    
    func clearGPSTrack() {
        gpsTrackPoints.removeAll()
        totalDistanceTraveled = 0.0
        print("🗑️ Cleared GPS track")
    }
    
    func saveGPSTrackPoint(_ location: CLLocation) {
        guard isRecordingTrack else { return }
        
        // Add point to track
        gpsTrackPoints.append(location)
        
        // Calculate distance if we have previous points
        if gpsTrackPoints.count > 1 {
            let previousLocation = gpsTrackPoints[gpsTrackPoints.count - 2]
            let distance = location.distance(from: previousLocation)
            totalDistanceTraveled += distance
        }
        
        // Update direction of travel
        updateDirectionOfTravel(from: location)
    }
    
    private func updateDirectionOfTravel(from newLocation: CLLocation) {
        guard gpsTrackPoints.count > 1 else { return }
        
        let previousLocation = gpsTrackPoints[gpsTrackPoints.count - 2]
        
        // Calculate bearing between previous and current location
        let lat1 = previousLocation.coordinate.latitude * .pi / 180
        let lat2 = newLocation.coordinate.latitude * .pi / 180
        let deltaLon = (newLocation.coordinate.longitude - previousLocation.coordinate.longitude) * .pi / 180
        
        let y = sin(deltaLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(deltaLon)
        
        let bearing = atan2(y, x) * 180 / .pi
        directionOfTravel = (bearing + 360).truncatingRemainder(dividingBy: 360)
        
        // Update speed and course from location data
        speed = max(0, newLocation.speed) // Ensure non-negative speed
        if newLocation.course >= 0 {
            course = newLocation.course
        }
    }
    
    func requestSingleLocationUpdate() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            requestLocationPermission()
            return
        }
        
        manager.requestLocation()
    }
    
    // MARK: - High Accuracy Location Processing
    
    private func startLocationAccuracyTimer() {
        locationUpdateTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.processLocationAccuracy()
            }
        }
    }
    
    private func stopLocationAccuracyTimer() {
        locationUpdateTimer?.invalidate()
        locationUpdateTimer = nil
    }
    
    private func processLocationAccuracy() {
        guard !locationHistory.isEmpty else { return }
        
        // Filter recent, accurate locations
        let recentLocations = getRecentAccurateLocations()
        
        if recentLocations.count >= 3 {
            // Calculate averaged location for better accuracy
            let avgLat = recentLocations.map { $0.coordinate.latitude }.reduce(0, +) / Double(recentLocations.count)
            let avgLon = recentLocations.map { $0.coordinate.longitude }.reduce(0, +) / Double(recentLocations.count)
            let avgAlt = recentLocations.map { $0.altitude }.reduce(0, +) / Double(recentLocations.count)
            
            let avgAccuracy = recentLocations.map { $0.horizontalAccuracy }.reduce(0, +) / Double(recentLocations.count)
            
            averagedLocation = CLLocation(
                coordinate: CLLocationCoordinate2D(latitude: avgLat, longitude: avgLon),
                altitude: avgAlt,
                horizontalAccuracy: avgAccuracy,
                verticalAccuracy: recentLocations.first?.verticalAccuracy ?? -1,
                timestamp: Date()
            )
        }
    }
    
    private func getRecentAccurateLocations() -> [CLLocation] {
        let cutoffTime = Date().addingTimeInterval(-30) // Last 30 seconds
        
        return locationHistory.filter { location in
            location.timestamp > cutoffTime &&
            location.horizontalAccuracy > 0 &&
            location.horizontalAccuracy <= accuracyThreshold
        }
    }
    
    // MARK: - Location Utilities
    
    var bestAvailableLocation: CLLocation? {
        return averagedLocation ?? location
    }
    
    var isLocationAccurate: Bool {
        guard let currentLocation = bestAvailableLocation else { return false }
        return currentLocation.horizontalAccuracy > 0 && currentLocation.horizontalAccuracy <= accuracyThreshold
    }
    
    var locationStatusDescription: String {
        switch authorizationStatus {
        case .notDetermined:
            return "Location permission not requested"
        case .denied, .restricted:
            return "Location access denied"
        case .authorizedWhenInUse:
            return isLocationAccurate ? "High accuracy GPS" : "Acquiring GPS signal..."
        case .authorizedAlways:
            return isLocationAccurate ? "High accuracy GPS (Always)" : "Acquiring GPS signal..."
        @unknown default:
            return "Unknown location status"
        }
    }
    
    var accuracyDescription: String {
        guard let accuracy = bestAvailableLocation?.horizontalAccuracy, accuracy > 0 else {
            return "No GPS signal"
        }
        
        if accuracy <= 3 {
            return "Excellent (±\(Int(accuracy))m)"
        } else if accuracy <= 10 {
            return "Good (±\(Int(accuracy))m)"
        } else if accuracy <= 30 {
            return "Fair (±\(Int(accuracy))m)"
        } else {
            return "Poor (±\(Int(accuracy))m)"
        }
    }
    
    // MARK: - Distance and Direction Calculations
    
    func distanceToCoordinate(_ coordinate: CLLocationCoordinate2D) -> CLLocationDistance? {
        guard let currentLocation = bestAvailableLocation else { return nil }
        
        let targetLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return currentLocation.distance(from: targetLocation)
    }
    
    func bearingToCoordinate(_ coordinate: CLLocationCoordinate2D) -> CLLocationDirection? {
        guard let currentLocation = bestAvailableLocation else { return nil }
        
        let lat1 = currentLocation.coordinate.latitude * .pi / 180
        let lat2 = coordinate.latitude * .pi / 180
        let deltaLon = (coordinate.longitude - currentLocation.coordinate.longitude) * .pi / 180
        
        let x = sin(deltaLon) * cos(lat2)
        let y = cos(lat1) * sin(lat2) - (sin(lat1) * cos(lat2) * cos(deltaLon))
        
        let bearing = atan2(x, y) * 180 / .pi
        return (bearing + 360).truncatingRemainder(dividingBy: 360)
    }
    
    // MARK: - CLLocationManagerDelegate
    
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in
        guard let newLocation = locations.last else { return }
        
        // Filter out old or inaccurate locations
        let locationAge = abs(newLocation.timestamp.timeIntervalSinceNow)
        guard locationAge < 30.0 && newLocation.horizontalAccuracy > 0 else { return }
        
        location = newLocation
        locationAccuracy = newLocation.horizontalAccuracy
        
        // Add to history for averaging
        locationHistory.append(newLocation)
        
        // Keep only recent locations
        if locationHistory.count > maxLocationHistory {
            locationHistory.removeFirst()
        }
        
        // Save GPS track point if recording
        saveGPSTrackPoint(newLocation)
        
        errorMessage = nil
        
        print("📍 Location updated: \(newLocation.coordinate.latitude), \(newLocation.coordinate.longitude) (±\(Int(newLocation.horizontalAccuracy))m)")
        if isRecordingTrack {
            print("🛤️ Track: \(gpsTrackPoints.count) points, \(String(format: "%.1f", totalDistanceTraveled))m traveled, heading: \(String(format: "%.0f", directionOfTravel))°")
        }
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        Task { @MainActor in
            guard newHeading.headingAccuracy > 0 else { return }
            headingData = newHeading
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            errorMessage = "Location error: \(error.localizedDescription)"
            print("❌ Location error: \(error.localizedDescription)")
            
            // Handle different types of location errors
            if let clError = error as? CLError {
                switch clError.code {
                case .denied:
                    errorMessage = "Location access denied"
                case .locationUnknown:
                    errorMessage = "Unable to determine location"
                case .network:
                    errorMessage = "Network error while getting location"
                default:
                    errorMessage = "Location service error"
                }
            }
        }
    }
    
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            authorizationStatus = manager.authorizationStatus
            
            switch authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                if isTrackingLocation {
                    startLocationTracking()
                } else {
                    requestSingleLocationUpdate()
                }
                errorMessage = nil
            case .denied, .restricted:
                stopLocationTracking()
                errorMessage = "Location access denied. Please enable in Settings."
            case .notDetermined:
                break
            @unknown default:
                break
            }
            
            print("📱 Location authorization changed to: \(authorizationStatus.rawValue)")
        }
    }
}

// MARK: - Location Accuracy Extensions

extension CLAuthorizationStatus {
    var isAuthorized: Bool {
        return self == .authorizedWhenInUse || self == .authorizedAlways
    }
}

extension CLLocationCoordinate2D {
    var isValid: Bool {
        return CLLocationCoordinate2DIsValid(self)
    }
    
    func distance(to coordinate: CLLocationCoordinate2D) -> CLLocationDistance {
        let location1 = CLLocation(latitude: self.latitude, longitude: self.longitude)
        let location2 = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return location1.distance(from: location2)
    }
}

// MARK: - Location Display Helpers

extension SitePlanningLocationManager {
    
    /// Get formatted coordinate string for display
    func formattedCoordinates(_ location: CLLocation? = nil) -> String {
        let loc = location ?? bestAvailableLocation
        guard let coordinate = loc?.coordinate else {
            return "No location"
        }
        
        return String(format: "%.6f, %.6f", coordinate.latitude, coordinate.longitude)
    }
    
    /// Get formatted accuracy string for display
    func formattedAccuracy(_ location: CLLocation? = nil) -> String {
        let loc = location ?? bestAvailableLocation
        guard let accuracy = loc?.horizontalAccuracy, accuracy > 0 else {
            return "No GPS"
        }
        
        return "±\(Int(accuracy))m"
    }
    
    /// Check if current location is suitable for site planning (accurate enough)
    var isLocationSuitableForSitePlanning: Bool {
        guard let location = bestAvailableLocation else { return false }
        return location.horizontalAccuracy > 0 && location.horizontalAccuracy <= 10.0 // Within 10 meters
    }
} 