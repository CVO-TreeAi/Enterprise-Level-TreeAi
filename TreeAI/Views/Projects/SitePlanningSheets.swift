import SwiftUI
import MapKit
import CoreLocation

// MARK: - Add Annotation Sheet

struct AddAnnotationSheet: View {
    let selectedTool: SitePlanningView.SiteTool
    let coordinate: CLLocationCoordinate2D
    let onAnnotationCreated: (SiteAnnotationData) -> Void
    
    @Environment(\.presentationMode) var presentationMode
    
    @State private var title = ""
    @State private var notes = ""
    
    // Tree-specific fields
    @State private var species = ""
    @State private var diameter: Double = 0
    @State private var height: Double = 0
    @State private var condition: TreeCondition = .good
    
    // Hazard-specific fields
    @State private var hazardType: HazardType = .other
    @State private var severity: HazardSeverity = .low
    @State private var hazardDescription = ""
    
    // Equipment-specific fields
    @State private var equipmentName = ""
    @State private var equipmentType: EquipmentType = .other
    
    // Marker-specific fields
    @State private var markerColor: MarkerColor = .red
    @State private var markerDescription = ""
    
    // Work zone fields
    @State private var workZoneType: WorkZoneType = .removal
    @State private var priority: Int = 1
    
    // Access point fields
    @State private var accessType: AccessType = .vehicle
    @State private var accessDescription = ""
    
