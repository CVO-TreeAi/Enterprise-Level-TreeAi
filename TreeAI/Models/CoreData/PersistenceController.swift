import CoreData
import Foundation

struct PersistenceController {
    static let shared = PersistenceController()

    static var preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        
        // Add sample data for previews
        let sampleProject = Project(context: viewContext)
        sampleProject.id = UUID()
        sampleProject.projectNumber = "P001"
        sampleProject.isActive = true
        sampleProject.isCompleted = false
        sampleProject.createdAt = Date()
        
        // Sample employee removed - no hardcoded fake data
        
        do {
            try viewContext.save()
        } catch {
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
        return result
    }()

    var container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "TreeAI")
        
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
        
        // Configure store descriptions for better error handling and migration
        container.persistentStoreDescriptions.forEach { storeDescription in
            storeDescription.shouldMigrateStoreAutomatically = true
            storeDescription.shouldInferMappingModelAutomatically = true
        }
        
        let containerRef = container
        container.loadPersistentStores(completionHandler: { (storeDescription, error) in
            if let error = error as NSError? {
                print("🔥 Core Data Error: \(error)")
                print("🔥 Error Info: \(error.userInfo)")
                print("🔥 Store URL: \(storeDescription.url?.absoluteString ?? "No URL")")
                
                // CRITICAL: Never auto-delete user data
                // Log error details for debugging but preserve data
                print("⚠️ Core Data store loading failed")
                print("⚠️ Error code: \(error.code)")
                
                if error.code == 134060 {
                    print("📋 Model incompatibility detected - manual migration may be needed")
                    print("📋 Store location: \(storeDescription.url?.path ?? "Unknown")")
                    print("📋 User data is preserved - check Core Data model versioning")
                } else {
                    print("📋 Other Core Data error - investigate before proceeding")
                }
                
                // Don't delete user data automatically - fail safely instead
                print("🔥 Core Data initialization failed - investigate before proceeding: \(error)")
                print("🔧 Attempting to continue with fallback configuration...")
                
                // Try to continue with in-memory store as fallback
                let fallbackStore = NSPersistentStoreDescription()
                fallbackStore.type = NSInMemoryStoreType
                containerRef.persistentStoreDescriptions = [fallbackStore]
                
                containerRef.loadPersistentStores { _, fallbackError in
                    if let fallbackError = fallbackError {
                        print("🔥 Even fallback store failed: \(fallbackError)")
                        // As a last resort, we'll continue with a broken state rather than crashing
                    } else {
                        print("✅ Fallback in-memory store loaded successfully")
                    }
                }
            } else {
                print("✅ Core Data loaded successfully")
                print("📁 Store location: \(storeDescription.url?.path ?? "Unknown")")
            }
        })
        
        containerRef.viewContext.automaticallyMergesChangesFromParent = true
        containerRef.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
}

// MARK: - Save Context
extension PersistenceController {
    func save() {
        let context = container.viewContext

        if context.hasChanges {
            do {
                try context.save()
                print("✅ Core Data saved successfully")
            } catch {
                let nsError = error as NSError
                print("🔥 Core Data save failed: \(nsError), \(nsError.userInfo)")
                
                // Handle validation errors gracefully instead of crashing
                if nsError.code == 1560 { // NSValidationMissingMandatoryPropertyError
                    print("🔧 Attempting to fix missing required fields...")
                    fixMissingRequiredFields(in: context)
                    
                    // Try saving again after fixes
                    do {
                        try context.save()
                        print("✅ Core Data saved successfully after fixes")
                    } catch {
                        print("🔥 Core Data save failed even after fixes: \(error)")
                        // Don't crash the app, just log the error
                    }
                } else {
                    print("🔥 Non-validation Core Data error: \(nsError)")
                    // Don't crash the app, just log the error
                }
            }
        }
    }
    
    /// Force save the main context with better error handling
    func forceSave() throws {
        let context = container.viewContext
        
        if context.hasChanges {
            try context.save()
            print("✅ Force save completed successfully")
        } else {
            print("⚠️ No changes to save")
        }
    }
    
