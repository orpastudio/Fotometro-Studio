import SwiftUI

struct ProfilesScreen: View {
    @EnvironmentObject private var appState: AppState
    @State private var activeSection: GearTab = .quick
    @State private var showAddCamera = false
    @State private var showAddLens = false
    @State private var showAddFilm = false
    @State private var showAddFlash = false
    @State private var showAddShooting = false

    enum GearTab: String, CaseIterable, Identifiable {
        case quick = "Rápidos"
        case cameras = "Cámaras"
        case lenses = "Lentes"
        case films = "Películas"
        case flashes = "Flashes"

        var id: String { rawValue }

        var description: String {
            switch self {
            case .quick: return "Combina cámara, lente, película y flash para cambiar todo tu equipo en un solo toque."
            case .cameras: return "Define rangos reales, incrementos de paso (1, ½, ⅓ EV), velocidad X-Sync y soporte HSS."
            case .lenses: return "Registra focales, apertura máxima/mínima y compensación EV por objetivo."
            case .films: return "Emulsiones analógicas o sensor digital con Push/Pull y factor de reciprocidad."
            case .flashes: return "Unidades de flash/strobe con Número Guía (GN), potencia mínima y Kelvin nativo."
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 12) {
                    // Editorial Banner
                    ZStack(alignment: .bottomLeading) {
                        Image("doc_profiles_hero")
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 112)
                            .clipped()

                        LinearGradient(
                            colors: [Color.black.opacity(0.18), Color.black.opacity(0.75), Color.black.opacity(0.92)],
                            startPoint: .top,
                            endPoint: .bottom
                        )

                        VStack(alignment: .leading, spacing: 3) {
                            Text("EQUIPO PERSONALIZADO")
                                .font(.system(size: 9.5, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(MeterTheme.studioOrange)
                            Text("Perfiles Ilimitados")
                                .font(.system(size: 19, weight: .bold))
                                .foregroundStyle(.white)
                            Text(activeSection.description)
                                .font(.system(size: 11.2))
                                .foregroundStyle(MeterTheme.textSecondary)
                                .lineLimit(2)
                        }
                        .padding(14)
                    }
                    .frame(height: 112)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.28), lineWidth: 0.9)
                    )

