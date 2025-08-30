import SwiftUI
import MapKit
import CoreLocation

struct SitePlanningMapView: UIViewRepresentable {
    @ObservedObject var viewModel: SitePlanningViewModel
    @ObservedObject var locationManager: SitePlanningLocationManager
    @Binding var mapType: MKMapType
    @Binding var selectedTool: SitePlanningView.SiteTool
    @Binding var measurementPoints: [CLLocationCoordinate2D]
    @Binding var isMeasuring: Bool
    @Binding var drawingCoordinates: [CLLocationCoordinate2D]
    @Binding var isDrawingMode: Bool
    
    let onAnnotationAdded: (CLLocationCoordinate2D) -> Void
    let onMeasurementCompleted: (SiteMeasurementData) -> Void
    let onDrawingCompleted: (SiteDrawingData) -> Void
    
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
        mapView.setRegion(viewModel.mapRegion, animated: false)
        
        // Add gesture recognizers
        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleMapTap(_:)))
        mapView.addGestureRecognizer(tapGesture)
        
        let panGesture = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePanGesture(_:)))
        mapView.addGestureRecognizer(panGesture)
        
        // Start location tracking when map appears
        if locationManager.authorizationStatus.isAuthorized {
            locationManager.startLocationTracking()
        }
        
        return mapView
    }
    
    func updateUIView(_ mapView: MKMapView, context: Context) {
        // Update map type
        if mapView.mapType != mapType {
            mapView.mapType = mapType
        }
        
        // Update region if needed
        if !mapView.region.isEqual(to: viewModel.mapRegion) {
            mapView.setRegion(viewModel.mapRegion, animated: true)
        }
        
        // Update annotations
        updateAnnotations(on: mapView)
        
        // Update overlays (drawings and measurements)
        updateOverlays(on: mapView)
        
        // Update measurement points
        updateMeasurementPoints(on: mapView)
        
        // Update coordinator state
        context.coordinator.updateState(
            selectedTool: selectedTool,
            isMeasuring: isMeasuring,
            isDrawingMode: isDrawingMode
        )
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    // MARK: - Update Methods
    
    private func updateAnnotations(on mapView: MKMapView) {
        // Remove existing custom annotations (keep user location)
        let customAnnotations = mapView.annotations.filter { !($0 is MKUserLocation) }
        mapView.removeAnnotations(customAnnotations)
        
        // Add site plan annotations
        let annotations = viewModel.sitePlan.annotations.map { SiteMapAnnotation(data: $0) }
        mapView.addAnnotations(annotations)
    }
    
    private func updateOverlays(on mapView: MKMapView) {
        // Remove existing overlays
        mapView.removeOverlays(mapView.overlays)
        
        // Add drawing overlays
        let drawingOverlays = viewModel.sitePlan.drawings.map { SiteDrawingOverlay(data: $0) }
        mapView.addOverlays(drawingOverlays)
        
        // Add measurement overlays
        let measurementOverlays = viewModel.sitePlan.measurements.map { SiteMeasurementOverlay(data: $0) }
        mapView.addOverlays(measurementOverlays)
        
        // Add plan overlays (building plans, surveys, etc.)
        let planOverlays = viewModel.sitePlan.overlays.compactMap { overlayData in
            overlayData.appearance.isVisible ? SitePlanImageOverlay(data: overlayData) : nil
        }
        mapView.addOverlays(planOverlays)
    }
    
    private func updateMeasurementPoints(on mapView: MKMapView) {
        // Remove existing measurement annotations
        let measurementAnnotations = mapView.annotations.compactMap { $0 as? MeasurementPointAnnotation }
        mapView.removeAnnotations(measurementAnnotations)
        
        // Add current measurement points
        if isMeasuring && !measurementPoints.isEmpty {
            let annotations = measurementPoints.enumerated().map { index, coordinate in
                MeasurementPointAnnotation(coordinate: coordinate, pointNumber: index + 1)
            }
            mapView.addAnnotations(annotations)
        }
    }
}

// MARK: - Coordinator

extension SitePlanningMapView {
    class Coordinator: NSObject, MKMapViewDelegate {
        var parent: SitePlanningMapView
        
