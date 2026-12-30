import Foundation

struct MeterLogEntry: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var timestamp: Date = Date()
    var note: String
    var modeCode: String
    var meteringLabel: String
    var ev100: Double
    var kelvin: Double
    var aperture: Double
    var shutterSeconds: Double
    var correctedShutterSeconds: Double
    var iso: Double
    var ndStops: Double
    var cameraName: String
    var lensName: String
    var filmName: String
    var usedFlash: Bool
    var flashSummary: String?
    var gelCode: String?

    static func csvHeader() -> String {
        "Fecha,Nota,Modo,Medicion,EV100,Kelvin,Apertura,Velocidad,VelocidadCorregida,ISO,ND_EV,Camara,Lente,Pelicula,Flash,AjusteFlash,Gel"
    }

    func csvRow() -> String {
        let df = ISO8601DateFormatter()
        let fields: [String] = [
            df.string(from: timestamp),
            note,
            modeCode,
            meteringLabel,
            String(format: "%.1f", ev100),
            String(format: "%.0f", kelvin),
            Formatters.aperture(aperture),
            Formatters.shutter(shutterSeconds),
            Formatters.shutter(correctedShutterSeconds),
            Formatters.iso(iso),
            String(format: "%.1f", ndStops),
            cameraName,
            lensName,
            filmName,
            usedFlash ? "Si" : "No",
            flashSummary ?? "",
            gelCode ?? ""
        ]
        return fields.map { field in
            let escaped = field.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }.joined(separator: ",")
    }

    func readableBlock() -> String {
        var lines = [
            "[\(Formatters.shortDate(timestamp))] \(note.isEmpty ? "Medición" : note)",
            "  \(Formatters.aperture(aperture)) · \(Formatters.shutter(correctedShutterSeconds)) · ISO \(Formatters.iso(iso))  |  EV \(Formatters.ev(ev100)) · \(Int(kelvin.rounded()))K"
        ]
        if ndStops > 0.05 {
            lines.append("  Filtro/Fuelle: +\(String(format: "%.1f", ndStops)) EV")
        }
        if usedFlash, let flashSummary {
            let gelPart = gelCode.map { " · Gel \($0)" } ?? ""
            lines.append("  Flash: \(flashSummary)\(gelPart)")
        }
        lines.append("  Equipo: \(cameraName) · \(lensName) · \(filmName)")
        return lines.joined(separator: "\n")
    }
}
