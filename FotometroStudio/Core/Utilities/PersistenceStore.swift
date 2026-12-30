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
            activeCameraID: cameras[0].id,
            activeLensID: lenses[0].id,
            activeFilmID: films[0].id,
            activeFlashID: flashes[2].id,
            calibrationOffsetEV: 0.0,
            incidentOffsetEV: 0.0,
            distanceUnit: .meters,
            meteringMode: .centerWeighted,
            spotAngle: .five,
            priorityMode: .aperturePriority,
            frameGuide: .none,
            askFlashOnHold: true,
            showHistogram: true,
            showClippingOverlay: false
        )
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
        if let decoded = try? decoder.decode(PersistedStudioData.self, from: data) {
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
