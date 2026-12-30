import Foundation

enum DistanceUnit: String, Codable, CaseIterable, Identifiable {
    case meters
    case feet

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .meters: return "m"
        case .feet: return "ft"
        }
    }

    func fromMeters(_ meters: Double) -> Double {
        self == .meters ? meters : meters * 3.28084
    }

    func toMeters(_ value: Double) -> Double {
        self == .meters ? value : value / 3.28084
    }
}

enum FlashModifier: String, Codable, CaseIterable, Identifiable {
    case bare
    case diffuserCap
    case umbrellaReflect
    case umbrellaShoot
    case beautyDish
    case grid
    case softbox
    case bounceCeiling
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .bare: return "Directo"
        case .diffuserCap: return "Difusor cúpula"
        case .umbrellaReflect: return "Paraguas refl."
        case .umbrellaShoot: return "Paraguas transl."
        case .beautyDish: return "Beauty Dish"
        case .grid: return "Rejilla / Grid"
        case .softbox: return "Softbox / Octa"
        case .bounceCeiling: return "Rebote techo"
        case .custom: return "Personalizado"
        }
    }

    /// Approximate light loss in EV stops.
    var defaultLossEV: Double {
        switch self {
        case .bare: return 0.0
        case .diffuserCap: return 0.7
        case .umbrellaReflect: return 0.7
        case .umbrellaShoot: return 1.0
        case .beautyDish: return 1.0
        case .grid: return 1.0
        case .softbox: return 1.5
        case .bounceCeiling: return 2.0
        case .custom: return 1.0
        }
    }

    var icon: String {
        switch self {
        case .bare: return "bolt.fill"
        case .diffuserCap: return "lightbulb.fill"
        case .umbrellaReflect, .umbrellaShoot: return "umbrella.fill"
        case .beautyDish: return "circle.circle"
        case .grid: return "circle.grid.3x3"
        case .softbox: return "square.inset.filled"
        case .bounceCeiling: return "arrow.up.and.down.text.horizontal"
        case .custom: return "slider.horizontal.3"
        }
    }
}

enum FlashAmbientBalance: String, Codable, CaseIterable, Identifiable {
    case subtleFill     // -2.0 EV (1:4)
    case balancedFill   // -1.0 EV (1:2)
    case matched        //  0.0 EV (1:1)
    case dominantKey    // +1.0 EV (2:1)
    case dramatic       // +2.0 EV (4:1)
    case studioKill     // +3.0 EV (8:1)
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .subtleFill: return "Relleno sutil"
        case .balancedFill: return "Equilibrado"
        case .matched: return "Igualado 1:1"
        case .dominantKey: return "Key dominante"
        case .dramatic: return "Dramático"
        case .studioKill: return "Matar luz amb."
        case .custom: return "Personalizado"
        }
    }

    var shortLabel: String {
        switch self {
        case .subtleFill: return "Sutil -2"
        case .balancedFill: return "Equil. -1"
        case .matched: return "1:1  0"
        case .dominantKey: return "Key +1"
        case .dramatic: return "Dram. +2"
        case .studioKill: return "Estudio +3"
        case .custom: return "Manual"
        }
    }

    /// Desired flash exposure minus ambient exposure on the subject (in EV).
    var defaultRatioEV: Double {
        switch self {
        case .subtleFill: return -2.0
        case .balancedFill: return -1.0
        case .matched: return 0.0
        case .dominantKey: return 1.0
        case .dramatic: return 2.0
        case .studioKill: return 3.0
        case .custom: return -0.5
        }
    }

    /// How much to underexpose the ambient background relative to metered EV (negative = darker bg).
    var suggestedBackgroundOffsetEV: Double {
        switch self {
        case .subtleFill: return 0.0
        case .balancedFill: return -0.3
        case .matched: return -0.7
        case .dominantKey: return -1.0
        case .dramatic: return -1.7
        case .studioKill: return -2.7
        case .custom: return -0.5
        }
    }

    var description: String {
        switch self {
        case .subtleFill: return "Levanta sombras conservando el ambiente natural."
        case .balancedFill: return "Retrato equilibrado: sujeto nítido y fondo vivo."
        case .matched: return "Flash y luz ambiente al mismo nivel (50/50)."
        case .dominantKey: return "Sujeto protagonista, fondo ligeramente más denso."
        case .dramatic: return "Contraste marcado de estudio en locación."
        case .studioKill: return "Domina completamente el sol o ambiente."
        case .custom: return "Ajusta manualmente la relación flash/ambiente."
        }
    }
}

