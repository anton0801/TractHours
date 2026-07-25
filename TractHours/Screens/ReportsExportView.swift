//
//  ReportsExportView.swift
//  TractHours
//
//  Screen 18. Build a clean local report of hours, service-by-hours, implements,
//  fuel, downtime and cost per hour, and export it as a PDF.
//

import SwiftUI

struct ReportsExportView: View {
    @EnvironmentObject var store: MachineStore
    @EnvironmentObject var app: AppState
    @Environment(\.presentationMode) private var presentationMode
    let machineID: UUID

    enum Period: String, CaseIterable, Identifiable {
        case all, season, month
        var id: String { rawValue }
        var label: String {
            switch self {
            case .all: return "All time"
            case .season: return "This season"
            case .month: return "This month"
            }
        }
    }

    @State private var period: Period = .all
    @State private var options = ReportOptions()
    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var toast = ToastState()

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }

    var body: some View {
        let service = ServiceDueEngine.summary(for: machine)
        let cost = CostPerHourEngine.breakdown(for: machine)
        return DetailScaffold("Reports & Export", subtitle: machine.displayTitle) {
            // Preview
            THCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "doc.text.fill").foregroundColor(Theme.primary)
                        Text("Report preview").font(.thHeadline()).foregroundColor(Theme.title)
                        Spacer()
                        Text(period.label).font(.thCaption()).foregroundColor(Theme.textSecondary)
                    }
                    Divider().background(Theme.border)
                    previewLine("Current hours", Formatters.hoursUnit(machine.currentHours))
                    previewLine("Service health", "\(service.healthPercent)% · \(service.overdueCount) overdue")
                    previewLine("Implements", "\(machine.implements.count)")
                    previewLine("Fuel logged", "\(Formatters.trim(machine.fuelEntries.reduce(0){$0+$1.amount})) \(machine.fuelUnit.short)")
                    previewLine("Cost / hour", Formatters.money(cost.costPerHour, symbol: app.currency))
                }
            }

            Text("PERIOD").font(.thStamp(11, .bold)).thLabelTracking().foregroundColor(Theme.textDisabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 8) {
                ForEach(Period.allCases) { p in
                    Chip(title: p.label, selected: period == p) { period = p }
                }
            }

            SectionHeader(title: "Include sections", systemImage: "checklist")
            sectionToggle("Engine hours", $options.includeHours)
            sectionToggle("Service by hours", $options.includeService)
            sectionToggle("Implements", $options.includeImplements)
            sectionToggle("Fuel", $options.includeFuel)
            sectionToggle("Downtime & repairs", $options.includeDowntime)
            sectionToggle("Cost per hour", $options.includeCost)
            sectionToggle("Sign-off", $options.includeSignoff)

            ActionButton(title: "Generate Report", systemImage: "doc.badge.gearshape") { generate() }
            HStack(spacing: 10) {
                FarmButton(title: "Export PDF", systemImage: "square.and.arrow.up") { generate() }
                GhostButton(title: "Share Locally", systemImage: "person.2.fill", fullWidth: true) { generate() }
            }
            GhostButton(title: "Back to Machines", systemImage: "chevron.left", fullWidth: true) {
                presentationMode.wrappedValue.dismiss()
            }
        }
        .toast($toast)
        .sheet(isPresented: $showShare) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
    }

    private func previewLine(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).font(.thBody()).foregroundColor(Theme.textSecondary)
            Spacer()
            Text(v).font(.thText(15, .bold)).foregroundColor(Theme.title)
        }
    }

    private func sectionToggle(_ title: String, _ binding: Binding<Bool>) -> some View {
        HStack {
            Toggle(isOn: binding) { Text(title).font(.thBody()).foregroundColor(Theme.body) }
                .toggleStyle(SwitchToggleStyle(tint: Theme.primary))
        }
        .padding(.vertical, 10).padding(.horizontal, 14)
        .panelSurface(padding: 0)
    }

    private func generate() {
        options.currency = app.currency
        options.period = period.label
        if let url = PDFGenerator.machineReport(machine, options: options) {
            shareURL = url; showShare = true
            toast = ToastState(message: "Report ready", icon: "doc.fill", color: "#E89B2A")
        } else {
            toast = ToastState(message: "Could not build report", icon: "exclamationmark.triangle.fill", color: "#D9483F")
        }
    }
}
