import Foundation
import MapKit
import CoreLocation

class TravelTimeCalculator {
    
    static let shared = TravelTimeCalculator()
    
    private init() {}
    
    /// Calculate travel time between two addresses using Apple Maps
    /// @param fromAddress: Business/shop address
    /// @param toAddress: Customer/project address  
    /// @param completion: Returns travel time in hours, or nil if calculation fails
    func calculateTravelTime(
        from fromAddress: String,
        to toAddress: String,
        completion: @escaping (Double?) -> Void
    ) {
        
        // Step 1: Geocode both addresses
        geocodeAddress(fromAddress) { [weak self] fromLocation in
            guard let fromLocation = fromLocation else {
                print("❌ Failed to geocode business address: \(fromAddress)")
                completion(nil)
                return
            }
            
            self?.geocodeAddress(toAddress) { toLocation in
                guard let toLocation = toLocation else {
                    print("❌ Failed to geocode customer address: \(toAddress)")
                    completion(nil)
                    return
                }
                
                // Step 2: Calculate driving directions
                self?.calculateDirections(from: fromLocation, to: toLocation, completion: completion)
            }
        }
    }
    
    /// Geocode an address string to CLLocationCoordinate2D
    private func geocodeAddress(_ address: String, completion: @escaping (CLLocationCoordinate2D?) -> Void) {
        let geocoder = CLGeocoder()
        
        geocoder.geocodeAddressString(address) { placemarks, error in
            if let error = error {
                print("❌ Geocoding error for '\(address)': \(error.localizedDescription)")
                completion(nil)
                return
            }
            
            guard let placemark = placemarks?.first,
                  let location = placemark.location else {
                print("❌ No location found for address: \(address)")
                completion(nil)
                return
            }
            
            print("✅ Geocoded '\(address)' to: \(location.coordinate)")
            completion(location.coordinate)
        }
    }
    
    /// Calculate driving directions using MapKit
    private func calculateDirections(
        from sourceCoordinate: CLLocationCoordinate2D,
        to destinationCoordinate: CLLocationCoordinate2D,
        completion: @escaping (Double?) -> Void
    ) {
        
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: sourceCoordinate))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: destinationCoordinate))
        request.requestsAlternateRoutes = false
        request.transportType = .automobile
        
        let directions = MKDirections(request: request)
        
        directions.calculate { response, error in
            if let error = error {
                print("❌ Directions calculation error: \(error.localizedDescription)")
                completion(nil)
                return
            }
            
            guard let route = response?.routes.first else {
                print("❌ No route found")
                completion(nil)
                return
            }
            
            // Convert travel time from seconds to hours
            let travelTimeHours = route.expectedTravelTime / 3600.0
            
            print("✅ Calculated travel time: \(String(format: "%.1f", travelTimeHours)) hours")
            print("📏 Distance: \(String(format: "%.1f", route.distance / 1609.34)) miles")
            
            completion(travelTimeHours)
        }
    }
    
    /// Calculate travel time using REAL GPS data only - NO FAKE ESTIMATES
    /// @param fromAddress: Business address
    /// @param toAddress: Customer address  
    /// @param completion: Returns real GPS travel time, or nil if GPS calculation fails
    func calculateRealTravelTimeOnly(
        from fromAddress: String,
        to toAddress: String,
        completion: @escaping (Double?) -> Void
    ) {
        
        print("🗺️ REAL GPS CALCULATION: '\(fromAddress)' → '\(toAddress)'")
        
        calculateTravelTime(from: fromAddress, to: toAddress) { travelTime in
            if let travelTime = travelTime {
                print("✅ REAL GPS TIME: \(String(format: "%.2f", travelTime)) hours")
                completion(travelTime)
            } else {
                print("❌ GPS CALCULATION FAILED - NO FAKE DATA USED")
                completion(nil)
            }
        }
    }
}

// MARK: - Helper Extensions

extension TravelTimeCalculator {
    
    /// Format travel time for display
    static func formatTravelTime(_ hours: Double) -> String {
        if hours < 1.0 {
            let minutes = Int(hours * 60)
            return "\(minutes) min"
        } else {
            return String(format: "%.1f hrs", hours)
        }
    }
    
    /// Calculate total round-trip cost
    static func calculateRoundTripCost(oneWayHours: Double, billingRate: Double) -> Double {
        return (oneWayHours * 2) * billingRate
    }
} 