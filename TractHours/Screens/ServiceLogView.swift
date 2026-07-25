//
//  ServiceLogView.swift
//  TractHours
//
//  Screen 07. Record completed service at X hours. Logging against a known
//  interval item resets its "last done" so the next due recalculates.
//
//  This screen holds the app's one celebration. Clearing an item that was
//  actually overdue is rare and worth marking, so its gauge sweeps back down
//  into the green with a success haptic, once. Logging routine service — the
//  thing done dozens of times a season — passes without ceremony.
//

import SwiftUI

struct ServiceLogView: View {
    @EnvironmentObject var store: MachineStore
    @EnvironmentObject var app: AppState
    let machineID: UUID

    @State private var itemName = ""
    @State private var atHours: Double = 0
    @State private var parts = ""
    @State private var cost: Double = 0
    @State private var toast = ToastState()
    /// The item that was just brought back from overdue, if any.
    @State private var recovered: ServiceDueResult?

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }

    var body: some View {
        DetailScaffold("Service Log", subtitle: machine.displayTitle, accent: Theme.done) {
            if let recovered = recovered {
                recoveryCard(recovered)
            }

            SectionHeader(title: "Record service", systemImage: "checkmark.seal.fill", accent: Theme.done)

            if !machine.serviceItems.isEmpty {
                Text("PICK AN INTERVAL ITEM").font(.thStamp(11, .bold)).thLabelTracking().foregroundColor(Theme.textDisabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(machine.serviceItems) { item in
                            Chip(title: item.name, selected: itemName == item.name, color: Theme.done) {
                                itemName = item.name
                            }
                        }
                    }
                }
            }

            LabeledField(label: "Item Done", text: $itemName, placeholder: "e.g. Engine oil & filter", systemImage: "wrench.and.screwdriver.fill")
            NumberField(label: "At Hours", value: $atHours, unit: "h", systemImage: "gauge.with.needle")
            LabeledField(label: "Parts", text: $parts, placeholder: "e.g. Oil 8L, filter", systemImage: "shippingbox.fill")
            NumberField(label: "Cost", value: $cost, unit: app.currency, systemImage: "sterlingsign", accent: Theme.farm)

            ActionButton(title: "Log Service", systemImage: "checkmark") { add() }
            HStack(spacing: 10) {
                FarmButton(title: "Keep Log", systemImage: "tray.and.arrow.down.fill") { add(keep: true) }
                GhostButton(title: "Clear Fields", systemImage: "arrow.counterclockwise", fullWidth: true) { clear() }
            }

            NavRow(icon: "exclamationmark.triangle.fill", title: "Open Downtime & Repairs",
                   subtitle: "Log breakdowns and downtime", accent: Theme.statusDefect) {
                DowntimeView(machineID: machineID)
            }

            SectionHeader(title: "History",
                          subtitle: machine.serviceRecords.isEmpty ? "Nothing recorded" : "\(machine.serviceRecords.count) records",
                          systemImage: "clock.arrow.circlepath")
            if machine.serviceRecords.isEmpty {
                EmptyStateCard(icon: "checkmark.seal.fill",
                               title: "No service recorded",
                               message: "Log work as you do it. Each record resets that item's interval, so the due tracker stays honest.")
            } else {
                ForEach(machine.serviceRecords) { rec in
                    recordRow(rec)
                }
            }
        }
        .toast($toast)
        .onAppear { if atHours == 0 { atHours = machine.currentHours } }
    }

    private func recordRow(_ rec: ServiceRecord) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Theme.done.opacity(0.16)).frame(width: 40, height: 40)
                Image(systemName: "checkmark.seal.fill").font(.thText(15, .bold)).foregroundColor(Theme.done)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(rec.itemName).font(.thBody()).foregroundColor(Theme.body).lineLimit(1)
                Text("At \(Formatters.trim(rec.atHours))h · \(Formatters.shortDate(rec.date))").font(.thCaption()).foregroundColor(Theme.textSecondary)
            }
            Spacer()
            Text(Formatters.money(rec.cost, symbol: app.currency)).font(.thText(14, .heavy)).foregroundColor(Theme.farm)
            Button(action: { delete(rec) }) {
                Image(systemName: "trash").font(.thText(13, .semibold)).foregroundColor(Theme.serviceDue)
            }
            .buttonStyle(THPressStyle())
        }
        .panelSurface(padding: 12)
    }

    // MARK: - Celebration

    /// Shown only when the item just logged had actually run past due.
    private func recoveryCard(_ result: ServiceDueResult) -> some View {
        THCard(ticks: true) {
            AdaptiveStack(spacing: 16, verticalAlignment: .top) {
                ServiceGaugeView(result: result, size: 92, celebrating: true)
                VStack(alignment: .leading, spacing: 5) {
                    Text("Back in the green")
                        .font(.thTitle2()).foregroundColor(Theme.done)
                    Text(result.name)
                        .font(.thText(15, .medium)).foregroundColor(Theme.body).lineLimit(2)
                    Text("Next due at \(Formatters.hours(result.nextDueHrs)) h")
                        .font(.thCaption()).foregroundColor(Theme.textSecondary)
                }
                Spacer(minLength: 0)
            }
        }
        .transition(.opacity)
    }

    private func add(keep: Bool = false) {
        guard !itemName.trimmingCharacters(in: .whitespaces).isEmpty else {
            toast = ToastState(message: "Name the service done", icon: "exclamationmark.triangle.fill", color: "#D9483F")
            return
        }
        // Was this item actually overdue before we cleared it?
        let wasOverdue = ServiceDueEngine.summary(for: machine).results
            .first { $0.name == itemName }?.status == .overdue

        let rec = ServiceRecord(itemName: itemName, atHours: atHours, parts: parts, cost: cost, date: Date())
        let clearedName = itemName
        store.addServiceRecord(rec, to: machineID, resetItemNamed: itemName)
        toast = ToastState(message: "Service logged · interval reset", icon: "checkmark.circle.fill", color: "#4FB477")

        if wasOverdue,
           let now = ServiceDueEngine.summary(for: machine).results.first(where: { $0.name == clearedName }) {
            withAnimation(Motion.spring) { recovered = now }
            // The gauge fires its haptic itself; this just clears the card.
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.5) {
                withAnimation(Motion.spring) { recovered = nil }
            }
        }
        if !keep { clear(silent: true) }
    }

    private func delete(_ rec: ServiceRecord) {
        guard let mi = store.machines.firstIndex(where: { $0.id == machineID }) else { return }
        store.machines[mi].serviceRecords.removeAll { $0.id == rec.id }
        toast = ToastState(message: "Record removed", icon: "trash", color: "#8A9099")
    }

    private func clear(silent: Bool = false) {
        itemName = ""; parts = ""; cost = 0; atHours = machine.currentHours
        if !silent { toast = ToastState(message: "Fields cleared", icon: "arrow.counterclockwise", color: "#8A9099") }
    }
}
