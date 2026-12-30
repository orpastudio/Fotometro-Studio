import Foundation

struct PersistedStudioData: Codable {
    var cameras: [CameraProfile]
    var lenses: [LensProfile]
    var films: [FilmStockProfile]
    var flashes: [FlashProfile]
    var shootingProfiles: [ShootingProfile]
    var logEntries: [MeterLogEntry]

    var activeCameraID: UUID
    var activeLensID: UUID
    var activeFilmID: UUID
    var activeFlashID: UUID

    var calibrationOffsetEV: Double
    var incidentOffsetEV: Double
    var distanceUnit: DistanceUnit
    var meteringMode: MeteringMode
    var spotAngle: SpotAngle
    var priorityMode: ExposurePriorityMode
    var frameGuide: FrameGuide
    var askFlashOnHold: Bool
    var showHistogram: Bool
    var showClippingOverlay: Bool

    /// Tracks one-time non-destructive preset migrations (nil in v1.0 / v1.1).
    var seededKitVersion: Int?

    static let currentKitVersion = 2

    static func initial() -> PersistedStudioData {
        let cameras = CameraProfile.defaults
        let lenses = LensProfile.defaults
        let films = FilmStockProfile.defaults
        let flashes = FlashProfile.defaults
        return PersistedStudioData(
            cameras: cameras,
            lenses: lenses,
            films: films,
            flashes: flashes,
            shootingProfiles: ShootingProfile.defaults,
            logEntries: [],
            activeCameraID: CameraProfile.nikonD7200ID,
            activeLensID: LensProfile.nikon50ID,
            activeFilmID: FilmStockProfile.digitalID,
            activeFlashID: FlashProfile.yn560IVID,
            calibrationOffsetEV: 0.0,
            incidentOffsetEV: 0.0,
            distanceUnit: .meters,
            meteringMode: .centerWeighted,
            spotAngle: .five,
            priorityMode: .aperturePriority,
            frameGuide: .none,
            askFlashOnHold: true,
            showHistogram: true,
            showClippingOverlay: false,
            seededKitVersion: currentKitVersion
        )
    }

    /// Non-destructive migration that adds the Nikon D7200 + 5 lenses + Yongnuo kit
    /// for users upgrading from v1.0 / v1.1 without erasing their saved logs or custom gear.
    mutating func migrateIfNeeded() {
        let current = seededKitVersion ?? 0
        guard current < Self.currentKitVersion else { return }

        if let d7200 = CameraProfile.defaults.first(where: { $0.id == CameraProfile.nikonD7200ID }),
           !cameras.contains(where: { $0.id == d7200.id }) {
            cameras.insert(d7200, at: 0)
        }

        for lens in LensProfile.nikonKit.reversed() {
            if !lenses.contains(where: { $0.id == lens.id }) {
                lenses.insert(lens, at: 0)
            }
        }

        for flash in FlashProfile.yongnuoKit.reversed() {
            if !flashes.contains(where: { $0.id == flash.id }) {
                flashes.insert(flash, at: 0)
            }
        }

        for profile in ShootingProfile.nikonQuickProfiles.reversed() {
            if !shootingProfiles.contains(where: { $0.id == profile.id }) {
                shootingProfiles.insert(profile, at: 0)
            }
        }

        if !films.contains(where: { $0.id == FilmStockProfile.digitalID }) {
            films.insert(FilmStockProfile.defaults[0], at: 0)
        }

        // Select the user's primary kit on this one-time migration
        activeCameraID = CameraProfile.nikonD7200ID
        activeLensID = LensProfile.nikon50ID
        activeFilmID = FilmStockProfile.digitalID
        activeFlashID = FlashProfile.yn560IVID
        seededKitVersion = Self.currentKitVersion
    }
}

enum PersistenceStore {
    private static let fileName = "fotometro_studio_state.json"

    private static var fileURL: URL {
        let fm = FileManager.default
        let supportDir = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.urls(for: .documentDirectory, in: .userDomainMask).first!
        if !fm.fileExists(atPath: supportDir.path) {
            try? fm.createDirectory(at: supportDir, withIntermediateDirectories: true)
        }
        return supportDir.appendingPathComponent(fileName)
    }

    static func load() -> PersistedStudioData {
        guard let data = try? Data(contentsOf: fileURL) else {
            return .initial()
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if var decoded = try? decoder.decode(PersistedStudioData.self, from: data) {
            let oldVersion = decoded.seededKitVersion ?? 0
            decoded.migrateIfNeeded()
            if oldVersion < PersistedStudioData.currentKitVersion {
                save(decoded)
            }
            return decoded
        }
        return .initial()
    }

    static func save(_ state: PersistedStudioData) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(state) {
            try? data.write(to: fileURL, options: [.atomic])
        }
    }
}
