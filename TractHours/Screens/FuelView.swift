//
//  FuelView.swift
//  TractHours
//
//  Screen 06. Fuel by machine: fills, price, and the key metric — consumption
//  and cost per ENGINE HOUR.
//

import SwiftUI

struct FuelView: View {
    @EnvironmentObject var store: MachineStore
    @EnvironmentObject var app: AppState
    let machineID: UUID

    @State private var amount: Double = 0
    @State private var price: Double = 0
    @State private var atHours: Double = 0
    @State private var date = Date()
    @State private var toast = ToastState()

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }

    var body: some View {
        let stats = FuelEngine.stats(for: machine)
        let unavailable = FuelEngine.unavailableReason(for: machine)
        return DetailScaffold("Fuel by Machine", subtitle: machine.displayTitle) {
            THCard(ticks: true) {
                VStack(spacing: 12) {
                    AdaptiveStack(spacing: 10) {
                        MetricTile(title: "Per hour",
                                   value: stats.consumptionPerHour == nil
                                       ? "—"
                                       : "\(Formatters.trim(stats.consumptionPerHour)) \(machine.fuelUnit.short)",
                                   accent: Theme.primary, systemImage: "gauge.with.needle")
                        MetricTile(title: "Cost/hr", value: Formatters.money(stats.costPerHour, symbol: app.currency), accent: Theme.farm, systemImage: "sterlingsign")
                        MetricTile(title: "Total", value: Formatters.money(stats.totalCost, symbol: app.currency), accent: Theme.secondary, systemImage: "sum")
                    }
                    // Consumption is only meaningful between two fills, so the
                    // gap is explained rather than filled with a made-up rate.
                    if let unavailable = unavailable {
                        noteRow(icon: "info.circle.fill", tint: Theme.secondary, text: unavailable)
                    } else if let span = stats.spanHours {
                        noteRow(icon: "arrow.left.and.right", tint: Theme.primary,
                                text: "Measured across \(Formatters.hoursUnit(span)) between the first and last fill.")
                    }
                }
            }

            SectionHeader(title: "Log a fill", systemImage: "plus.circle.fill")
            HStack(spacing: 12) {
                NumberField(label: "Fuel Added", value: $amount, unit: machine.fuelUnit.short, systemImage: "fuelpump.fill")
                NumberField(label: "Price / unit", value: $price, unit: app.currency, systemImage: "sterlingsign", accent: Theme.farm)
            }
            NumberField(label: "At Hours", value: $atHours, unit: "h", systemImage: "gauge.with.needle", accent: Theme.secondary)
            datePicker

            ActionButton(title: "Log Fuel", systemImage: "plus") { add() }
            HStack(spacing: 10) {
                FarmButton(title: "Keep Fuel", systemImage: "tray.and.arrow.down.fill") { add(keep: true) }
                GhostButton(title: "Clear Fields", systemImage: "arrow.counterclockwise", fullWidth: true) { clear() }
            }

            NavRow(icon: "checkmark.seal.fill", title: "Open Service Log",
                   subtitle: "Record completed service", accent: Theme.done) {
                ServiceLogView(machineID: machineID)
            }

            SectionHeader(title: "Fills",
                          subtitle: machine.fuelEntries.isEmpty ? "None yet" : "\(machine.fuelEntries.count) recorded",
                          systemImage: "list.bullet")
            if machine.fuelEntries.isEmpty {
                EmptyStateCard(icon: "fuelpump.fill",
                               title: "No fills logged",
                               message: "Log a fill each time you fuel up. After the second one this machine starts reporting litres per engine hour.")
            } else {
                ForEach(Array(machine.fuelEntries.enumerated()), id: \.element.id) { idx, entry in
                    fuelRow(entry).staggered(idx)
                }
            }
        }
        .toast($toast)
        .onAppear { if atHours == 0 { atHours = machine.currentHours } }
    }

    private func noteRow(icon: String, tint: Color, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.thText(12)).foregroundColor(tint)
            Text(text)
                .font(.thCaption()).foregroundColor(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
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

    private func fuelRow(_ entry: FuelEntry) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Theme.primary.opacity(0.16)).frame(width: 40, height: 40)
                Image(systemName: "fuelpump.fill").font(.thText(15, .bold)).foregroundColor(Theme.primary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(Formatters.trim(entry.amount)) \(machine.fuelUnit.short) at \(Formatters.trim(entry.atHours))h")
                    .font(.thBody()).foregroundColor(Theme.body)
                Text(Formatters.shortDate(entry.date)).font(.thCaption()).foregroundColor(Theme.textSecondary)
            }
            Spacer()
            Text(Formatters.money(entry.cost, symbol: app.currency)).font(.thText(14, .heavy)).foregroundColor(Theme.farm)
            Button(action: { delete(entry) }) {
                Image(systemName: "trash").font(.thText(13, .semibold)).foregroundColor(Theme.serviceDue)
            }
            .buttonStyle(THPressStyle())
        }
        .panelSurface(padding: 12)
    }

    private func add(keep: Bool = false) {
        guard amount > 0 else {
            toast = ToastState(message: "Enter fuel amount", icon: "exclamationmark.triangle.fill", color: "#D9483F")
            return
        }
        let entry = FuelEntry(amount: amount, pricePerUnit: price, atHours: atHours, date: date)
        store.addFuel(entry, to: machineID)
        toast = ToastState(message: "Fuel logged", icon: "checkmark.circle.fill", color: "#4FB477")
        if !keep { amount = 0; price = 0 }
    }

    private func delete(_ entry: FuelEntry) {
        guard let mi = store.machines.firstIndex(where: { $0.id == machineID }) else { return }
        store.machines[mi].fuelEntries.removeAll { $0.id == entry.id }
        toast = ToastState(message: "Fill removed", icon: "trash", color: "#8A9099")
    }

    private func clear() {
        amount = 0; price = 0; atHours = machine.currentHours
        toast = ToastState(message: "Fields cleared", icon: "arrow.counterclockwise", color: "#8A9099")
    }
}
