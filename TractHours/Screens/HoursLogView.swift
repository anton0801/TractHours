//
//  HoursLogView.swift
//  TractHours
//
//  Screen 02. Log engine hours per shift/task. The running total is the basis
//  for service-by-hours and downtime.
//

import SwiftUI

struct HoursLogView: View {
    @EnvironmentObject var store: MachineStore
    let machineID: UUID

    @State private var shiftHours: Double = 0
    @State private var task: String = ""
    @State private var date = Date()
    @State private var toast = ToastState()

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }

    var body: some View {
        DetailScaffold("Hours Log", subtitle: machine.displayTitle) {
            // Running total, with the composition spelled out beneath it so the
            // number is never something the user has to take on trust.
            THCard(ticks: true) {
                VStack(spacing: 6) {
                    Text("RUNNING TOTAL")
                        .font(.thStamp(11, .bold)).thLabelTracking()
                        .foregroundColor(Theme.textDisabled)
                    Text(Formatters.hoursUnit(machine.currentHours))
                        .font(.thMeter()).foregroundColor(Theme.primary)
                        .lineLimit(1).minimumScaleFactor(0.5)
                    Text(HourMeterEngine.stats(for: machine).composition)
                        .font(.thCaption()).foregroundColor(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
            }

            NavRow(icon: "checkmark.gobackward", title: "Correct meter reading",
                   subtitle: "If the dial on the machine says something else",
                   accent: Theme.secondary) {
                MeterCorrectionView(machineID: machineID)
            }

            SectionHeader(title: "Log this shift", systemImage: "plus.circle.fill")
            NumberField(label: "Hours This Shift", value: $shiftHours, unit: "h", systemImage: "gauge.with.needle")
            LabeledField(label: "Task", text: $task, placeholder: "e.g. Ploughing north field", systemImage: "list.bullet")
            datePicker

            ActionButton(title: "Log Hours", systemImage: "plus") { logHours() }
            HStack(spacing: 10) {
                FarmButton(title: "Keep Hours", systemImage: "tray.and.arrow.down.fill") { logHours(keep: true) }
                GhostButton(title: "Clear Fields", systemImage: "arrow.counterclockwise", fullWidth: true) {
                    shiftHours = 0; task = ""
                    toast = ToastState(message: "Fields cleared", icon: "arrow.counterclockwise", color: "#8A9099")
                }
            }

            NavRow(icon: "wrench.and.screwdriver.fill", title: "Open Service by Hours",
                   subtitle: "Set intervals in engine hours", accent: Theme.serviceDue) {
                ServiceByHoursView(machineID: machineID)
            }

            // Recent shifts
            SectionHeader(title: "Recent shifts",
                          subtitle: machine.shifts.isEmpty ? "None logged" : "\(machine.shifts.count) logged",
                          systemImage: "clock.arrow.circlepath")
            if machine.shifts.isEmpty {
                EmptyStateCard(icon: "gauge.with.needle",
                               title: "Meter hasn't moved",
                               message: "Log the hours at the end of a shift. Everything else in the app — service, fuel, cost — counts from these.")
            } else {
                ForEach(machine.shifts.prefix(6)) { shift in
                    shiftRow(shift)
                }
            }
        }
        .toast($toast)
    }

    private var datePicker: some View {
        HStack {
            Text("Date").font(.thText(13, .semibold)).foregroundColor(Theme.textSecondary)
            Spacer()
            DatePicker("", selection: $date, displayedComponents: .date).labelsHidden()
        }
        .padding(.vertical, 10).padding(.horizontal, 14)
        .wellSurface(padding: 0)
    }

    private func shiftRow(_ shift: ShiftLog) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(shift.task.isEmpty ? "Shift" : shift.task).font(.thBody()).foregroundColor(Theme.body).lineLimit(1)
                Text(Formatters.shortDate(shift.date)).font(.thCaption()).foregroundColor(Theme.textSecondary)
            }
            Spacer()
            Text("+\(Formatters.hoursUnit(shift.hours))").font(.thText(15, .heavy)).foregroundColor(Theme.farm)
            Button(action: { delete(shift) }) {
                Image(systemName: "trash").font(.thText(13, .semibold)).foregroundColor(Theme.serviceDue)
            }
            .buttonStyle(THPressStyle())
        }
        .panelSurface(padding: 12)
    }

    private func logHours(keep: Bool = false) {
        guard shiftHours > 0 else {
            toast = ToastState(message: "Enter hours worked", icon: "exclamationmark.triangle.fill", color: "#D9483F")
            return
        }
        let shift = ShiftLog(hours: shiftHours, task: task, date: date)
        store.addShift(shift, to: machineID)
        toast = ToastState(message: "Logged \(Formatters.hoursUnit(shiftHours))", icon: "checkmark.circle.fill", color: "#4FB477")
        if !keep { shiftHours = 0; task = "" }
    }

    private func delete(_ shift: ShiftLog) {
        guard let idx = store.machines.firstIndex(where: { $0.id == machineID }) else { return }
        store.machines[idx].shifts.removeAll { $0.id == shift.id }
        toast = ToastState(message: "Shift removed", icon: "trash", color: "#8A9099")
    }
}
