//
//  MeterCorrectionView.swift
//  TractHours
//
//  Reconciles the app's running total against the physical hour meter.
//
//  Shifts get forgotten and machines run while nobody logs them, so the app's
//  figure drifts below what the dial on the dash actually reads. The user types
//  the real reading; the app stores the signed difference as a dated record and
//  folds it into every hours figure from then on. Nothing in the shift history
//  or the service log is rewritten — that is the whole point of doing it this
//  way instead of editing the base reading.
//

import SwiftUI

struct MeterCorrectionView: View {
    @EnvironmentObject var store: MachineStore
    let machineID: UUID

    @State private var observed: Double = 0
    @State private var reason: String = ""
    @State private var toast = ToastState()
    @State private var primed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }
    private var delta: Double { observed - machine.currentHours }
    private var hasDelta: Bool { abs(delta) >= 0.05 }

    var body: some View {
        DetailScaffold("Correct Meter", subtitle: machine.displayTitle, accent: Theme.secondary) {

            // What the app currently believes, and how it got there.
            THCard(ticks: true) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("APP READING")
                        .font(.thStamp(11, .bold)).thLabelTracking()
                        .foregroundColor(Theme.textSecondary)
                    Text(Formatters.hoursUnit(machine.currentHours))
                        .font(.thMeter()).foregroundColor(Theme.primary)
                        .lineLimit(1).minimumScaleFactor(0.5)
                    Text(HourMeterEngine.stats(for: machine).composition)
                        .font(.thCaption()).foregroundColor(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            SectionHeader(title: "What does the meter show?",
                          subtitle: "Read the dial on the machine",
                          systemImage: "eye.fill", accent: Theme.secondary)

            NumberField(label: "Meter reading now", value: $observed, unit: "h",
                        systemImage: "gauge.with.needle", accent: Theme.secondary)

            // Live difference readout — this is the number being recorded.
            ReadoutWell(label: "Adjustment to record",
                        accent: hasDelta ? (delta > 0 ? Theme.primary : Theme.serviceDue) : Theme.textDisabled) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(hasDelta ? "\(delta > 0 ? "+" : "−")\(Formatters.hours(abs(delta)))" : "0")
                        .font(.thFigure(28, .heavy))
                        .foregroundColor(hasDelta ? (delta > 0 ? Theme.primary : Theme.serviceDue) : Theme.textDisabled)
                    Text("h").font(.thStamp(13, .semibold)).foregroundColor(Theme.textSecondary)
                    Spacer()
                    if hasDelta {
                        StatusPill(text: delta > 0 ? "under-logged" : "over-logged",
                                   color: delta > 0 ? Theme.primary : Theme.serviceDue)
                    }
                }
            }
            .animation(Motion.spring(reduceMotion: reduceMotion), value: hasDelta)

            LabeledField(label: "Reason", text: $reason,
                         placeholder: "e.g. contractor ran it at weekend", systemImage: "text.alignleft")

            ActionButton(title: "Record Correction", systemImage: "checkmark.gobackward") { apply() }

            Text("Your shift history and service log stay exactly as they are. The correction is applied on top, so the app matches the machine from now on.")
                .font(.thCaption()).foregroundColor(Theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)

            // History
            SectionHeader(title: "Past corrections",
                          subtitle: machine.corrections.isEmpty ? "None recorded" : "\(machine.corrections.count) recorded",
                          systemImage: "clock.arrow.circlepath", accent: Theme.secondary)

            if machine.corrections.isEmpty {
                EmptyStateCard(icon: "gauge.with.needle",
                               title: "Meter matches",
                               message: "No corrections have been needed. Record one whenever the dial and the app disagree.")
            } else {
                ForEach(Array(machine.corrections.enumerated()), id: \.element.id) { idx, c in
                    correctionRow(c).staggered(idx)
                }
            }
        }
        .toast($toast)
        .onAppear {
            // Pre-fill with the app's own figure so the user edits from it.
            if !primed { observed = machine.currentHours; primed = true }
        }
    }

    private func correctionRow(_ c: MeterCorrection) -> some View {
        let up = c.delta >= 0
        return HStack(spacing: 12) {
            ZStack {
                Instrument.tagShape().fill((up ? Theme.primary : Theme.serviceDue).opacity(0.14))
                    .frame(width: 40, height: 40)
                Image(systemName: up ? "arrow.up.right" : "arrow.down.right")
                    .font(.thText(15, .bold))
                    .foregroundColor(up ? Theme.primary : Theme.serviceDue)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Meter read \(Formatters.hours(c.observedHours)) h")
                    .font(.thText(15, .medium)).foregroundColor(Theme.body).lineLimit(1)
                Text(c.reason.isEmpty ? Formatters.shortDate(c.date)
                                      : "\(Formatters.shortDate(c.date)) · \(c.reason)")
                    .font(.thCaption()).foregroundColor(Theme.textSecondary).lineLimit(2)
            }
            Spacer()
            Text("\(up ? "+" : "−")\(Formatters.hours(abs(c.delta)))")
                .font(.thFigure(15, .heavy))
                .foregroundColor(up ? Theme.primary : Theme.serviceDue)
            Button {
                store.removeCorrection(c, from: machineID)
                toast = ToastState(message: "Correction removed", icon: "trash", color: "#8A9099")
            } label: {
                Image(systemName: "trash").font(.thText(13, .semibold)).foregroundColor(Theme.serviceDue)
            }
            .buttonStyle(THPressStyle())
        }
        .panelSurface(padding: 12)
    }

    private func apply() {
        guard observed > 0 else {
            toast = ToastState(message: "Enter the meter reading", icon: "exclamationmark.triangle.fill", color: "#D9483F")
            return
        }
        guard hasDelta else {
            toast = ToastState(message: "Already matches the meter", icon: "checkmark.circle.fill", color: "#4FB477")
            return
        }
        let applied = store.correctMeter(to: observed, reason: reason.trimmingCharacters(in: .whitespaces),
                                         for: machineID)
        reason = ""
        toast = ToastState(message: "Meter corrected by \(applied > 0 ? "+" : "−")\(Formatters.hours(abs(applied))) h",
                           icon: "checkmark.gobackward", color: "#E89B2A")
    }
}
