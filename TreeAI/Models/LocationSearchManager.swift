import Foundation
import MapKit
import CoreLocation
import Combine

// MARK: - Location Search Manager

@MainActor
class LocationSearchManager: NSObject, ObservableObject {
    static let shared = LocationSearchManager()
    
    @Published var searchResults: [LocationSearchResult] = []
    @Published var isSearching = false
    @Published var errorMessage: String?
    @Published var recentSearches: [LocationSearchResult] = []
    
    private let geocoder = CLGeocoder()
    private let localSearch = MKLocalSearch.self
    private let maxRecentSearches = 10
    
    private override init() {
        super.init()
        loadRecentSearches()
    }
    
    // MARK: - Search Methods
    
    func searchLocation(_ query: String) async {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            searchResults = []
            return
        }
        
        isSearching = true
        errorMessage = nil
        searchResults = []
        
        // Determine if this looks like a parcel ID or address
        if isParcelID(query) {
            await searchParcelID(query)
        } else {
            await searchAddress(query)
        }
        
        isSearching = false
    }
    
    private func searchAddress(_ address: String) async {
        // Use both CLGeocoder and MKLocalSearch for comprehensive results
        await withTaskGroup(of: Void.self) { group in
            // Search with CLGeocoder
            group.addTask {
                await self.searchWithGeocoder(address)
            }
            
            // Search with MKLocalSearch
            group.addTask {
                await self.searchWithLocalSearch(address)
            }
        }
        
        // Remove duplicates and sort by relevance
        searchResults = removeDuplicateResults(searchResults)
    }
    
    private func searchWithGeocoder(_ address: String) async {
        do {
            let placemarks = try await geocoder.geocodeAddressString(address)
            
            let results = placemarks.compactMap { placemark -> LocationSearchResult? in
                guard let location = placemark.location else { return nil }
                
                return LocationSearchResult(
                    title: formatPlacemarkTitle(placemark),
                    subtitle: formatPlacemarkSubtitle(placemark),
                    coordinate: location.coordinate,
                    type: .address,
                    placemark: placemark
                )
            }
            
            await MainActor.run {
                self.searchResults.append(contentsOf: results)
            }
        } catch {
            await MainActor.run {
                if self.searchResults.isEmpty {
                    self.errorMessage = "Address not found: \(error.localizedDescription)"
                }
            }
        }
    }
    
    private func searchWithLocalSearch(_ query: String) async {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.resultTypes = [.address, .pointOfInterest]
        
        do {
            let search = MKLocalSearch(request: request)
            let response = try await search.start()
            
            let results = response.mapItems.map { mapItem -> LocationSearchResult in
                LocationSearchResult(
                    title: mapItem.name ?? "Unknown Location",
                    subtitle: formatMapItemSubtitle(mapItem),
                    coordinate: mapItem.placemark.coordinate,
                    type: .address,
                    mapItem: mapItem
                )
            }
            
            await MainActor.run {
                self.searchResults.append(contentsOf: results)
            }
        } catch {
            // Don't show error if geocoder might have results
            await MainActor.run {
                if self.searchResults.isEmpty {
                    self.errorMessage = "Location not found: \(error.localizedDescription)"
                }
            }
        }
    }
    
    private func searchParcelID(_ parcelID: String) async {
        // This is a placeholder for parcel ID lookup
        // In a real implementation, you would integrate with local government APIs
        // or parcel databases. For now, we'll show a placeholder result.
        
        await MainActor.run {
            let result = LocationSearchResult(
                title: "Parcel \(parcelID)",
                subtitle: "Parcel ID lookup - requires integration with local assessor database",
                coordinate: CLLocationCoordinate2D(latitude: 0, longitude: 0),
                type: .parcelID,
                parcelID: parcelID
            )
            
            self.searchResults = [result]
            self.errorMessage = "Parcel ID lookup requires integration with local assessor's office database. Contact support to set up your county's parcel system."
        }
    }
    
    // MARK: - Helper Methods
    
    private func isParcelID(_ query: String) -> Bool {
        let cleanQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Common parcel ID patterns (these vary by county/state)
        let parcelPatterns = [
            "^\\d{3}-\\d{3}-\\d{3}$", // 123-456-789
            "^\\d{2}-\\d{2}-\\d{2}-\\d{3}$", // 12-34-56-789
            "^\\d{4}-\\d{4}-\\d{4}$", // 1234-5678-9012
            "^[A-Z]{1,3}\\d{4,}$", // A1234 or ABC12345
            "^\\d{10,}$", // Long numeric strings
            "^\\d{4}[A-Z]\\d+$" // 1234A567
        ]
        
        return parcelPatterns.contains { pattern in
            cleanQuery.range(of: pattern, options: .regularExpression) != nil
        }
    }
    
    private func formatPlacemarkTitle(_ placemark: CLPlacemark) -> String {
        var components: [String] = []
        
        if let subThoroughfare = placemark.subThoroughfare {
            components.append(subThoroughfare)
        }
        if let thoroughfare = placemark.thoroughfare {
            components.append(thoroughfare)
        }
        
        if components.isEmpty {
            return placemark.name ?? "Unknown Location"
        }
        
        return components.joined(separator: " ")
    }
    
    private func formatPlacemarkSubtitle(_ placemark: CLPlacemark) -> String {
        var components: [String] = []
        
        if let locality = placemark.locality {
            components.append(locality)
        }
        if let administrativeArea = placemark.administrativeArea {
            components.append(administrativeArea)
        }
        if let postalCode = placemark.postalCode {
            components.append(postalCode)
        }
        
        return components.joined(separator: ", ")
    }
    
    private func formatMapItemSubtitle(_ mapItem: MKMapItem) -> String {
        let placemark = mapItem.placemark
        var components: [String] = []
        
        if let thoroughfare = placemark.thoroughfare {
            components.append(thoroughfare)
        }
        if let locality = placemark.locality {
            components.append(locality)
        }
        if let administrativeArea = placemark.administrativeArea {
            components.append(administrativeArea)
        }
        
        return components.joined(separator: ", ")
    }
    
    private func removeDuplicateResults(_ results: [LocationSearchResult]) -> [LocationSearchResult] {
        var uniqueResults: [LocationSearchResult] = []
        var seenCoordinates: Set<String> = []
        
        for result in results {
            let coordinateKey = String(format: "%.6f,%.6f", result.coordinate.latitude, result.coordinate.longitude)
            if !seenCoordinates.contains(coordinateKey) {
                seenCoordinates.insert(coordinateKey)
                uniqueResults.append(result)
            }
        }
        
        // Sort by title for consistency
        return uniqueResults.sorted { $0.title < $1.title }
    }
    
    // MARK: - Recent Searches
    
    func addToRecentSearches(_ result: LocationSearchResult) {
        // Remove if already exists
        recentSearches.removeAll { $0.id == result.id }
        
        // Add to beginning
        recentSearches.insert(result, at: 0)
        
        // Limit to max count
        if recentSearches.count > maxRecentSearches {
            recentSearches = Array(recentSearches.prefix(maxRecentSearches))
        }
        
        saveRecentSearches()
    }
    
    func clearRecentSearches() {
        recentSearches = []
        saveRecentSearches()
    }
    
    private func saveRecentSearches() {
        do {
            let data = try JSONEncoder().encode(recentSearches)
            UserDefaults.standard.set(data, forKey: "RecentLocationSearches")
        } catch {
            print("❌ Failed to save recent searches: \(error)")
        }
    }
    
    private func loadRecentSearches() {
        guard let data = UserDefaults.standard.data(forKey: "RecentLocationSearches"),
              let searches = try? JSONDecoder().decode([LocationSearchResult].self, from: data) else {
            return
        }
        recentSearches = searches
    }
}

