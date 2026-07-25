//
//  ImplementsTabView.swift
//  TractHours
//
//  Tab 4. Implements & attachments hub, plus fuel and seasonal use links.
//

import SwiftUI

struct ImplementsTabView: View {
    @EnvironmentObject var store: MachineStore

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                VStack(spacing: 0) {
                    THHeader("Implements", subtitle: "Attachments, PTO & greasing") { SettingsGear() }

                    if store.machines.isEmpty {
                        NoMachinePrompt()
                    } else {
                        MachinePickerBar().padding(.bottom, 8)
                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 16) {
                                if let machine = store.selectedMachine {
                                    summaryCard(machine)
                                    NavRow(icon: "gearshape.2.fill", title: "Implements & Attachments",
                                           subtitle: "Bucket, tiller, mower, PTO service",
                                           accent: Theme.farm,
                                           badge: greaseBadge(machine)) {
                                        ImplementsView(machineID: machine.id)
                                    }
                                    NavRow(icon: "fuelpump.fill", title: "Fuel by Machine",
                                           subtitle: "Fills, consumption and cost per hour",
                                           accent: Theme.primary) {
                                        FuelView(machineID: machine.id)
                                    }
                                    NavRow(icon: "snowflake", title: "Seasonal Use",
                                           subtitle: "Busy season and winter storage",
                                           accent: Theme.secondary) {
                                        SeasonalUseView(machineID: machine.id)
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

    private func greaseBadge(_ machine: Machine) -> String? {
        let due = ReadinessEngine.evaluate(machine).greasingDue
        return due > 0 ? "\(due) grease" : nil
    }

    private func summaryCard(_ machine: Machine) -> some View {
        let fuel = FuelEngine.stats(for: machine)
        return THCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Overview", subtitle: machine.displayTitle, systemImage: "gearshape.2.fill", accent: Theme.farm)
                AdaptiveStack(spacing: 10) {
                    MetricTile(title: "Implements", value: "\(machine.implements.count)", accent: Theme.farm, systemImage: "gearshape.2.fill")
                    MetricTile(title: "Fuel/hr", value: fuel.consumptionPerHour == nil ? "—" : "\(Formatters.trim(fuel.consumptionPerHour)) \(machine.fuelUnit.short)", accent: Theme.primary, systemImage: "fuelpump.fill")
                    MetricTile(title: "PTO", value: "\(machine.implements.filter { $0.usesPTO }.count)", accent: Theme.secondary, systemImage: "bolt.horizontal.fill")
                }
            }
        }
    }
}
