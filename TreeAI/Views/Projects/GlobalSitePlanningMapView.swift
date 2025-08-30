import SwiftUI
import MapKit
import CoreLocation

struct GlobalSitePlanningMapView: UIViewRepresentable {
    @ObservedObject var manager: GlobalSitePlanningManager
    @ObservedObject var locationManager: SitePlanningLocationManager
    @Binding var mapType: MKMapType
    @Binding var mapRegion: MKCoordinateRegion
    @Binding var selectedTool: GlobalSitePlanningView.PlanningTool
    @Binding var isDrawingWorkArea: Bool
    @Binding var workAreaPoints: [CLLocationCoordinate2D]
    
    let selectedAnnotationTypes: Set<GlobalAnnotationType>
    let selectedWorkAreaTypes: Set<WorkAreaType>
    let onMapTapped: (CLLocationCoordinate2D) -> Void
    let onWorkAreaPointAdded: (CLLocationCoordinate2D) -> Void
    let onLongPress: (CLLocationCoordinate2D, Any?) -> Void
    let onZoomIn: () -> Void
    let onZoomOut: () -> Void
    
    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.mapType = mapType
        mapView.showsUserLocation = true
        mapView.userTrackingMode = .none
        mapView.showsCompass = true
        mapView.showsScale = true
        // Enable rotation and 3D viewing
        mapView.isRotateEnabled = true
        mapView.isPitchEnabled = true
        mapView.isZoomEnabled = true
        mapView.isScrollEnabled = true
        
        // Set initial region
        mapView.setRegion(mapRegion, animated: false)
        
