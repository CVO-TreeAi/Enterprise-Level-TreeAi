import SwiftUI
import MapKit
import CoreLocation

struct GlobalSitePlanningView: View {
    @StateObject private var manager = GlobalSitePlanningManager.shared
    @StateObject private var locationManager = SitePlanningLocationManager()
    @StateObject private var searchManager = LocationSearchManager.shared

    
    @Environment(\.presentationMode) var presentationMode
    
    @State private var mapType: MKMapType = .satellite
    @State private var selectedTool: PlanningTool = .view
    @State private var mapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 39.8283, longitude: -98.5795), // Center of US
        span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
    )
    
    // Sheet states
    @State private var showingAddAnnotation = false
    @State private var showingAddNote = false
    @State private var showingWorkAreaCreator = false
    @State private var showingFilterPanel = false
    @State private var showingDataList = false
    @State private var showingLocationSearch = false
    
    // Work area drawing
    @State private var isDrawingWorkArea = false
    @State private var workAreaPoints: [CLLocationCoordinate2D] = []
    @State private var selectedWorkAreaType: WorkAreaType = .treeRemoval
    
    // Filter states
    @State private var selectedAnnotationTypes: Set<GlobalAnnotationType> = Set(GlobalAnnotationType.allCases)
    @State private var selectedWorkAreaTypes: Set<WorkAreaType> = Set(WorkAreaType.allCases)
    @State private var searchTags: String = ""
    
    // Coordinate for new annotations
    @State private var tappedCoordinate: CLLocationCoordinate2D?
    
    // CRUD operations
    @State private var showingEditAnnotation = false
    @State private var showingEditNote = false
    @State private var showingEditWorkArea = false
    
    // Wetlands mapper
    @State private var showingWetlandsAlert = false
    @State private var wetlandsAlertMessage = ""
    @State private var selectedAnnotation: GlobalSiteAnnotationData?
    @State private var selectedNote: SiteNoteData?
    @State private var selectedWorkArea: WorkAreaData?
    @State private var showingActionSheet = false
    @State private var hasInitialCentering = false
    
    enum PlanningTool: String, CaseIterable {
        case view = "View"
        case marker = "Add Marker"
        case workArea = "Draw Work Area"
        case note = "Add Note"
        
        var systemImage: String {
            switch self {
            case .view: return "hand.point.up.left"
            case .marker: return "mappin.circle.fill"
            case .workArea: return "lasso"
            case .note: return "note.text"
            }
        }
        
        var color: Color {
            switch self {
            case .view: return .blue
            case .marker: return .green
            case .workArea: return .orange
            case .note: return .purple
            }
        }
    }
    
    var body: some View {
        ZStack {
            // Map View
            GlobalSitePlanningMapView(
                manager: manager,
                locationManager: locationManager,
                mapType: $mapType,
                mapRegion: $mapRegion,
                selectedTool: $selectedTool,
                isDrawingWorkArea: $isDrawingWorkArea,
                workAreaPoints: $workAreaPoints,
                selectedAnnotationTypes: selectedAnnotationTypes,
                selectedWorkAreaTypes: selectedWorkAreaTypes,
                onMapTapped: handleMapTap,
                onWorkAreaPointAdded: handleWorkAreaPointAdded,
                onLongPress: handleMapLongPress,
                onZoomIn: zoomIn,
                onZoomOut: zoomOut
            )
            .ignoresSafeArea(.container, edges: .bottom)
                
                // Floating Controls
                VStack {
                    HStack {
                        // Zoom Controls (Left Side)
                        VStack {
                            VStack(spacing: 8) {
                                zoomInButton
                                zoomOutButton
                            }
                            Spacer()
                        }
                        .padding(.leading, 16)
                        .padding(.top, 16)
                        
                        Spacer()
                        
                        // Right Side Controls
                        VStack(spacing: 12) {
                            // Search Location Button
                            searchLocationButton
                            
                            // Map Type Toggle
                            mapTypeButton
                            
                            // GPS Location Button
                            gpsLocationButton
                            
                            // Data List Button
                            dataListButton
                            
                            // Filter Button
                            filterButton
                            
                            // Wetlands Mapper Button
                            wetlandsMapperButton
                            
                            // GPS Tracking Controls
                            gpsTrackingControls
                            
                            // My Location Button
                            myLocationButton
                        }
                        .padding(.trailing, 16)
                    }
                    
                    Spacer()
                    
                    // Bottom Tool Bar
                    toolBar
                }
                
                // Work Area Drawing Indicator
                if isDrawingWorkArea {
                    VStack {
                        HStack {
                            workAreaDrawingIndicator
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
        .toolbar(content: {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Done") {
                    presentationMode.wrappedValue.dismiss()
                }
                .foregroundColor(.treeGreenLight)
            }
        })
        .onAppear {
            setupLocation()
        }
        .onReceive(locationManager.$authorizationStatus) { status in
            print("🎯 Location authorization status changed to: \(status)")
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                print("🎯 Location permission granted, starting tracking")
                locationManager.startLocationTracking()
                // Try to center on user location
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    centerOnUserLocation()
                }
            }
        }
        .onReceive(locationManager.$location) { location in
            if let location = location, !hasInitialCentering {
                print("🎯 First location received, centering map: \(location.coordinate)")
                centerMapOn(coordinate: location.coordinate)
                hasInitialCentering = true
            }
        }
        .sheet(isPresented: $showingAddAnnotation) {
            AddGlobalAnnotationSheet(
                coordinate: tappedCoordinate ?? CLLocationCoordinate2D(),
                onAnnotationCreated: { annotation in
                    manager.addAnnotation(annotation)
                    showingAddAnnotation = false
                }
            )
        }
        .sheet(isPresented: $showingAddNote) {
            AddNoteSheet(
                coordinate: tappedCoordinate ?? CLLocationCoordinate2D(),
                onNoteCreated: { note in
                    manager.addNote(note)
                    showingAddNote = false
                }
            )
        }
        .sheet(isPresented: $showingWorkAreaCreator) {
            WorkAreaCreatorSheet(
                coordinates: workAreaPoints,
                selectedType: $selectedWorkAreaType,
                onWorkAreaCreated: { workArea in
                    manager.addWorkArea(workArea)
                    resetWorkAreaDrawing()
                    showingWorkAreaCreator = false
                }
            )
        }
        .sheet(isPresented: $showingFilterPanel) {
            FilterPanelSheet(
                selectedAnnotationTypes: $selectedAnnotationTypes,
                selectedWorkAreaTypes: $selectedWorkAreaTypes,
                searchTags: $searchTags
            )
        }
        .sheet(isPresented: $showingDataList) {
            GlobalDataListSheet(
                manager: manager,
                onItemSelected: { coordinate in
                    centerMapOn(coordinate: coordinate)
                    showingDataList = false
                },
                selectedAnnotation: $selectedAnnotation,
                selectedNote: $selectedNote, 
                selectedWorkArea: $selectedWorkArea,
                showingEditAnnotation: $showingEditAnnotation,
                showingEditNote: $showingEditNote,
                showingEditWorkArea: $showingEditWorkArea
            )
        }
        .sheet(isPresented: $showingLocationSearch) {
            LocationSearchSheet(
                searchManager: searchManager,
                onLocationSelected: { coordinate in
                    centerMapOn(coordinate: coordinate)
                    showingLocationSearch = false
                }
            )
        }

        .sheet(isPresented: $showingEditAnnotation) {
            if let annotation = selectedAnnotation {
                EditAnnotationSheet(
                    annotation: annotation,
                    onAnnotationUpdated: { updatedAnnotation in
                        manager.updateAnnotation(updatedAnnotation)
                        showingEditAnnotation = false
                        selectedAnnotation = nil
                    },
                    onAnnotationDeleted: {
                        manager.removeAnnotation(annotation)
                        showingEditAnnotation = false
                        selectedAnnotation = nil
                    }
                )
            }
        }
        .sheet(isPresented: $showingEditNote) {
            if let note = selectedNote {
                EditNoteSheet(
                    note: note,
                    onNoteUpdated: { updatedNote in
                        manager.updateNote(updatedNote)
                        showingEditNote = false
                        selectedNote = nil
                    },
                    onNoteDeleted: {
                        manager.removeNote(note)
                        showingEditNote = false
                        selectedNote = nil
                    }
                )
            }
        }
        .sheet(isPresented: $showingEditWorkArea) {
            if let workArea = selectedWorkArea {
                EditWorkAreaSheet(
                    workArea: workArea,
                    onWorkAreaUpdated: { updatedWorkArea in
                        manager.updateWorkArea(updatedWorkArea)
                        showingEditWorkArea = false
                        selectedWorkArea = nil
                    },
                    onWorkAreaDeleted: {
                        manager.removeWorkArea(workArea)
                        showingEditWorkArea = false
                        selectedWorkArea = nil
                    }
                )
            }
        }
        .actionSheet(isPresented: $showingActionSheet) {
            createActionSheet()
        }
    }
    
    // MARK: - Floating Controls
    
    private var zoomInButton: some View {
        Button {
            zoomIn()
        } label: {
            Image(systemName: "plus")
                .font(.title2)
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(Color.black.opacity(0.7))
                .clipShape(Circle())
        }
    }
    
    private var zoomOutButton: some View {
        Button {
            zoomOut()
        } label: {
            Image(systemName: "minus")
                .font(.title2)
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(Color.black.opacity(0.7))
                .clipShape(Circle())
        }
    }
    
    private var searchLocationButton: some View {
        Button {
            showingLocationSearch = true
        } label: {
            Image(systemName: "magnifyingglass")
                .font(.title2)
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(Color.black.opacity(0.7))
                .clipShape(Circle())
        }
    }
    
    private var mapTypeButton: some View {
        Button {
            mapType = mapType == .satellite ? .standard : .satellite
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
    
    private var dataListButton: some View {
        Button {
            showingDataList = true
        } label: {
            ZStack {
                Image(systemName: "list.bullet")
                    .font(.title2)
                    .foregroundColor(.white)
                
                // Show count badge
                let totalItems = manager.sitePlanData.annotations.count + manager.sitePlanData.workAreas.count + manager.sitePlanData.notes.count
                if totalItems > 0 {
                    VStack {
                        HStack {
                            Spacer()
                            Text("\(totalItems)")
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
    
    private var filterButton: some View {
        Button {
            showingFilterPanel = true
        } label: {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.title2)
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(Color.black.opacity(0.7))
                .clipShape(Circle())
        }
    }
    


    private var wetlandsMapperButton: some View {
        Button {
            openWetlandsMapper()
        } label: {
            Image(systemName: "drop.fill")
                .font(.title2)
                .foregroundColor(.cyan)
                .frame(width: 44, height: 44)
                .background(Color.black.opacity(0.7))
                .clipShape(Circle())
        }
        .alert("Wetlands Mapper", isPresented: $showingWetlandsAlert) {
            Button("Open Website") { 
                if let url = URL(string: "https://www.fws.gov/wetlands/data/mapper.html") {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text(wetlandsAlertMessage)
        }
    }
    

    
    private var gpsTrackingControls: some View {
        VStack(spacing: 8) {
            // Record/Stop button
            Button {
                if locationManager.isRecordingTrack {
                    locationManager.stopRecordingGPSTrack()
                } else {
                    locationManager.startRecordingGPSTrack()
                }
            } label: {
                Image(systemName: locationManager.isRecordingTrack ? "stop.circle.fill" : "record.circle")
                    .font(.title2)
                    .foregroundColor(locationManager.isRecordingTrack ? .red : .gray)
                    .frame(width: 44, height: 44)
                    .background(Color.black.opacity(0.7))
                    .clipShape(Circle())
            }
            
            // Clear track button
            if !locationManager.gpsTrackPoints.isEmpty {
                Button {
                    locationManager.clearGPSTrack()
                } label: {
                    Image(systemName: "trash")
                        .font(.title2)
                        .foregroundColor(.orange)
                        .frame(width: 44, height: 44)
                        .background(Color.black.opacity(0.7))
                        .clipShape(Circle())
                }
            }
            
            // Track info
            if locationManager.isRecordingTrack && !locationManager.gpsTrackPoints.isEmpty {
                VStack(spacing: 2) {
                    Text("\(locationManager.gpsTrackPoints.count)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text(String(format: "%.0fm", locationManager.totalDistanceTraveled))
                        .font(.caption2)
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.black.opacity(0.7))
                .cornerRadius(8)
            }
        }
    }
    
    private var myLocationButton: some View {
        Button {
            print("🎯 My Location button tapped")
            if locationManager.authorizationStatus == .authorizedWhenInUse || locationManager.authorizationStatus == .authorizedAlways {
                if !locationManager.isTrackingLocation {
                    locationManager.startLocationTracking()
                }
                centerOnUserLocation()
            } else {
                locationManager.requestLocationPermission()
            }
        } label: {
            Image(systemName: locationManager.isLocationAccurate ? "location.fill" : "location")
                .font(.title2)
                .foregroundColor(locationManager.isLocationAccurate ? .blue : .gray)
                .frame(width: 44, height: 44)
                .background(Color.black.opacity(0.7))
                .clipShape(Circle())
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - Wetlands Mapper Function
    
    private func openWetlandsMapper() {
        // Get current map center coordinates
        let latitude = mapRegion.center.latitude
        let longitude = mapRegion.center.longitude
        
        // Format coordinates for display
        let coordString = String(format: "%.6f, %.6f", latitude, longitude)
        
        // Copy coordinates to clipboard
        UIPasteboard.general.string = coordString
        
        // Prepare alert message
        wetlandsAlertMessage = """
        Current location coordinates have been copied to your clipboard:
        
        \(coordString)
        
        The U.S. Fish & Wildlife Service Wetlands Mapper will open where you can paste these coordinates to check for federal wetlands in this area.
        """
        
        // Show alert
        showingWetlandsAlert = true
    }
    
    // MARK: - Tool Bar
    
    private var toolBar: some View {
        VStack(spacing: 0) {
            if isDrawingWorkArea {
                workAreaDrawingControls
            }
            
            HStack(spacing: 20) {
                ForEach(PlanningTool.allCases, id: \.self) { tool in
                    toolButton(tool)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color.black.opacity(0.8))
            .cornerRadius(25)
            .padding(.bottom, 30)
        }
    }
    
    private func toolButton(_ tool: PlanningTool) -> some View {
        Button {
            selectTool(tool)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tool.systemImage)
                    .font(.title3)
                    .foregroundColor(selectedTool == tool ? .white : .gray)
                
                Text(tool.rawValue.components(separatedBy: " ").first ?? tool.rawValue)
                    .font(.caption2)
                    .foregroundColor(selectedTool == tool ? .white : .gray)
            }
            .frame(width: 60, height: 50)
            .background(selectedTool == tool ? tool.color : Color.clear)
            .cornerRadius(8)
        }
    }
    
    // MARK: - Work Area Drawing Controls
    
    private var workAreaDrawingControls: some View {
        VStack(spacing: 8) {
            // Live calculations
            if workAreaPoints.count >= 3 {
                HStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Area")
                            .font(.caption2)
                            .foregroundColor(.gray)
                        Text(liveAreaText)
                            .font(.caption)
                            .foregroundColor(.treeGreenLight)
                            .fontWeight(.medium)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Perimeter")
                            .font(.caption2)
                            .foregroundColor(.gray)
                        Text(livePerimeterText)
                            .font(.caption)
                            .foregroundColor(.treeGreenLight)
                            .fontWeight(.medium)
                    }
                    
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
            
            // Controls
            HStack(spacing: 16) {
                Text("Tap map to add points (\(workAreaPoints.count))")
                    .font(.caption)
                    .foregroundColor(.white)
                
                Spacer()
                
                Button("Clear") {
                    workAreaPoints.removeAll()
                }
                .font(.caption)
                .foregroundColor(.red)
                .disabled(workAreaPoints.isEmpty)
                
                Button("Finish") {
                    finishWorkAreaDrawing()
                }
                .font(.caption)
                .foregroundColor(.treeGreenLight)
                .disabled(workAreaPoints.count < 3)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .background(Color.black.opacity(0.9))
    }
    
    private var workAreaDrawingIndicator: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(Color.orange)
                .frame(width: 8, height: 8)
                .scaleEffect(isDrawingWorkArea ? 1.2 : 0.8)
                .animation(.easeInOut(duration: 0.5).repeatForever(), value: isDrawingWorkArea)
            
            Text("Drawing Work Area (\(workAreaPoints.count) points)")
                .font(.caption)
                .foregroundColor(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.7))
        .cornerRadius(20)
    }
    
    // MARK: - Actions
    
    private func setupLocation() {
        print("🎯 Setting up location services...")
        
        // Request permission first
        locationManager.requestLocationPermission()
        
        // Start tracking location immediately if we have permission
        if locationManager.authorizationStatus == .authorizedWhenInUse || locationManager.authorizationStatus == .authorizedAlways {
            print("🎯 Permission already granted, starting location tracking")
            locationManager.startLocationTracking()
            centerOnUserLocation()
        } else {
            print("🎯 Requesting location permission...")
        }
    }
    
    private func centerOnUserLocation() {
        print("🎯 centerOnUserLocation() called")
        
        // Try the best available location first
        if let bestLocation = locationManager.bestAvailableLocation {
            print("🎯 Using best available location: \(bestLocation.coordinate)")
            centerMapOn(coordinate: bestLocation.coordinate)
            return
        }
        
        // Fall back to regular location
        guard let userLocation = locationManager.location else {
            print("🎯 No location available, requesting single update")
            locationManager.requestSingleLocationUpdate()
            return
        }
        
        print("🎯 Centering on user location: \(userLocation.coordinate)")
        centerMapOn(coordinate: userLocation.coordinate)
    }
    
    private func centerMapOn(coordinate: CLLocationCoordinate2D) {
        print("🎯 Centering map on coordinate: \(coordinate)")
        
        // Use a closer zoom level for site planning work
        let newRegion = MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.005, longitudeDelta: 0.005) // Closer zoom than before
        )
        
        withAnimation(.easeInOut(duration: 1.0)) {
            mapRegion = newRegion
        }
        
        print("🎯 Map region updated to: \(newRegion)")
    }
    
    private func selectTool(_ tool: PlanningTool) {
        selectedTool = tool
        
        // Reset states when switching tools
        if tool != .workArea {
            isDrawingWorkArea = false
            workAreaPoints.removeAll()
        }
    }
    
    private func handleMapTap(at coordinate: CLLocationCoordinate2D) {
        switch selectedTool {
        case .view:
            break // Do nothing
            
        case .marker:
            tappedCoordinate = coordinate
            showingAddAnnotation = true
            
        case .workArea:
            if !isDrawingWorkArea {
                startWorkAreaDrawing()
            }
            handleWorkAreaPointAdded(coordinate)
            
        case .note:
            tappedCoordinate = coordinate
            showingAddNote = true
        }
    }
    
    private func startWorkAreaDrawing() {
        isDrawingWorkArea = true
        workAreaPoints.removeAll()
    }
    
    private func handleWorkAreaPointAdded(_ coordinate: CLLocationCoordinate2D) {
        workAreaPoints.append(coordinate)
    }
    
    private func finishWorkAreaDrawing() {
        guard workAreaPoints.count >= 3 else { return }
        showingWorkAreaCreator = true
    }
    
    private func resetWorkAreaDrawing() {
        isDrawingWorkArea = false
        workAreaPoints.removeAll()
        selectedTool = .view
    }
    
    // MARK: - Zoom Controls
    
    private func zoomIn() {
        let newSpan = MKCoordinateSpan(
            latitudeDelta: mapRegion.span.latitudeDelta * 0.5,
            longitudeDelta: mapRegion.span.longitudeDelta * 0.5
        )
        mapRegion = MKCoordinateRegion(center: mapRegion.center, span: newSpan)
    }
    
    private func zoomOut() {
        let newSpan = MKCoordinateSpan(
            latitudeDelta: min(mapRegion.span.latitudeDelta * 2.0, 180.0),
            longitudeDelta: min(mapRegion.span.longitudeDelta * 2.0, 360.0)
        )
        mapRegion = MKCoordinateRegion(center: mapRegion.center, span: newSpan)
    }
    
    // MARK: - Long Press Handling
    
    private func handleMapLongPress(at coordinate: CLLocationCoordinate2D, item: Any?) {
        if let annotation = item as? GlobalSiteMapAnnotation {
            selectedAnnotation = annotation.data
            showingActionSheet = true
        } else if let noteAnnotation = item as? NoteMapAnnotation {
            selectedNote = noteAnnotation.data
            showingActionSheet = true
        } else {
            // Long press on empty area - could add "Add item here" menu
            return
        }
    }
    
    // MARK: - Live Calculations
    
    private var liveAreaText: String {
        guard workAreaPoints.count >= 3 else { return "0 sq ft" }
        let area = AreaCalculator.calculatePolygonArea(coordinates: workAreaPoints)
        let acres = area * 0.000247105 // Convert square meters to acres
        
        if acres < 0.1 {
            return String(format: "%.0f sq ft", area * 10.7639) // Convert to square feet for small areas
        } else {
            return String(format: "%.2f acres", acres)
        }
    }
    
    private var livePerimeterText: String {
        guard workAreaPoints.count >= 2 else { return "0 ft" }
        let perimeter = calculatePerimeter(coordinates: workAreaPoints)
        let feet = perimeter * 3.28084 // Convert meters to feet
        
        if feet > 1760 { // More than 1/3 mile, show in yards
            let yards = feet / 3
            return String(format: "%.0f yds", yards)
        } else {
            return String(format: "%.0f ft", feet)
        }
    }
    
    private func calculatePerimeter(coordinates: [CLLocationCoordinate2D]) -> Double {
        guard coordinates.count >= 2 else { return 0 }
        var perimeter = 0.0
        
        for i in 0..<coordinates.count {
            let current = CLLocation(latitude: coordinates[i].latitude, longitude: coordinates[i].longitude)
            let next = CLLocation(latitude: coordinates[(i + 1) % coordinates.count].latitude, longitude: coordinates[(i + 1) % coordinates.count].longitude)
            perimeter += current.distance(from: next)
        }
        
        return perimeter
    }
    
    // MARK: - Action Sheet
    
    private func createActionSheet() -> ActionSheet {
        if selectedAnnotation != nil {
            return ActionSheet(
                title: Text("Marker Options"),
                buttons: [
                    .default(Text("Edit")) {
                        showingEditAnnotation = true
                    },
                    .destructive(Text("Delete")) {
                        if let annotation = selectedAnnotation {
                            manager.removeAnnotation(annotation)
                            selectedAnnotation = nil
                        }
                    },
                    .cancel()
                ]
            )
        } else if selectedNote != nil {
            return ActionSheet(
                title: Text("Note Options"),
                buttons: [
                    .default(Text("Edit")) {
                        showingEditNote = true
                    },
                    .destructive(Text("Delete")) {
                        if let note = selectedNote {
                            manager.removeNote(note)
                            selectedNote = nil
                        }
                    },
                    .cancel()
                ]
            )
        } else {
            return ActionSheet(
                title: Text("Options"),
                buttons: [.cancel()]
            )
        }
    }
}

// MARK: - Supporting Views

struct AddNoteSheet: View {
    let coordinate: CLLocationCoordinate2D
    let onNoteCreated: (SiteNoteData) -> Void
    
    @State private var title = ""
    @State private var content = ""
    @State private var tags = ""
    
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Location")) {
                    HStack {
                        Image(systemName: "location.fill")
                            .foregroundColor(.purple)
                        VStack(alignment: .leading) {
                            Text("Coordinates")
                                .font(.subheadline)
                            Text("\(coordinate.latitude, specifier: "%.6f"), \(coordinate.longitude, specifier: "%.6f")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Section(header: Text("Note Details")) {
                    TextField("Title", text: $title)
                    
                    TextField("Note content", text: $content)
                        .compatibleLineLimit(5...10)
                    
                    TextField("Tags (comma separated)", text: $tags)
                }
            }
            .navigationTitle("Add Note")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(false)
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        createNote()
                    }
                    .disabled(title.isEmpty || content.isEmpty)
                }
            })
        }
    }
    
    private func createNote() {
        let tagArray = tags.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        let note = SiteNoteData(
            coordinate: coordinate,
            title: title,
            content: content,
            tags: tagArray
        )
        onNoteCreated(note)
        presentationMode.wrappedValue.dismiss()
    }
}

struct AddGlobalAnnotationSheet: View {
    let coordinate: CLLocationCoordinate2D
    let onAnnotationCreated: (GlobalSiteAnnotationData) -> Void
    
    @State private var title = ""
    @State private var selectedType: GlobalAnnotationType = .tree
    @State private var notes = ""
    @State private var tags = ""
    
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Location")) {
                    HStack {
                        Image(systemName: "location.fill")
                            .foregroundColor(.treeGreenLight)
                        VStack(alignment: .leading) {
                            Text("Coordinates")
                                .font(.subheadline)
                            Text("\(coordinate.latitude, specifier: "%.6f"), \(coordinate.longitude, specifier: "%.6f")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Section(header: Text("Marker Details")) {
                    TextField("Title", text: $title)
                    
                    Picker("Type", selection: $selectedType) {
                        ForEach(GlobalAnnotationType.allCases, id: \.self) { type in
                            Label(type.rawValue, systemImage: type.systemImage)
                                .tag(type)
                        }
                    }
                    
                    TextField("Notes (optional)", text: $notes)
                        .lineLimit(3)
                    
                    TextField("Tags (comma separated)", text: $tags)
                }
            }
            .navigationTitle("Add Marker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        createAnnotation()
                    }
                    .disabled(title.isEmpty)
                }
            })
        }
    }
    
    private func createAnnotation() {
        let tagArray = tags.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        let annotation = GlobalSiteAnnotationData(
            coordinate: coordinate,
            title: title,
            type: selectedType,
            notes: notes.isEmpty ? nil : notes,
            tags: tagArray
        )
        onAnnotationCreated(annotation)
    }
}

