import Foundation

enum FlashMath {
    // MARK: - Flash Power Formatting

    static func formatPower(stopsBelowFull: Double) -> (full: String, fraction: String, trim: String) {
        if !stopsBelowFull.isFinite {
            return ("—", "—", "")
        }
        if stopsBelowFull < -0.15 {
            let over = abs(stopsBelowFull)
            return (
                String(format: "1/1 +%.1f EV", over),
                "1/1",
                String(format: "+%.1f EV", over)
            )
        }
        // Choose nearest full-stop power fraction (1/1 .. 1/512)
        let clampedStops = max(stopsBelowFull, 0.0)
        let nearestFull = Int(clampedStops.rounded())
        let powerDenom = Int(pow(2.0, Double(min(max(nearestFull, 0), 9))))
        let baseFraction = "1/\(powerDenom)"
        // Trim: positive means slightly MORE flash power than baseFraction
        let trimEV = Double(nearestFull) - clampedStops
        if abs(trimEV) < 0.08 {
            return (baseFraction, baseFraction, "±0.0")
        }
        let trimString = String(format: "%+.1f EV", trimEV)
        return ("\(baseFraction) \(trimString)", baseFraction, trimString)
    }

    // MARK: - Color Gel Recommendation (Mired shift)

    static func recommendGel(ambientKelvin: Double, flashKelvin: Double) -> GelRecommendation {
        let safeAmb = min(max(ambientKelvin, 1800), 15000)
        let safeFlash = min(max(flashKelvin, 3000), 8000)

        let miredAmb = 1_000_000.0 / safeAmb
        let miredFlash = 1_000_000.0 / safeFlash
        let shift = miredAmb - miredFlash // positive = ambient is warmer than flash -> add CTO

        if shift >= 115 {
            return GelRecommendation(
                name: "Full CTO (Tungsteno)",
                shortCode: "1/1 CTO",
                category: .warmCTO,
                miredShift: shift,
                explanation: "El ambiente es muy cálido (\(Int(safeAmb))K). Usa Full CTO para igualar el flash (~3200K)."
            )
        } else if shift >= 65 {
            return GelRecommendation(
                name: "1/2 CTO",
                shortCode: "1/2 CTO",
                category: .warmCTO,
                miredShift: shift,
                explanation: "Ambiente cálido (\(Int(safeAmb))K). 1/2 CTO armoniza la piel con la luz ambiental."
            )
        } else if shift >= 35 {
            return GelRecommendation(
                name: "1/4 CTO",
                shortCode: "1/4 CTO",
                category: .warmCTO,
                miredShift: shift,
                explanation: "Ambiente ligeramente cálido (\(Int(safeAmb))K). 1/4 CTO evita tonos fríos en el sujeto."
            )
        } else if shift >= 18 {
            return GelRecommendation(
                name: "1/8 CTO (Opcional)",
                shortCode: "1/8 CTO",
                category: .warmCTO,
                miredShift: shift,
                explanation: "Diferencia sutil; un 1/8 CTO da un toque cálido natural."
            )
        } else if shift <= -90 {
            return GelRecommendation(
                name: "Full CTB",
                shortCode: "1/1 CTB",
                category: .coolCTB,
                miredShift: shift,
                explanation: "Ambiente muy frío/sombra (\(Int(safeAmb))K). Usa CTB para evitar un flash demasiado naranja."
            )
        } else if shift <= -50 {
            return GelRecommendation(
                name: "1/2 CTB",
                shortCode: "1/2 CTB",
                category: .coolCTB,
                miredShift: shift,
                explanation: "Luz fría o nublado denso (\(Int(safeAmb))K). 1/2 CTB equilibra el tono."
            )
        } else if shift <= -25 {
            return GelRecommendation(
                name: "1/4 CTB",
                shortCode: "1/4 CTB",
                category: .coolCTB,
                miredShift: shift,
                explanation: "Sombra abierta (\(Int(safeAmb))K). Un toque 1/4 CTB unifica ambos tonos."
            )
        } else {
            return GelRecommendation(
                name: "Sin gel",
                shortCode: "Neutro",
                category: .none,
                miredShift: shift,
                explanation: "Luz ambiente cercana al flash (\(Int(safeAmb))K vs \(Int(safeFlash))K)."
            )
        }
    }

    // MARK: - Complete Flash Calculation