        private var selectedTool: SitePlanningView.SiteTool = .view
        private var isMeasuring = false
        private var isDrawingMode = false
        private var lastPanLocation: CLLocationCoordinate2D?
        
        init(_ parent: SitePlanningMapView) {
            self.parent = parent
        }
        
        func updateState(selectedTool: SitePlanningView.SiteTool, isMeasuring: Bool, isDrawingMode: Bool) {
            self.selectedTool = selectedTool
            self.isMeasuring = isMeasuring
            self.isDrawingMode = isDrawingMode
        }
        
        // MARK: - Gesture Handlers
        
        @objc func handleMapTap(_ gesture: UITapGestureRecognizer) {
            guard gesture.state == .ended else { return }
            
            let mapView = gesture.view as! MKMapView
            let tapPoint = gesture.location(in: mapView)
            let coordinate = mapView.convert(tapPoint, toCoordinateFrom: mapView)
            
            switch selectedTool {
            case .view:
                // Do nothing for view mode
                break
                
            case .measure:
                if isMeasuring {
                    handleMeasurementTap(coordinate: coordinate)
                }
                
            case .tree, .hazard, .marker, .equipment, .workZone, .access:
                // Add annotation
                parent.onAnnotationAdded(coordinate)
                
            case .draw:
                if isDrawingMode {
                    parent.drawingCoordinates.append(coordinate)
                }
                
            case .overlay:
                // Overlay tool selected - no tap action needed
                break
            }
        }
        
        @objc func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
            guard isDrawingMode && selectedTool == .draw else { return }
            
            let mapView = gesture.view as! MKMapView
            let panPoint = gesture.location(in: mapView)
            let coordinate = mapView.convert(panPoint, toCoordinateFrom: mapView)
            
            switch gesture.state {
            case .began:
                parent.drawingCoordinates.append(coordinate)
                lastPanLocation = coordinate
                
            case .changed:
                // Add point if we've moved far enough
                if let lastLocation = lastPanLocation {
                    let distance = coordinate.distance(to: lastLocation)
                    if distance > 5.0 { // 5 meters minimum distance
                        parent.drawingCoordinates.append(coordinate)
                        lastPanLocation = coordinate
                    }
                }
                
            case .ended, .cancelled:
                lastPanLocation = nil
                
            default:
                break
            }
        }
        
        private func handleMeasurementTap(coordinate: CLLocationCoordinate2D) {
            parent.measurementPoints.append(coordinate)
            
            // Auto-complete measurement after certain number of points
            if parent.measurementPoints.count >= 10 { // Max 10 points for polygon
                completeMeasurement()
            }
        }
        
        private func completeMeasurement() {
            guard parent.measurementPoints.count >= 2 else { return }
            
            let measurement: SiteMeasurementData
            
            if parent.measurementPoints.count == 2 {
                // Distance measurement
                measurement = SiteMeasurementTools.shared.createDistanceMeasurement(
                    from: parent.measurementPoints[0],
                    to: parent.measurementPoints[1],
                    unit: .feet
                )
            } else {
                // Area measurement
                measurement = SiteMeasurementTools.shared.createAreaMeasurement(
                    coordinates: parent.measurementPoints,
                    unit: .acres
                )
            }
            
            parent.onMeasurementCompleted(measurement)
            parent.measurementPoints.removeAll()
        }
        
