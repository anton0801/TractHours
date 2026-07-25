//
//  FuelEngine.swift
//  TractHours
//
//  Fuel totals and — the useful bit for machinery — consumption per ENGINE
//  HOUR rather than per distance.
//
//  Consumption is only meaningful *between* fills: you know the machine burned
//  the fuel you put in at fill 1 over the hours it took to reach fill 2. With a
//  single fill there is no span to divide by, so the rate is nil rather than a
//  number dressed up from total logged hours.
//

import Foundation

struct FuelStats {
    var totalVolume: Double
    var totalCost: Double
    /// Volume per engine hour between the first and last fill. Nil until there
    /// are two fills at different meter readings.
    var consumptionPerHour: Double?
    /// Fuel spend per engine hour over the same span. Nil under the same rule.
    var costPerHour: Double?
    var fillCount: Int
    var lastFillDate: Date?
    /// Engine hours covered by the consumption figure, when there is one.
    var spanHours: Double?
}

enum FuelEngine {

    static func stats(for machine: Machine) -> FuelStats {
        let entries = machine.fuelEntries.sorted { $0.atHours < $1.atHours }
        let totalVolume = entries.reduce(0) { $0 + $1.amount }
        let totalCost = entries.reduce(0) { $0 + $1.cost }

        // Hours between the first and last fill.
        var span: Double? = nil
        if let first = entries.first?.atHours, let last = entries.last?.atHours, last > first {
            span = last - first
        }

        // Fuel burned across that span is everything added *after* the first
        // fill — the first fill is the starting point, not consumption.
        var perHour: Double? = nil
        var costHour: Double? = nil
        if let span = span, span > 0, entries.count >= 2 {
            let burned = entries.dropFirst().reduce(0) { $0 + $1.amount }
            let spent = entries.dropFirst().reduce(0) { $0 + $1.cost }
            perHour = burned / span
            costHour = spent / span
        }

        return FuelStats(
            totalVolume: totalVolume,
            totalCost: totalCost,
            consumptionPerHour: perHour,
            costPerHour: costHour,
            fillCount: entries.count,
            lastFillDate: machine.fuelEntries.map { $0.date }.max(),
            spanHours: span
        )
    }

    /// Why there is no consumption figure yet, for the UI to show verbatim.
    static func unavailableReason(for machine: Machine) -> String? {
        let stats = stats(for: machine)
        if stats.consumptionPerHour != nil { return nil }
        switch stats.fillCount {
        case 0: return "Log a fill to start tracking fuel."
        case 1: return "Add a second fill to calculate consumption."
        default: return "Two fills share the same meter reading — log a fill at a later hour reading."
        }
    }
}
