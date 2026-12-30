import SwiftUI

struct LogScreen: View {
    @EnvironmentObject private var appState: AppState
    @State private var selectedSection: LogViewSection = .entries

    enum LogViewSection: String, CaseIterable, Identifiable {
        case entries = "Bitácora"
        case reference = "Guía Rápida"

        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                Picker("Vista", selection: $selectedSection) {
                    ForEach(LogViewSection.allCases) { s in
                        Text(s.rawValue).tag(s)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 14)
                .padding(.top, 6)

                if selectedSection == .entries {
                    entriesContent
                } else {
                    referenceContent
                }
            }
            .background(MeterTheme.oledBlack.ignoresSafeArea())
            .navigationTitle("Registro y Guía")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if selectedSection == .entries && !appState.logEntries.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            ShareLink(
                                item: appState.exportLogCSV(),
                                preview: SharePreview("FotometroStudio_Registro.csv")
                            ) {
                                Label("Exportar CSV", systemImage: "tablecells")
                            }
                            ShareLink(
                                item: appState.exportLogText(),
                                preview: SharePreview("FotometroStudio_Registro.txt")
                            ) {
                                Label("Exportar Texto", systemImage: "doc.plaintext")
                            }
                            Button(role: .destructive) {
                                appState.logEntries.removeAll()
                            } label: {
                                Label("Borrar todo", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                                .foregroundStyle(MeterTheme.studioOrange)
                        }
                    }
                }
            }
        }
    }

    private var entriesContent: some View {
        Group {
            if appState.logEntries.isEmpty {
                ContentUnavailableView(
                    "Sin lecturas guardadas",
                    systemImage: "bookmark.slash",
                    description: Text("Pulsa el ícono de marcador en la pestaña Medir para registrar exposiciones, notas y parámetros de flash.")
                )
            } else {
                List {
                    ForEach(appState.logEntries) { entry in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(entry.note.isEmpty ? "Medición \(entry.modeCode)" : entry.note)
                                    .font(.system(size: 14.5, weight: .bold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text(Formatters.shortDate(entry.timestamp))
                                    .font(.system(size: 11))
                                    .foregroundStyle(MeterTheme.textMuted)
                            }

                            HStack(spacing: 10) {
                                Text("\(Formatters.aperture(entry.aperture)) · \(Formatters.shutter(entry.correctedShutterSeconds)) · ISO \(Formatters.iso(entry.iso))")
                                    .monoNumeric(13.5, weight: .bold)
                                    .foregroundStyle(MeterTheme.studioOrange)
                                Spacer()
                                Text("EV \(Formatters.ev(entry.ev100))")
                                    .monoNumeric(11.5, weight: .semibold)
                                    .foregroundStyle(.white)
                                Text(Formatters.kelvin(entry.kelvin))
                                    .monoNumeric(11.5, weight: .medium)
                                    .foregroundStyle(MeterTheme.liquidIce)
                            }

                            if entry.usedFlash, let flashSummary = entry.flashSummary {
                                HStack(spacing: 6) {
                                    Image(systemName: "bolt.fill")
                                        .font(.system(size: 10))
                                        .foregroundStyle(MeterTheme.studioAmber)
                                    Text(flashSummary + (entry.gelCode.map { " · Gel \($0)" } ?? ""))
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(MeterTheme.studioAmber)
                                }
                            }

                            Text("\(entry.cameraName) · \(entry.lensName) · \(entry.filmName)")
                                .font(.system(size: 10.5))
                                .foregroundStyle(MeterTheme.textSecondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        appState.logEntries.remove(atOffsets: offsets)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
    }

    private var referenceContent: some View {
        ScrollView {
            VStack(spacing: 12) {
                referenceCard(title: "REGLA SUNNY 16 (A ISO 100 · t = 1/125s)") {
                    refRow("Sol brillante (sombras duras)", "f/16 · EV 15")
                    refRow("Ligeramente nublado", "f/11 · EV 14")
                    refRow("Nublado suave", "f/8 · EV 13")
                    refRow("Muy nublado / sombra abierta", "f/5.6 · EV 12")
                    refRow("Atardecer / interiores con ventana", "f/4 · EV 10–11")
                    refRow("Interior iluminado / nocturno calle", "f/2 · EV 6–8")
                }

                referenceCard(title: "FILTROS ND Y DENSIDAD ÓPTICA (OD)") {
                    refRow("ND2 · OD 0.3", "+1 paso (2×)")
                    refRow("ND4 · OD 0.6", "+2 pasos (4×)")
                    refRow("ND8 · OD 0.9", "+3 pasos (8×)")
                    refRow("ND16 · OD 1.2", "+4 pasos (16×)")
                    refRow("ND64 · OD 1.8", "+6 pasos (64×)")
                    refRow("ND1000 · OD 3.0", "+10 pasos (1000×)")
                }

                referenceCard(title: "RECIPROCIDAD ORIENTATIVA (PELÍCULAS)") {
                    refRow("Ilford HP5 Plus 400", "p ≈ 1.31 (>1s)")
                    refRow("Kodak Portra 400", "p ≈ 1.32 (>1s)")
                    refRow("Kodak Tri-X 400", "p ≈ 1.33 (>1s)")
                    refRow("Ilford Delta 400", "p ≈ 1.41 (>1s)")
                    refRow("Fomapan 100 / 400", "p ≈ 1.45–1.48 (>1s)")
                    refRow("Fujifilm Acros II 100", "Sin corr. ≤120s")
                }
            }
            .padding(14)
        }
    }

    private func referenceCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 10.5, weight: .bold))
                .tracking(1.0)
                .foregroundStyle(MeterTheme.studioOrange)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .studioCard(cornerRadius: 20)
    }

    private func refRow(_ left: String, _ right: String) -> some View {
        HStack {
            Text(left)
                .font(.system(size: 12.5))
                .foregroundStyle(.white)
            Spacer()
            Text(right)
                .monoNumeric(12, weight: .bold)
                .foregroundStyle(MeterTheme.textSecondary)
        }
    }
}
