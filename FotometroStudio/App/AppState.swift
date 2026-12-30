import Combine
import CoreGraphics
import Foundation
import SwiftUI

enum StudioTab: String, CaseIterable, Identifiable {
    case meter
    case flash
    case profiles
    case guide

    var id: String { rawValue }

    var label: String {
        switch self {
        case .meter: return "Medir"
        case .flash: return "Flash"
        case .profiles: return "Equipo"
        case .guide: return "Guía"
        }
    }

    var icon: String {
        switch self {
        case .meter: return "viewfinder"
        case .flash: return "bolt.fill"
        case .profiles: return "camera.aperture"
        case .guide: return "book.pages.fill"
        }
    }
}

enum GuideSubTab: String, CaseIterable, Identifiable {
    case docs = "Documentación"
    case log = "Registro"

    var id: String { rawValue }
}

@MainActor
final class AppState: ObservableObject {
    // MARK: - Navigation
    @Published var selectedTab: StudioTab = .meter
    @Published var guideSubTab: GuideSubTab = .docs

    // MARK: - Camera / Engine
    let meterEngine = LightMeterEngine()
    private var cancellables = Set<AnyCancellable>()
    private var saveWorkItem: DispatchWorkItem?

    // MARK: - Persisted Libraries
    @Published var cameras: [CameraProfile] { didSet { scheduleSave() } }
    @Published var lenses: [LensProfile] { didSet { scheduleSave() } }
    @Published var films: [FilmStockProfile] { didSet { scheduleSave() } }
    @Published var flashes: [FlashProfile] { didSet { scheduleSave() } }
    @Published var shootingProfiles: [ShootingProfile] { didSet { scheduleSave() } }
    @Published var logEntries: [MeterLogEntry] { didSet { scheduleSave() } }

    @Published var activeCameraID: UUID { didSet { scheduleSave() } }
    @Published var activeLensID: UUID { didSet { scheduleSave() } }
    @Published var activeFilmID: UUID { didSet { scheduleSave() } }
    @Published var activeFlashID: UUID { didSet { scheduleSave() } }

    // MARK: - Settings
    @Published var calibrationOffsetEV: Double { didSet { scheduleSave() } }
    @Published var incidentOffsetEV: Double { didSet { scheduleSave() } }
    @Published var distanceUnit: DistanceUnit { didSet { scheduleSave() } }
    @Published var meteringMode: MeteringMode { didSet { pushSamplingParams(); scheduleSave() } }
    @Published var spotAngle: SpotAngle { didSet { pushSamplingParams(); scheduleSave() } }
    @Published var priorityMode: ExposurePriorityMode { didSet { scheduleSave() } }
    @Published var frameGuide: FrameGuide { didSet { scheduleSave() } }
    @Published var askFlashOnHold: Bool { didSet { scheduleSave() } }
    @Published var showHistogram: Bool { didSet { scheduleSave() } }
    @Published var showClippingOverlay: Bool { didSet { scheduleSave() } }

    // MARK: - Live / Hold Metering State
    @Published var spotPoint: CGPoint = CGPoint(x: 0.5, y: 0.5) { didSet { pushSamplingParams() } }
    @Published var isHeld: Bool = false { didSet { pushSamplingParams() } }
    @Published var heldEV100: Double = 10.0
    @Published var heldKelvin: Double = 5500
    @Published var heldTint: Double = 0
    @Published var manualFallbackEV: Double = 10.0
    @Published var incidentMode: Bool = false
    @Published var exposureCompEV: Double = 0.0

    // MARK: - Filters & Bellows
    @Published var ndPreset: NDFilterPreset = .none
    @Published var customNDStops: Double = 0.0
    @Published var useCustomOpticalDensity: Bool = false
    @Published var customOpticalDensity: Double = 0.0
    @Published var bellowsEnabled: Bool = false
    @Published var bellowsExtensionMM: Double = 150.0

    // MARK: - Exposure Dial Targets
    @Published var desiredAperture: Double = 2.8
    @Published var desiredShutter: Double = 1.0 / 125.0
    @Published var desiredISO: Double = 100.0

    // MARK: - Multi-Spot & Pipette
    @Published var multiSpotSamples: [MeterSample] = []
    @Published var useMultiSpotAverage: Bool = false

    // MARK: - Active Flash Assistant State ("¿Usarás flash?")
    @Published var flashIntent: FlashUsageIntent = .undecided
    @Published var showFlashPromptBanner: Bool = false
    @Published var flashDistanceMeters: Double = 2.0
    @Published var flashModifier: FlashModifier = .softbox
    @Published var customModifierLossEV: Double = 1.5
    @Published var flashBalance: FlashAmbientBalance = .balancedFill
    @Published var customFlashRatioEV: Double = -1.0
    @Published var flashHSSEnabled: Bool = false
    @Published var inverseSquareBackgroundMeters: Double = 2.5

