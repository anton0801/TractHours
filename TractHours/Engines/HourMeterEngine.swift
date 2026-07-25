//
//  HourMeterEngine.swift
//  TractHours
//
//  Pure engine-hour maths: running total, recent load, and usage rate used to
//  project future service dates. No UI, no side effects.
//

import Foundation

struct HourMeterStats {
    var currentHours: Double
    var loggedHours: Double         // sum of shift logs (excludes base meter)
    var baseHours: Double           // meter reading when the machine was set up
    var correctionHours: Double     // net of all reconciliations, signed
    var hoursThisWeek: Double
    var avgHoursPerDay: Double      // rolling estimate for projection
    var shiftCount: Int
    var lastShiftDate: Date?

    /// Plain-English composition of the reading, e.g.
    /// "1,180 base + 60.5 logged − 3 corrected".
    var composition: String {
        var text = "\(Formatters.hours(baseHours)) base + \(Formatters.hours(loggedHours)) logged"
        if abs(correctionHours) >= 0.05 {
            let sign = correctionHours > 0 ? "+" : "−"
            text += " \(sign) \(Formatters.hours(abs(correctionHours))) corrected"
        }
        return text
    }
}

enum HourMeterEngine {

    static func currentHours(_ machine: Machine) -> Double {
        machine.currentHours
    }

    static func stats(for machine: Machine) -> HourMeterStats {
        let logged = machine.shifts.reduce(0) { $0 + $1.hours }
        let now = Date()
        let cal = Calendar.current

        // Hours in the last 7 days.
        let weekAgo = cal.date(byAdding: .day, value: -7, to: now) ?? now
        let hoursThisWeek = machine.shifts
            .filter { $0.date >= weekAgo }
            .reduce(0) { $0 + $1.hours }

        // Average hours/day from the logged span. Falls back to the usage
        // profile's assumption when there aren't enough shifts to estimate.
        let avg = averagePerDay(machine)

        let sorted = machine.shifts.sorted { $0.date > $1.date }
        return HourMeterStats(
            currentHours: machine.currentHours,
            loggedHours: logged,
            baseHours: machine.baseHours,
            correctionHours: machine.correctionHours,
            hoursThisWeek: hoursThisWeek,
            avgHoursPerDay: avg,
            shiftCount: machine.shifts.count,
            lastShiftDate: sorted.first?.date
        )
    }

    /// Rolling hours/day used for projecting when service falls due.
    static func averagePerDay(_ machine: Machine) -> Double {
        let cal = Calendar.current
        let now = Date()
        // Use shifts from the last 30 days for a responsive estimate.
        let cutoff = cal.date(byAdding: .day, value: -30, to: now) ?? now
        let recent = machine.shifts.filter { $0.date >= cutoff }
        let recentHours = recent.reduce(0) { $0 + $1.hours }
        if recentHours > 0 {
            return recentHours / 30.0
        }
        // Fall back to all shifts across their span.
        if let earliest = machine.shifts.map({ $0.date }).min(), machine.shifts.count > 1 {
            let days = max(1.0, now.timeIntervalSince(earliest) / 86_400.0)
            let total = machine.shifts.reduce(0) { $0 + $1.hours }
            if total > 0 { return total / days }
        }
        return machine.usageProfile.assumedHoursPerDay
    }

    /// Running total after each shift, oldest → newest (for the Hours Board).
    /// Meter corrections are folded in at the date they were recorded, so a row
    /// always shows what the meter read on that day.
    static func runningTotals(_ machine: Machine) -> [(shift: ShiftLog, total: Double)] {
        let ordered = machine.shifts.sorted { $0.date < $1.date }
        let corrections = machine.corrections.sorted { $0.date < $1.date }
        var running = machine.baseHours
        var nextCorrection = 0
        var out: [(ShiftLog, Double)] = []
        for s in ordered {
            while nextCorrection < corrections.count, corrections[nextCorrection].date <= s.date {
                running += corrections[nextCorrection].delta
                nextCorrection += 1
            }
            running += s.hours
            out.append((s, running))
        }
        return out.reversed() // newest first for display
    }
}
