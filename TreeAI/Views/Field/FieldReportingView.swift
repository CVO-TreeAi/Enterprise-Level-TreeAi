import SwiftUI
import CoreData
import PhotosUI

struct FieldReportingView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Project.projectNumber, ascending: true)],
        predicate: NSPredicate(format: "projectPhase == %@ AND isActive == %@", "Active", NSNumber(value: true)),
        animation: .default)
    private var activeProjects: FetchedResults<Project>
    
    @State private var selectedProject: Project?
    @State private var reportType: ReportType = .progressUpdate
    @State private var title = ""
    @State private var description = ""
    @State private var priority: Priority = .normal
    @State private var workCompleted = ""
    @State private var materialsUsed = ""
    @State private var nextSteps = ""
    @State private var safety: SafetyStatus = .safe
    @State private var safetyNotes = ""
    @State private var equipmentIssues = ""
    @State private var weatherConditions = ""
    @State private var selectedPhotos: [String] = [] // Compatible with iOS 15
    @State private var isLoading = false
    @State private var showingSuccess = false
    
    enum ReportType: String, CaseIterable {
        case progressUpdate = "Progress Update"
        case safetyIncident = "Safety Incident"
        case equipmentIssue = "Equipment Issue"
        case weatherDelay = "Weather Delay"
        case clientCommunication = "Client Communication"
        case other = "Other"
    }
    
    enum Priority: String, CaseIterable {
        case low = "Low"
        case normal = "Normal"
        case high = "High"
        case urgent = "Urgent"
        
        var color: Color {
            switch self {
            case .low: return .textSecondary
            case .normal: return .treeGreenLight
            case .high: return .statusWarning
            case .urgent: return .statusError
            }
        }
    }
    
    enum SafetyStatus: String, CaseIterable {
        case safe = "Safe"
        case caution = "Caution"
        case hazard = "Hazard"
        case incident = "Incident"
        
        var color: Color {
            switch self {
            case .safe: return .treeGreenLight
            case .caution: return .statusWarning
            case .hazard: return .orange
            case .incident: return .statusError
            }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                reportHeader
                
                // Content
                ScrollView {
                    VStack(spacing: 24) {
                        // Project Selection
                        projectSelectionSection
                        
                        // Report Type
                        reportTypeSection
                        
                        // Basic Information
                        basicInfoSection
                        
                        // Report Content Based on Type
                        reportContentSection
                        
                        // Photos Section
                        photosSection
                        
                        // Submit Button
                        submitButton
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 100)
                }
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Field Report")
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
        .alert("Report Submitted", isPresented: $showingSuccess) {
            Button("OK") {
                presentationMode.wrappedValue.dismiss()
            }
        } message: {
            Text("Your field report has been submitted successfully.")
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Header
    
    private var reportHeader: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Field Report")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Text("Document progress and issues")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(DateFormatter.timeOnly.string(from: Date()))
                        .font(.headline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.treeGreenLight)
                    
                    Text(DateFormatter.fieldDate.string(from: Date()))
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 20)
        }
        .background(Color.cardHeaderBackground)
    }
    
    // MARK: - Project Selection Section
    
    private var projectSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Select Project", systemImage: "folder.fill")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            if activeProjects.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "folder.badge.plus")
                        .font(.title2)
                        .foregroundColor(.textSecondary)
                    
                    Text("No Active Projects")
                        .font(.subheadline)
                        .foregroundColor(.textPrimary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .background(Color.cardBackground)
                .cornerRadius(12)
            } else {
                VStack(spacing: 8) {
                    ForEach(activeProjects, id: \.id) { project in
                        ProjectReportRow(
                            project: project,
                            isSelected: selectedProject?.id == project.id,
                            onSelect: {
                                selectedProject = project
                            }
                        )
                    }
                }
                .background(Color.cardBackground)
                .cornerRadius(12)
            }
        }
    }
    
    // MARK: - Report Type Section
    
    private var reportTypeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Report Type", systemImage: "doc.text.fill")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                ForEach(ReportType.allCases, id: \.self) { type in
                    Button(action: { reportType = type }) {
                        VStack(spacing: 4) {
                            Image(systemName: iconForReportType(type))
                                .font(.title3)
                                .foregroundColor(reportType == type ? .white : .textSecondary)
                            
                            Text(type.rawValue)
                                .font(.caption)
                                .compatibleFontWeight(.medium)
                                .foregroundColor(reportType == type ? .white : .textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(reportType == type ? Color.treeGreenLight : Color.cardBackground)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(reportType == type ? Color.treeGreenLight : Color.borderGray, lineWidth: 1))
                        )
                    }
                }
            }
        }
    }
    
    // MARK: - Basic Info Section
    
    private var basicInfoSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Basic Information", systemImage: "info.circle.fill")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Title")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    TextField("Enter report title...", text: $title)
                        .textFieldStyle(.plain)
                        .foregroundColor(.textPrimary)
                        .padding(12)
                        .background(Color.cardBackground)
                        .cornerRadius(8)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Priority")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    HStack(spacing: 8) {
                        ForEach(Priority.allCases, id: \.self) { priorityLevel in
                            Button(action: { priority = priorityLevel }) {
                                HStack(spacing: 4) {
                                    Circle()
                                        .foregroundColor(priorityLevel.color)
                                        .frame(width: 8, height: 8)
                                    
                                    Text(priorityLevel.rawValue)
                                        .font(.caption)
                                        .compatibleFontWeight(.medium)
                                }
                                .foregroundColor(priority == priorityLevel ? .white : .textSecondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(priority == priorityLevel ? priorityLevel.color : Color.cardBackground)
                                .cornerRadius(16)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(priority == priorityLevel ? priorityLevel.color : Color.borderGray, lineWidth: 1))
                                )
                            }
                        }
                        
                        Spacer()
                    }
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Description")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    CompatibleTextField(title: "Describe the situation in detail...", text: $description, axis: .vertical)
                        .textFieldStyle(.plain)
                        .foregroundColor(.textPrimary)
                        .padding(12)
                        .background(Color.cardBackground)
                        .cornerRadius(8)
                        .compatibleLineLimit(4...8)
                }
            }
            .padding(16)
            .background(Color.cardBackground)
            .cornerRadius(12)
        }
    }
    
    // MARK: - Report Content Section
    
    @ViewBuilder
    private var reportContentSection: some View {
        switch reportType {
        case .progressUpdate:
            progressUpdateSection
        case .safetyIncident:
            safetyIncidentSection
        case .equipmentIssue:
            equipmentIssueSection
        case .weatherDelay:
            weatherDelaySection
        case .clientCommunication:
            clientCommunicationSection
        case .other:
            EmptyView()
        }
    }
    
    private var progressUpdateSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Progress Details", systemImage: "chart.line.uptrend.xyaxis")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Work Completed Today")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    CompatibleTextField(title: "Describe work completed...", text: $workCompleted, axis: .vertical)
                        .textFieldStyle(.plain)
                        .foregroundColor(.textPrimary)
                        .padding(12)
                        .background(Color.cardBackground)
                        .cornerRadius(8)
                        .compatibleLineLimit(3...6)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Materials Used")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    CompatibleTextField(title: "List materials and quantities...", text: $materialsUsed, axis: .vertical)
                        .textFieldStyle(.plain)
                        .foregroundColor(.textPrimary)
                        .padding(12)
                        .background(Color.cardBackground)
                        .cornerRadius(8)
                        .compatibleLineLimit(2...4)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Next Steps")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    CompatibleTextField(title: "What needs to be done next...", text: $nextSteps, axis: .vertical)
                        .textFieldStyle(.plain)
                        .foregroundColor(.textPrimary)
                        .padding(12)
                        .background(Color.cardBackground)
                        .cornerRadius(8)
                        .compatibleLineLimit(2...4)
                }
            }
            .padding(16)
            .background(Color.cardBackground)
            .cornerRadius(12)
        }
    }
    
    private var safetyIncidentSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Safety Information", systemImage: "exclamationmark.shield.fill")
                .font(.headline)
                .foregroundColor(.statusError)
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Safety Status")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    HStack(spacing: 8) {
                        ForEach(SafetyStatus.allCases, id: \.self) { status in
                            Button(action: { safety = status }) {
                                HStack(spacing: 4) {
                                    Image(systemName: iconForSafetyStatus(status))
                                        .font(.caption)
                                    
                                    Text(status.rawValue)
                                        .font(.caption)
                                        .compatibleFontWeight(.medium)
                                }
                                .foregroundColor(safety == status ? .white : .textSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(safety == status ? status.color : Color.cardBackground)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(safety == status ? status.color : Color.borderGray, lineWidth: 1))
                                )
                            }
                        }
                        
                        Spacer()
                    }
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Safety Details")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    CompatibleTextField(title: "Describe the safety situation in detail...", text: $safetyNotes, axis: .vertical)
                        .textFieldStyle(.plain)
                        .foregroundColor(.textPrimary)
                        .padding(12)
                        .background(Color.cardBackground)
                        .cornerRadius(8)
                        .compatibleLineLimit(4...8)
                }
            }
            .padding(16)
            .background(Color.cardBackground)
            .cornerRadius(12)
        }
    }
    
    private var equipmentIssueSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Equipment Issue Details", systemImage: "wrench.and.screwdriver.fill")
                .font(.headline)
                .foregroundColor(.statusWarning)
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Equipment Issues")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    CompatibleTextField(title: "Describe equipment problems, breakdowns, or maintenance needs...", text: $equipmentIssues, axis: .vertical)
                        .textFieldStyle(.plain)
                        .foregroundColor(.textPrimary)
                        .padding(12)
                        .background(Color.cardBackground)
                        .cornerRadius(8)
                        .compatibleLineLimit(4...8)
                }
            }
            .padding(16)
            .background(Color.cardBackground)
            .cornerRadius(12)
        }
    }
    
    private var weatherDelaySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Weather Conditions", systemImage: "cloud.rain.fill")
                .font(.headline)
                .foregroundColor(.blue)
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Weather Impact")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    CompatibleTextField(title: "Describe weather conditions and impact on work...", text: $weatherConditions, axis: .vertical)
                        .textFieldStyle(.plain)
                        .foregroundColor(.textPrimary)
                        .padding(12)
                        .background(Color.cardBackground)
                        .cornerRadius(8)
                        .compatibleLineLimit(3...6)
                }
            }
            .padding(16)
            .background(Color.cardBackground)
            .cornerRadius(12)
        }
    }
    
    private var clientCommunicationSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Client Communication", systemImage: "person.2.fill")
                .font(.headline)
                .foregroundColor(.treeGreenLight)
            
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Communication Summary")
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    CompatibleTextField(title: "Document client interactions, requests, or concerns...", text: $description, axis: .vertical)
                        .textFieldStyle(.plain)
                        .foregroundColor(.textPrimary)
                        .padding(12)
                        .background(Color.cardBackground)
                        .cornerRadius(8)
                        .compatibleLineLimit(4...8)
                }
            }
            .padding(16)
            .background(Color.cardBackground)
            .cornerRadius(12)
        }
    }
    
    // MARK: - Photos Section
    
    private var photosSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Photos (Optional)", systemImage: "camera.fill")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 12) {
                iOS15PhotosPicker(selectedItems: $selectedPhotos) {
                    Label("Add Photos", systemImage: "camera.fill")
                        .foregroundColor(.white)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 20)
                        .background(Color.treeGreenLight)
                        .cornerRadius(8)
                }
                
                if !selectedPhotos.isEmpty {
                    Text("\(selectedPhotos.count) photo(s) selected")
                        .font(.caption)
                        .foregroundColor(.treeGreenLight)
                        .padding(.horizontal, 16)
                }
            }
        }
    }
    
    // MARK: - Submit Button
    
    private var submitButton: some View {
        VStack(spacing: 16) {
            Button(action: submitReport) {
                HStack {
                    if isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "paperplane.fill")
                            .font(.title3)
                    }
                    
                    Text(isLoading ? "Submitting..." : "Submit Report")
                        .font(.headline)
                        .compatibleFontWeight(.semibold)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.treeGreenLight)
                .cornerRadius(12)
            }
            .disabled(isLoading || selectedProject == nil || title.isEmpty || description.isEmpty)
            .opacity(canSubmit ? 1.0 : 0.6)
            
            if let project = selectedProject {
                Text("Report will be submitted for: \(project.projectNumber)")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
        }
    }
    
    // MARK: - Helper Properties & Methods
    
    private var canSubmit: Bool {
        selectedProject != nil && !title.isEmpty && !description.isEmpty
    }
    
    private func iconForReportType(_ type: ReportType) -> String {
        switch type {
        case .progressUpdate: return "chart.line.uptrend.xyaxis"
        case .safetyIncident: return "exclamationmark.shield.fill"
        case .equipmentIssue: return "wrench.and.screwdriver.fill"
        case .weatherDelay: return "cloud.rain.fill"
        case .clientCommunication: return "person.2.fill"
        case .other: return "doc.text.fill"
        }
    }
    
    private func iconForSafetyStatus(_ status: SafetyStatus) -> String {
        switch status {
        case .safe: return "checkmark.shield.fill"
        case .caution: return "exclamationmark.triangle.fill"
        case .hazard: return "exclamationmark.triangle.fill"
        case .incident: return "exclamationmark.octagon.fill"
        }
    }
    
    private func submitReport() {
        guard canSubmit else { return }
        
        isLoading = true
        
        // Simulate API call or Core Data save
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            isLoading = false
            showingSuccess = true
        }
    }
}

// MARK: - Supporting Views

struct ProjectReportRow: View {
    let project: Project
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(project.projectNumber)
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    Text(project.name)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .lineLimit(1)
                    
                    if let client = project.clientName {
                        Text(client)
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(Int(project.progressPercentage))% Complete")
                        .font(.caption)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.treeGreenLight)
                    
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.treeGreenLight)
                            .font(.caption)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(isSelected ? Color.treeGreenLight.opacity(0.1) : Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(isSelected ? Color.treeGreenLight : Color.clear, lineWidth: 1))
            )
            .cornerRadius(8)
        }
    }
} 