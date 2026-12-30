import SwiftUI
import UIKit

@main
struct FotometroStudioApp: App {
    @StateObject private var appState = AppState()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        UIApplication.shared.isIdleTimerDisabled = true
    }

    var body: some Scene {
        WindowGroup {
            RootStudioView()
                .environmentObject(appState)
                .preferredColorScheme(.dark)
                .onAppear {
                    appState.startCamera()
                }
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .active:
                        appState.startCamera()
                    case .background:
                        appState.stopCamera()
                    default:
                        break
                    }
                }
        }
    }
}

struct RootStudioView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ZStack(alignment: .bottom) {
            MeterTheme.oledBlack.ignoresSafeArea()

            Group {
                switch appState.selectedTab {
                case .meter:
                    MeterScreen()
                case .flash:
                    FlashScreen()
                case .profiles:
                    ProfilesScreen()
                case .log:
                    LogScreen()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom) {
                Color.clear.frame(height: 74)
            }

            // Floating Liquid Glass Tab Bar
            floatingTabBar
                .padding(.horizontal, 16)
                .padding(.bottom, 8)

            // Toast notification
            if let message = appState.toastMessage {
                VStack {
                    Text(message)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(MeterTheme.textPrimary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .studioCapsule(active: false)
                        .shadow(color: .black.opacity(0.45), radius: 12, y: 4)
                        .padding(.top, 12)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .sheet(isPresented: $appState.bulbSheetPresented) {
            BulbTimerSheet(durationSeconds: appState.solution.correctedShutterSeconds)
                .presentationDetents([.medium])
                .presentationBackground(MeterTheme.oledBlack)
        }
    }

    private var floatingTabBar: some View {
        HStack(spacing: 4) {
            ForEach(StudioTab.allCases) { tab in
                let isSelected = appState.selectedTab == tab
                Button {
                    HapticsManager.tap()
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                        appState.selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 17, weight: isSelected ? .bold : .medium))
                            if tab == .flash && appState.flashIntent == .useFlash {
                                Circle()
                                    .fill(MeterTheme.studioOrange)
                                    .frame(width: 6, height: 6)
                                    .offset(x: 6, y: -2)
                            }
                        }
                        Text(tab.label)
                            .font(.system(size: 10.5, weight: isSelected ? .bold : .medium))
                    }
                    .foregroundStyle(isSelected ? MeterTheme.activeInk : MeterTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background {
                        if isSelected {
                            Capsule(style: .continuous)
                                .fill(tab == .flash ? MeterTheme.studioOrange : Color.white)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(
            Capsule(style: .continuous)
                .fill(Color(white: 0.09, opacity: 0.92))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.85)
                )
        )
        .shadow(color: .black.opacity(0.55), radius: 14, y: 6)
    }
}
