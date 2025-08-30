import SwiftUI
import Foundation

enum TaskCategory: String, CaseIterable, Identifiable {
    case transport = "Transport"
    case fuelStop = "Fuel Stop"
    case equipmentMaintenance = "Equipment Maintenance"
    case treeRemoval = "Tree Removal"
    case treeTrimming = "Tree Trimming"
    case stumpGrinding = "Stump Grinding"
    case forestryMulching = "Forestry Mulching"
    case landClearing = "Land Clearing"
    case grubbing = "Grubbing"
    case debrisCleanup = "Debris Cleanup"
    case debrisDisposal = "Debris Disposal"
    case debrisProcessing = "Debris Processing"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .transport:
            return "car.fill"
        case .fuelStop:
            return "fuelpump.fill"
        case .equipmentMaintenance:
            return "wrench.fill"
        case .treeRemoval:
            return "tree.fill"
        case .treeTrimming:
            return "scissors"
        case .stumpGrinding:
            return "gear"
        case .forestryMulching:
            return "leaf.fill"
        case .landClearing:
            return "trash.fill"
        case .grubbing:
            return "shovel.fill"
        case .debrisCleanup:
            return "broom.fill"
        case .debrisDisposal:
            return "trash.fill"
        case .debrisProcessing:
            return "arrow.3.trianglepath"
        }
    }
    
    var color: Color {
        switch self {
        case .transport:
            return .blue
        case .fuelStop:
            return .orange
        case .equipmentMaintenance:
            return .red
        case .treeRemoval, .treeTrimming:
            return .green
        case .stumpGrinding:
            return .brown
        case .forestryMulching:
            return .mint
        case .landClearing:
            return .yellow
        case .grubbing:
            return .purple
        case .debrisCleanup, .debrisDisposal, .debrisProcessing:
            return .gray
        }
    }
    
    var description: String {
        switch self {
        case .transport:
            return "Driving to/from job site"
        case .fuelStop:
            return "Fueling equipment or trucks"
        case .equipmentMaintenance:
            return "Blade swaps, chainsaws, etc."
        case .treeRemoval:
            return "Full tree takedown"
        case .treeTrimming:
            return "Pruning, canopy reduction"
        case .stumpGrinding:
            return "Below-grade root destruction"
        case .forestryMulching:
            return "Surface-level vegetation shred"
        case .landClearing:
            return "Site prep, open access creation"
        case .grubbing:
            return "Root/rubble extraction"
        case .debrisCleanup:
            return "Raking, loading, ground work"
        case .debrisDisposal:
            return "Hauling to dump/burn pile"
        case .debrisProcessing:
            return "Chipping, bundling, sorting"
        }
    }
}

// MARK: - Production vs Non-Production Categories
extension TaskCategory {
    /// Categories that represent actual productive work on trees/land
    static var productionCategories: [TaskCategory] {
        return [.treeRemoval, .treeTrimming, .stumpGrinding, .forestryMulching, .landClearing, .grubbing]
    }
    
    /// Categories that are overhead/support work
    static var supportCategories: [TaskCategory] {
        return [.transport, .fuelStop, .equipmentMaintenance, .debrisCleanup, .debrisDisposal, .debrisProcessing]
    }
    
    var isProduction: Bool {
        return Self.productionCategories.contains(self)
    }
} 