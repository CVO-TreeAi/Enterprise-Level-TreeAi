import SwiftUI
import CoreData

struct EditProfileView: View {
    let userProfile: UserProfile
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) var presentationMode
    
    @State private var firstName: String
    @State private var lastName: String
    @State private var email: String
    @State private var phone: String
    @State private var companyName: String
    @State private var address: String
    @State private var city: String
    @State private var state: String
    @State private var zipCode: String
    
    init(userProfile: UserProfile) {
        self.userProfile = userProfile
        _firstName = State(initialValue: userProfile.firstName)
        _lastName = State(initialValue: userProfile.lastName)
        _email = State(initialValue: userProfile.email)
        _phone = State(initialValue: userProfile.phone ?? "")
        _companyName = State(initialValue: userProfile.companyName ?? "")
        _address = State(initialValue: userProfile.address ?? "")
        _city = State(initialValue: userProfile.city ?? "")
        _state = State(initialValue: userProfile.state ?? "")
        _zipCode = State(initialValue: userProfile.zipCode ?? "")
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    
                    // Avatar Section
                    avatarSection
                    
                    // Personal Information
                    personalInfoSection
                    
                    // Contact Information
                    contactInfoSection
                    
                    // Address Information
                    addressInfoSection
                    
                    Spacer()
                }
                .padding()
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.large)
            .navigationBarItems(
                leading: Button("Cancel") {
                    presentationMode.wrappedValue.dismiss()
                },
                trailing: Button("Save") {
                    saveProfile()
                }
                .foregroundColor(.treeGreenLight)
            )
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Avatar Section
    
    private var avatarSection: some View {
        VStack(spacing: 12) {
            Circle()
                .fill(Color.treeGreenLight)
                .frame(width: 100, height: 100)
                .overlay(
                    Text(String(firstName.prefix(1) + lastName.prefix(1)))
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                )
            
            Button("Change Photo") {
                // TODO: Implement photo picker
            }
            .font(.subheadline)
            .foregroundColor(.treeGreenLight)
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // MARK: - Personal Information Section
    
    private var personalInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Personal Information")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                EditTextField(
                    title: "First Name",
                    placeholder: "Enter first name",
                    text: $firstName,
                    isRequired: true
                )
                
                EditTextField(
                    title: "Last Name",
                    placeholder: "Enter last name",
                    text: $lastName,
                    isRequired: true
                )
                
                EditTextField(
                    title: "Email",
                    placeholder: "Enter email address",
                    text: $email,
                    keyboardType: .emailAddress,
                    isRequired: true
                )
                
                EditTextField(
                    title: "Company Name",
                    placeholder: "Enter company name (optional)",
                    text: $companyName
                )
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // MARK: - Contact Information Section
    
    private var contactInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Contact Information")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.textPrimary)
            
            EditTextField(
                title: "Phone Number",
                placeholder: "Enter phone number",
                text: $phone,
                keyboardType: .phonePad
            )
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // MARK: - Address Information Section
    
    private var addressInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Address Information")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 16) {
                EditTextField(
                    title: "Street Address",
                    placeholder: "Enter street address",
                    text: $address
                )
                
                HStack(spacing: 12) {
                    EditTextField(
                        title: "City",
                        placeholder: "Enter city",
                        text: $city
                    )
                    
                    EditTextField(
                        title: "State",
                        placeholder: "Enter state",
                        text: $state
                    )
                }
                
                EditTextField(
                    title: "Zip Code",
                    placeholder: "Enter zip code",
                    text: $zipCode,
                    keyboardType: .numberPad
                )
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    // MARK: - Helper Methods
    
    private func saveProfile() {
        userProfile.firstName = firstName
        userProfile.lastName = lastName
        userProfile.email = email
        userProfile.phone = phone.isEmpty ? nil : phone
        userProfile.companyName = companyName.isEmpty ? nil : companyName
        userProfile.address = address.isEmpty ? nil : address
        userProfile.city = city.isEmpty ? nil : city
        userProfile.state = state.isEmpty ? nil : state
        userProfile.zipCode = zipCode.isEmpty ? nil : zipCode
        userProfile.updatedAt = Date()
        
        do {
            try viewContext.save()
            presentationMode.wrappedValue.dismiss()
        } catch {
            print("Error saving user profile: \(error)")
        }
    }
    
    private var isFormValid: Bool {
        !firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

// MARK: - Edit Text Field

struct EditTextField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    var isRequired: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                if isRequired {
                    Text("*")
                        .foregroundColor(.red)
                }
                
                Spacer()
            }
            
            TextField(placeholder, text: $text)
                .keyboardType(keyboardType)
                .foregroundColor(.textPrimary)
                .padding()
                .background(Color.gray.opacity(0.2))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.borderGray, lineWidth: 1)
                )
        }
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let profile = UserProfile(context: context)
    profile.id = UUID()
    profile.firstName = "John"
    profile.lastName = "Doe"
    profile.email = "john@example.com"
    profile.createdAt = Date()
    
    return EditProfileView(userProfile: profile)
} 