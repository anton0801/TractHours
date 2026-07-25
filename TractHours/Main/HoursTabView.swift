//
//  HoursTabView.swift
//  TractHours
//
//  Tab 2. Engine-hours dashboard for the active machine, with the hour meter,
//  quick load stats, and links to the Hours Log and Hours Board screens.
//

import SwiftUI

struct HoursTabView: View {
    @EnvironmentObject var store: MachineStore

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                VStack(spacing: 0) {
                    THHeader("Hours", subtitle: "Engine hours per shift") { SettingsGear() }

                    if store.machines.isEmpty {
                        NoMachinePrompt()
                    } else {
                        MachinePickerBar().padding(.bottom, 8)
                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 16) {
                                if let machine = store.selectedMachine {
                                    meterCard(machine)
                                    NavRow(icon: "gauge.with.needle", title: "Log Hours",
                                           subtitle: "Record engine hours worked this shift",
                                           accent: Theme.primary) {
                                        HoursLogView(machineID: machine.id)
                                    }
                                    NavRow(icon: "list.bullet.rectangle.fill", title: "Hours Board",
                                           subtitle: "Recent shifts with running totals",
                                           accent: Theme.farm) {
                                        HoursBoardView(machineID: machine.id)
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

    private func meterCard(_ machine: Machine) -> some View {
        let stats = HourMeterEngine.stats(for: machine)
        let service = ServiceDueEngine.summary(for: machine)
        let progress = service.nearest?.progress ?? 0
        return THCard {
            VStack(spacing: 16) {
                HourMeterView(hours: stats.currentHours, intervalProgress: progress, size: 190)
                AdaptiveStack(spacing: 10) {
                    MetricTile(title: "This week", value: Formatters.hoursUnit(stats.hoursThisWeek), accent: Theme.primary, systemImage: "calendar")
                    MetricTile(title: "Avg / day", value: Formatters.trim(stats.avgHoursPerDay), accent: Theme.farm, systemImage: "chart.line.uptrend.xyaxis")
                    MetricTile(title: "Shifts", value: "\(stats.shiftCount)", accent: Theme.secondary, systemImage: "number")
                }
            }
        }
    }
}
