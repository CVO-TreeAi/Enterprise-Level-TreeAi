import Foundation
import MapKit
import CoreLocation

// MARK: - Site Measurement Tools

class SiteMeasurementTools {
    static let shared = SiteMeasurementTools()
    
    private init() {}
    
    // MARK: - Distance Calculations
    
    /// Calculate straight-line distance between two coordinates
    func calculateDistance(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let location1 = CLLocation(latitude: from.latitude, longitude: from.longitude)
        let location2 = CLLocation(latitude: to.latitude, longitude: to.longitude)
        return location1.distance(from: location2) // Returns meters
    }
    
    /// Calculate total distance along a path of coordinates
    func calculatePathDistance(_ coordinates: [CLLocationCoordinate2D]) -> Double {
        guard coordinates.count > 1 else { return 0 }
        
        var totalDistance: Double = 0
        for i in 0..<(coordinates.count - 1) {
            totalDistance += calculateDistance(from: coordinates[i], to: coordinates[i + 1])
        }
        return totalDistance
    }
    
    // MARK: - Area Calculations
    
    /// Calculate area of a polygon using the shoelace formula (accurate for small areas)
    func calculatePolygonArea(_ coordinates: [CLLocationCoordinate2D]) -> Double {
        guard coordinates.count >= 3 else { return 0 }
        
        // Convert to projected coordinates for more accurate area calculation
        let projectedPoints = coordinates.map { coordinate in
            // Use simple equirectangular projection for small areas
            let centerLat = coordinates.map { $0.latitude }.reduce(0, +) / Double(coordinates.count)
            let x = coordinate.longitude * cos(centerLat * .pi / 180.0)
            let y = coordinate.latitude
            return CGPoint(x: x, y: y)
        }
        
        // Apply shoelace formula
        var area: Double = 0
        let n = projectedPoints.count
        
        for i in 0..<n {
            let j = (i + 1) % n
            area += Double(projectedPoints[i].x * projectedPoints[j].y)
            area -= Double(projectedPoints[j].x * projectedPoints[i].y)
        }
        
        area = abs(area) / 2.0
        
        // Convert from degrees squared to square meters
        // At the equator, 1 degree ≈ 111,320 meters
        let metersPerDegree = 111320.0
        let centerLat = coordinates.map { $0.latitude }.reduce(0, +) / Double(coordinates.count)
        let latitudeCorrection = cos(centerLat * .pi / 180.0)
        
        return area * metersPerDegree * metersPerDegree * latitudeCorrection
    }
    
    /// Calculate area using MapKit's MKPolygon (alternative method)
    func calculatePolygonAreaMapKit(_ coordinates: [CLLocationCoordinate2D]) -> Double {
        guard coordinates.count >= 3 else { return 0 }
        
        var coords = coordinates
        let polygon = MKPolygon(coordinates: &coords, count: coordinates.count)
        
        // Use MKMapRect to calculate area
        let mapRect = polygon.boundingMapRect
        let area = mapRect.size.width * mapRect.size.height
        
        // Convert MKMapRect units to square meters
        let metersPerMapPoint = MKMapPointsPerMeterAtLatitude(coordinates.first!.latitude)
        return area / (metersPerMapPoint * metersPerMapPoint)
    }
    
    /// Calculate circular area from center and radius coordinates
    func calculateCircleArea(center: CLLocationCoordinate2D, edge: CLLocationCoordinate2D) -> Double {
        let radius = calculateDistance(from: center, to: edge)
        return .pi * radius * radius
    }
    
    // MARK: - Unit Conversions
    
    func convertDistance(_ distance: Double, from fromUnit: MeasurementUnit, to toUnit: MeasurementUnit) -> Double {
        // Convert to meters first
        let metersValue: Double
        switch fromUnit {
        case .meters:
            metersValue = distance
        case .feet:
            metersValue = distance * 0.3048
        case .yards:
            metersValue = distance * 0.9144
        default:
            metersValue = distance // Default to meters for area units
        }
        
        // Convert from meters to target unit
        switch toUnit {
        case .meters:
            return metersValue
        case .feet:
            return metersValue / 0.3048
        case .yards:
            return metersValue / 0.9144
        default:
            return metersValue // Default for area units
        }
    }
    
    func convertArea(_ area: Double, from fromUnit: MeasurementUnit, to toUnit: MeasurementUnit) -> Double {
        // Convert to square meters first
        let squareMetersValue: Double
        switch fromUnit {
        case .squareMeters:
            squareMetersValue = area
        case .squareFeet:
            squareMetersValue = area * 0.092903
        case .acres:
            squareMetersValue = area * 4046.86
        default:
            squareMetersValue = area // Default to square meters
        }
        
        // Convert from square meters to target unit
        switch toUnit {
        case .squareMeters:
            return squareMetersValue
        case .squareFeet:
            return squareMetersValue / 0.092903
        case .acres:
            return squareMetersValue / 4046.86
        default:
            return squareMetersValue
        }
    }
    
