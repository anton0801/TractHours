//
//  CSVExporter.swift
//  TractHours
//
//  Builds CSV files from machine records and writes them to a temp URL for
//  the share sheet. Everything stays local.
//

import Foundation

enum CSVExporter {

    private static func escape(_ field: String) -> String {
        if field.contains(",") || field.contains("\"") || field.contains("\n") {
            return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return field
    }

    private static func row(_ cols: [String]) -> String {
        cols.map { escape($0) }.joined(separator: ",")
    }

    /// One CSV covering hours, service, fuel and downtime for a machine.
    static func machineCSV(_ machine: Machine, currency: String) -> String {
        var lines: [String] = []
        lines.append("Tract Hours export — \(machine.displayTitle)")
        lines.append("Current hours,\(Formatters.trim(machine.currentHours))")
        lines.append("")

        lines.append("SHIFT HOURS")
        lines.append(row(["Date", "Hours", "Task"]))
        for s in machine.shifts.sorted(by: { $0.date > $1.date }) {
            lines.append(row([Formatters.shortDate(s.date), Formatters.trim(s.hours), s.task]))
        }
        lines.append("")

        lines.append("SERVICE BY HOURS")
        lines.append(row(["Item", "Interval (h)", "Last done (h)", "Next due (h)"]))
        let summary = ServiceDueEngine.summary(for: machine)
        for r in summary.results {
            lines.append(row([r.name, Formatters.trim(r.intervalHrs), Formatters.trim(r.lastDoneHrs), Formatters.trim(r.nextDueHrs)]))
        }
        lines.append("")

        lines.append("SERVICE LOG")
        lines.append(row(["Date", "Item", "At hours", "Parts", "Cost"]))
        for r in machine.serviceRecords.sorted(by: { $0.date > $1.date }) {
            lines.append(row([Formatters.shortDate(r.date), r.itemName, Formatters.trim(r.atHours), r.parts, "\(currency)\(Formatters.trim(r.cost))"]))
        }
        lines.append("")

        lines.append("FUEL")
        lines.append(row(["Date", "Amount", "Price/unit", "At hours"]))
        for f in machine.fuelEntries.sorted(by: { $0.date > $1.date }) {
            lines.append(row([Formatters.shortDate(f.date), Formatters.trim(f.amount), "\(currency)\(Formatters.trim(f.pricePerUnit))", Formatters.trim(f.atHours)]))
        }
        lines.append("")

        lines.append("DOWNTIME & REPAIRS")
        lines.append(row(["Date", "Breakdown", "Downtime (h)", "Repair cost"]))
        for d in machine.downtime.sorted(by: { $0.date > $1.date }) {
            lines.append(row([Formatters.shortDate(d.date), d.breakdown, Formatters.trim(d.downtimeHrs), "\(currency)\(Formatters.trim(d.repairCost))"]))
        }

        return lines.joined(separator: "\n")
    }

    static func write(_ csv: String, name: String) -> URL? {
        let safe = name.replacingOccurrences(of: " ", with: "_")
            .components(separatedBy: CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "_-")).inverted).joined()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(safe.isEmpty ? "TractHours" : safe).csv")
        do {
            try csv.data(using: .utf8)?.write(to: url)
            return url
        } catch {
            return nil
        }
    }
}
