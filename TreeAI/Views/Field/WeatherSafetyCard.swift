import SwiftUI

struct WeatherSafetyCard: View {
    @State private var currentWeather: WeatherInfo = WeatherInfo.mockData
    @State private var safetyAlerts: [SafetyAlert] = SafetyAlert.mockAlerts
    
    var body: some View {
        VStack(spacing: 16) {
            // Weather Section
            weatherSection
            
            // Safety Alerts Section
            if !safetyAlerts.isEmpty {
                safetyAlertsSection
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .cornerRadius(12)
    }
    
    private var weatherSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: currentWeather.icon)
                    .foregroundColor(currentWeather.color)
                    .font(.title2)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(currentWeather.condition)
                        .font(.subheadline)
                        .compatibleFontWeight(.medium)
                        .foregroundColor(.textPrimary)
                    
                    Text("\(currentWeather.temperature)°F")
                        .font(.title3)
                        .compatibleFontWeight(.bold)
                        .foregroundColor(.textPrimary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Wind: \(currentWeather.windSpeed) mph")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                    
                    Text("Humidity: \(currentWeather.humidity)%")
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            
            // Work Safety Status
            HStack {
                Circle()
                    .foregroundColor(currentWeather.workSafetyColor)
                    .frame(width: 8, height: 8)
                
                Text(currentWeather.workSafetyStatus)
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(currentWeather.workSafetyColor)
                
                Spacer()
                
                if let advisory = currentWeather.advisory {
                    Text(advisory)
                        .font(.caption)
                        .foregroundColor(.statusWarning)
                }
            }
        }
    }
    
    private var safetyAlertsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.statusWarning)
                    .font(.subheadline)
                
                Text("Safety Alerts")
                    .font(.subheadline)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                Spacer()
            }
            
            VStack(spacing: 6) {
                ForEach(safetyAlerts, id: \.id) { alert in
                    SafetyAlertRow(alert: alert)
                }
            }
        }
        .padding(.top, 8)
        .overlay(
            Rectangle()
                .foregroundColor(Color.borderGray)
                .frame(height: 1),
            alignment: .top
        )
    }
}

struct SafetyAlertRow: View {
    let alert: SafetyAlert
    
    var body: some View {
        HStack {
            Image(systemName: alert.icon)
                .foregroundColor(alert.severity.color)
                .font(.caption)
                .frame(width: 16)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(alert.message)
                    .font(.caption)
                    .compatibleFontWeight(.medium)
                    .foregroundColor(.textPrimary)
                
                if let details = alert.details {
                    Text(details)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                }
            }
            
            Spacer()
            
            Text(alert.severity.rawValue)
                .font(.caption)
                .compatibleFontWeight(.medium)
                .foregroundColor(alert.severity.color)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(alert.severity.color.opacity(0.05))
        .cornerRadius(6)
    }
}

// MARK: - Supporting Models

struct WeatherInfo {
    let condition: String
    let temperature: Int
    let windSpeed: Int
    let humidity: Int
    let icon: String
    let color: Color
    let workSafetyStatus: String
    let workSafetyColor: Color
    let advisory: String?
    
    static var mockData: WeatherInfo {
        WeatherInfo(
            condition: "Partly Cloudy",
            temperature: 72,
            windSpeed: 8,
            humidity: 65,
            icon: "cloud.sun.fill",
            color: .blue,
            workSafetyStatus: "Safe for Tree Work",
            workSafetyColor: .treeGreenLight,
            advisory: nil
        )
    }
}

struct SafetyAlert {
    let id = UUID()
    let message: String
    let details: String?
    let severity: Severity
    let icon: String
    
    enum Severity: String {
        case low = "Low"
        case medium = "Medium"
        case high = "High"
        case critical = "Critical"
        
        var color: Color {
            switch self {
            case .low: return .textSecondary
            case .medium: return .statusWarning
            case .high: return .orange
            case .critical: return .statusError
            }
        }
    }
    
    static var mockAlerts: [SafetyAlert] {
        [
            SafetyAlert(
                message: "High Wind Warning",
                details: "Winds expected to reach 25+ mph this afternoon",
                severity: .medium,
                icon: "wind"
            ),
            SafetyAlert(
                message: "Equipment Maintenance Due",
                details: "Chipper #2 requires 250hr service",
                severity: .low,
                icon: "wrench.and.screwdriver"
            )
        ]
    }
} 