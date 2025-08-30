import SwiftUI
import MapKit
import CoreLocation
import UniformTypeIdentifiers

struct SitePlanningView: View {
    let project: Project
    
    @Environment(\.presentationMode) var presentationMode
    @Environment(\.managedObjectContext) private var viewContext
    
    @StateObject private var locationManager = SitePlanningLocationManager()
    @StateObject private var viewModel: SitePlanningViewModel
    
    @State private var mapType: MKMapType = .satellite
    @State private var selectedTool: SiteTool = .view
    @State private var isDrawingMode = false
    @State private var showingAddAnnotation = false
    @State private var showingMeasurements = false
    @State private var showingAnnotationList = false
    @State private var selectedAnnotation: SiteAnnotationData?
    @State private var showingAddressSearch = false
    @State private var showingOverlayManager = false
    @State private var showingFileImporter = false
    @State private var isRecording = false
    @State private var recordingCoordinates: [CLLocationCoordinate2D] = []
    
    // Measurement state
    @State private var measurementPoints: [CLLocationCoordinate2D] = []
    @State private var isMeasuring = false
    @State private var activeMeasurement: SiteMeasurementData?
    
    // Drawing state
    @State private var drawingCoordinates: [CLLocationCoordinate2D] = []
    @State private var activeDrawingType: DrawingType = .line
    
    enum SiteTool: String, CaseIterable {
        case view = "View"
        case tree = "Tree"
        case hazard = "Hazard"
        case marker = "Marker" 
        case equipment = "Equipment"
        case workZone = "Work Zone"
        case measure = "Measure"
        case draw = "Draw"
        case access = "Access Point"
        case overlay = "Plans"
        
        var icon: String {
            switch self {
            case .view: return "hand.point.up.left"
            case .tree: return "tree.fill"
            case .hazard: return "exclamationmark.triangle.fill"
            case .marker: return "mappin.circle.fill"
            case .equipment: return "wrench.and.screwdriver.fill"
            case .workZone: return "rectangle.dashed"
            case .measure: return "ruler"
            case .draw: return "pencil"
            case .access: return "car.fill"
            case .overlay: return "building.2"
            }
        }
    }
    
    init(project: Project) {
        self.project = project
        self._viewModel = StateObject(wrappedValue: SitePlanningViewModel(project: project))
    }
    
