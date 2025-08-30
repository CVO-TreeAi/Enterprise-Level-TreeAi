import SwiftUI
import CoreData

struct CompanySetupView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var setupType: SetupType = .createNew
    @State private var companyName = ""
    @State private var userEmail = ""
    @State private var userFullName = ""
    @State private var inviteCode = ""
    @State private var isLoading = false
    @State private var showingError = false
    @State private var errorMessage = ""
    
    enum SetupType: String, CaseIterable {
        case createNew = "create"
        case joinExisting = "join"
        
        var displayName: String {
            switch self {
            case .createNew: return "Create New Company"
            case .joinExisting: return "Join Existing Company"
            }
        }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 16) {
                        Image(systemName: "building.2.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.treeGreenLight)
                        
                        Text("Welcome to TreeAI")
                            .font(.largeTitle)
                            .compatibleFontWeight(.bold)
                            .foregroundColor(.textPrimary)
                        
                        Text("Set up your tree service company to start collaborating with your team")
                            .font(.subheadline)
                            .foregroundColor(.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 40)
                    
                    // Setup Type Picker
                    Picker("Setup Type", selection: $setupType) {
                        ForEach(SetupType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .accentColor(.treeGreenLight)
                    .padding(.horizontal)
                    
                    // Form Content
                    VStack(spacing: 20) {
                        if setupType == .createNew {
                            createCompanyForm
                        } else {
                            joinCompanyForm
                        }
                        
                        // Action Button
                        Button(action: handleSetup) {
                            HStack {
                                if isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.8)
                                }
                                Text(setupType == .createNew ? "Create Company" : "Join Company")
                                    .compatibleFontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(canProceed ? Color.treeGreenLight : Color.treeGreenLight.opacity(0.3))
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(!canProceed || isLoading)
                        .padding(.horizontal)
                    }
                    .padding(.horizontal)
                    
                    Spacer(minLength: 50)
                }
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Company Setup")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Setup Error", isPresented: $showingError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Form Views
    private var createCompanyForm: some View {
        VStack(spacing: 16) {
            FormCard {
                VStack(spacing: 16) {
                    Text("Company Information")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    CustomTextField(
                        title: "Company Name",
                        text: $companyName,
                        placeholder: "TreeCo Services"
                    )
                }
            }
            
            FormCard {
                VStack(spacing: 16) {
                    Text("Your Information")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    CustomTextField(
                        title: "Your Full Name",
                        text: $userFullName,
                        placeholder: "John Smith"
                    )
                    
                    CustomTextField(
                        title: "Email Address",
                        text: $userEmail,
                        placeholder: "john@treeco.com"
                    )
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                }
            }
            
            InfoCard(
                icon: "info.circle.fill",
                title: "Company Owner",
                message: "As the company owner, you'll have full access to manage employees, projects, and settings."
            )
        }
    }
    
    private var joinCompanyForm: some View {
        VStack(spacing: 16) {
            FormCard {
                VStack(spacing: 16) {
                    Text("Join Company")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    CustomTextField(
                        title: "Invite Code",
                        text: $inviteCode,
                        placeholder: "Enter invite code"
                    )
                    .textCase(.uppercase)
                }
            }
            
            FormCard {
                VStack(spacing: 16) {
                    Text("Your Information")
                        .font(.headline)
                        .foregroundColor(.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    CustomTextField(
                        title: "Your Full Name",
                        text: $userFullName,
                        placeholder: "John Smith"
                    )
                    
                    CustomTextField(
                        title: "Email Address",
                        text: $userEmail,
                        placeholder: "john@treeco.com"
                    )
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                }
            }
            
            InfoCard(
                icon: "person.3.fill",
                title: "Team Member",
                message: "You'll join as a team member. Your role and permissions will be set by your company administrator."
            )
        }
        .onAppear {
            #if DEBUG
            print("🏢 CompanySetupView appeared")
            #endif
        }
    }
    
    // MARK: - Computed Properties
    private var canProceed: Bool {
        if setupType == .createNew {
            return !companyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                   !userFullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                   !userEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                   userEmail.contains("@")
        } else {
            return !inviteCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                   !userFullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                   !userEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                   userEmail.contains("@")
        }
    }
    
    // MARK: - Actions
    private func handleSetup() {
        isLoading = true
        
        // Save to Core Data locally
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            do {
                // Create Company entity in Core Data
                let company = Company(context: viewContext)
                company.id = UUID()
                company.name = companyName.trimmingCharacters(in: .whitespacesAndNewlines)
                company.primaryEmail = userEmail.trimmingCharacters(in: .whitespacesAndNewlines)
                company.isActive = true
                company.createdAt = Date()
                company.updatedAt = Date()
                
                // Create User entity for the current user
                let user = User(context: viewContext)
                user.id = UUID()
                user.fullName = userFullName.trimmingCharacters(in: .whitespacesAndNewlines)
                user.email = userEmail.trimmingCharacters(in: .whitespacesAndNewlines)
                user.role = setupType == .createNew ? "Owner" : "Employee"
                user.isActive = true
                user.createdAt = Date()
                user.updatedAt = Date()
                user.companyId = company.id
                user.company = company
                
                // Save to Core Data
                try viewContext.save()
                
                // Mark onboarding as complete
                UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
                UserDefaults.standard.set(company.id.uuidString, forKey: "currentCompanyId")
                UserDefaults.standard.set(user.id.uuidString, forKey: "currentUserId")
                
                print("📱 Local onboarding completed for: \(userFullName)")
                print("🏢 Company created: \(companyName)")
                print("👤 User role: \(user.role)")
                
                // Notify the app that onboarding is complete
                NotificationCenter.default.post(name: NSNotification.Name("OnboardingCompleted"), object: nil)
                
                isLoading = false
                
            } catch {
                print("❌ Failed to save company data: \(error)")
                errorMessage = "Failed to create company. Please try again."
                showingError = true
                isLoading = false
            }
        }
    }
}

// MARK: - Supporting Views

#Preview {
    CompanySetupView()
} 