    var body: some View {
        NavigationView {
            Form {
                // Location Info
                Section(header: Text("Location")) {
                    HStack {
                        Image(systemName: "location.fill")
                            .foregroundColor(.treeGreenLight)
                        VStack(alignment: .leading) {
                            Text("Coordinates")
                                .font(.subheadline)
                                .foregroundColor(.textPrimary)
                            Text("\(coordinate.latitude, specifier: "%.6f"), \(coordinate.longitude, specifier: "%.6f")")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                        }
                    }
                }
                
                // Basic Info
                Section(header: Text("Basic Information")) {
                    HStack {
                        Image(systemName: "textformat")
                            .foregroundColor(.treeGreenLight)
                        TextField("Title", text: $title)
                    }
                    
                    HStack {
                        Image(systemName: "note.text")
                            .foregroundColor(.treeGreenLight)
                        TextField("Notes (optional)", text: $notes)
                            .lineLimit(3)
                    }
                }
                
                // Tool-specific fields
                toolSpecificFields
            }
            .navigationTitle(selectedTool.rawValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.textSecondary)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        createAnnotation()
                    }
                    .foregroundColor(.treeGreenLight)
                    .disabled(title.isEmpty)
                }
            })
        }
        .onAppear {
            setupDefaultValues()
        }
    }
    
    @ViewBuilder
    private var toolSpecificFields: some View {
        switch selectedTool {
        case .tree:
            treeFields
        case .hazard:
            hazardFields
        case .equipment:
            equipmentFields
        case .marker:
            markerFields
        case .workZone:
            workZoneFields
        case .access:
            accessFields
        default:
            EmptyView()
        }
    }
    
    private var treeFields: some View {
        Section(header: Text("Tree Details")) {
            HStack {
                Image(systemName: "leaf.fill")
                    .foregroundColor(.treeGreenLight)
                TextField("Species", text: $species)
            }
            
            HStack {
                Image(systemName: "ruler")
                    .foregroundColor(.treeGreenLight)
                VStack(alignment: .leading) {
                    Text("Diameter (inches)")
                        .font(.subheadline)
                    Slider(value: $diameter, in: 0...60, step: 0.5) {
                        Text("Diameter")
                    } minimumValueLabel: {
                        Text("0\"")
                    } maximumValueLabel: {
                        Text("60\"")
                    }
                    Text("\(diameter, specifier: "%.1f") inches")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            
            HStack {
                Image(systemName: "arrow.up")
                    .foregroundColor(.treeGreenLight)
                VStack(alignment: .leading) {
                    Text("Height (feet)")
                        .font(.subheadline)
                    Slider(value: $height, in: 0...200, step: 1) {
                        Text("Height")
                    } minimumValueLabel: {
                        Text("0'")
                    } maximumValueLabel: {
                        Text("200'")
                    }
                    Text("\(Int(height)) feet")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            
            Picker("Condition", selection: $condition) {
                ForEach(TreeCondition.allCases, id: \.self) { condition in
                    Text(condition.rawValue)
                }
            }
            .pickerStyle(MenuPickerStyle())
        }
    }
    
    private var hazardFields: some View {
        Section(header: Text("Hazard Details")) {
            Picker("Hazard Type", selection: $hazardType) {
                ForEach(HazardType.allCases, id: \.self) { type in
                    Text(type.rawValue)
                }
            }
            .pickerStyle(MenuPickerStyle())
            
            Picker("Severity", selection: $severity) {
                ForEach(HazardSeverity.allCases, id: \.self) { severity in
                    HStack {
                        Circle()
                            .fill(hazardSeverityColor(severity))
                            .frame(width: 12, height: 12)
                        Text(severity.rawValue)
                    }
                }
            }
            .pickerStyle(MenuPickerStyle())
            
            HStack {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundColor(.orange)
                TextField("Description", text: $hazardDescription)
                    .lineLimit(3)
            }
        }
    }
    
    private var equipmentFields: some View {
        Section(header: Text("Equipment Details")) {
            HStack {
                Image(systemName: "wrench.and.screwdriver")
                    .foregroundColor(.treeGreenLight)
                TextField("Equipment Name", text: $equipmentName)
            }
            
            Picker("Equipment Type", selection: $equipmentType) {
                ForEach(EquipmentType.allCases, id: \.self) { type in
                    Text(type.rawValue)
                }
            }
            .pickerStyle(MenuPickerStyle())
        }
    }
    
    private var markerFields: some View {
        Section(header: Text("Marker Details")) {
            Picker("Color", selection: $markerColor) {
                ForEach(MarkerColor.allCases, id: \.self) { color in
                    HStack {
                        Circle()
                            .fill(Color(color.uiColor))
                            .frame(width: 16, height: 16)
                        Text(color.rawValue)
                    }
                }
            }
            .pickerStyle(MenuPickerStyle())
            
            HStack {
                Image(systemName: "mappin.circle")
                    .foregroundColor(Color(markerColor.uiColor))
                TextField("Description", text: $markerDescription)
                    .lineLimit(3)
            }
        }
    }
    
    private var workZoneFields: some View {
        Section(header: Text("Work Zone Details")) {
            Picker("Work Type", selection: $workZoneType) {
                ForEach(WorkZoneType.allCases, id: \.self) { type in
                    Text(type.rawValue)
                }
            }
            .pickerStyle(MenuPickerStyle())
            
            HStack {
                Image(systemName: "exclamationmark.circle")
                    .foregroundColor(.treeGreenLight)
                VStack(alignment: .leading) {
                    Text("Priority Level")
                        .font(.subheadline)
                    Picker("Priority", selection: $priority) {
                        ForEach(1...5, id: \.self) { priority in
                            Text("Priority \(priority)")
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
            }
        }
    }
    
    private var accessFields: some View {
        Section(header: Text("Access Point Details")) {
            Picker("Access Type", selection: $accessType) {
                ForEach(AccessType.allCases, id: \.self) { type in
                    Text(type.rawValue)
                }
            }
            .pickerStyle(MenuPickerStyle())
            
            HStack {
                Image(systemName: "car")
                    .foregroundColor(.treeGreenLight)
                TextField("Description", text: $accessDescription)
                    .lineLimit(3)
            }
        }
    }
    
    private func setupDefaultValues() {
        if title.isEmpty {
            title = selectedTool.rawValue
        }
    }
    
    private func createAnnotation() {
        let annotationType: SiteAnnotationType
        
        switch selectedTool {
        case .tree:
            annotationType = .tree(
                species: species.isEmpty ? "Unknown" : species,
                diameter: diameter,
                height: height,
                condition: condition
            )
        case .hazard:
            annotationType = .hazard(
                type: hazardType,
                severity: severity,
                description: hazardDescription
            )
        case .equipment:
            annotationType = .equipment(
                name: equipmentName.isEmpty ? "Equipment" : equipmentName,
                type: equipmentType
            )
        case .marker:
            annotationType = .marker(
                color: markerColor,
                description: markerDescription
            )
        case .workZone:
            annotationType = .workZone(
                type: workZoneType,
                priority: priority
            )
        case .access:
            annotationType = .accessPoint(
                type: accessType,
                description: accessDescription
            )
        default:
            annotationType = .marker(color: .red, description: "Marker")
        }
        
        let annotation = SiteAnnotationData(
            coordinate: coordinate,
            title: title,
            type: annotationType,
            notes: notes.isEmpty ? nil : notes
        )
        
        onAnnotationCreated(annotation)
    }
    
    private func hazardSeverityColor(_ severity: HazardSeverity) -> Color {
        switch severity {
        case .low: return .yellow
        case .medium: return .orange
        case .high: return .red
        case .critical: return .purple
        }
    }
}

// MARK: - Measurements List Sheet

struct MeasurementsListSheet: View {
    let measurements: [SiteMeasurementData]
    let onMeasurementDeleted: (SiteMeasurementData) -> Void
    
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            List {
                if measurements.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "ruler")
                            .font(.system(size: 48))
                            .foregroundColor(.textSecondary)
                        
                        Text("No Measurements")
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                        
                        Text("Use the measurement tool to measure distances and areas on your site plan.")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(measurements) { measurement in
                        MeasurementRowView(measurement: measurement)
                    }
                    .onDelete(perform: deleteMeasurements)
                }
            }
            .navigationTitle("Measurements")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.treeGreenLight)
                }
            }
        }
    }
    
    private func deleteMeasurements(at offsets: IndexSet) {
        for index in offsets {
            onMeasurementDeleted(measurements[index])
        }
    }
}