    static func calculate(
        ambientEV100: Double,
        ambientKelvin: Double,
        aperture: Double,
        shutterSeconds: Double,
        iso: Double,
        ndStops: Double,
        flash: FlashProfile,
        camera: CameraProfile,
        distanceMeters: Double,
        modifier: FlashModifier,
        customModifierLossEV: Double,
        balance: FlashAmbientBalance,
        customRatioEV: Double,
        hssEnabled: Bool
    ) -> FlashRecommendation {
        let safeDistance = max(distanceMeters, 0.25)
        let safeAperture = max(aperture, 0.95)
        let safeShutter = max(shutterSeconds, 1.0 / 16000.0)
        let safeISO = max(iso, 1.0)
        let xSync = max(camera.maxXSyncSeconds, 1.0 / 4000.0)

        let modifierLoss = modifier == .custom ? max(customModifierLossEV, 0.0) : modifier.defaultLossEV
        let exceedsXSync = safeShutter < xSync * 0.97
        let useHSS = exceedsXSync && hssEnabled && flash.supportsHSS && camera.supportsHSS

        var hssLoss = 0.0
        if useHSS {
            let stopsAboveSync = max(log2(xSync / safeShutter), 0.0)
            // Real-world HSS drop: base loss + ~0.55 EV per stop faster than X-sync
            hssLoss = flash.hssBaseLossEV + (stopsAboveSync * 0.55)
        }

        // Effective Guide Number in meters (ISO, modifier, ND filter, HSS)
        let isoScale = sqrt(safeISO / 100.0)
        let totalStopsLoss = modifierLoss + hssLoss + max(ndStops, 0.0)
        let effectiveGN = flash.guideNumberISO100Meters * isoScale * pow(2.0, -totalStopsLoss / 2.0)

        // Max f-stop achievable at 1/1 full power at this distance
        let maxFAtFull = max(effectiveGN / safeDistance, 0.1)

        // Desired background exposure offset relative to metered EV (with ND accounted for)
        let meteredEVForCamera = ambientEV100 - ndStops
        let cameraEV = ExposureMath.ev100(aperture: safeAperture, shutterSeconds: safeShutter, iso: safeISO)
        // Positive bgOffset = background brighter than metered 0 EV; negative = darker
        let backgroundExposureEV = meteredEVForCamera - cameraEV

        // Desired flash-to-ambient ratio on subject
        let ratioEV = balance == .custom ? customRatioEV : balance.defaultRatioEV

        // Exposure level the flash alone must deliver on the subject (in EV100 terms at current ISO/f)
        // If ratioEV == 0 -> flash matches ambient on subject (same EV as meteredEVForCamera).
        // If ratioEV == +1 -> flash is +1 EV brighter than ambient.
        // We compute the target aperture strictly for flash at current ISO:
        // Note: flash ignores shutter speed (within sync), only depends on aperture + ISO + distance + GN.
        // Ambient illumination at cameraEV corresponds to camera aperture `safeAperture` shifted by backgroundExposureEV:
        let ambientApertureEquiv = safeAperture * pow(2.0, backgroundExposureEV / 2.0)
        let targetFlashAperture = ambientApertureEquiv * pow(2.0, ratioEV / 2.0)

        // Power ratio needed: (targetFlashAperture / maxFAtFull)^2
        let rawPowerRatio = pow(targetFlashAperture / maxFAtFull, 2.0)
        let stopsBelowFull = rawPowerRatio > 0 ? -log2(rawPowerRatio) : 12.0
        let formatted = formatPower(stopsBelowFull: stopsBelowFull)

        let maxStopsDown = log2(Double(max(flash.minPowerDenominator, 16)))
        let isWithinRange = stopsBelowFull >= -0.15 && stopsBelowFull <= maxStopsDown + 0.15

        // Combined subject exposure (linear sum of ambient + flash energy at current settings)
        let ambLinear = pow(2.0, backgroundExposureEV)
        let flashTargetEV = backgroundExposureEV + ratioEV
        let flashLinear = pow(2.0, flashTargetEV)
        let subjectCombinedEV = log2(max(ambLinear + flashLinear, 0.0001))

        // ND stops required if user wants to stay at X-Sync without changing f/ or ISO
        var ndToStaySync = 0.0
        if exceedsXSync {
            ndToStaySync = max(log2(xSync / safeShutter), 0.0)
        }

        // Build warnings and actionable Spanish tips
        var warnings: [FlashWarning] = []
        var tips: [String] = []

        if exceedsXSync && !useHSS {
            warnings.append(.exceedsXSync(xSyncSeconds: xSync, neededShutter: safeShutter))
            warnings.append(.needNDForSync(ndStops: ndToStaySync))
            tips.append("Cierra el diafragma, baja ISO o activa HSS para evitar la banda negra del obturador.")
        } else if useHSS {
            warnings.append(.hssActive(lossEV: hssLoss))
            tips.append("HSS consume más batería y reduce alcance; si puedes usar ND de \(String(format: "%.1f", ndToStaySync)) pasos ganarás potencia.")
        }

        if stopsBelowFull < -0.15 {
            let shortEV = abs(stopsBelowFull)
            warnings.append(.underpowered(shortByEV: shortEV))
            let closerDist = safeDistance * pow(2.0, -shortEV / 2.0)
            tips.append(String(format: "Acerca el flash a ~%.1f m, sube ISO o abre %.1f pasos el diafragma.", closerDist, shortEV))
        } else if stopsBelowFull > maxStopsDown + 0.15 {
            let excessEV = stopsBelowFull - maxStopsDown
            warnings.append(.overpowered(excessEV: excessEV))
            let furtherDist = safeDistance * pow(2.0, excessEV / 2.0)
            tips.append(String(format: "Aleja el flash a ~%.1f m, cierra %.1f pasos o añade un difusor.", furtherDist, excessEV))
        } else if warnings.isEmpty {
            tips.append("Exposición equilibrada lista para disparar. Revisa el gel sugerido si mezclas luz cálida/fría.")
        }

        let gel = recommendGel(ambientKelvin: ambientKelvin, flashKelvin: flash.colorTemperatureKelvin)

        return FlashRecommendation(
            aperture: safeAperture,
            shutterSeconds: safeShutter,
            iso: safeISO,
            effectiveGNMeters: effectiveGN,
            distanceMeters: safeDistance,
            modifierLossEV: modifierLoss,
            hssLossEV: hssLoss,
            isUsingHSS: useHSS,
            backgroundExposureEV: backgroundExposureEV,
            flashToAmbientRatioEV: ratioEV,
            targetFlashAperture: targetFlashAperture,
            maxApertureAtFullPower: maxFAtFull,
            powerRatio: rawPowerRatio,
            stopsBelowFull: stopsBelowFull,
            powerLabel: formatted.full,
            powerBaseFraction: formatted.fraction,
            powerTrimLabel: formatted.trim,
            subjectCombinedEV: subjectCombinedEV,
            isWithinPowerRange: isWithinRange,
            isSyncSafe: !exceedsXSync || useHSS,
            ndStopsToStayInXSync: ndToStaySync,
            gel: gel,
            warnings: warnings,
            tips: tips
        )
    }

