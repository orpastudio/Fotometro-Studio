import Foundation

enum ExposureMath {
    // MARK: - Canonical Photographic Scales

    static func apertureScale(increment: StopIncrement, min: Double, max: Double) -> [Double] {
        let base: [Double]
        switch increment {
        case .full:
            base = [1.0, 1.4, 2.0, 2.8, 4.0, 5.6, 8.0, 11.0, 16.0, 22.0, 32.0, 45.0, 64.0, 90.0, 128.0]
        case .half:
            base = [
                1.0, 1.2, 1.4, 1.7, 2.0, 2.4, 2.8, 3.3, 4.0, 4.8, 5.6, 6.7,
                8.0, 9.5, 11.0, 13.0, 16.0, 19.0, 22.0, 27.0, 32.0, 38.0, 45.0, 54.0, 64.0, 76.0, 90.0, 128.0
            ]
        case .third:
            base = [
                0.95, 1.0, 1.1, 1.2, 1.4, 1.6, 1.8, 2.0, 2.2, 2.5, 2.8, 3.2, 3.5, 4.0,
                4.5, 5.0, 5.6, 6.3, 7.1, 8.0, 9.0, 10.0, 11.0, 13.0, 14.0, 16.0,
                18.0, 20.0, 22.0, 25.0, 29.0, 32.0, 36.0, 40.0, 45.0, 51.0, 57.0, 64.0, 90.0, 128.0
            ]
        }
        let filtered = base.filter { $0 >= min - 0.01 && $0 <= max + 0.01 }
        return filtered.isEmpty ? [Swift.max(1.4, min)] : filtered
    }

    static func shutterScale(increment: StopIncrement, minSeconds: Double, maxSeconds: Double) -> [Double] {
        let denoms: [Double]
        switch increment {
        case .full:
            denoms = [16000, 8000, 4000, 2000, 1000, 500, 250, 125, 60, 30, 15, 8, 4, 2]
        case .half:
            denoms = [
                16000, 12000, 8000, 6000, 4000, 3000, 2000, 1500, 1000, 750, 500, 350,
                250, 180, 125, 90, 60, 45, 30, 20, 15, 10, 8, 6, 4, 3, 2, 1.5
            ]
        case .third:
            denoms = [
                16000, 12800, 10000, 8000, 6400, 5000, 4000, 3200, 2500, 2000, 1600, 1250,
                1000, 800, 640, 500, 400, 320, 250, 200, 160, 125, 100, 80, 60, 50, 40,
                30, 25, 20, 15, 13, 10, 8, 6, 5, 4, 3.2, 2.5, 2, 1.6, 1.3
            ]
        }

        let longs: [Double]
        switch increment {
        case .full:
            longs = [1, 2, 4, 8, 15, 30, 60, 120, 240]
        case .half:
            longs = [1, 1.5, 2, 3, 4, 6, 8, 10, 15, 20, 30, 45, 60, 90, 120, 180, 240]
        case .third:
            longs = [1, 1.3, 1.6, 2, 2.5, 3.2, 4, 5, 6, 8, 10, 13, 15, 20, 25, 30, 40, 50, 60, 90, 120, 180, 240]
        }

        let all = (denoms.map { 1.0 / $0 } + longs).sorted()
        let filtered = all.filter { $0 >= minSeconds * 0.96 && $0 <= maxSeconds * 1.04 }
        return filtered.isEmpty ? [1.0 / 125.0] : filtered
    }

    static func isoScale(increment: StopIncrement, minISO: Double, maxISO: Double) -> [Double] {
        let base: [Double]
        switch increment {
        case .full:
            base = [3, 6, 12, 25, 50, 100, 200, 400, 800, 1600, 3200, 6400, 12800, 25600, 51200, 102400, 204800, 409600]
        case .half:
            base = [
                3, 4, 6, 8, 12, 16, 25, 32, 50, 64, 100, 125, 200, 250, 400, 500, 800, 1000,
                1600, 2000, 3200, 4000, 6400, 8000, 12800, 16000, 25600, 32000, 51200, 64000, 102400, 204800, 409600
            ]
        case .third:
            base = [
                3, 4, 5, 6, 8, 10, 12, 16, 20, 25, 32, 40, 50, 64, 80, 100, 125, 160, 200, 250, 320,
                400, 500, 640, 800, 1000, 1250, 1600, 2000, 2500, 3200, 4000, 5000, 6400, 8000, 10000,
                12800, 16000, 20000, 25600, 32000, 40000, 51200, 64000, 80000, 102400, 128000, 160000, 204800, 409600
            ]
        }
        let filtered = base.filter { $0 >= minISO - 0.1 && $0 <= maxISO + 0.1 }
        return filtered.isEmpty ? [100] : filtered
    }

