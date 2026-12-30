import SwiftUI

struct MeterScreen: View {
    @EnvironmentObject private var appState: AppState
    @State private var showToolsSheet = false
    @State private var showSaveNoteSheet = false
    @State private var activeDial: ActiveDial? = nil
    @State private var noteDraft = ""

    enum ActiveDial: String, Identifiable {
        case aperture
        case shutter
        case iso
        case evManual

        var id: String { rawValue }
    }

    var body: some View {
        let sol = appState.solution
        let flashRec = appState.flashRecommendation

        ZStack {
            // 1) FULL-SCREEN VERTICAL CAMERA MONITOR (Zero safe-area offset, edge-to-edge)
            GeometryReader { fullGeo in
                let w = fullGeo.size.width
                let h = fullGeo.size.height

                ZStack {
                    if appState.isUsingCameraLive {
                        CameraPreviewView(session: appState.meterEngine.session)
                            .frame(width: w, height: h)
                            .clipped()
                    } else {
                        StudioGradientBackdrop(accent: MeterTheme.studioOrange)
                        VStack(spacing: 10) {
                            Image(systemName: "camera.metering.center.weighted")
                                .font(.system(size: 42, weight: .light))
                                .foregroundStyle(MeterTheme.studioOrange.opacity(0.85))
                            Text(appState.meterEngine.cameraUnavailableReason ?? "Iniciando cámara en pantalla completa…")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(MeterTheme.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                            Button {
                                HapticsManager.tap()
                                activeDial = .evManual
                            } label: {
                                Label("Ajustar EV manual", systemImage: "slider.horizontal.3")
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .studioCapsule(active: false)
                            }
                            .buttonStyle(.plain)
                        }
                        .offset(y: -48)
                    }

                    // 2) Subtle Top & Bottom Cinematic Scrims (keep glass razor-sharp)
                    VStack(spacing: 0) {
                        LinearGradient(
                            colors: [Color.black.opacity(0.55), Color.clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 150)
                        Spacer()
                        LinearGradient(
                            colors: [Color.clear, Color.black.opacity(0.70)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 310)
                    }
                    .allowsHitTesting(false)

                    // 3) Clipping border glow (only when enabled & clipping)
                    if appState.showClippingOverlay && appState.liveReading.isClippingLikely {
                        Rectangle()
                            .strokeBorder(
                                appState.liveReading.highlightClipPercent > 8 ? MeterTheme.alertRed : MeterTheme.liquidIce,
                                lineWidth: 4
                            )
                            .allowsHitTesting(false)
                    }

                    // 4) Optional Frame Guides (full-screen coordinate space)
                    if let ratio = appState.frameGuide.aspectRatio {
                        frameGuideOverlay(width: w, height: h, ratio: ratio)
                    }

                    // 5) Full-Screen Center-Weighted Circle
                    if appState.meteringMode == .centerWeighted && !appState.isHeld {
                        Circle()
                            .strokeBorder(Color.white.opacity(0.62), style: StrokeStyle(lineWidth: 1.3, dash: [6, 5]))
                            .frame(width: min(w, h) * 0.34, height: min(w, h) * 0.34)
                            .position(x: w * 0.5, y: h * 0.42)
                            .allowsHitTesting(false)
                    }

                    // Interactive Gesture Surface for Spot Drag & Tap-to-Expose
                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    guard appState.meteringMode == .spot else { return }
                                    let nx = min(max(value.location.x / max(w, 1), 0.06), 0.94)
                                    let ny = min(max(value.location.y / max(h, 1), 0.12), 0.68)
                                    appState.spotPoint = CGPoint(x: nx, y: ny)
                                }
                                .onEnded { value in
                                    let nx = min(max(value.location.x / max(w, 1), 0.06), 0.94)
                                    let ny = min(max(value.location.y / max(h, 1), 0.12), 0.68)
                                    appState.spotPoint = CGPoint(x: nx, y: ny)
                                    if appState.isUsingCameraLive && !appState.isHeld {
                                        let sx = ny
                                        let sy = appState.meterEngine.isFrontCameraActive ? nx : (1.0 - nx)
                                        appState.meterEngine.focusAndExpose(at: CGPoint(x: sx, y: sy))
                                    }
                                    if activeDial != nil {
                                        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                            activeDial = nil
                                        }
                                    }
                                }
                        )

                    if appState.meteringMode == .spot || appState.isHeld {
                        let ptX = appState.spotPoint.x * w
                        let ptY = appState.spotPoint.y * h
                        let reticleSize = max(min(w, h) * appState.spotAngle.reticleFraction * 1.15, 34)

                        ZStack {
                            Circle()
                                .strokeBorder(
                                    appState.isHeld ? MeterTheme.liquidIce : MeterTheme.studioOrange,
                                    lineWidth: 2
                                )
                                .frame(width: reticleSize, height: reticleSize)
                                .shadow(color: (appState.isHeld ? MeterTheme.liquidIce : MeterTheme.studioOrange).opacity(0.6), radius: 8)
                            Circle()
                                .fill(appState.isHeld ? MeterTheme.liquidIce : MeterTheme.studioOrange)
                                .frame(width: 5, height: 5)

                            Text("Δ \(Formatters.signedEV(appState.pipetteDeltaEV)) EV")
                                .monoNumeric(10.5, weight: .bold)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3.5)
                                .studioCapsule(active: false, tintOpacity: 0.55)
                                .offset(y: -(reticleSize * 0.5 + 18))
                        }
                        .position(x: ptX, y: ptY)
                        .allowsHitTesting(false)
                    }
                }
            }
            .ignoresSafeArea()

            // 6) FLOATING LIQUID GLASS HUD (Automatically respects Dynamic Island & Home Indicator)
            VStack(spacing: 10) {
                    topFloatingBar(sol: sol)

                    // Status badges + Optional Floating Histogram
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 5) {
                            if appState.isHeld {
                                Label("HOLD", systemImage: "lock.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(MeterTheme.activeInk)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .studioCapsule(active: true, color: MeterTheme.liquidIce)
                            }
                            if appState.incidentMode {
                                Label("INCIDENTE", systemImage: "sun.max.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(MeterTheme.activeInk)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .studioCapsule(active: true, color: MeterTheme.studioAmber)
                            }
                            if sol.ndStopsApplied > 0.05 {
                                Text("ND +\(String(format: "%.1f", sol.ndStopsApplied)) EV")
                                    .monoNumeric(10, weight: .bold)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .studioCapsule(active: false, tintOpacity: 0.45)
                            }
                            if sol.bellowsStopsApplied > 0.05 {
                                Text("Fuelle +\(String(format: "%.1f", sol.bellowsStopsApplied)) EV")
                                    .monoNumeric(10, weight: .bold)
                                    .foregroundStyle(MeterTheme.studioAmber)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .studioCapsule(active: false, tintOpacity: 0.45)
                            }
                        }

                        Spacer()

                        if appState.showHistogram && appState.isUsingCameraLive {
                            HistogramView(
                                bins: appState.liveReading.histogram,
                                highlightClipPercent: appState.liveReading.highlightClipPercent,
                                shadowClipPercent: appState.liveReading.shadowClipPercent
                            )
                            .frame(width: 118)
                        }
                    }

                    Spacer()

                    // Multi-Spot compact floating strip (if any samples recorded)
                    if !appState.multiSpotSamples.isEmpty {
                        floatingMultiSpotStrip
                    }

                    // Active Flash Prompt OR Compact Balanced Flash Pill
                    floatingFlashOverlay(flashRec: flashRec)

                    // Floating Precision Dial Drawer (appears only when user taps f/, t, ISO or EV!)
                    if let dial = activeDial {
                        floatingDialDrawer(for: dial)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    // Floating Lens + Incident + Multi-Spot Row
                    floatingLensUtilityBar(sol: sol)

                // Minimal Floating Bottom Exposure Dock
                bottomGlassDock(sol: sol)
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 76)
        }
        .sheet(isPresented: $showToolsSheet) {
            MeterToolsSheet()
                .environmentObject(appState)
                .presentationDetents([.large])
                .presentationBackground(MeterTheme.oledBlack)
        }
        .sheet(isPresented: $showSaveNoteSheet) {
            saveNoteSheet
                .presentationDetents([.fraction(0.40)])
                .presentationBackground(MeterTheme.oledBlack)
        }
    }