struct MeasurementRowView: View {
    let measurement: SiteMeasurementData
    
    var body: some View {
        HStack {
            Image(systemName: measurement.type == .distance ? "ruler" : "square.dashed")
                .foregroundColor(.treeGreenLight)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(measurement.label)
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                
                HStack {
                    Text(measurement.type.rawValue)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.cardBackground)
                        .cornerRadius(4)
                    
                    Spacer()
                    
                    Text(DateFormatter.shortDate.string(from: measurement.createdAt))
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Annotations List Sheet

struct AnnotationsListSheet: View {
    let annotations: [SiteAnnotationData]
    let onAnnotationSelected: (SiteAnnotationData) -> Void
    let onAnnotationDeleted: (SiteAnnotationData) -> Void
    
    @Environment(\.presentationMode) var presentationMode
    @State private var selectedFilter: AnnotationFilter = .all
    
    enum AnnotationFilter: String, CaseIterable {
        case all = "All"
        case trees = "Trees"
        case hazards = "Hazards"
        case equipment = "Equipment"
        case markers = "Markers"
        case workZones = "Work Zones"
        case access = "Access"
    }
    
    var filteredAnnotations: [SiteAnnotationData] {
        switch selectedFilter {
        case .all:
            return annotations
        case .trees:
            return annotations.filter { if case .tree = $0.type { return true } else { return false } }
        case .hazards:
            return annotations.filter { if case .hazard = $0.type { return true } else { return false } }
        case .equipment:
            return annotations.filter { if case .equipment = $0.type { return true } else { return false } }
        case .markers:
            return annotations.filter { if case .marker = $0.type { return true } else { return false } }
        case .workZones:
            return annotations.filter { if case .workZone = $0.type { return true } else { return false } }
        case .access:
            return annotations.filter { if case .accessPoint = $0.type { return true } else { return false } }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Filter picker
                if !annotations.isEmpty {
                    Picker("Filter", selection: $selectedFilter) {
                        ForEach(AnnotationFilter.allCases, id: \.self) { filter in
                            Text(filter.rawValue)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding()
                }
                
                List {
                    if filteredAnnotations.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "mappin.circle")
                                .font(.system(size: 48))
                                .foregroundColor(.textSecondary)
                            
                            Text(selectedFilter == .all ? "No Annotations" : "No \(selectedFilter.rawValue)")
                                .font(.headline)
                                .foregroundColor(.textPrimary)
                            
                            Text("Tap on the map to add annotations for trees, hazards, equipment, and more.")
                                .font(.subheadline)
                                .foregroundColor(.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(filteredAnnotations) { annotation in
                            AnnotationRowView(annotation: annotation) {
                                onAnnotationSelected(annotation)
                                presentationMode.wrappedValue.dismiss()
                            }
                        }
                        .onDelete(perform: deleteAnnotations)
                    }
                }
            }
            .navigationTitle("Annotations (\(annotations.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.treeGreenLight)
                }
            }
        }
    }
    
    private func deleteAnnotations(at offsets: IndexSet) {
        for index in offsets {
            onAnnotationDeleted(filteredAnnotations[index])
        }
    }
}

struct AnnotationRowView: View {
    let annotation: SiteAnnotationData
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                Image(systemName: annotation.type.systemImage)
                    .foregroundColor(Color(annotation.type.color.uiColor))
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(annotation.title)
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    if let subtitle = annotation.subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                    }
                    
                    if let notes = annotation.notes {
                        Text(notes)
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                            .lineLimit(2)
                    }
                    
                    HStack {
                        Text(DateFormatter.shortDate.string(from: annotation.createdAt))
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        
                        Spacer()
                        
                        Text("\(annotation.coordinate.latitude, specifier: "%.4f"), \(annotation.coordinate.longitude, specifier: "%.4f")")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .padding(.vertical, 4)
    }
}

// MARK: - Address Search Sheet

struct AddressSearchSheet: View {
    let onAddressSelected: (CLLocationCoordinate2D) -> Void
    
