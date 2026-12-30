import SwiftUI

enum DocCategory: String, CaseIterable, Identifiable {
    case all = "Todo"
    case metering = "Medición"
    case flash = "Flash"
    case analog = "Analógico"
    case zones = "Zonas"
    case color = "Color"
    case gear = "Equipo"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .all: return "sparkles"
        case .metering: return "scope"
        case .flash: return "bolt.fill"
        case .analog: return "film"
        case .zones: return "circle.lefthalf.filled"
        case .color: return "thermometer.sun.fill"
        case .gear: return "camera.aperture"
        }
    }
}

private struct DocTopic: Identifiable {
    let id: String
    let title: String
    let badge: String
    let summary: String
    let details: String
    let proTip: String
}

private struct DocSection: Identifiable {
    let id: String
    let category: DocCategory
    let title: String
    let subtitle: String
    let imageName: String
    let accent: Color
    let specs: [String]
    let overview: String
    let topics: [DocTopic]
}

struct GuideScreen: View {
    @EnvironmentObject private var appState: AppState
    @State private var selectedCategory: DocCategory = .all
    @State private var searchText = ""
    @State private var expandedTopicIDs: Set<String> = ["met_modes", "fl_prompt", "an_recip"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                // Clean Glass Segmented Switcher: Documentación | Registro
                HStack(spacing: 5) {
                    ForEach(GuideSubTab.allCases) { tab in
                        let active = appState.guideSubTab == tab
                        Button {
                            HapticsManager.tap()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                appState.guideSubTab = tab
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: tab == .docs ? "book.pages.fill" : "bookmark.fill")
                                    .font(.system(size: 11.5, weight: .bold))
                                Text(tab.rawValue)
                                    .font(.system(size: 12.5, weight: active ? .bold : .medium))
                            }
                            .foregroundStyle(active ? MeterTheme.activeInk : .white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8.5)
                            .studioCapsule(active: active, color: .white, tintOpacity: 0.36)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 6)

                if appState.guideSubTab == .docs {
                    documentationScroll
                } else {
                    LogEntriesEmbeddedView()
                }
            }
            .background(StudioGradientBackdrop(accent: MeterTheme.studioOrange))
            .navigationTitle("Guía y Registro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if appState.guideSubTab == .log && !appState.logEntries.isEmpty {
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

    // MARK: - Editorial Documentation Feed

    private var filteredSections: [DocSection] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return Self.sections.compactMap { section in
            if selectedCategory != .all && section.category != selectedCategory {
                return nil
            }
            guard !query.isEmpty else { return section }

            let sectionMatches = section.title.lowercased().contains(query)
                || section.subtitle.lowercased().contains(query)
                || section.overview.lowercased().contains(query)

            let matchingTopics = section.topics.filter { topic in
                topic.title.lowercased().contains(query)
                    || topic.badge.lowercased().contains(query)
                    || topic.summary.lowercased().contains(query)
                    || topic.details.lowercased().contains(query)
                    || topic.proTip.lowercased().contains(query)
            }

            if sectionMatches {
                return section
            } else if !matchingTopics.isEmpty {
                return DocSection(
                    id: section.id,
                    category: section.category,
                    title: section.title,
                    subtitle: section.subtitle,
                    imageName: section.imageName,
                    accent: section.accent,
                    specs: section.specs,
                    overview: section.overview,
                    topics: matchingTopics
                )
            }
            return nil
        }
    }

