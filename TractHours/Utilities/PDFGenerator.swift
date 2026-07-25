//
//  PDFGenerator.swift
//  TractHours
//
//  Renders a clean A4 machine report to PDF using UIGraphicsPDFRenderer.
//  Sections: hours, service-by-hours (+ overdue), implements, fuel/hr,
//  downtime, cost/hr, and sign-off. Returns a temp file URL for sharing.
//

import UIKit

struct ReportOptions {
    var includeHours = true
    var includeService = true
    var includeImplements = true
    var includeFuel = true
    var includeDowntime = true
    var includeCost = true
    var includeSignoff = true
    var currency = "£"
    var period = "All time"
}

enum PDFGenerator {

    private static let pageWidth: CGFloat = 595   // A4 @ 72dpi
    private static let pageHeight: CGFloat = 842
    private static let margin: CGFloat = 40

    static func machineReport(_ machine: Machine, options: ReportOptions) -> URL? {
        let format = UIGraphicsPDFRendererFormat()
        let bounds = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds, format: format)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("TractHours_\(safeName(machine.displayTitle)).pdf")

        do {
            try renderer.writePDF(to: url) { ctx in
                var cursor = Cursor(ctx: ctx, page: bounds)
                cursor.begin()
                drawHeader(machine, &cursor, options: options)

                if options.includeHours { drawHours(machine, &cursor) }
                if options.includeService { drawService(machine, &cursor) }
                if options.includeImplements { drawImplements(machine, &cursor) }
                if options.includeFuel { drawFuel(machine, &cursor, currency: options.currency) }
                if options.includeDowntime { drawDowntime(machine, &cursor, currency: options.currency) }
                if options.includeCost { drawCost(machine, &cursor, currency: options.currency) }
                if options.includeSignoff { drawSignoff(machine, &cursor) }

                cursor.footer()
            }
            return url
        } catch {
            return nil
        }
    }

    // MARK: - Cursor helper (pagination + drawing)

    private struct Cursor {
        let ctx: UIGraphicsPDFRendererContext
        let page: CGRect
        var y: CGFloat = 0

        mutating func begin() { y = margin }

        mutating func ensure(_ needed: CGFloat) {
            if y + needed > page.height - margin - 24 {
                footer()
                ctx.beginPage()
                y = margin
            }
        }

        mutating func footer() {
            let text = "Tract Hours — machine hours & service record. Follow the manufacturer's schedule."
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 8, weight: .regular),
                .foregroundColor: UIColor(hex: "#8A9099")
            ]
            text.draw(at: CGPoint(x: margin, y: page.height - margin), withAttributes: attrs)
        }
    }

    // MARK: - Text primitives

    @discardableResult
    private static func text(_ string: String, _ c: inout Cursor, size: CGFloat, weight: UIFont.Weight, color: UIColor, indent: CGFloat = 0, spacingAfter: CGFloat = 4) -> CGFloat {
        c.ensure(size + spacingAfter + 2)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: size, weight: weight),
            .foregroundColor: color
        ]
        let rect = CGRect(x: margin + indent, y: c.y, width: pageWidth - margin * 2 - indent, height: size + 6)
        (string as NSString).draw(in: rect, withAttributes: attrs)
        c.y += size + spacingAfter
        return c.y
    }

    private static func sectionTitle(_ title: String, _ c: inout Cursor, color: UIColor = UIColor(hex: "#D78F22")) {
        c.y += 8
        c.ensure(26)
        text(title.uppercased(), &c, size: 12, weight: .heavy, color: color, spacingAfter: 6)
        let line = UIBezierPath()
        line.move(to: CGPoint(x: margin, y: c.y))
        line.addLine(to: CGPoint(x: pageWidth - margin, y: c.y))
        UIColor(hex: "#C9C2B0").setStroke()
        line.lineWidth = 0.5
        line.stroke()
        c.y += 8
    }

    private static func kv(_ key: String, _ value: String, _ c: inout Cursor) {
        c.ensure(16)
        let keyAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10, weight: .semibold),
            .foregroundColor: UIColor(hex: "#6E6552")
        ]
        let valAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10, weight: .regular),
            .foregroundColor: UIColor(hex: "#241D0F")
        ]
        (key as NSString).draw(at: CGPoint(x: margin, y: c.y), withAttributes: keyAttrs)
        (value as NSString).draw(at: CGPoint(x: margin + 180, y: c.y), withAttributes: valAttrs)
        c.y += 16
    }

    // MARK: - Sections

    private static func drawHeader(_ m: Machine, _ c: inout Cursor, options: ReportOptions) {
        text("TRACT HOURS", &c, size: 22, weight: .heavy, color: UIColor(hex: "#E89B2A"), spacingAfter: 2)
        text(m.displayTitle, &c, size: 15, weight: .bold, color: UIColor(hex: "#241D0F"), spacingAfter: 2)
        text("\(m.type.label) · \(m.fuelType.label) · Period: \(options.period)", &c, size: 10, weight: .regular, color: UIColor(hex: "#6E6552"), spacingAfter: 2)
        text("Generated \(Formatters.shortDate(Date()))", &c, size: 9, weight: .regular, color: UIColor(hex: "#8A9099"), spacingAfter: 6)
    }

    private static func drawHours(_ m: Machine, _ c: inout Cursor) {
        sectionTitle("Engine Hours", &c)
        let stats = HourMeterEngine.stats(for: m)
        kv("Current hours", Formatters.hours(stats.currentHours), &c)
        kv("Logged this app", Formatters.hours(stats.loggedHours), &c)
        kv("Hours last 7 days", Formatters.hours(stats.hoursThisWeek), &c)
        kv("Avg hours / day", Formatters.trim(stats.avgHoursPerDay), &c)
        kv("Shifts recorded", "\(stats.shiftCount)", &c)
    }

    private static func drawService(_ m: Machine, _ c: inout Cursor) {
        sectionTitle("Service by Hours", &c)
        let summary = ServiceDueEngine.summary(for: m)
        kv("Health", "\(summary.healthPercent)%", &c)
        kv("Overdue / due soon", "\(summary.overdueCount) / \(summary.soonCount)", &c)
        c.y += 4
        for r in summary.results {
            let line = "\(r.name): every \(Formatters.trim(r.intervalHrs))h · next \(Formatters.trim(r.nextDueHrs))h · \(r.status.label) (\(Formatters.trim(r.hoursLeft))h)"
            text(line, &c, size: 10, weight: .regular, color: UIColor(hex: "#241D0F"), spacingAfter: 3)
        }
        if summary.results.isEmpty { text("No service items set.", &c, size: 10, weight: .regular, color: UIColor(hex: "#8A9099")) }
    }

    private static func drawImplements(_ m: Machine, _ c: inout Cursor) {
        sectionTitle("Implements & Attachments", &c)
        if m.implements.isEmpty { text("No implements recorded.", &c, size: 10, weight: .regular, color: UIColor(hex: "#8A9099")); return }
        for i in m.implements {
            let pto = i.usesPTO ? "PTO" : "no PTO"
            text("\(i.name) — \(pto) · \(i.maintenance)", &c, size: 10, weight: .regular, color: UIColor(hex: "#241D0F"), spacingAfter: 3)
        }
    }

    private static func drawFuel(_ m: Machine, _ c: inout Cursor, currency: String) {
        sectionTitle("Fuel", &c)
        let f = FuelEngine.stats(for: m)
        kv("Total volume", "\(Formatters.trim(f.totalVolume)) \(m.fuelUnit.short)", &c)
        // Consumption needs two fills to have a span; say so instead of printing
        // a rate the reader would take as measured.
        kv("Consumption / hour",
           f.consumptionPerHour == nil
               ? "needs a second fill"
               : "\(Formatters.trim(f.consumptionPerHour)) \(m.fuelUnit.short)/h", &c)
        kv("Fuel cost", Formatters.money(f.totalCost, symbol: currency), &c)
        kv("Fuel cost / hour",
           f.costPerHour == nil ? "needs a second fill"
                                : Formatters.money(f.costPerHour, symbol: currency), &c)
    }

    private static func drawDowntime(_ m: Machine, _ c: inout Cursor, currency: String) {
        sectionTitle("Downtime & Repairs", &c)
        let d = DowntimeEngine.stats(for: m)
        kv("Breakdowns", "\(d.breakdownCount)", &c)
        kv("Total downtime", "\(Formatters.trim(d.totalDowntimeHrs)) h", &c)
        kv("Repair cost", Formatters.money(d.totalRepairCost, symbol: currency), &c)
        if let mf = d.mostFrequent { kv("Most frequent", mf, &c) }
    }

    private static func drawCost(_ m: Machine, _ c: inout Cursor, currency: String) {
        sectionTitle("Cost per Hour", &c)
        let b = CostPerHourEngine.breakdown(for: m)
        kv("Fuel", Formatters.money(b.fuelCost, symbol: currency), &c)
        kv("Service", Formatters.money(b.serviceCost, symbol: currency), &c)
        kv("Downtime + repairs", Formatters.money(b.downtimeCost + b.repairCost, symbol: currency), &c)
        kv("Total", Formatters.money(b.totalCost, symbol: currency), &c)
        kv("Cost / hour",
           b.costPerHour == nil ? "no hours logged"
                                : Formatters.money(b.costPerHour, symbol: currency), &c)
    }

    private static func drawSignoff(_ m: Machine, _ c: inout Cursor) {
        sectionTitle("Period Sign-off", &c)
        let a = m.approval
        kv("Reviewer", a.reviewer.isEmpty ? "—" : a.reviewer, &c)
        kv("Result", a.result.isEmpty ? "—" : a.result, &c)
        if !a.comment.isEmpty { text(a.comment, &c, size: 10, weight: .regular, color: UIColor(hex: "#241D0F")) }
        if let sig = a.signature, let img = UIImage(data: sig) {
            c.ensure(70)
            img.draw(in: CGRect(x: margin, y: c.y, width: 150, height: 60))
            c.y += 66
        }
        if let date = a.date { kv("Signed", Formatters.shortDate(date), &c) }
    }

    private static func safeName(_ name: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "_-"))
        let cleaned = name.replacingOccurrences(of: " ", with: "_")
            .components(separatedBy: allowed.inverted).joined()
        return cleaned.isEmpty ? "machine" : cleaned
    }
}