        // Add gesture recognizers
        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleMapTap(_:)))
        mapView.addGestureRecognizer(tapGesture)
        
        let longPressGesture = UILongPressGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleMapLongPress(_:)))
        longPressGesture.minimumPressDuration = 0.5
        mapView.addGestureRecognizer(longPressGesture)
        
        return mapView
    }
    
            func updateUIView(_ mapView: MKMapView, context: Context) {
                    print("🗺️ === MAP VIEW UPDATE ===")
        print("🗺️ Current overlays on map: \(mapView.overlays.count)")
        print("🗺️ Map region: \(mapView.region.center)")
        
        // Update map type if changed
        if mapView.mapType != mapType {
            mapView.mapType = mapType
        }
        
        // Update region if changed significantly
        if !mapView.region.isApproximatelyEqual(to: mapRegion) {
            mapView.setRegion(mapRegion, animated: true)
        }
        
        // Update annotations and overlays
        updateAnnotations(on: mapView)
        updateWorkAreas(on: mapView)
        updateWorkAreaDrawing(on: mapView)
        updateGPSTrack(on: mapView)
        
        print("🗺️ After update - overlays on map: \(mapView.overlays.count)")
        print("🗺️ After update - annotations on map: \(mapView.annotations.count)")
        print("🗺️ === END MAP VIEW UPDATE ===")
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    // MARK: - Private Methods
    
    private func updateAnnotations(on mapView: MKMapView) {
        // Remove existing annotations (except user location and work area points)
        let existingAnnotations = mapView.annotations.filter { annotation in
            !(annotation is MKUserLocation) && !(annotation is WorkAreaPointAnnotation)
        }
        mapView.removeAnnotations(existingAnnotations)
        
        // Add filtered marker annotations
        let filteredAnnotations = manager.sitePlanData.annotations.filter { annotation in
            selectedAnnotationTypes.contains(annotation.type)
        }
        
        let mapAnnotations = filteredAnnotations.map { annotationData in
            GlobalSiteMapAnnotation(data: annotationData)
        }
        
        mapView.addAnnotations(mapAnnotations)
        
        // Add note annotations
        let noteAnnotations = manager.sitePlanData.notes.map { noteData in
            NoteMapAnnotation(data: noteData)
        }
        
        mapView.addAnnotations(noteAnnotations)
    }
    
    private func updateWorkAreas(on mapView: MKMapView) {
        // Remove existing work area overlays
        let existingOverlays = mapView.overlays.filter { $0 is WorkAreaOverlay }
        mapView.removeOverlays(existingOverlays)
        
        // Add filtered work areas
        let filteredWorkAreas = manager.sitePlanData.workAreas.filter { workArea in
            selectedWorkAreaTypes.contains(workArea.type)
        }
        
        let workAreaOverlays = filteredWorkAreas.map { workAreaData in
            WorkAreaOverlay(data: workAreaData)
        }
        
        mapView.addOverlays(workAreaOverlays)
    }
    
    private func updateWorkAreaDrawing(on mapView: MKMapView) {
        // Remove existing work area point annotations
        let existingWorkAreaPoints = mapView.annotations.compactMap { $0 as? WorkAreaPointAnnotation }
        mapView.removeAnnotations(existingWorkAreaPoints)
        
        // Remove existing temporary overlays
        let existingTempOverlays = mapView.overlays.filter { $0 is TemporaryWorkAreaOverlay }
        mapView.removeOverlays(existingTempOverlays)
        
        // Add current work area points if drawing
        if isDrawingWorkArea && !workAreaPoints.isEmpty {
            let pointAnnotations = workAreaPoints.enumerated().map { index, coordinate in
                WorkAreaPointAnnotation(coordinate: coordinate, index: index)
            }
            mapView.addAnnotations(pointAnnotations)
            
            // Add temporary work area outline if we have enough points
            if workAreaPoints.count >= 3 {
                let tempOverlay = TemporaryWorkAreaOverlay(coordinates: workAreaPoints)
                mapView.addOverlay(tempOverlay)
            }
        }
    }
    
    // MARK: - GPS Track Updates
    
    private func updateGPSTrack(on mapView: MKMapView) {
        // Remove existing GPS track overlays
        let existingGPSTracks = mapView.overlays.filter { $0 is GPSTrackOverlay }
        mapView.removeOverlays(existingGPSTracks)
        
        // Add new GPS track if we have points
        if locationManager.gpsTrackPoints.count > 1 {
            let trackOverlay = GPSTrackOverlay(trackPoints: locationManager.gpsTrackPoints)
            mapView.addOverlay(trackOverlay)
            print("🛤️ Added GPS track overlay with \(locationManager.gpsTrackPoints.count) points")
        }
        
        // Update user location annotation with direction indicator
        if let userLocation = locationManager.location {
            updateUserLocationWithDirection(on: mapView, location: userLocation)
        }
    }
    
    private func updateUserLocationWithDirection(on mapView: MKMapView, location: CLLocation) {
        // Remove existing direction annotations
        let existingDirectionAnnotations = mapView.annotations.filter { $0 is DirectionAnnotation }
        mapView.removeAnnotations(existingDirectionAnnotations)
        
        // Add direction annotation if we have direction data
        if locationManager.isRecordingTrack && locationManager.directionOfTravel > 0 {
            let directionAnnotation = DirectionAnnotation(
                coordinate: location.coordinate,
                direction: locationManager.directionOfTravel,
                speed: locationManager.speed
            )
            mapView.addAnnotation(directionAnnotation)
        }
    }
    
    // MARK: - Coordinator
    
    class Coordinator: NSObject, MKMapViewDelegate {
        var parent: GlobalSitePlanningMapView
        
        init(_ parent: GlobalSitePlanningMapView) {
            self.parent = parent
        }
        
        @objc func handleMapTap(_ gesture: UITapGestureRecognizer) {
            guard let mapView = gesture.view as? MKMapView else { return }
            let point = gesture.location(in: mapView)
            let coordinate = mapView.convert(point, toCoordinateFrom: mapView)
            parent.onMapTapped(coordinate)
        }
        
        @objc func handleMapLongPress(_ gesture: UILongPressGestureRecognizer) {
            guard gesture.state == .began else { return }
            guard let mapView = gesture.view as? MKMapView else { return }
            
            let point = gesture.location(in: mapView)
            let coordinate = mapView.convert(point, toCoordinateFrom: mapView)
            
            // Check if we tapped on an annotation
            let annotationViews = mapView.subviews.compactMap { $0 as? MKAnnotationView }
            let tappedAnnotationView = annotationViews.first { annotationView in
                annotationView.frame.contains(point)
            }
            
            let tappedItem = tappedAnnotationView?.annotation
            parent.onLongPress(coordinate, tappedItem)
        }
        
        // MARK: - MKMapViewDelegate Methods
        
        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if annotation is MKUserLocation {
                return nil
            }
            
            if let siteAnnotation = annotation as? GlobalSiteMapAnnotation {
                let identifier = "SiteAnnotation"
                var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier) as? MKMarkerAnnotationView
                
                if annotationView == nil {
                    annotationView = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
                    annotationView?.canShowCallout = true
                }
                
                annotationView?.annotation = annotation
                annotationView?.markerTintColor = UIColor(siteAnnotation.data.type.color)
                annotationView?.glyphImage = UIImage(systemName: siteAnnotation.data.type.systemImage)
                
                return annotationView
            }
            
            if annotation is NoteMapAnnotation {
                let identifier = "NoteAnnotation"
                var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier) as? MKMarkerAnnotationView
                
                if annotationView == nil {
                    annotationView = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
                    annotationView?.canShowCallout = true
                }
                
                annotationView?.annotation = annotation
                annotationView?.markerTintColor = .systemYellow
                annotationView?.glyphImage = UIImage(systemName: "note.text")
                
                return annotationView
            }
            
            if annotation is WorkAreaPointAnnotation {
                let identifier = "WorkAreaPoint"
                var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier) as? MKMarkerAnnotationView
                
                if annotationView == nil {
                    annotationView = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
                    annotationView?.canShowCallout = false
                }
                
                annotationView?.annotation = annotation
                annotationView?.markerTintColor = .systemBlue
                annotationView?.glyphImage = UIImage(systemName: "circle.fill")
                
                return annotationView
            }
            
            if let directionAnnotation = annotation as? DirectionAnnotation {
                let identifier = "Direction"
                var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier)
                
                if annotationView == nil {
                    annotationView = MKAnnotationView(annotation: annotation, reuseIdentifier: identifier)
                    annotationView?.canShowCallout = true
                }
                
                annotationView?.annotation = annotation
                
                // Create direction arrow image rotated to match travel direction
                let arrowView = DirectionArrowView(direction: directionAnnotation.direction, speed: directionAnnotation.speed)
                annotationView?.addSubview(arrowView)
                arrowView.frame = CGRect(x: -15, y: -15, width: 30, height: 30)
                
                return annotationView
            }
            
            return nil
        }
        
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let workAreaOverlay = overlay as? WorkAreaOverlay {
                let renderer = MKPolygonRenderer(polygon: workAreaOverlay.polygon)
                renderer.fillColor = UIColor(workAreaOverlay.data.type.color)
                renderer.strokeColor = UIColor(workAreaOverlay.data.type.color)
                renderer.lineWidth = 2.0
                return renderer
            }
            
            if let tempOverlay = overlay as? TemporaryWorkAreaOverlay {
                let renderer = MKPolygonRenderer(polygon: tempOverlay.polygon)
                renderer.fillColor = UIColor.systemBlue.withAlphaComponent(0.3)
                renderer.strokeColor = UIColor.systemBlue
                renderer.lineWidth = 2.0
                renderer.lineDashPattern = [5, 5]
                return renderer
            }
            
            if let gpsTrackOverlay = overlay as? GPSTrackOverlay {
                let renderer = MKPolylineRenderer(polyline: gpsTrackOverlay.polyline)
                renderer.strokeColor = UIColor.systemRed // Red GPS track like many apps
                renderer.lineWidth = 4.0
                renderer.alpha = 0.8
                return renderer
            }
            
            return MKOverlayRenderer(overlay: overlay)
        }
        
        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            // Update the binding when the user manually changes the map region
            DispatchQueue.main.async {
                self.parent.mapRegion = mapView.region
            }
        }
    }
}

