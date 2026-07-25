//
//  ReportsTabView.swift
//  TractHours
//
//  Tab 5. Reporting hub: cost per hour quick stat plus links to reports,
//  export, reminders, sign-off and settings.
//

import SwiftUI

struct ReportsTabView: View {
    @EnvironmentObject var store: MachineStore
    @EnvironmentObject var app: AppState

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                VStack(spacing: 0) {
                    THHeader("Reports", subtitle: "Records, cost & export") { SettingsGear() }

                    if store.machines.isEmpty {
                        NoMachinePrompt()
                    } else {
                        MachinePickerBar().padding(.bottom, 8)
                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 16) {
                                if let machine = store.selectedMachine {
                                    costCard(machine)
                                    NavRow(icon: "doc.text.fill", title: "Reports & Export",
                                           subtitle: "Build a clean report or PDF",
                                           accent: Theme.primary) {
                                        ReportsExportView(machineID: machine.id)
                                    }
                                    NavRow(icon: "sterlingsign.circle.fill", title: "Cost per Hour",
                                           subtitle: "Fuel + service + downtime rate",
                                           accent: Theme.farm) {
                                        CostPerHourView(machineID: machine.id)
                                    }
                                    NavRow(icon: "square.and.arrow.up.fill", title: "Export & Data",
                                           subtitle: "CSV / PDF of hours and service",
                                           accent: Theme.secondary) {
                                        ExportDataView(machineID: machine.id)
                                    }
                                    NavRow(icon: "bell.badge.fill", title: "Reminders Center",
                                           subtitle: "Service, greasing and pre-start nudges",
                                           accent: Theme.serviceDue,
                                           badge: store.reminders.filter { $0.enabled }.isEmpty ? nil : "\(store.reminders.filter { $0.enabled }.count)",
                                           badgeColor: Theme.primary) {
                                        RemindersView(machineID: machine.id)
                                    }
                                    NavRow(icon: "signature", title: "Records Sign-off",
                                           subtitle: "Approve the period with a signature",
                                           accent: Theme.done) {
                                        SignoffView(machineID: machine.id)
                                    }
                                    NavRow(icon: "gearshape.fill", title: "Settings",
                                           subtitle: "Theme, units, currency, notifications",
                                           accent: Theme.textSecondary) {
                                        SettingsView()
                                    }
                                }
                            }
                            .padding(.horizontal, 18)
                            .padding(.top, 4)
                            .padding(.bottom, 96)
                            .readableColumn()
                        }
                    }
                }
            }
            .navigationBarHidden(true)
        }
    }

    private func costCard(_ machine: Machine) -> some View {
        let b = CostPerHourEngine.breakdown(for: machine)
        return THCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Cost per hour", subtitle: machine.displayTitle, systemImage: "sterlingsign.circle.fill", accent: Theme.farm)
                AdaptiveStack(spacing: 10) {
                    MetricTile(title: "Per hour", value: Formatters.money(b.costPerHour, symbol: app.currency), accent: Theme.primary, systemImage: "gauge.with.needle")
                    MetricTile(title: "Total", value: Formatters.money(b.totalCost, symbol: app.currency), accent: Theme.farm, systemImage: "sum")
                    MetricTile(title: "Hours", value: Formatters.hours(b.hours), accent: Theme.secondary, systemImage: "clock.fill")
                }
            }
        }
    }
}
