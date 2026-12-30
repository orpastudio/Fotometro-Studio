# Fotómetro Studio — Exposímetro Avanzado y Asistente de Flash (iOS)

Aplicación nativa iOS (**SwiftUI + AVFoundation**) diseñada para fotografía digital y analógica, inspirada en el flujo de precisión de exposímetros profesionales y equipada con todas las funciones avanzadas desbloqueadas desde el inicio, más un **asistente activo de flash y luz mixta**.

---

## Funciones principales

### 1. Exposímetro en tiempo real (todas las funciones incluidas)
- **Modos de prioridad:** Prioridad de Apertura (`A`), Prioridad de Obturación (`S`), Prioridad de Exposición / pares acoplados (`P`), Prioridad de ISO (`ISO`) y Manual con aguja analógica EV (`M`, `-4 … 0 … +4 EV`).
- **Modos de medición óptica:** Puntual (*Spot* arrastrable con ángulos `1° / 3° / 5° / 10°` y pipeta `ΔEV`), Ponderada al Centro y Matricial.
- **Multi-Spot y Sistema de Zonas (`0–X`):** guarda varias muestras, evalúa el rango dinámico en pasos y promedia la exposición.
- **Incrementos configurables:** pasos completos (`1 EV`), medios (`1/2 EV`) o tercios (`1/3 EV`).
- **Herramientas analógicas y de larga exposición:**
  - Compensación de filtros **ND** y **Densidad Óptica (OD)**.
  - **Factor de Fuelle** (*Bellows Extension*) para macro y gran formato.
  - **Corrección de falla de reciprocidad** con biblioteca de películas (`Ilford`, `Kodak`, `Fujifilm`, `CineStill`, `Fomapan`) y editor para películas personalizadas.
  - **Temporizador Bulb** integrado con vibración y aviso sonoro al iniciar/finalizar.
- **Telemetría en vivo:** `EV100`, **Luxómetro estimado (`lx`)**, **Temperatura de color (`Kelvin`) y Tinte**, **Histograma en vivo** con aviso de recorte (*clipping*), **selector de lente físico** (`0.5×`, `1×`, `Tele`, `Frontal`) y **marcos de encuadre** (`3:2`, `4:3`, `1:1`, `4:5`, `6:7`, `16:9`, `65:24`).
- **Calibración independiente:** modo reflejada e incidente (difusor) en pasos de `0.1 EV`.

### 2. Asistente activo de Flash y Luz Mixta
- **Pregunta contextual "¿Usarás flash en esta toma?":** al bloquear una medición (`HOLD`) o desde el botón rápido `¿Flash?`, sugiere directamente los parámetros equilibrados para la escena medida.
- **Cálculo real de Número Guía (`GN`):** potencia recomendada en fracción estándar (`1/1` a `1/256`) + ajuste fino en décimas de paso (`±0.X EV`).
- **Auto-Equilibrar en 1 toque:** ajusta `f/`, `t`, `ISO` y `HSS` para mantener la toma equilibrada dentro de `X-Sync` (o activando HSS cuando se requiere).
- **Balance creativo (Flash : Ambiente):** *Relleno sutil (-2 EV)*, *Equilibrado (-1 EV)*, *Igualado (1:1)*, *Key dominante (+1 EV)*, *Dramático (+2 EV)*, *Matar luz ambiente (+3 EV)* y *Personalizado*.
- **Modificadores y pérdidas:** directo, cúpula, paraguas, softbox/octa, beauty dish, grid, rebote techo o valor manual.
- **Sugerencia de gel CTO / CTB:** calcula el desplazamiento Mired comparando los Kelvin ambientes medidos vs el flash (`5600K`).
- **Ley del Cuadrado Inverso y Ratios Multi-Luz (`2:1`, `3:1`, `4:1`, `8:1`).**

### 3. Perfiles ilimitados y Bitácora
- Gestión persistente de **Cámaras**, **Lentes desmontables**, **Películas/Emulsiones**, **Flashes** y **Perfiles Rápidos de Disparo**.
- **Registro (`Log`):** guarda lecturas completas con nota, parámetros de flash y gel; exportable a **CSV** o **Texto plano** mediante `ShareLink`.
- **Guía Rápida integrada:** Sunny 16, ND/OD y reciprocidad orientativa.

---

## Nombre recomendado para el repositorio en GitHub

Usa **`Fotometro-Studio`** (sin espacios ni tilde) para evitar problemas de codificación en URLs (`%C3%B3`) y scripts de compilación.  
En la pantalla de inicio del iPhone la app se mostrará igualmente como **`Fotómetro Studio`**.

---

## Cómo subir a GitHub, compilar e instalar desde Windows (sin Mac)

### Paso 1: Crear el repo y subir el código

Crea el repositorio **`Fotometro-Studio`** en tu cuenta de GitHub (`orpastudio`) y ejecuta en PowerShell:

```powershell
cd "d:\desarrollos PHP\Exposímetro Studio"
git init -b main
git add .
git commit -m "Versión inicial de Fotómetro Studio"
git remote add origin https://github.com/orpastudio/Fotometro-Studio.git
git -c http.version=HTTP/1.1 -c http.postBuffer=999999 push -u https://orpastudio:TU_TOKEN@github.com/orpastudio/Fotometro-Studio.git main
```

*(Recomendación: nunca guardes tu token real dentro de archivos del proyecto ni en comandos registrados.)*

### Paso 2: Descargar `FotometroStudio.ipa`

GitHub Actions compila automáticamente el `.ipa` en `macos-latest` usando **XcodeGen + `xcodebuild`** (`.github/workflows/build-ipa.yml`):

1. **Desde Actions:** ve a la pestaña **Actions** → última ejecución **"Build Fotometro Studio iOS IPA"** → descarga el artefacto **`FotometroStudio-iOS-IPA`** y descomprímelo.
2. **Desde Releases (ideal para Safari / SideStore):** si el push fue a `main`, el `.ipa` también se publica automáticamente en el Release **`latest`**.

### Paso 3: Instalar en tu iPhone

- **Sideloadly (USB-C / Wi-Fi):** arrastra `FotometroStudio.ipa`, ingresa tu Apple ID y pulsa **Start**. Luego confía en el certificado en **Ajustes → General → VPN y gestión de dispositivos**.
- **SideStore (alternativa sugerida):** tras la configuración inicial, permite renovar el certificado directamente desde tu iPhone por Wi-Fi sin conectar al PC cada 7 días.

*(Requiere tener activo **Ajustes → Privacidad y seguridad → Modo de desarrollador** en el iPhone.)*

---

## Versión y Copyright

- **Versión:** `v1.1` (compilación automática incremental en GitHub Actions)
- **Copyright:** `© 2026 ORPA Studio · Todos los derechos reservados`
