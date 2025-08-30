import SwiftUI
import CoreData

struct TreeFormView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    let tree: Tree?
    let customer: Customer
    
    @State private var species = ""
    @State private var height: Double = 0.0
    @State private var diameter: Double = 0.0
    @State private var healthStatus = "Healthy"
    @State private var locationNotes = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Tree Details")) {
                    TextField("Species", text: $species)
                    Stepper("Height (ft): \(height, specifier: "%.1f")", value: $height, in: 0...200, step: 0.5)
                    Stepper("Diameter (in): \(diameter, specifier: "%.1f")", value: $diameter, in: 0...100, step: 0.5)
                    Picker("Health Status", selection: $healthStatus) {
                        Text("Healthy").tag("Healthy")
                        Text("Fair").tag("Fair")
                        Text("Poor").tag("Poor")
                    }
                    TextField("Location Notes", text: $locationNotes)
                }
            }
            .navigationTitle(tree == nil ? "Add Tree" : "Edit Tree")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") { saveTree() }
                }
            }
        }
    }
    
    private func saveTree() {
        let treeToSave = tree ?? Tree(context: viewContext)
        treeToSave.species = species
        treeToSave.height = height
        treeToSave.diameter = diameter
        treeToSave.healthStatus = healthStatus
        treeToSave.locationNotes = locationNotes.isEmpty ? nil : locationNotes
        treeToSave.customer = customer
        
        do {
            try viewContext.save()
            dismiss()
        } catch {
            print("Error saving tree: \(error)")
        }
    }
    
    init(customer: Customer, tree: Tree? = nil) {
        self.customer = customer
        self.tree = tree
        if let tree = tree {
            _species = State(initialValue: tree.species)
            _height = State(initialValue: tree.height)
            _diameter = State(initialValue: tree.diameter)
            _healthStatus = State(initialValue: tree.healthStatus)
            _locationNotes = State(initialValue: tree.locationNotes ?? "")
        }
    }
} 