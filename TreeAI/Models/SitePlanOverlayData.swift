import Foundation
import MapKit
import CoreLocation
import UIKit
import CoreImage

// MARK: - Site Plan Overlay Data

struct SitePlanOverlayData: Codable, Identifiable {
    let id: UUID
    let name: String
    let type: OverlayType
    let imageData: Data
    let position: OverlayPosition
    let appearance: OverlayAppearance
    let metadata: OverlayMetadata
    let createdAt: Date
    let updatedAt: Date
    
    init(name: String, type: OverlayType, imageData: Data, position: OverlayPosition, appearance: OverlayAppearance = OverlayAppearance(), metadata: OverlayMetadata = OverlayMetadata()) {
        self.id = UUID()
        self.name = name
        self.type = type
        self.imageData = imageData
        self.position = position
        self.appearance = appearance
        self.metadata = metadata
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

enum OverlayType: String, CaseIterable, Codable {
    case buildingPlan = "Building Plan"
    case siteSurvey = "Site Survey"
    case propertyPlat = "Property Plat"
    case elevationDrawing = "Elevation Drawing"
    case landscapePlan = "Landscape Plan"
    case utilityMap = "Utility Map"
    case topographicMap = "Topographic Map"
    case aerialPhoto = "Historical Aerial"
    case other = "Other"
    
    var icon: String {
        switch self {
        case .buildingPlan: return "building.2"
        case .siteSurvey: return "ruler.fill"
        case .propertyPlat: return "map"
        case .elevationDrawing: return "triangle"
        case .landscapePlan: return "leaf.fill"
        case .utilityMap: return "bolt.fill"
        case .topographicMap: return "mountain.2"
        case .aerialPhoto: return "camera.fill"
        case .other: return "doc.fill"
        }
    }
    
    var description: String {
        switch self {
        case .buildingPlan: return "Architectural plans, floor plans, site layouts"
        case .siteSurvey: return "Professional survey drawings with boundaries"
        case .propertyPlat: return "Legal property boundary documents"
        case .elevationDrawing: return "Building elevation and cross-section views"
        case .landscapePlan: return "Landscape architecture and design plans"
        case .utilityMap: return "Utility line locations and infrastructure"
        case .topographicMap: return "Topographic surveys with elevation contours"
        case .aerialPhoto: return "Historical aerial photographs for reference"
        case .other: return "Other types of plan or survey documents"
        }
    }
}

struct OverlayPosition: Codable {
    var center: CoordinateData
    var bounds: OverlayBounds
    var rotation: Double // in degrees
    var scale: Double // scale factor
    
    init(center: CLLocationCoordinate2D, bounds: OverlayBounds, rotation: Double = 0.0, scale: Double = 1.0) {
        self.center = CoordinateData(coordinate: center)
        self.bounds = bounds
        self.rotation = rotation
        self.scale = scale
    }
}

struct OverlayBounds: Codable {
    let topLeft: CoordinateData
    let topRight: CoordinateData
    let bottomLeft: CoordinateData
    let bottomRight: CoordinateData
    
    init(topLeft: CLLocationCoordinate2D, topRight: CLLocationCoordinate2D, bottomLeft: CLLocationCoordinate2D, bottomRight: CLLocationCoordinate2D) {
        self.topLeft = CoordinateData(coordinate: topLeft)
        self.topRight = CoordinateData(coordinate: topRight)
        self.bottomLeft = CoordinateData(coordinate: bottomLeft)
        self.bottomRight = CoordinateData(coordinate: bottomRight)
    }
    
    var coordinates: [CLLocationCoordinate2D] {
        return [topLeft.coordinate, topRight.coordinate, bottomRight.coordinate, bottomLeft.coordinate]
    }
    
    var mapRect: MKMapRect {
        let coordinates = self.coordinates
        let mapPoints = coordinates.map { MKMapPoint($0) }
        
        var minX = mapPoints.first?.x ?? 0
        var maxX = minX
        var minY = mapPoints.first?.y ?? 0
        var maxY = minY
        
        for point in mapPoints {
            minX = min(minX, point.x)
            maxX = max(maxX, point.x)
            minY = min(minY, point.y)
            maxY = max(maxY, point.y)
        }
        
        return MKMapRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
}

struct OverlayAppearance: Codable {
    var opacity: Double // 0.0 to 1.0
    var blendMode: BlendMode
    var isVisible: Bool
    var brightness: Double // -1.0 to 1.0
    var contrast: Double // 0.0 to 2.0
    var saturation: Double // 0.0 to 2.0
    
    init(opacity: Double = 0.7, blendMode: BlendMode = .normal, isVisible: Bool = true, brightness: Double = 0.0, contrast: Double = 1.0, saturation: Double = 1.0) {
        self.opacity = opacity
        self.blendMode = blendMode
        self.isVisible = isVisible
        self.brightness = brightness
        self.contrast = contrast
        self.saturation = saturation
    }
}

enum BlendMode: String, CaseIterable, Codable {
    case normal = "Normal"
    case multiply = "Multiply"
    case screen = "Screen"
    case overlay = "Overlay"
    case softLight = "Soft Light"
    case hardLight = "Hard Light"
    case colorDodge = "Color Dodge"
    case colorBurn = "Color Burn"
    case darken = "Darken"
    case lighten = "Lighten"
    case difference = "Difference"
    case exclusion = "Exclusion"
    
    var cgBlendMode: CGBlendMode {
        switch self {
        case .normal: return .normal
        case .multiply: return .multiply
        case .screen: return .screen
        case .overlay: return .overlay
        case .softLight: return .softLight
        case .hardLight: return .hardLight
        case .colorDodge: return .colorDodge
        case .colorBurn: return .colorBurn
        case .darken: return .darken
        case .lighten: return .lighten
        case .difference: return .difference
        case .exclusion: return .exclusion
        }
    }
}

struct OverlayMetadata: Codable {
    var originalFileName: String?
    var fileSize: Int64
    var imageWidth: Int
    var imageHeight: Int
    var scale: String? // e.g., "1\" = 20'"
    var drawingDate: Date?
    var architect: String?
    var surveyor: String?
    var notes: String?
    var tags: [String]
    
    init(originalFileName: String? = nil, fileSize: Int64 = 0, imageWidth: Int = 0, imageHeight: Int = 0, scale: String? = nil, drawingDate: Date? = nil, architect: String? = nil, surveyor: String? = nil, notes: String? = nil, tags: [String] = []) {
        self.originalFileName = originalFileName
        self.fileSize = fileSize
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
        self.scale = scale
        self.drawingDate = drawingDate
        self.architect = architect
        self.surveyor = surveyor
        self.notes = notes
        self.tags = tags
    }
}

// MARK: - Overlay Management

class SitePlanOverlayManager {
    static let shared = SitePlanOverlayManager()
    
    private init() {}
    
    // MARK: - Image Processing
    
    func processImageForOverlay(_ image: UIImage, filename: String?) -> (Data?, OverlayMetadata) {
        // Optimize image for overlay use
        let optimizedImage = optimizeImageForOverlay(image)
        let imageData = optimizedImage.pngData()
        
        // Create metadata
        let metadata = OverlayMetadata(
            originalFileName: filename,
            fileSize: Int64(imageData?.count ?? 0),
            imageWidth: Int(optimizedImage.size.width),
            imageHeight: Int(optimizedImage.size.height)
        )
        
        return (imageData, metadata)
    }
    
    private func optimizeImageForOverlay(_ image: UIImage) -> UIImage {
        // Resize if too large (max 2048x2048 for performance)
        let maxSize: CGFloat = 2048
        let size = image.size
        
        if size.width <= maxSize && size.height <= maxSize {
            return image
        }
        
        let scale = min(maxSize / size.width, maxSize / size.height)
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        
        UIGraphicsBeginImageContextWithOptions(newSize, false, 0.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let scaledImage = UIGraphicsGetImageFromCurrentImageContext() ?? image
        UIGraphicsEndImageContext()
        
        return scaledImage
    }
    
    // MARK: - Position Calculation
    
    func calculateInitialPosition(for overlay: SitePlanOverlayData, mapRegion: MKCoordinateRegion) -> OverlayPosition {
        let center = mapRegion.center
        
        // Calculate bounds based on image aspect ratio and map region
        let aspectRatio = Double(overlay.metadata.imageWidth) / Double(overlay.metadata.imageHeight)
        let spanLatitude = mapRegion.span.latitudeDelta * 0.3 // Cover 30% of visible area
        let spanLongitude = spanLatitude * aspectRatio
        
        let topLeft = CLLocationCoordinate2D(
            latitude: center.latitude + spanLatitude / 2,
            longitude: center.longitude - spanLongitude / 2
        )
        let topRight = CLLocationCoordinate2D(
            latitude: center.latitude + spanLatitude / 2,
            longitude: center.longitude + spanLongitude / 2
        )
        let bottomLeft = CLLocationCoordinate2D(
            latitude: center.latitude - spanLatitude / 2,
            longitude: center.longitude - spanLongitude / 2
        )
        let bottomRight = CLLocationCoordinate2D(
            latitude: center.latitude - spanLatitude / 2,
            longitude: center.longitude + spanLongitude / 2
        )
        
        let bounds = OverlayBounds(
            topLeft: topLeft,
            topRight: topRight,
            bottomLeft: bottomLeft,
            bottomRight: bottomRight
        )
        
        return OverlayPosition(center: center, bounds: bounds)
    }
    
    func updateOverlayPosition(_ overlay: SitePlanOverlayData, newCenter: CLLocationCoordinate2D, scale: Double, rotation: Double) -> SitePlanOverlayData {
        var updatedOverlay = overlay
        updatedOverlay = SitePlanOverlayData(
            name: overlay.name,
            type: overlay.type,
            imageData: overlay.imageData,
            position: OverlayPosition(
                center: newCenter,
                bounds: scaleAndRotateBounds(overlay.position.bounds, scale: scale, rotation: rotation, newCenter: newCenter),
                rotation: rotation,
                scale: scale
            ),
            appearance: overlay.appearance,
            metadata: overlay.metadata
        )
        
        return updatedOverlay
    }
    
    private func scaleAndRotateBounds(_ bounds: OverlayBounds, scale: Double, rotation: Double, newCenter: CLLocationCoordinate2D) -> OverlayBounds {
        // This is a simplified implementation - in a real app you'd want more sophisticated coordinate transformation
        let center = newCenter
        let currentBounds = bounds.coordinates
        
        // Calculate the scaled and rotated positions relative to center
        let scaledCoordinates = currentBounds.map { coordinate in
            let deltaLat = (coordinate.latitude - center.latitude) * scale
            let deltaLon = (coordinate.longitude - center.longitude) * scale
            
            // Apply rotation (simplified)
            let rotationRadians = rotation * .pi / 180
            let rotatedDeltaLat = deltaLat * cos(rotationRadians) - deltaLon * sin(rotationRadians)
            let rotatedDeltaLon = deltaLat * sin(rotationRadians) + deltaLon * cos(rotationRadians)
            
            return CLLocationCoordinate2D(
                latitude: center.latitude + rotatedDeltaLat,
                longitude: center.longitude + rotatedDeltaLon
            )
        }
        
        return OverlayBounds(
            topLeft: scaledCoordinates[0],
            topRight: scaledCoordinates[1],
            bottomLeft: scaledCoordinates[2],
            bottomRight: scaledCoordinates[3]
        )
    }
    
    // MARK: - Image Adjustment
    
    func applyImageAdjustments(to image: UIImage, appearance: OverlayAppearance) -> UIImage {
        guard let ciImage = CIImage(image: image) else { return image }
        
        let context = CIContext()
        var filteredImage = ciImage
        
        // Apply brightness
        if appearance.brightness != 0.0 {
            let brightnessFilter = CIFilter(name: "CIColorControls")
            brightnessFilter?.setValue(filteredImage, forKey: kCIInputImageKey)
            brightnessFilter?.setValue(appearance.brightness, forKey: kCIInputBrightnessKey)
            if let output = brightnessFilter?.outputImage {
                filteredImage = output
            }
        }
        
        // Apply contrast
        if appearance.contrast != 1.0 {
            let contrastFilter = CIFilter(name: "CIColorControls")
            contrastFilter?.setValue(filteredImage, forKey: kCIInputImageKey)
            contrastFilter?.setValue(appearance.contrast, forKey: kCIInputContrastKey)
            if let output = contrastFilter?.outputImage {
                filteredImage = output
            }
        }
        
        // Apply saturation
        if appearance.saturation != 1.0 {
            let saturationFilter = CIFilter(name: "CIColorControls")
            saturationFilter?.setValue(filteredImage, forKey: kCIInputImageKey)
            saturationFilter?.setValue(appearance.saturation, forKey: kCIInputSaturationKey)
            if let output = saturationFilter?.outputImage {
                filteredImage = output
            }
        }
        
        // Convert back to UIImage
        guard let cgImage = context.createCGImage(filteredImage, from: filteredImage.extent) else {
            return image
        }
        
        return UIImage(cgImage: cgImage)
    }
}

// MARK: - Overlay File Import Support

extension SitePlanOverlayManager {
    
    func supportedFileTypes() -> [String] {
        return [
            "public.image", // All image types
            "com.adobe.pdf", // PDF files
            "public.jpeg",
            "public.png",
            "public.tiff",
            "com.compuserve.gif"
        ]
    }
    
    func canImportFile(with url: URL) -> Bool {
        let supportedExtensions = ["jpg", "jpeg", "png", "pdf", "tiff", "tif", "gif"]
        let fileExtension = url.pathExtension.lowercased()
        return supportedExtensions.contains(fileExtension)
    }
    
    func importOverlayFromFile(url: URL, type: OverlayType) -> Result<(UIImage, String), OverlayImportError> {
        do {
            let data = try Data(contentsOf: url)
            let filename = url.lastPathComponent
            
            if url.pathExtension.lowercased() == "pdf" {
                // Handle PDF import (first page)
                if let image = extractImageFromPDF(data: data) {
                    return .success((image, filename))
                } else {
                    return .failure(.unsupportedFormat)
                }
            } else {
                // Handle image import
                if let image = UIImage(data: data) {
                    return .success((image, filename))
                } else {
                    return .failure(.corruptedFile)
                }
            }
        } catch {
            return .failure(.fileReadError(error))
        }
    }
    
    private func extractImageFromPDF(data: Data) -> UIImage? {
        guard let provider = CGDataProvider(data: data as CFData),
              let pdfDocument = CGPDFDocument(provider),
              let pdfPage = pdfDocument.page(at: 1) else {
            return nil
        }
        
        let pageRect = pdfPage.getBoxRect(.mediaBox)
        let renderer = UIGraphicsImageRenderer(size: pageRect.size)
        
        let image = renderer.image { context in
            UIColor.white.set()
            context.fill(pageRect)
            
            context.cgContext.translateBy(x: 0.0, y: pageRect.size.height)
            context.cgContext.scaleBy(x: 1.0, y: -1.0)
            context.cgContext.drawPDFPage(pdfPage)
        }
        
        return image
    }
}

enum OverlayImportError: LocalizedError {
    case fileReadError(Error)
    case unsupportedFormat
    case corruptedFile
    case fileTooLarge
    
    var errorDescription: String? {
        switch self {
        case .fileReadError(let error):
            return "Failed to read file: \(error.localizedDescription)"
        case .unsupportedFormat:
            return "Unsupported file format. Please use PDF, JPEG, PNG, or TIFF files."
        case .corruptedFile:
            return "The file appears to be corrupted or damaged."
        case .fileTooLarge:
            return "File is too large. Please use files smaller than 10MB."
        }
    }
} 