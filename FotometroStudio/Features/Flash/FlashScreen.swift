import SwiftUI

struct FlashScreen: View {
    @EnvironmentObject private var appState: AppState
    @State private var showInverseSheet = false

    var body: some View {
        let sol = appState.solution
        let rec = appState.flashRecommendation

        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 13) {
                headerBar(sol: sol)

                heroPowerCard(rec: rec, sol: sol)

                // Warnings & action tips
                if !rec.warnings.isEmpty {
                    warningsCard(rec: rec)
                }

                // Visual Subject vs Background exposure balance bar
                ratioBalanceCard(rec: rec)

                // Color Gel Recommendation (CTO / CTB)
                gelCard(rec: rec)

                // Controls: Flash Profile, Distance, Modifier, Creative Balance, HSS
                flashControlsCard(rec: rec)

                // Quick Inverse Square Law & Multi-Light Ratio card
                inverseSquarePreviewCard
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 18)
        }
        .background(MeterTheme.oledBlack.ignoresSafeArea())
        .sheet(isPresented: $showInverseSheet) {
            InverseSquareSheet()
                .environmentObject(appState)
                .presentationDetents([.large])
                .presentationBackground(MeterTheme.oledBlack)
        }
    }

    // MARK: - Header

    private func headerBar(sol: ExposureSolution) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("LABORATORIO DE FLASH")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(MeterTheme.studioOrange)
                Text("Base ambiente: EV \(Formatters.ev(sol.ev100Effective)) · \(Formatters.kelvin(appState.effectiveKelvin))")
                    .monoNumeric(12, weight: .medium)
                    .foregroundStyle(MeterTheme.textSecondary)
            }
            Spacer()
            Button {
                appState.setFlashIntent(appState.flashIntent == .useFlash ? .noFlash : .useFlash)
            } label: {
                Text(appState.flashIntent == .useFlash ? "ACTIVO" : "ACTIVAR")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(appState.flashIntent == .useFlash ? MeterTheme.activeInk : .white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .studioCapsule(active: appState.flashIntent == .useFlash, color: MeterTheme.studioOrange)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Hero Flash Power Card

    private func heroPowerCard(rec: FlashRecommendation, sol: ExposureSolution) -> some View {
        VStack(spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("POTENCIA RECOMENDADA")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(MeterTheme.textMuted)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(rec.powerBaseFraction)
                            .monoNumeric(48, weight: .bold)
                            .foregroundStyle(rec.isWithinPowerRange ? MeterTheme.studioOrange : MeterTheme.alertRed)
                        Text(rec.powerTrimLabel)
                            .monoNumeric(18, weight: .bold)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 5) {
                    Text(rec.isSyncSafe ? (rec.isUsingHSS ? "HSS" : "X-SYNC OK") : "SIN SINCRO")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(MeterTheme.activeInk)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            rec.isSyncSafe
                                ? (rec.isUsingHSS ? MeterTheme.liquidIce : MeterTheme.safeGreen)
                                : MeterTheme.alertRed,
                            in: Capsule()
                        )
                    Text("GN ef. \(String(format: "%.1f", rec.effectiveGNMeters))m")
                        .monoNumeric(11, weight: .medium)
                        .foregroundStyle(MeterTheme.textSecondary)
                    Text("Máx 1/1: \(Formatters.aperture(rec.maxApertureAtFullPower))")
                        .monoNumeric(11, weight: .medium)
                        .foregroundStyle(MeterTheme.textMuted)
                }
            }

            // Linear power bar (1/128 ... 1/1)
            powerProgressBar(rec: rec)

            // Current coupled camera parameters
            HStack(spacing: 0) {
                miniParam(label: "APERTURA", value: Formatters.aperture(rec.aperture))
                Divider().frame(height: 30).overlay(Color.white.opacity(0.14))
                miniParam(label: "OBTURADOR", value: Formatters.shutter(rec.shutterSeconds))
                Divider().frame(height: 30).overlay(Color.white.opacity(0.14))
                miniParam(label: "ISO", value: Formatters.iso(rec.iso))
                Divider().frame(height: 30).overlay(Color.white.opacity(0.14))
                miniParam(label: "X-SYNC", value: Formatters.shutter(appState.activeCamera.maxXSyncSeconds))
            }

            Button {
                appState.applyAutoBalanceFlash()
            } label: {
                Label("Auto-Equilibrar Cámara + Flash", systemImage: "wand.and.stars")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(MeterTheme.activeInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .studioCapsule(active: true, color: MeterTheme.studioOrange)
            }
            .buttonStyle(.plain)

            if let tip = rec.tips.first {
                Text(tip)
                    .font(.system(size: 11.5))
                    .foregroundStyle(MeterTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .studioCard(cornerRadius: 24, accentBorder: rec.isWithinPowerRange ? MeterTheme.studioOrange : MeterTheme.alertRed)
    }

    private func powerProgressBar(rec: FlashRecommendation) -> some View {
        let maxStops = log2(Double(max(appState.activeFlash.minPowerDenominator, 128)))
        let fill = min(max(1.0 - (rec.stopsBelowFull / max(maxStops, 1.0)), 0.04), 1.0)
        return VStack(spacing: 4) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.10))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: rec.isWithinPowerRange
                                    ? [MeterTheme.studioAmber, MeterTheme.studioOrange]
                                    : [MeterTheme.alertRed, MeterTheme.alertRed.opacity(0.7)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * fill)
                }
            }
            .frame(height: 8)

            HStack {
                Text("1/\(appState.activeFlash.minPowerDenominator)")
                Spacer()
                Text("1/32")
                Spacer()
                Text("1/8")
                Spacer()
                Text("1/2")
                Spacer()
                Text("1/1")
            }
            .monoNumeric(9, weight: .medium)
            .foregroundStyle(MeterTheme.textMuted)
        }
    }

    private func miniParam(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 8.5, weight: .bold))
                .foregroundStyle(MeterTheme.textMuted)
            Text(value)
                .monoNumeric(15, weight: .bold)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Warnings Card

    private func warningsCard(rec: FlashRecommendation) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(rec.warnings) { warning in
                HStack(spacing: 8) {
                    Image(systemName: warning.isCritical ? "exclamationmark.triangle.fill" : "info.circle.fill")
                        .foregroundStyle(warning.isCritical ? MeterTheme.alertRed : MeterTheme.liquidIce)
                    Text(warning.title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .studioCard(cornerRadius: 18, accentBorder: rec.warnings.contains(where: \.isCritical) ? MeterTheme.alertRed : MeterTheme.liquidIce)
    }

    // MARK: - Subject vs Background Ratio Visual

    private func ratioBalanceCard(rec: FlashRecommendation) -> some View {
        VStack(spacing: 10) {
            HStack {
                Text("BALANCE FONDO VS SUJETO")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(MeterTheme.textMuted)
                Spacer()
                Text("Ratio \(Formatters.signedEV(rec.flashToAmbientRatioEV)) EV")
                    .monoNumeric(12, weight: .bold)
                    .foregroundStyle(MeterTheme.studioAmber)
            }

            ratioRow(title: "Fondo (solo ambiente)", evOffset: rec.backgroundExposureEV, color: MeterTheme.liquidIce)
            ratioRow(title: "Sujeto (amb. + flash)", evOffset: rec.subjectCombinedEV, color: MeterTheme.studioOrange)
        }
        .padding(14)
        .studioCard(cornerRadius: 20)
    }

    private func ratioRow(title: String, evOffset: Double, color: Color) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(MeterTheme.textSecondary)
                Spacer()
                Text("\(Formatters.signedEV(evOffset)) EV")
                    .monoNumeric(11.5, weight: .bold)
                    .foregroundStyle(color)
            }
            GeometryReader { geo in
                let center = geo.size.width / 2
                let norm = min(max(evOffset / 4.0, -1.0), 1.0)
                let xEnd = center + norm * center
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    RoundedRectangle(cornerRadius: 2)
                        .fill(color)
                        .frame(width: max(abs(xEnd - center), 3), height: 6)
                        .offset(x: min(center, xEnd))
                    Rectangle()
                        .fill(Color.white.opacity(0.8))
                        .frame(width: 1.5, height: 10)
                        .offset(x: center)
                }
            }
            .frame(height: 10)
        }
    }

    // MARK: - Color Gel Card

    private func gelCard(rec: FlashRecommendation) -> some View {
        let gelColor: Color = {
            switch rec.gel.category {
            case .none: return MeterTheme.safeGreen
            case .warmCTO: return MeterTheme.studioOrange
            case .coolCTB: return MeterTheme.liquidIce
            }
        }()
        return HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(gelColor.opacity(0.25))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(gelColor, lineWidth: 1.2)
                )
                .overlay(
                    Text(rec.gel.shortCode)
                        .monoNumeric(10.5, weight: .bold)
                        .foregroundStyle(gelColor)
                        .multilineTextAlignment(.center)
                )
                .frame(width: 68, height: 48)

            VStack(alignment: .leading, spacing: 3) {
                Text("GEL SUGERIDO: \(rec.gel.name)")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(.white)
                Text(rec.gel.explanation)
                    .font(.system(size: 11))
                    .foregroundStyle(MeterTheme.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(13)
        .studioCard(cornerRadius: 18)
    }

    // MARK: - Controls Card

    private func flashControlsCard(rec: FlashRecommendation) -> some View {
        VStack(spacing: 14) {
            // Flash Profile Picker
            HStack {
                Text("EQUIPO DE FLASH")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(MeterTheme.textMuted)
                Spacer()
                Menu {
                    ForEach(appState.flashes) { profile in
                        Button("\(profile.name) · GN \(Int(profile.guideNumberISO100Meters))") {
                            appState.activeFlashID = profile.id
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(appState.activeFlash.name)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(MeterTheme.studioOrange)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 10))
                            .foregroundStyle(MeterTheme.studioOrange)
                    }
                }
            }

            Divider().overlay(Color.white.opacity(0.1))

            // Distance slider
            VStack(spacing: 4) {
                HStack {
                    Text("Distancia Flash → Sujeto")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(Formatters.distance(appState.flashDistanceMeters, unit: appState.distanceUnit))
                        .monoNumeric(13.5, weight: .bold)
                        .foregroundStyle(MeterTheme.studioOrange)
                }
                Slider(value: $appState.flashDistanceMeters, in: 0.4...20.0, step: 0.1)
                    .tint(MeterTheme.studioOrange)
            }

            // Modifier picker
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Modificador")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.white)
                    Spacer()
                    Text("-\(String(format: "%.1f", rec.modifierLossEV)) EV")
                        .monoNumeric(12, weight: .bold)
                        .foregroundStyle(MeterTheme.textSecondary)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(FlashModifier.allCases) { mod in
                            let active = appState.flashModifier == mod
                            Button {
                                HapticsManager.tap()
                                appState.flashModifier = mod
                            } label: {
                                Label(mod.label, systemImage: mod.icon)
                                    .font(.system(size: 11, weight: active ? .bold : .medium))
                                    .foregroundStyle(active ? MeterTheme.activeInk : .white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .studioCapsule(active: active, color: .white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if appState.flashModifier == .custom {
                    HStack {
                        Text("Pérdida manual")
                            .font(.caption)
                            .foregroundStyle(MeterTheme.textSecondary)
                        Slider(value: $appState.customModifierLossEV, in: 0.0...4.0, step: 0.1)
                            .tint(MeterTheme.studioOrange)
                    }
                }
            }

            // Creative Balance presets
            VStack(alignment: .leading, spacing: 6) {
                Text("Intención Creativa (Flash vs Ambiente)")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.white)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(FlashAmbientBalance.allCases) { preset in
                            let active = appState.flashBalance == preset
                            Button {
                                HapticsManager.tap()
                                appState.flashBalance = preset
                            } label: {
                                Text(preset.label)
                                    .font(.system(size: 11, weight: active ? .bold : .medium))
                                    .foregroundStyle(active ? MeterTheme.activeInk : .white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .studioCapsule(active: active, color: MeterTheme.studioAmber)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Text(appState.flashBalance.description)
                    .font(.system(size: 11))
                    .foregroundStyle(MeterTheme.textSecondary)

                if appState.flashBalance == .custom {
                    HStack {
                        Text("Ratio")
                        Spacer()
                        Text("\(Formatters.signedEV(appState.customFlashRatioEV)) EV")
                            .monoNumeric(12.5, weight: .bold)
                            .foregroundStyle(MeterTheme.studioAmber)
                    }
                    Slider(value: $appState.customFlashRatioEV, in: -4.0...4.0, step: 0.2)
                        .tint(MeterTheme.studioAmber)
                }
            }

            Divider().overlay(Color.white.opacity(0.1))

            Toggle(isOn: $appState.flashHSSEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Permitir HSS (Alta Velocidad)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Si la velocidad supera \(Formatters.shutter(appState.activeCamera.maxXSyncSeconds)), aplica la pérdida de potencia HSS.")
                        .font(.system(size: 11))
                        .foregroundStyle(MeterTheme.textSecondary)
                }
            }
            .tint(MeterTheme.liquidIce)
        }
        .padding(14)
        .studioCard(cornerRadius: 22)
    }

    // MARK: - Inverse Square Law Preview Card

    private var inverseSquarePreviewCard: some View {
        let res = FlashMath.inverseSquare(
            lightToSubjectMeters: appState.flashDistanceMeters,
            subjectToBackgroundMeters: appState.inverseSquareBackgroundMeters
        )
        return Button {
            HapticsManager.tap()
            showInverseSheet = true
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("LEY DEL CUADRADO INVERSO Y RATIOS")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.9)
                        .foregroundStyle(MeterTheme.liquidIce)
                    Text("Fondo cae -\(String(format: "%.1f", res.backgroundStopsDarker)) EV (\(String(format: "%.0f", res.backgroundPercentBrightness))% luz) a \(Formatters.distance(appState.inverseSquareBackgroundMeters, unit: appState.distanceUnit))")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(MeterTheme.textMuted)
            }
            .padding(14)
            .studioCard(cornerRadius: 18)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Inverse Square Law & Multi-Light Ratio Sheet

private struct InverseSquareSheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let res = FlashMath.inverseSquare(
            lightToSubjectMeters: appState.flashDistanceMeters,
            subjectToBackgroundMeters: appState.inverseSquareBackgroundMeters
        )

        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 12) {
                        HStack {
                            Text("Flash → Sujeto")
                            Spacer()
                            Text(Formatters.distance(appState.flashDistanceMeters, unit: appState.distanceUnit))
                                .monoNumeric(14, weight: .bold)
                                .foregroundStyle(MeterTheme.studioOrange)
                        }
                        Slider(value: $appState.flashDistanceMeters, in: 0.4...10.0, step: 0.1)
                            .tint(MeterTheme.studioOrange)

                        HStack {
                            Text("Sujeto → Fondo")
                            Spacer()
                            Text(Formatters.distance(appState.inverseSquareBackgroundMeters, unit: appState.distanceUnit))
                                .monoNumeric(14, weight: .bold)
                                .foregroundStyle(MeterTheme.liquidIce)
                        }
                        Slider(value: $appState.inverseSquareBackgroundMeters, in: 0.2...12.0, step: 0.1)
                            .tint(MeterTheme.liquidIce)

                        Divider().overlay(Color.white.opacity(0.14))

                        HStack {
                            VStack(alignment: .leading) {
                                Text("CAÍDA EN EL FONDO")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(MeterTheme.textMuted)
                                Text(String(format: "-%.1f EV", res.backgroundStopsDarker))
                                    .monoNumeric(30, weight: .bold)
                                    .foregroundStyle(MeterTheme.liquidIce)
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                Text("INTENSIDAD RELATIVA")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(MeterTheme.textMuted)
                                Text(String(format: "%.0f%%", res.backgroundPercentBrightness))
                                    .monoNumeric(26, weight: .bold)
                                    .foregroundStyle(.white)
                            }
                        }

                        Text(res.advice)
                            .font(.system(size: 12.5))
                            .foregroundStyle(MeterTheme.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(16)
                    .studioCard(cornerRadius: 22)

                    // Multi-light ratios guide based on current Key flash power
                    VStack(alignment: .leading, spacing: 10) {
                        Text("RATIOS MULTI-LUZ (KEY / FILL / RIM)")
                            .font(.system(size: 10.5, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(MeterTheme.studioOrange)

                        let keyStops = appState.flashRecommendation.stopsBelowFull
                        ratioPresetRow(name: "2:1 (Suave)", fillEVDiff: -1.0, rimEVDiff: +0.5, keyStops: keyStops)
                        ratioPresetRow(name: "3:1 (Retrato clásico)", fillEVDiff: -1.5, rimEVDiff: +0.7, keyStops: keyStops)
                        ratioPresetRow(name: "4:1 (Editorial)", fillEVDiff: -2.0, rimEVDiff: +1.0, keyStops: keyStops)
                        ratioPresetRow(name: "8:1 (Dramático)", fillEVDiff: -3.0, rimEVDiff: +1.3, keyStops: keyStops)
                    }
                    .padding(16)
                    .studioCard(cornerRadius: 22)
                }
                .padding(16)
            }
            .background(MeterTheme.oledBlack)
            .navigationTitle("Cuadrado Inverso y Ratios")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                        .foregroundStyle(MeterTheme.studioOrange)
                }
            }
        }
    }

    private func ratioPresetRow(name: String, fillEVDiff: Double, rimEVDiff: Double, keyStops: Double) -> some View {
        let keyFmt = FlashMath.formatPower(stopsBelowFull: keyStops).full
        let fillFmt = FlashMath.formatPower(stopsBelowFull: keyStops - fillEVDiff).full
        let rimFmt = FlashMath.formatPower(stopsBelowFull: keyStops - rimEVDiff).full

        return VStack(alignment: .leading, spacing: 4) {
            Text(name)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
            HStack {
                Text("Key: \(keyFmt)").foregroundStyle(MeterTheme.studioOrange)
                Spacer()
                Text("Fill: \(fillFmt)").foregroundStyle(MeterTheme.liquidIce)
                Spacer()
                Text("Rim: \(rimFmt)").foregroundStyle(MeterTheme.studioAmber)
            }
            .monoNumeric(11, weight: .semibold)
            Divider().overlay(Color.white.opacity(0.08))
        }
    }
}