    private var documentationScroll: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 14) {
                introHeroCard

                // Search bar (Liquid Glass)
                HStack(spacing: 9) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(MeterTheme.studioOrange)
                    TextField("Buscar función (ej. Spot, HSS, CTO, Bulb, ND…)", text: $searchText)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                        .tint(MeterTheme.studioOrange)
                        .autocorrectionDisabled()
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(MeterTheme.textMuted)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .studioCard(cornerRadius: 18, tintOpacity: 0.42)

                // Category Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(DocCategory.allCases) { cat in
                            let active = selectedCategory == cat
                            Button {
                                HapticsManager.tap()
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                    selectedCategory = cat
                                }
                            } label: {
                                Label(cat.rawValue, systemImage: cat.icon)
                                    .font(.system(size: 11.5, weight: active ? .bold : .medium))
                                    .foregroundStyle(active ? MeterTheme.activeInk : .white)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 7)
                                    .studioCapsule(active: active, color: MeterTheme.studioOrange, tintOpacity: 0.36)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Editorial Liquid Glass Section Cards with Hero Background Artwork
                ForEach(filteredSections) { section in
                    docSectionCard(section)
                }

                // Quick Reference Cheat Sheets
                quickTablesCard

                // Version & ORPA Studio Copyright Card
                AppVersionFooterCard()
            }
            .padding(.horizontal, 14)
            .padding(.top, 4)
            .padding(.bottom, 108)
        }
    }

    private var introHeroCard: some View {
        ZStack(alignment: .bottomLeading) {
            Image("doc_metering_hero")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(height: 158)
                .clipped()

            LinearGradient(
                colors: [
                    Color.black.opacity(0.18),
                    Color.black.opacity(0.62),
                    Color.black.opacity(0.92)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            LinearGradient(
                colors: [MeterTheme.studioOrange.opacity(0.28), Color.clear],
                startPoint: .topTrailing,
                endPoint: .bottomLeading
            )

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text("MANUAL PRO")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(MeterTheme.activeInk)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(MeterTheme.studioOrange, in: Capsule())

                    Text(AppInfo.versionDisplay)
                        .monoNumeric(10, weight: .semibold)
                        .foregroundStyle(.white.opacity(0.85))
                }

                Text("Documentación de Fotómetro Studio")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)

                Text("Aprende para qué sirve cada herramienta de medición, flash, película y color en un solo lugar.")
                    .font(.system(size: 12))
                    .foregroundStyle(MeterTheme.textSecondary)
                    .lineLimit(2)
            }
            .padding(16)
        }
        .frame(height: 158)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.45), MeterTheme.studioOrange.opacity(0.35), Color.white.opacity(0.16)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.0
                )
        )
        .shadow(color: .black.opacity(0.45), radius: 14, y: 6)
    }

    private func docSectionCard(_ section: DocSection) -> some View {
        VStack(spacing: 0) {
            // Gradient Photo Hero Header
            ZStack(alignment: .bottomLeading) {
                Image(section.imageName)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(height: 148)
                    .clipped()

                LinearGradient(
                    colors: [
                        Color.black.opacity(0.10),
                        Color.black.opacity(0.58),
                        Color(red: 0.055, green: 0.058, blue: 0.068).opacity(0.96)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                LinearGradient(
                    colors: [section.accent.opacity(0.24), Color.clear],
                    startPoint: .topLeading,
                    endPoint: .center
                )

                VStack(alignment: .leading, spacing: 5) {
                    Label(section.category.rawValue.uppercased(), systemImage: section.category.icon)
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(section.accent)

                    Text(section.title)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)

                    Text(section.subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(MeterTheme.textSecondary)

                    HStack(spacing: 5) {
                        ForEach(section.specs, id: \.self) { spec in
                            Text(spec)
                                .monoNumeric(9.5, weight: .semibold)
                                .foregroundStyle(.white.opacity(0.88))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Color.white.opacity(0.12), in: Capsule())
                        }
                    }
                    .padding(.top, 2)
                }
                .padding(14)
            }
            .frame(height: 148)
            .clipped()

            // Overview + Expandable Topics
            VStack(alignment: .leading, spacing: 10) {
                Text(section.overview)
                    .font(.system(size: 12.2))
                    .foregroundStyle(MeterTheme.textSecondary)
                    .padding(.bottom, 2)

                ForEach(section.topics) { topic in
                    let isExpanded = expandedTopicIDs.contains(topic.id)
                    VStack(alignment: .leading, spacing: 6) {
                        Button {
                            HapticsManager.tap()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                if isExpanded {
                                    expandedTopicIDs.remove(topic.id)
                                } else {
                                    expandedTopicIDs.insert(topic.id)
                                }
                            }
                        } label: {
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(topic.title)
                                            .font(.system(size: 13.5, weight: .bold))
                                            .foregroundStyle(.white)
                                        Text(topic.badge)
                                            .monoNumeric(9, weight: .bold)
                                            .foregroundStyle(section.accent)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(section.accent.opacity(0.16), in: Capsule())
                                    }
                                    Text(topic.summary)
                                        .font(.system(size: 11.2))
                                        .foregroundStyle(MeterTheme.textMuted)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer(minLength: 4)
                                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(MeterTheme.textMuted)
                            }
                        }
                        .buttonStyle(.plain)

                        if isExpanded {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(topic.details)
                                    .font(.system(size: 12))
                                    .foregroundStyle(MeterTheme.textPrimary.opacity(0.88))

                                HStack(alignment: .top, spacing: 6) {
                                    Image(systemName: "lightbulb.fill")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(section.accent)
                                        .padding(.top, 2)
                                    Text(topic.proTip)
                                        .font(.system(size: 11.3, weight: .medium))
                                        .foregroundStyle(section.accent.opacity(0.95))
                                }
                                .padding(9)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(section.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
                            }
                            .padding(.top, 2)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .padding(11)
                    .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
                    )
                }
            }
            .padding(14)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .studioCard(cornerRadius: 24, tintOpacity: 0.45)
    }

    private var quickTablesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHintHeader(
                title: "Tablas Rápidas de Campo",
                subtitle: "Referencia instantánea para luz natural, filtros neutros y compensación de película."
            )

            VStack(alignment: .leading, spacing: 6) {
                Text("SUNNY 16 (ISO 100 · t = 1/125s)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(MeterTheme.studioAmber)
                cheatRow("Sol brillante (sombras duras)", "f/16 · EV 15")
                cheatRow("Nublado ligero", "f/11 · EV 14")
                cheatRow("Nublado suave", "f/8 · EV 13")
                cheatRow("Sombra abierta", "f/5.6 · EV 12")
                cheatRow("Interior con ventana", "f/4 · EV 10–11")
            }

            Divider().overlay(Color.white.opacity(0.10))

            VStack(alignment: .leading, spacing: 6) {
                Text("FILTROS ND Y DENSIDAD ÓPTICA (OD)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(MeterTheme.liquidIce)
                cheatRow("ND2 · OD 0.3", "+1 EV (2×)")
                cheatRow("ND4 · OD 0.6", "+2 EV (4×)")
                cheatRow("ND8 · OD 0.9", "+3 EV (8×)")
                cheatRow("ND16 · OD 1.2", "+4 EV (16×)")
                cheatRow("ND64 · OD 1.8", "+6 EV (64×)")
                cheatRow("ND1000 · OD 3.0", "+10 EV (1000×)")
            }
        }
        .padding(16)
        .studioCard(cornerRadius: 24, tintOpacity: 0.44)
    }

    private func cheatRow(_ left: String, _ right: String) -> some View {
        HStack {
            Text(left)
                .font(.system(size: 12))
                .foregroundStyle(.white)
            Spacer()
            Text(right)
                .monoNumeric(11.5, weight: .bold)
                .foregroundStyle(MeterTheme.textSecondary)
        }
    }

    // MARK: - Complete Documentation Content

    private static let sections: [DocSection] = [
        DocSection(
            id: "sec_metering",
            category: .metering,
            title: "Medición y Modos de Exposición",
            subtitle: "Monitor full-screen, EV100, modos A/S/P/ISO/M y pipeta ΔEV.",
            imageName: "doc_metering_hero",
            accent: MeterTheme.studioOrange,
            specs: ["Spot 1°–10°", "A/S/P/ISO/M", "1 · ½ · ⅓ EV"],
            overview: "La pantalla Medir ocupa toda la pantalla vertical como un monitor profesional. Los controles flotan en Liquid Glass y los diales solo se despliegan al tocar Apertura, Velocidad o ISO.",
            topics: [
                DocTopic(
                    id: "met_modes",
                    title: "Modos A, S, P, ISO y M",
                    badge: "EXPOSICIÓN",
                    summary: "Elige qué parámetro fijas y cuál calcula el exposímetro.",
                    details: "En A (Apertura) fijas f/ y se calcula la velocidad. En S (Obturación) fijas t y se calcula f/. En P (Exposición) giras pares equivalentes acoplados. En ISO fijas f/ y t para calcular sensibilidad. En M (Manual) comparas tus ajustes con la aguja -4 … +4 EV.",
                    proTip: "Toca directamente f/, t o ISO en el dock inferior para desplegar su dial háptico sin tapar el visor."
                ),
                DocTopic(
                    id: "met_spot",
                    title: "Spot Arrastrable y Pipeta ΔEV",
                    badge: "PRECISION",
                    summary: "Mide puntos exactos y calcula la diferencia en pasos.",
                    details: "En modo Puntual (Spot) puedes elegir un ángulo visual de 1°, 3°, 5° o 10° y arrastrar la retícula a cualquier parte del encuadre. La etiqueta ΔEV muestra cuántos pasos más claro (+) o más oscuro (−) está ese punto respecto a tu referencia bloqueada con HOLD.",
                    proTip: "Bloquea primero en el rostro o gris medio con HOLD y luego pasea la retícula por sombras y luces para conocer el rango dinámico."
                ),
                DocTopic(
                    id: "met_incident",
                    title: "Reflejada vs Incidente",
                    badge: "MODO LUZ",
                    summary: "Cambia al instante si colocas un difusor blanco sobre el lente.",
                    details: "La medición reflejada lee la luz que rebota en el sujeto (afectada por ropa negra o blanca). La medición incidente usa una calibración separada para medir la luz que llega al sujeto con domo o difusor.",
                    proTip: "En Ajustes puedes calibrar el offset de reflejada e incidente de forma independiente (±5.0 EV)."
                )
            ]
        ),
        DocSection(
            id: "sec_flash",
            category: .flash,
            title: "Flash y Luz Mixta Equilibrada",
            subtitle: "Potencia exacta en fracciones, X-Sync/HSS y balance creativo.",
            imageName: "doc_flash_hero",
            accent: MeterTheme.studioAmber,
            specs: ["GN ISO 100", "1/1–1/256", "X-Sync/HSS"],
            overview: "Fotómetro Studio enlaza la luz ambiente medida con el cálculo físico de Número Guía para sugerirte potencia de flash, apertura y velocidad equilibradas antes de disparar.",
            topics: [
                DocTopic(
                    id: "fl_prompt",
                    title: "¿Usarás flash? y Auto-Equilibrar",
                    badge: "ASISTENTE",
                    summary: "Te pregunta al bloquear lectura y ajusta la toma en 1 toque.",
                    details: "Cuando pulsas HOLD (o el botón ¿Flash?), puedes activar el asistente. La cápsula flotante muestra la potencia (ej. 1/4 +0.3 EV), gel sugerido y estado de sincronización. Auto-Equilibrar busca automáticamente una combinación segura dentro de X-Sync (o HSS) para que sujeto y fondo queden balanceados.",
                    proTip: "Usa 'Equilibrado -1 EV' para retratos naturales en exterior o 'Dramático +2 EV' para oscurecer el cielo."
                ),
                DocTopic(
                    id: "fl_hs",
                    title: "X-Sync, HSS y Modificadores",
                    badge: "SINCRO",
                    summary: "Evita la banda negra del obturador y compensa softboxes.",
                    details: "Cada cámara tiene una velocidad máxima de sincronización X-Sync (ej. 1/250s). Si necesitas disparar más rápido en pleno sol, la app avisa y calcula la pérdida real de potencia en HSS o cuántos pasos de filtro ND necesitarías para volver a X-Sync.",
                    proTip: "Cada modificador resta luz: Softbox ≈ −1.5 EV, Paraguas translúcido ≈ −1.0 EV, Rebote techo ≈ −2.0 EV."
                ),
                DocTopic(
                    id: "fl_inv",
                    title: "Ley del Cuadrado Inverso y Ratios",
                    badge: "ESTUDIO",
                    summary: "Controla qué tan rápido cae la luz entre sujeto y fondo.",
                    details: "Al acercar el flash al sujeto, la caída de luz hacia el fondo aumenta dramáticamente (oscureciendo la pared). La hoja de Cuadrado Inverso también calcula potencias para esquemas de 3 luces (Key / Fill / Rim) en ratios 2:1, 3:1, 4:1 y 8:1.",
                    proTip: "Para fondos limpios y suaves, aleja el flash del sujeto; para retratos editoriales contrastados, acércalo."
                )
            ]
        ),
        DocSection(
            id: "sec_analog",
            category: .analog,
            title: "Película, Reciprocidad, ND y Bulb",
            subtitle: "Herramientas dedicadas para larga exposición y fotografía analógica.",
            imageName: "doc_analog_hero",
            accent: MeterTheme.studioOrange,
            specs: ["17 Películas", "ND / OD", "Timer Bulb"],
            overview: "Pensado tanto para 35mm, formato medio y gran formato 4×5 como para paisaje digital de larga exposición.",
            topics: [
                DocTopic(
                    id: "an_recip",
                    title: "Falla de Reciprocidad",
                    badge: "ANALÓGICO",
                    summary: "Corrige el tiempo cuando la emulsión pierde sensibilidad.",
                    details: "En exposiciones mayores a ~1s, la mayoría de películas necesitan tiempo adicional según su exponente Schwarzschild (p). La app aplica la corrección continua y te muestra el tiempo sin corregir vs el tiempo real recomendado.",
                    proTip: "Acros II 100 casi no requiere corrección hasta 120s, mientras que Fomapan 100/400 (p≈1.45) multiplica bastante el tiempo."
                ),
                DocTopic(
                    id: "an_nd",
                    title: "Filtros ND, OD y Factor de Fuelle",
                    badge: "LARGA EXPO",
                    summary: "Compensa filtros neutros por pasos o Densidad Óptica.",
                    details: "En Ajustes de Medición (icono deslizadores) puedes aplicar presets ND2–ND1000, CPL o introducir densidad óptica (OD 0.3 = 1 paso). Si usas cámaras macro o de fuelle, activa Factor de Fuelle con la extensión en mm.",
                    proTip: "Mide primero sin el filtro ND puesto, bloquea con HOLD y luego selecciona ND1000 para calcular al instante tu tiempo Bulb."
                ),
                DocTopic(
                    id: "an_bulb",
                    title: "Temporizador Bulb Integrado",
                    badge: "TIMER",
                    summary: "Cuenta regresiva con vibración háptica y aviso sonoro.",
                    details: "Cuando la exposición final (incluyendo ND y reciprocidad) alcanza 1 segundo o más, aparece el botón de reloj en el dock inferior para abrir el temporizador circular Bulb.",
                    proTip: "La app vibra al iniciar, en los últimos 3 segundos y suena al completar para que no quites la mano del cable disparador."
                )
            ]
        ),
        DocSection(
            id: "sec_zones",
            category: .zones,
            title: "Multi-Spot y Sistema de Zonas",
            subtitle: "Evalúa el rango dinámico de la escena desde Zona 0 hasta Zona X.",
            imageName: "doc_zones_hero",
            accent: .white,
            specs: ["Zonas 0–X", "Promedio EV", "Histograma"],
            overview: "Inspirado en el Sistema de Zonas de Ansel Adams: cada zona equivale exactamente a 1 paso EV respecto al gris medio (Zona V).",
            topics: [
                DocTopic(
                    id: "zn_multi",
                    title: "Muestras +P y Rango Dinámico",
                    badge: "MULTI-SPOT",
                    summary: "Guarda varios puntos y calcula el promedio automáticamente.",
                    details: "Pulsa +P en el visor para guardar la lectura puntual actual (P1, P2, P3…). La tira flotante muestra en qué Zona cae cada punto y el spread total (ΔEV) entre tu sombra más oscura y tu luz más brillante.",
                    proTip: "En B&N negativo busca conservar textura en sombras (Zona III) y en luces (Zona VII–VIII)."
                ),
                DocTopic(
                    id: "zn_hist",
                    title: "Histograma y Avisos de Recorte",
                    badge: "MONITOREO",
                    summary: "Detecta sombras empastadas (S%) y altas luces quemadas (L%).",
                    details: "Puedes mostrar u ocultar el histograma flotante desde el botón superior del visor. Si activas Aviso visual de recorte en Ajustes, el borde del monitor se ilumina en azul (sombras) o rojo (altas luces).",
                    proTip: "Mantén L% bajo 5% cuando fotografíes piel o cielos delicados."
                )
            ]
        ),
        DocSection(
            id: "sec_color",
            category: .color,
            title: "Color Kelvin y Geles CTO / CTB",
            subtitle: "Mide la temperatura ambiente y armoniza el flash sin dominantes.",
            imageName: "doc_color_hero",
            accent: MeterTheme.liquidIce,
            specs: ["2000–10000K", "Shift Mired", "CTO / CTB"],
            overview: "El sensor lee en tiempo real la temperatura de color del ambiente en Kelvin y el tinte verde/magenta para ayudarte a mezclar luz natural y flash.",
            topics: [
                DocTopic(
                    id: "col_gel",
                    title: "Selección automática de gel",
                    badge: "COLOR",
                    summary: "Compara el ambiente medido vs el flash (~5600K).",
                    details: "Cuando disparas en interiores cálidos (3200K tungsteno), un flash sin gel se verá azulado. La app calcula el desplazamiento en Mireds y te recomienda 1/1, 1/2, 1/4 o 1/8 CTO (para calentar) o CTB (para enfriar en sombra abierta).",
                    proTip: "En atardecer dorado (4000K), un 1/4 CTO sobre el flash integra los tonos de piel de forma natural."
                )
            ]
        ),
        DocSection(
            id: "sec_gear",
            category: .gear,
            title: "Perfiles de Equipo y Registro",
            subtitle: "Organiza cámaras, lentes, películas, flashes y exporta bitácoras.",
            imageName: "doc_profiles_hero",
            accent: MeterTheme.studioOrange,
            specs: ["Ilimitados", "CSV / TXT", "Persistencia"],
            overview: "Todos tus perfiles y lecturas guardadas se almacenan localmente en el dispositivo para que nunca pierdas tus datos de carrete o estudio.",
            topics: [
                DocTopic(
                    id: "gr_profiles",
                    title: "Perfiles Rápidos de 1 Toque",
                    badge: "FLUJO",
                    summary: "Agrupa Cámara + Lente + Película + Flash por sesión.",
                    details: "En la pestaña Equipo puedes crear cámaras con su propio X-Sync y rangos, lentes con focal y offset EV, películas con Push/Pull y flashes con Número Guía. Luego arma un Perfil Rápido para cambiar todo el setup desde el visor.",
                    proTip: "Ideal si alternas entre una cámara digital mirrorless y una analógica 35mm en la misma jornada."
                ),
                DocTopic(
                    id: "gr_log",
                    title: "Bitácora Exportable",
                    badge: "REGISTRO",
                    summary: "Guarda cada escena con notas, flash y gel.",
                    details: "Pulsa el icono de marcador en Medir para registrar EV, f/, t, ISO, K, flash y nota. Desde la vista Registro (arriba en esta misma pestaña) puedes exportar todo en CSV para Excel/Numbers o en texto plano.",
                    proTip: "Usa el Registro para documentar cada fotograma de tus carretes y aprender cómo responde tu película favorita."
                )
            ]
        )
    ]
}

