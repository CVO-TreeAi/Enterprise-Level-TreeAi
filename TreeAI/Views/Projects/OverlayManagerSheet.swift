import SwiftUI

struct OverlayManagerSheet: View {
    let overlays: [SitePlanOverlayData]
    let onImportOverlay: () -> Void
    let onOverlayVisibilityChanged: (SitePlanOverlayData, Bool) -> Void
    let onOverlayOpacityChanged: (SitePlanOverlayData, Double) -> Void
    let onOverlayDeleted: (SitePlanOverlayData) -> Void
    
    @Environment(\.presentationMode) var presentationMode
    @State private var selectedOverlay: SitePlanOverlayData?
    @State private var showingOverlayDetails = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Overlays List
                overlaysList
            }
            .navigationTitle("Site Plan Overlays")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.treeGreenLight)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        onImportOverlay()
                    } label: {
                        Image(systemName: "plus")
                            .foregroundColor(.treeGreenLight)
                    }
                }
            }
        }
        .sheet(isPresented: $showingOverlayDetails) {
            if let overlay = selectedOverlay {
                OverlayDetailSheet(
                    overlay: overlay,
                    onVisibilityChanged: { isVisible in
                        onOverlayVisibilityChanged(overlay, isVisible)
                    },
                    onOpacityChanged: { opacity in
                        onOverlayOpacityChanged(overlay, opacity)
                    },
                    onDeleted: {
                        onOverlayDeleted(overlay)
                        showingOverlayDetails = false
                    }
                )
            }
        }
    }
    
    private var headerView: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "building.2")
                    .font(.title2)
                    .foregroundColor(.treeGreenLight)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Building Plans & Surveys")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    Text("Import and manage architectural plans, surveys, and site drawings")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
            }
            
            if overlays.isEmpty {
                Button {
                    onImportOverlay()
                } label: {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Import Building Plan")
                            .fontWeight(.medium)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.treeGreenLight)
                    .cornerRadius(8)
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
    }
    
    private var overlaysList: some View {
        Group {
            if overlays.isEmpty {
                emptyStateView
            } else {
                List {
                    ForEach(overlays) { overlay in
                        OverlayListRow(
                            overlay: overlay,
                            onVisibilityToggled: { isVisible in
                                onOverlayVisibilityChanged(overlay, isVisible)
                            },
                            onOpacityChanged: { opacity in
                                onOverlayOpacityChanged(overlay, opacity)
                            },
                            onDetailsTapped: {
                                selectedOverlay = overlay
                                showingOverlayDetails = true
                            }
                        )
                    }
                    .onDelete(perform: deleteOverlays)
                }
                .listStyle(PlainListStyle())
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Spacer()
            
            Image(systemName: "building.2")
                .font(.system(size: 64))
                .foregroundColor(.textSecondary)
            
            VStack(spacing: 8) {
                Text("No Building Plans")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                
                Text("Import architectural plans, surveys, or site drawings to overlay on your satellite map")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            VStack(spacing: 12) {
                Text("Supported Formats:")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.textSecondary)
                
                HStack(spacing: 16) {
                    FormatBadge(text: "PDF")
                    FormatBadge(text: "JPEG")
                    FormatBadge(text: "PNG")
                    FormatBadge(text: "TIFF")
                }
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func deleteOverlays(at offsets: IndexSet) {
        for index in offsets {
            onOverlayDeleted(overlays[index])
        }
    }
}

struct OverlayListRow: View {
    let overlay: SitePlanOverlayData
    let onVisibilityToggled: (Bool) -> Void
    let onOpacityChanged: (Double) -> Void
    let onDetailsTapped: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            // Header Row
            HStack {
                // Type Icon
                Image(systemName: overlay.type.icon)
                    .font(.title3)
                    .foregroundColor(.treeGreenLight)
                    .frame(width: 24)
                
                // Name and Type
                VStack(alignment: .leading, spacing: 2) {
                    Text(overlay.name)
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                        .lineLimit(1)
                    
                    Text(overlay.type.rawValue)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
                
                // Visibility Toggle
                Button {
                    onVisibilityToggled(!overlay.appearance.isVisible)
                } label: {
                    Image(systemName: overlay.appearance.isVisible ? "eye.fill" : "eye.slash.fill")
                        .font(.title3)
                        .foregroundColor(overlay.appearance.isVisible ? .treeGreenLight : .textSecondary)
                }
                
                // Details Button
                Button {
                    onDetailsTapped()
                } label: {
                    Image(systemName: "info.circle")
                        .font(.title3)
                        .foregroundColor(.textSecondary)
                }
            }
            
            // Opacity Slider (only if visible)
            if overlay.appearance.isVisible {
                VStack(spacing: 4) {
                    HStack {
                        Text("Transparency")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        
                        Spacer()
                        
                        Text("\(Int(overlay.appearance.opacity * 100))%")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                    
                    Slider(
                        value: Binding(
                            get: { overlay.appearance.opacity },
                            set: { onOpacityChanged($0) }
                        ),
                        in: 0.1...1.0
                    ) {
                        Text("Opacity")
                    }
                    .accentColor(.treeGreenLight)
                }
            }
        }
        .padding(.vertical, 8)
    }
}

struct OverlayDetailSheet: View {
    let overlay: SitePlanOverlayData
    let onVisibilityChanged: (Bool) -> Void
    let onOpacityChanged: (Double) -> Void
    let onDeleted: () -> Void
    
    @Environment(\.presentationMode) var presentationMode
    @State private var showingDeleteAlert = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Image Preview
                    if let image = UIImage(data: overlay.imageData) {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxHeight: 300)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(12)
                    }
                    
                    // Overlay Information
                    VStack(alignment: .leading, spacing: 16) {
                        // Basic Info
                        InfoSection(title: "Information") {
                            InfoRow(label: "Name", value: overlay.name)
                            InfoRow(label: "Type", value: overlay.type.rawValue)
                            InfoRow(label: "File Size", value: formatFileSize(overlay.metadata.fileSize))
                            InfoRow(label: "Dimensions", value: "\(overlay.metadata.imageWidth) × \(overlay.metadata.imageHeight)")
                            InfoRow(label: "Created", value: DateFormatter.shortDateTime.string(from: overlay.createdAt))
                        }
                        
                        // Appearance Controls
                        InfoSection(title: "Appearance") {
                            VStack(spacing: 12) {
                                // Visibility Toggle
                                HStack {
                                    Text("Visible")
                                        .font(.subheadline)
                                    Spacer()
                                    Toggle("", isOn: Binding(
                                        get: { overlay.appearance.isVisible },
                                        set: { onVisibilityChanged($0) }
                                    ))
                                    .accentColor(.treeGreenLight)
                                }
                                
                                // Opacity Slider
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text("Opacity")
                                            .font(.subheadline)
                                        Spacer()
                                        Text("\(Int(overlay.appearance.opacity * 100))%")
                                            .font(.subheadline)
                                            .foregroundColor(.textSecondary)
                                    }
                                    
                                    Slider(
                                        value: Binding(
                                            get: { overlay.appearance.opacity },
                                            set: { onOpacityChanged($0) }
                                        ),
                                        in: 0.1...1.0
                                    )
                                    .accentColor(.treeGreenLight)
                                }
                            }
                        }
                        
                        // Metadata (if available)
                        if hasMetadata {
                            InfoSection(title: "Details") {
                                if let scale = overlay.metadata.scale {
                                    InfoRow(label: "Scale", value: scale)
                                }
                                if let architect = overlay.metadata.architect {
                                    InfoRow(label: "Architect", value: architect)
                                }
                                if let surveyor = overlay.metadata.surveyor {
                                    InfoRow(label: "Surveyor", value: surveyor)
                                }
                                if let drawingDate = overlay.metadata.drawingDate {
                                    InfoRow(label: "Drawing Date", value: DateFormatter.shortDate.string(from: drawingDate))
                                }
                                if let notes = overlay.metadata.notes, !notes.isEmpty {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Notes")
                                            .font(.subheadline)
                                            .foregroundColor(.textSecondary)
                                        Text(notes)
                                            .font(.body)
                                            .foregroundColor(.textPrimary)
                                    }
                                }
                            }
                        }
                        
                        // Delete Button
                        Button {
                            showingDeleteAlert = true
                        } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("Delete Overlay")
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.red)
                            .cornerRadius(8)
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 100)
            }
            .navigationTitle("Overlay Details")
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
        .alert("Delete Overlay", isPresented: $showingDeleteAlert) {
            Button("Delete", role: .destructive) {
                onDeleted()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Are you sure you want to delete this overlay? This action cannot be undone.")
        }
    }
    
    private var hasMetadata: Bool {
        return overlay.metadata.scale != nil ||
               overlay.metadata.architect != nil ||
               overlay.metadata.surveyor != nil ||
               overlay.metadata.drawingDate != nil ||
               !(overlay.metadata.notes?.isEmpty ?? true)
    }
    
    private func formatFileSize(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}

// Using existing InfoSection and InfoRow from SharedComponents

struct FormatBadge: View {
    let text: String
    
    var body: some View {
        Text(text)
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundColor(.textSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.cardBackground)
            .cornerRadius(4)
    }
}

// Using existing DateFormatter extensions from SitePlanningSheets 