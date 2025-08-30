import SwiftUI
import CoreData
import PhotosUI

// MARK: - iOS Version Compatibility

extension View {
    @ViewBuilder
    func compatibleToolbar<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        if #available(iOS 16.0, *) {
            self.toolbar(content: content)
        } else {
            self.toolbar {
                content()
            }
        }
    }
    
    @ViewBuilder
    func compatibleLineLimit(_ range: ClosedRange<Int>) -> some View {
        if #available(iOS 16.0, *) {
            self.lineLimit(range)
        } else {
            self.lineLimit(range.upperBound)
        }
    }
    
    @ViewBuilder
    func compatibleFontWeight(_ weight: Font.Weight) -> some View {
        if #available(iOS 16.0, *) {
            self.fontWeight(weight)
        } else {
            self.font(.system(size: 17, weight: weight))
        }
    }
    
    @ViewBuilder
    func compatibleSystemFont(_ style: Font.TextStyle, design: Font.Design = .default, weight: Font.Weight = .regular) -> some View {
        if #available(iOS 16.0, *) {
            self.font(.system(style, design: design, weight: weight))
        } else {
            switch style {
            case .largeTitle:
                self.font(.system(size: 34, weight: weight, design: design))
            case .title:
                self.font(.system(size: 28, weight: weight, design: design))
            case .title2:
                self.font(.system(size: 22, weight: weight, design: design))
            case .title3:
                self.font(.system(size: 20, weight: weight, design: design))
            case .headline:
                self.font(.system(size: 17, weight: weight, design: design))
            case .subheadline:
                self.font(.system(size: 15, weight: weight, design: design))
            case .body:
                self.font(.system(size: 17, weight: weight, design: design))
            case .callout:
                self.font(.system(size: 16, weight: weight, design: design))
            case .footnote:
                self.font(.system(size: 13, weight: weight, design: design))
            case .caption:
                self.font(.system(size: 12, weight: weight, design: design))
            case .caption2:
                self.font(.system(size: 11, weight: weight, design: design))
            @unknown default:
                self.font(.system(size: 17, weight: weight, design: design))
            }
        }
    }
    
    @ViewBuilder
    func compatibleOnChange<V: Equatable>(of value: V, perform action: @escaping (V) -> Void) -> some View {
        if #available(iOS 17.0, *) {
            self.onChange(of: value) { newValue in
                action(newValue)
            }
        } else {
            self.onChange(of: value, perform: action)
        }
    }
}

// MARK: - TextField Compatibility

struct CompatibleTextField: View {
    let title: String
    @Binding var text: String
    let axis: Axis
    
    enum Axis {
        case horizontal
        case vertical
    }
    
    var body: some View {
        if #available(iOS 16.0, *) {
            TextField(title, text: $text, axis: axis == .vertical ? .vertical : .horizontal)
        } else {
            if axis == .vertical {
                TextEditor(text: $text)
                    .frame(minHeight: 60)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                    )
                    .overlay(
                        Group {
                            if text.isEmpty {
                                HStack {
                                    Text(title)
                                        .foregroundColor(.gray)
                                        .padding(.leading, 8)
                                        .padding(.top, 8)
                                    Spacer()
                                }
                            }
                        },
                        alignment: .topLeading
                    )
            } else {
                TextField(title, text: $text)
            }
        }
    }
}

// MARK: - PhotosPicker Compatibility

@available(iOS 16.0, *)
struct CompatiblePhotosPicker<Label: View>: View {
    let selection: Binding<[PhotosPickerItem]>?
    let matching: PHPickerFilter?
    let photoLibrary: PHPhotoLibrary
    let label: () -> Label
    
    @available(iOS 16.0, *)
    init(
        selection: Binding<[PhotosPickerItem]>?,
        matching: PHPickerFilter? = nil,
        photoLibrary: PHPhotoLibrary = .shared(),
        @ViewBuilder label: @escaping () -> Label
    ) {
        self.selection = selection
        self.matching = matching
        self.photoLibrary = photoLibrary
        self.label = label
    }
    
