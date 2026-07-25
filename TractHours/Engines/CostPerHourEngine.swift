//
//  CostPerHourEngine.swift
//  TractHours
//
//  Rolls fuel + service + downtime spend into a running cost per engine hour —
//  the machine's true operating rate.
//
//  With no logged hours there is no rate. That case is nil, not 0.00, so the
//  UI can say "log hours to see cost per hour" instead of quoting a free machine.
//

import Foundation

struct CostBreakdown {
    var fuelCost: Double
    var serviceCost: Double
    var downtimeCost: Double
    var repairCost: Double
    var totalCost: Double
    /// Logged shift hours used as the divisor.
    var hours: Double
    /// Nil while no hours have been logged.
    var costPerHour: Double?

    var fuelPerHour: Double? { hours > 0 ? fuelCost / hours : nil }
    var servicePerHour: Double? { hours > 0 ? serviceCost / hours : nil }
    var downtimePerHour: Double? { hours > 0 ? (downtimeCost + repairCost) / hours : nil }
}

enum CostPerHourEngine {

    static func breakdown(for machine: Machine) -> CostBreakdown {
        let fuel = FuelEngine.stats(for: machine)
        let service = machine.serviceRecords.reduce(0) { $0 + $1.cost }
        let down = DowntimeEngine.stats(for: machine)

        let hours = machine.loggedHours
        let total = fuel.totalCost + service + down.downtimeCost + down.totalRepairCost

        return CostBreakdown(
            fuelCost: fuel.totalCost,
            serviceCost: service,
            downtimeCost: down.downtimeCost,
            repairCost: down.totalRepairCost,
            totalCost: total,
            hours: hours,
            costPerHour: hours > 0 ? total / hours : nil
        )
    }
}
