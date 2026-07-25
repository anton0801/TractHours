//
//  TractHoursApp.swift
//  TractHours
//
//  Entry point. Wires up the environment objects and applies the persisted
//  theme across the whole app. Flow: Splash → Onboarding (first launch) → Main.
//

import SwiftUI
import Firebase

@main
struct TractHoursApp: App {
    @StateObject private var store = MachineStore()
    @StateObject private var app = AppState()

    init() {
        // Debug / QA launch flags used by the verification harness.
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-skipOnboarding") {
            UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        }
        if args.contains("-resetOnboarding") {
            UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding")
        }
        configureAppearance()
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootFlowView()
                .environmentObject(store)
                .environmentObject(app)
                .preferredColorScheme(app.colorScheme)
        }
    }

    private func configureAppearance() {
        UITableView.appearance().backgroundColor = .clear
        UITextView.appearance().backgroundColor = .clear
    }
}