// MARK: - Embedded Log View (Clean Liquid Glass cards)

private struct LogEntriesEmbeddedView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Group {
            if appState.logEntries.isEmpty {
                VStack(spacing: 14) {
                    Spacer()
                    Image(systemName: "bookmark.slash")
                        .font(.system(size: 38, weight: .light))
                        .foregroundStyle(MeterTheme.studioOrange.opacity(0.85))
                    Text("Sin lecturas guardadas")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Pulsa el botón de marcador en Medir para guardar exposiciones, notas, potencia de flash y gel sugerido.")
                        .font(.system(size: 13))
                        .foregroundStyle(MeterTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 36)
                    Spacer()
                }
                .padding(.bottom, 80)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 10) {
                        SectionHintHeader(
                            title: "Bitácora de Escenas",
                            subtitle: "Historial guardado localmente. Usa el botón compartir arriba para exportar CSV o texto."
                        )
                        .padding(.horizontal, 2)

                        ForEach(appState.logEntries) { entry in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(entry.note.isEmpty ? "Medición \(entry.modeCode)" : entry.note)
                                        .font(.system(size: 14.5, weight: .bold))
                                        .foregroundStyle(.white)
                                    Spacer()
                                    Text(Formatters.shortDate(entry.timestamp))
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(MeterTheme.textMuted)
                                    Button {
                                        appState.logEntries.removeAll { $0.id == entry.id }
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(MeterTheme.textMuted)
                                    }
                                    .buttonStyle(.plain)
                                }

                                HStack(spacing: 8) {
                                    Text("\(Formatters.aperture(entry.aperture)) · \(Formatters.shutter(entry.correctedShutterSeconds)) · ISO \(Formatters.iso(entry.iso))")
                                        .monoNumeric(13.5, weight: .bold)
                                        .foregroundStyle(MeterTheme.studioOrange)
                                    Spacer()
                                    Text("EV \(Formatters.ev(entry.ev100))")
                                        .monoNumeric(11.5, weight: .semibold)
                                        .foregroundStyle(.white)
                                    Text(Formatters.kelvin(entry.kelvin))
                                        .monoNumeric(11, weight: .medium)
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
                            .padding(14)
                            .studioCard(cornerRadius: 20, tintOpacity: 0.44)
                        }

                        AppVersionFooterCard()
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 4)
                    .padding(.bottom, 108)
                }
            }
        }
    }
}