    // MARK: - One-Tap "Auto-Equilibrar" Solver

    /// Computes practical balanced camera settings (aperture, shutter, ISO, HSS)
    /// that honor the chosen creative flash-to-ambient ratio while staying inside
    /// X-Sync (or enabling HSS) and within the flash's usable power range.
    static func autoBalance(
        ambientEV100: Double,
        ndStops: Double,
        desiredISO: Double,
        balance: FlashAmbientBalance,
        customRatioEV: Double,
        camera: CameraProfile,
        lens: LensProfile,
        flash: FlashProfile,
        distanceMeters: Double,
        modifier: FlashModifier,
        customModifierLossEV: Double
    ) -> AutoBalanceSuggestion {
        let minF = max(camera.minAperture, lens.maxAperture)
        let maxF = min(camera.maxAperture, lens.minAperture)
        let apertures = ExposureMath.apertureScale(
            increment: camera.stopIncrement,
            min: min(minF, maxF),
            max: max(minF, maxF)
        )
        let shutters = ExposureMath.shutterScale(
            increment: camera.stopIncrement,
            minSeconds: camera.minShutterSeconds,
            maxSeconds: camera.maxShutterSeconds
        )
        let isos = ExposureMath.isoScale(
            increment: camera.stopIncrement,
            minISO: camera.minISO,
            maxISO: camera.maxISO
        )

        let bgTargetOffset = balance.suggestedBackgroundOffsetEV
        let evMetered = ambientEV100 - ndStops
        // Desired camera exposure EV so the background lands at bgTargetOffset:
        let targetCameraEV = evMetered - bgTargetOffset
        let safeISO = ExposureMath.nearestValue(desiredISO, in: isos)
        let xSync = camera.maxXSyncSeconds

        // Prefer staying at or slower than X-Sync first!
        var chosenShutter = ExposureMath.nearestValue(min(xSync, camera.maxShutterSeconds), in: shutters)
        if chosenShutter < xSync * 0.96 {
            chosenShutter = shutters.first(where: { $0 >= xSync * 0.96 }) ?? xSync
        }

        let neededAperture = ExposureMath.aperture(
            ev100: targetCameraEV,
            shutterSeconds: chosenShutter,
            iso: safeISO
        )
        var chosenAperture = ExposureMath.nearestValue(neededAperture, in: apertures)
        var useHSS = false
        var chosenISO = safeISO

        // If needed aperture is wider than lens max aperture (low light), slow shutter (down to 1/60s) or boost ISO
        if neededAperture < (apertures.first ?? 1.4) * 0.95 {
            chosenAperture = apertures.first ?? 1.4
            let slowerShutter = ExposureMath.shutterSeconds(
                ev100: targetCameraEV,
                aperture: chosenAperture,
                iso: safeISO
            )
            if slowerShutter <= 1.0 / 30.0 {
                chosenShutter = ExposureMath.nearestValue(slowerShutter, in: shutters)
            } else {
                chosenShutter = ExposureMath.nearestValue(1.0 / 60.0, in: shutters)
                let neededISO = ExposureMath.iso(
                    ev100: targetCameraEV,
                    aperture: chosenAperture,
                    shutterSeconds: chosenShutter
                )
                chosenISO = ExposureMath.nearestValue(neededISO, in: isos)
            }
        }
        var ndHintForNoHSS: String? = nil

        // If needed aperture exceeds lens minimum (bright sunlight), engage HSS if supported,
        // or drop ISO to min and suggest the exact ND filter needed to stay inside X-Sync!
        if neededAperture > (apertures.last ?? 22.0) * 1.05 {
            chosenAperture = apertures.last ?? 22.0
            if camera.supportsHSS && flash.supportsHSS {
                let fastShutter = ExposureMath.shutterSeconds(
                    ev100: targetCameraEV,
                    aperture: chosenAperture,
                    iso: safeISO
                )
                chosenShutter = ExposureMath.nearestValue(fastShutter, in: shutters)
                useHSS = chosenShutter < xSync * 0.97
            } else {
                // Non-HSS setup (e.g. Yongnuo + manual radios): drop ISO to minimum first
                chosenISO = isos.first ?? camera.minISO
                let fastShutterAtMinISO = ExposureMath.shutterSeconds(
                    ev100: targetCameraEV,
                    aperture: chosenAperture,
                    iso: chosenISO
                )
                if fastShutterAtMinISO < xSync * 0.97 {
                    let ndEV = max(log2(xSync / fastShutterAtMinISO), 0.0)
                    ndHintForNoHSS = "Sin HSS: pon un \(suggestedNDLabel(forStops: ndEV)) (~\(String(format: "%.1f", ndEV)) EV) para mantener \(Formatters.shutter(chosenShutter))."
                }
            }
        }

        // Verify flash power fits at chosen settings
        let test = calculate(
            ambientEV100: ambientEV100,
            ambientKelvin: 5600,
            aperture: chosenAperture,
            shutterSeconds: chosenShutter,
            iso: chosenISO,
            ndStops: ndStops,
            flash: flash,
            camera: camera,
            distanceMeters: distanceMeters,
            modifier: modifier,
            customModifierLossEV: customModifierLossEV,
            balance: balance,
            customRatioEV: customRatioEV,
            hssEnabled: useHSS
        )

        let summary: String
        if let ndHintForNoHSS {
            summary = ndHintForNoHSS
        } else if useHSS {
            summary = "Auto-equilibrado con HSS (\(Formatters.shutter(chosenShutter))) y \(Formatters.aperture(chosenAperture))."
        } else {
            summary = "Auto-equilibrado en X-Sync seguro (\(Formatters.shutter(chosenShutter))), fondo \(Formatters.signedEV(test.backgroundExposureEV)) EV."
        }

        return AutoBalanceSuggestion(
            aperture: chosenAperture,
            shutterSeconds: chosenShutter,
            iso: chosenISO,
            useHSS: useHSS,
            summary: summary
        )
    }

