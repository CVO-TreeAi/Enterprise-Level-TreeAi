import Foundation
import MapKit
import CoreLocation
import CoreData
import Combine

@MainActor
class SitePlanningViewModel: ObservableObject {
    @Published var sitePlan: SitePlanData
    @Published var mapRegion = MKCoordinateRegion()
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let project: Project
    private let context = PersistenceController.shared.container.viewContext
    private let measurementTools = SiteMeasurementTools.shared
    private var cancellables = Set<AnyCancellable>()
    
    init(project: Project) {
        self.project = project
        
        // Load existing site plan or create new one
        if let existingSitePlanData = project.sitePlanData,
           let sitePlanData = try? JSONDecoder().decode(SitePlanData.self, from: existingSitePlanData) {
            self.sitePlan = sitePlanData
            self.mapRegion = sitePlanData.mapBounds.region
        } else {
            self.sitePlan = SitePlanData(projectId: project.id!)
            self.mapRegion = MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194), // Default to SF
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            )
        }
        
        setupBindings()
    }
    
    private func setupBindings() {
        // Auto-save when site plan changes
        $sitePlan
            .dropFirst() // Skip initial value
            .debounce(for: .seconds(2), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.saveSitePlan()
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Map Region Management
    
    func centerMapOn(coordinate: CLLocationCoordinate2D, span: Double = 0.01) {
        mapRegion = MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)
        )
        updateMapBounds()
    }
    
    func updateMapRegion(_ region: MKCoordinateRegion) {
        mapRegion = region
        updateMapBounds()
    }
    
    private func updateMapBounds() {
        let newBounds = MapBoundsData(
            center: mapRegion.center,
            span: max(mapRegion.span.latitudeDelta, mapRegion.span.longitudeDelta)
        )
        
        // Update map bounds
        
        sitePlan = SitePlanData(
            id: sitePlan.id,
            projectId: sitePlan.projectId,
            annotations: sitePlan.annotations,
            drawings: sitePlan.drawings,
            measurements: sitePlan.measurements,
            overlays: sitePlan.overlays,
            mapBounds: newBounds,
            createdAt: sitePlan.createdAt,
            updatedAt: Date()
        )
    }
    
    // MARK: - Address Search
    
    func searchForAddress(_ address: String) {
        isLoading = true
        errorMessage = nil
        
        let geocoder = CLGeocoder()
        geocoder.geocodeAddressString(address) { [weak self] placemarks, error in
            DispatchQueue.main.async {
                self?.isLoading = false
                
                if let error = error {
                    self?.errorMessage = "Address search failed: \(error.localizedDescription)"
                    return
                }
                
                guard let coordinate = placemarks?.first?.location?.coordinate else {
                    self?.errorMessage = "No location found for address"
                    return
                }
                
                self?.centerMapOn(coordinate: coordinate, span: 0.005) // Closer zoom for addresses
            }
        }
    }
    
    // MARK: - Annotation Management
    
    func addAnnotation(_ annotation: SiteAnnotationData) {
        var updatedAnnotations = sitePlan.annotations
        updatedAnnotations.append(annotation)
        
        updateSitePlan(annotations: updatedAnnotations)
    }
    
    func removeAnnotation(_ annotation: SiteAnnotationData) {
        var updatedAnnotations = sitePlan.annotations
        updatedAnnotations.removeAll { $0.id == annotation.id }
        
        updateSitePlan(annotations: updatedAnnotations)
    }
    
    func updateAnnotation(_ annotation: SiteAnnotationData) {
        var updatedAnnotations = sitePlan.annotations
        if let index = updatedAnnotations.firstIndex(where: { $0.id == annotation.id }) {
            updatedAnnotations[index] = annotation
            updateSitePlan(annotations: updatedAnnotations)
        }
    }
    
    // MARK: - Drawing Management
    
    func addDrawing(_ drawing: SiteDrawingData) {
        var updatedDrawings = sitePlan.drawings
        updatedDrawings.append(drawing)
        
        updateSitePlan(drawings: updatedDrawings)
    }
    
    func removeDrawing(_ drawing: SiteDrawingData) {
        var updatedDrawings = sitePlan.drawings
        updatedDrawings.removeAll { $0.id == drawing.id }
        
        updateSitePlan(drawings: updatedDrawings)
    }
    
    // MARK: - Measurement Management
    
    func addMeasurement(_ measurement: SiteMeasurementData) {
        var updatedMeasurements = sitePlan.measurements
        updatedMeasurements.append(measurement)
        
        updateSitePlan(measurements: updatedMeasurements)
    }
    
    func removeMeasurement(_ measurement: SiteMeasurementData) {
        var updatedMeasurements = sitePlan.measurements
        updatedMeasurements.removeAll { $0.id == measurement.id }
        
        updateSitePlan(measurements: updatedMeasurements)
    }
    
    // MARK: - Overlay Management
    
    func addOverlay(_ overlay: SitePlanOverlayData) {
        var updatedOverlays = sitePlan.overlays
        updatedOverlays.append(overlay)
        
        updateSitePlan(overlays: updatedOverlays)
    }
    
    func removeOverlay(_ overlay: SitePlanOverlayData) {
        var updatedOverlays = sitePlan.overlays
        updatedOverlays.removeAll { $0.id == overlay.id }
        
        updateSitePlan(overlays: updatedOverlays)
    }
    
    func updateOverlay(_ overlay: SitePlanOverlayData) {
        var updatedOverlays = sitePlan.overlays
        if let index = updatedOverlays.firstIndex(where: { $0.id == overlay.id }) {
            updatedOverlays[index] = overlay
            updateSitePlan(overlays: updatedOverlays)
        }
    }
    
    func reorderOverlays(_ overlays: [SitePlanOverlayData]) {
        updateSitePlan(overlays: overlays)
    }
    
    // MARK: - Batch Operations
    
    func clearAllAnnotations() {
        updateSitePlan(annotations: [])
    }
    
    func clearAllDrawings() {
        updateSitePlan(drawings: [])
    }
    
    func clearAllMeasurements() {
        updateSitePlan(measurements: [])
    }
    
    func clearAllOverlays() {
        updateSitePlan(overlays: [])
    }
    
    func clearSitePlan() {
        sitePlan = SitePlanData(projectId: project.id!)
    }
    
    // MARK: - Site Plan Utilities
    
    func getAnnotationsByType(_ type: SiteAnnotationType) -> [SiteAnnotationData] {
        return sitePlan.annotations.filter { annotation in
            switch (annotation.type, type) {
            case (.tree, .tree), (.hazard, .hazard), (.equipment, .equipment),
                 (.marker, .marker), (.workZone, .workZone), (.accessPoint, .accessPoint):
                return true
            default:
                return false
            }
        }
    }
    
    func getTotalMeasuredArea() -> Double {
        return sitePlan.measurements
            .filter { $0.type == .area }
            .reduce(0) { total, measurement in
                // Convert all to acres for consistency
                if measurement.unit == .acres {
                    return total + measurement.value
                } else {
                    return total + measurementTools.convertArea(measurement.value, from: measurement.unit, to: .acres)
                }
            }
    }
    
    func getTotalMeasuredDistance() -> Double {
        return sitePlan.measurements
            .filter { $0.type == .distance }
            .reduce(0) { total, measurement in
                // Convert all to feet for consistency
                if measurement.unit == .feet {
                    return total + measurement.value
                } else {
                    return total + measurementTools.convertDistance(measurement.value, from: measurement.unit, to: .feet)
                }
            }
    }
    
    func getAnnotationCount(by type: SiteAnnotationType) -> Int {
        return getAnnotationsByType(type).count
    }
    
    // MARK: - Site Plan Analysis
    
    func generateSiteSummary() -> SiteSummary {
        let treeCount = getAnnotationCount(by: .tree(species: "", diameter: 0, height: 0, condition: .good))
        let hazardCount = getAnnotationCount(by: .hazard(type: .other, severity: .low, description: ""))
        let workZoneCount = getAnnotationCount(by: .workZone(type: .removal, priority: 1))
        let totalArea = getTotalMeasuredArea()
        let totalDistance = getTotalMeasuredDistance()
        
        return SiteSummary(
            totalAnnotations: sitePlan.annotations.count,
            treeCount: treeCount,
            hazardCount: hazardCount,
            workZoneCount: workZoneCount,
            totalMeasuredArea: totalArea,
            totalMeasuredDistance: totalDistance,
            drawingCount: sitePlan.drawings.count,
            lastUpdated: sitePlan.updatedAt
        )
    }
    
    // MARK: - Data Persistence
    
    private func updateSitePlan(
        annotations: [SiteAnnotationData]? = nil,
        drawings: [SiteDrawingData]? = nil,
        measurements: [SiteMeasurementData]? = nil,
        overlays: [SitePlanOverlayData]? = nil
    ) {
        sitePlan = SitePlanData(
            id: sitePlan.id,
            projectId: sitePlan.projectId,
            annotations: annotations ?? sitePlan.annotations,
            drawings: drawings ?? sitePlan.drawings,
            measurements: measurements ?? sitePlan.measurements,
            overlays: overlays ?? sitePlan.overlays,
            mapBounds: sitePlan.mapBounds,
            createdAt: sitePlan.createdAt,
            updatedAt: Date()
        )
    }
    
    func saveSitePlan() {
        do {
            let sitePlanData = try JSONEncoder().encode(sitePlan)
            project.sitePlanData = sitePlanData
            project.updatedAt = Date()
            
            try context.save()
            print("✅ Site plan saved successfully")
        } catch {
            errorMessage = "Failed to save site plan: \(error.localizedDescription)"
            print("❌ Failed to save site plan: \(error)")
        }
    }
    
    func loadSitePlan() {
        guard let sitePlanData = project.sitePlanData else {
            // No existing site plan, keep current empty one
            return
        }
        
        do {
            let loadedSitePlan = try JSONDecoder().decode(SitePlanData.self, from: sitePlanData)
            self.sitePlan = loadedSitePlan
            self.mapRegion = loadedSitePlan.mapBounds.region
            print("✅ Site plan loaded successfully")
        } catch {
            errorMessage = "Failed to load site plan: \(error.localizedDescription)"
            print("❌ Failed to load site plan: \(error)")
        }
    }
    
    // MARK: - Export and Templates
    
    func exportSitePlanData() -> Data? {
        return try? JSONEncoder().encode(sitePlan)
    }
    
    func importSitePlanData(_ data: Data) -> Bool {
        do {
            let importedSitePlan = try JSONDecoder().decode(SitePlanData.self, from: data)
            
            // Update project ID to current project
            var updatedSitePlan = importedSitePlan
            updatedSitePlan = SitePlanData(
                id: UUID(),
                projectId: project.id!,
                annotations: importedSitePlan.annotations,
                drawings: importedSitePlan.drawings,
                measurements: importedSitePlan.measurements,
                overlays: importedSitePlan.overlays,
                mapBounds: importedSitePlan.mapBounds,
                createdAt: Date(),
                updatedAt: Date()
            )
            
            self.sitePlan = updatedSitePlan
            return true
        } catch {
            errorMessage = "Failed to import site plan: \(error.localizedDescription)"
            return false
        }
    }
}

