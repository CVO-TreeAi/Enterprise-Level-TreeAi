import SwiftUI
import CoreData

struct ProfileView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \UserProfile.createdAt, ascending: true)]
    ) private var userProfiles: FetchedResults<UserProfile>
    
    @State private var showingEditProfile = false
    @State private var showingBusinessSettings = false
    
    @FetchRequest(
        entity: Company.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \Company.name, ascending: true)]
    ) private var companies: FetchedResults<Company>
    
    @FetchRequest(
        entity: User.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \User.fullName, ascending: true)]
    ) private var users: FetchedResults<User>
    
    @State private var needsInitialization = true
    
    // Get or create user profile
    private var userProfile: UserProfile? {
        return userProfiles.first
    }
    
    private var currentCompany: Company? {
        companies.first
    }
    
    private var currentUser: User? {
        users.first
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                
                // Profile Header
                profileHeaderView
                
                // Account Management Section
                accountManagementSection
                
                // Business Settings Section
                businessSettingsSection
                
                // App Settings Section
                appSettingsSection
                
                Spacer()
            }
            .padding()
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.large)
        .navigationBarItems(
            leading: Button("Close") {
                presentationMode.wrappedValue.dismiss()
            },
            trailing: Button("Edit") {
                if userProfile != nil {
                    showingEditProfile = true
                }
            }
        )
        .onAppear {
            initializeProfileIfNeeded()
        }
        .sheet(isPresented: $showingEditProfile) {
            if let profile = userProfile {
                EditProfileView(userProfile: profile)
            }
        }
        .sheet(isPresented: $showingBusinessSettings) {
            if let profile = userProfile, let settings = profile.businessSettings {
                BusinessSettingsView(businessSettings: settings)
            }
        }
        .preferredColorScheme(.dark)
    }
    
    private func initializeProfileIfNeeded() {
        guard needsInitialization, userProfile == nil else { return }
        
        // Create profile from existing company/user data
        let profile = UserProfile(context: viewContext)
        profile.id = UUID()
        
        if let company = currentCompany, let user = currentUser {
            profile.firstName = user.fullName.components(separatedBy: " ").first ?? "User"
            profile.lastName = user.fullName.components(separatedBy: " ").dropFirst().joined(separator: " ").isEmpty ? "Name" : user.fullName.components(separatedBy: " ").dropFirst().joined(separator: " ")
            profile.email = user.email
            profile.companyName = company.name
            profile.createdAt = Date()
        } else {
            profile.firstName = "User"
            profile.lastName = "Name"
            profile.email = "user@example.com"
        }
        
        profile.createdAt = Date()
        
        // Create simplified business settings (no default rates - loadouts only!)
        let settings = BusinessSettings(context: viewContext)
        settings.id = UUID()
        settings.billingTypeRaw = "hourly"
        settings.markupPercentage = 300.0 // 3x multiplier (300% = 3x)
        settings.taxRate = 8.5
        settings.currency = "USD"
        settings.createdAt = Date()
        
        profile.businessSettings = settings
        
        do {
            try viewContext.save()
            needsInitialization = false
        } catch {
            print("Error creating profile: \(error)")
        }
    }
    
    // MARK: - Profile Header
    
    private var profileHeaderView: some View {
        HStack(spacing: 16) {
            // Avatar
            Circle()
                .fill(Color.treeGreenLight)
                .frame(width: 80, height: 80)
                .overlay(
                    Text(avatarInitials)
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(displayName)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.textPrimary)
                
                if let companyName = displayCompanyName, !companyName.isEmpty {
                    Text(companyName)
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                Text(displayEmail)
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                    .truncationMode(.tail)
            }
            
            Spacer()
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // Helper computed properties for display
    private var avatarInitials: String {
        if let profile = userProfile {
            return String(profile.firstName.prefix(1) + profile.lastName.prefix(1))
        } else if let company = currentCompany {
            return String(company.name.prefix(2).uppercased())
        } else {
            return "UN"
        }
    }
    
    private var displayName: String {
        if let profile = userProfile {
            return profile.fullName
        } else if let user = currentUser {
            return user.fullName
        } else {
            return "User Name"
        }
    }
    
    private var displayCompanyName: String? {
        // Always prioritize current logged-in company data
        if let company = currentCompany {
            return company.name
        } else if let profile = userProfile {
            return profile.companyName
        } else {
            return nil
        }
    }
    
    private var displayEmail: String {
        if let profile = userProfile {
            return profile.email
        } else if let user = currentUser {
            return user.email
        } else {
            return "user@example.com"
        }
    }
    
    // MARK: - Account Management Section
    
    private var accountManagementSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Account Management")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 8) {
                ProfileMenuItem(
                    icon: "person.fill",
                    title: "Edit Profile",
                    subtitle: "Update personal information",
                    action: { 
                        if userProfile != nil {
                            showingEditProfile = true 
                        }
                    }
                )
                
                ProfileMenuItem(
                    icon: "envelope.fill",
                    title: "Change Email",
                    subtitle: displayEmail,
                    action: { 
                        if userProfile != nil {
                            showingEditProfile = true 
                        }
                    }
                )
                
                if let profile = userProfile, let phone = profile.phone, !phone.isEmpty {
                    ProfileMenuItem(
                        icon: "phone.fill",
                        title: "Phone Number",
                        subtitle: phone,
                        action: { showingEditProfile = true }
                    )
                }
                
                if let profile = userProfile, let address = profile.fullAddress, !address.isEmpty {
                    ProfileMenuItem(
                        icon: "location.fill",
                        title: "Address",
                        subtitle: address,
                        action: { showingEditProfile = true }
                    )
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // MARK: - Business Settings Section
    
    private var businessSettingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Business Settings")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 8) {
                ProfileMenuItem(
                    icon: "dollarsign.circle.fill",
                    title: "Billing Settings",
                    subtitle: "Configure billing preferences",
                    action: { 
                        if userProfile?.businessSettings != nil {
                            showingBusinessSettings = true 
                        }
                    }
                )
                
                if let profile = userProfile, let businessSettings = profile.businessSettings {
                    ProfileMenuItem(
                        icon: "chart.bar.fill",
                        title: "Billing Type",
                        subtitle: businessSettings.billingType.displayName,
                        action: { showingBusinessSettings = true }
                    )
                    
                    ProfileMenuItem(
                        icon: "multiply.circle.fill",
                        title: "Cost Multiplier",
                        subtitle: String(format: "%.2fx", businessSettings.markupPercentage / 100.0),
                        action: { showingBusinessSettings = true }
                    )
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // MARK: - App Settings Section
    
    private var appSettingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("App Settings")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 8) {
                ProfileMenuItem(
                    icon: "bell.fill",
                    title: "Notifications",
                    subtitle: "Manage notification preferences",
                    action: { }
                )
                
                ProfileMenuItem(
                    icon: "shield.fill",
                    title: "Privacy & Security",
                    subtitle: "Data protection settings",
                    action: { }
                )
                
                ProfileMenuItem(
                    icon: "questionmark.circle.fill",
                    title: "Help & Support",
                    subtitle: "Get help and contact support",
                    action: { }
                )
                
                ProfileMenuItem(
                    icon: "info.circle.fill",
                    title: "About",
                    subtitle: "App version and information",
                    action: { }
                )
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
}

// MARK: - Profile Menu Item

struct ProfileMenuItem: View {
    let icon: String
    let title: String
    let subtitle: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundColor(.treeGreenLight)
                    .font(.system(size: 20, weight: .medium))
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.textSecondary)
                    .font(.system(size: 14, weight: .medium))
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(Color.gray.opacity(0.2))
            .cornerRadius(8)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    ProfileView()
} 