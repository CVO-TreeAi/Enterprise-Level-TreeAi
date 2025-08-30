import Foundation
import MapKit
import CoreLocation
import UIKit
import SwiftUI
import Combine

// MARK: - Global Site Planning Data Models

struct GlobalSitePlanData: Codable {
    let id: UUID
    let annotations: [GlobalSiteAnnotationData]
    let workAreas: [WorkAreaData]
    let measurements: [GlobalMeasurementData]
    let notes: [SiteNoteData]
    let createdAt: Date
    let updatedAt: Date
    
    init() {
        self.id = UUID()
        self.annotations = []
        self.workAreas = []
        self.measurements = []
        self.notes = []
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

// MARK: - Global Site Annotation Data

struct GlobalSiteAnnotationData: Codable, Identifiable {
    let id: UUID
    let coordinate: CoordinateData
    let title: String
    let type: GlobalAnnotationType
    let notes: String?
    let tags: [String]
    let createdAt: Date
    let updatedAt: Date
    
    init(coordinate: CLLocationCoordinate2D, title: String, type: GlobalAnnotationType, notes: String? = nil, tags: [String] = []) {
        self.id = UUID()
        self.coordinate = CoordinateData(coordinate: coordinate)
        self.title = title
        self.type = type
        self.notes = notes
        self.tags = tags
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

enum GlobalAnnotationType: String, CaseIterable, Codable {
    case tree = "Tree"
    case hazard = "Hazard"
    case equipment = "Equipment"
    case access = "Access Point"
    case landmark = "Landmark"
    case customer = "Customer Property"
    case parking = "Parking"
    case utility = "Utility"
    
    var systemImage: String {
        switch self {
        case .tree: return "tree.fill"
        case .hazard: return "exclamationmark.triangle.fill"
        case .equipment: return "wrench.and.screwdriver.fill"
        case .access: return "car.fill"
        case .landmark: return "star.fill"
        case .customer: return "house.fill"
        case .parking: return "p.circle.fill"
        case .utility: return "bolt.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .tree: return .green
        case .hazard: return .red
        case .equipment: return .blue
        case .access: return .teal
        case .landmark: return .yellow
        case .customer: return .purple
        case .parking: return .gray
        case .utility: return .orange
        }
    }
}

// MARK: - Work Area Data (Drawable Boundaries)

struct WorkAreaData: Codable, Identifiable {
    let id: UUID
    let name: String
    let coordinates: [CoordinateData] // Polygon boundary points
    let type: WorkAreaType
    let notes: String?
    let estimatedHours: Double?
    let difficulty: WorkDifficulty
    let tags: [String]
    let createdAt: Date
    let updatedAt: Date
    
    init(name: String, coordinates: [CLLocationCoordinate2D], type: WorkAreaType, notes: String? = nil, estimatedHours: Double? = nil, difficulty: WorkDifficulty = .medium, tags: [String] = []) {
        self.id = UUID()
        self.name = name
        self.coordinates = coordinates.map { CoordinateData(coordinate: $0) }
        self.type = type
        self.notes = notes
        self.estimatedHours = estimatedHours
        self.difficulty = difficulty
        self.tags = tags
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    var area: Double {
        // Calculate area in square meters
        let coords = coordinates.map { $0.coordinate }
        return AreaCalculator.calculatePolygonArea(coordinates: coords)
    }
    
    var formattedArea: String {
        let acres = area * 0.000247105 // Convert square meters to acres
        if acres < 0.1 {
            return String(format: "%.0f sq ft", area * 10.7639) // Convert to square feet for small areas
        } else {
            return String(format: "%.2f acres", acres)
        }
    }
}

enum WorkAreaType: String, CaseIterable, Codable {
    case treeRemoval = "Tree Removal"
    case treeTrimming = "Tree Trimming"
    case stumpGrinding = "Stump Grinding"
    case landClearing = "Land Clearing"
    case forestryMulching = "Forestry Mulching"
    case cleanup = "Cleanup Area"
    case staging = "Staging Area"
    case exclusion = "Exclusion Zone"
    
    var color: Color {
        switch self {
        case .treeRemoval: return .red.opacity(0.3)
        case .treeTrimming: return .orange.opacity(0.3)
        case .stumpGrinding: return .brown.opacity(0.3)
        case .landClearing: return .yellow.opacity(0.3)
        case .forestryMulching: return .green.opacity(0.3)
        case .cleanup: return .blue.opacity(0.3)
        case .staging: return .purple.opacity(0.3)
        case .exclusion: return .red.opacity(0.5)
        }
    }
    
    var systemImage: String {
        switch self {
        case .treeRemoval: return "tree.fill"
        case .treeTrimming: return "scissors"
        case .stumpGrinding: return "gear"
        case .landClearing: return "leaf.fill"
        case .forestryMulching: return "forest.fill"
        case .cleanup: return "trash.fill"
        case .staging: return "square.stack.3d.up.fill"
        case .exclusion: return "xmark.octagon.fill"
        }
    }
}

enum WorkDifficulty: String, CaseIterable, Codable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
    case extreme = "Extreme"
    
    var color: Color {
        switch self {
        case .easy: return .green
        case .medium: return .yellow
        case .hard: return .orange
        case .extreme: return .red
        }
    }
    
    var multiplier: Double {
        switch self {
        case .easy: return 1.0
        case .medium: return 1.2
        case .hard: return 1.5
        case .extreme: return 2.0
        }
    }
}

// MARK: - Global Measurement Data

struct GlobalMeasurementData: Codable, Identifiable {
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

// MARK: - Site Note Data

struct SiteNoteData: Codable, Identifiable {
    let id: UUID
    let coordinate: CoordinateData
    let title: String
    let content: String
    let tags: [String]
    let imageData: Data?
    let createdAt: Date
    let updatedAt: Date
    
    init(coordinate: CLLocationCoordinate2D, title: String, content: String, tags: [String] = [], imageData: Data? = nil) {
        self.id = UUID()
        self.coordinate = CoordinateData(coordinate: coordinate)
        self.title = title
        self.content = content
        self.tags = tags
        self.imageData = imageData
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

// MARK: - Supporting Types
// Note: Using CoordinateData, MeasurementType, and MeasurementUnit from SitePlanData.swift

// MARK: - Area Calculator

class AreaCalculator {
    static func calculatePolygonArea(coordinates: [CLLocationCoordinate2D]) -> Double {
        guard coordinates.count >= 3 else { return 0 }
        
        // Convert to projected coordinates (simple approximation)
        let earthRadius = 6371000.0 // meters
        let avgLat = coordinates.map { $0.latitude }.reduce(0, +) / Double(coordinates.count)
        let cosLat = cos(avgLat * .pi / 180.0)
        
        var area = 0.0
        let n = coordinates.count
        
        for i in 0..<n {
            let j = (i + 1) % n
            let xi = coordinates[i].longitude * .pi / 180.0 * earthRadius * cosLat
            let yi = coordinates[i].latitude * .pi / 180.0 * earthRadius
            let xj = coordinates[j].longitude * .pi / 180.0 * earthRadius * cosLat
            let yj = coordinates[j].latitude * .pi / 180.0 * earthRadius
            
            area += xi * yj - xj * yi
        }
        
        return abs(area / 2.0)
    }
}

// MARK: - Global Site Planning Manager

@MainActor
class GlobalSitePlanningManager: ObservableObject {
    static let shared = GlobalSitePlanningManager()
    
    @Published var sitePlanData: GlobalSitePlanData
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let userDefaults = UserDefaults.standard
    private let sitePlanKey = "GlobalSitePlanData"
    
    private init() {
        // Load existing data or create new
        if let data = userDefaults.data(forKey: sitePlanKey),
           let sitePlan = try? JSONDecoder().decode(GlobalSitePlanData.self, from: data) {
            self.sitePlanData = sitePlan
        } else {
            self.sitePlanData = GlobalSitePlanData()
        }
    }
    
    // MARK: - Save/Load
    
    func saveSitePlan() {
        do {
            let data = try JSONEncoder().encode(sitePlanData)
            userDefaults.set(data, forKey: sitePlanKey)
            print("✅ Global site plan saved successfully")
        } catch {
            errorMessage = "Failed to save site plan: \(error.localizedDescription)"
            print("❌ Failed to save global site plan: \(error)")
        }
    }
    
    // MARK: - Annotations
    
    func addAnnotation(_ annotation: GlobalSiteAnnotationData) {
        let updatedData = sitePlanData
        var annotations = updatedData.annotations
        annotations.append(annotation)
        
        sitePlanData = GlobalSitePlanData(
            id: updatedData.id,
            annotations: annotations,
            workAreas: updatedData.workAreas,
            measurements: updatedData.measurements,
            notes: updatedData.notes,
            createdAt: updatedData.createdAt,
            updatedAt: Date()
        )
        saveSitePlan()
    }
    
    func removeAnnotation(_ annotation: GlobalSiteAnnotationData) {
        let updatedData = sitePlanData
        var annotations = updatedData.annotations
        annotations.removeAll { $0.id == annotation.id }
        
        sitePlanData = GlobalSitePlanData(
            id: updatedData.id,
            annotations: annotations,
            workAreas: updatedData.workAreas,
            measurements: updatedData.measurements,
            notes: updatedData.notes,
            createdAt: updatedData.createdAt,
            updatedAt: Date()
        )
        saveSitePlan()
    }
    
    func updateAnnotation(_ annotation: GlobalSiteAnnotationData) {
        let updatedData = sitePlanData
        var annotations = updatedData.annotations
        
        if let index = annotations.firstIndex(where: { $0.id == annotation.id }) {
            annotations[index] = annotation
            
            sitePlanData = GlobalSitePlanData(
                id: updatedData.id,
                annotations: annotations,
                workAreas: updatedData.workAreas,
                measurements: updatedData.measurements,
                notes: updatedData.notes,
                createdAt: updatedData.createdAt,
                updatedAt: Date()
            )
            saveSitePlan()
        }
    }
    
    func duplicateAnnotation(_ annotation: GlobalSiteAnnotationData) {
        // Create new annotation with slightly offset position
        let offset = 0.0001 // Small offset to avoid exact overlap
        let newCoordinate = CLLocationCoordinate2D(
            latitude: annotation.coordinate.latitude + offset,
            longitude: annotation.coordinate.longitude + offset
        )
        
        let duplicatedAnnotation = GlobalSiteAnnotationData(
            coordinate: newCoordinate,
            title: "\(annotation.title) (Copy)",
            type: annotation.type,
            notes: annotation.notes,
            tags: annotation.tags
        )
        
        addAnnotation(duplicatedAnnotation)
    }
    
    // MARK: - Work Areas
    
    func addWorkArea(_ workArea: WorkAreaData) {
        let updatedData = sitePlanData
        var workAreas = updatedData.workAreas
        workAreas.append(workArea)
        
        sitePlanData = GlobalSitePlanData(
            id: updatedData.id,
            annotations: updatedData.annotations,
            workAreas: workAreas,
            measurements: updatedData.measurements,
            notes: updatedData.notes,
            createdAt: updatedData.createdAt,
            updatedAt: Date()
        )
        saveSitePlan()
    }
    
    func removeWorkArea(_ workArea: WorkAreaData) {
        let updatedData = sitePlanData
        var workAreas = updatedData.workAreas
        workAreas.removeAll { $0.id == workArea.id }
        
        sitePlanData = GlobalSitePlanData(
            id: updatedData.id,
            annotations: updatedData.annotations,
            workAreas: workAreas,
            measurements: updatedData.measurements,
            notes: updatedData.notes,
            createdAt: updatedData.createdAt,
            updatedAt: Date()
        )
        saveSitePlan()
    }
    
    func updateWorkArea(_ workArea: WorkAreaData) {
        let updatedData = sitePlanData
        var workAreas = updatedData.workAreas
        
        if let index = workAreas.firstIndex(where: { $0.id == workArea.id }) {
            workAreas[index] = workArea
            
            sitePlanData = GlobalSitePlanData(
                id: updatedData.id,
                annotations: updatedData.annotations,
                workAreas: workAreas,
                measurements: updatedData.measurements,
                notes: updatedData.notes,
                createdAt: updatedData.createdAt,
                updatedAt: Date()
            )
            saveSitePlan()
        }
    }
    
    func duplicateWorkArea(_ workArea: WorkAreaData) {
        // Create new work area with slightly offset coordinates
        let offset = 0.0001
        let offsetCoordinates = workArea.coordinates.map { coord in
            CLLocationCoordinate2D(
                latitude: coord.latitude + offset,
                longitude: coord.longitude + offset
            )
        }
        
        let duplicatedWorkArea = WorkAreaData(
            name: "\(workArea.name) (Copy)",
            coordinates: offsetCoordinates,
            type: workArea.type,
            notes: workArea.notes,
            estimatedHours: workArea.estimatedHours,
            difficulty: workArea.difficulty,
            tags: workArea.tags
        )
        
        addWorkArea(duplicatedWorkArea)
    }
    
    // MARK: - Notes
    
    func addNote(_ note: SiteNoteData) {
        let updatedData = sitePlanData
        var notes = updatedData.notes
        notes.append(note)
        
        sitePlanData = GlobalSitePlanData(
            id: updatedData.id,
            annotations: updatedData.annotations,
            workAreas: updatedData.workAreas,
            measurements: updatedData.measurements,
            notes: notes,
            createdAt: updatedData.createdAt,
            updatedAt: Date()
        )
        saveSitePlan()
    }
    
    func removeNote(_ note: SiteNoteData) {
        let updatedData = sitePlanData
        var notes = updatedData.notes
        notes.removeAll { $0.id == note.id }
        
        sitePlanData = GlobalSitePlanData(
            id: updatedData.id,
            annotations: updatedData.annotations,
            workAreas: updatedData.workAreas,
            measurements: updatedData.measurements,
            notes: notes,
            createdAt: updatedData.createdAt,
            updatedAt: Date()
        )
        saveSitePlan()
    }
    
    func updateNote(_ note: SiteNoteData) {
        let updatedData = sitePlanData
        var notes = updatedData.notes
        
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            notes[index] = note
            
            sitePlanData = GlobalSitePlanData(
                id: updatedData.id,
                annotations: updatedData.annotations,
                workAreas: updatedData.workAreas,
                measurements: updatedData.measurements,
                notes: notes,
                createdAt: updatedData.createdAt,
                updatedAt: Date()
            )
            saveSitePlan()
        }
    }
    
    func duplicateNote(_ note: SiteNoteData) {
        // Create new note with slightly offset position
        let offset = 0.0001
        let newCoordinate = CLLocationCoordinate2D(
            latitude: note.coordinate.latitude + offset,
            longitude: note.coordinate.longitude + offset
        )
        
        let duplicatedNote = SiteNoteData(
            coordinate: newCoordinate,
            title: "\(note.title) (Copy)",
            content: note.content,
            tags: note.tags,
            imageData: note.imageData
        )
        
        addNote(duplicatedNote)
    }
    
    // MARK: - Search and Filter
    
    func filterAnnotations(by type: GlobalAnnotationType) -> [GlobalSiteAnnotationData] {
        return sitePlanData.annotations.filter { $0.type == type }
    }
    
    func filterWorkAreas(by type: WorkAreaType) -> [WorkAreaData] {
        return sitePlanData.workAreas.filter { $0.type == type }
    }
    
    func searchByTags(_ tags: [String]) -> (annotations: [GlobalSiteAnnotationData], workAreas: [WorkAreaData], notes: [SiteNoteData]) {
        let annotations = sitePlanData.annotations.filter { annotation in
            tags.allSatisfy { tag in annotation.tags.contains(tag) }
        }
        
        let workAreas = sitePlanData.workAreas.filter { workArea in
            tags.allSatisfy { tag in workArea.tags.contains(tag) }
        }
        
        let notes = sitePlanData.notes.filter { note in
            tags.allSatisfy { tag in note.tags.contains(tag) }
        }
        
        return (annotations, workAreas, notes)
    }
}

// MARK: - Helper Extensions

extension GlobalSitePlanData {
    init(id: UUID, annotations: [GlobalSiteAnnotationData], workAreas: [WorkAreaData], measurements: [GlobalMeasurementData], notes: [SiteNoteData], createdAt: Date, updatedAt: Date) {
        self.id = id
        self.annotations = annotations
        self.workAreas = workAreas
        self.measurements = measurements
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
} 