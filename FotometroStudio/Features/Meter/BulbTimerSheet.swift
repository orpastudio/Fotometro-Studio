import AudioToolbox
import SwiftUI

struct BulbTimerSheet: View {
    let durationSeconds: Double
    @Environment(\.dismiss) private var dismiss

    @State private var remaining: Double = 0
    @State private var isRunning: Bool = false
    @State private var finished: Bool = false
    @State private var timer: Timer?

    private var safeDuration: Double { max(durationSeconds, 1.0) }

    var body: some View {
        VStack(spacing: 24) {
            Capsule()
                .fill(Color.white.opacity(0.25))
                .frame(width: 40, height: 5)
                .padding(.top, 10)

            Text("TEMPORIZADOR BULB")
                .font(.system(size: 12, weight: .bold))
                .tracking(1.4)
                .foregroundStyle(MeterTheme.studioOrange)

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.12), lineWidth: 10)
                    .frame(width: 210, height: 210)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        finished ? MeterTheme.safeGreen : MeterTheme.studioOrange,
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 210, height: 210)
                    .animation(.linear(duration: 0.1), value: progress)

                VStack(spacing: 6) {
                    Text(Formatters.countdown(remaining))
                        .monoNumeric(44, weight: .bold)
                        .foregroundStyle(finished ? MeterTheme.safeGreen : .white)

                    Text(finished ? "OBTURADOR LISTO" : "Objetivo: \(Formatters.shutter(safeDuration))")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(MeterTheme.textSecondary)
                }
            }

            HStack(spacing: 14) {
                Button {
                    reset()
                } label: {
                    Label("Reiniciar", systemImage: "arrow.counterclockwise")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .studioCapsule(active: false)
                }
                .buttonStyle(.plain)

                Button {
                    toggleRun()
                } label: {
                    Label(isRunning ? "Pausar" : (finished ? "Repetir" : "Iniciar"), systemImage: isRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(MeterTheme.activeInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .studioCapsule(active: true, color: finished ? MeterTheme.safeGreen : MeterTheme.studioOrange)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)

            Button("Cerrar") {
                stopTimer()
                dismiss()
            }
            .font(.system(size: 13.5, weight: .medium))
            .foregroundStyle(MeterTheme.textSecondary)
            .padding(.bottom, 12)
        }
        .onAppear {
            remaining = safeDuration
        }
        .onDisappear {
            stopTimer()
        }
    }

    private var progress: CGFloat {
        guard safeDuration > 0 else { return 0 }
        return CGFloat(min(max(1.0 - (remaining / safeDuration), 0.0), 1.0))
    }

    private func toggleRun() {
        if isRunning {
            stopTimer()
            HapticsManager.tap()
            return
        }
        if finished || remaining <= 0.05 {
            remaining = safeDuration
            finished = false
        }
        HapticsManager.alertPulse()
        AudioServicesPlaySystemSound(1113)
        isRunning = true

        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            if remaining <= 0.1 {
                remaining = 0
                isRunning = false
                finished = true
                stopTimer()
                HapticsManager.success()
                AudioServicesPlaySystemSound(1005)
            } else {
                remaining -= 0.1
                if abs(remaining - 3.0) < 0.05 || abs(remaining - 2.0) < 0.05 || abs(remaining - 1.0) < 0.05 {
                    HapticsManager.tick()
                }
            }
        }
    }

    private func reset() {
        stopTimer()
        HapticsManager.tap()
        remaining = safeDuration
        finished = false
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        isRunning = false
    }
}