    // MARK: - Live Mirror for Smooth SwiftUI Updates
    @Published var liveReading: LiveMeterReading = LiveMeterReading()
    @Published var bulbSheetPresented: Bool = false
    @Published var toastMessage: String?

    init() {
        let loaded = PersistenceStore.load()
        self.cameras = loaded.cameras.isEmpty ? CameraProfile.defaults : loaded.cameras
        self.lenses = loaded.lenses.isEmpty ? LensProfile.defaults : loaded.lenses
        self.films = loaded.films.isEmpty ? FilmStockProfile.defaults : loaded.films
        self.flashes = loaded.flashes.isEmpty ? FlashProfile.defaults : loaded.flashes
        self.shootingProfiles = loaded.shootingProfiles.isEmpty ? ShootingProfile.defaults : loaded.shootingProfiles
        self.logEntries = loaded.logEntries

        self.activeCameraID = loaded.activeCameraID
        self.activeLensID = loaded.activeLensID
        self.activeFilmID = loaded.activeFilmID
        self.activeFlashID = loaded.activeFlashID

        self.calibrationOffsetEV = loaded.calibrationOffsetEV
        self.incidentOffsetEV = loaded.incidentOffsetEV
        self.distanceUnit = loaded.distanceUnit
        self.meteringMode = loaded.meteringMode
        self.spotAngle = loaded.spotAngle
        self.priorityMode = loaded.priorityMode
        self.frameGuide = loaded.frameGuide
        self.askFlashOnHold = loaded.askFlashOnHold
        self.showHistogram = loaded.showHistogram
        self.showClippingOverlay = loaded.showClippingOverlay

        self.desiredISO = self.films.first(where: { $0.id == loaded.activeFilmID })?.nominalISO ?? 100.0
        self.bellowsExtensionMM = self.lenses.first(where: { $0.id == loaded.activeLensID })?.focalLengthMM ?? 150.0

        meterEngine.$reading
            .receive(on: DispatchQueue.main)
            .sink { [weak self] next in
                self?.liveReading = next
            }
            .store(in: &cancellables)

        pushSamplingParams()
    }

    // MARK: - Active Profile Accessors

    var activeCamera: CameraProfile {
        cameras.first(where: { $0.id == activeCameraID }) ?? cameras[0]
    }

    var activeLens: LensProfile {
        lenses.first(where: { $0.id == activeLensID }) ?? lenses[0]
    }

    var activeFilm: FilmStockProfile {
        films.first(where: { $0.id == activeFilmID }) ?? films[0]
    }

    var activeFlash: FlashProfile {
        flashes.first(where: { $0.id == activeFlashID }) ?? flashes[0]
    }

    var isHSSAvailable: Bool {
        activeCamera.supportsHSS && activeFlash.supportsHSS
    }

    var effectiveNDStops: Double {
        if useCustomOpticalDensity {
            return ExposureMath.opticalDensityToStops(customOpticalDensity)
        }
        return max(ndPreset.stops, customNDStops)
    }

    var effectiveBellowsStops: Double {
        guard bellowsEnabled else { return 0.0 }
        return ExposureMath.bellowsFactorStops(
            extensionMM: bellowsExtensionMM,
            focalLengthMM: activeLens.focalLengthMM
        )
    }

    var isUsingCameraLive: Bool {
        meterEngine.isSessionRunning
    }

    var effectiveRawEV100: Double {
        if useMultiSpotAverage && !multiSpotSamples.isEmpty {
            let sum = multiSpotSamples.reduce(0.0) { $0 + $1.ev100 }
            return sum / Double(multiSpotSamples.count)
        }
        if isHeld {
            return heldEV100
        }
        if isUsingCameraLive {
            return liveReading.ev100
        }
        return manualFallbackEV
    }

    var effectiveKelvin: Double {
        if isHeld {
            return heldKelvin
        }
        return isUsingCameraLive ? liveReading.kelvin : 5500.0
    }

    var effectiveTint: Double {
        if isHeld {
            return heldTint
        }
        return isUsingCameraLive ? liveReading.tint : 0.0
    }

    /// Light Meter Ultra-style pipette delta: difference between current Spot point and Held (or Frame) EV.
    var pipetteDeltaEV: Double {
        let reference = isHeld ? heldEV100 : (isUsingCameraLive ? liveReading.frameEV100 : manualFallbackEV)
        let currentSpot = isUsingCameraLive ? liveReading.spotEV100 : manualFallbackEV
        return currentSpot - reference
    }

