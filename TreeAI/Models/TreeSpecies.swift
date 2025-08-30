import Foundation

enum TreeSpecies: String, CaseIterable {
    case oak = "oak"
    case maple = "maple"
    case pine = "pine"
    case birch = "birch"
    case ash = "ash"
    case cherry = "cherry"
    case walnut = "walnut"
    case poplar = "poplar"
    case cedar = "cedar"
    case fir = "fir"
    case spruce = "spruce"
    case hickory = "hickory"
    case beech = "beech"
    case sycamore = "sycamore"
    case willow = "willow"
    
    var displayName: String {
        switch self {
        case .oak: return "Oak"
        case .maple: return "Maple"
        case .pine: return "Pine"
        case .birch: return "Birch"
        case .ash: return "Ash"
        case .cherry: return "Cherry"
        case .walnut: return "Walnut"
        case .poplar: return "Poplar"
        case .cedar: return "Cedar"
        case .fir: return "Fir"
        case .spruce: return "Spruce"
        case .hickory: return "Hickory"
        case .beech: return "Beech"
        case .sycamore: return "Sycamore"
        case .willow: return "Willow"
        }
    }
    
    // Density in kg/m³ (dry weight)
    var density: Double {
        switch self {
        case .oak: return 750
        case .maple: return 700
        case .pine: return 520
        case .birch: return 650
        case .ash: return 680
        case .cherry: return 580
        case .walnut: return 650
        case .poplar: return 450
        case .cedar: return 380
        case .fir: return 480
        case .spruce: return 450
        case .hickory: return 830
        case .beech: return 720
        case .sycamore: return 590
        case .willow: return 420
        }
    }
    
    // Safety notes specific to each species
    var safetyNote: String? {
        switch self {
        case .oak:
            return "Oak is very dense and heavy. Use extra caution with larger logs."
        case .hickory:
            return "Hickory is the heaviest common wood. Expect significant weight."
        case .poplar, .willow:
            return "Lighter wood, but can be unpredictable when green."
        case .cedar:
            return "Cedar is lighter but can be brittle. Check for splits."
        default:
            return nil
        }
    }
} 