struct FlashProfile: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    /// Guide number at ISO 100 in meters (standard manufacturer spec).
    var guideNumberISO100Meters: Double
    /// Denominator of minimum flash power (e.g. 128 means 1/128, 256 means 1/256).
    var minPowerDenominator: Int
    /// Native color temperature of the flash tube in Kelvin.
    var colorTemperatureKelvin: Double
    /// Supports High-Speed Sync (HSS / FP).
    var supportsHSS: Bool
    /// Base EV loss when engaging HSS mode.
    var hssBaseLossEV: Double
    /// Optional Ws rating label (e.g. 76 for V1, 200 for AD200).
    var wattSeconds: Int?
    var notes: String

    static let yn560IVID = UUID(uuidString: "10000000-0000-0000-0000-000000000010")!
    static let yn560IVZoom35ID = UUID(uuidString: "10000000-0000-0000-0000-000000000011")!
    static let ynTTLRadioID = UUID(uuidString: "10000000-0000-0000-0000-000000000012")!

    static let yongnuoKit: [FlashProfile] = [
        FlashProfile(
            id: yn560IVID,
            name: "Yongnuo YN-560 IV (GN 58 · Sin HSS)",
            guideNumberISO100Meters: 58,
            minPowerDenominator: 128,
            colorTemperatureKelvin: 5600,
            supportsHSS: false,
            hssBaseLossEV: 0.0,
            wattSeconds: nil,
            notes: "GN 58m @ 105mm ISO 100. Radio integrado 2.4GHz, solo manual sin HSS."
        ),
        FlashProfile(
            id: yn560IVZoom35ID,
            name: "Yongnuo YN-560 IV @ 35mm (GN 36 · Sin HSS)",
            guideNumberISO100Meters: 36,
            minPowerDenominator: 128,
            colorTemperatureKelvin: 5600,
            supportsHSS: false,
            hssBaseLossEV: 0.0,
            wattSeconds: nil,
            notes: "Alcance realista usando zoom abierto (24–35mm), paraguas o softbox."
        ),
        FlashProfile(
            id: ynTTLRadioID,
            name: "Yongnuo TTL con Radio (Manual · Sin HSS)",
            guideNumberISO100Meters: 58,
            minPowerDenominator: 128,
            colorTemperatureKelvin: 5600,
            supportsHSS: false,
            hssBaseLossEV: 0.0,
            wattSeconds: nil,
            notes: "Flash Yongnuo TTL disparado por radio manual (sin TTL/HSS activo)."
        )
    ]

    static let defaults: [FlashProfile] = yongnuoKit + [
        FlashProfile(
            id: UUID(uuidString: "10000000-0000-0000-0000-000000000001")!,
            name: "Speedlight Genérico (GN 36)",
            guideNumberISO100Meters: 36,
            minPowerDenominator: 128,
            colorTemperatureKelvin: 5600,
            supportsHSS: true,
            hssBaseLossEV: 1.5,
            wattSeconds: nil,
            notes: "Referencia típica a 50–105mm ISO 100."
        ),
        FlashProfile(
            id: UUID(uuidString: "10000000-0000-0000-0000-000000000002")!,
            name: "Godox V1 / AD100 (76–100Ws)",
            guideNumberISO100Meters: 28,
            minPowerDenominator: 256,
            colorTemperatureKelvin: 5600,
            supportsHSS: true,
            hssBaseLossEV: 1.5,
            wattSeconds: 76,
            notes: "Cabeza redonda Fresnel en distancia media."
        ),
        FlashProfile(
            id: UUID(uuidString: "10000000-0000-0000-0000-000000000004")!,
            name: "Godox AD200 Pro (200Ws)",
            guideNumberISO100Meters: 52,
            minPowerDenominator: 256,
            colorTemperatureKelvin: 5600,
            supportsHSS: true,
            hssBaseLossEV: 1.3,
            wattSeconds: 200,
            notes: "Cabezal Speedlight / Bare bulb aproximado."
        ),
        FlashProfile(
            id: UUID(uuidString: "10000000-0000-0000-0000-000000000005")!,
            name: "Estudio AD600 Pro (600Ws)",
            guideNumberISO100Meters: 87,
            minPowerDenominator: 256,
            colorTemperatureKelvin: 5600,
            supportsHSS: true,
            hssBaseLossEV: 1.0,
            wattSeconds: 600,
            notes: "Alta potencia exterior con reflector estándar."
        )
    ]
}