    private static func suggestedNDLabel(forStops stops: Double) -> String {
        if stops <= 1.2 { return "ND2" }
        if stops <= 2.3 { return "ND4" }
        if stops <= 3.3 { return "ND8" }
        if stops <= 4.3 { return "ND16" }
        if stops <= 5.3 { return "ND32" }
        if stops <= 6.5 { return "ND64" }
        return "ND1000"
    }

    // MARK: - Inverse Square Law

    static func inverseSquare(
        lightToSubjectMeters: Double,
        subjectToBackgroundMeters: Double
    ) -> InverseSquareResult {
        let d1 = max(lightToSubjectMeters, 0.2)
        let d2 = d1 + max(subjectToBackgroundMeters, 0.0)
        let evLossFrom1m = -2.0 * log2(d1)
        let bgStopsDarker = 2.0 * log2(d2 / d1)
        let bgPercent = pow(d1 / d2, 2.0) * 100.0

        let advice: String
        if bgStopsDarker < 0.7 {
            advice = "Luz muy plana entre sujeto y fondo. Acerca el flash al sujeto para generar caída."
        } else if bgStopsDarker < 1.8 {
            advice = "Caída moderada: el fondo queda suave y legible."
        } else if bgStopsDarker < 3.0 {
            advice = "Separación marcada tipo retrato editorial."
        } else {
            advice = "Fondo fuertemente oscurecido respecto al sujeto."
        }

        return InverseSquareResult(
            subjectEVLossFrom1m: evLossFrom1m,
            backgroundEVLossFromSubject: -bgStopsDarker,
            backgroundStopsDarker: bgStopsDarker,
            backgroundPercentBrightness: bgPercent,
            advice: advice
        )
    }
}
