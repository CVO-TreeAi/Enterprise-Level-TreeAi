import SwiftUI
import CoreData

struct ProjectSetupView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @State private var projectNumber = ""
    @State private var isLoading = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Create New Project")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Text("Enter a project number to get started with time tracking.")
                        .font(.body)
                        .foregroundColor(.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Project Number")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                    
                    TextField("Enter project number", text: $projectNumber)
                        .textFieldStyle(CustomTextFieldStyle())
                }
                
                Spacer()
                
                CustomButtonLarge(
                    title: isLoading ? "Creating..." : "Create Project",
                    icon: isLoading ? nil : "plus.circle.fill",
                    style: .primary
                ) {
                    createProject()
                }
                .disabled(projectNumber.isEmpty || isLoading)
            }
            .padding(16)
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationTitle("New Project")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") {
                    presentationMode.wrappedValue.dismiss()
                }
                .foregroundColor(.treeGreenLight)
            }
        }
        .preferredColorScheme(.dark)
    }
    
    private func createProject() {
        guard !projectNumber.isEmpty else { return }
        
        isLoading = true
        
        withAnimation {
            let newProject = Project(context: viewContext)
            newProject.id = UUID()
            newProject.projectNumber = projectNumber
            newProject.isActive = true
            newProject.isCompleted = false
            newProject.createdAt = Date()
            
            do {
                try viewContext.save()
                presentationMode.wrappedValue.dismiss()
            } catch {
                // Handle error
                print("Error creating project: \(error)")
            }
        }
        
        isLoading = false
    }
}

// Using CustomTextFieldStyle from SharedComponents - removed duplicate declaration

#Preview {
    ProjectSetupView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 