                    // Category Tabs
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(GearTab.allCases) { tab in
                                let active = activeSection == tab
                                Button {
                                    HapticsManager.tap()
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                        activeSection = tab
                                    }
                                } label: {
                                    Text(tab.rawValue)
                                        .font(.system(size: 12, weight: active ? .bold : .medium))
                                        .foregroundStyle(active ? MeterTheme.activeInk : .white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .studioCapsule(active: active, color: MeterTheme.studioOrange, tintOpacity: 0.36)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Active Section Glass Cards
                    switch activeSection {
                    case .quick:
                        quickProfilesCards
                        globalSettingsCard
                    case .cameras:
                        camerasCards
                    case .lenses:
                        lensesCards
                    case .films:
                        filmsCards
                    case .flashes:
                        flashesCards
                    }

                    // App Version & ORPA Studio Copyright
                    AppVersionFooterCard()
                        .padding(.top, 4)
                }
                .padding(.horizontal, 14)
                .padding(.top, 6)
                .padding(.bottom, 108)
            }
            .background(StudioGradientBackdrop(accent: MeterTheme.studioOrange))
            .navigationTitle("Equipo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        switch activeSection {
                        case .quick: showAddShooting = true
                        case .cameras: showAddCamera = true
                        case .lenses: showAddLens = true
                        case .films: showAddFilm = true
                        case .flashes: showAddFlash = true
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(MeterTheme.studioOrange)
                    }
                }
            }
            .sheet(isPresented: $showAddShooting) { AddShootingProfileSheet().environmentObject(appState) }
            .sheet(isPresented: $showAddCamera) { AddCameraSheet().environmentObject(appState) }
            .sheet(isPresented: $showAddLens) { AddLensSheet().environmentObject(appState) }
            .sheet(isPresented: $showAddFilm) { AddFilmSheet().environmentObject(appState) }
            .sheet(isPresented: $showAddFlash) { AddFlashSheet().environmentObject(appState) }
        }
    }

    // MARK: - Cards

    private var quickProfilesCards: some View {
        VStack(spacing: 10) {
            SectionHintHeader(
                title: "Perfiles Rápidos de Disparo",
                subtitle: "Activa una configuración completa desde aquí o desde la cápsula EV en Medir."
            )
            ForEach(appState.shootingProfiles) { profile in
                let cam = appState.cameras.first(where: { $0.id == profile.cameraID })?.name ?? "Cámara"
                let lens = appState.lenses.first(where: { $0.id == profile.lensID })?.name ?? "Lente"
                let film = appState.films.first(where: { $0.id == profile.filmID })?.name ?? "Película"
                let isCurrent = appState.activeCameraID == profile.cameraID
                    && appState.activeLensID == profile.lensID
                    && appState.activeFilmID == profile.filmID

                Button {
                    appState.applyShootingProfile(profile)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(profile.name)
                                .font(.system(size: 14.5, weight: .bold))
                                .foregroundStyle(.white)
                            Text("\(cam) · \(lens) · \(film)")
                                .font(.system(size: 11.2))
                                .foregroundStyle(MeterTheme.textSecondary)
                        }
                        Spacer()
                        if isCurrent {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(MeterTheme.studioOrange)
                        }
                        Button {
                            appState.shootingProfiles.removeAll { $0.id == profile.id }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 12))
                                .foregroundStyle(MeterTheme.textMuted)
                                .padding(.leading, 6)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(14)
                    .studioCard(cornerRadius: 18, tintOpacity: 0.42, accentBorder: isCurrent ? MeterTheme.studioOrange : nil)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var globalSettingsCard: some View {
        VStack(spacing: 12) {
            SectionHintHeader(
                title: "Preferencias Globales",
                subtitle: "Ajustes generales del comportamiento de medición y unidades."
            )

            HStack {
                Text("Unidades de distancia")
                    .font(.system(size: 13))
                    .foregroundStyle(.white)
                Spacer()
                Picker("", selection: $appState.distanceUnit) {
                    Text("Metros (m)").tag(DistanceUnit.meters)
                    Text("Pies (ft)").tag(DistanceUnit.feet)
                }
                .tint(MeterTheme.studioOrange)
            }

            Divider().overlay(Color.white.opacity(0.08))

            Toggle("Preguntar por flash al bloquear (HOLD)", isOn: $appState.askFlashOnHold)
                .font(.system(size: 13))
                .foregroundStyle(.white)
                .tint(MeterTheme.studioOrange)

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                Text("Calibración reflejada")
                    .font(.system(size: 13))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(Formatters.signedEV(appState.calibrationOffsetEV)) EV")
                    .monoNumeric(13, weight: .bold)
                    .foregroundStyle(MeterTheme.studioOrange)
            }
        }
        .padding(15)
        .studioCard(cornerRadius: 22, tintOpacity: 0.42)
    }

    private var camerasCards: some View {
        VStack(spacing: 9) {
            SectionHintHeader(
                title: "Cámaras Guardadas",
                subtitle: "Toca una cámara para usar sus límites de apertura, obturación, ISO y X-Sync."
            )
            ForEach(appState.cameras) { cam in
                let isSelected = appState.activeCameraID == cam.id
                Button {
                    HapticsManager.tap()
                    appState.activeCameraID = cam.id
                    appState.clampTargetsToCurrentGear()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(cam.name)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                            Text("X-Sync \(Formatters.shutter(cam.maxXSyncSeconds)) · \(cam.stopIncrement.label) · \(cam.supportsHSS ? "HSS" : "Sin HSS") · ISO \(Int(cam.minISO))–\(Int(cam.maxISO))")
                                .font(.system(size: 11))
                                .foregroundStyle(MeterTheme.textSecondary)
                        }
                        Spacer()
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(MeterTheme.studioOrange)
                        }
                        if appState.cameras.count > 1 {
                            Button {
                                appState.cameras.removeAll { $0.id == cam.id }
                                if !appState.cameras.contains(where: { $0.id == appState.activeCameraID }) {
                                    appState.activeCameraID = appState.cameras[0].id
                                }
                            } label: {
                                Image(systemName: "trash").font(.system(size: 12)).foregroundStyle(MeterTheme.textMuted).padding(.leading, 6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(14)
                    .studioCard(cornerRadius: 18, tintOpacity: 0.42, accentBorder: isSelected ? MeterTheme.studioOrange : nil)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var lensesCards: some View {
        VStack(spacing: 9) {
            SectionHintHeader(
                title: "Lentes Desmontables",
                subtitle: "Limita los diafragmas disponibles según la óptica montada en tu cámara."
            )
            ForEach(appState.lenses) { lens in
                let isSelected = appState.activeLensID == lens.id
                Button {
                    HapticsManager.tap()
                    appState.activeLensID = lens.id
                    appState.bellowsExtensionMM = lens.focalLengthMM
                    appState.clampTargetsToCurrentGear()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(lens.name)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                            Text("\(Int(lens.focalLengthMM))mm (eq. FF \(Int((lens.focalLengthMM * 1.5).rounded()))mm) · \(Formatters.aperture(lens.maxAperture))–\(Formatters.aperture(lens.minAperture)) · Pulso ≥\(Formatters.shutter(lens.safeHandheldDXSeconds))")
                                .font(.system(size: 11))
                                .foregroundStyle(MeterTheme.textSecondary)
                        }
                        Spacer()
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(MeterTheme.studioOrange)
                        }
                        if appState.lenses.count > 1 {
                            Button {
                                appState.lenses.removeAll { $0.id == lens.id }
                                if !appState.lenses.contains(where: { $0.id == appState.activeLensID }) {
                                    appState.activeLensID = appState.lenses[0].id
                                }
                            } label: {
                                Image(systemName: "trash").font(.system(size: 12)).foregroundStyle(MeterTheme.textMuted).padding(.leading, 6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(14)
                    .studioCard(cornerRadius: 18, tintOpacity: 0.42, accentBorder: isSelected ? MeterTheme.studioOrange : nil)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var filmsCards: some View {
        VStack(spacing: 9) {
            SectionHintHeader(
                title: "Películas y Sensor Digital",
                subtitle: "Aplica automáticamente Push/Pull y falla de reciprocidad en exposiciones largas."
            )
            ForEach(appState.films) { film in
                let isSelected = appState.activeFilmID == film.id
                Button {
                    HapticsManager.tap()
                    appState.activeFilmID = film.id
                    appState.desiredISO = film.nominalISO
                    appState.clampTargetsToCurrentGear()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(film.name)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(.white)
                                Text(film.category.label)
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(MeterTheme.studioAmber)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(MeterTheme.studioAmber.opacity(0.16), in: Capsule())
                            }
                            if film.reciprocityEnabled {
                                Text("ISO \(Int(film.nominalISO)) · Recip. p=\(String(format: "%.2f", film.reciprocityExponent)) desde \(Int(film.reciprocityThresholdSeconds))s")
                                    .font(.system(size: 11))
                                    .foregroundStyle(MeterTheme.textSecondary)
                            } else {
                                Text("ISO \(Int(film.nominalISO)) · Sin falla de reciprocidad")
                                    .font(.system(size: 11))
                                    .foregroundStyle(MeterTheme.textSecondary)
                            }
                        }
                        Spacer()
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(MeterTheme.studioOrange)
                        }
                        if appState.films.count > 1 {
                            Button {
                                appState.films.removeAll { $0.id == film.id }
                                if !appState.films.contains(where: { $0.id == appState.activeFilmID }) {
                                    appState.activeFilmID = appState.films[0].id
                                }
                            } label: {
                                Image(systemName: "trash").font(.system(size: 12)).foregroundStyle(MeterTheme.textMuted).padding(.leading, 6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(14)
                    .studioCard(cornerRadius: 18, tintOpacity: 0.42, accentBorder: isSelected ? MeterTheme.studioOrange : nil)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var flashesCards: some View {
        VStack(spacing: 9) {
            SectionHintHeader(
                title: "Flashes y Strobes",
                subtitle: "El flash activo determina el alcance, Número Guía y gel sugerido en Medir y Flash."
            )
            ForEach(appState.flashes) { flash in
                let isSelected = appState.activeFlashID == flash.id
                Button {
                    HapticsManager.tap()
                    appState.activeFlashID = flash.id
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(flash.name)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                            let ws = flash.wattSeconds.map { " · \($0)Ws" } ?? ""
                            Text("GN \(Int(flash.guideNumberISO100Meters))m\(ws) · Mín 1/\(flash.minPowerDenominator) · \(Int(flash.colorTemperatureKelvin))K")
                                .font(.system(size: 11))
                                .foregroundStyle(MeterTheme.textSecondary)
                        }
                        Spacer()
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(MeterTheme.studioOrange)
                        }
                        if appState.flashes.count > 1 {
                            Button {
                                appState.flashes.removeAll { $0.id == flash.id }
                                if !appState.flashes.contains(where: { $0.id == appState.activeFlashID }) {
                                    appState.activeFlashID = appState.flashes[0].id
                                }
                            } label: {
                                Image(systemName: "trash").font(.system(size: 12)).foregroundStyle(MeterTheme.textMuted).padding(.leading, 6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(14)
                    .studioCard(cornerRadius: 18, tintOpacity: 0.42, accentBorder: isSelected ? MeterTheme.studioOrange : nil)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Add Profile Sheets (unchanged core logic, Liquid Glass dark backdrop)

private struct AddShootingProfileSheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var cameraID = UUID()
    @State private var lensID = UUID()
    @State private var filmID = UUID()
    @State private var flashID = UUID()

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nombre (ej. Boda Exterior)", text: $name)
                Picker("Cámara", selection: $cameraID) {
                    ForEach(appState.cameras) { Text($0.name).tag($0.id) }
                }
                Picker("Lente", selection: $lensID) {
                    ForEach(appState.lenses) { Text($0.name).tag($0.id) }
                }
                Picker("Película / Sensor", selection: $filmID) {
                    ForEach(appState.films) { Text($0.name).tag($0.id) }
                }
                Picker("Flash", selection: $flashID) {
                    ForEach(appState.flashes) { Text($0.name).tag($0.id) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(StudioGradientBackdrop())
            .navigationTitle("Nuevo Perfil Rápido")
            .onAppear {
                cameraID = appState.activeCameraID
                lensID = appState.activeLensID
                filmID = appState.activeFilmID
                flashID = appState.activeFlashID
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        appState.shootingProfiles.append(ShootingProfile(
                            name: name.isEmpty ? "Perfil Personalizado" : name,
                            cameraID: cameraID,
                            lensID: lensID,
                            filmID: filmID,
                            flashID: flashID
                        ))
                        dismiss()
                    }
                    .foregroundStyle(MeterTheme.studioOrange)
                }
            }
        }
    }
}

private struct AddCameraSheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var xSyncDenom: Double = 250
    @State private var supportsHSS = true
    @State private var minISO: Double = 100
    @State private var maxISO: Double = 6400
    @State private var minF: Double = 1.4
    @State private var maxF: Double = 22
    @State private var increment: StopIncrement = .third

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nombre (ej. Leica M6 / Sony A7IV)", text: $name)
                Picker("Incremento de pasos", selection: $increment) {
                    ForEach(StopIncrement.allCases) { Text($0.label).tag($0) }
                }
                HStack {
                    Text("X-Sync: 1/\(Int(xSyncDenom))")
                    Slider(value: $xSyncDenom, in: 30...1000, step: 10)
                }
                Toggle("Soporta HSS", isOn: $supportsHSS)
                HStack {
                    Text("ISO mín: \(Int(minISO))")
                    Slider(value: $minISO, in: 12...400, step: 12)
                }
                HStack {
                    Text("ISO máx: \(Int(maxISO))")
                    Slider(value: $maxISO, in: 400...102400, step: 400)
                }
                HStack {
                    Text(String(format: "f/ mín: %.1f", minF))
                    Slider(value: $minF, in: 0.95...8.0, step: 0.1)
                }
                HStack {
                    Text(String(format: "f/ máx: %.0f", maxF))
                    Slider(value: $maxF, in: 8...64, step: 1)
                }
            }
            .scrollContentBackground(.hidden)
            .background(StudioGradientBackdrop())
            .navigationTitle("Nueva Cámara")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        appState.cameras.append(CameraProfile(
                            name: name.isEmpty ? "Cámara Personalizada" : name,
                            maxXSyncSeconds: 1.0 / max(xSyncDenom, 15),
                            supportsHSS: supportsHSS,
                            minISO: minISO,
                            maxISO: max(maxISO, minISO),
                            minShutterSeconds: 1.0 / 8000.0,
                            maxShutterSeconds: 30.0,
                            minAperture: minF,
                            maxAperture: max(maxF, minF),
                            stopIncrement: increment
                        ))
                        dismiss()
                    }
                    .foregroundStyle(MeterTheme.studioOrange)
                }
            }
        }
    }
}

private struct AddLensSheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var focal: Double = 50
    @State private var maxF: Double = 1.8
    @State private var minF: Double = 22
    @State private var offsetEV: Double = 0

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nombre (ej. Summicron 50mm)", text: $name)
                HStack {
                    Text("Focal: \(Int(focal)) mm")
                    Slider(value: $focal, in: 14...400, step: 1)
                }
                HStack {
                    Text(String(format: "Apertura máx: f/%.1f", maxF))
                    Slider(value: $maxF, in: 0.95...8.0, step: 0.1)
                }
                HStack {
                    Text(String(format: "Apertura mín: f/%.0f", minF))
                    Slider(value: $minF, in: 8...64, step: 1)
                }
                HStack {
                    Text("Offset EV: \(Formatters.signedEV(offsetEV))")
                    Slider(value: $offsetEV, in: -2.0...2.0, step: 0.1)
                }
            }
            .scrollContentBackground(.hidden)
            .background(StudioGradientBackdrop())
            .navigationTitle("Nuevo Lente")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        appState.lenses.append(LensProfile(
                            name: name.isEmpty ? "\(Int(focal))mm f/\(String(format: "%.1f", maxF))" : name,
                            focalLengthMM: focal,
                            maxAperture: maxF,
                            minAperture: max(minF, maxF),
                            evOffset: offsetEV
                        ))
                        dismiss()
                    }
                    .foregroundStyle(MeterTheme.studioOrange)
                }
            }
        }
    }
}

private struct AddFilmSheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var brand = ""
    @State private var category: FilmCategory = .blackAndWhite
    @State private var iso: Double = 400
    @State private var pushPull: Double = 0
    @State private var recipEnabled = true
    @State private var threshold: Double = 1.0
    @State private var exponent: Double = 1.31

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nombre (ej. Kodak Vision3 500T)", text: $name)
                TextField("Marca", text: $brand)
                Picker("Tipo", selection: $category) {
                    ForEach(FilmCategory.allCases) { Text($0.label).tag($0) }
                }
                HStack {
                    Text("ISO nominal: \(Int(iso))")
                    Slider(value: $iso, in: 25...3200, step: 25)
                }
                HStack {
                    Text("Push / Pull: \(Formatters.signedEV(pushPull)) EV")
                    Slider(value: $pushPull, in: -2.0...3.0, step: 0.5)
                }
                Toggle("Falla de reciprocidad", isOn: $recipEnabled)
                if recipEnabled {
                    HStack {
                        Text("Umbral: \(Int(threshold)) s")
                        Slider(value: $threshold, in: 1...120, step: 1)
                    }
                    HStack {
                        Text(String(format: "Exponente p: %.2f", exponent))
                        Slider(value: $exponent, in: 1.05...1.70, step: 0.01)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(StudioGradientBackdrop())
            .navigationTitle("Nueva Película / Sensor")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        appState.films.append(FilmStockProfile(
                            name: name.isEmpty ? "Película Personalizada" : name,
                            brand: brand.isEmpty ? "Custom" : brand,
                            category: category,
                            nominalISO: iso,
                            pushPullStops: pushPull,
                            reciprocityEnabled: recipEnabled,
                            reciprocityThresholdSeconds: threshold,
                            reciprocityExponent: exponent,
                            notes: "Perfil creado por usuario."
                        ))
                        dismiss()
                    }
                    .foregroundStyle(MeterTheme.studioOrange)
                }
            }
        }
    }
}

