//
//  ImplementsView.swift
//  TractHours
//
//  Screen 05. Track implements/attachments (bucket, tiller, mower, PTO gear)
//  and their greasing/maintenance against machine hours.
//

import SwiftUI

struct ImplementsView: View {
    @EnvironmentObject var store: MachineStore
    let machineID: UUID

    @State private var name = ""
    @State private var usesPTO = false
    @State private var maintenance = ""
    @State private var greaseInterval: Double = 50
    @State private var notes = ""
    @State private var toast = ToastState()

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }

    var body: some View {
        DetailScaffold("Implements", subtitle: machine.displayTitle, accent: Theme.farm) {
            SectionHeader(title: "Add implement", systemImage: "plus.circle.fill", accent: Theme.farm)
            LabeledField(label: "Implement", text: $name, placeholder: "e.g. Rotary tiller", systemImage: "gearshape.2.fill")
            HStack {
                Toggle(isOn: $usesPTO) {
                    HStack(spacing: 8) {
                        Image(systemName: "bolt.horizontal.fill").foregroundColor(Theme.secondary)
                        Text("Driven by PTO").font(.thBody()).foregroundColor(Theme.body)
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: Theme.farm))
            }
            .panelSurface(padding: 14)

            LabeledField(label: "Maintenance", text: $maintenance, placeholder: "Grease pins, check blades", systemImage: "wrench.fill")
            NumberField(label: "Grease Interval (hrs)", value: $greaseInterval, unit: "h", systemImage: "drop.triangle.fill", accent: Theme.farm)
            NoteField(label: "Notes", text: $notes)

            ActionButton(title: "Add Implement", systemImage: "plus") { add() }
            HStack(spacing: 10) {
                FarmButton(title: "Keep Implement", systemImage: "tray.and.arrow.down.fill") { add(keep: true) }
                GhostButton(title: "Clear Fields", systemImage: "arrow.counterclockwise", fullWidth: true) { clear() }
            }

            NavRow(icon: "fuelpump.fill", title: "Open Fuel by Machine",
                   subtitle: "Fuel and consumption per hour", accent: Theme.primary) {
                FuelView(machineID: machineID)
            }

            SectionHeader(title: "Implements",
                          subtitle: machine.implements.isEmpty ? "None tracked" : "\(machine.implements.count) tracked",
                          systemImage: "list.bullet")
            if machine.implements.isEmpty {
                EmptyStateCard(icon: "gearshape.2.fill",
                               title: "No attachments yet",
                               message: "Add the bucket, tiller or topper and Tract Hours counts their greasing against this machine's engine hours.")
            } else {
                ForEach(Array(machine.implements.enumerated()), id: \.element.id) { idx, imp in
                    implementRow(imp).staggered(idx)
                }
            }
        }
        .toast($toast)
    }

    private func implementRow(_ imp: Implement) -> some View {
        let current = machine.currentHours
        let overdue = imp.greaseIntervalHrs > 0 && (current - imp.lastGreasedHrs) >= imp.greaseIntervalHrs
        return HStack(spacing: 12) {
            ZStack {
                Circle().fill(Theme.farm.opacity(0.16)).frame(width: 40, height: 40)
                Image(systemName: imp.usesPTO ? "bolt.horizontal.fill" : "gearshape.2.fill")
                    .font(.thText(16, .bold)).foregroundColor(Theme.farm)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(imp.name).font(.thBody()).foregroundColor(Theme.body).lineLimit(1)
                    if imp.usesPTO { StatusPill(text: "PTO", color: Theme.secondary) }
                }
                Text(imp.maintenance.isEmpty ? "No maintenance note" : imp.maintenance)
                    .font(.thCaption()).foregroundColor(Theme.textSecondary).lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                StatusPill(text: overdue ? "Grease due" : "OK", color: overdue ? Theme.serviceDue : Theme.statusOK)
                Button(action: { markGreased(imp) }) {
                    Text("Grease now").font(.thText(10, .bold)).foregroundColor(Theme.farm)
                }
                .buttonStyle(THPressStyle())
            }
            Button(action: { delete(imp) }) {
                Image(systemName: "trash").font(.thText(13, .semibold)).foregroundColor(Theme.serviceDue)
            }
            .buttonStyle(THPressStyle())
        }
        .panelSurface(padding: 12)
    }

    private func add(keep: Bool = false) {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            toast = ToastState(message: "Name the implement", icon: "exclamationmark.triangle.fill", color: "#D9483F")
            return
        }
        let imp = Implement(name: name, usesPTO: usesPTO, maintenance: maintenance,
                            lastGreasedHrs: machine.currentHours, greaseIntervalHrs: greaseInterval, notes: notes)
        store.addImplement(imp, to: machineID)
        toast = ToastState(message: "Implement added", icon: "checkmark.circle.fill", color: "#4FB477")
        if !keep { clear(silent: true) }
    }

    private func markGreased(_ imp: Implement) {
        guard let mi = store.machines.firstIndex(where: { $0.id == machineID }),
              let ii = store.machines[mi].implements.firstIndex(where: { $0.id == imp.id }) else { return }
        store.machines[mi].implements[ii].lastGreasedHrs = machine.currentHours
        toast = ToastState(message: "Greased at \(Formatters.hoursUnit(machine.currentHours))", icon: "drop.triangle.fill", color: "#6FA84A")
    }

    private func delete(_ imp: Implement) {
        guard let mi = store.machines.firstIndex(where: { $0.id == machineID }) else { return }
        store.machines[mi].implements.removeAll { $0.id == imp.id }
        toast = ToastState(message: "Implement removed", icon: "trash", color: "#8A9099")
    }

    private func clear(silent: Bool = false) {
        name = ""; usesPTO = false; maintenance = ""; greaseInterval = 50; notes = ""
        if !silent { toast = ToastState(message: "Fields cleared", icon: "arrow.counterclockwise", color: "#8A9099") }
    }
}
