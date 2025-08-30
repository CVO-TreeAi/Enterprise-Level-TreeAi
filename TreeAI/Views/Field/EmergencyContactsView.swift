import SwiftUI

struct EmergencyContactsView: View {
    @Environment(\.presentationMode) var presentationMode
    
    private let emergencyContacts = EmergencyContact.allContacts
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                emergencyHeader
                
                // Content
                ScrollView {
                    VStack(spacing: 16) {
                        // Emergency Instructions
                        emergencyInstructionsCard
                        
                        // Emergency Contacts List
                        contactsSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 100)
                }
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Emergency Contacts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.treeGreenLight)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
    
    private var emergencyHeader: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.statusError)
                    .font(.title2)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Emergency Contacts")
                        .font(.title2)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                    
                    Text("Critical contact information")
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                }
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 20)
        }
        .background(Color.statusError.opacity(0.1))
    }
    
    private var emergencyInstructionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.blue)
                    .font(.title3)
                
                Text("Emergency Protocol")
                    .font(.headline)
                    .foregroundColor(.textPrimary)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("1. Call 911 for life-threatening emergencies")
                    .font(.subheadline)
                    .foregroundColor(.textPrimary)
                
                Text("2. Contact office immediately after emergency services")
                    .font(.subheadline)
                    .foregroundColor(.textPrimary)
                
                Text("3. Secure the scene and provide first aid if trained")
                    .font(.subheadline)
                    .foregroundColor(.textPrimary)
                
                Text("4. Document everything and preserve evidence")
                    .font(.subheadline)
                    .foregroundColor(.textPrimary)
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.blue.opacity(0.3), lineWidth: 1))
        )
    }
    
    private var contactsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Emergency Contacts")
                .font(.headline)
                .foregroundColor(.textPrimary)
            
            VStack(spacing: 8) {
                ForEach(emergencyContacts, id: \.id) { contact in
                    EmergencyContactCard(contact: contact)
                }
            }
        }
    }
}

struct EmergencyContactCard: View {
    let contact: EmergencyContact
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: contact.icon)
                    .foregroundColor(contact.priority.color)
                    .font(.title2)
                    .frame(width: 40)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(contact.name)
                        .font(.headline)
                        .compatibleFontWeight(.semibold)
                        .foregroundColor(.textPrimary)
                    
                    Text(contact.role)
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    
                    if let description = contact.description {
                        Text(description)
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                    }
                }
                
                Spacer()
                
                VStack(spacing: 4) {
                    Text(contact.priority.rawValue)
                        .font(.caption)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(contact.priority.color)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(contact.priority.color.opacity(0.2))
                        .cornerRadius(8)
                }
            }
            
            // Contact Methods
            VStack(spacing: 8) {
                if let phone = contact.phoneNumber {
                    ContactMethodRow(
                        icon: "phone.fill",
                        label: "Phone",
                        value: phone,
                        action: { callNumber(phone) }
                    )
                }
                
                if let mobile = contact.mobileNumber {
                    ContactMethodRow(
                        icon: "iphone",
                        label: "Mobile",
                        value: mobile,
                        action: { callNumber(mobile) }
                    )
                }
                
                if let email = contact.email {
                    ContactMethodRow(
                        icon: "envelope.fill",
                        label: "Email",
                        value: email,
                        action: { sendEmail(email) }
                    )
                }
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(contact.priority.color.opacity(0.3), lineWidth: 1))
        )
    }
    
    private func callNumber(_ number: String) {
        if let url = URL(string: "tel:\(number.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: "").replacingOccurrences(of: "(", with: "").replacingOccurrences(of: ")", with: ""))") {
            UIApplication.shared.open(url)
        }
    }
    
    private func sendEmail(_ email: String) {
        if let url = URL(string: "mailto:\(email)") {
            UIApplication.shared.open(url)
        }
    }
}

struct ContactMethodRow: View {
    let icon: String
    let label: String
    let value: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.treeGreenLight)
                    .font(.subheadline)
                    .frame(width: 20)
                
                Text(label)
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                    .frame(width: 60, alignment: .leading)
                
                Text(value)
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.textSecondary)
                    .font(.caption)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.treeGreenLight.opacity(0.05))
            .cornerRadius(8)
        }
    }
}

// MARK: - Supporting Models

struct EmergencyContact {
    let id = UUID()
    let name: String
    let role: String
    let description: String?
    let phoneNumber: String?
    let mobileNumber: String?
    let email: String?
    let priority: Priority
    let icon: String
    
    enum Priority: String {
        case critical = "Critical"
        case high = "High"
        case normal = "Normal"
        
        var color: Color {
            switch self {
            case .critical: return .statusError
            case .high: return .statusWarning
            case .normal: return .treeGreenLight
            }
        }
    }
    
    static let allContacts = [
        EmergencyContact(
            name: "Emergency Services",
            role: "911",
            description: "Life-threatening emergencies only",
            phoneNumber: "911",
            mobileNumber: nil,
            email: nil,
            priority: .critical,
            icon: "cross.case.fill"
        ),
        EmergencyContact(
            name: "Office Manager",
            role: "TreeAI Operations",
            description: "Primary emergency contact for company incidents",
            phoneNumber: "(555) 123-4567",
            mobileNumber: "(555) 987-6543",
            email: "emergency@treeai.com",
            priority: .critical,
            icon: "building.2.fill"
        ),
        EmergencyContact(
            name: "Safety Manager",
            role: "Safety & Risk",
            description: "Safety incidents and hazard reporting",
            phoneNumber: "(555) 234-5678",
            mobileNumber: "(555) 876-5432",
            email: "safety@treeai.com",
            priority: .high,
            icon: "shield.fill"
        ),
        EmergencyContact(
            name: "Equipment Dispatch",
            role: "Equipment Support",
            description: "Equipment breakdowns and emergency repairs",
            phoneNumber: "(555) 345-6789",
            mobileNumber: "(555) 765-4321",
            email: "dispatch@treeai.com",
            priority: .high,
            icon: "wrench.and.screwdriver.fill"
        ),
        EmergencyContact(
            name: "Field Supervisor",
            role: "Operations Supervisor",
            description: "Field operations and crew coordination",
            phoneNumber: "(555) 456-7890",
            mobileNumber: "(555) 654-3210",
            email: "supervisor@treeai.com",
            priority: .normal,
            icon: "person.2.fill"
        )
    ]
} 