    var apertureScale: [Double] {
        let minF = max(activeCamera.minAperture, activeLens.maxAperture)
        let maxF = min(activeCamera.maxAperture, activeLens.minAperture)
        return ExposureMath.apertureScale(
            increment: activeCamera.stopIncrement,
            min: min(minF, maxF),
            max: max(minF, maxF)
        )
    }

    var shutterScale: [Double] {
        ExposureMath.shutterScale(
            increment: activeCamera.stopIncrement,
            minSeconds: activeCamera.minShutterSeconds,
            maxSeconds: activeCamera.maxShutterSeconds
        )
    }

    var isoScale: [Double] {
        ExposureMath.isoScale(
            increment: activeCamera.stopIncrement,
            minISO: activeCamera.minISO,
            maxISO: activeCamera.maxISO
        )
    }

    // MARK: - Computed Solutions

    var solution: ExposureSolution {
        ExposureMath.solve(
            mode: priorityMode,
            ev100Raw: effectiveRawEV100,
            calibrationOffsetEV: calibrationOffsetEV,
            incidentMode: incidentMode,
            incidentOffsetEV: incidentOffsetEV,
            exposureCompEV: exposureCompEV,
            ndStops: effectiveNDStops,
            bellowsStops: effectiveBellowsStops,
            desiredAperture: desiredAperture,
            desiredShutter: desiredShutter,
            desiredISO: desiredISO,
            camera: activeCamera,
            lens: activeLens,
            film: activeFilm
        )
    }

    var flashRecommendation: FlashRecommendation {
        let sol = solution
        return FlashMath.calculate(
            ambientEV100: sol.ev100Effective,
            ambientKelvin: effectiveKelvin,
            aperture: sol.aperture,
            shutterSeconds: sol.shutterSeconds,
            iso: sol.effectiveISO,
            ndStops: sol.ndStopsApplied + sol.bellowsStopsApplied,
            flash: activeFlash,
            camera: activeCamera,
            distanceMeters: flashDistanceMeters,
            modifier: flashModifier,
            customModifierLossEV: customModifierLossEV,
            balance: flashBalance,
            customRatioEV: customFlashRatioEV,
            hssEnabled: flashHSSEnabled
        )
    }

    // MARK: - Core Actions

    func startCamera() {
        meterEngine.start()
    }

    func stopCamera() {
        meterEngine.stop()
    }

    func pushSamplingParams() {
        meterEngine.updateSamplingParameters(
            mode: meteringMode,
            spotPoint: spotPoint,
            spotAngle: spotAngle,
            isHoldActive: isHeld
        )
    }

