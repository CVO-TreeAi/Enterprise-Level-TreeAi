import Foundation
import MapKit
import CoreLocation
import UIKit

// MARK: - Site Plan Data Models

struct SitePlanData: Codable {
    let id: UUID
    let projectId: UUID
    let annotations: [SiteAnnotationData]
    let drawings: [SiteDrawingData]
    let measurements: [SiteMeasurementData]
    let overlays: [SitePlanOverlayData]
    let mapBounds: MapBoundsData
    let createdAt: Date
    let updatedAt: Date
    
    init(projectId: UUID) {
        self.id = UUID()
        self.projectId = projectId
        self.annotations = []
        self.drawings = []
        self.measurements = []
        self.overlays = []
        self.mapBounds = MapBoundsData(center: CLLocationCoordinate2D(latitude: 0, longitude: 0), span: 0.01)
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    init(id: UUID, projectId: UUID, annotations: [SiteAnnotationData], drawings: [SiteDrawingData], measurements: [SiteMeasurementData], overlays: [SitePlanOverlayData], mapBounds: MapBoundsData, createdAt: Date, updatedAt: Date) {
        self.id = id
        self.projectId = projectId
        self.annotations = annotations
        self.drawings = drawings
        self.measurements = measurements
        self.overlays = overlays
        self.mapBounds = mapBounds
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

// MARK: - Site Annotation Data

struct SiteAnnotationData: Codable, Identifiable {
    let id: UUID
    let coordinate: CoordinateData
    let title: String
    let subtitle: String?
    let type: SiteAnnotationType
    let notes: String?
    let createdAt: Date
    
    init(coordinate: CLLocationCoordinate2D, title: String, type: SiteAnnotationType, notes: String? = nil) {
        self.id = UUID()
        self.coordinate = CoordinateData(coordinate: coordinate)
        self.title = title
        self.subtitle = type.subtitle
        self.type = type
        self.notes = notes
        self.createdAt = Date()
    }
}

enum SiteAnnotationType: Codable {
    case tree(species: String, diameter: Double, height: Double, condition: TreeCondition)
    case hazard(type: HazardType, severity: HazardSeverity, description: String)
    case equipment(name: String, type: EquipmentType)
    case marker(color: MarkerColor, description: String)
    case workZone(type: WorkZoneType, priority: Int)
    case accessPoint(type: AccessType, description: String)
    
    var subtitle: String {
        switch self {
        case .tree(let species, let diameter, _, let condition):
            return "\(species) - \(Int(diameter))\" DBH - \(condition.rawValue)"
        case .hazard(let type, let severity, _):
            return "\(type.rawValue) - \(severity.rawValue)"
        case .equipment(let name, let type):
            return "\(name) (\(type.rawValue))"
        case .marker(_, let description):
            return description
        case .workZone(let type, let priority):
            return "\(type.rawValue) - Priority \(priority)"
        case .accessPoint(let type, let description):
            return "\(type.rawValue) - \(description)"
        }
    }
    
    var systemImage: String {
        switch self {
        case .tree: return "tree.fill"
        case .hazard: return "exclamationmark.triangle.fill"
        case .equipment: return "wrench.and.screwdriver.fill"
        case .marker: return "mappin.circle.fill"
        case .workZone: return "rectangle.dashed"
        case .accessPoint: return "car.fill"
        }
    }
    
    var color: MarkerColor {
        switch self {
        case .tree: return .green
        case .hazard(_, let severity, _):
            switch severity {
            case .low: return .yellow
            case .medium: return .orange
            case .high: return .red
            case .critical: return .purple
            }
        case .equipment: return .blue
        case .marker(let color, _): return color
        case .workZone: return .teal
        case .accessPoint: return .gray
        }
    }
}

enum TreeCondition: String, CaseIterable, Codable {
    case excellent = "Excellent"
    case good = "Good"
    case fair = "Fair"
    case poor = "Poor"
    case hazardous = "Hazardous"
    case dead = "Dead"
}

enum HazardType: String, CaseIterable, Codable {
    case deadBranch = "Dead Branch"
    case leaningTree = "Leaning Tree"
    case rootDamage = "Root Damage"
    case powerLine = "Power Line"
    case structure = "Structure"
    case underground = "Underground Utility"
    case steep = "Steep Terrain"
    case wetArea = "Wet Area"
    case other = "Other"
}

enum HazardSeverity: String, CaseIterable, Codable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case critical = "Critical"
}

enum EquipmentType: String, CaseIterable, Codable {
    case chipper = "Chipper"
    case stumpGrinder = "Stump Grinder"
    case crane = "Crane"
    case bucket = "Bucket Truck"
    case trailer = "Trailer"
    case other = "Other"
}

enum MarkerColor: String, CaseIterable, Codable {
    case red = "Red"
    case orange = "Orange"
    case yellow = "Yellow"  
    case green = "Green"
    case blue = "Blue"
    case purple = "Purple"
    case teal = "Teal"
    case gray = "Gray"
    
    var uiColor: UIColor {
        switch self {
        case .red: return .systemRed
        case .orange: return .systemOrange
        case .yellow: return .systemYellow
        case .green: return .systemGreen
        case .blue: return .systemBlue
        case .purple: return .systemPurple
        case .teal: return .systemTeal
        case .gray: return .systemGray
        }
    }
}

enum WorkZoneType: String, CaseIterable, Codable {
    case removal = "Tree Removal"
    case pruning = "Pruning"
    case treatment = "Treatment"
    case planting = "Planting"
    case cleanup = "Cleanup"
    case staging = "Staging Area"
}

enum AccessType: String, CaseIterable, Codable {
    case vehicle = "Vehicle Access"
    case equipment = "Equipment Access"
    case pedestrian = "Pedestrian Only"
    case restricted = "Restricted Access"
}

// MARK: - Site Drawing Data

struct SiteDrawingData: Codable, Identifiable {
    let id: UUID
    let coordinates: [CoordinateData]
    let type: DrawingType
    let color: MarkerColor
    let lineWidth: Double
    let notes: String?
    let createdAt: Date
    
    init(coordinates: [CLLocationCoordinate2D], type: DrawingType, color: MarkerColor = .blue, lineWidth: Double = 2.0, notes: String? = nil) {
        self.id = UUID()
        self.coordinates = coordinates.map { CoordinateData(coordinate: $0) }
        self.type = type
        self.color = color
        self.lineWidth = lineWidth
        self.notes = notes
        self.createdAt = Date()
    }
}

enum DrawingType: String, CaseIterable, Codable {
    case line = "Line"
    case polygon = "Polygon"
    case circle = "Circle"
    case rectangle = "Rectangle"
    case arrow = "Arrow"
    case boundary = "Property Boundary"
    case workArea = "Work Area"
}

// MARK: - Site Measurement Data

struct SiteMeasurementData: Codable, Identifiable {
    let id: UUID
    let coordinates: [CoordinateData]
    let type: MeasurementType
    let value: Double
    let unit: MeasurementUnit
    let label: String
    let notes: String?
    let createdAt: Date
    
    init(coordinates: [CLLocationCoordinate2D], type: MeasurementType, value: Double, unit: MeasurementUnit, label: String, notes: String? = nil) {
        self.id = UUID()
        self.coordinates = coordinates.map { CoordinateData(coordinate: $0) }
        self.type = type
        self.value = value
        self.unit = unit
        self.label = label
        self.notes = notes
        self.createdAt = Date()
    }
}

enum MeasurementType: String, CaseIterable, Codable {
    case distance = "Distance"
    case area = "Area"
    case perimeter = "Perimeter"
    case radius = "Radius"
}

enum MeasurementUnit: String, CaseIterable, Codable {
    case feet = "Feet"
    case meters = "Meters"
    case yards = "Yards"
    case acres = "Acres"
    case squareFeet = "Square Feet"
    case squareMeters = "Square Meters"
}

// MARK: - Supporting Data Types

struct CoordinateData: Codable {
    let latitude: Double
    let longitude: Double
    
    init(coordinate: CLLocationCoordinate2D) {
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
    }
    
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct MapBoundsData: Codable {
    let center: CoordinateData
    let latitudeDelta: Double
    let longitudeDelta: Double
    
    init(center: CLLocationCoordinate2D, span: Double) {
        self.center = CoordinateData(coordinate: center)
        self.latitudeDelta = span
        self.longitudeDelta = span
    }
    
    var region: MKCoordinateRegion {
        MKCoordinateRegion(
            center: center.coordinate,
            span: MKCoordinateSpan(latitudeDelta: latitudeDelta, longitudeDelta: longitudeDelta)
        )
    }
} 