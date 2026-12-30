import Foundation

struct CameraProfile: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var maxXSyncSeconds: Double
    var supportsHSS: Bool
    var minISO: Double
    var maxISO: Double
    var minShutterSeconds: Double
    var maxShutterSeconds: Double
    var minAperture: Double
    var maxAperture: Double
    var stopIncrement: StopIncrement

    static let nikonD7200ID = UUID(uuidString: "20000000-0000-0000-0000-000000000010")!

    static let defaults: [CameraProfile] = [
        CameraProfile(
            id: nikonD7200ID,
            name: "Nikon D7200 (DX 1.5×)",
            maxXSyncSeconds: 1.0 / 250.0,
            supportsHSS: false, // Radios Yongnuo sin HSS: respeta X-Sync 1/250s
            minISO: 100,
            maxISO: 25600,
            minShutterSeconds: 1.0 / 8000.0,
            maxShutterSeconds: 30.0,
            minAperture: 1.4,
            maxAperture: 32.0,
            stopIncrement: .third
        ),
        CameraProfile(
            id: UUID(uuidString: "20000000-0000-0000-0000-000000000001")!,
            name: "Digital Mirrorless Pro",
            maxXSyncSeconds: 1.0 / 250.0,
            supportsHSS: true,
            minISO: 50,
            maxISO: 51200,
            minShutterSeconds: 1.0 / 8000.0,
            maxShutterSeconds: 30.0,
            minAperture: 1.2,
            maxAperture: 22.0,
            stopIncrement: .third
        ),
        CameraProfile(
            id: UUID(uuidString: "20000000-0000-0000-0000-000000000002")!,
            name: "Analógica 35mm Mecánica",
            maxXSyncSeconds: 1.0 / 60.0,
            supportsHSS: false,
            minISO: 25,
            maxISO: 3200,
            minShutterSeconds: 1.0 / 1000.0,
            maxShutterSeconds: 1.0,
            minAperture: 1.4,
            maxAperture: 22.0,
            stopIncrement: .full
        ),
        CameraProfile(
            id: UUID(uuidString: "20000000-0000-0000-0000-000000000003")!,
            name: "Formato Medio (Obt. Central)",
            maxXSyncSeconds: 1.0 / 500.0,
            supportsHSS: false,
            minISO: 50,
            maxISO: 3200,
            minShutterSeconds: 1.0 / 500.0,
            maxShutterSeconds: 8.0,
            minAperture: 2.8,
            maxAperture: 32.0,
            stopIncrement: .half
        ),
        CameraProfile(
            id: UUID(uuidString: "20000000-0000-0000-0000-000000000004")!,
            name: "Gran Formato 4x5",
            maxXSyncSeconds: 1.0 / 400.0,
            supportsHSS: false,
            minISO: 25,
            maxISO: 800,
            minShutterSeconds: 1.0 / 400.0,
            maxShutterSeconds: 30.0,
            minAperture: 5.6,
            maxAperture: 64.0,
            stopIncrement: .third
        )
    ]
}

struct LensProfile: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var focalLengthMM: Double
    var maxAperture: Double
    var minAperture: Double
    var evOffset: Double

    /// Minimum safe handheld shutter speed on Nikon DX (1.5x crop factor).
    var safeHandheldDXSeconds: Double {
        1.0 / max(focalLengthMM * 1.5, 30.0)
    }

    static let sigma1750ID = UUID(uuidString: "30000000-0000-0000-0000-000000000010")!
    static let nikon50ID = UUID(uuidString: "30000000-0000-0000-0000-000000000011")!
    static let nikon85ID = UUID(uuidString: "30000000-0000-0000-0000-000000000012")!
    static let nikon55200ID = UUID(uuidString: "30000000-0000-0000-0000-000000000013")!
    static let nikon70300ID = UUID(uuidString: "30000000-0000-0000-0000-000000000014")!

    static let nikonKit: [LensProfile] = [
        LensProfile(
            id: sigma1750ID,
            name: "Sigma 17-50mm f/2.8 EX DC OS",
            focalLengthMM: 35,
            maxAperture: 2.8,
            minAperture: 22,
            evOffset: 0.0
        ),
        LensProfile(
            id: nikon50ID,
            name: "Nikon 50mm f/1.8G",
            focalLengthMM: 50,
            maxAperture: 1.8,
            minAperture: 16,
            evOffset: 0.0
        ),
        LensProfile(
            id: nikon85ID,
            name: "Nikon 85mm f/1.8G",
            focalLengthMM: 85,
            maxAperture: 1.8,
            minAperture: 16,
            evOffset: 0.0
        ),
        LensProfile(
            id: nikon55200ID,
            name: "Nikon 55-200mm f/4-5.6G",
            focalLengthMM: 100,
            maxAperture: 4.0,
            minAperture: 22,
            evOffset: 0.0
        ),
        LensProfile(
            id: nikon70300ID,
            name: "Nikon 70-300mm f/4.5-5.6",
            focalLengthMM: 150,
            maxAperture: 4.5,
            minAperture: 32,
            evOffset: 0.0
        )
    ]

    static let defaults: [LensProfile] = nikonKit + [
        LensProfile(
            id: UUID(uuidString: "30000000-0000-0000-0000-000000000001")!,
            name: "35mm f/1.4",
            focalLengthMM: 35,
            maxAperture: 1.4,
            minAperture: 16,
            evOffset: 0.0
        ),
        LensProfile(
            id: UUID(uuidString: "30000000-0000-0000-0000-000000000005")!,
            name: "150mm f/5.6 (4x5)",
            focalLengthMM: 150,
            maxAperture: 5.6,
            minAperture: 64,
            evOffset: 0.0
        )
    ]
}