    func toggleHold() {
        HapticsManager.lock()
        if !isHeld {
            heldEV100 = isUsingCameraLive ? liveReading.ev100 : manualFallbackEV
            heldKelvin = isUsingCameraLive ? liveReading.kelvin : 5500.0
            heldTint = isUsingCameraLive ? liveReading.tint : 0.0
            isHeld = true
            if askFlashOnHold && flashIntent == .undecided {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    showFlashPromptBanner = true
                }
            }
        } else {
            isHeld = false
            useMultiSpotAverage = false
            withAnimation(.easeOut(duration: 0.2)) {
                showFlashPromptBanner = false
            }
        }
    }

    func setFlashIntent(_ intent: FlashUsageIntent) {
        HapticsManager.tap()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            flashIntent = intent
            showFlashPromptBanner = false
        }
        if intent == .useFlash {
            showToast("Asistente de flash activo: revisa los parámetros equilibrados")
        }
    }

    func applyAutoBalanceFlash() {
        let sol = solution
        let suggestion = FlashMath.autoBalance(
            ambientEV100: sol.ev100Effective,
            ndStops: sol.ndStopsApplied + sol.bellowsStopsApplied,
            desiredISO: sol.effectiveISO,
            balance: flashBalance,
            customRatioEV: customFlashRatioEV,
            camera: activeCamera,
            lens: activeLens,
            flash: activeFlash,
            distanceMeters: flashDistanceMeters,
            modifier: flashModifier,
            customModifierLossEV: customModifierLossEV
        )
        HapticsManager.success()
        desiredAperture = suggestion.aperture
        desiredShutter = suggestion.shutterSeconds
        desiredISO = suggestion.iso
        flashHSSEnabled = suggestion.useHSS
        priorityMode = .manual
        flashIntent = .useFlash
        showToast(suggestion.summary)
    }

    func addMultiSpotSample() {
        HapticsManager.tap()
        let ev = isUsingCameraLive ? liveReading.spotEV100 : manualFallbackEV
        let k = isUsingCameraLive ? liveReading.kelvin : 5500.0
        let sample = MeterSample(
            label: "P\(multiSpotSamples.count + 1)",
            ev100: ev,
            kelvin: k,
            normalizedX: Double(spotPoint.x),
            normalizedY: Double(spotPoint.y)
        )
        multiSpotSamples.append(sample)
        useMultiSpotAverage = true
        showToast("Muestra \(sample.label): EV \(Formatters.ev(ev)) añadida")
    }

    func clearMultiSpotSamples() {
        HapticsManager.tap()
        multiSpotSamples.removeAll()
        useMultiSpotAverage = false
    }

    func multiSpotSpreadEV() -> Double {
        guard let minEV = multiSpotSamples.map(\.ev100).min(),
              let maxEV = multiSpotSamples.map(\.ev100).max() else {
            return 0.0
        }
        return maxEV - minEV
    }

    func applyShootingProfile(_ profile: ShootingProfile) {
        HapticsManager.tap()
        activeCameraID = profile.cameraID
        activeLensID = profile.lensID
        activeFilmID = profile.filmID
        activeFlashID = profile.flashID
        desiredISO = activeFilm.nominalISO
        bellowsExtensionMM = activeLens.focalLengthMM
        clampTargetsToCurrentGear()
        showToast("Perfil activado: \(profile.name)")
    }

    func clampTargetsToCurrentGear() {
        desiredAperture = ExposureMath.nearestValue(desiredAperture, in: apertureScale)
        desiredShutter = ExposureMath.nearestValue(desiredShutter, in: shutterScale)
        desiredISO = ExposureMath.nearestValue(desiredISO, in: isoScale)
    }

    func saveCurrentLogEntry(note: String) {
        let sol = solution
        let usingFlash = (flashIntent == .useFlash)
        let rec = flashRecommendation
        let entry = MeterLogEntry(
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            modeCode: priorityMode.code,
            meteringLabel: meteringMode.label + (incidentMode ? " (Inc.)" : ""),
            ev100: sol.ev100Effective,
            kelvin: effectiveKelvin,
            aperture: sol.aperture,
            shutterSeconds: sol.shutterSeconds,
            correctedShutterSeconds: sol.correctedShutterSeconds,
            iso: sol.effectiveISO,
            ndStops: sol.ndStopsApplied + sol.bellowsStopsApplied,
            cameraName: activeCamera.name,
            lensName: activeLens.name,
            filmName: activeFilm.name,
            usedFlash: usingFlash,
            flashSummary: usingFlash
                ? "\(rec.powerLabel) · \(Formatters.distance(rec.distanceMeters, unit: distanceUnit)) · \(flashModifier.label)"
                : nil,
            gelCode: usingFlash ? rec.gel.shortCode : nil
        )
        logEntries.insert(entry, at: 0)
        HapticsManager.success()
        showToast("Lectura guardada en Registro")
    }

    func exportLogCSV() -> String {
        var rows = [MeterLogEntry.csvHeader()]
        rows.append(contentsOf: logEntries.map { $0.csvRow() })
        return rows.joined(separator: "\n")
    }

    func exportLogText() -> String {
        guard !logEntries.isEmpty else { return "Sin lecturas guardadas." }
        return logEntries.map { $0.readableBlock() }.joined(separator: "\n\n")
    }

    func openDocumentation() {
        HapticsManager.tap()
        guideSubTab = .docs
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            selectedTab = .guide
        }
    }

    func showToast(_ message: String) {
        withAnimation(.easeInOut(duration: 0.2)) {
            toastMessage = message
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            guard let self, self.toastMessage == message else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self.toastMessage = nil
            }
        }
    }

    // MARK: - Persistence

    private func scheduleSave() {
        saveWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            let snapshot = PersistedStudioData(
                cameras: self.cameras,
                lenses: self.lenses,
                films: self.films,
                flashes: self.flashes,
                shootingProfiles: self.shootingProfiles,
                logEntries: self.logEntries,
                activeCameraID: self.activeCameraID,
                activeLensID: self.activeLensID,
                activeFilmID: self.activeFilmID,
                activeFlashID: self.activeFlashID,
                calibrationOffsetEV: self.calibrationOffsetEV,
                incidentOffsetEV: self.incidentOffsetEV,
                distanceUnit: self.distanceUnit,
                meteringMode: self.meteringMode,
                spotAngle: self.spotAngle,
                priorityMode: self.priorityMode,
                frameGuide: self.frameGuide,
                askFlashOnHold: self.askFlashOnHold,
                showHistogram: self.showHistogram,
                showClippingOverlay: self.showClippingOverlay,
                seededKitVersion: PersistedStudioData.currentKitVersion
            )
            PersistenceStore.save(snapshot)
        }
        saveWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }
}