struct GelRecommendation: Equatable {
    var name: String
    var shortCode: String
    var category: GelCategory
    var miredShift: Double
    var explanation: String

    enum GelCategory: String, Equatable {
        case none
        case warmCTO
        case coolCTB
    }
}

enum FlashWarning: Equatable, Identifiable {
    case exceedsXSync(xSyncSeconds: Double, neededShutter: Double)
    case hssActive(lossEV: Double)
    case underpowered(shortByEV: Double)
    case overpowered(excessEV: Double)
    case needNDForSync(ndStops: Double)

    var id: String {
        switch self {
        case .exceedsXSync: return "xsync"
        case .hssActive: return "hss"
        case .underpowered: return "underpowered"
        case .overpowered: return "overpowered"
        case .needNDForSync: return "ndsync"
        }
    }

    var title: String {
        switch self {
        case .exceedsXSync(let xSync, _):
            return "Excede sincro X-Sync (\(Formatters.shutter(xSync)))"
        case .hssActive(let lossEV):
            return String(format: "HSS activo (-%.1f EV potencia)", lossEV)
        case .underpowered(let shortEV):
            return String(format: "Flash corto por +%.1f EV", shortEV)
        case .overpowered(let excessEV):
            return String(format: "Demasiada potencia (%.1f EV sobrantes)", excessEV)
        case .needNDForSync(let stops):
            return String(format: "Usa filtro ND (~%.1f pasos) para X-Sync", stops)
        }
    }

    var isCritical: Bool {
        switch self {
        case .exceedsXSync, .underpowered, .overpowered:
            return true
        case .hssActive, .needNDForSync:
            return false
        }
    }
}

struct FlashRecommendation: Equatable {
    var aperture: Double
    var shutterSeconds: Double
    var iso: Double
    var effectiveGNMeters: Double
    var distanceMeters: Double
    var modifierLossEV: Double
    var hssLossEV: Double
    var isUsingHSS: Bool

    /// Exposure of the background relative to metered 0 EV (negative = darker background).
    var backgroundExposureEV: Double
    /// Desired flash contribution on subject relative to the ambient at the camera settings.
    var flashToAmbientRatioEV: Double
    /// Target aperture needed strictly for flash at the current camera exposure settings.
    var targetFlashAperture: Double
    /// Max aperture achievable at 1/1 full power for this GN, ISO, distance, modifier and HSS.
    var maxApertureAtFullPower: Double

    /// Linear flash power fraction in [0, +∞] where 1.0 == 1/1 full power.
    var powerRatio: Double
    /// Stops down from full power (0 = 1/1, 1 = 1/2, 2 = 1/4...). Negative means underpowered.
    var stopsBelowFull: Double
    /// Formatted fractional flash power, e.g. "1/4 +0.3 EV"
    var powerLabel: String
    /// Short fraction only, e.g. "1/4"
    var powerBaseFraction: String
    /// Fine trim in tenths of EV, e.g. "+0.3 EV" or "0.0"
    var powerTrimLabel: String

    /// Estimated combined exposure on subject (ambient + flash) in EV vs target 0 EV.
    var subjectCombinedEV: Double
    var isWithinPowerRange: Bool
    var isSyncSafe: Bool
    var ndStopsToStayInXSync: Double

    var gel: GelRecommendation
    var warnings: [FlashWarning]
    var tips: [String]
}

struct AutoBalanceSuggestion: Equatable {
    var aperture: Double
    var shutterSeconds: Double
    var iso: Double
    var useHSS: Bool
    var summary: String
}

struct InverseSquareResult: Equatable {
    var subjectEVLossFrom1m: Double
    var backgroundEVLossFromSubject: Double
    var backgroundStopsDarker: Double
    var backgroundPercentBrightness: Double
    var advice: String
}