    // MARK: - Top Floating Glass Bar

    private func topFloatingBar(sol: ExposureSolution) -> some View {
        HStack(spacing: 7) {
            // Compact Profile + EV + Kelvin Glass Pill
            Menu {
                ForEach(appState.shootingProfiles) { profile in
                    Button {
                        appState.applyShootingProfile(profile)
                    } label: {
                        Label(profile.name, systemImage: "camera.aperture")
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    HStack(spacing: 3) {
                        Text("EV")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(MeterTheme.studioOrange)
                        Text(Formatters.ev(sol.ev100Effective))
                            .monoNumeric(14, weight: .bold)
                            .foregroundStyle(.white)
                    }

                    Rectangle()
                        .fill(Color.white.opacity(0.22))
                        .frame(width: 1, height: 14)

                    Text(Formatters.kelvin(appState.effectiveKelvin))
                        .monoNumeric(11.5, weight: .semibold)
                        .foregroundStyle(kelvinTintColor(appState.effectiveKelvin))

                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(MeterTheme.textMuted)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8.5)
                .studioCapsule(active: false, tintOpacity: 0.36)
            }

            Spacer(minLength: 4)

            // Histogram toggle circle
            Button {
                HapticsManager.tap()
                withAnimation(.easeInOut(duration: 0.2)) {
                    appState.showHistogram.toggle()
                }
            } label: {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(appState.showHistogram ? MeterTheme.studioOrange : .white)
                    .frame(width: 36, height: 36)
                    .studioCapsule(active: false, tintOpacity: 0.36)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Mostrar u ocultar histograma")

            // Filters & Calibration
            Button {
                HapticsManager.tap()
                showToolsSheet = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(hasActiveAdjustments ? MeterTheme.studioOrange : .white)
                    .frame(width: 36, height: 36)
                    .studioCapsule(active: false, tintOpacity: 0.36)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Filtros y calibración")

            // Quick jump to Documentation
            Button {
                appState.openDocumentation()
            } label: {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .studioCapsule(active: false, tintOpacity: 0.36)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Abrir documentación")
        }
    }

    private var hasActiveAdjustments: Bool {
        appState.effectiveNDStops > 0.05
            || appState.effectiveBellowsStops > 0.05
            || abs(appState.calibrationOffsetEV) > 0.05
            || appState.frameGuide != .none
    }

    // MARK: - Lens + Incident + Multi-Spot Row

    private func floatingLensUtilityBar(sol: ExposureSolution) -> some View {
        HStack(spacing: 6) {
            // Lux compact badge
            Text(Formatters.lux(sol.luxEstimate))
                .monoNumeric(10.5, weight: .semibold)
                .foregroundStyle(.white.opacity(0.92))
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .studioCapsule(active: false, tintOpacity: 0.38)

            // Physical Lens Switcher
            if !appState.meterEngine.availableLenses.isEmpty {
                HStack(spacing: 2) {
                    ForEach(appState.meterEngine.availableLenses) { lens in
                        let active = appState.meterEngine.activeLensID == lens.id
                        Button {
                            HapticsManager.tap()
                            appState.meterEngine.switchLens(to: lens.id)
                        } label: {
                            Text(lens.label)
                                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                .foregroundStyle(active ? MeterTheme.activeInk : .white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(active ? Color.white : Color.clear, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .studioCapsule(active: false, tintOpacity: 0.38)
            }

            Spacer(minLength: 2)

            // Incident / Reflected toggle
            Button {
                HapticsManager.tap()
                appState.incidentMode.toggle()
            } label: {
                Text(appState.incidentMode ? "Inc." : "Refl.")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(appState.incidentMode ? MeterTheme.activeInk : .white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .studioCapsule(active: appState.incidentMode, color: MeterTheme.studioAmber, tintOpacity: 0.38)
            }
            .buttonStyle(.plain)

            // Multi-Spot Pipette +P
            Button {
                appState.addMultiSpotSample()
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "eyedropper.halffull")
                        .font(.system(size: 10, weight: .bold))
                    Text("+P")
                        .font(.system(size: 10.5, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .studioCapsule(active: false, tintOpacity: 0.42)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Guardar muestra Multi-Spot")
        }
    }

    // MARK: - Bottom Floating Liquid Glass Dock

    private func bottomGlassDock(sol: ExposureSolution) -> some View {
        VStack(spacing: 9) {
            // Mode Pills (A/S/P/ISO/M) + Metering Menu
            HStack(spacing: 5) {
                ForEach(ExposurePriorityMode.allCases) { mode in
                    let active = appState.priorityMode == mode
                    Button {
                        HapticsManager.tap()
                        appState.priorityMode = mode
                    } label: {
                        Text(mode.code)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(active ? MeterTheme.activeInk : .white.opacity(0.85))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5.5)
                            .background {
                                if active {
                                    Capsule().fill(Color.white)
                                } else {
                                    Capsule().fill(Color.white.opacity(0.08))
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }

                Menu {
                    Section("Modo de medición") {
                        ForEach(MeteringMode.allCases) { m in
                            Button {
                                appState.meteringMode = m
                            } label: {
                                Label(m.label, systemImage: m.icon)
                            }
                        }
                    }
                    Section("Ángulo puntual (Spot)") {
                        ForEach(SpotAngle.allCases) { angle in
                            Button("Spot \(angle.label)") {
                                appState.meteringMode = .spot
                                appState.spotAngle = angle
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: appState.meteringMode.icon)
                            .font(.system(size: 10.5, weight: .bold))
                        if appState.meteringMode == .spot {
                            Text(appState.spotAngle.label)
                                .monoNumeric(9.5, weight: .bold)
                        }
                    }
                    .foregroundStyle(MeterTheme.studioOrange)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5.5)
                    .background(MeterTheme.studioOrange.opacity(0.18), in: Capsule())
                }
            }

            // Tappable Hero Readout: f/ · t · ISO (tap to open floating dial!)
            HStack(alignment: .center, spacing: 6) {
                tappableParamTile(
                    label: "APERTURA",
                    value: Formatters.aperture(sol.aperture),
                    isSelected: activeDial == .aperture,
                    isCalculated: appState.priorityMode == .shutterPriority || appState.priorityMode == .exposurePriority,
                    isClamped: sol.isApertureClamped
                ) {
                    toggleDial(.aperture)
                }

                tappableParamTile(
                    label: sol.isReciprocityActive ? "RECIPROCIDAD" : "VELOCIDAD",
                    value: Formatters.shutter(sol.correctedShutterSeconds),
                    isSelected: activeDial == .shutter,
                    isCalculated: appState.priorityMode == .aperturePriority,
                    isClamped: sol.isShutterClamped
                ) {
                    toggleDial(.shutter)
                }

                tappableParamTile(
                    label: appState.activeFilm.pushPullStops != 0
                        ? "ISO \(Formatters.signedEV(appState.activeFilm.pushPullStops))"
                        : "ISO",
                    value: Formatters.iso(sol.effectiveISO),
                    isSelected: activeDial == .iso,
                    isCalculated: appState.priorityMode == .isoPriority,
                    isClamped: sol.isISOClamped
                ) {
                    toggleDial(.iso)
                }
            }

            // Ultra-slim EV Scale Bar
            EVScaleBar(
                deltaEV: sol.exposureDeltaEV,
                showZones: false,
                label: appState.priorityMode == .manual
                    ? "AGUJA MANUAL · ZONA \(sol.zoneLabel)"
                    : appState.priorityMode.shortHint.uppercased()
            )

            // Primary Action Row
            HStack(spacing: 7) {
                Button {
                    appState.toggleHold()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: appState.isHeld ? "lock.fill" : "lock.open.fill")
                            .font(.system(size: 12, weight: .bold))
                        Text(appState.isHeld ? "MEDIR" : "HOLD")
                            .font(.system(size: 12.5, weight: .bold))
                            .tracking(0.8)
                    }
                    .foregroundStyle(MeterTheme.activeInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10.5)
                    .studioCapsule(active: true, color: appState.isHeld ? MeterTheme.liquidIce : .white)
                }
                .buttonStyle(.plain)

                // Quick ¿Flash? Toggle
                Button {
                    if appState.flashIntent == .useFlash {
                        appState.setFlashIntent(.noFlash)
                    } else {
                        appState.setFlashIntent(.useFlash)
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: appState.flashIntent == .useFlash ? "bolt.fill" : "bolt.slash")
                            .font(.system(size: 11.5, weight: .bold))
                        Text(flashPillLabel)
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .foregroundStyle(appState.flashIntent == .useFlash ? MeterTheme.activeInk : .white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10.5)
                    .studioCapsule(
                        active: appState.flashIntent == .useFlash,
                        color: MeterTheme.studioOrange,
                        tintOpacity: 0.42
                    )
                }
                .buttonStyle(.plain)

                // Bulb Timer button when exposure >= 1s
                if sol.isBulb {
                    Button {
                        HapticsManager.tap()
                        appState.bulbSheetPresented = true
                    } label: {
                        Image(systemName: "timer")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(MeterTheme.activeInk)
                            .frame(width: 40, height: 39)
                            .studioCapsule(active: true, color: MeterTheme.studioAmber)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Abrir temporizador Bulb")
                }

                // Save Reading
                Button {
                    HapticsManager.tap()
                    noteDraft = ""
                    showSaveNoteSheet = true
                } label: {
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 39)
                        .studioCapsule(active: false, tintOpacity: 0.42)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Guardar lectura en registro")
            }
        }
        .padding(12)
        .studioCard(cornerRadius: 26, tintOpacity: 0.36)
    }

    private func tappableParamTile(
        label: String,
        value: String,
        isSelected: Bool,
        isCalculated: Bool,
        isClamped: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 1.5) {
                Text(label)
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(isClamped ? MeterTheme.alertRed : (isCalculated ? MeterTheme.studioOrange : MeterTheme.textMuted))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(value)
                    .monoNumeric(23, weight: .bold)
                    .foregroundStyle(isClamped ? MeterTheme.alertRed : (isCalculated ? MeterTheme.studioOrange : .white))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(isSelected ? MeterTheme.studioOrange.opacity(0.20) : Color.white.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(
                        isSelected ? MeterTheme.studioOrange.opacity(0.85) : Color.white.opacity(0.10),
                        lineWidth: isSelected ? 1.1 : 0.7
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func toggleDial(_ target: ActiveDial) {
        HapticsManager.tap()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
            activeDial = (activeDial == target) ? nil : target
        }
    }

    private var flashPillLabel: String {
        switch appState.flashIntent {
        case .undecided: return "¿Flash?"
        case .noFlash: return "Ambiente"
        case .useFlash: return "Flash"
        }
    }

    // MARK: - Floating Dial Drawer

    private func floatingDialDrawer(for dial: ActiveDial) -> some View {
        VStack(spacing: 6) {
            switch dial {
            case .aperture:
                PrecisionDial(
                    title: "Apertura (Toca fuera para cerrar)",
                    valueLabel: Formatters.aperture(appState.desiredAperture),
                    accent: MeterTheme.studioOrange,
                    normalizedValue: indexBinding(value: $appState.desiredAperture, scale: appState.apertureScale),
                    stepCount: max(appState.apertureScale.count - 1, 1),
                    subtitle: appState.activeLens.name
                )
            case .shutter:
                PrecisionDial(
                    title: appState.priorityMode == .exposurePriority ? "Par EV (t ↔ f/)" : "Velocidad",
                    valueLabel: Formatters.shutter(appState.desiredShutter),
                    accent: appState.priorityMode == .exposurePriority ? MeterTheme.liquidIce : MeterTheme.studioOrange,
                    normalizedValue: indexBinding(value: $appState.desiredShutter, scale: appState.shutterScale),
                    stepCount: max(appState.shutterScale.count - 1, 1),
                    subtitle: "X-Sync \(Formatters.shutter(appState.activeCamera.maxXSyncSeconds)) · Pulso ≥\(Formatters.shutter(appState.activeLens.safeHandheldDXSeconds))"
                )
            case .iso:
                PrecisionDial(
                    title: "ISO",
                    valueLabel: "ISO \(Formatters.iso(appState.desiredISO))",
                    accent: .white,
                    normalizedValue: indexBinding(value: $appState.desiredISO, scale: appState.isoScale),
                    stepCount: max(appState.isoScale.count - 1, 1),
                    subtitle: appState.activeFilm.name
                )
            case .evManual:
                VStack(spacing: 6) {
                    HStack {
                        Text("EV MANUAL (SIN CÁMARA)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(MeterTheme.liquidIce)
                        Spacer()
                        Text("EV \(Formatters.ev(appState.manualFallbackEV))")
                            .monoNumeric(14, weight: .bold)
                            .foregroundStyle(.white)
                    }
                    Slider(value: $appState.manualFallbackEV, in: -4.0...18.0, step: 0.3)
                        .tint(MeterTheme.liquidIce)
                }
                .padding(14)
                .studioCard(cornerRadius: 20, tintOpacity: 0.44)
            }
        }
    }

    // MARK: - Floating Flash Prompt & Compact Suggestion Pill

    @ViewBuilder
    private func floatingFlashOverlay(flashRec: FlashRecommendation) -> some View {
        if appState.showFlashPromptBanner {
            VStack(spacing: 9) {
                HStack(spacing: 8) {
                    Image(systemName: "bolt.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(MeterTheme.studioOrange)
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text("¿Usarás flash en esta toma?")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(.white)
                        Text("Te sugiero potencia, gel y balance según la luz medida.")
                            .font(.system(size: 11))
                            .foregroundStyle(MeterTheme.textSecondary)
                    }
                    Spacer()
                }
                HStack(spacing: 8) {
                    Button {
                        appState.setFlashIntent(.useFlash)
                    } label: {
                        Label("Sí, usar flash", systemImage: "bolt.fill")
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(MeterTheme.activeInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8.5)
                            .studioCapsule(active: true, color: MeterTheme.studioOrange)
                    }
                    .buttonStyle(.plain)

                    Button {
                        appState.setFlashIntent(.noFlash)
                    } label: {
                        Text("Solo ambiente")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8.5)
                            .studioCapsule(active: false, tintOpacity: 0.45)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .studioCard(cornerRadius: 20, tintOpacity: 0.42, accentBorder: MeterTheme.studioOrange)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else if appState.flashIntent == .useFlash {
            HStack(spacing: 8) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(flashRec.isWithinPowerRange ? MeterTheme.studioOrange : MeterTheme.alertRed)

                VStack(alignment: .leading, spacing: 1) {
                    Text("\(flashRec.powerLabel) · Gel \(flashRec.gel.shortCode)")
                        .monoNumeric(12, weight: .bold)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text("\(flashRec.isSyncSafe ? (flashRec.isUsingHSS ? "HSS" : "X-Sync OK") : "Excede X-Sync") · \(Formatters.distance(flashRec.distanceMeters, unit: appState.distanceUnit)) · \(appState.flashBalance.shortLabel)")
                        .font(.system(size: 10))
                        .foregroundStyle(flashRec.isSyncSafe ? MeterTheme.textSecondary : MeterTheme.alertRed)
                        .lineLimit(1)
                }

                Spacer(minLength: 2)

                Button {
                    appState.applyAutoBalanceFlash()
                } label: {
                    Text("Equilibrar")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(MeterTheme.activeInk)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .studioCapsule(active: true, color: MeterTheme.studioOrange)
                }
                .buttonStyle(.plain)

                Button {
                    HapticsManager.tap()
                    appState.selectedTab = .flash
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 26, height: 26)
                        .background(Color.white.opacity(0.14), in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8.5)
            .studioCard(cornerRadius: 18, tintOpacity: 0.42, accentBorder: MeterTheme.studioOrange)
        }
    }

    // MARK: - Multi-Spot Floating Strip

    private var floatingMultiSpotStrip: some View {
        let refEV = appState.effectiveRawEV100
        return HStack(spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(appState.multiSpotSamples) { sample in
                        let zoneIdx = Int(sample.zoneRelative(to: refEV).rounded())
                        HStack(spacing: 4) {
                            Text(sample.label)
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(MeterTheme.studioOrange)
                            Text("Z\(ExposureSolution.romanZone(zoneIdx))")
                                .monoNumeric(9.5, weight: .bold)
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.10), in: Capsule())
                    }
                }
            }

            Text("Δ\(Formatters.ev(appState.multiSpotSpreadEV()))")
                .monoNumeric(10, weight: .bold)
                .foregroundStyle(MeterTheme.studioAmber)

            Button(appState.useMultiSpotAverage ? "Prom ON" : "Prom") {
                appState.useMultiSpotAverage.toggle()
            }
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(appState.useMultiSpotAverage ? MeterTheme.safeGreen : .white)

            Button {
                appState.clearMultiSpotSamples()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(MeterTheme.textMuted)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .studioCapsule(active: false, tintOpacity: 0.42)
    }

    // MARK: - Helpers

    private func frameGuideOverlay(width: CGFloat, height: CGFloat, ratio: Double) -> some View {
        let boxW = min(width * 0.90, height * 0.62 * CGFloat(ratio))
        let boxH = boxW / CGFloat(ratio)
        let clampedH = min(boxH, height * 0.60)
        let finalW = clampedH * CGFloat(ratio)
        return Rectangle()
            .strokeBorder(Color.white.opacity(0.65), lineWidth: 1.1)
            .frame(width: finalW, height: clampedH)
            .position(x: width * 0.5, y: height * 0.42)
            .allowsHitTesting(false)
    }

    private func indexBinding(value: Binding<Double>, scale: [Double]) -> Binding<Double> {
        let count = max(scale.count - 1, 1)
        return Binding<Double>(
            get: {
                guard let idx = scale.enumerated().min(by: {
                    abs(log2(max($0.element, 0.0001) / max(value.wrappedValue, 0.0001)))
                        < abs(log2(max($1.element, 0.0001) / max(value.wrappedValue, 0.0001)))
                })?.offset else {
                    return 0.5
                }
                return Double(idx) / Double(count)
            },
            set: { norm in
                let idx = min(max(Int((norm * Double(count)).rounded()), 0), count)
                value.wrappedValue = scale[idx]
            }
        )
    }

    private var saveNoteSheet: some View {
        VStack(spacing: 16) {
            Text("Guardar Lectura en Registro")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
                .padding(.top, 16)

            Text("\(Formatters.aperture(appState.solution.aperture)) · \(Formatters.shutter(appState.solution.correctedShutterSeconds)) · ISO \(Formatters.iso(appState.solution.effectiveISO)) · EV \(Formatters.ev(appState.solution.ev100Effective))")
                .monoNumeric(12.5, weight: .semibold)
                .foregroundStyle(MeterTheme.studioOrange)

            TextField("Nota opcional (ej. Retrato ventana norte)", text: $noteDraft)
                .padding(12)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                .foregroundStyle(.white)
                .padding(.horizontal, 18)

            HStack(spacing: 10) {
                Button("Cancelar") { showSaveNoteSheet = false }
                    .foregroundStyle(MeterTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .studioCapsule(active: false)

                Button("Guardar") {
                    appState.saveCurrentLogEntry(note: noteDraft)
                    showSaveNoteSheet = false
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(MeterTheme.activeInk)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .studioCapsule(active: true, color: MeterTheme.studioOrange)
            }
            .padding(.horizontal, 18)
            Spacer()
        }
    }

    private func kelvinTintColor(_ k: Double) -> Color {
        if k < 4200 { return MeterTheme.studioAmber }
        if k > 6300 { return MeterTheme.liquidIce }
        return .white
    }
}

// MARK: - Filters, Optical Density, Bellows, Calibration & Guides Sheet

private struct MeterToolsSheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Compensación")
                        Spacer()
                        Text("\(Formatters.signedEV(appState.exposureCompEV)) EV")
                            .monoNumeric(14, weight: .bold)
                            .foregroundStyle(MeterTheme.studioOrange)
                    }
                    Slider(value: $appState.exposureCompEV, in: -4.0...4.0, step: 0.3)
                        .tint(MeterTheme.studioOrange)
                } header: {
                    Text("Compensación de Exposición (EV)")
                } footer: {
                    Text("Desplaza intencionalmente la lectura para sobreexponer (+) o subexponer (-) la escena.")
                }

                Section {
                    Picker("Preset de filtro", selection: $appState.ndPreset) {
                        ForEach(NDFilterPreset.allCases) { preset in
                            Text(preset == .none
                                 ? preset.label
                                 : "\(preset.label) (+\(String(format: "%.1f", preset.stops)) EV · OD \(String(format: "%.2f", preset.opticalDensity)))")
                                .tag(preset)
                        }
                    }

                    Toggle("Usar densidad óptica (OD) personalizada", isOn: $appState.useCustomOpticalDensity)

                    if appState.useCustomOpticalDensity {
                        HStack {
                            Text("Densidad óptica")
                            Spacer()
                            Text(String(format: "OD %.2f (%.1f EV)", appState.customOpticalDensity, ExposureMath.opticalDensityToStops(appState.customOpticalDensity)))
                                .monoNumeric(12.5, weight: .semibold)
                        }
                        Slider(value: $appState.customOpticalDensity, in: 0.0...4.0, step: 0.1)
                            .tint(MeterTheme.studioOrange)
                    } else {
                        HStack {
                            Text("ND manual extra (EV)")
                            Spacer()
                            Text(String(format: "+%.1f EV", appState.customNDStops))
                                .monoNumeric(13, weight: .semibold)
                        }
                        Slider(value: $appState.customNDStops, in: 0.0...16.0, step: 0.5)
                            .tint(MeterTheme.studioOrange)
                    }
                } header: {
                    Text("Filtros ND y Densidad Óptica (OD)")
                } footer: {
                    Text("Compensa automáticamente la pérdida de luz de filtros neutros, polarizadores o pilas ND.")
                }

                Section {
                    Toggle("Activar extensión de fuelle", isOn: $appState.bellowsEnabled)
                    if appState.bellowsEnabled {
                        HStack {
                            Text("Extensión")
                            Spacer()
                            Text(String(format: "%.0f mm (+%.1f EV)", appState.bellowsExtensionMM, appState.effectiveBellowsStops))
                                .monoNumeric(12.5, weight: .semibold)
                                .foregroundStyle(MeterTheme.studioAmber)
                        }
                        Slider(
                            value: $appState.bellowsExtensionMM,
                            in: appState.activeLens.focalLengthMM...max(appState.activeLens.focalLengthMM * 4, 400),
                            step: 5
                        )
                        .tint(MeterTheme.studioAmber)
                        Text("Lente activo: \(Int(appState.activeLens.focalLengthMM)) mm")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Factor de Fuelle (Macro / Gran Formato)")
                } footer: {
                    Text("Calcula los pasos extra requeridos cuando la extensión del fuelle supera la focal del objetivo.")
                }

                Section {
                    Picker("Marco de encuadre", selection: $appState.frameGuide) {
                        ForEach(FrameGuide.allCases) { guide in
                            Text(guide.label).tag(guide)
                        }
                    }
                    Toggle("Mostrar histograma", isOn: $appState.showHistogram)
                    Toggle("Aviso visual de recorte (clipping)", isOn: $appState.showClippingOverlay)
                } header: {
                    Text("Visor Full-Screen y Guías")
                } footer: {
                    Text("Previsualiza proporciones de cámaras analógicas o cine sobre el monitor vertical completo.")
                }

                Section {
                    HStack {
                        Text("Offset reflejada")
                        Spacer()
                        Text("\(Formatters.signedEV(appState.calibrationOffsetEV)) EV")
                            .monoNumeric(13, weight: .bold)
                    }
                    Slider(value: $appState.calibrationOffsetEV, in: -5.0...5.0, step: 0.1)
                        .tint(MeterTheme.studioOrange)

                    HStack {
                        Text("Offset incidente (difusor)")
                        Spacer()
                        Text("\(Formatters.signedEV(appState.incidentOffsetEV)) EV")
                            .monoNumeric(13, weight: .bold)
                    }
                    Slider(value: $appState.incidentOffsetEV, in: -5.0...5.0, step: 0.1)
                        .tint(MeterTheme.studioAmber)

                    Button("Restablecer calibración a 0.0 EV", role: .destructive) {
                        appState.calibrationOffsetEV = 0.0
                        appState.incidentOffsetEV = 0.0
                    }
                } header: {
                    Text("Calibración del Sensor")
                } footer: {
                    Text("Iguala la lectura del iPhone contra tu cámara principal o exposímetro de mano.")
                }

                Section {
                    Toggle("Preguntar si usaré flash al bloquear (HOLD)", isOn: $appState.askFlashOnHold)
                } header: {
                    Text("Asistente de Flash")
                }

                Section {
                    HStack {
                        Text("Versión")
                        Spacer()
                        Text(AppInfo.versionDisplay)
                            .monoNumeric(12.5, weight: .semibold)
                            .foregroundStyle(.secondary)
                    }
                    Text(AppInfo.copyrightLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(StudioGradientBackdrop())
            .navigationTitle("Ajustes de Medición")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                        .foregroundStyle(MeterTheme.studioOrange)
                }
            }
        }
    }
}