        // MARK: - MKMapViewDelegate
        
        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            // Update view model region
            DispatchQueue.main.async {
                self.parent.viewModel.updateMapRegion(mapView.region)
            }
        }
        
        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if annotation is MKUserLocation {
                // Customize user location view
                let identifier = "UserLocation"
                var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier)
                
                if annotationView == nil {
                    annotationView = MKAnnotationView(annotation: annotation, reuseIdentifier: identifier)
                    annotationView?.frame = CGRect(x: 0, y: 0, width: 20, height: 20)
                    
                    // Create custom user location view
                    let pulseView = UserLocationPulseView()
                    annotationView?.addSubview(pulseView)
                    pulseView.frame = annotationView!.bounds
                } else {
                    annotationView?.annotation = annotation
                }
                
                return annotationView
            }
            
            if let siteAnnotation = annotation as? SiteMapAnnotation {
                return createSiteAnnotationView(for: siteAnnotation, in: mapView)
            }
            
            if let measurementAnnotation = annotation as? MeasurementPointAnnotation {
                return createMeasurementAnnotationView(for: measurementAnnotation, in: mapView)
            }
            
            return nil
        }
        
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let drawingOverlay = overlay as? SiteDrawingOverlay {
                return createDrawingRenderer(for: drawingOverlay)
            }
            
            if let measurementOverlay = overlay as? SiteMeasurementOverlay {
                return createMeasurementRenderer(for: measurementOverlay)
            }
            
            if let imageOverlay = overlay as? SitePlanImageOverlay {
                return createImageOverlayRenderer(for: imageOverlay)
            }
            
            return MKOverlayRenderer(overlay: overlay)
        }
        
        // MARK: - Annotation View Creation
        
        private func createSiteAnnotationView(for annotation: SiteMapAnnotation, in mapView: MKMapView) -> MKAnnotationView {
            let identifier = "SiteAnnotation"
            var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier) as? MKMarkerAnnotationView
            
            if annotationView == nil {
                annotationView = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
                annotationView?.canShowCallout = true
                annotationView?.rightCalloutAccessoryView = UIButton(type: .detailDisclosure)
            } else {
                annotationView?.annotation = annotation
            }
            
            // Customize based on annotation type
            let data = annotation.data
            annotationView?.glyphImage = UIImage(systemName: data.type.systemImage)
            annotationView?.markerTintColor = data.type.color.uiColor
            
            return annotationView!
        }
        
        private func createMeasurementAnnotationView(for annotation: MeasurementPointAnnotation, in mapView: MKMapView) -> MKAnnotationView {
            let identifier = "MeasurementPoint"
            var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier)
            
            if annotationView == nil {
                annotationView = MKAnnotationView(annotation: annotation, reuseIdentifier: identifier)
                annotationView?.frame = CGRect(x: 0, y: 0, width: 30, height: 30)
                
                // Create custom measurement point view
                let circleView = UIView(frame: annotationView!.bounds)
                circleView.backgroundColor = UIColor.systemBlue
                circleView.layer.cornerRadius = 15
                circleView.layer.borderWidth = 2
                circleView.layer.borderColor = UIColor.white.cgColor
                
                let label = UILabel(frame: circleView.bounds)
                label.text = "\(annotation.pointNumber)"
                label.textColor = .white
                label.font = UIFont.systemFont(ofSize: 12, weight: .bold)
                label.textAlignment = .center
                
                circleView.addSubview(label)
                annotationView?.addSubview(circleView)
            } else {
                annotationView?.annotation = annotation
            }
            
            return annotationView!
        }
        
        // MARK: - Overlay Renderer Creation
        
        private func createDrawingRenderer(for overlay: SiteDrawingOverlay) -> MKOverlayRenderer {
            let data = overlay.data
            
            switch data.type {
            case .line, .arrow:
                let renderer = MKPolylineRenderer(overlay: overlay)
                renderer.strokeColor = data.color.uiColor
                renderer.lineWidth = CGFloat(data.lineWidth)
                return renderer
                
            case .polygon, .boundary, .workArea:
                let renderer = MKPolygonRenderer(overlay: overlay)
                renderer.strokeColor = data.color.uiColor
                renderer.fillColor = data.color.uiColor.withAlphaComponent(0.3)
                renderer.lineWidth = CGFloat(data.lineWidth)
                return renderer
                
            case .circle:
                let renderer = MKCircleRenderer(overlay: overlay)
                renderer.strokeColor = data.color.uiColor
                renderer.fillColor = data.color.uiColor.withAlphaComponent(0.3)
                renderer.lineWidth = CGFloat(data.lineWidth)
                return renderer
                
            case .rectangle:
                let renderer = MKPolygonRenderer(overlay: overlay)
                renderer.strokeColor = data.color.uiColor
                renderer.fillColor = data.color.uiColor.withAlphaComponent(0.3)
                renderer.lineWidth = CGFloat(data.lineWidth)
                return renderer
            }
        }
        
        private func createMeasurementRenderer(for overlay: SiteMeasurementOverlay) -> MKOverlayRenderer {
            let data = overlay.data
            
            switch data.type {
            case .distance:
                let renderer = MKPolylineRenderer(overlay: overlay)
                renderer.strokeColor = UIColor.systemYellow
                renderer.lineWidth = 3.0
                renderer.lineDashPattern = [5, 5]
                return renderer
                
            case .area, .perimeter:
                let renderer = MKPolygonRenderer(overlay: overlay)
                renderer.strokeColor = UIColor.systemYellow
                renderer.fillColor = UIColor.systemYellow.withAlphaComponent(0.2)
                renderer.lineWidth = 3.0
                renderer.lineDashPattern = [5, 5]
                return renderer
                
            case .radius:
                let renderer = MKCircleRenderer(overlay: overlay)
                renderer.strokeColor = UIColor.systemYellow
                renderer.fillColor = UIColor.systemYellow.withAlphaComponent(0.2)
                renderer.lineWidth = 3.0
                renderer.lineDashPattern = [5, 5]
                return renderer
            }
        }
        
        private func createImageOverlayRenderer(for overlay: SitePlanImageOverlay) -> MKOverlayRenderer {
            let data = overlay.data
            let renderer = SitePlanImageOverlayRenderer(overlay: overlay)
            
            // Apply appearance settings
            renderer.alpha = CGFloat(data.appearance.opacity)
            
            return renderer
        }
    }
}