    // MARK: - Measurement Formatting
    
    func formatDistance(_ distance: Double, unit: MeasurementUnit, precision: Int = 1) -> String {
        let formatter = NumberFormatter()
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = precision
        formatter.numberStyle = .decimal
        
        let value = formatter.string(from: NSNumber(value: distance)) ?? "\(distance)"
        return "\(value) \(unit.abbreviation)"
    }
    
    func formatArea(_ area: Double, unit: MeasurementUnit, precision: Int = 2) -> String {
        let formatter = NumberFormatter()
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = precision
        formatter.numberStyle = .decimal
        
        let value = formatter.string(from: NSNumber(value: area)) ?? "\(area)"
        return "\(value) \(unit.abbreviation)"
    }
    
    // MARK: - Coordinate Utilities
    
    /// Calculate bearing between two coordinates
    func calculateBearing(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let lat1 = from.latitude * .pi / 180.0
        let lat2 = to.latitude * .pi / 180.0
        let deltaLon = (to.longitude - from.longitude) * .pi / 180.0
        
        let x = sin(deltaLon) * cos(lat2)
        let y = cos(lat1) * sin(lat2) - (sin(lat1) * cos(lat2) * cos(deltaLon))
        
        let bearing = atan2(x, y)
        return (bearing * 180.0 / .pi + 360.0).truncatingRemainder(dividingBy: 360.0)
    }
    
    /// Find center point of multiple coordinates
    func calculateCenterPoint(_ coordinates: [CLLocationCoordinate2D]) -> CLLocationCoordinate2D {
        guard !coordinates.isEmpty else { return CLLocationCoordinate2D() }
        
        let avgLat = coordinates.map { $0.latitude }.reduce(0, +) / Double(coordinates.count)
        let avgLon = coordinates.map { $0.longitude }.reduce(0, +) / Double(coordinates.count)
        
        return CLLocationCoordinate2D(latitude: avgLat, longitude: avgLon)
    }
    
    /// Check if coordinate is within polygon
    func isCoordinate(_ coordinate: CLLocationCoordinate2D, insidePolygon polygon: [CLLocationCoordinate2D]) -> Bool {
        guard polygon.count >= 3 else { return false }
        
        var isInside = false
        let x = coordinate.longitude
        let y = coordinate.latitude
        
        var j = polygon.count - 1
        for i in 0..<polygon.count {
            let xi = polygon[i].longitude
            let yi = polygon[i].latitude
            let xj = polygon[j].longitude
            let yj = polygon[j].latitude
            
            if ((yi > y) != (yj > y)) && (x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
                isInside.toggle()
            }
            j = i
        }
        
        return isInside
    }
}

// MARK: - Measurement Unit Extensions

extension MeasurementUnit {
    var abbreviation: String {
        switch self {
        case .feet: return "ft"
        case .meters: return "m"
        case .yards: return "yd"
        case .acres: return "ac"
        case .squareFeet: return "sq ft"
        case .squareMeters: return "sq m"
        }
    }
    
    var isAreaUnit: Bool {
        switch self {
        case .acres, .squareFeet, .squareMeters:
            return true
        default:
            return false
        }
    }
    
    var isDistanceUnit: Bool {
        return !isAreaUnit
    }
}

// MARK: - Measurement Creation Helpers

extension SiteMeasurementTools {
    
    /// Create a distance measurement between two points
    func createDistanceMeasurement(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D, unit: MeasurementUnit = .feet, label: String? = nil) -> SiteMeasurementData {
        let distance = calculateDistance(from: from, to: to)
        let convertedDistance = convertDistance(distance, from: .meters, to: unit)
        
        let measurementLabel = label ?? "Distance: \(formatDistance(convertedDistance, unit: unit))"
        
        return SiteMeasurementData(
            coordinates: [from, to],
            type: .distance,
            value: convertedDistance,
            unit: unit,
            label: measurementLabel
        )
    }
    
    /// Create an area measurement for a polygon
    func createAreaMeasurement(coordinates: [CLLocationCoordinate2D], unit: MeasurementUnit = .acres, label: String? = nil) -> SiteMeasurementData {
        let area = calculatePolygonArea(coordinates)
        let convertedArea = convertArea(area, from: .squareMeters, to: unit)
        
        let measurementLabel = label ?? "Area: \(formatArea(convertedArea, unit: unit))"
        
        return SiteMeasurementData(
            coordinates: coordinates,
            type: .area,
            value: convertedArea,
            unit: unit,
            label: measurementLabel
        )
    }
} 