//
//  DowntimeView.swift
//  TractHours
//
//  Screen 08. Log breakdowns and downtime, see what fails most and what it
//  costs (repairs + lost-hours × operator rate).
//

import SwiftUI

struct DowntimeView: View {
    @EnvironmentObject var store: MachineStore
    @EnvironmentObject var app: AppState
    let machineID: UUID

    @State private var breakdown = ""
    @State private var downtimeHrs: Double = 0
    @State private var repairCost: Double = 0
    @State private var resolved = true
    @State private var notes = ""
    @State private var toast = ToastState()

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }

    var body: some View {
        let stats = DowntimeEngine.stats(for: machine)
        return DetailScaffold("Downtime & Repairs", subtitle: machine.displayTitle, accent: Theme.statusDefect) {
            THCard {
                AdaptiveStack(spacing: 10) {
                    MetricTile(title: "Downtime", value: "\(Formatters.trim(stats.totalDowntimeHrs))h", accent: Theme.statusDefect, systemImage: "clock.badge.xmark.fill")
                    MetricTile(title: "Repairs", value: Formatters.money(stats.totalRepairCost, symbol: app.currency), accent: Theme.primary, systemImage: "wrench.fill")
                    MetricTile(title: "Cost", value: Formatters.money(stats.totalCost, symbol: app.currency), accent: Theme.farm, systemImage: "sum")
                }
            }
            if let mf = stats.mostFrequent {
                THCard {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Theme.statusDefect)
                        Text("Most frequent breakdown: ").font(.thCaption()).foregroundColor(Theme.textSecondary)
                        + Text(mf).font(.thText(12, .bold)).foregroundColor(Theme.title)
                        Spacer()
                    }
                }
            }

            SectionHeader(title: "Log a breakdown", systemImage: "plus.circle.fill", accent: Theme.statusDefect)
            LabeledField(label: "Breakdown", text: $breakdown, placeholder: "e.g. Hydraulic hose burst", systemImage: "exclamationmark.triangle.fill")
            HStack(spacing: 12) {
                NumberField(label: "Downtime", value: $downtimeHrs, unit: "h", systemImage: "clock.fill", accent: Theme.statusDefect)
                NumberField(label: "Repair Cost", value: $repairCost, unit: app.currency, systemImage: "sterlingsign", accent: Theme.farm)
            }
            HStack {
                Toggle(isOn: $resolved) {
                    HStack(spacing: 8) {
                        Image(systemName: resolved ? "checkmark.circle.fill" : "wrench.and.screwdriver.fill").foregroundColor(resolved ? Theme.done : Theme.statusSoon)
                        Text(resolved ? "Resolved" : "Still open").font(.thBody()).foregroundColor(Theme.body)
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: Theme.done))
            }
            .panelSurface(padding: 14)
            NoteField(label: "Notes", text: $notes)

            ActionButton(title: "Log Downtime", systemImage: "plus") { add() }
            HStack(spacing: 10) {
                FarmButton(title: "Keep Log", systemImage: "tray.and.arrow.down.fill") { add(keep: true) }
                GhostButton(title: "Clear Fields", systemImage: "arrow.counterclockwise", fullWidth: true) { clear() }
            }

            NavRow(icon: "drop.triangle.fill", title: "Open Greasing & Checks",
                   subtitle: "Daily grease and pre-start", accent: Theme.farm) {
                GreasingChecksView(machineID: machineID)
            }

            SectionHeader(title: "Log",
                          subtitle: machine.downtime.isEmpty ? "Nothing recorded" : "\(machine.downtime.count) entries",
                          systemImage: "list.bullet")
            if machine.downtime.isEmpty {
                EmptyStateCard(icon: "exclamationmark.triangle.fill",
                               title: "No breakdowns logged",
                               message: "A good record. Log a breakdown when one happens and its lost hours and repair cost feed straight into cost per hour.")
            } else {
                ForEach(machine.downtime) { entry in
                    downtimeRow(entry)
                }
            }
        }
        .toast($toast)
    }

    private func downtimeRow(_ entry: DowntimeEntry) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill((entry.resolved ? Theme.textSecondary : Theme.statusDefect).opacity(0.16)).frame(width: 40, height: 40)
                Image(systemName: entry.resolved ? "checkmark" : "exclamationmark.triangle.fill")
                    .font(.thText(15, .bold)).foregroundColor(entry.resolved ? Theme.textSecondary : Theme.statusDefect)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.breakdown).font(.thBody()).foregroundColor(Theme.body).lineLimit(1)
                Text("\(Formatters.trim(entry.downtimeHrs))h down · \(Formatters.shortDate(entry.date))").font(.thCaption()).foregroundColor(Theme.textSecondary)
            }
            Spacer()
            Text(Formatters.money(entry.repairCost, symbol: app.currency)).font(.thText(14, .heavy)).foregroundColor(Theme.primary)
            Button(action: { delete(entry) }) {
                Image(systemName: "trash").font(.thText(13, .semibold)).foregroundColor(Theme.serviceDue)
            }
            .buttonStyle(THPressStyle())
        }
        .panelSurface(padding: 12)
    }

    private func add(keep: Bool = false) {
        guard !breakdown.trimmingCharacters(in: .whitespaces).isEmpty else {
            toast = ToastState(message: "Describe the breakdown", icon: "exclamationmark.triangle.fill", color: "#D9483F")
            return
        }
        let entry = DowntimeEntry(breakdown: breakdown, downtimeHrs: downtimeHrs, repairCost: repairCost, date: Date(), resolved: resolved, notes: notes)
        store.addDowntime(entry, to: machineID)
        toast = ToastState(message: "Downtime logged", icon: "checkmark.circle.fill", color: "#4FB477")
        if !keep { clear(silent: true) }
    }

    private func delete(_ entry: DowntimeEntry) {
        guard let mi = store.machines.firstIndex(where: { $0.id == machineID }) else { return }
        store.machines[mi].downtime.removeAll { $0.id == entry.id }
        toast = ToastState(message: "Entry removed", icon: "trash", color: "#8A9099")
    }

    private func clear(silent: Bool = false) {
        breakdown = ""; downtimeHrs = 0; repairCost = 0; resolved = true; notes = ""
        if !silent { toast = ToastState(message: "Fields cleared", icon: "arrow.counterclockwise", color: "#8A9099") }
    }
}