private struct AddFlashSheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var gn: Double = 45
    @State private var minDenom: Int = 128
    @State private var kelvin: Double = 5600
    @State private var supportsHSS = true
    @State private var hssLoss: Double = 1.5

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nombre (ej. Godox AD400 Pro)", text: $name)
                HStack {
                    Text("Número Guía (ISO 100, m): \(Int(gn))")
                    Slider(value: $gn, in: 8...150, step: 1)
                }
                Picker("Potencia mínima", selection: $minDenom) {
                    Text("1/16").tag(16)
                    Text("1/32").tag(32)
                    Text("1/64").tag(64)
                    Text("1/128").tag(128)
                    Text("1/256").tag(256)
                    Text("1/512").tag(512)
                }
                HStack {
                    Text("Temperatura flash: \(Int(kelvin))K")
                    Slider(value: $kelvin, in: 4500...6500, step: 100)
                }
                Toggle("Soporta HSS", isOn: $supportsHSS)
                if supportsHSS {
                    HStack {
                        Text(String(format: "Pérdida base HSS: %.1f EV", hssLoss))
                        Slider(value: $hssLoss, in: 0.5...3.0, step: 0.1)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(StudioGradientBackdrop())
            .navigationTitle("Nuevo Flash")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        appState.flashes.append(FlashProfile(
                            name: name.isEmpty ? "Flash GN \(Int(gn))" : name,
                            guideNumberISO100Meters: gn,
                            minPowerDenominator: minDenom,
                            colorTemperatureKelvin: kelvin,
                            supportsHSS: supportsHSS,
                            hssBaseLossEV: hssLoss,
                            wattSeconds: nil,
                            notes: "Perfil creado por usuario."
                        ))
                        dismiss()
                    }
                    .foregroundStyle(MeterTheme.studioOrange)
                }
            }
        }
    }
}
