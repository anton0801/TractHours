//
//  ReadinessEngine.swift
//  TractHours
//
//  Overall machine "health %" combining service standing, daily-check
//  completion, implement greasing, and open breakdowns into one number.
//

import Foundation

struct ReadinessResult {
    var healthPercent: Int          // 0..100
    var serviceHealth: Int
    var checksToday: Bool
    var checkRatio: Double
    var openBreakdowns: Int
    var greasingDue: Int
    var advice: [String]
}

enum ReadinessEngine {

    static func evaluate(_ machine: Machine) -> ReadinessResult {
        let service = ServiceDueEngine.summary(for: machine)
        let current = HourMeterEngine.currentHours(machine)

        // Latest daily check (today?).
        let cal = Calendar.current
        let latest = machine.dailyChecks.max { $0.date < $1.date }
        let checkedToday = latest.map { cal.isDateInToday($0.date) } ?? false
        let checkRatio = latest?.ratio ?? 0

        // Implements overdue for greasing.
        let greaseDue = machine.implements.filter {
            current - $0.lastGreasedHrs >= $0.greaseIntervalHrs && $0.greaseIntervalHrs > 0
        }.count

        let openBreak = machine.downtime.filter { !$0.resolved }.count

        // Weighted blend.
        var score = Double(service.healthPercent) * 0.5
        score += checkRatio * 100 * 0.25
        score += (greaseDue == 0 ? 100 : max(0, 100 - Double(greaseDue) * 25)) * 0.15
        score += (openBreak == 0 ? 100 : max(0, 100 - Double(openBreak) * 40)) * 0.10
        let health = Int(score.rounded())

        var advice: [String] = []
        if service.overdueCount > 0 { advice.append("\(service.overdueCount) service item(s) overdue by hours — do these first.") }
        else if service.soonCount > 0 { advice.append("\(service.soonCount) service item(s) due soon.") }
        if !checkedToday { advice.append("No pre-start check logged today.") }
        if greaseDue > 0 { advice.append("\(greaseDue) implement(s) due for greasing.") }
        if openBreak > 0 { advice.append("\(openBreak) open breakdown(s) recorded.") }
        if advice.isEmpty { advice.append("Machine is serviced and shift-ready.") }

        return ReadinessResult(
            healthPercent: health,
            serviceHealth: service.healthPercent,
            checksToday: checkedToday,
            checkRatio: checkRatio,
            openBreakdowns: openBreak,
            greasingDue: greaseDue,
            advice: advice
        )
    }
}