// MARK: - Supporting Classes

class GlobalSiteMapAnnotation: NSObject, MKAnnotation {
    let data: GlobalSiteAnnotationData
    
    var coordinate: CLLocationCoordinate2D {
        return data.coordinate.coordinate
    }
    
    var title: String? {
        return data.title
    }
    
    var subtitle: String? {
        return data.type.rawValue
    }
    
    init(data: GlobalSiteAnnotationData) {
        self.data = data
    }
}

class NoteMapAnnotation: NSObject, MKAnnotation {
    let data: SiteNoteData
    
    var coordinate: CLLocationCoordinate2D {
        return data.coordinate.coordinate
    }
    
    var title: String? {
        return data.title
    }
    
    var subtitle: String? {
        return data.content
    }
    
    init(data: SiteNoteData) {
        self.data = data
    }
}

class WorkAreaPointAnnotation: NSObject, MKAnnotation {
    let coordinate: CLLocationCoordinate2D
    let index: Int
    
    var title: String? {
        return "Point \(index + 1)"
    }
    
    init(coordinate: CLLocationCoordinate2D, index: Int) {
        self.coordinate = coordinate
        self.index = index
    }
}

class WorkAreaOverlay: NSObject, MKOverlay {
    let data: WorkAreaData
    let polygon: MKPolygon
    
    var coordinate: CLLocationCoordinate2D {
        return polygon.coordinate
    }
    
    var boundingMapRect: MKMapRect {
        return polygon.boundingMapRect
    }
    
