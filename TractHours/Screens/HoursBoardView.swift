//
//  HoursBoardView.swift
//  TractHours
//
//  Screen 15. A board of recent shifts — date, hours, task and the running
//  meter total after each. Sortable by date or hours.
//

import SwiftUI

struct HoursBoardView: View {
    @EnvironmentObject var store: MachineStore
    let machineID: UUID

    enum SortMode: String, CaseIterable, Identifiable {
        case newest, oldest, longest
        var id: String { rawValue }
        var label: String {
            switch self {
            case .newest: return "Newest"
            case .oldest: return "Oldest"
            case .longest: return "Longest"
            }
        }
    }

    @State private var sort: SortMode = .newest
    @State private var toast = ToastState()

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }

    var body: some View {
        DetailScaffold("Hours Board", subtitle: machine.displayTitle) {
            let totals = sortedTotals()

            THCard(ticks: true) {
                VStack(spacing: 12) {
                    AdaptiveStack(spacing: 10) {
                        MetricTile(title: "Current", value: Formatters.hoursUnit(machine.currentHours), accent: Theme.primary, systemImage: "gauge.with.needle")
                        MetricTile(title: "Shifts", value: "\(machine.shifts.count)", accent: Theme.farm, systemImage: "number")
                        MetricTile(title: "Logged", value: Formatters.hoursUnit(machine.loggedHours), accent: Theme.secondary, systemImage: "sum")
                    }
                    HStack(spacing: 6) {
                        Image(systemName: "function").font(.thText(11, .semibold)).foregroundColor(Theme.textDisabled)
                        Text(HourMeterEngine.stats(for: machine).composition)
                            .font(.thCaption()).foregroundColor(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                }
            }

            HStack {
                Text("SORT").font(.thStamp(11, .bold)).thLabelTracking().foregroundColor(Theme.textDisabled)
                Spacer()
                ForEach(SortMode.allCases) { m in
                    Chip(title: m.label, selected: sort == m) { sort = m }
                }
            }

            if totals.isEmpty {
                EmptyStateCard(icon: "gauge.with.needle", title: "No shifts yet",
                               message: "Log the hours worked at the end of a shift and the board fills with running meter totals.")
            } else {
                ForEach(Array(totals.enumerated()), id: \.element.shift.id) { idx, item in
                    boardRow(item.shift, total: item.total).staggered(idx)
                }
            }

            NavRow(icon: "bell.badge.fill", title: "Open Reminders",
                   subtitle: "Nudge to log hours and service", accent: Theme.serviceDue) {
                RemindersView(machineID: machineID)
            }
        }
        .toast($toast)
    }

    private func sortedTotals() -> [(shift: ShiftLog, total: Double)] {
        let base = HourMeterEngine.runningTotals(machine) // newest first
        switch sort {
        case .newest: return base
        case .oldest: return base.reversed()
        case .longest: return base.sorted { $0.shift.hours > $1.shift.hours }
        }
    }

    private func boardRow(_ shift: ShiftLog, total: Double) -> some View {
        HStack(spacing: 12) {
            VStack(spacing: 0) {
                Text(Formatters.dayMonth(shift.date)).font(.thText(12, .bold)).foregroundColor(Theme.primary)
            }
            .frame(width: 52)
            Rectangle().fill(Theme.border).frame(width: 1, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(shift.task.isEmpty ? "Shift" : shift.task).font(.thBody()).foregroundColor(Theme.body).lineLimit(1)
                Text("Meter \(Formatters.hours(total))h").font(.thCaption()).foregroundColor(Theme.textSecondary)
            }
            Spacer()
            Text("+\(Formatters.hoursUnit(shift.hours))").font(.thText(15, .heavy)).foregroundColor(Theme.farm)
        }
        .panelSurface(padding: 12)
    }
}
