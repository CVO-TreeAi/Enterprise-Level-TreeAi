import SwiftUI

extension Color {
    // MARK: - Custom Colors
    
    // Primary Colors
    static let accentGreen = Color(red: 0.2, green: 0.8, blue: 0.2)
    static let accentBlue = Color(red: 0.2, green: 0.6, blue: 1.0)
    static let accentOrange = Color(red: 1.0, green: 0.6, blue: 0.2)
    static let treeGreenLight = Color(red: 0.4, green: 0.9, blue: 0.4)
    static let treeGreenDark = Color(red: 0.1, green: 0.6, blue: 0.1)
    
    // Text Colors - Updated for dark mode
    static let textPrimary = Color.white
    static let textSecondary = Color(red: 0.7, green: 0.7, blue: 0.7)
    
    // Background Colors - Updated for dark mode
    static let appBackground = Color.black
    static let cardBackground = Color(red: 0.15, green: 0.15, blue: 0.15)
    static let cardHeaderBackground = Color(red: 0.2, green: 0.2, blue: 0.2)
    
    // Border Colors
    static let borderGray = Color(red: 0.3, green: 0.3, blue: 0.3)
    
    // Status Colors
    static let statusError = Color.red
    static let statusWarning = Color.orange
    static let statusSuccess = Color.green
    static let statusInfo = Color.blue
    
    // Priority Colors
    static let priorityHigh = Color.red
    static let priorityMedium = Color.orange
    static let priorityLow = Color.green
    
    // Equipment Status Colors
    static let equipmentActive = Color.green
    static let equipmentMaintenance = Color.orange
    static let equipmentStandby = Color(red: 0.6, green: 0.6, blue: 0.6)
    static let equipmentRetired = Color(red: 0.5, green: 0.5, blue: 0.5)
    
    /// Convert SwiftUI Color to UIColor for MapKit rendering
    var uiColor: UIColor {
        return UIColor(self)
    }
}

// Extension for priority colors
extension Color {
    static func priorityColor(for priority: String) -> Color {
        switch priority.lowercased() {
        case "high":
            return .priorityHigh
        case "medium":
            return .priorityMedium
        case "low":
            return .priorityLow
        default:
            return .textSecondary
        }
    }
    
    static func statusColor(for status: String) -> Color {
        switch status.lowercased() {
        case "active":
            return .equipmentActive
        case "in maintenance":
            return .equipmentMaintenance
        case "standby":
            return .equipmentStandby
        case "retired", "retired / sold":
            return .equipmentRetired
        default:
            return .textSecondary
        }
    }
} 