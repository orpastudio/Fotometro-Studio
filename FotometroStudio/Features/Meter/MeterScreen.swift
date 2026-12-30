import SwiftUI

struct MeterScreen: View {
    @EnvironmentObject private var appState: AppState
    @State private var showToolsSheet = false
    @State private var showSaveNoteSheet = false
    @State private var noteDraft = ""

    var body: some View {
        let sol = appState.solution
        let flashRec = appState.flashRecommendation

        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 12) {
                topTelemetryBar(sol: sol)

                viewfinderCard(sol: sol)

                // Primary Exposure Readout Card
                primaryReadoutCard(sol: sol)

                // Active Flash Question & Balanced Suggestion right in the metering flow!
                flashAssistantInlineCard(sol: sol, flashRec: flashRec)

                // Multi-Spot Zone System samples strip
                if !appState.multiSpotSamples.isEmpty {
                    multiSpotStrip
                }

                // Precision tactile dials (adapt to current priority mode)
                dialsStack(sol: sol)

                // Quick manual EV fallback if camera is unavailable
                if !appState.isUsingCameraLive {
                    manualEVFallbackCard
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 16)
        }
        .background(MeterTheme.oledBlack.ignoresSafeArea())
        .sheet(isPresented: $showToolsSheet) {
            MeterToolsSheet()
                .environmentObject(appState)
                .presentationDetents([.large])
                .presentationBackground(MeterTheme.oledBlack)
        }
        .sheet(isPresented: $showSaveNoteSheet) {
            saveNoteSheet
                .presentationDetents([.fraction(0.38)])
                .presentationBackground(MeterTheme.oledBlack)
        }
    }

    // MARK: - Top Telemetry Bar

    private func topTelemetryBar(sol: ExposureSolution) -> some View {
        HStack(spacing: 8) {
            // Quick Shooting Profile Menu
            Menu {
                ForEach(appState.shootingProfiles) { profile in
                    Button {
                        appState.applyShootingProfile(profile)
                    } label: {
                        Label(profile.name, systemImage: "camera.aperture")
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "camera.aperture")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(MeterTheme.studioOrange)
                    Text(appState.activeFilm.category == .digital ? appState.activeCamera.name : appState.activeFilm.name)
                        .font(.system(size: 11.5, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(MeterTheme.textPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .studioCapsule(active: false)
            }

            Spacer(minLength: 4)

            // EV100 Pill
            HStack(spacing: 4) {
                Text("EV")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(MeterTheme.studioOrange)
                Text(Formatters.ev(sol.ev100Effective))
                    .monoNumeric(13.5, weight: .bold)
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .studioCapsule(active: false)

            // Kelvin Pill
            Text(Formatters.kelvin(appState.effectiveKelvin))
                .monoNumeric(11.5, weight: .semibold)
                .foregroundStyle(kelvinTintColor(appState.effectiveKelvin))
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .studioCapsule(active: false)

            // Filters / Calibration / Guides Button
            Button {
                HapticsManager.tap()
                showToolsSheet = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(hasActiveAdjustments ? MeterTheme.studioOrange : .white)
                    .frame(width: 34, height: 34)
                    .studioCapsule(active: false)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Filtros y calibración")
        }
    }

    private var hasActiveAdjustments: Bool {
        appState.effectiveNDStops > 0.05
            || appState.effectiveBellowsStops > 0.05
            || abs(appState.calibrationOffsetEV) > 0.05
            || appState.frameGuide != .none
    }

    // MARK: - Live Viewfinder Card

    private func viewfinderCard(sol: ExposureSolution) -> some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // Live camera preview or dark studio fallback
                if appState.isUsingCameraLive {
                    CameraPreviewView(session: appState.meterEngine.session)
                        .frame(width: w, height: h)
                        .clipped()
                } else {
                    LinearGradient(
                        colors: [Color(white: 0.12), Color(white: 0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    VStack(spacing: 8) {
                        Image(systemName: "camera.metering.center.weighted")
                            .font(.system(size: 32))
                            .foregroundStyle(MeterTheme.studioOrange.opacity(0.8))
                        Text(appState.meterEngine.cameraUnavailableReason ?? "Iniciando cámara…")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(MeterTheme.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 28)
                    }
                }

                // Clipping warning border glow
                if appState.showClippingOverlay && appState.liveReading.isClippingLikely {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(
                            appState.liveReading.highlightClipPercent > 8 ? MeterTheme.alertRed : MeterTheme.liquidIce,
                            lineWidth: 3
                        )
                        .opacity(0.85)
                }

                // Optional aspect-ratio frame lines
                if let ratio = appState.frameGuide.aspectRatio {
                    frameGuideOverlay(width: w, height: h, ratio: ratio)
                }

                // Subtle crosshair lines for center-weighted mode
                if appState.meteringMode == .centerWeighted {
                    Circle()
                        .strokeBorder(Color.white.opacity(0.65), style: StrokeStyle(lineWidth: 1.4, dash: [5, 4]))
                        .frame(width: min(w, h) * 0.34, height: min(w, h) * 0.34)
                }

                // Draggable Spot Metering Reticle + Pipette ΔEV readout
                if appState.meteringMode == .spot || appState.isHeld {
                    let ptX = appState.spotPoint.x * w
                    let ptY = appState.spotPoint.y * h
                    let reticleSize = max(min(w, h) * appState.spotAngle.reticleFraction, 24)

                    ZStack {
                        Circle()
                            .strokeBorder(
                                appState.isHeld ? MeterTheme.liquidIce : MeterTheme.studioOrange,
                                lineWidth: 2
                            )
                            .frame(width: reticleSize, height: reticleSize)
                        Circle()
                            .fill(appState.isHeld ? MeterTheme.liquidIce : MeterTheme.studioOrange)
                            .frame(width: 4, height: 4)

                        // Pipette ΔEV badge (inspired by Light Meter Ultra's pipette tool)
                        Text("Δ \(Formatters.signedEV(appState.pipetteDeltaEV))")
                            .monoNumeric(10, weight: .bold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Color.black.opacity(0.75), in: Capsule())
                            .offset(y: -(reticleSize * 0.5 + 14))
                    }
                    .position(x: ptX, y: ptY)
                }

                // Top-left status badges (HOLD / Incident / ND / Lux)
                VStack {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 5) {
                            if appState.isHeld {
                                Label("HOLD · BLOQUEADO", systemImage: "lock.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(MeterTheme.activeInk)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(MeterTheme.liquidIce, in: Capsule())
                            }
                            if appState.incidentMode {
                                Label("INCIDENTE", systemImage: "sun.max.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(MeterTheme.activeInk)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(MeterTheme.studioAmber, in: Capsule())
                            }
                            if sol.ndStopsApplied > 0.05 {
                                Text("ND +\(String(format: "%.1f", sol.ndStopsApplied)) EV")
                                    .monoNumeric(10, weight: .bold)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.black.opacity(0.68), in: Capsule())
                            }
                        }

                        Spacer()

                        // Mini Histogram overlay
                        if appState.showHistogram && appState.isUsingCameraLive {
                            HistogramView(
                                bins: appState.liveReading.histogram,
                                highlightClipPercent: appState.liveReading.highlightClipPercent,
                                shadowClipPercent: appState.liveReading.shadowClipPercent
                            )
                            .frame(width: 112)
                        }
                    }

                    Spacer()

                    // Bottom overlay bar: Lux, Lenses, Incident toggle, Multi-Spot "+P"
                    HStack(spacing: 6) {
                        Text(Formatters.lux(sol.luxEstimate))
                            .monoNumeric(10.5, weight: .semibold)
                            .foregroundStyle(.white.opacity(0.92))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Color.black.opacity(0.62), in: Capsule())

                        if !appState.meterEngine.availableLenses.isEmpty {
                            HStack(spacing: 3) {
                                ForEach(appState.meterEngine.availableLenses) { lens in
                                    let active = appState.meterEngine.activeLensID == lens.id
                                    Button {
                                        HapticsManager.tap()
                                        appState.meterEngine.switchLens(to: lens.id)
                                    } label: {
                                        Text(lens.label)
                                            .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                            .foregroundStyle(active ? MeterTheme.activeInk : .white)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 4)
                                            .background(
                                                active ? Color.white : Color.clear,
                                                in: Capsule()
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(2)
                            .background(Color.black.opacity(0.62), in: Capsule())
                        }

                        Spacer(minLength: 2)

                        // Incident mode quick toggle
                        Button {
                            HapticsManager.tap()
                            appState.incidentMode.toggle()
                        } label: {
                            Text(appState.incidentMode ? "Inc." : "Refl.")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(appState.incidentMode ? MeterTheme.activeInk : .white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(
                                    appState.incidentMode ? MeterTheme.studioAmber : Color.black.opacity(0.62),
                                    in: Capsule()
                                )
                        }
                        .buttonStyle(.plain)

                        // Multi-Spot / Pipette Save Sample
                        Button {
                            appState.addMultiSpotSample()
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: "eyedropper.halffull")
                                    .font(.system(size: 10.5, weight: .bold))
                                Text("+P")
                                    .font(.system(size: 10.5, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(MeterTheme.studioOrange.opacity(0.9), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(10)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard appState.meteringMode == .spot else { return }
                        let nx = min(max(value.location.x / max(w, 1), 0.06), 0.94)
                        let ny = min(max(value.location.y / max(h, 1), 0.06), 0.94)
                        appState.spotPoint = CGPoint(x: nx, y: ny)
                    }
                    .onEnded { value in
                        let nx = min(max(value.location.x / max(w, 1), 0.06), 0.94)
                        let ny = min(max(value.location.y / max(h, 1), 0.06), 0.94)
                        appState.spotPoint = CGPoint(x: nx, y: ny)
                        if appState.isUsingCameraLive && !appState.isHeld {
                            let sx = ny
                            let sy = appState.meterEngine.isFrontCameraActive ? nx : (1.0 - nx)
                            appState.meterEngine.focusAndExpose(at: CGPoint(x: sx, y: sy))
                        }
                    }
            )
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.24), lineWidth: 0.9)
            )
        }
        .frame(height: 230)
    }

    private func frameGuideOverlay(width: CGFloat, height: CGFloat, ratio: Double) -> some View {
        let boxW = min(width * 0.92, height * 0.92 * CGFloat(ratio))
        let boxH = boxW / CGFloat(ratio)
        let clampedH = min(boxH, height * 0.90)
        let finalW = clampedH * CGFloat(ratio)
        return Rectangle()
            .strokeBorder(Color.white.opacity(0.72), lineWidth: 1.2)
            .frame(width: finalW, height: clampedH)
            .allowsHitTesting(false)
    }

    // MARK: - Primary Readout Card

    private func primaryReadoutCard(sol: ExposureSolution) -> some View {
        VStack(spacing: 12) {
            // Priority Mode pills + Metering Mode compact menu
            HStack(spacing: 5) {
                ForEach(ExposurePriorityMode.allCases) { mode in
                    let active = appState.priorityMode == mode
                    Button {
                        HapticsManager.tap()
                        appState.priorityMode = mode
                    } label: {
                        Text(mode.code)
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(active ? MeterTheme.activeInk : MeterTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .studioCapsule(active: active, color: .white)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Metering Mode selector + Spot Angle selector
            HStack(spacing: 6) {
                ForEach(MeteringMode.allCases) { m in
                    let active = appState.meteringMode == m
                    Button {
                        HapticsManager.tap()
                        appState.meteringMode = m
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: m.icon)
                                .font(.system(size: 10, weight: .bold))
                            Text(m.label)
                                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                        }
                        .foregroundStyle(active ? MeterTheme.studioOrange : MeterTheme.textSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            active ? MeterTheme.studioOrange.opacity(0.16) : Color.white.opacity(0.05),
                            in: Capsule()
                        )
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 2)

                if appState.meteringMode == .spot {
                    Menu {
                        ForEach(SpotAngle.allCases) { angle in
                            Button(angle.label) {
                                appState.spotAngle = angle
                            }
                        }
                    } label: {
                        Text(appState.spotAngle.label)
                            .monoNumeric(10.5, weight: .bold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .studioCapsule(active: false)
                    }
                } else {
                    Text(appState.activeCamera.stopIncrement.shortLabel + " EV")
                        .monoNumeric(10.5, weight: .bold)
                        .foregroundStyle(MeterTheme.textMuted)
                }
            }

            // Giant Aperture · Shutter · ISO Readout
            HStack(alignment: .center, spacing: 0) {
                readoutColumn(
                    label: "APERTURA",
                    value: Formatters.aperture(sol.aperture),
                    highlight: appState.priorityMode == .shutterPriority || appState.priorityMode == .exposurePriority,
                    isClamped: sol.isApertureClamped
                )

                Divider().frame(height: 44).overlay(Color.white.opacity(0.15))

                readoutColumn(
                    label: sol.isReciprocityActive ? "VELOCIDAD (RECIP.)" : "VELOCIDAD",
                    value: Formatters.shutter(sol.correctedShutterSeconds),
                    highlight: appState.priorityMode == .aperturePriority,
                    isClamped: sol.isShutterClamped
                )

                Divider().frame(height: 44).overlay(Color.white.opacity(0.15))

                readoutColumn(
                    label: appState.activeFilm.pushPullStops != 0
                        ? "ISO (\(Formatters.signedEV(appState.activeFilm.pushPullStops)))"
                        : "ISO",
                    value: Formatters.iso(sol.effectiveISO),
                    highlight: appState.priorityMode == .isoPriority,
                    isClamped: sol.isISOClamped
                )
            }
            .padding(.vertical, 4)

            // Reciprocity + Bulb Timer row (when long exposure active)
            if sol.isReciprocityActive || sol.isBulb {
                HStack(spacing: 8) {
                    if sol.isReciprocityActive {
                        Text("Sin recip.: \(Formatters.shutter(sol.shutterSeconds)) → \(Formatters.shutter(sol.correctedShutterSeconds))")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(MeterTheme.studioAmber)
                    }
                    Spacer()
                    if sol.isBulb {
                        Button {
                            HapticsManager.tap()
                            appState.bulbSheetPresented = true
                        } label: {
                            Label("Timer Bulb", systemImage: "timer")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(MeterTheme.activeInk)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(MeterTheme.studioOrange, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Analog EV Needle Scale Bar
            EVScaleBar(
                deltaEV: sol.exposureDeltaEV,
                label: appState.priorityMode == .manual
                    ? "AGUJA MANUAL (ZONA \(sol.zoneLabel))"
                    : appState.priorityMode.shortHint.uppercased()
            )

            // Primary Action Row: HOLD / Flash? / Save Log
            HStack(spacing: 8) {
                Button {
                    appState.toggleHold()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: appState.isHeld ? "lock.fill" : "lock.open.fill")
                            .font(.system(size: 13, weight: .bold))
                        Text(appState.isHeld ? "MEDIR" : "HOLD")
                            .font(.system(size: 13, weight: .bold))
                            .tracking(0.8)
                    }
                    .foregroundStyle(MeterTheme.activeInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .studioCapsule(active: true, color: appState.isHeld ? MeterTheme.liquidIce : .white)
                }
                .buttonStyle(.plain)

                // Quick ¿Flash? pill
                Button {
                    if appState.flashIntent == .useFlash {
                        appState.setFlashIntent(.noFlash)
                    } else {
                        appState.setFlashIntent(.useFlash)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: appState.flashIntent == .useFlash ? "bolt.fill" : "bolt.slash")
                            .font(.system(size: 12.5, weight: .bold))
                        Text(flashPillText)
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(appState.flashIntent == .useFlash ? MeterTheme.activeInk : .white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .studioCapsule(
                        active: appState.flashIntent == .useFlash,
                        color: MeterTheme.studioOrange
                    )
                }
                .buttonStyle(.plain)

                // Save to Log
                Button {
                    HapticsManager.tap()
                    noteDraft = ""
                    showSaveNoteSheet = true
                } label: {
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 42)
                        .studioCapsule(active: false)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Guardar en Registro")
            }
        }
        .padding(14)
        .studioCard(cornerRadius: 22)
    }

    private var flashPillText: String {
        switch appState.flashIntent {
        case .undecided: return "¿Flash?"
        case .noFlash: return "Sin Flash"
        case .useFlash: return "Flash ON"
        }
    }

    private func readoutColumn(label: String, value: String, highlight: Bool, isClamped: Bool) -> some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(isClamped ? MeterTheme.alertRed : (highlight ? MeterTheme.studioOrange : MeterTheme.textMuted))
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(value)
                .monoNumeric(26, weight: .bold)
                .foregroundStyle(isClamped ? MeterTheme.alertRed : (highlight ? MeterTheme.studioOrange : .white))
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Inline Flash Question & Balanced Suggestion Card

    @ViewBuilder
    private func flashAssistantInlineCard(sol: ExposureSolution, flashRec: FlashRecommendation) -> some View {
        if appState.flashIntent == .undecided || appState.showFlashPromptBanner {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "bolt.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(MeterTheme.studioOrange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("¿Usarás flash en esta toma?")
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundStyle(.white)
                        Text("Calculo al instante la potencia y parámetros equilibrados según la luz medida.")
                            .font(.system(size: 11.5))
                            .foregroundStyle(MeterTheme.textSecondary)
                    }
                }

                HStack(spacing: 8) {
                    Button {
                        appState.setFlashIntent(.useFlash)
                    } label: {
                        Label("Sí, usar flash", systemImage: "bolt.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(MeterTheme.activeInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .studioCapsule(active: true, color: MeterTheme.studioOrange)
                    }
                    .buttonStyle(.plain)

                    Button {
                        appState.setFlashIntent(.noFlash)
                    } label: {
                        Text("Solo ambiente")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .studioCapsule(active: false)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .studioCard(cornerRadius: 20, accentBorder: MeterTheme.studioOrange)
        } else if appState.flashIntent == .useFlash {
            VStack(spacing: 11) {
                HStack {
                    Label("SUGERENCIA EQUILIBRADA CON FLASH", systemImage: "bolt.fill")
                        .font(.system(size: 10.5, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(MeterTheme.studioOrange)
                    Spacer()
                    Button {
                        appState.setFlashIntent(.noFlash)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(MeterTheme.textMuted)
                    }
                    .buttonStyle(.plain)
                }

                // Balanced Flash Readout
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("POTENCIA FLASH")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(MeterTheme.textMuted)
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text(flashRec.powerBaseFraction)
                                .monoNumeric(28, weight: .bold)
                                .foregroundStyle(flashRec.isWithinPowerRange ? MeterTheme.studioOrange : MeterTheme.alertRed)
                            Text(flashRec.powerTrimLabel)
                                .monoNumeric(13, weight: .semibold)
                                .foregroundStyle(MeterTheme.textSecondary)
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 3) {
                        Text(flashRec.isSyncSafe
                             ? (flashRec.isUsingHSS ? "HSS ACTIVO" : "X-SYNC OK")
                             : "EXCEDE X-SYNC")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(MeterTheme.activeInk)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(
                                flashRec.isSyncSafe
                                    ? (flashRec.isUsingHSS ? MeterTheme.liquidIce : MeterTheme.safeGreen)
                                    : MeterTheme.alertRed,
                                in: Capsule()
                            )

                        Text("Gel: \(flashRec.gel.shortCode)")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(MeterTheme.textPrimary)
                    }
                }

                // Quick balance style chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(FlashAmbientBalance.allCases.filter { $0 != .custom }) { preset in
                            let active = appState.flashBalance == preset
                            Button {
                                HapticsManager.tap()
                                appState.flashBalance = preset
                            } label: {
                                Text(preset.shortLabel)
                                    .font(.system(size: 11, weight: active ? .bold : .medium))
                                    .foregroundStyle(active ? MeterTheme.activeInk : .white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .studioCapsule(active: active, color: MeterTheme.studioAmber)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Quick distance slider + modifier
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("DISTANCIA: \(Formatters.distance(appState.flashDistanceMeters, unit: appState.distanceUnit))")
                            .monoNumeric(10.5, weight: .bold)
                            .foregroundStyle(MeterTheme.textSecondary)
                        Slider(value: $appState.flashDistanceMeters, in: 0.5...12.0, step: 0.1)
                            .tint(MeterTheme.studioOrange)
                    }

                    Menu {
                        ForEach(FlashModifier.allCases) { mod in
                            Button("\(mod.label) (-\(String(format: "%.1f", mod.defaultLossEV)) EV)") {
                                appState.flashModifier = mod
                            }
                        }
                    } label: {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("MODIF.")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(MeterTheme.textMuted)
                            Text(appState.flashModifier.label)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                    }
                }

                if let firstTip = flashRec.tips.first {
                    Text(firstTip)
                        .font(.system(size: 11.5))
                        .foregroundStyle(MeterTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Action buttons
                HStack(spacing: 8) {
                    Button {
                        appState.applyAutoBalanceFlash()
                    } label: {
                        Label("Auto-Equilibrar", systemImage: "wand.and.stars")
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(MeterTheme.activeInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .studioCapsule(active: true, color: MeterTheme.studioOrange)
                    }
                    .buttonStyle(.plain)

                    Button {
                        HapticsManager.tap()
                        appState.selectedTab = .flash
                    } label: {
                        Label("Laboratorio Flash", systemImage: "arrow.right")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .studioCapsule(active: false)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .studioCard(cornerRadius: 20, accentBorder: MeterTheme.studioOrange)
        }
    }

    // MARK: - Multi-Spot Strip

    private var multiSpotStrip: some View {
        let refEV = appState.effectiveRawEV100
        return VStack(spacing: 8) {
            HStack {
                Text("MULTI-SPOT · RANGO \(Formatters.ev(appState.multiSpotSpreadEV())) EV")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(MeterTheme.studioAmber)
                Spacer()
                Button(appState.useMultiSpotAverage ? "Promedio ON" : "Usar prom.") {
                    appState.useMultiSpotAverage.toggle()
                }
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(appState.useMultiSpotAverage ? MeterTheme.safeGreen : .white)

                Button("Limpiar") {
                    appState.clearMultiSpotSamples()
                }
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(MeterTheme.textMuted)
                .padding(.leading, 8)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(appState.multiSpotSamples) { sample in
                        let zoneIdx = Int(sample.zoneRelative(to: refEV).rounded())
                        VStack(spacing: 2) {
                            Text(sample.label)
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(MeterTheme.studioOrange)
                            Text("EV \(Formatters.ev(sample.ev100))")
                                .monoNumeric(11, weight: .semibold)
                                .foregroundStyle(.white)
                            Text("Zona \(ExposureSolution.romanZone(zoneIdx))")
                                .font(.system(size: 9.5))
                                .foregroundStyle(MeterTheme.textSecondary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
        .padding(12)
        .studioCard(cornerRadius: 18)
    }

    // MARK: - Precision Dials Stack

    private func dialsStack(sol: ExposureSolution) -> some View {
        VStack(spacing: 9) {
            if appState.priorityMode == .aperturePriority
                || appState.priorityMode == .isoPriority
                || appState.priorityMode == .manual {
                PrecisionDial(
                    title: "Apertura",
                    valueLabel: Formatters.aperture(appState.desiredAperture),
                    accent: MeterTheme.studioOrange,
                    normalizedValue: indexBinding(
                        value: $appState.desiredAperture,
                        scale: appState.apertureScale
                    ),
                    stepCount: max(appState.apertureScale.count - 1, 1),
                    subtitle: "\(appState.activeLens.name)"
                )
            }

            if appState.priorityMode == .shutterPriority
                || appState.priorityMode == .exposurePriority
                || appState.priorityMode == .isoPriority
                || appState.priorityMode == .manual {
                PrecisionDial(
                    title: appState.priorityMode == .exposurePriority ? "Par EV (t ↔ f/)" : "Velocidad",
                    valueLabel: Formatters.shutter(appState.desiredShutter),
                    accent: appState.priorityMode == .exposurePriority ? MeterTheme.liquidIce : MeterTheme.studioOrange,
                    normalizedValue: indexBinding(
                        value: $appState.desiredShutter,
                        scale: appState.shutterScale
                    ),
                    stepCount: max(appState.shutterScale.count - 1, 1),
                    subtitle: "X-Sync \(Formatters.shutter(appState.activeCamera.maxXSyncSeconds))"
                )
            }

            if appState.priorityMode != .isoPriority {
                PrecisionDial(
                    title: "ISO",
                    valueLabel: "ISO \(Formatters.iso(appState.desiredISO))",
                    accent: .white,
                    normalizedValue: indexBinding(
                        value: $appState.desiredISO,
                        scale: appState.isoScale
                    ),
                    stepCount: max(appState.isoScale.count - 1, 1),
                    subtitle: appState.activeFilm.name
                )
            }
        }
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

    private var manualEVFallbackCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("EV MANUAL (SIMULACIÓN / SIN CÁMARA)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(MeterTheme.liquidIce)
                Spacer()
                Text("EV \(Formatters.ev(appState.manualFallbackEV))")
                    .monoNumeric(13, weight: .bold)
            }
            Slider(value: $appState.manualFallbackEV, in: -4.0...18.0, step: 0.3)
                .tint(MeterTheme.liquidIce)
        }
        .padding(14)
        .studioCard(cornerRadius: 18)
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
                Button("Cancelar") {
                    showSaveNoteSheet = false
                }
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
                Section("Compensación de Exposición (EV)") {
                    HStack {
                        Text("Compensación")
                        Spacer()
                        Text("\(Formatters.signedEV(appState.exposureCompEV)) EV")
                            .monoNumeric(14, weight: .bold)
                            .foregroundStyle(MeterTheme.studioOrange)
                    }
                    Slider(value: $appState.exposureCompEV, in: -4.0...4.0, step: 0.3)
                        .tint(MeterTheme.studioOrange)
                }

                Section("Filtros ND y Densidad Óptica (OD)") {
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
                }

                Section("Factor de Fuelle (Macro / Gran Formato)") {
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
                }

                Section("Visor y Guías") {
                    Picker("Marco de encuadre", selection: $appState.frameGuide) {
                        ForEach(FrameGuide.allCases) { guide in
                            Text(guide.label).tag(guide)
                        }
                    }
                    Toggle("Mostrar histograma", isOn: $appState.showHistogram)
                    Toggle("Aviso visual de recorte (clipping)", isOn: $appState.showClippingOverlay)
                }

                Section("Calibración del Sensor") {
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
                }

                Section("Asistente de Flash") {
                    Toggle("Preguntar si usaré flash al bloquear (HOLD)", isOn: $appState.askFlashOnHold)
                }
            }
            .scrollContentBackground(.hidden)
            .background(MeterTheme.oledBlack)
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