enum FilmCategory: String, Codable, CaseIterable, Identifiable {
    case digital
    case colorNegative
    case blackAndWhite
    case slide

    var id: String { rawValue }

    var label: String {
        switch self {
        case .digital: return "Digital"
        case .colorNegative: return "Color Neg."
        case .blackAndWhite: return "B&N"
        case .slide: return "Diapositiva"
        }
    }
}

struct FilmStockProfile: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var brand: String
    var category: FilmCategory
    var nominalISO: Double
    /// Push (+) / Pull (-) compensation in stops. E.g. +1 pushes ISO 400 -> 800.
    var pushPullStops: Double
    var reciprocityEnabled: Bool
    /// Seconds beyond which reciprocity failure correction starts.
    var reciprocityThresholdSeconds: Double
    /// Schwarzschild exponent p: t_corr = threshold * (t / threshold)^p.
    var reciprocityExponent: Double
    var notes: String

    var effectiveISO: Double {
        max(nominalISO * pow(2.0, pushPullStops), 1.0)
    }

    static let digitalID = UUID(uuidString: "40000000-0000-0000-0000-000000000001")!

    static let defaults: [FilmStockProfile] = [
        FilmStockProfile(
            id: digitalID,
            name: "Sensor Digital",
            brand: "Digital",
            category: .digital,
            nominalISO: 100,
            pushPullStops: 0,
            reciprocityEnabled: false,
            reciprocityThresholdSeconds: 9999,
            reciprocityExponent: 1.0,
            notes: "Sin falla de reciprocidad."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000002")!,
            name: "Ilford HP5 Plus 400",
            brand: "Ilford",
            category: .blackAndWhite,
            nominalISO: 400,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.31,
            notes: "Factor p≈1.31 a partir de 1s."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000003")!,
            name: "Ilford FP4 Plus 125",
            brand: "Ilford",
            category: .blackAndWhite,
            nominalISO: 125,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.26,
            notes: "Excelente latitud; p≈1.26 desde 1s."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000004")!,
            name: "Ilford Delta 100",
            brand: "Ilford",
            category: .blackAndWhite,
            nominalISO: 100,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.26,
            notes: "Grano tabular fino; p≈1.26 desde 1s."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000005")!,
            name: "Ilford Delta 400",
            brand: "Ilford",
            category: .blackAndWhite,
            nominalISO: 400,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.41,
            notes: "Falla marcada en largas exposiciones; p≈1.41."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000006")!,
            name: "Kodak Tri-X 400",
            brand: "Kodak",
            category: .blackAndWhite,
            nominalISO: 400,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.33,
            notes: "Clásico B&N; p≈1.33 sobre 1s."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000007")!,
            name: "Kodak Portra 400",
            brand: "Kodak",
            category: .colorNegative,
            nominalISO: 400,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.32,
            notes: "Muy tolerante; p≈1.32 sobre 1s."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000008")!,
            name: "Kodak Portra 160",
            brand: "Kodak",
            category: .colorNegative,
            nominalISO: 160,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.31,
            notes: "Tonos de piel suaves; p≈1.31."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000009")!,
            name: "Kodak Ektar 100",
            brand: "Kodak",
            category: .colorNegative,
            nominalISO: 100,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.30,
            notes: "Alta saturación; p≈1.30 sobre 1s."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000010")!,
            name: "Kodak Gold 200",
            brand: "Kodak",
            category: .colorNegative,
            nominalISO: 200,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.35,
            notes: "Aproximación p≈1.35 sobre 1s."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000011")!,
            name: "Kodak T-Max 100",
            brand: "Kodak",
            category: .blackAndWhite,
            nominalISO: 100,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.15,
            notes: "Muy buena reciprocidad; p≈1.15."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000012")!,
            name: "CineStill 800T",
            brand: "CineStill",
            category: .colorNegative,
            nominalISO: 800,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.33,
            notes: "Equilibrado a 3200K tungsteno."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000013")!,
            name: "Fujifilm Acros II 100",
            brand: "Fujifilm",
            category: .blackAndWhite,
            nominalISO: 100,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 120.0,
            reciprocityExponent: 1.15,
            notes: "Sin corrección hasta 120s."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000014")!,
            name: "Fujifilm Velvia 50",
            brand: "Fujifilm",
            category: .slide,
            nominalISO: 50,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 4.0,
            reciprocityExponent: 1.35,
            notes: "Diapositiva sensible desde ~4s."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000015")!,
            name: "Fujifilm Provia 100F",
            brand: "Fujifilm",
            category: .slide,
            nominalISO: 100,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 120.0,
            reciprocityExponent: 1.25,
            notes: "Excelente reciprocidad hasta 2 min."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000016")!,
            name: "Fomapan 100",
            brand: "Foma",
            category: .blackAndWhite,
            nominalISO: 100,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.48,
            notes: "Reciprocidad pronunciada; p≈1.48."
        ),
        FilmStockProfile(
            id: UUID(uuidString: "40000000-0000-0000-0000-000000000017")!,
            name: "Fomapan 400",
            brand: "Foma",
            category: .blackAndWhite,
            nominalISO: 400,
            pushPullStops: 0,
            reciprocityEnabled: true,
            reciprocityThresholdSeconds: 1.0,
            reciprocityExponent: 1.45,
            notes: "Reciprocidad pronunciada; p≈1.45."
        )
    ]
}

