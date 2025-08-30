import SwiftUI
import CoreData

// MARK: - Employee UI Components

// MARK: - Employee Avatar Component
struct EmployeeAvatar: View {
    let employee: Employee
    let size: CGFloat
    
    init(employee: Employee, size: CGFloat = 48) {
        self.employee = employee
        self.size = size
    }
    
    var body: some View {
        ZStack {
            Circle()
                .fill(Color.blue.opacity(0.1))
                .frame(width: size, height: size)
            
            Image(systemName: "person.fill")
                .foregroundColor(.blue)
                .font(.system(size: size * 0.4, weight: .medium))
        }
    }
}

// MARK: - Employee Status Badge
struct EmployeeStatusBadge: View {
    let employee: Employee
    
    var body: some View {
        HStack(spacing: 4) {
            if employee.isActive {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                Text("Active")
                    .foregroundColor(.green)
            } else {
                Image(systemName: "pause.circle.fill")
                    .foregroundColor(.orange)
                Text("Inactive")
                    .foregroundColor(.orange)
            }
        }
        .font(.caption)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Employee Selection Card (Alternative version for other views)
struct EmployeeCard: View {
    let employee: Employee
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                EmployeeAvatar(employee: employee, size: 50)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(employee.fullName)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(employee.position)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        Text(String(format: "$%.2f/%@", employee.payRate, employee.payType))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        if !employee.isActive {
                            EmployeeStatusBadge(employee: employee)
                        }
                    }
                }
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.title2)
                }
            }
            .padding(12)
            .background(isSelected ? Color.blue.opacity(0.1) : Color.gray.opacity(0.05))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.blue : Color.gray.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Employee Selection Row (compact version)
struct EmployeeSelectionRow: View {
    let employee: Employee
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                EmployeeAvatar(employee: employee, size: 40)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(employee.fullName)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(employee.position)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text(String(format: "$%.0f/%@", employee.payRate, employee.payType))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.title3)
                    }
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(isSelected ? Color.blue.opacity(0.1) : Color.clear)
            .cornerRadius(8)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Employee Info Card
struct EmployeeInfoCard: View {
    let employee: Employee
    let showDetails: Bool
    
    init(employee: Employee, showDetails: Bool = false) {
        self.employee = employee
        self.showDetails = showDetails
    }
    
    var body: some View {
        HStack(spacing: 12) {
            EmployeeAvatar(employee: employee)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(employee.fullName)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    if !employee.isActive {
                        EmployeeStatusBadge(employee: employee)
                    }
                }
                
                Text(employee.position)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack {
                    if !employee.email.isEmpty {
                        Text(employee.email)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Text(String(format: "$%.2f/%@", employee.payRate, employee.payType))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if showDetails && !employee.phoneNumber.isEmpty {
                    HStack {
                        Image(systemName: "phone")
                            .foregroundColor(.secondary)
                            .font(.caption)
                        Text(employee.phoneNumber)
                            .font(.caption)
                            .foregroundColor(.primary)
                    }
                }
            }
        }
        .padding(12)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: - Employee Picker Button
struct EmployeePickerButton: View {
    let selectedEmployee: Employee?
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                if let employee = selectedEmployee {
                    EmployeeAvatar(employee: employee, size: 40)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(employee.fullName)
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Text(employee.position)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Text(String(format: "$%.0f/%@", employee.payRate, employee.payType))
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "person.badge.plus")
                            .foregroundColor(.blue)
                            .font(.title3)
                        
                        Text("Select Employee")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                }
            }
            .padding(16)
            .background(Color.gray.opacity(0.05))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(selectedEmployee != nil ? Color.blue : Color.gray.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
} 