// MARK: - Custom Annotations

class SiteMapAnnotation: NSObject, MKAnnotation {
    let data: SiteAnnotationData
    
    var coordinate: CLLocationCoordinate2D {
        return data.coordinate.coordinate
    }
    
    var title: String? {
        return data.title
    }
    
    var subtitle: String? {
        return data.subtitle
    }
    
    init(data: SiteAnnotationData) {
        self.data = data
    }
}

class MeasurementPointAnnotation: NSObject, MKAnnotation {
    let coordinate: CLLocationCoordinate2D
    let pointNumber: Int
    
    var title: String? {
        return "Point \(pointNumber)"
    }
    
    init(coordinate: CLLocationCoordinate2D, pointNumber: Int) {
        self.coordinate = coordinate
        self.pointNumber = pointNumber
    }
}

// MARK: - Custom Overlays

class SiteDrawingOverlay: NSObject, MKOverlay {
    let data: SiteDrawingData
    
    var coordinate: CLLocationCoordinate2D {
        let coordinates = data.coordinates.map { $0.coordinate }
        return SiteMeasurementTools.shared.calculateCenterPoint(coordinates)
    }
    
    var boundingMapRect: MKMapRect {
        let coordinates = data.coordinates.map { $0.coordinate }
        let mapPoints = coordinates.map { MKMapPoint($0) }
        
        var minX = mapPoints.first?.x ?? 0
        var maxX = minX
        var minY = mapPoints.first?.y ?? 0
        var maxY = minY
        
        for point in mapPoints {
            minX = min(minX, point.x)
            maxX = max(maxX, point.x)
            minY = min(minY, point.y)
            maxY = max(maxY, point.y)
        }
        
        return MKMapRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
    
    init(data: SiteDrawingData) {
        self.data = data
    }
}

class SiteMeasurementOverlay: NSObject, MKOverlay {
    let data: SiteMeasurementData
    
    var coordinate: CLLocationCoordinate2D {
        let coordinates = data.coordinates.map { $0.coordinate }
        return SiteMeasurementTools.shared.calculateCenterPoint(coordinates)
    }
    
    var boundingMapRect: MKMapRect {
        let coordinates = data.coordinates.map { $0.coordinate }
        let mapPoints = coordinates.map { MKMapPoint($0) }
        
        var minX = mapPoints.first?.x ?? 0
        var maxX = minX
        var minY = mapPoints.first?.y ?? 0
        var maxY = minY
        
        for point in mapPoints {
            minX = min(minX, point.x)
            maxX = max(maxX, point.x)
            minY = min(minY, point.y)
            maxY = max(maxY, point.y)
        }
        
        return MKMapRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
    
    init(data: SiteMeasurementData) {
        self.data = data
    }
}

class SitePlanImageOverlay: NSObject, MKOverlay {
    let data: SitePlanOverlayData
    
    var coordinate: CLLocationCoordinate2D {
        return data.position.center.coordinate
    }
    
    var boundingMapRect: MKMapRect {
        return data.position.bounds.mapRect
    }
    
