//
//  FleetEngine.swift
//  TractHours
//
//  Aggregates the whole park: total hours, the busiest machine, and normalised
//  values for the comparison bars.
//

import Foundation

struct FleetBar: Identifiable {
    let id: UUID
    var title: String
    var hours: Double
    var fraction: Double            // 0..1 relative to busiest
    var status: MachineStatus
}

struct FleetStats {
    var machineCount: Int
    var totalHours: Double
    var averageHours: Double
    var busiest: Machine?
    var overdueMachines: Int
    var bars: [FleetBar]
}

enum FleetEngine {

    static func stats(machines: [Machine]) -> FleetStats {
        let total = machines.reduce(0) { $0 + HourMeterEngine.currentHours($1) }
        let maxHours = machines.map { HourMeterEngine.currentHours($0) }.max() ?? 0
        let busiest = machines.max { HourMeterEngine.currentHours($0) < HourMeterEngine.currentHours($1) }

        let overdue = machines.filter { ServiceDueEngine.summary(for: $0).overdueCount > 0 }.count

        let bars = machines
            .sorted { HourMeterEngine.currentHours($0) > HourMeterEngine.currentHours($1) }
            .map { m -> FleetBar in
                let h = HourMeterEngine.currentHours(m)
                return FleetBar(
                    id: m.id,
                    title: m.displayTitle,
                    hours: h,
                    fraction: maxHours > 0 ? h / maxHours : 0,
                    status: m.status
                )
            }

        return FleetStats(
            machineCount: machines.count,
            totalHours: total,
            averageHours: machines.isEmpty ? 0 : total / Double(machines.count),
            busiest: busiest,
            overdueMachines: overdue,
            bars: bars
        )
    }
}
