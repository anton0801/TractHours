//
//  FleetView.swift
//  TractHours
//
//  Screen 11. Multi-machine fleet: total park hours, busiest machine, and a
//  comparison of engine hours across every machine.
//

import SwiftUI

struct FleetView: View {
    @EnvironmentObject var store: MachineStore

    var body: some View {
        let stats = FleetEngine.stats(machines: store.machines)
        return DetailScaffold("Fleet", subtitle: "\(stats.machineCount) machines") {
            THCard {
                AdaptiveStack(spacing: 10) {
                    MetricTile(title: "Fleet hours", value: Formatters.hours(stats.totalHours), accent: Theme.primary, systemImage: "gauge.with.needle")
                    MetricTile(title: "Average", value: Formatters.hours(stats.averageHours), accent: Theme.farm, systemImage: "chart.bar.fill")
                    MetricTile(title: "Overdue", value: "\(stats.overdueMachines)", accent: stats.overdueMachines > 0 ? Theme.serviceDue : Theme.statusOK, systemImage: "wrench.and.screwdriver.fill")
                }
            }

            if let busiest = stats.busiest {
                THCard {
                    HStack(spacing: 12) {
                        Image(systemName: "flame.fill").font(.thText(22)).foregroundColor(Theme.primary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Busiest machine").font(.thCaption()).foregroundColor(Theme.textSecondary)
                            Text(busiest.displayTitle).font(.thHeadline()).foregroundColor(Theme.title)
                        }
                        Spacer()
                        MeterChip(hours: HourMeterEngine.currentHours(busiest))
                    }
                }
            }

            SectionHeader(title: "Compare hours", subtitle: "Relative to busiest", systemImage: "chart.bar.xaxis")
            THCard { FleetBarsView(bars: stats.bars) }

            SectionHeader(title: "Switch active machine", systemImage: "arrow.left.arrow.right")
            ForEach(store.machines) { machine in
                Button(action: {
                    UISelectionFeedbackGenerator().selectionChanged()
                    store.selectedMachineID = machine.id
                }) {
                    HStack(spacing: 12) {
                        Image(systemName: machine.type.icon).font(.thText(16, .bold)).foregroundColor(Theme.primary).frame(width: 26)
                        Text(machine.displayTitle).font(.thBody()).foregroundColor(Theme.body)
                        Spacer()
                        if store.selectedMachineID == machine.id {
                            Image(systemName: "checkmark.circle.fill").foregroundColor(Theme.primary)
                        }
                        MeterChip(hours: HourMeterEngine.currentHours(machine))
                    }
                    .padding(12)
                    .background(Theme.card)
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(store.selectedMachineID == machine.id ? Theme.primary : Theme.border, lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(THPressStyle())
            }

            if let id = store.selectedMachineID ?? store.machines.first?.id {
                NavRow(icon: "sterlingsign.circle.fill", title: "Open Cost per Hour",
                       subtitle: "Running cost for the active machine", accent: Theme.farm) {
                    CostPerHourView(machineID: id)
                }
            }
        }
    }
}