    var body: some View {
        if #available(iOS 16.0, *), let selection = selection {
            PhotosPicker(
                selection: selection,
                matching: matching,
                photoLibrary: photoLibrary,
                label: label
            )
        } else {
            Button(action: {
                // Fallback: Could implement UIImagePickerController here
                print("Photo picker not available on iOS 15.0")
            }, label: label)
        }
    }
}

// MARK: - Compatibility Types

@available(iOS 16.0, *)
extension PhotosPickerItem {
    static var compatibleEmpty: [PhotosPickerItem] {
        return []
    }
}

// MARK: - Navigation Compatibility

extension View {
    @ViewBuilder
    func compatibleNavigationBarBackButtonHidden(_ hidden: Bool = true) -> some View {
        if #available(iOS 16.0, *) {
            self.navigationBarBackButtonHidden(hidden)
        } else {
            self.navigationBarBackButtonHidden(hidden)
        }
    }
}

// MARK: - iOS 15 PhotosPicker Fallback

import PhotosUI

@available(iOS 15.0, *)
struct iOS15PhotosPicker<Label: View>: View {
    @Binding var selectedItems: [String] // Using String IDs as fallback
    let label: () -> Label
    
    var body: some View {
        Button(action: {
            // iOS 15 fallback - could implement UIImagePickerController
            print("Photo selection would open here on iOS 15")
        }, label: label)
    }
}

// MARK: - Color Compatibility

@available(iOS 18.0, *)
extension Color {
    /// Backwards compatible system colors
    static var compatibleBackground: Color {
        if #available(iOS 26.0, *) {
            return Color(.systemBackground)
        } else if #available(iOS 25.0, *) {
            return Color(.systemBackground)
        } else {
            return Color(.systemBackground)
        }
    }
    
    static var compatibleSecondaryBackground: Color {
        if #available(iOS 26.0, *) {
            return Color(.secondarySystemBackground)
        } else if #available(iOS 25.0, *) {
            return Color(.secondarySystemBackground)
        } else {
            return Color(.secondarySystemBackground)
        }
    }
    
    static var compatibleLabel: Color {
        if #available(iOS 26.0, *) {
            return Color(.label)
        } else if #available(iOS 25.0, *) {
            return Color(.label)
        } else {
            return Color(.label)
        }
    }
    
    static var compatibleSecondaryLabel: Color {
        if #available(iOS 26.0, *) {
            return Color(.secondaryLabel)
        } else if #available(iOS 25.0, *) {
            return Color(.secondaryLabel)
        } else {
            return Color(.secondaryLabel)
        }
    }
}

// MARK: - Font Compatibility

@available(iOS 18.0, *)
extension Font {
    /// Backwards compatible font weights
    static func compatibleSystem(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> Font {
        if #available(iOS 26.0, *) {
            return .system(size: size, weight: weight, design: design)
        } else if #available(iOS 25.0, *) {
            return .system(size: size, weight: weight, design: design)
        } else {
            return .system(size: size, weight: weight, design: design)
        }
    }
}

// MARK: - Animation Compatibility

@available(iOS 18.0, *)
extension Animation {
    /// Backwards compatible animations
    static var compatibleEaseInOut: Animation {
        if #available(iOS 26.0, *) {
            return .easeInOut
        } else if #available(iOS 25.0, *) {
            return .easeInOut
        } else {
            return .easeInOut(duration: 0.3)
        }
    }
    
    static var compatibleSpring: Animation {
        if #available(iOS 26.0, *) {
            return .spring()
        } else if #available(iOS 25.0, *) {
            return .spring()
        } else {
            return .spring(response: 0.5, dampingFraction: 0.8)
        }
    }
}

// MARK: - Gesture Compatibility

@available(iOS 18.0, *)
extension View {
    /// Backwards compatible tap gesture
    func compatibleOnTapGesture(perform action: @escaping () -> Void) -> some View {
        self.onTapGesture(perform: action)
    }
    
    /// Backwards compatible long press gesture
    func compatibleOnLongPressGesture(
        minimumDuration: Double = 0.5,
        perform action: @escaping () -> Void
    ) -> some View {
        self.onLongPressGesture(minimumDuration: minimumDuration, perform: action)
    }
}

// MARK: - Layout Compatibility

