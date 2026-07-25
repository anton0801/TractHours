//
//  Formatters.swift
//  TractHours
//
//  Shared number / hour / currency / date formatting helpers.
//

import Foundation

enum Formatters {

    /// Trim trailing zeros: 12.0 -> "12", 12.50 -> "12.5".
    static func trim(_ value: Double) -> String {
        if value == value.rounded() {
            return String(format: "%.0f", value)
        }
        var s = String(format: "%.2f", value)
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return s
    }

    /// Engine hours, one decimal at most: "1,240.5".
    static func hours(_ value: Double) -> String {
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
        nf.maximumFractionDigits = 1
        nf.minimumFractionDigits = 0
        return nf.string(from: NSNumber(value: value)) ?? trim(value)
    }

    static func hoursUnit(_ value: Double) -> String { "\(hours(value)) h" }

    /// Currency amount with a symbol prefix.
    static func money(_ value: Double, symbol: String) -> String {
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
        nf.maximumFractionDigits = 2
        nf.minimumFractionDigits = value == value.rounded() ? 0 : 2
        let num = nf.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
        return "\(symbol)\(num)"
    }

    // MARK: - Unknown values
    //
    // Some engine figures genuinely have no value yet (no second fuel fill, no
    // logged hours). They come back nil, and the UI shows a dash rather than a
    // zero that would read as a real measurement.

    static func trim(_ value: Double?, fallback: String = "—") -> String {
        value.map { trim($0) } ?? fallback
    }

    static func money(_ value: Double?, symbol: String, fallback: String = "—") -> String {
        value.map { money($0, symbol: symbol) } ?? fallback
    }

    static func shortDate(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "d MMM yyyy"
        return df.string(from: date)
    }

    static func dayMonth(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "d MMM"
        return df.string(from: date)
    }

    static func time(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df.string(from: date)
    }

    static func relativeDays(_ date: Date?) -> String {
        guard let date = date else { return "—" }
        let days = Calendar.current.dateComponents([.day], from: Date(), to: date).day ?? 0
        if days == 0 { return "today" }
        if days > 0 { return "in \(days)d" }
        return "\(-days)d ago"
    }
}