    // MARK: - Core Exposure Formulas

    /// Computes EV normalized to ISO 100.
    static func ev100(aperture: Double, shutterSeconds: Double, iso: Double) -> Double {
        let safeN = max(aperture, 0.5)
        let safeT = max(shutterSeconds, 1.0 / 64000.0)
        let safeISO = max(iso, 1.0)
        return log2((safeN * safeN) / safeT) - log2(safeISO / 100.0)
    }

    static func shutterSeconds(ev100: Double, aperture: Double, iso: Double) -> Double {
        let safeN = max(aperture, 0.5)
        let safeISO = max(iso, 1.0)
        let evAtISO = ev100 + log2(safeISO / 100.0)
        let raw = (safeN * safeN) / pow(2.0, evAtISO)
        return raw.isFinite ? max(raw, 1.0 / 64000.0) : 1.0 / 125.0
    }

    static func aperture(ev100: Double, shutterSeconds: Double, iso: Double) -> Double {
        let safeT = max(shutterSeconds, 1.0 / 64000.0)
        let safeISO = max(iso, 1.0)
        let evAtISO = ev100 + log2(safeISO / 100.0)
        let squared = safeT * pow(2.0, evAtISO)
        return squared.isFinite && squared > 0 ? sqrt(squared) : 2.8
    }

    static func iso(ev100: Double, aperture: Double, shutterSeconds: Double) -> Double {
        let safeN = max(aperture, 0.5)
        let safeT = max(shutterSeconds, 1.0 / 64000.0)
        let evNeeded = log2((safeN * safeN) / safeT)
        let raw = 100.0 * pow(2.0, evNeeded - ev100)
        return raw.isFinite ? max(raw, 1.0) : 100.0
    }

    static func luxEstimate(ev100: Double) -> Double {
        // ISO 2720 approximation: E (lux) = 2.5 * 2^EV100
        let val = 2.5 * pow(2.0, ev100)
        return val.isFinite ? max(val, 0.0) : 0.0
    }

    static func opticalDensityToStops(_ density: Double) -> Double {
        max(density, 0.0) / 0.30102999566
    }

    static func bellowsFactorStops(extensionMM: Double, focalLengthMM: Double) -> Double {
        guard focalLengthMM > 1, extensionMM > focalLengthMM else { return 0.0 }
        return 2.0 * log2(extensionMM / focalLengthMM)
    }

    /// Continuous Schwarzschild reciprocity failure correction.
    static func applyReciprocity(
        measuredSeconds: Double,
        film: FilmStockProfile
    ) -> (corrected: Double, active: Bool) {
        guard film.reciprocityEnabled,
              film.reciprocityExponent > 1.001,
              measuredSeconds > max(film.reciprocityThresholdSeconds, 0.1) else {
            return (measuredSeconds, false)
        }
        let threshold = max(film.reciprocityThresholdSeconds, 0.1)
        let corrected = threshold * pow(measuredSeconds / threshold, film.reciprocityExponent)
        if !corrected.isFinite {
            return (measuredSeconds, false)
        }
        return (corrected, corrected > measuredSeconds + 0.05)
    }

    // MARK: - Snapping Helpers

    static func nearestValue(_ target: Double, in scale: [Double]) -> Double {
        guard let first = scale.first else { return target }
        let safeTarget = max(target, 0.00001)
        var best = first
        var bestDist = abs(log2(max(first, 0.00001) / safeTarget))
        for item in scale {
            let dist = abs(log2(max(item, 0.00001) / safeTarget))
            if dist < bestDist {
                bestDist = dist
                best = item
            }
        }
        return best
    }

    // MARK: - Full Exposure Solver

