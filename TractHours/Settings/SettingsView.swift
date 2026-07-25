//
//  SettingsView.swift
//  TractHours
//
//  Every control has a real effect: theme repaints the app live, units/currency
//  flow through all screens, notifications call UNUserNotificationCenter, and
//  Clear Data wipes the store.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: MachineStore
    @EnvironmentObject var app: AppState

    @State private var showClear = false
    @State private var toast = ToastState()
    @State private var pendingCount = 0

    private let currencies = ["£", "$", "€", "zł", "₴"]

    var body: some View {
        DetailScaffold("Settings", subtitle: "Preferences & data") {
            // Appearance
            SectionHeader(title: "Appearance", systemImage: "paintbrush.fill")
            THCard {
                VStack(spacing: 12) {
                    Text("Theme").font(.thBody()).foregroundColor(Theme.body).frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 8) {
                        ForEach(AppThemeMode.allCases) { mode in
                            Chip(title: mode.label, selected: app.themeMode == mode) {
                                app.themeMode = mode
                            }
                        }
                    }
                    Text("Dark keeps the instrument-panel look; Light is a paper theme; System follows the device.")
                        .font(.thCaption()).foregroundColor(Theme.textSecondary).frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            // Units & currency
            SectionHeader(title: "Units & currency", systemImage: "ruler.fill")
            THCard {
                VStack(spacing: 14) {
                    HStack {
                        Text("Fuel units").font(.thBody()).foregroundColor(Theme.body)
                        Spacer()
                        ForEach(FuelUnit.allCases) { u in
                            Chip(title: u.short, selected: app.fuelUnit == u, color: Theme.farm) { app.fuelUnit = u }
                        }
                    }
                    Divider().background(Theme.border)
                    HStack {
                        Text("Currency").font(.thBody()).foregroundColor(Theme.body)
                        Spacer()
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(currencies, id: \.self) { c in
                                    Chip(title: c, selected: app.currency == c) { app.currency = c }
                                }
                            }
                        }
                    }
                }
            }

            // Defaults
            SectionHeader(title: "Machine defaults", systemImage: "slider.horizontal.3")
            THCard {
                VStack(spacing: 14) {
                    Text("Default machine type").font(.thBody()).foregroundColor(Theme.body).frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 8) {
                        ForEach(MachineType.allCases) { t in
                            Chip(title: t.label, selected: app.defaultMachineType == t) { app.defaultMachineType = t }
                        }
                    }
                    Divider().background(Theme.border)
                    Text("Default usage load").font(.thBody()).foregroundColor(Theme.body).frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 8) {
                        ForEach(UsageProfile.allCases) { p in
                            Chip(title: p.label, selected: app.defaultUsage == p, color: Theme.secondary) { app.defaultUsage = p }
                        }
                    }
                }
            }

            // Notifications
            SectionHeader(title: "Notifications", systemImage: "bell.fill")
            THCard {
                VStack(spacing: 12) {
                    Toggle(isOn: Binding(get: { app.notificationsEnabled }, set: { on in
                        app.notificationsEnabled = on
                        if on {
                            // The master switch is the other place permission is
                            // legitimately needed — the user just asked for it.
                            NotificationManager.shared.ensureAuthorized { granted in
                                toast = granted
                                    ? ToastState(message: "Notifications on", icon: "bell.fill", color: "#4FB477")
                                    : ToastState(message: "Allow in iOS Settings", icon: "bell.slash.fill", color: "#D9483F")
                                if granted { store.rescheduleAllReminders() }
                            }
                        } else {
                            NotificationManager.shared.cancelAll()
                            toast = ToastState(message: "Notifications off", icon: "bell.slash.fill", color: "#8A9099")
                        }
                    })) {
                        Text("Enable reminders").font(.thBody()).foregroundColor(Theme.body)
                    }
                    .toggleStyle(SwitchToggleStyle(tint: Theme.primary))

                    Divider().background(Theme.border)
                    Toggle(isOn: $app.hapticsEnabled) {
                        Text("Haptic feedback").font(.thBody()).foregroundColor(Theme.body)
                    }
                    .toggleStyle(SwitchToggleStyle(tint: Theme.primary))

                    Divider().background(Theme.border)
                    HStack {
                        Text("Pending reminders").font(.thCaption()).foregroundColor(Theme.textSecondary)
                        Spacer()
                        Text("\(pendingCount)").font(.thText(14, .bold)).foregroundColor(Theme.primary)
                    }
                }
            }

            // Data
            SectionHeader(title: "Data", systemImage: "externaldrive.fill")
            THCard {
                VStack(spacing: 12) {
                    HStack {
                        Text("Machines stored").font(.thBody()).foregroundColor(Theme.body)
                        Spacer()
                        Text("\(store.machines.count)").font(.thText(15, .bold)).foregroundColor(Theme.primary)
                    }
                    Text("All data is stored locally on this device. No account, no cloud.")
                        .font(.thCaption()).foregroundColor(Theme.textSecondary).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            Button(action: { showClear = true }) {
                HStack(spacing: 8) {
                    Image(systemName: "trash.fill").font(.thText(15, .semibold))
                    Text("Clear All Data").font(.thText(16, .bold))
                }
                .foregroundColor(Theme.onDanger).frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(Theme.statusDefect).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(THPressStyle())

            // About / disclaimer
            THCard {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Tract Hours \(appVersion)").font(.thCaption()).foregroundColor(Theme.textSecondary)
                    Text("Follow the machine manufacturer's service schedule. Take care with hydraulics and PTO — work only per the operator's manual.")
                        .font(.thCaption()).foregroundColor(Theme.textDisabled)
                }
            }
        }
        .toast($toast)
        .onAppear { NotificationManager.shared.pendingCount { pendingCount = $0 } }
        .alert(isPresented: $showClear) {
            Alert(title: Text("Clear all data?"),
                  message: Text("This removes every machine, log and reminder. This cannot be undone."),
                  primaryButton: .destructive(Text("Clear")) {
                    store.clearAll()
                    pendingCount = 0
                    toast = ToastState(message: "All data cleared", icon: "trash.fill", color: "#8A9099")
                  },
                  secondaryButton: .cancel())
        }
    }

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        return "v\(v)"
    }
}
