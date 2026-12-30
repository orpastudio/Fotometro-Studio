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
    @Namespace private var tabNamespace

    var body: some View {
        ZStack(alignment: .bottom) {
            MeterTheme.oledBlack.ignoresSafeArea()

            // Screen host (Meter draws its camera monitor edge-to-edge internally!)
            Group {
                switch appState.selectedTab {
                case .meter:
                    MeterScreen()
                case .flash:
                    FlashScreen()
                case .profiles:
                    ProfilesScreen()
                case .guide:
                    GuideScreen()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Floating Liquid Glass Tab Bar
            floatingTabBar
                .padding(.horizontal, 18)
                .padding(.bottom, 6)

            // Floating Glass Toast Notification
            if let message = appState.toastMessage {
                VStack {
                    HStack(spacing: 7) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(MeterTheme.studioOrange)
                        Text(message)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(MeterTheme.textPrimary)
                            .lineLimit(2)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .studioCapsule(active: false, tintOpacity: 0.48)
                    .padding(.top, 58)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .statusBarHidden(appState.selectedTab == .meter)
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
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
                        appState.selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 2.5) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 16, weight: isSelected ? .bold : .medium))
                            if tab == .flash && appState.flashIntent == .useFlash && !isSelected {
                                Circle()
                                    .fill(MeterTheme.studioOrange)
                                    .frame(width: 6, height: 6)
                                    .offset(x: 6, y: -2)
                            }
                        }
                        Text(tab.label)
                            .font(.system(size: 10, weight: isSelected ? .bold : .medium))
                    }
                    .foregroundStyle(isSelected ? MeterTheme.activeInk : MeterTheme.textPrimary.opacity(0.84))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7.5)
                    .background {
                        if isSelected {
                            Capsule(style: .continuous)
                                .fill(tab == .flash ? MeterTheme.studioOrange : Color.white.opacity(0.95))
                                .matchedGeometryEffect(id: "activeStudioTab", in: tabNamespace)
                                .shadow(
                                    color: (tab == .flash ? MeterTheme.studioOrange : Color.white).opacity(0.32),
                                    radius: 8, y: 2
                                )
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .studioCapsule(active: false, tintOpacity: 0.36)
    }
}