    init(data: WorkAreaData) {
        self.data = data
        let coordinates = data.coordinates.map { $0.coordinate }
        self.polygon = MKPolygon(coordinates: coordinates, count: coordinates.count)
        super.init()
    }
}

// MARK: - Property Owner Label View

class PropertyOwnerLabelView: UIView {
    private let ownerName: String
    private let label = UILabel()
    
    init(ownerName: String) {
        self.ownerName = ownerName
        super.init(frame: .zero)
        setupLabel()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupLabel() {
        // Configure label like HuntWise
        label.text = ownerName
        label.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 2
        label.lineBreakMode = .byWordWrapping
        
        // Add shadow for better readability on satellite imagery
        label.layer.shadowColor = UIColor.black.cgColor
        label.layer.shadowOffset = CGSize(width: 1, height: 1)
        label.layer.shadowOpacity = 0.8
        label.layer.shadowRadius = 2
        
        // Background for better visibility
        label.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        label.layer.cornerRadius = 4
        label.clipsToBounds = true
        
        addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: centerXAnchor),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
            label.widthAnchor.constraint(lessThanOrEqualToConstant: 120),
            label.heightAnchor.constraint(lessThanOrEqualToConstant: 40)
        ])
    }
}

class TemporaryWorkAreaOverlay: NSObject, MKOverlay {
    let polygon: MKPolygon
    
    var coordinate: CLLocationCoordinate2D {
        return polygon.coordinate
    }
    
    var boundingMapRect: MKMapRect {
        return polygon.boundingMapRect
    }
    
    init(coordinates: [CLLocationCoordinate2D]) {
        self.polygon = MKPolygon(coordinates: coordinates, count: coordinates.count)
        super.init()
    }
}

// MARK: - GPS Tracking Classes

class GPSTrackOverlay: NSObject, MKOverlay {
    let polyline: MKPolyline
    
    var coordinate: CLLocationCoordinate2D {
        return polyline.coordinate
    }
    
    var boundingMapRect: MKMapRect {
        return polyline.boundingMapRect
    }
    
    init(trackPoints: [CLLocation]) {
        let coordinates = trackPoints.map { $0.coordinate }
        self.polyline = MKPolyline(coordinates: coordinates, count: coordinates.count)
        super.init()
    }
}

class DirectionAnnotation: NSObject, MKAnnotation {
    let coordinate: CLLocationCoordinate2D
    let direction: CLLocationDirection
    let speed: CLLocationSpeed
    
    var title: String? {
        return "GPS Track"
    }
    
    var subtitle: String? {
        return String(format: "%.0f° @ %.1f m/s", direction, speed)
    }
    
    init(coordinate: CLLocationCoordinate2D, direction: CLLocationDirection, speed: CLLocationSpeed) {
        self.coordinate = coordinate
        self.direction = direction
        self.speed = speed
        super.init()
    }
}

class DirectionArrowView: UIView {
    let direction: CLLocationDirection
    let speed: CLLocationSpeed
    
    init(direction: CLLocationDirection, speed: CLLocationSpeed) {
        self.direction = direction
        self.speed = speed
        super.init(frame: CGRect(x: 0, y: 0, width: 30, height: 30))
        backgroundColor = .clear
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        
        let center = CGPoint(x: rect.width / 2, y: rect.height / 2)
        let radius: CGFloat = min(rect.width, rect.height) / 2 - 2
        
        // Draw circle background
        context.setFillColor(UIColor.systemRed.withAlphaComponent(0.8).cgColor)
        context.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        
        // Draw direction arrow
        context.saveGState()
        context.translateBy(x: center.x, y: center.y)
        context.rotate(by: CGFloat(direction * .pi / 180))
        
        // Arrow path
        context.setFillColor(UIColor.white.cgColor)
        context.beginPath()
        context.move(to: CGPoint(x: 0, y: -radius + 4))
        context.addLine(to: CGPoint(x: -4, y: radius - 8))
        context.addLine(to: CGPoint(x: 0, y: radius - 4))
        context.addLine(to: CGPoint(x: 4, y: radius - 8))
        context.closePath()
        context.fillPath()
        
        context.restoreGState()
    }
}

// MARK: - Helper Extensions

extension MKCoordinateRegion {
    func isApproximatelyEqual(to other: MKCoordinateRegion, tolerance: Double = 0.01) -> Bool {
        return abs(center.latitude - other.center.latitude) < tolerance &&
               abs(center.longitude - other.center.longitude) < tolerance &&
               abs(span.latitudeDelta - other.span.latitudeDelta) < tolerance &&
               abs(span.longitudeDelta - other.span.longitudeDelta) < tolerance
    }
} 