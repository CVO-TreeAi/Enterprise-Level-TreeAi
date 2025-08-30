import Foundation
import Combine

class LogWeightCalculator: ObservableObject {
    @Published var calculatedWeight: Double = 0
    
    func calculateWeight(species: TreeSpecies, diameter: Double, length: Double, useMetric: Bool) {
        let volumeM3: Double
        let diameterM: Double
        let lengthM: Double
        
        if useMetric {
            // Convert cm to meters for diameter
            diameterM = diameter / 100
            lengthM = length
        } else {
            // Convert inches to meters for diameter, feet to meters for length
            diameterM = diameter * 0.0254
            lengthM = length * 0.3048
        }
        
        // Calculate volume in cubic meters (cylinder volume: π × r² × h)
        let radius = diameterM / 2
        volumeM3 = Double.pi * radius * radius * lengthM
        
        // Calculate weight in kg
        let weightKg = volumeM3 * species.density
        
        // Convert to desired unit
        if useMetric {
            calculatedWeight = weightKg
        } else {
            // Convert kg to lbs
            calculatedWeight = weightKg * 2.20462
        }
    }
} 