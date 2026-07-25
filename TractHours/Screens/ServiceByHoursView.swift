//
//  ServiceByHoursView.swift
//  TractHours
//
//  Screen 03. Define service items with intervals in ENGINE HOURS and the
//  machine-hours at which each was last done.
//

import SwiftUI

struct ServiceByHoursView: View {
    @EnvironmentObject var store: MachineStore
    let machineID: UUID

    @State private var name = ""
    @State private var interval: Double = 250
    @State private var lastDone: Double = 0
    @State private var notes = ""
    @State private var toast = ToastState()

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }

    var body: some View {
        DetailScaffold("Service by Hours", subtitle: machine.displayTitle, accent: Theme.serviceDue) {
            THCard {
                HStack(spacing: 10) {
                    Image(systemName: "info.circle.fill").foregroundColor(Theme.primary)
                    Text("Machinery is serviced by hours run, not miles. Set each item's interval and when it was last done.")
                        .font(.thCaption()).foregroundColor(Theme.textSecondary)
                }
            }

            SectionHeader(title: "Add service item", systemImage: "plus.circle.fill", accent: Theme.serviceDue)
            LabeledField(label: "Item", text: $name, placeholder: "e.g. Engine oil & filter", systemImage: "wrench.and.screwdriver.fill")
            HStack(spacing: 12) {
                NumberField(label: "Interval (hrs)", value: $interval, unit: "h", systemImage: "arrow.triangle.2.circlepath", accent: Theme.serviceDue)
                NumberField(label: "Last Done (hrs)", value: $lastDone, unit: "h", systemImage: "checkmark", accent: Theme.done)
            }
            NoteField(label: "Notes", text: $notes)

            ActionButton(title: "Set Service", systemImage: "plus") { addItem() }
            HStack(spacing: 10) {
                FarmButton(title: "Keep Service", systemImage: "tray.and.arrow.down.fill") { addItem(keep: true) }
                GhostButton(title: "Clear Fields", systemImage: "arrow.counterclockwise", fullWidth: true) { clear() }
            }

            NavRow(icon: "clock.badge.exclamationmark.fill", title: "Open Hour-based Due",
                   subtitle: "See what's due and overdue", accent: Theme.primary) {
                DueTrackerView(machineID: machineID)
            }

            SectionHeader(title: "Service items",
                          subtitle: machine.serviceItems.isEmpty ? "None set" : "\(machine.serviceItems.count) set",
                          systemImage: "list.bullet")
            if machine.serviceItems.isEmpty {
                EmptyStateCard(icon: "wrench.and.screwdriver.fill",
                               title: "No intervals set",
                               message: "Add the items from the operator's manual — oil, filters, greasing — with the hours between each. The due tracker works from these.")
            } else {
                ForEach(Array(machine.serviceItems.enumerated()), id: \.element.id) { idx, item in
                    itemRow(item).staggered(idx)
                }
            }
        }
        .toast($toast)
    }

    private func itemRow(_ item: ServiceItem) -> some View {
        let current = machine.currentHours
        let nextDue = item.lastDoneHrs + ServiceDueEngine.effectiveInterval(item, machine: machine)
        let left = nextDue - current
        let color: Color = left < 0 ? Theme.serviceDue : (left <= max(machine.tolerance, item.intervalHrs * 0.1) ? Theme.statusSoon : Theme.statusOK)
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(item.name).font(.thBody()).foregroundColor(Theme.body)
                Text("Every \(Formatters.trim(item.intervalHrs))h · last \(Formatters.trim(item.lastDoneHrs))h · next \(Formatters.trim(nextDue))h")
                    .font(.thCaption()).foregroundColor(Theme.textSecondary)
            }
            Spacer()
            Text(left < 0 ? "\(Formatters.trim(abs(left)))h over" : "\(Formatters.trim(left))h")
                .font(.thText(13, .heavy)).foregroundColor(color)
            Button(action: { delete(item) }) {
                Image(systemName: "trash").font(.thText(13, .semibold)).foregroundColor(Theme.serviceDue)
            }
            .buttonStyle(THPressStyle())
        }
        .panelSurface(padding: 12)
    }

    private func addItem(keep: Bool = false) {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            toast = ToastState(message: "Name the service item", icon: "exclamationmark.triangle.fill", color: "#D9483F")
            return
        }
        guard interval > 0 else {
            toast = ToastState(message: "Interval must be > 0", icon: "exclamationmark.triangle.fill", color: "#D9483F")
            return
        }
        let item = ServiceItem(name: name, intervalHrs: interval, lastDoneHrs: lastDone, notes: notes)
        store.addServiceItem(item, to: machineID)
        toast = ToastState(message: "Service item added", icon: "checkmark.circle.fill", color: "#4FB477")
        if !keep { clear(silent: true) }
    }

    private func clear(silent: Bool = false) {
        name = ""; interval = 250; lastDone = 0; notes = ""
        if !silent { toast = ToastState(message: "Fields cleared", icon: "arrow.counterclockwise", color: "#8A9099") }
    }

    private func delete(_ item: ServiceItem) {
        guard let idx = store.machines.firstIndex(where: { $0.id == machineID }) else { return }
        store.machines[idx].serviceItems.removeAll { $0.id == item.id }
        toast = ToastState(message: "Item removed", icon: "trash", color: "#8A9099")
    }
}
