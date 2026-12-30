import Foundation

// MARK: - Stop Increments

enum StopIncrement: Int, Codable, CaseIterable, Identifiable {
    case full = 1
    case half = 2
    case third = 3

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .full: return "1 EV"
        case .half: return "1/2 EV"
        case .third: return "1/3 EV"
        }
    }

    var shortLabel: String {
        switch self {
        case .full: return "1"
        case .half: return "½"
        case .third: return "⅓"
        }
    }

    var stepValue: Double {
        1.0 / Double(rawValue)
    }
}

// MARK: - Optical Metering Modes

enum MeteringMode: String, Codable, CaseIterable, Identifiable {
    case spot
    case centerWeighted
    case matrix

    var id: String { rawValue }

    var label: String {
        switch self {
        case .spot: return "Puntual"
        case .centerWeighted: return "Centro"
        case .matrix: return "Matricial"
        }
    }

    var icon: String {
        switch self {
        case .spot: return "scope"
        case .centerWeighted: return "circle.dashed.inset.filled"
        case .matrix: return "square.grid.3x3"
        }
    }
}

enum SpotAngle: Double, Codable, CaseIterable, Identifiable {
    case one = 1
    case three = 3
    case five = 5
    case ten = 10

    var id: Double { rawValue }

    var label: String {
        "\(Int(rawValue))°"
    }

    /// Relative fraction of the preview's shorter dimension.
    var reticleFraction: Double {
        switch self {
        case .one: return 0.09
        case .three: return 0.14
        case .five: return 0.20
        case .ten: return 0.28
        }
    }
}

// MARK: - Exposure Priority Modes

enum ExposurePriorityMode: String, Codable, CaseIterable, Identifiable {
    case aperturePriority
    case shutterPriority
    case exposurePriority
    case isoPriority
    case manual

    var id: String { rawValue }

    var code: String {
        switch self {
        case .aperturePriority: return "A"
        case .shutterPriority: return "S"
        case .exposurePriority: return "P"
        case .isoPriority: return "ISO"
        case .manual: return "M"
        }
    }

    var label: String {
        switch self {
        case .aperturePriority: return "Prioridad Apertura"
        case .shutterPriority: return "Prioridad Obturación"
        case .exposurePriority: return "Prioridad Exposición"
        case .isoPriority: return "Prioridad ISO"
        case .manual: return "Manual (Aguja EV)"
        }
    }

    var shortHint: String {
        switch self {
        case .aperturePriority: return "Fija f/ · calcula t"
        case .shutterPriority: return "Fija t · calcula f/"
        case .exposurePriority: return "Pares (f/, t) acoplados"
        case .isoPriority: return "Fija f/ y t · calcula ISO"
        case .manual: return "Compara tu ajuste vs EV"
        }
    }
}

// MARK: - Frame Guides

enum FrameGuide: String, Codable, CaseIterable, Identifiable {
    case none
    case ratio3x2
    case ratio4x3
    case ratio1x1
    case ratio4x5
    case ratio6x7
    case ratio16x9
    case xpan

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: return "Libre"
        case .ratio3x2: return "3:2"
        case .ratio4x3: return "4:3"
        case .ratio1x1: return "1:1"
        case .ratio4x5: return "4:5"
        case .ratio6x7: return "6:7"
        case .ratio16x9: return "16:9"
        case .xpan: return "65:24"
        }
    }

    /// Height / Width in portrait orientation (or width / height visually fitted inside viewfinder).
    var aspectRatio: Double? {
        switch self {
        case .none: return nil
        case .ratio3x2: return 2.0 / 3.0
        case .ratio4x3: return 3.0 / 4.0
        case .ratio1x1: return 1.0
        case .ratio4x5: return 4.0 / 5.0
        case .ratio6x7: return 6.0 / 7.0
        case .ratio16x9: return 9.0 / 16.0
        case .xpan: return 65.0 / 24.0
        }
    }
}

// MARK: - ND Filter Presets (with Optical Density)

enum NDFilterPreset: String, Codable, CaseIterable, Identifiable {
    case none
    case nd2
    case nd4
    case nd8
    case cpl
    case nd16
    case nd32
    case nd64
    case nd1000

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: return "Sin filtro"
        case .nd2: return "ND2"
        case .nd4: return "ND4"
        case .nd8: return "ND8"
        case .cpl: return "CPL"
        case .nd16: return "ND16"
        case .nd32: return "ND32"
        case .nd64: return "ND64"
        case .nd1000: return "ND1000"
        }
    }

    var stops: Double {
        switch self {
        case .none: return 0.0
        case .nd2: return 1.0
        case .nd4: return 2.0
        case .nd8: return 3.0
        case .cpl: return 1.5
        case .nd16: return 4.0
        case .nd32: return 5.0
        case .nd64: return 6.0
        case .nd1000: return 10.0
        }
    }

    var opticalDensity: Double {
        switch self {
        case .none: return 0.0
        case .nd2: return 0.3
        case .nd4: return 0.6
        case .nd8: return 0.9
        case .cpl: return 0.45
        case .nd16: return 1.2
        case .nd32: return 1.5
        case .nd64: return 1.8
        case .nd1000: return 3.0
        }
    }
}

// MARK: - Flash Usage Intent (Asked right on the metering workflow)

enum FlashUsageIntent: String, Codable, CaseIterable, Identifiable {
    case undecided
    case noFlash
    case useFlash

    var id: String { rawValue }
}

// MARK: - Multi-Spot / Pipette Sample

struct MeterSample: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var label: String
    var ev100: Double
    var kelvin: Double
    var normalizedX: Double
    var normalizedY: Double
    var timestamp: Date = Date()

    /// Zone System placement relative to a reference EV100 (Zone V = reference).
    func zoneRelative(to referenceEV100: Double) -> Double {
        let delta = ev100 - referenceEV100
        return min(max(5.0 + delta, 0.0), 10.0)
    }
}

// MARK: - Exposure Calculation Result

struct ExposureSolution: Equatable {
    var ev100Raw: Double
    var ev100Effective: Double          // Includes calibration, incident offset & exposure compensation
    var ev100ForCamera: Double          // Also subtracts ND / bellows stops
    var aperture: Double
    var shutterSeconds: Double          // Before reciprocity
    var correctedShutterSeconds: Double // After reciprocity failure
    var iso: Double
    var effectiveISO: Double            // Nominal ISO adjusted by push/pull
    var exposureDeltaEV: Double         // Only non-zero when manual or clamped against limits
    var ndStopsApplied: Double
    var bellowsStopsApplied: Double
    var reciprocityAddedSeconds: Double
    var isReciprocityActive: Bool
    var isBulb: Bool
    var luxEstimate: Double
    var isApertureClamped: Bool
    var isShutterClamped: Bool
    var isISOClamped: Bool

    var hasClampingWarning: Bool {
        isApertureClamped || isShutterClamped || isISOClamped
    }

    var zoneLabel: String {
        // Maps EV delta to Ansel Adams Roman numeral zones
        let z = Int((5.0 + exposureDeltaEV).rounded())
        let clamped = min(max(z, 0), 10)
        return Self.romanZone(clamped)
    }

    static func romanZone(_ index: Int) -> String {
        switch index {
        case 0: return "0"
        case 1: return "I"
        case 2: return "II"
        case 3: return "III"
        case 4: return "IV"
        case 5: return "V"
        case 6: return "VI"
        case 7: return "VII"
        case 8: return "VIII"
        case 9: return "IX"
        default: return "X"
        }
    }
}
