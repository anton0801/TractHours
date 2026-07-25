//
//  ServiceTabView.swift
//  TractHours
//
//  Tab 3. Service-by-hours hub: health, nearest due gauge, and links to the
//  Due Tracker, interval setup, service log, greasing checks and downtime.
//

import SwiftUI

struct ServiceTabView: View {
    @EnvironmentObject var store: MachineStore

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                VStack(spacing: 0) {
                    THHeader("Service", subtitle: "Service intervals in hours") { SettingsGear() }

                    if store.machines.isEmpty {
                        NoMachinePrompt()
                    } else {
                        MachinePickerBar().padding(.bottom, 8)
                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 16) {
                                if let machine = store.selectedMachine {
                                    summaryCard(machine)
                                    NavRow(icon: "clock.badge.exclamationmark.fill", title: "Hour-based Due Tracker",
                                           subtitle: "Nearest service by hours, overdue on view",
                                           accent: Theme.serviceDue,
                                           badge: badge(machine)) {
                                        DueTrackerView(machineID: machine.id)
                                    }
                                    NavRow(icon: "slider.horizontal.3", title: "Service by Hours",
                                           subtitle: "Set intervals, last-done hours",
                                           accent: Theme.primary) {
                                        ServiceByHoursView(machineID: machine.id)
                                    }
                                    NavRow(icon: "checkmark.seal.fill", title: "Service Log",
                                           subtitle: "Record completed service at X hours",
                                           accent: Theme.done) {
                                        ServiceLogView(machineID: machine.id)
                                    }
                                    NavRow(icon: "drop.triangle.fill", title: "Greasing & Daily Checks",
                                           subtitle: "Pre-start inspection and grease points",
                                           accent: Theme.farm) {
                                        GreasingChecksView(machineID: machine.id)
                                    }
                                    NavRow(icon: "exclamationmark.triangle.fill", title: "Downtime & Repairs",
                                           subtitle: "Breakdowns, downtime and repair cost",
                                           accent: Theme.statusDefect) {
                                        DowntimeView(machineID: machine.id)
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

    private func badge(_ machine: Machine) -> String? {
        let s = ServiceDueEngine.summary(for: machine)
        if s.overdueCount > 0 { return "\(s.overdueCount) over" }
        if s.soonCount > 0 { return "\(s.soonCount) soon" }
        return nil
    }

    private func summaryCard(_ machine: Machine) -> some View {
        let s = ServiceDueEngine.summary(for: machine)
        return THCard(ticks: true) {
            AdaptiveStack(spacing: 16, verticalAlignment: .top) {
                if let nearest = s.nearest {
                    ServiceGaugeView(result: nearest, size: 100)
                } else {
                    HourMeterView(hours: HourMeterEngine.currentHours(machine), size: 100, caption: "HOURS")
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "heart.fill").font(.thText(13, .bold)).foregroundColor(healthColor(s.healthPercent))
                        Text("Service health \(s.healthPercent)%").font(.thHeadline()).foregroundColor(Theme.title)
                    }
                    if let nearest = s.nearest {
                        Text(nearest.name).font(.thBody()).foregroundColor(Theme.body).lineLimit(1)
                        Text(nearest.status == .overdue
                             ? "Overdue by \(Formatters.trim(abs(nearest.hoursLeft)))h"
                             : "Due in \(Formatters.trim(nearest.hoursLeft))h")
                            .font(.thCaption()).foregroundColor(nearest.status.color)
                    } else {
                        Text("No service items set yet.").font(.thCaption()).foregroundColor(Theme.textSecondary)
                    }
                    HStack(spacing: 8) {
                        StatusPill(text: "\(s.overdueCount) overdue", color: s.overdueCount > 0 ? Theme.serviceDue : Theme.textSecondary)
                        StatusPill(text: "\(s.soonCount) soon", color: s.soonCount > 0 ? Theme.statusSoon : Theme.textSecondary)
                    }
                }
                Spacer()
            }
        }
    }

    private func healthColor(_ pct: Int) -> Color {
        pct >= 80 ? Theme.statusOK : (pct >= 50 ? Theme.statusSoon : Theme.serviceDue)
    }
}