// MARK: - Site Summary

struct SiteSummary {
    let totalAnnotations: Int
    let treeCount: Int
    let hazardCount: Int
    let workZoneCount: Int
    let totalMeasuredArea: Double
    let totalMeasuredDistance: Double
    let drawingCount: Int
    let lastUpdated: Date
    
    var formattedArea: String {
        return SiteMeasurementTools.shared.formatArea(totalMeasuredArea, unit: .acres)
    }
    
    var formattedDistance: String {
        return SiteMeasurementTools.shared.formatDistance(totalMeasuredDistance, unit: .feet)
    }
}

// MARK: - Core Data Extension

extension Project {
    @NSManaged public var sitePlanData: Data?
    
    var hasSitePlan: Bool {
        return sitePlanData != nil
    }
    
    var sitePlanSummary: SiteSummary? {
        guard let sitePlanData = sitePlanData,
              let sitePlan = try? JSONDecoder().decode(SitePlanData.self, from: sitePlanData) else {
            return nil
        }
        
        // Generate summary directly without creating a view model to avoid main actor issues
        let treeCount = sitePlan.annotations.filter { annotation in
            if case .tree = annotation.type { return true }
            return false
        }.count
        
        let hazardCount = sitePlan.annotations.filter { annotation in
            if case .hazard = annotation.type { return true }
            return false
        }.count
        
        let workZoneCount = sitePlan.annotations.filter { annotation in
            if case .workZone = annotation.type { return true }
            return false
        }.count
        
        let totalMeasuredDistance = sitePlan.measurements
            .filter { $0.type == .distance }
            .reduce(0) { $0 + $1.value }
        
        let totalMeasuredArea = sitePlan.measurements
            .filter { $0.type == .area }
            .reduce(0) { $0 + $1.value }
        
        return SiteSummary(
            totalAnnotations: sitePlan.annotations.count,
            treeCount: treeCount,
            hazardCount: hazardCount,
            workZoneCount: workZoneCount,
            totalMeasuredArea: totalMeasuredArea,
            totalMeasuredDistance: totalMeasuredDistance,
            drawingCount: sitePlan.drawings.count,
            lastUpdated: sitePlan.updatedAt
        )
    }
} 