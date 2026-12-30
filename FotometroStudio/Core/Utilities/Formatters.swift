import Foundation

enum Formatters {
    static func aperture(_ fNumber: Double) -> String {
        if !fNumber.isFinite || fNumber <= 0 { return "f/—" }
        let rounded = (fNumber * 10).rounded() / 10
        if abs(rounded - rounded.rounded()) < 0.05 && rounded >= 10 {
            return String(format: "f/%.0f", rounded)
        }
        return String(format: "f/%.1f", rounded)
    }

    static func apertureCompact(_ fNumber: Double) -> String {
        if !fNumber.isFinite || fNumber <= 0 { return "—" }
        let rounded = (fNumber * 10).rounded() / 10
        if abs(rounded - rounded.rounded()) < 0.05 && rounded >= 10 {
            return String(format: "%.0f", rounded)
        }
        return String(format: "%.1f", rounded)
    }

    static func shutter(_ seconds: Double) -> String {
        if !seconds.isFinite || seconds <= 0 { return "—" }
        if seconds >= 3600 {
            let hrs = Int(seconds) / 3600
            let mins = (Int(seconds) % 3600) / 60
            return "\(hrs)h \(mins)m"
        }
        if seconds >= 60 {
            let mins = Int(seconds) / 60
            let secs = Int(seconds.rounded()) % 60
            return secs == 0 ? "\(mins)m" : "\(mins)m \(secs)s"
        }
        if seconds >= 10 {
            return String(format: "%.0f\"", seconds)
        }
        if seconds >= 0.95 {
            let tenths = (seconds * 10).rounded() / 10
            if abs(tenths - tenths.rounded()) < 0.05 {
                return String(format: "%.0f\"", tenths)
            }
            return String(format: "%.1f\"", tenths)
        }
        if seconds >= 0.28 {
            return String(format: "%.1f\"", seconds)
        }
        let denom = max(Int((1.0 / seconds).rounded()), 1)
        // Nice classic shutter rounding for readability
        let snappedDenom = niceShutterDenominator(denom)
        return "1/\(snappedDenom)"
    }

    private static func niceShutterDenominator(_ raw: Int) -> Int {
        let classics = [
            2, 3, 4, 5, 6, 8, 10, 13, 15, 20, 25, 30, 40, 50, 60, 80,
            100, 125, 160, 200, 250, 320, 400, 500, 640, 800, 1000,
            1250, 1600, 2000, 2500, 3200, 4000, 5000, 6400, 8000, 10000, 12800, 16000
        ]
        var best = raw
        var bestRatio = 1.12
        for candidate in classics {
            let ratio = max(Double(candidate) / Double(raw), Double(raw) / Double(candidate))
            if ratio < bestRatio {
                bestRatio = ratio
                best = candidate
            }
        }
        return best
    }

    static func iso(_ value: Double) -> String {
        if !value.isFinite || value <= 0 { return "—" }
        if value < 10 {
            return String(format: "%.0f", max(value.rounded(), 1))
        }
        return String(format: "%.0f", value.rounded())
    }

    static func ev(_ value: Double) -> String {
        if !value.isFinite { return "—" }
        return String(format: "%.1f", value)
    }

    static func signedEV(_ value: Double) -> String {
        if !value.isFinite { return "—" }
        if abs(value) < 0.05 { return "0.0" }
        return String(format: "%+.1f", value)
    }

    static func lux(_ value: Double) -> String {
        if !value.isFinite || value <= 0 { return "0 lx" }
        if value >= 10000 {
            return String(format: "%.0fk lx", value / 1000.0)
        }
        if value >= 1000 {
            return String(format: "%.1fk lx", value / 1000.0)
        }
        if value >= 10 {
            return String(format: "%.0f lx", value)
        }
        return String(format: "%.1f lx", value)
    }

    static func kelvin(_ value: Double) -> String {
        if !value.isFinite || value <= 0 { return "—K" }
        let rounded = Int((value / 50.0).rounded() * 50.0)
        return "\(rounded)K"
    }

    static func distance(_ meters: Double, unit: DistanceUnit) -> String {
        let converted = unit.fromMeters(meters)
        if converted >= 10 {
            return String(format: "%.0f %@", converted, unit.symbol)
        }
        return String(format: "%.1f %@", converted, unit.symbol)
    }

    static func countdown(_ seconds: Double) -> String {
        let clamped = max(seconds, 0)
        let mins = Int(clamped) / 60
        let secs = Int(clamped) % 60
        let tenths = Int((clamped - floor(clamped)) * 10)
        if mins >= 60 {
            let hrs = mins / 60
            return String(format: "%d:%02d:%02d", hrs, mins % 60, secs)
        }
        if mins > 0 {
            return String(format: "%02d:%02d", mins, secs)
        }
        return String(format: "%02d.%d", secs, tenths)
    }

    static func shortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateFormat = "dd MMM HH:mm"
        return formatter.string(from: date)
    }
}