struct WorkAreaCreatorSheet: View {
    let coordinates: [CLLocationCoordinate2D]
    @Binding var selectedType: WorkAreaType
    let onWorkAreaCreated: (WorkAreaData) -> Void
    
    @State private var name = ""
    @State private var notes = ""
    @State private var estimatedHours: String = ""
    @State private var difficulty: WorkDifficulty = .medium
    @State private var tags = ""
    
    @Environment(\.presentationMode) var presentationMode
    
    var calculatedArea: String {
        let area = AreaCalculator.calculatePolygonArea(coordinates: coordinates)
        let acres = area * 0.000247105
        if acres < 0.1 {
            return String(format: "%.0f sq ft", area * 10.7639)
        } else {
            return String.localizedStringWithFormat("%.2f acres", acres)
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Work Area Details")) {
                    TextField("Name", text: $name)
                    
                    Picker("Type", selection: $selectedType) {
                        ForEach(WorkAreaType.allCases, id: \.self) { type in
                            Label(type.rawValue, systemImage: type.systemImage)
                                .tag(type)
                        }
                    }
                    
                    HStack {
                        Text("Area")
                        Spacer()
                        Text(calculatedArea)
                            .foregroundColor(.secondary)
                    }
                    
                    TextField("Estimated Hours", text: $estimatedHours)
                        .keyboardType(.decimalPad)
                    
                    Picker("Difficulty", selection: $difficulty) {
                        ForEach(WorkDifficulty.allCases, id: \.self) { difficulty in
                            HStack {
                                Circle()
                                    .fill(difficulty.color)
                                    .frame(width: 12, height: 12)
                                Text(difficulty.rawValue)
                            }
                            .tag(difficulty)
                        }
                    }
                }
                
                Section(header: Text("Additional Info")) {
                    TextField("Notes (optional)", text: $notes)
                        .lineLimit(3)
                    
                    TextField("Tags (comma separated)", text: $tags)
                }
                
                Section(header: Text("Boundary")) {
                    Text("\(coordinates.count) points")
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Create Work Area")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        createWorkArea()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
    
    private func createWorkArea() {
        let tagArray = tags.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        let hours = Double(estimatedHours)
        
        let workArea = WorkAreaData(
            name: name,
            coordinates: coordinates,
            type: selectedType,
            notes: notes.isEmpty ? nil : notes,
            estimatedHours: hours,
            difficulty: difficulty,
            tags: tagArray
        )
        onWorkAreaCreated(workArea)
    }
}

struct FilterPanelSheet: View {
    @Binding var selectedAnnotationTypes: Set<GlobalAnnotationType>
    @Binding var selectedWorkAreaTypes: Set<WorkAreaType>
    @Binding var searchTags: String
    
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Marker Types")) {
                    ForEach(GlobalAnnotationType.allCases, id: \.self) { type in
                        HStack {
                            Label(type.rawValue, systemImage: type.systemImage)
                                .foregroundColor(type.color)
                            
                            Spacer()
                            
                            if selectedAnnotationTypes.contains(type) {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.treeGreenLight)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if selectedAnnotationTypes.contains(type) {
                                selectedAnnotationTypes.remove(type)
                            } else {
                                selectedAnnotationTypes.insert(type)
                            }
                        }
                    }
                }
                
                Section(header: Text("Work Area Types")) {
                    ForEach(WorkAreaType.allCases, id: \.self) { type in
                        HStack {
                            Label(type.rawValue, systemImage: type.systemImage)
                                .foregroundColor(.primary)
                            
                            Spacer()
                            
                            if selectedWorkAreaTypes.contains(type) {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.treeGreenLight)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if selectedWorkAreaTypes.contains(type) {
                                selectedWorkAreaTypes.remove(type)
                            } else {
                                selectedWorkAreaTypes.insert(type)
                            }
                        }
                    }
                }
                
                Section(header: Text("Search by Tags")) {
                    TextField("Enter tags to search", text: $searchTags)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                
                Section {
                    Button("Reset All Filters") {
                        selectedAnnotationTypes = Set(GlobalAnnotationType.allCases)
                        selectedWorkAreaTypes = Set(WorkAreaType.allCases)
                        searchTags = ""
                    }
                    .foregroundColor(.red)
                }
            }
            .navigationTitle("Filter Map")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
    }
}

