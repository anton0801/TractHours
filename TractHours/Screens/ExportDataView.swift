//
//  ExportDataView.swift
//  TractHours
//
//  Screen 13. Export a machine's hours/service/fuel/downtime as CSV or PDF to
//  a local file for archiving or sharing. Everything stays on device.
//

import SwiftUI

struct ExportDataView: View {
    @EnvironmentObject var store: MachineStore
    @EnvironmentObject var app: AppState
    let machineID: UUID

    @State private var options = ReportOptions()
    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var toast = ToastState()

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }

    var body: some View {
        DetailScaffold("Export & Data", subtitle: machine.displayTitle, accent: Theme.secondary) {
            SectionHeader(title: "Sections", subtitle: "Choose what to include", systemImage: "checklist")
            sectionToggle("Engine hours", $options.includeHours)
            sectionToggle("Service by hours", $options.includeService)
            sectionToggle("Implements", $options.includeImplements)
            sectionToggle("Fuel", $options.includeFuel)
            sectionToggle("Downtime & repairs", $options.includeDowntime)
            sectionToggle("Cost per hour", $options.includeCost)
            sectionToggle("Sign-off", $options.includeSignoff)

            ActionButton(title: "Build Export (PDF)", systemImage: "doc.badge.gearshape") { buildPDF() }
            HStack(spacing: 10) {
                FarmButton(title: "Export CSV", systemImage: "tablecells") { buildCSV() }
                PrimaryPDFButton(title: "Export PDF") { buildPDF() }
            }

            NavRow(icon: "person.text.rectangle.fill", title: "Open Machine Detail",
                   subtitle: "Full machine passport", accent: Theme.primary) {
                MachineDetailView(machineID: machineID)
            }
        }
        .toast($toast)
        .sheet(isPresented: $showShare) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
    }

    private func sectionToggle(_ title: String, _ binding: Binding<Bool>) -> some View {
        HStack {
            Toggle(isOn: binding) {
                Text(title).font(.thBody()).foregroundColor(Theme.body)
            }
            .toggleStyle(SwitchToggleStyle(tint: Theme.primary))
        }
        .padding(.vertical, 10).padding(.horizontal, 14)
        .panelSurface(padding: 0)
    }

    private func buildPDF() {
        options.currency = app.currency
        if let url = PDFGenerator.machineReport(machine, options: options) {
            shareURL = url; showShare = true
            toast = ToastState(message: "PDF ready", icon: "doc.fill", color: "#E89B2A")
        } else {
            toast = ToastState(message: "Could not build PDF", icon: "exclamationmark.triangle.fill", color: "#D9483F")
        }
    }

    private func buildCSV() {
        let csv = CSVExporter.machineCSV(machine, currency: app.currency)
        if let url = CSVExporter.write(csv, name: machine.displayTitle) {
            shareURL = url; showShare = true
            toast = ToastState(message: "CSV ready", icon: "tablecells", color: "#6FA84A")
        } else {
            toast = ToastState(message: "Could not build CSV", icon: "exclamationmark.triangle.fill", color: "#D9483F")
        }
    }
}

/// Amber-outlined PDF export button (kept distinct from the green CSV button).
private struct PrimaryPDFButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            HStack(spacing: 8) {
                Image(systemName: "doc.fill").font(.thText(15, .semibold))
                Text(title).font(.thText(16, .bold))
            }
            .foregroundColor(Theme.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.primary.opacity(0.14))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.primary, lineWidth: 1.5))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(THPressStyle())
    }
}
