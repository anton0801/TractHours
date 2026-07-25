//
//  ServiceDueEngine.swift
//  TractHours
//
//  The heart of the app: service intervals counted in ENGINE HOURS, not miles.
//  For each service item it computes the next-due hours, hours remaining, a
//  status band, and a projected calendar date from the machine's usage rate.
//

import Foundation

struct ServiceDueResult: Identifiable {
    let id: UUID
    var name: String
    var intervalHrs: Double
    var lastDoneHrs: Double
    var nextDueHrs: Double
    var hoursLeft: Double
    var status: ServiceStatus
    var progress: Double            // 0..1 through the current interval
    var projectedDate: Date?
    var notes: String
}

struct MachineServiceSummary {
    var results: [ServiceDueResult]
    var nearest: ServiceDueResult?  // the most-urgent item
    var overdueCount: Int
    var soonCount: Int
    var healthPercent: Int          // 0..100 across service items
}

enum ServiceDueEngine {

    /// Effective interval, shortened for heavy usage.
    static func effectiveInterval(_ item: ServiceItem, machine: Machine) -> Double {
        max(1, item.intervalHrs * machine.usageProfile.intervalFactor)
    }

    static func evaluate(_ item: ServiceItem, machine: Machine, currentHours: Double, avgPerDay: Double) -> ServiceDueResult {
        let interval = effectiveInterval(item, machine: machine)
        let nextDue = item.lastDoneHrs + interval
        let hoursLeft = nextDue - currentHours

        // Progress through the interval (clamped 0..1).
        let used = currentHours - item.lastDoneHrs
        let progress = min(1.0, max(0.0, used / interval))

        // Status: overdue < 0; soon within tolerance OR last 10% of interval.
        let soonThreshold = max(machine.tolerance, interval * 0.10)
        let status: ServiceStatus
        if hoursLeft < 0 { status = .overdue }
        else if hoursLeft <= soonThreshold { status = .soon }
        else { status = .ok }

        // Projected date from usage rate.
        var projected: Date? = nil
        if avgPerDay > 0.01 {
            let days = hoursLeft / avgPerDay
            projected = Calendar.current.date(byAdding: .day, value: Int(days.rounded()), to: Date())
        }

        return ServiceDueResult(
            id: item.id,
            name: item.name.isEmpty ? "Service item" : item.name,
            intervalHrs: interval,
            lastDoneHrs: item.lastDoneHrs,
            nextDueHrs: nextDue,
            hoursLeft: hoursLeft,
            status: status,
            progress: progress,
            projectedDate: projected,
            notes: item.notes
        )
    }

    static func summary(for machine: Machine) -> MachineServiceSummary {
        let current = HourMeterEngine.currentHours(machine)
        let avg = HourMeterEngine.averagePerDay(machine)
        let results = machine.serviceItems
            .map { evaluate($0, machine: machine, currentHours: current, avgPerDay: avg) }
            .sorted { $0.hoursLeft < $1.hoursLeft }

        let overdue = results.filter { $0.status == .overdue }.count
        let soon = results.filter { $0.status == .soon }.count

        // Health: each item contributes; overdue = 0, soon = partial, ok = full.
        let health: Int
        if results.isEmpty {
            health = 100
        } else {
            let score = results.reduce(0.0) { acc, r in
                switch r.status {
                case .overdue: return acc + 0
                case .soon: return acc + 0.55
                case .ok, .done: return acc + 1
                }
            }
            health = Int((score / Double(results.count) * 100).rounded())
        }

        return MachineServiceSummary(
            results: results,
            nearest: results.first,
            overdueCount: overdue,
            soonCount: soon,
            healthPercent: health
        )
    }

    /// Fleet-wide list of the most urgent items, machine-tagged.
    static func fleetDue(machines: [Machine]) -> [(machine: Machine, result: ServiceDueResult)] {
        var out: [(Machine, ServiceDueResult)] = []
        for m in machines {
            for r in summary(for: m).results {
                out.append((m, r))
            }
        }
        return out.sorted { $0.1.hoursLeft < $1.1.hoursLeft }
    }
}