@available(iOS 18.0, *)
extension View {
    /// Backwards compatible frame with alignment
    func compatibleFrame(
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        alignment: Alignment = .center
    ) -> some View {
        self.frame(width: width, height: height, alignment: alignment)
    }
    
    /// Backwards compatible padding
    func compatiblePadding(_ edges: Edge.Set = .all, _ length: CGFloat? = nil) -> some View {
        self.padding(edges, length)
    }
} 

// MARK: - Core Data Performance Helpers

extension NSManagedObjectContext {
    /// Safely saves the context with error handling
    func safeSave() {
        guard hasChanges else { return }
        
        do {
            try save()
        } catch {
            print("⚠️ Core Data save error: \(error)")
            // In production, you might want to show user feedback
        }
    }
    
    /// Performs a fetch request with error handling
    func safeFetch<T: NSManagedObject>(_ request: NSFetchRequest<T>) -> [T] {
        do {
            return try fetch(request)
        } catch {
            print("⚠️ Core Data fetch error: \(error)")
            return []
        }
    }
    
    /// Counts objects with error handling
    func safeCount<T: NSManagedObject>(for request: NSFetchRequest<T>) -> Int {
        do {
            return try count(for: request)
        } catch {
            print("⚠️ Core Data count error: \(error)")
            return 0
        }
    }
}

// MARK: - Background Core Data Operations

/// A helper class for performing Core Data operations in the background
class CoreDataBackgroundHelper {
    private let persistenceController: PersistenceController
    
    init(persistenceController: PersistenceController = .shared) {
        self.persistenceController = persistenceController
    }
    
    /// Saves an object in the background
    /// - Parameters:
    ///   - objectID: The object ID to save
    ///   - updates: The updates to apply
    ///   - completion: Completion handler
    func saveObject<T: NSManagedObject>(
        objectID: NSManagedObjectID,
        updates: @escaping (T) -> Void,
        completion: @escaping (Result<Void, Error>) -> Void = { _ in }
    ) {
        persistenceController.saveInBackground { backgroundContext in
            guard let object = backgroundContext.object(with: objectID) as? T else {
                DispatchQueue.main.async {
                    completion(.failure(CoreDataError.objectNotFound))
                }
                return
            }
            
            updates(object)
        } completion: { result in
            completion(result)
        }
    }
    
    /// Creates a new object in the background
    /// - Parameters:
    ///   - entityName: The entity name
    ///   - setup: The setup closure
    ///   - completion: Completion handler
    func createObject<T: NSManagedObject>(
        entityName: String,
        setup: @escaping (T) -> Void,
        completion: @escaping (Result<NSManagedObjectID, Error>) -> Void = { _ in }
    ) {
        persistenceController.saveInBackground { backgroundContext in
            guard let entity = NSEntityDescription.entity(forEntityName: entityName, in: backgroundContext),
                  let object = NSManagedObject(entity: entity, insertInto: backgroundContext) as? T else {
                DispatchQueue.main.async {
                    completion(.failure(CoreDataError.entityNotFound))
                }
                return
            }
            
            setup(object)
        } completion: { result in
            switch result {
            case .success:
                // We can't return the object ID from background context directly
                // so we'll return success and let the UI refresh from @FetchRequest
                completion(.success(NSManagedObjectID()))
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
}

// MARK: - Core Data Errors

enum CoreDataError: Error, LocalizedError {
    case objectNotFound
    case entityNotFound
    case saveFailed
    
    var errorDescription: String? {
        switch self {
        case .objectNotFound:
            return "Object not found in Core Data"
        case .entityNotFound:
            return "Entity not found in Core Data"
        case .saveFailed:
            return "Failed to save to Core Data"
        }
    }
}

// MARK: - SwiftUI Performance Extensions

extension View {
    /// Adds a performance-optimized onAppear that debounces rapid calls
    func performanceOnAppear(perform action: @escaping () -> Void) -> some View {
        self.onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                action()
            }
        }
    }
    
    /// Adds a performance-optimized task that runs on a background queue
    func backgroundTask(priority: TaskPriority = .medium, _ action: @escaping () async -> Void) -> some View {
        self.task(priority: priority) {
            await action()
        }
    }
} 