    init(data: SitePlanOverlayData) {
        self.data = data
    }
}

class SitePlanImageOverlayRenderer: MKOverlayRenderer {
    let imageOverlay: SitePlanImageOverlay
    private var overlayImage: UIImage?
    
    init(overlay: SitePlanImageOverlay) {
        self.imageOverlay = overlay
        super.init(overlay: overlay)
        
        // Load and process the image
        if let image = UIImage(data: overlay.data.imageData) {
            self.overlayImage = SitePlanOverlayManager.shared.applyImageAdjustments(
                to: image,
                appearance: overlay.data.appearance
            )
        }
    }
    
    override func draw(_ mapRect: MKMapRect, zoomScale: MKZoomScale, in context: CGContext) {
        guard let image = overlayImage else { return }
        
        // Get the bounds of the overlay in map coordinates
        let overlayBounds = imageOverlay.boundingMapRect
        
        // Convert to view coordinates
        let overlayRect = rect(for: overlayBounds)
        
        // Save the current graphics state
        context.saveGState()
        
        // Apply blend mode if specified
        context.setBlendMode(imageOverlay.data.appearance.blendMode.cgBlendMode)
        
        // Apply rotation if needed
        let rotation = imageOverlay.data.position.rotation
        if rotation != 0 {
            let center = CGPoint(x: overlayRect.midX, y: overlayRect.midY)
            context.translateBy(x: center.x, y: center.y)
            context.rotate(by: CGFloat(rotation * .pi / 180))
            context.translateBy(x: -center.x, y: -center.y)
        }
        
        // Apply scaling
        let scale = imageOverlay.data.position.scale
        if scale != 1.0 {
            let center = CGPoint(x: overlayRect.midX, y: overlayRect.midY)
            context.translateBy(x: center.x, y: center.y)
            context.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
            context.translateBy(x: -center.x, y: -center.y)
        }
        
        // Draw the image
        context.draw(image.cgImage!, in: overlayRect)
        
        // Restore graphics state
        context.restoreGState()
    }
    
    // Custom draw implementation for image overlays
}

// MARK: - Custom User Location View

class UserLocationPulseView: UIView {
    private let pulseLayer = CAShapeLayer()
    private let dotLayer = CAShapeLayer()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupLayers()
        startPulsing()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupLayers()
        startPulsing()
    }
    
    private func setupLayers() {
        // Pulsing circle
        pulseLayer.fillColor = UIColor.systemBlue.withAlphaComponent(0.3).cgColor
        pulseLayer.path = UIBezierPath(ovalIn: bounds).cgPath
        layer.addSublayer(pulseLayer)
        
        // Center dot
        let dotFrame = CGRect(x: bounds.midX - 4, y: bounds.midY - 4, width: 8, height: 8)
        dotLayer.fillColor = UIColor.systemBlue.cgColor
        dotLayer.path = UIBezierPath(ovalIn: dotFrame).cgPath
        layer.addSublayer(dotLayer)
    }
    
    private func startPulsing() {
        let scaleAnimation = CABasicAnimation(keyPath: "transform.scale")
        scaleAnimation.fromValue = 0.5
        scaleAnimation.toValue = 1.5
        scaleAnimation.duration = 1.5
        scaleAnimation.repeatCount = .infinity
        scaleAnimation.autoreverses = false
        
        let opacityAnimation = CABasicAnimation(keyPath: "opacity")
        opacityAnimation.fromValue = 0.8
        opacityAnimation.toValue = 0.0
        opacityAnimation.duration = 1.5
        opacityAnimation.repeatCount = .infinity
        opacityAnimation.autoreverses = false
        
        pulseLayer.add(scaleAnimation, forKey: "scale")
        pulseLayer.add(opacityAnimation, forKey: "opacity")
    }
}

// MARK: - Helper Extensions

extension MKCoordinateRegion {
    func isEqual(to other: MKCoordinateRegion, threshold: Double = 0.0001) -> Bool {
        return abs(center.latitude - other.center.latitude) < threshold &&
               abs(center.longitude - other.center.longitude) < threshold &&
               abs(span.latitudeDelta - other.span.latitudeDelta) < threshold &&
               abs(span.longitudeDelta - other.span.longitudeDelta) < threshold
    }
} 