    static func solve(
        mode: ExposurePriorityMode,
        ev100Raw: Double,
        calibrationOffsetEV: Double,
        incidentMode: Bool,
        incidentOffsetEV: Double,
        exposureCompEV: Double,
        ndStops: Double,
        bellowsStops: Double,
        desiredAperture: Double,
        desiredShutter: Double,
        desiredISO: Double,
        camera: CameraProfile,
        lens: LensProfile,
        film: FilmStockProfile
    ) -> ExposureSolution {
        let effectiveMinAperture = max(camera.minAperture, lens.maxAperture)
        let effectiveMaxAperture = min(camera.maxAperture, lens.minAperture)
        let apertures = apertureScale(
            increment: camera.stopIncrement,
            min: min(effectiveMinAperture, effectiveMaxAperture),
            max: max(effectiveMinAperture, effectiveMaxAperture)
        )
        let shutters = shutterScale(
            increment: camera.stopIncrement,
            minSeconds: camera.minShutterSeconds,
            maxSeconds: camera.maxShutterSeconds
        )
        let isos = isoScale(
            increment: camera.stopIncrement,
            minISO: camera.minISO,
            maxISO: camera.maxISO
        )

        let totalMeterOffset = calibrationOffsetEV
            + (incidentMode ? incidentOffsetEV : 0.0)
            + lens.evOffset
            - exposureCompEV

        let evEffective = ev100Raw + totalMeterOffset
        let evForCamera = evEffective - ndStops - bellowsStops

        let effectiveISO = nearestValue(desiredISO * pow(2.0, film.pushPullStops), in: isos)
        let safeDesiredA = nearestValue(desiredAperture, in: apertures)
        let safeDesiredS = nearestValue(desiredShutter, in: shutters)

        var outA = safeDesiredA
        var outS = safeDesiredS
        var outISO = effectiveISO
        var deltaEV = 0.0
        var clampedA = false
        var clampedS = false
        var clampedISO = false

        switch mode {
        case .aperturePriority:
            outA = safeDesiredA
            outISO = effectiveISO
            let rawS = shutterSeconds(ev100: evForCamera, aperture: outA, iso: outISO)
            if rawS > camera.maxShutterSeconds {
                // Keep exact long exposure for Bulb timing!
                outS = rawS
                clampedS = rawS > 30.0
            } else if rawS < camera.minShutterSeconds {
                outS = camera.minShutterSeconds
                clampedS = true
                deltaEV = ev100(aperture: outA, shutterSeconds: outS, iso: outISO) - evForCamera
            } else {
                outS = nearestValue(rawS, in: shutters)
            }

        case .shutterPriority:
            outS = safeDesiredS
            outISO = effectiveISO
            let rawA = aperture(ev100: evForCamera, shutterSeconds: outS, iso: outISO)
            outA = nearestValue(rawA, in: apertures)
            if rawA < (apertures.first ?? 1.0) * 0.96 || rawA > (apertures.last ?? 64.0) * 1.04 {
                clampedA = true
                deltaEV = ev100(aperture: outA, shutterSeconds: outS, iso: outISO) - evForCamera
            }

        case .exposurePriority:
            // Coupled EV dial: user slides shutter, aperture follows automatically inside lens limits
            outISO = effectiveISO
            let rawA = aperture(ev100: evForCamera, shutterSeconds: safeDesiredS, iso: outISO)
            outA = nearestValue(rawA, in: apertures)
            let pairedS = shutterSeconds(ev100: evForCamera, aperture: outA, iso: outISO)
            if pairedS > camera.maxShutterSeconds {
                outS = pairedS
                clampedS = pairedS > 30.0
            } else if pairedS < camera.minShutterSeconds {
                outS = camera.minShutterSeconds
                clampedS = true
                deltaEV = ev100(aperture: outA, shutterSeconds: outS, iso: outISO) - evForCamera
            } else {
                outS = nearestValue(pairedS, in: shutters)
            }

        case .isoPriority:
            outA = safeDesiredA
            outS = safeDesiredS
            let rawISO = iso(ev100: evForCamera, aperture: outA, shutterSeconds: outS)
            outISO = nearestValue(rawISO, in: isos)
            if rawISO < (isos.first ?? 25) * 0.95 || rawISO > (isos.last ?? 51200) * 1.05 {
                clampedISO = true
                deltaEV = ev100(aperture: outA, shutterSeconds: outS, iso: outISO) - evForCamera
            }

        case .manual:
            outA = safeDesiredA
            outS = safeDesiredS
            outISO = effectiveISO
            // Positive deltaEV means current camera settings give MORE light than metered (overexposed)
            // Negative deltaEV means UNDEREXPOSED relative to metered EV
            let cameraEV = ev100(aperture: outA, shutterSeconds: outS, iso: outISO)
            deltaEV = evForCamera - cameraEV
        }

        let recip = applyReciprocity(measuredSeconds: outS, film: film)
        let isBulb = recip.corrected >= 1.0 && (mode != .manual || outS >= 1.0)

        return ExposureSolution(
            ev100Raw: ev100Raw,
            ev100Effective: evEffective,
            ev100ForCamera: evForCamera,
            aperture: outA,
            shutterSeconds: outS,
            correctedShutterSeconds: recip.corrected,
            iso: desiredISO,
            effectiveISO: outISO,
            exposureDeltaEV: deltaEV,
            ndStopsApplied: ndStops,
            bellowsStopsApplied: bellowsStops,
            reciprocityAddedSeconds: max(recip.corrected - outS, 0.0),
            isReciprocityActive: recip.active,
            isBulb: isBulb,
            luxEstimate: luxEstimate(ev100: evEffective),
            isApertureClamped: clampedA,
            isShutterClamped: clampedS,
            isISOClamped: clampedISO
        )
    }
}
