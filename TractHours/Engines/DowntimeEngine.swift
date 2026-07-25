//
//  DowntimeEngine.swift
//  TractHours
//
//  Breakdown / downtime analytics: total lost hours, repair spend, and which
//  fault recurs most. Downtime cost = lost hours × the operator hourly rate.
//

import Foundation

struct DowntimeStats {
    var totalDowntimeHrs: Double
    var totalRepairCost: Double
    var downtimeCost: Double        // lost-hours × rate
    var totalCost: Double           // repairs + downtime cost
    var breakdownCount: Int
    var openCount: Int
    var mostFrequent: String?
}

enum DowntimeEngine {

    static func stats(for machine: Machine) -> DowntimeStats {
        let entries = machine.downtime
        let totalHrs = entries.reduce(0) { $0 + $1.downtimeHrs }
        let repairCost = entries.reduce(0) { $0 + $1.repairCost }
        let downtimeCost = totalHrs * machine.downtimeRate
        let open = entries.filter { !$0.resolved }.count

        // Most frequent breakdown label.
        var counts: [String: Int] = [:]
        for e in entries where !e.breakdown.isEmpty {
            counts[e.breakdown, default: 0] += 1
        }
        let mostFrequent = counts.sorted { $0.value > $1.value }.first?.key

        return DowntimeStats(
            totalDowntimeHrs: totalHrs,
            totalRepairCost: repairCost,
            downtimeCost: downtimeCost,
            totalCost: repairCost + downtimeCost,
            breakdownCount: entries.count,
            openCount: open,
            mostFrequent: mostFrequent
        )
    }
}
