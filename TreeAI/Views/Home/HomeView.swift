import SwiftUI
import CoreData

// TreeAi Logo Component (using actual logo asset)
struct TreeAiLogo: View {
    let size: CGFloat
    
    init(size: CGFloat = 60) {
        self.size = size
    }
    
    var body: some View {
        // Use the actual TreeAI logo image (no additional text needed)
        Image("treeaiLOGO")
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
    }
}

// Upward-pointing chevron shape matching TreeAi logo
struct ChevronUp: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        let width = rect.width
        let height = rect.height
        let strokeWidth = width * 0.12
        
        // Start at bottom left
        path.move(to: CGPoint(x: 0, y: height))
        
        // Go to top center
        path.addLine(to: CGPoint(x: width / 2, y: 0))
        
        // Go to bottom right
        path.addLine(to: CGPoint(x: width, y: height))
        
        // Inner stroke - bottom right inner
        path.addLine(to: CGPoint(x: width - strokeWidth, y: height - strokeWidth * 0.8))
        
        // Inner stroke - top center inner
        path.addLine(to: CGPoint(x: width / 2, y: strokeWidth))
        
        // Inner stroke - bottom left inner
        path.addLine(to: CGPoint(x: strokeWidth, y: height - strokeWidth * 0.8))
        
        // Close the path
        path.closeSubpath()
        
        return path
    }
}

struct HomeView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var coreDataWorking = true
    @State private var showingProfile = false
    
    // Fetch current company
    @FetchRequest(
        entity: Company.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \Company.name, ascending: true)]
    ) private var companies: FetchedResults<Company>
    
    // Fetch current user
    @FetchRequest(
        entity: User.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \User.fullName, ascending: true)]
    ) private var users: FetchedResults<User>
    
    private var currentCompany: Company? {
        companies.first
    }
    
    private var currentUser: User? {
        users.first
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header with Logo
                VStack(spacing: 20) {
                    TreeAiLogo(size: 80)
                }
                .padding(.top, 20)
                
                if !coreDataWorking {
                    // Show fallback UI when Core Data isn't working
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.statusWarning)
                        
                        Text("Core Data Setup Required")
                            .font(.headline)
                            .foregroundColor(.textPrimary)
                        
                        Text("The app is running but needs Core Data model configuration. Please check the .xcdatamodeld file.")
                            .font(.body)
                            .foregroundColor(.textSecondary)
                            .multilineTextAlignment(.center)
                        
                        Button(action: { testCoreDataConnection() }) {
                            CustomButton(
                                title: "Retry Connection",
                                icon: "arrow.clockwise",
                                style: .primary
                            )
                        }
                    }
                    .padding()
                    .background(Color.cardBackground)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.statusWarning, lineWidth: 1)
                    )
                } else {
                    // Main Sections
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 16) {
                        
                        NavigationLink(destination: ProposalListView()) {
                            DashboardCard(
                                icon: "doc.text.fill",
                                title: "Proposals",
                                subtitle: "Forestry mulching quotes",
                                color: .treeGreenLight
                            )
                        }
                        
                        NavigationLink(destination: ProjectListView()) {
                            DashboardCard(
                                icon: "folder.fill",
                                title: "Projects",
                                subtitle: "Manage active projects",
                                color: .statusInfo
                            )
                        }
                        
                        NavigationLink(destination: GlobalSitePlanningView()) {
                            DashboardCard(
                                icon: "map.fill",
                                title: "Site Planning",
                                subtitle: "Mark locations, areas & notes",
                                color: .green
                            )
                        }
                        
                        NavigationLink(destination: OperationsDashboardView()) {
                            DashboardCard(
                                icon: "gearshape.2.fill",
                                title: "Operations",
                                subtitle: "Team, equipment & loadouts",
                                color: .blue
                            )
                        }
                        
                        // Field Operations temporarily disabled
                        // NavigationLink(destination: FieldDashboardView()) {
                        //     DashboardCard(
                        //         icon: "location.fill",
                        //         title: "Field Operations",
                        //         subtitle: "Live crew status",
                        //         color: .cyan
                        //     )
                        // }
                        
                        NavigationLink(destination: LogWeightView()) {
                            DashboardCard(
                                icon: "scalemass.fill",
                                title: "LogWeight",
                                subtitle: "Calculate log weights",
                                color: .orange
                            )
                        }
                        
                        Button(action: { showingProfile = true }) {
                            DashboardCard(
                                icon: "person.crop.circle.fill",
                                title: "Profile",
                                subtitle: "Account & business settings",
                                color: .purple
                            )
                        }
                    }
                }
                
                Spacer()
            }
            .padding(.horizontal)
        }
        .navigationTitle("Dashboard")
        .background(Color.appBackground)
        .onAppear {
            testCoreDataConnection()
            logCompanyInfo()
        }
        .sheet(isPresented: $showingProfile) {
            ProfileView()
        }
    }
    
    private func testCoreDataConnection() {
        // Perform Core Data test in background to avoid main thread I/O
        PersistenceController.shared.performBackgroundTask { backgroundContext in
            let request = NSFetchRequest<Project>(entityName: "Project")
            request.fetchLimit = 1
            let count = backgroundContext.safeCount(for: request)
            
            DispatchQueue.main.async {
                if count >= 0 {
                    self.coreDataWorking = true
                    print("✅ Core Data working in HomeView")
                } else {
                    self.coreDataWorking = false
                    print("🔥 Core Data not working in HomeView")
                }
            }
        }
    }
    
    private func logCompanyInfo() {
        if let company = currentCompany {
            print("🏢 Current Company: \(company.name)")
            if let user = currentUser {
                print("👤 Current User: \(user.fullName) (\(user.role))")
            } else {
                print("⚠️ No current user found")
            }
        } else {
            print("⚠️ No company found - user may need to complete onboarding")
        }
    }
}

struct DashboardCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 28))
                .foregroundColor(color)
                .frame(height: 32)
            
            VStack(spacing: 3) {
                Text(title)
                    .font(.subheadline)
                    .compatibleFontWeight(.semibold)
                    .foregroundColor(.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 110)
        .padding(.horizontal, 12)
        .padding(.vertical, 16)
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.borderGray, lineWidth: 1)
        )
    }
}

#Preview {
    NavigationView {
        HomeView()
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 