struct GlobalDataListSheet: View {
    @ObservedObject var manager: GlobalSitePlanningManager
    let onItemSelected: (CLLocationCoordinate2D) -> Void
    
    @Binding var selectedAnnotation: GlobalSiteAnnotationData?
    @Binding var selectedNote: SiteNoteData?
    @Binding var selectedWorkArea: WorkAreaData?
    @Binding var showingEditAnnotation: Bool
    @Binding var showingEditNote: Bool
    @Binding var showingEditWorkArea: Bool
    
    @Environment(\.presentationMode) var presentationMode
    @State private var selectedTab = 0
    
    var body: some View {
        NavigationView {
            VStack {
                Picker("Data Type", selection: $selectedTab) {
                    Text("Markers (\(manager.sitePlanData.annotations.count))").tag(0)
                    Text("Work Areas (\(manager.sitePlanData.workAreas.count))").tag(1)
                    Text("Notes (\(manager.sitePlanData.notes.count))").tag(2)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding()
                
                List {
                    switch selectedTab {
                    case 0:
                        ForEach(manager.sitePlanData.annotations) { annotation in
                            GlobalAnnotationRowView(
                                annotation: annotation,
                                onTap: {
                                    onItemSelected(annotation.coordinate.coordinate)
                                },
                                onEdit: {
                                    selectedAnnotation = annotation
                                    showingEditAnnotation = true
                                    presentationMode.wrappedValue.dismiss()
                                },
                                onDelete: {
                                    manager.removeAnnotation(annotation)
                                },
                                onDuplicate: {
                                    manager.duplicateAnnotation(annotation)
                                }
                            )
                        }
                        .onDelete(perform: deleteAnnotations)
                        
                    case 1:
                        ForEach(manager.sitePlanData.workAreas) { workArea in
                            WorkAreaRowView(
                                workArea: workArea,
                                onTap: {
                                    // Center on first coordinate of work area
                                    if let firstCoord = workArea.coordinates.first {
                                        onItemSelected(firstCoord.coordinate)
                                    }
                                },
                                onEdit: {
                                    selectedWorkArea = workArea
                                    showingEditWorkArea = true
                                    presentationMode.wrappedValue.dismiss()
                                },
                                onDelete: {
                                    manager.removeWorkArea(workArea)
                                },
                                onDuplicate: {
                                    manager.duplicateWorkArea(workArea)
                                }
                            )
                        }
                        .onDelete(perform: deleteWorkAreas)
                        
                    case 2:
                        ForEach(manager.sitePlanData.notes) { note in
                            NoteRowView(
                                note: note,
                                onTap: {
                                    onItemSelected(note.coordinate.coordinate)
                                },
                                onEdit: {
                                    selectedNote = note
                                    showingEditNote = true
                                    presentationMode.wrappedValue.dismiss()
                                },
                                onDelete: {
                                    manager.removeNote(note)
                                },
                                onDuplicate: {
                                    manager.duplicateNote(note)
                                }
                            )
                        }
                        .onDelete(perform: deleteNotes)
                        
                    default:
                        EmptyView()
                    }
                }
            }
            .navigationTitle("Site Data")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
    }
    
    private func deleteAnnotations(at offsets: IndexSet) {
        for index in offsets {
            let annotation = manager.sitePlanData.annotations[index]
            manager.removeAnnotation(annotation)
        }
    }
    
    private func deleteWorkAreas(at offsets: IndexSet) {
        for index in offsets {
            let workArea = manager.sitePlanData.workAreas[index]
            manager.removeWorkArea(workArea)
        }
    }
    
    private func deleteNotes(at offsets: IndexSet) {
        for index in offsets {
            let note = manager.sitePlanData.notes[index]
            manager.removeNote(note)
        }
    }
}

// MARK: - Row Views

struct GlobalAnnotationRowView: View {
    let annotation: GlobalSiteAnnotationData
    let onTap: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onDuplicate: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                Image(systemName: annotation.type.systemImage)
                    .foregroundColor(annotation.type.color)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(annotation.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(annotation.type.rawValue)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    if let notes = annotation.notes {
                        Text(notes)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text(DateFormatter.shortDate.string(from: annotation.createdAt))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            Button {
                onEdit()
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            
            Button {
                onDuplicate()
            } label: {
                Label("Duplicate", systemImage: "doc.on.doc")
            }
            
            Divider()
            
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

struct WorkAreaRowView: View {
    let workArea: WorkAreaData
    let onTap: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onDuplicate: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                Image(systemName: workArea.type.systemImage)
                    .foregroundColor(.primary)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(workArea.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(workArea.type.rawValue)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        Text(workArea.formattedArea)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        if let hours = workArea.estimatedHours {
                            Text("• \(Int(hours))h")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Circle()
                        .fill(workArea.difficulty.color)
                        .frame(width: 12, height: 12)
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            Button {
                onEdit()
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            
            Button {
                onDuplicate()
            } label: {
                Label("Duplicate", systemImage: "doc.on.doc")
            }
            
            Divider()
            
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

struct NoteRowView: View {
    let note: SiteNoteData
    let onTap: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onDuplicate: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                Image(systemName: "note.text")
                    .foregroundColor(.purple)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(note.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(note.content)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text(DateFormatter.shortDate.string(from: note.createdAt))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            Button {
                onEdit()
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            
            Button {
                onDuplicate()
            } label: {
                Label("Duplicate", systemImage: "doc.on.doc")
            }
            
            Divider()
            
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

// MARK: - Location Search Sheet

struct LocationSearchSheet: View {
    @ObservedObject var searchManager: LocationSearchManager
    let onLocationSelected: (CLLocationCoordinate2D) -> Void
    
    @Environment(\.presentationMode) var presentationMode
    @State private var searchText = ""
    @State private var selectedTab = 0
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Search Bar
                searchBar
                
                // Content Tabs
                Picker("Search Type", selection: $selectedTab) {
                    Text("Search").tag(0)
                    Text("Recent").tag(1)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal)
                .padding(.bottom, 16)
                
                // Content
                TabView(selection: $selectedTab) {
                    searchResultsView
                        .tag(0)
                    
                    recentSearchesView
                        .tag(1)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            }
            .navigationTitle("Find Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !searchManager.recentSearches.isEmpty {
                        Button("Clear") {
                            searchManager.clearRecentSearches()
                        }
                        .foregroundColor(.red)
                    }
                }
            }
        }
    }
    
    // MARK: - Search Bar
    
    private var searchBar: some View {
        HStack {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                
                TextField("Search address or parcel ID", text: $searchText)
                    .textFieldStyle(PlainTextFieldStyle())
                    .onSubmit {
                        performSearch()
                    }
                
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                        searchManager.searchResults = []
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.systemGray6))
            .cornerRadius(10)
            
            if searchManager.isSearching {
                ProgressView()
                    .scaleEffect(0.8)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 16)
    }
    
    // MARK: - Search Results
    
    private var searchResultsView: some View {
        VStack {
            if searchManager.isSearching {
                VStack(spacing: 16) {
                    ProgressView()
                    Text("Searching...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
            } else if let errorMessage = searchManager.errorMessage {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 40))
                        .foregroundColor(.orange)
                    
                    Text("Search Error")
                        .font(.headline)
                    
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    Button("Try Again") {
                        performSearch()
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 8)
                    .background(Color.treeGreenLight)
                    .foregroundColor(.white)
                    .cornerRadius(8)
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
            } else if searchManager.searchResults.isEmpty && !searchText.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "location.slash")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    
                    Text("No Results")
                        .font(.headline)
                    
                    Text("Try a different address or parcel ID")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
            } else if searchText.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    
                    Text("Search for Locations")
                        .font(.headline)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("• Enter street address")
                        Text("• Parcel ID (varies by county)")
                        Text("• Business or landmark name")
                    }
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
            } else {
                List {
                    ForEach(searchManager.searchResults) { result in
                        LocationSearchResultRow(
                            result: result,
                            onSelected: {
                                searchManager.addToRecentSearches(result)
                                onLocationSelected(result.coordinate)
                            }
                        )
                    }
                }
            }
        }
    }
    
    // MARK: - Recent Searches
    
    private var recentSearchesView: some View {
        VStack {
            if searchManager.recentSearches.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "clock")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    
                    Text("No Recent Searches")
                        .font(.headline)
                    
                    Text("Your recent location searches will appear here")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
            } else {
                List {
                    ForEach(searchManager.recentSearches) { result in
                        LocationSearchResultRow(
                            result: result,
                            showTimestamp: true,
                            onSelected: {
                                onLocationSelected(result.coordinate)
                            }
                        )
                    }
                    .onDelete(perform: deleteRecentSearches)
                }
            }
        }
    }
    
    // MARK: - Actions
    
    private func performSearch() {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        Task {
            await searchManager.searchLocation(searchText)
            selectedTab = 0 // Switch to results tab
        }
    }
    
    private func deleteRecentSearches(at offsets: IndexSet) {
        searchManager.recentSearches.remove(atOffsets: offsets)
    }
}

// MARK: - Location Search Result Row

struct LocationSearchResultRow: View {
    let result: LocationSearchResult
    let showTimestamp: Bool
    let onSelected: () -> Void
    
    init(result: LocationSearchResult, showTimestamp: Bool = false, onSelected: @escaping () -> Void) {
        self.result = result
        self.showTimestamp = showTimestamp
        self.onSelected = onSelected
    }
    
    var body: some View {
        Button(action: onSelected) {
            HStack {
                // Type Icon
                Image(systemName: result.type.icon)
                    .foregroundColor(result.type.color)
                    .frame(width: 24)
                
                // Content
                VStack(alignment: .leading, spacing: 4) {
                    Text(result.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)
                    
                    Text(result.subtitle)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                    
                    HStack {
                        Text(result.formattedCoordinate)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        if showTimestamp {
                            Spacer()
                            Text(DateFormatter.shortDate.string(from: result.timestamp))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Spacer()
                
                // Chevron
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Edit Sheets

struct EditAnnotationSheet: View {
    let annotation: GlobalSiteAnnotationData
    let onAnnotationUpdated: (GlobalSiteAnnotationData) -> Void
    let onAnnotationDeleted: () -> Void
    
    @State private var title: String
    @State private var selectedType: GlobalAnnotationType
    @State private var notes: String
    @State private var tags: String
    
    @Environment(\.presentationMode) var presentationMode
    
    init(annotation: GlobalSiteAnnotationData, onAnnotationUpdated: @escaping (GlobalSiteAnnotationData) -> Void, onAnnotationDeleted: @escaping () -> Void) {
        self.annotation = annotation
        self.onAnnotationUpdated = onAnnotationUpdated
        self.onAnnotationDeleted = onAnnotationDeleted
        self._title = State(initialValue: annotation.title)
        self._selectedType = State(initialValue: annotation.type)
        self._notes = State(initialValue: annotation.notes ?? "")
        self._tags = State(initialValue: annotation.tags.joined(separator: ", "))
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Location")) {
                    HStack {
                        Image(systemName: "location.fill")
                            .foregroundColor(.treeGreenLight)
                        VStack(alignment: .leading) {
                            Text("Coordinates")
                                .font(.subheadline)
                            Text("\(annotation.coordinate.coordinate.latitude, specifier: "%.6f"), \(annotation.coordinate.coordinate.longitude, specifier: "%.6f")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Section(header: Text("Marker Details")) {
                    TextField("Title", text: $title)
                    
                    Picker("Type", selection: $selectedType) {
                        ForEach(GlobalAnnotationType.allCases, id: \.self) { type in
                            Label(type.rawValue, systemImage: type.systemImage)
                                .tag(type)
                        }
                    }
                    
                    TextField("Notes (optional)", text: $notes)
                        .compatibleLineLimit(3...5)
                    
                    TextField("Tags (comma separated)", text: $tags)
                }
            }
            .navigationTitle("Edit Marker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        updateAnnotation()
                    }
                    .disabled(title.isEmpty)
                }
            })
        }
    }
    
    private func updateAnnotation() {
        let tagArray = tags.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        let updatedAnnotation = GlobalSiteAnnotationData(
            coordinate: annotation.coordinate.coordinate,
            title: title,
            type: selectedType,
            notes: notes.isEmpty ? nil : notes,
            tags: tagArray
        )
        onAnnotationUpdated(updatedAnnotation)
    }
}

struct EditNoteSheet: View {
    let note: SiteNoteData
    let onNoteUpdated: (SiteNoteData) -> Void
    let onNoteDeleted: () -> Void
    
    @State private var title: String
    @State private var content: String
    @State private var tags: String
    
    @Environment(\.presentationMode) var presentationMode
    
    init(note: SiteNoteData, onNoteUpdated: @escaping (SiteNoteData) -> Void, onNoteDeleted: @escaping () -> Void) {
        self.note = note
        self.onNoteUpdated = onNoteUpdated
        self.onNoteDeleted = onNoteDeleted
        self._title = State(initialValue: note.title)
        self._content = State(initialValue: note.content)
        self._tags = State(initialValue: note.tags.joined(separator: ", "))
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Location")) {
                    HStack {
                        Image(systemName: "location.fill")
                            .foregroundColor(.purple)
                        VStack(alignment: .leading) {
                            Text("Coordinates")
                                .font(.subheadline)
                            Text("\(note.coordinate.coordinate.latitude, specifier: "%.6f"), \(note.coordinate.coordinate.longitude, specifier: "%.6f")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Section(header: Text("Note Details")) {
                    TextField("Title", text: $title)
                    
                    TextField("Note content", text: $content)
                        .compatibleLineLimit(5...10)
                    
                    TextField("Tags (comma separated)", text: $tags)
                }
            }
            .navigationTitle("Edit Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        updateNote()
                    }
                    .disabled(title.isEmpty || content.isEmpty)
                }
            })
        }
    }
    
    private func updateNote() {
        let tagArray = tags.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        let updatedNote = SiteNoteData(
            coordinate: note.coordinate.coordinate,
            title: title,
            content: content,
            tags: tagArray
        )
        onNoteUpdated(updatedNote)
    }
}

struct EditWorkAreaSheet: View {
    let workArea: WorkAreaData
    let onWorkAreaUpdated: (WorkAreaData) -> Void
    let onWorkAreaDeleted: () -> Void
    
    @State private var name: String
    @State private var selectedType: WorkAreaType
    @State private var notes: String
    @State private var tags: String
    @State private var estimatedHours: String
    @State private var difficulty: WorkDifficulty
    
    @Environment(\.presentationMode) var presentationMode
    
    init(workArea: WorkAreaData, onWorkAreaUpdated: @escaping (WorkAreaData) -> Void, onWorkAreaDeleted: @escaping () -> Void) {
        self.workArea = workArea
        self.onWorkAreaUpdated = onWorkAreaUpdated
        self.onWorkAreaDeleted = onWorkAreaDeleted
        self._name = State(initialValue: workArea.name)
        self._selectedType = State(initialValue: workArea.type)
        self._notes = State(initialValue: workArea.notes ?? "")
        self._tags = State(initialValue: workArea.tags.joined(separator: ", "))
        self._estimatedHours = State(initialValue: workArea.estimatedHours?.description ?? "")
        self._difficulty = State(initialValue: workArea.difficulty)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Work Area Info")) {
                    HStack {
                        Image(systemName: "lasso")
                            .foregroundColor(.orange)
                        VStack(alignment: .leading) {
                            Text("Area Size")
                                .font(.subheadline)
                            Text(workArea.formattedArea)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Section(header: Text("Work Area Details")) {
                    TextField("Name", text: $name)
                    
                    Picker("Type", selection: $selectedType) {
                        ForEach(WorkAreaType.allCases, id: \.self) { type in
                            Label(type.rawValue, systemImage: type.systemImage)
                                .tag(type)
                        }
                    }
                    
                    Picker("Difficulty", selection: $difficulty) {
                        ForEach(WorkDifficulty.allCases, id: \.self) { level in
                            HStack {
                                Circle()
                                    .fill(level.color)
                                    .frame(width: 12, height: 12)
                                Text(level.rawValue)
                            }
                            .tag(level)
                        }
                    }
                    
                    TextField("Estimated Hours", text: $estimatedHours)
                        .keyboardType(.decimalPad)
                    
                    TextField("Notes (optional)", text: $notes)
                        .compatibleLineLimit(3...5)
                    
                    TextField("Tags (comma separated)", text: $tags)
                }
            }
            .navigationTitle("Edit Work Area")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        updateWorkArea()
                    }
                    .disabled(name.isEmpty)
                }
            })
        }
    }
    
    private func updateWorkArea() {
        let tagArray = tags.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        let hours = Double(estimatedHours)
        
        let updatedWorkArea = WorkAreaData(
            name: name,
            coordinates: workArea.coordinates.map { $0.coordinate },
            type: selectedType,
            notes: notes.isEmpty ? nil : notes,
            estimatedHours: hours,
            difficulty: difficulty,
            tags: tagArray
        )
        onWorkAreaUpdated(updatedWorkArea)
    }
} 