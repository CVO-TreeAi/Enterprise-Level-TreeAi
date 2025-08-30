import SwiftUI
import CoreData

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingErrorAlert = false
    @State private var errorMessage = ""
    
    // Detect if running on iPad
    private var isIPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
    
    var body: some View {
        TabView {
            NavigationWrapper {
                HomeView()
            }
            .tabItem {
                Image(systemName: "house.fill")
                Text("Home")
            }
            .tag(0)
            
            NavigationWrapper {
                ProjectListView()
            }
            .tabItem {
                Image(systemName: "folder.fill")
                Text("Projects")
            }
            .tag(1)
            
            NavigationWrapper {
                CustomerDashboardView()
            }
            .tabItem {
                Image(systemName: "person.3.fill")
                Text("Customers")
            }
            .tag(2)
            
            NavigationWrapper {
                OperationsDashboardView()
            }
            .tabItem {
                Image(systemName: "gearshape.2.fill")
                Text("Operations")
            }
            .tag(3)
        }
        .accentColor(.treeGreenLight)
        .preferredColorScheme(.dark)
        .onAppear {
            setupTabBarAppearance()
            testCoreDataConnection()
        }
        .alert("Core Data Error", isPresented: $showingErrorAlert) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }
    
    private func setupTabBarAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Color.cardBackground)
        
        // Selected tab color
        appearance.stackedLayoutAppearance.selected.iconColor = UIColor(Color.treeGreenLight)
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = [
            .foregroundColor: UIColor(Color.treeGreenLight)
        ]
        
        // Normal tab color
        appearance.stackedLayoutAppearance.normal.iconColor = UIColor(Color.textSecondary)
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [
            .foregroundColor: UIColor(Color.textSecondary)
        ]
        
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
    
    private func testCoreDataConnection() {
        do {
            let request = NSFetchRequest<NSFetchRequestResult>(entityName: "Employee")
            let _ = try viewContext.count(for: request)
            print("✅ Core Data connection successful")
        } catch {
            print("🔥 Core Data test failed: \(error)")
            errorMessage = "Core Data is not properly configured: \(error.localizedDescription)"
            showingErrorAlert = true
        }
    }
}

// MARK: - Navigation Wrapper for iPad Compatibility
struct NavigationWrapper<Content: View>: View {
    let content: () -> Content
    
    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }
    
    var body: some View {
        if #available(iOS 16.0, *) {
            // Use NavigationStack for iOS 16+ (works on both iPhone and iPad)
            NavigationStack {
                content()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        } else {
            // Force StackNavigationViewStyle for both iPhone AND iPad
            // This prevents the sidebar layout on iPad
            NavigationView {
                content()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .navigationViewStyle(StackNavigationViewStyle())
        }
    }
}

#Preview {
    ContentView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 