// MARK: - Location Search Result

struct LocationSearchResult: Codable, Identifiable, Equatable {
    let id: UUID
    let title: String
    let subtitle: String
    let coordinate: CLLocationCoordinate2D
    let type: LocationSearchType
    let timestamp: Date
    
    // Optional associated data
    let parcelID: String?
    let placemarkData: Data?
    let mapItemData: Data?
    
    init(title: String, subtitle: String, coordinate: CLLocationCoordinate2D, type: LocationSearchType, parcelID: String? = nil, placemark: CLPlacemark? = nil, mapItem: MKMapItem? = nil) {
        self.id = UUID()
        self.title = title
        self.subtitle = subtitle
        self.coordinate = coordinate
        self.type = type
        self.timestamp = Date()
        self.parcelID = parcelID
        
        // Encode placemark data if available
        if let placemark = placemark {
            self.placemarkData = try? NSKeyedArchiver.archivedData(withRootObject: placemark, requiringSecureCoding: false)
        } else {
            self.placemarkData = nil
        }
        
        // Encode map item data if available  
        if let mapItem = mapItem {
            self.mapItemData = try? NSKeyedArchiver.archivedData(withRootObject: mapItem, requiringSecureCoding: false)
        } else {
            self.mapItemData = nil
        }
    }
    
    static func == (lhs: LocationSearchResult, rhs: LocationSearchResult) -> Bool {
        return lhs.id == rhs.id
    }
    
    var formattedCoordinate: String {
        return String(format: "%.6f, %.6f", coordinate.latitude, coordinate.longitude)
    }
    
    var distanceFromCurrentLocation: CLLocationDistance? {
        // This would need current user location to calculate
        return nil
    }
}

enum LocationSearchType: String, Codable, CaseIterable {
    case address = "Address"
    case parcelID = "Parcel ID"
    case coordinates = "Coordinates"
    case pointOfInterest = "Point of Interest"
    
    var icon: String {
        switch self {
        case .address: return "house.fill"
        case .parcelID: return "doc.text.fill"
        case .coordinates: return "location.circle.fill"
        case .pointOfInterest: return "mappin.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .address: return .blue
        case .parcelID: return .purple
        case .coordinates: return .green
        case .pointOfInterest: return .orange
        }
    }
}

// MARK: - CLLocationCoordinate2D Codable Extension

extension CLLocationCoordinate2D: Codable {
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(latitude, forKey: .latitude)
        try container.encode(longitude, forKey: .longitude)
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let latitude = try container.decode(Double.self, forKey: .latitude)
        let longitude = try container.decode(Double.self, forKey: .longitude)
        self.init(latitude: latitude, longitude: longitude)
    }
    
    private enum CodingKeys: String, CodingKey {
        case latitude, longitude
    }
}

// MARK: - Color Import Fix

import SwiftUI 