    @Environment(\.presentationMode) var presentationMode
    @State private var searchText = ""
    @State private var searchResults: [MKMapItem] = []
    @State private var isSearching = false
    
    var body: some View {
        NavigationView {
            VStack {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.textSecondary)
                    
                    TextField("Search for an address or location", text: $searchText)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .onSubmit {
                            searchForAddress()
                        }
                    
                    if !searchText.isEmpty {
                        Button("Clear") {
                            searchText = ""
                            searchResults = []
                        }
                        .foregroundColor(.treeGreenLight)
                    }
                }
                .padding()
                
                // Results list
                List(searchResults, id: \.self) { mapItem in
                    AddressResultRow(mapItem: mapItem) {
                        if let coordinate = mapItem.placemark.location?.coordinate {
                            onAddressSelected(coordinate)
                        }
                    }
                }
                .listStyle(PlainListStyle())
                
                if isSearching {
                    ProgressView("Searching...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                
                if searchResults.isEmpty && !searchText.isEmpty && !isSearching {
                    VStack(spacing: 16) {
                        Image(systemName: "location.slash")
                            .font(.system(size: 48))
                            .foregroundColor(.textSecondary)
                        
                        Text("No Results Found")
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                        
                        Text("Try searching with a different address or location name.")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .navigationTitle("Search Address")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.textSecondary)
                }
            }
        }
        .onChange(of: searchText) { _ in
            if !searchText.isEmpty {
                searchForAddress()
            } else {
                searchResults = []
            }
        }
    }
    
    private func searchForAddress() {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }
        
        isSearching = true
        
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = searchText
        
        let search = MKLocalSearch(request: request)
        search.start { response, error in
            DispatchQueue.main.async {
                isSearching = false
                
                if let response = response {
                    searchResults = response.mapItems
                } else {
                    searchResults = []
                }
            }
        }
    }
}

struct AddressResultRow: View {
    let mapItem: MKMapItem
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                Image(systemName: "location")
                    .foregroundColor(.treeGreenLight)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(mapItem.name ?? "Unknown Location")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    if let address = formatAddress(mapItem.placemark) {
                        Text(address)
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .padding(.vertical, 4)
    }
    
    private func formatAddress(_ placemark: CLPlacemark) -> String? {
        let components = [
            placemark.subThoroughfare,
            placemark.thoroughfare,
            placemark.locality,
            placemark.administrativeArea
        ].compactMap { $0 }
        
        return components.isEmpty ? nil : components.joined(separator: ", ")
    }
}

// MARK: - Date Formatter Extension

extension DateFormatter {
    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .none
        return formatter
    }()
    
    static let shortDateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter
    }()
} 