struct ShootingProfile: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var cameraID: UUID
    var lensID: UUID
    var filmID: UUID
    var flashID: UUID

    static let nikonQuickProfiles: [ShootingProfile] = [
        ShootingProfile(
            id: UUID(uuidString: "50000000-0000-0000-0000-000000000010")!,
            name: "D7200 · Sigma 17-50 f/2.8 + YN-560 IV",
            cameraID: CameraProfile.nikonD7200ID,
            lensID: LensProfile.sigma1750ID,
            filmID: FilmStockProfile.digitalID,
            flashID: FlashProfile.yn560IVZoom35ID
        ),
        ShootingProfile(
            id: UUID(uuidString: "50000000-0000-0000-0000-000000000011")!,
            name: "D7200 · Nikon 50mm f/1.8 + YN-560 IV",
            cameraID: CameraProfile.nikonD7200ID,
            lensID: LensProfile.nikon50ID,
            filmID: FilmStockProfile.digitalID,
            flashID: FlashProfile.yn560IVID
        ),
        ShootingProfile(
            id: UUID(uuidString: "50000000-0000-0000-0000-000000000012")!,
            name: "D7200 · Nikon 85mm f/1.8 + YN-560 IV",
            cameraID: CameraProfile.nikonD7200ID,
            lensID: LensProfile.nikon85ID,
            filmID: FilmStockProfile.digitalID,
            flashID: FlashProfile.yn560IVID
        ),
        ShootingProfile(
            id: UUID(uuidString: "50000000-0000-0000-0000-000000000013")!,
            name: "D7200 · 55-200mm + YN-560 IV",
            cameraID: CameraProfile.nikonD7200ID,
            lensID: LensProfile.nikon55200ID,
            filmID: FilmStockProfile.digitalID,
            flashID: FlashProfile.yn560IVID
        ),
        ShootingProfile(
            id: UUID(uuidString: "50000000-0000-0000-0000-000000000014")!,
            name: "D7200 · 70-300mm + YN-560 IV",
            cameraID: CameraProfile.nikonD7200ID,
            lensID: LensProfile.nikon70300ID,
            filmID: FilmStockProfile.digitalID,
            flashID: FlashProfile.yn560IVID
        )
    ]

    static var defaults: [ShootingProfile] {
        nikonQuickProfiles + [
            ShootingProfile(
                id: UUID(uuidString: "50000000-0000-0000-0000-000000000002")!,
                name: "Calle 35mm · HP5 Plus",
                cameraID: CameraProfile.defaults[2].id,
                lensID: LensProfile.defaults[5].id,
                filmID: FilmStockProfile.defaults[1].id,
                flashID: FlashProfile.yn560IVZoom35ID
            )
        ]
    }
}