    /// Fix missing required fields for entities that might be missing them
    private func fixMissingRequiredFields(in context: NSManagedObjectContext) {
        print("🔧 Fixing missing required fields...")
        
        // Fix Projects
        let projectRequest = NSFetchRequest<Project>(entityName: "Project")
        do {
            let projects = try context.fetch(projectRequest)
            for project in projects {
                var needsUpdate = false
                
                // Check if UUID is nil (shouldn't happen now that it's required) or has an invalid value
                // For Core Data, we just need to ensure it has a valid UUID
                if project.id?.uuidString == "00000000-0000-0000-0000-000000000000" || project.id == nil {
                    project.id = UUID()
                    needsUpdate = true
                    print("🔧 Fixed missing project ID for: \(project.name)")
                }
                
                if project.createdAt == Date(timeIntervalSince1970: 0) {
                    project.createdAt = Date()
                    needsUpdate = true
                    print("🔧 Fixed missing createdAt for project: \(project.name)")
                }
                
                if project.updatedAt == Date(timeIntervalSince1970: 0) {
                    project.updatedAt = Date()
                    needsUpdate = true
                    print("🔧 Fixed missing updatedAt for project: \(project.name)")
                }
                
                if needsUpdate {
                    print("✅ Fixed required fields for project: \(project.name)")
                }
            }
        } catch {
            print("🔥 Failed to fetch projects for fixing: \(error)")
        }
        
        // Fix other entities as needed (ProjectTask, etc.)
        let taskRequest = NSFetchRequest<ProjectTask>(entityName: "ProjectTask")
        do {
            let tasks = try context.fetch(taskRequest)
            for task in tasks {
                var needsUpdate = false
                
                if task.id?.uuidString == "00000000-0000-0000-0000-000000000000" || task.id == nil {
                    task.id = UUID()
                    needsUpdate = true
                }
                
                if task.createdAt == Date(timeIntervalSince1970: 0) {
                    task.createdAt = Date()
                    needsUpdate = true
                }
                
                if task.updatedAt == Date(timeIntervalSince1970: 0) {
                    task.updatedAt = Date()
                    needsUpdate = true
                }
                
                if needsUpdate {
                    print("✅ Fixed required fields for task: \(task.name)")
                }
            }
        } catch {
            print("🔥 Failed to fetch tasks for fixing: \(error)")
        }
    }
    
    /// Save with completion handler
    func saveWithCompletion(_ completion: @escaping (Bool, Error?) -> Void) {
        let context = container.viewContext
        
        guard context.hasChanges else {
            completion(true, nil)
            return
        }
        
        do {
            try context.save()
            print("✅ Core Data saved successfully")
            completion(true, nil)
        } catch {
            print("🔥 Core Data save failed: \(error)")
            completion(false, error)
        }
    }
    
    // MARK: - Background Context Operations
    
    /// Performs a background task with Core Data
    /// - Parameter task: The task to perform with the background context
    func performBackgroundTask(_ task: @escaping (NSManagedObjectContext) -> Void) {
        container.performBackgroundTask { backgroundContext in
            backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
            task(backgroundContext)
        }
    }
    
    /// Saves changes in a background context
    /// - Parameters:
    ///   - task: The task to perform with the background context
    ///   - completion: Completion handler called on main thread
    func saveInBackground(_ task: @escaping (NSManagedObjectContext) -> Void, completion: @escaping (Result<Void, Error>) -> Void = { _ in }) {
        performBackgroundTask { backgroundContext in
            task(backgroundContext)
            
            do {
                if backgroundContext.hasChanges {
                    try backgroundContext.save()
                }
                DispatchQueue.main.async {
                    completion(.success(()))
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }
    }
    
    /// Fetches data in background and returns results to main thread
    /// - Parameters:
    ///   - request: The fetch request
    ///   - completion: Completion handler with results on main thread
    func fetchInBackground<T: NSManagedObject>(_ request: NSFetchRequest<T>, completion: @escaping (Result<[T], Error>) -> Void) {
        performBackgroundTask { backgroundContext in
            do {
                let results = try backgroundContext.fetch(request)
                DispatchQueue.main.async {
                    completion(.success(results))
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }
    }
    
    /// Performs a lightweight save operation on the main context
    /// Use this for UI-driven saves that need immediate feedback
    func saveMainContext() {
        let context = container.viewContext
        guard context.hasChanges else { return }
        
        do {
            try context.save()
        } catch {
            print("⚠️ Failed to save main context: \(error)")
        }
    }
    
    /// Creates a new background context for batch operations
    /// - Returns: A new background context
    func newBackgroundContext() -> NSManagedObjectContext {
        let context = container.newBackgroundContext()
        context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        return context
    }
}

// MARK: - Convenience Methods
extension PersistenceController {
    /// Batch delete objects of a specific type
    /// - Parameters:
    ///   - entityName: The entity name to delete
    ///   - predicate: Optional predicate to filter objects
    ///   - completion: Completion handler
    func batchDelete(entityName: String, predicate: NSPredicate? = nil, completion: @escaping (Result<Void, Error>) -> Void) {
        performBackgroundTask { backgroundContext in
            let request = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
            request.predicate = predicate
            
            let batchDeleteRequest = NSBatchDeleteRequest(fetchRequest: request)
            batchDeleteRequest.resultType = .resultTypeObjectIDs
            
            do {
                let result = try backgroundContext.execute(batchDeleteRequest) as? NSBatchDeleteResult
                let objectIDArray = result?.result as? [NSManagedObjectID]
                let changes = [NSDeletedObjectsKey: objectIDArray ?? []]
                
                DispatchQueue.main.async {
                    NSManagedObjectContext.mergeChanges(fromRemoteContextSave: changes, into: [self.container.viewContext])
                    completion(.success(()))
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }
    }
    
    /// Initialize standard service line items if they don't exist (synchronous version)
    // Service line items functionality removed - simplified operations
    
    // Async service line items functionality removed - simplified operations
} 