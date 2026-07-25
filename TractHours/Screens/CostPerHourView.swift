//
//  CostPerHourView.swift
//  TractHours
//
//  Screen 12. Running cost per engine hour = (fuel + service + downtime) ÷
//  hours. The operator hourly rate drives the downtime cost.
//

import SwiftUI

struct CostPerHourView: View {
    @EnvironmentObject var store: MachineStore
    @EnvironmentObject var app: AppState
    let machineID: UUID

    @State private var toast = ToastState()

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }

    var body: some View {
        let bind = store.binding(for: machineID)
        let b = CostPerHourEngine.breakdown(for: machine)
        return DetailScaffold("Cost per Hour", subtitle: machine.displayTitle, accent: Theme.farm) {
            // Headline cost/hr. With no logged hours there is no rate at all —
            // showing 0.00 would claim the machine runs for free.
            THCard(ticks: true) {
                VStack(spacing: 4) {
                    Text("RUNNING COST / HOUR")
                        .font(.thStamp(11, .bold)).thLabelTracking()
                        .foregroundColor(Theme.textDisabled)
                    Text(Formatters.money(b.costPerHour, symbol: app.currency))
                        .font(.thMeter())
                        .foregroundColor(b.costPerHour == nil ? Theme.textDisabled : Theme.primary)
                        .lineLimit(1).minimumScaleFactor(0.5)
                    Text(b.costPerHour == nil
                         ? "Log hours to see cost per hour"
                         : "Over \(Formatters.hoursUnit(b.hours)) logged")
                        .font(.thCaption()).foregroundColor(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
            }

            if b.costPerHour == nil {
                NavRow(icon: "gauge.with.needle", title: "Log Hours",
                       subtitle: "Spend is recorded — it just needs hours to divide by",
                       accent: Theme.primary) {
                    HoursLogView(machineID: machineID)
                }
            }

            // Stacked breakdown bar
            SectionHeader(title: "What makes the hour", systemImage: "chart.pie.fill", accent: Theme.farm)
            costBar(b)

            AdaptiveStack(spacing: 10) {
                MetricTile(title: "Fuel", value: Formatters.money(b.fuelCost, symbol: app.currency), accent: Theme.primary, systemImage: "fuelpump.fill")
                MetricTile(title: "Service", value: Formatters.money(b.serviceCost, symbol: app.currency), accent: Theme.farm, systemImage: "wrench.fill")
                MetricTile(title: "Downtime", value: Formatters.money(b.downtimeCost + b.repairCost, symbol: app.currency), accent: Theme.serviceDue, systemImage: "clock.badge.xmark.fill")
            }

            SectionHeader(title: "Operator rate", subtitle: "Used to cost lost hours", systemImage: "person.fill")
            NumberField(label: "Downtime Rate (per hour)", value: bind.downtimeRate, unit: app.currency, systemImage: "sterlingsign", accent: Theme.serviceDue)

            ActionButton(title: "Calculate", systemImage: "function") {
                toast = b.costPerHour == nil
                    ? ToastState(message: "Log hours first", icon: "exclamationmark.triangle.fill", color: "#D9483F")
                    : ToastState(message: "Cost/hr = \(Formatters.money(b.costPerHour, symbol: app.currency))",
                                 icon: "sterlingsign.circle.fill", color: "#E89B2A")
            }
            HStack(spacing: 10) {
                FarmButton(title: "Keep Stats", systemImage: "tray.and.arrow.down.fill") {
                    toast = ToastState(message: "Saved", icon: "checkmark.circle.fill", color: "#4FB477")
                }
                GhostButton(title: "Clear Rate", systemImage: "arrow.counterclockwise", fullWidth: true) {
                    if let mi = store.machines.firstIndex(where: { $0.id == machineID }) { store.machines[mi].downtimeRate = 0 }
                    toast = ToastState(message: "Rate cleared", icon: "arrow.counterclockwise", color: "#8A9099")
                }
            }

            NavRow(icon: "square.and.arrow.up.fill", title: "Open Export",
                   subtitle: "Export hours and costs", accent: Theme.primary) {
                ExportDataView(machineID: machineID)
            }
        }
        .toast($toast)
    }

    private func costBar(_ b: CostBreakdown) -> some View {
        let total = max(b.totalCost, 0.0001)
        return GeometryReader { geo in
            let w = geo.size.width
            HStack(spacing: 2) {
                segment(width: w * CGFloat(b.fuelCost / total), color: Theme.primary)
                segment(width: w * CGFloat(b.serviceCost / total), color: Theme.farm)
                segment(width: w * CGFloat((b.downtimeCost + b.repairCost) / total), color: Theme.serviceDue)
            }
        }
        .frame(height: 16)
        .clipShape(Instrument.tagShape())
    }

    private func segment(width: CGFloat, color: Color) -> some View {
        Rectangle().fill(color).frame(width: max(0, width))
    }
}
