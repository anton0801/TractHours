//
//  RootFlowView.swift
//  TractHours
//
//  Gates the app flow: Splash → Onboarding (first launch only) → Main tabs.
//

import SwiftUI

struct RootFlowView: View {
    @EnvironmentObject var store: MachineStore
    @EnvironmentObject var app: AppState
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    @State private var showSplash = true

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            if showSplash {
                SplashView { withAnimation(.easeInOut(duration: 0.45)) { showSplash = false } }
                    .transition(.opacity)
            } else if !hasCompletedOnboarding {
                OnboardingView()
                    .transition(.opacity)
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
    }
}