    var body: some View {
        ZStack {
            // Background
            Color.appBackground.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Map View
                mapView
                
                // Tool Controls
                toolControlsView
            }
                
                // Floating Controls
                VStack {
                    HStack {
                        Spacer()
                        VStack(spacing: 12) {
                            // Map Type Toggle
                            mapTypeButton
                            
                            // GPS Location Button
                            gpsLocationButton
                            
                            // Show Measurements
                            measurementsButton
                            
                            // Show Annotations List
                            annotationsListButton
                            
                            // Show Overlay Manager
                            overlayManagerButton
                        }
                        .padding(.trailing, 16)
                    }
                    Spacer()
                }
                
                // Recording Indicator
                if isRecording {
                    VStack {
                        HStack {
                            recordingIndicator
                            Spacer()
                        }
                        .padding(.top, 10)
                        .padding(.leading, 16)
                        Spacer()
                    }
                }
        }
        .navigationTitle("Site Planning")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Done") {
                    saveSitePlan()
                    presentationMode.wrappedValue.dismiss()
                }
                .foregroundColor(.treeGreenLight)
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button("Search Address") {
                        showingAddressSearch = true
                    }
                    
                    Button("Save as Template") {
                        saveSitePlanAsTemplate()
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.treeGreenLight)
                }
            }
        }
        .onAppear {
            setupInitialMapRegion()
            locationManager.requestLocationPermission()
        }
        .sheet(isPresented: $showingAddAnnotation) {
            addAnnotationSheet
        }
        .sheet(isPresented: $showingMeasurements) {
            measurementsSheet
        }
        .sheet(isPresented: $showingAnnotationList) {
            annotationsListSheet
        }
        .sheet(isPresented: $showingAddressSearch) {
            addressSearchSheet
        }
        .sheet(isPresented: $showingOverlayManager) {
            overlayManagerSheet
        }
        .fileImporter(
            isPresented: $showingFileImporter,
            allowedContentTypes: [UTType.image, UTType.pdf],
            allowsMultipleSelection: false
        ) { result in
            handleFileImport(result)
        }
        .onChange(of: selectedTool) { newTool in
            handleToolChange(newTool)
        }
    }
    
    // MARK: - Map View
    
    private var mapView: some View {
        SitePlanningMapView(
            viewModel: viewModel,
            locationManager: locationManager,
            mapType: $mapType,
            selectedTool: $selectedTool,
            measurementPoints: $measurementPoints,
            isMeasuring: $isMeasuring,
            drawingCoordinates: $drawingCoordinates,
            isDrawingMode: $isDrawingMode,
            onAnnotationAdded: handleAnnotationAdded,
            onMeasurementCompleted: handleMeasurementCompleted,
            onDrawingCompleted: handleDrawingCompleted
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }
    
    // MARK: - Tool Controls
    
    private var toolControlsView: some View {
        VStack(spacing: 8) {
            // Tool Selection
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(SiteTool.allCases, id: \.self) { tool in
                        toolButton(tool)
                    }
                }
                .padding(.horizontal, 16)
            }
            .background(Color.cardBackground)
            
            // Tool-specific controls
            if selectedTool == .measure && isMeasuring {
                measurementControlsView
            } else if selectedTool == .draw && isDrawingMode {
                drawingControlsView
            }
        }
        .background(Color.cardBackground)
    }
    
    private func toolButton(_ tool: SiteTool) -> some View {
        Button {
            selectedTool = tool
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tool.icon)
                    .font(.title3)
                    .foregroundColor(selectedTool == tool ? .white : .textSecondary)
                
                Text(tool.rawValue)
                    .font(.caption2)
                    .foregroundColor(selectedTool == tool ? .white : .textSecondary)
            }
            .frame(width: 60, height: 50)
            .background(selectedTool == tool ? Color.treeGreenLight : Color.clear)
            .cornerRadius(8)
        }
    }
    
    // MARK: - Floating Controls
    
    private var mapTypeButton: some View {
        Button {
            toggleMapType()
        } label: {
            Image(systemName: mapType == .satellite ? "map" : "globe")
                .font(.title2)
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(Color.black.opacity(0.7))
                .clipShape(Circle())
        }
    }
    
    private var gpsLocationButton: some View {
        Button {
            centerOnUserLocation()
        } label: {
            Image(systemName: locationManager.authorizationStatus == .authorizedWhenInUse ? "location.fill" : "location")
                .font(.title2)
                .foregroundColor(locationManager.authorizationStatus == .authorizedWhenInUse ? .treeGreenLight : .white)
                .frame(width: 44, height: 44)
                .background(Color.black.opacity(0.7))
                .clipShape(Circle())
        }
    }
    
    private var measurementsButton: some View {
        Button {
            showingMeasurements = true
        } label: {
            ZStack {
                Image(systemName: "ruler")
                    .font(.title2)
                    .foregroundColor(.white)
                
                if !viewModel.sitePlan.measurements.isEmpty {
                    VStack {
                        HStack {
                            Spacer()
                            Circle()
                                .fill(Color.treeGreenLight)
                                .frame(width: 12, height: 12)
                        }
                        Spacer()
                    }
                }
            }
            .frame(width: 44, height: 44)
            .background(Color.black.opacity(0.7))
            .clipShape(Circle())
        }
    }
    
    private var annotationsListButton: some View {
        Button {
            showingAnnotationList = true
        } label: {
            ZStack {
                Image(systemName: "list.bullet")
                    .font(.title2)
                    .foregroundColor(.white)
                
                if !viewModel.sitePlan.annotations.isEmpty {
                    VStack {
                        HStack {
                            Spacer()
                            Text("\(viewModel.sitePlan.annotations.count)")
                                .font(.caption2)
                                .foregroundColor(.white)
                                .background(Color.treeGreenLight)
                                .clipShape(Circle())
                                .frame(minWidth: 16, minHeight: 16)
                        }
                        Spacer()
                    }
                }
            }
            .frame(width: 44, height: 44)
            .background(Color.black.opacity(0.7))
            .clipShape(Circle())
        }
    }
    
    private var overlayManagerButton: some View {
        Button {
            showingOverlayManager = true
        } label: {
            ZStack {
                Image(systemName: "building.2")
                    .font(.title2)
                    .foregroundColor(.white)
                
                if !viewModel.sitePlan.overlays.isEmpty {
                    VStack {
                        HStack {
                            Spacer()
                            Circle()
                                .fill(Color.treeGreenLight)
                                .frame(width: 12, height: 12)
                        }
                        Spacer()
                    }
                }
            }
            .frame(width: 44, height: 44)
            .background(Color.black.opacity(0.7))
            .clipShape(Circle())
        }
    }
    
    // MARK: - Recording Indicator
    
    private var recordingIndicator: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(Color.red)
                .frame(width: 8, height: 8)
                .scaleEffect(isRecording ? 1.2 : 0.8)
                .animation(.easeInOut(duration: 0.5).repeatForever(), value: isRecording)
            
            Text(selectedTool == .measure ? "Measuring" : "Drawing")
                .font(.caption)
                .foregroundColor(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.7))
        .cornerRadius(20)
    }
    
    // MARK: - Tool-Specific Controls
    
    private var measurementControlsView: some View {
        HStack(spacing: 16) {
            Text("Tap points to measure")
                .font(.caption)
                .foregroundColor(.textSecondary)
            
            Spacer()
            
            Button("Clear") {
                clearMeasurement()
            }
            .font(.caption)
            .foregroundColor(.treeGreenLight)
            
            Button("Complete") {
                completeMeasurement()
            }
            .font(.caption)
            .foregroundColor(.treeGreenLight)
            .disabled(measurementPoints.count < 2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
    
    private var drawingControlsView: some View {
        VStack(spacing: 8) {
            // Drawing type selection
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(DrawingType.allCases, id: \.self) { type in
                        Button(type.rawValue) {
                            activeDrawingType = type
                        }
                        .font(.caption)
                        .foregroundColor(activeDrawingType == type ? .white : .textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(activeDrawingType == type ? Color.treeGreenLight : Color.clear)
                        .cornerRadius(16)
                    }
                }
                .padding(.horizontal, 16)
            }
            
            // Drawing controls
            HStack(spacing: 16) {
                Text("Draw on map")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                
                Spacer()
                
                Button("Clear") {
                    clearDrawing()
                }
                .font(.caption)
                .foregroundColor(.treeGreenLight)
                
                Button("Complete") {
                    completeDrawing()
                }
                .font(.caption)
                .foregroundColor(.treeGreenLight)
                .disabled(drawingCoordinates.count < 2)
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 8)
    }
    
    // MARK: - Sheets
    
    private var addAnnotationSheet: some View {
        AddAnnotationSheet(
            selectedTool: selectedTool,
            coordinate: CLLocationCoordinate2D(), // This will be set by the map tap
            onAnnotationCreated: { annotation in
                viewModel.addAnnotation(annotation)
                showingAddAnnotation = false
            }
        )
    }
    
    private var measurementsSheet: some View {
        MeasurementsListSheet(
            measurements: viewModel.sitePlan.measurements,
            onMeasurementDeleted: { measurement in
                viewModel.removeMeasurement(measurement)
            }
        )
    }
    
    private var annotationsListSheet: some View {
        AnnotationsListSheet(
            annotations: viewModel.sitePlan.annotations,
            onAnnotationSelected: { annotation in
                selectedAnnotation = annotation
                showingAnnotationList = false
                // Center map on annotation
                viewModel.centerMapOn(coordinate: annotation.coordinate.coordinate)
            },
            onAnnotationDeleted: { annotation in
                viewModel.removeAnnotation(annotation)
            }
        )
    }
    
    private var addressSearchSheet: some View {
        AddressSearchSheet { coordinate in
            viewModel.centerMapOn(coordinate: coordinate)
            showingAddressSearch = false
        }
    }
    
    private var overlayManagerSheet: some View {
        OverlayManagerSheet(
            overlays: viewModel.sitePlan.overlays,
            onImportOverlay: {
                showingFileImporter = true
                showingOverlayManager = false
            },
            onOverlayVisibilityChanged: { overlay, isVisible in
                var updatedOverlay = overlay
                updatedOverlay = SitePlanOverlayData(
                    name: overlay.name,
                    type: overlay.type,
                    imageData: overlay.imageData,
                    position: overlay.position,
                    appearance: OverlayAppearance(
                        opacity: overlay.appearance.opacity,
                        blendMode: overlay.appearance.blendMode,
                        isVisible: isVisible,
                        brightness: overlay.appearance.brightness,
                        contrast: overlay.appearance.contrast,
                        saturation: overlay.appearance.saturation
                    ),
                    metadata: overlay.metadata
                )
                viewModel.updateOverlay(updatedOverlay)
            },
            onOverlayOpacityChanged: { overlay, opacity in
                var updatedOverlay = overlay
                updatedOverlay = SitePlanOverlayData(
                    name: overlay.name,
                    type: overlay.type,
                    imageData: overlay.imageData,
                    position: overlay.position,
                    appearance: OverlayAppearance(
                        opacity: opacity,
                        blendMode: overlay.appearance.blendMode,
                        isVisible: overlay.appearance.isVisible,
                        brightness: overlay.appearance.brightness,
                        contrast: overlay.appearance.contrast,
                        saturation: overlay.appearance.saturation
                    ),
                    metadata: overlay.metadata
                )
                viewModel.updateOverlay(updatedOverlay)
            },
            onOverlayDeleted: { overlay in
                viewModel.removeOverlay(overlay)
            }
        )
    }
}

// MARK: - View Logic

extension SitePlanningView {
    
    private func setupInitialMapRegion() {
        // Try to load existing site plan bounds or use project location
        if let projectAddress = project.originAddress {
            viewModel.searchForAddress(projectAddress)
        } else {
            // Default to user's current location
            if let userLocation = locationManager.location {
                viewModel.centerMapOn(coordinate: userLocation.coordinate)
            }
        }
    }
    
    private func toggleMapType() {
        mapType = mapType == .satellite ? .standard : .satellite
    }
    
    private func centerOnUserLocation() {
        guard let userLocation = locationManager.location else {
            locationManager.requestSingleLocationUpdate()
            return
        }
        viewModel.centerMapOn(coordinate: userLocation.coordinate)
    }
    
    private func handleToolChange(_ newTool: SiteTool) {
        // Reset any active operations
        clearMeasurement()
        clearDrawing()
        isDrawingMode = newTool == .draw
        isMeasuring = newTool == .measure
    }
    
    // MARK: - Measurement Methods
    
    private func clearMeasurement() {
        measurementPoints.removeAll()
        activeMeasurement = nil
        isMeasuring = false
        isRecording = false
    }
    
    private func completeMeasurement() {
        guard measurementPoints.count >= 2 else { return }
        
        let measurement: SiteMeasurementData
        
        if measurementPoints.count == 2 {
            // Distance measurement
            measurement = SiteMeasurementTools.shared.createDistanceMeasurement(
                from: measurementPoints[0],
                to: measurementPoints[1],
                unit: .feet
            )
        } else {
            // Area measurement
            measurement = SiteMeasurementTools.shared.createAreaMeasurement(
                coordinates: measurementPoints,
                unit: .acres
            )
        }
        
        viewModel.addMeasurement(measurement)
        clearMeasurement()
    }
    
    // MARK: - Drawing Methods
    
    private func clearDrawing() {
        drawingCoordinates.removeAll()
        isDrawingMode = false
        isRecording = false
    }
    
    private func completeDrawing() {
        guard drawingCoordinates.count >= 2 else { return }
        
        let drawing = SiteDrawingData(
            coordinates: drawingCoordinates,
            type: activeDrawingType,
            color: .blue
        )
        
        viewModel.addDrawing(drawing)
        clearDrawing()
    }
    
    // MARK: - Event Handlers
    
    private func handleAnnotationAdded(coordinate: CLLocationCoordinate2D) {
        // This will be called by the map view when user taps
        // Show the add annotation sheet with the coordinate
        showingAddAnnotation = true
    }
    
    private func handleMeasurementCompleted(measurement: SiteMeasurementData) {
        viewModel.addMeasurement(measurement)
    }
    
    private func handleDrawingCompleted(drawing: SiteDrawingData) {
        viewModel.addDrawing(drawing)
    }
    
    // MARK: - File Import Handling
    
    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            
            let overlayManager = SitePlanOverlayManager.shared
            
            switch overlayManager.importOverlayFromFile(url: url, type: .buildingPlan) {
            case .success(let (image, filename)):
                let (imageData, metadata) = overlayManager.processImageForOverlay(image, filename: filename)
                
                guard let data = imageData else { return }
                
                // Create overlay with initial position
                let initialOverlay = SitePlanOverlayData(
                    name: filename,
                    type: .buildingPlan,
                    imageData: data,
                    position: overlayManager.calculateInitialPosition(
                        for: SitePlanOverlayData(
                            name: filename,
                            type: .buildingPlan,
                            imageData: data,
                            position: OverlayPosition(
                                center: viewModel.mapRegion.center,
                                bounds: OverlayBounds(
                                    topLeft: viewModel.mapRegion.center,
                                    topRight: viewModel.mapRegion.center,
                                    bottomLeft: viewModel.mapRegion.center,
                                    bottomRight: viewModel.mapRegion.center
                                )
                            ),
                            metadata: metadata
                        ),
                        mapRegion: viewModel.mapRegion
                    ),
                    metadata: metadata
                )
                
                viewModel.addOverlay(initialOverlay)
                
            case .failure(let error):
                // Handle import error
                print("Failed to import overlay: \(error.localizedDescription)")
            }
            
        case .failure(let error):
            print("File import failed: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Save and Export
    
    private func saveSitePlan() {
        viewModel.saveSitePlan()
    }
    
    private func saveSitePlanAsTemplate() {
        // Save current site plan as a template for future projects
        // This could be implemented with a separate template storage system
    }
    
    private func exportSitePlan() {
        // Export site plan as PDF or image
        // This could be implemented with map screenshot + overlay generation
    }
} 