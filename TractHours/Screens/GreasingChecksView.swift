//
//  GreasingChecksView.swift
//  TractHours
//
//  Screen 09. Daily grease + pre-start inspection (oil, coolant, tyres,
//  hydraulics). Saving logs a dated check that feeds machine readiness.
//

import SwiftUI

struct GreasingChecksView: View {
    @EnvironmentObject var store: MachineStore
    let machineID: UUID

    @State private var grease = false
    @State private var oil = false
    @State private var coolant = false
    @State private var tyres = false
    @State private var hydraulics = false
    @State private var notes = ""
    @State private var toast = ToastState()

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }
    private var doneCount: Int { [grease, oil, coolant, tyres, hydraulics].filter { $0 }.count }

    var body: some View {
        DetailScaffold("Greasing & Checks", subtitle: machine.displayTitle, accent: Theme.farm) {
            // Readiness ring
            THCard {
                HStack(spacing: 16) {
                    ZStack {
                        Circle().stroke(Theme.panel, lineWidth: 10).frame(width: 82, height: 82)
                        Circle().trim(from: 0, to: CGFloat(Double(doneCount) / 5.0))
                            .stroke(doneCount == 5 ? Theme.done : Theme.farm, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .frame(width: 82, height: 82).rotationEffect(.degrees(-90))
                        Text("\(doneCount)/5").font(.thText(20, .heavy)).foregroundColor(Theme.title)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Pre-start readiness").font(.thHeadline()).foregroundColor(Theme.title)
                        Text(doneCount == 5 ? "Ready for the shift." : "Complete the checks before starting.")
                            .font(.thCaption()).foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                }
            }

            SectionHeader(title: "Today's checks", systemImage: "checklist", accent: Theme.farm)
            checkToggle("Grease Points", "drop.triangle.fill", $grease)
            checkToggle("Engine Oil", "oilcan.fill", $oil)
            checkToggle("Coolant", "thermometer.snowflake", $coolant)
            checkToggle("Tyres", "circle.circle.fill", $tyres)
            checkToggle("Hydraulics", "pipe.and.drop.fill", $hydraulics)
            NoteField(label: "Notes", text: $notes)

            ActionButton(title: "Set Checks", systemImage: "checkmark") { save() }
            HStack(spacing: 10) {
                FarmButton(title: "Keep Checks", systemImage: "tray.and.arrow.down.fill") { save(keep: true) }
                GhostButton(title: "Clear Fields", systemImage: "arrow.counterclockwise", fullWidth: true) { clear() }
            }

            NavRow(icon: "snowflake", title: "Open Seasonal Use",
                   subtitle: "Busy season and winter storage", accent: Theme.secondary) {
                SeasonalUseView(machineID: machineID)
            }

            SectionHeader(title: "History",
                          subtitle: machine.dailyChecks.isEmpty ? "No checks yet" : "\(machine.dailyChecks.count) checks",
                          systemImage: "clock.arrow.circlepath")
            if machine.dailyChecks.isEmpty {
                EmptyStateCard(icon: "checklist",
                               title: "No pre-start checks",
                               message: "Run the list above before the first start of the day. Each saved check counts towards this machine's readiness score.")
            } else {
                ForEach(machine.dailyChecks.prefix(8)) { check in
                    historyRow(check)
                }
            }
        }
        .toast($toast)
    }

    private func checkToggle(_ title: String, _ icon: String, _ binding: Binding<Bool>) -> some View {
        Button(action: { binding.wrappedValue.toggle(); UISelectionFeedbackGenerator().selectionChanged() }) {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.thText(16, .bold)).foregroundColor(binding.wrappedValue ? Theme.farm : Theme.textDisabled).frame(width: 24)
                Text(title).font(.thBody()).foregroundColor(Theme.body)
                Spacer()
                Image(systemName: binding.wrappedValue ? "checkmark.circle.fill" : "circle")
                    .font(.thText(22)).foregroundColor(binding.wrappedValue ? Theme.farm : Theme.textDisabled)
            }
            .padding(14)
            .background(Theme.card)
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(binding.wrappedValue ? Theme.farm : Theme.border, lineWidth: binding.wrappedValue ? 1.5 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(THPressStyle())
    }

    private func historyRow(_ check: DailyCheck) -> some View {
        HStack(spacing: 12) {
            Image(systemName: check.completedCount == 5 ? "checkmark.seal.fill" : "checklist")
                .font(.thText(15, .bold)).foregroundColor(check.completedCount == 5 ? Theme.done : Theme.statusSoon)
            Text(Formatters.shortDate(check.date)).font(.thBody()).foregroundColor(Theme.body)
            Spacer()
            Text("\(check.completedCount)/5").font(.thText(14, .heavy)).foregroundColor(Theme.farm)
        }
        .panelSurface(padding: 12)
    }

    private func save(keep: Bool = false) {
        let check = DailyCheck(date: Date(), greaseDone: grease, oilOK: oil, coolantOK: coolant, tyresOK: tyres, hydraulicsOK: hydraulics, notes: notes)
        store.addDailyCheck(check, to: machineID)
        // greasing also updates implements greased time
        if grease, let mi = store.machines.firstIndex(where: { $0.id == machineID }) {
            let hrs = machine.currentHours
            for i in store.machines[mi].implements.indices { store.machines[mi].implements[i].lastGreasedHrs = hrs }
        }
        toast = ToastState(message: "Checks saved (\(doneCount)/5)", icon: "checkmark.circle.fill", color: "#4FB477")
        if !keep { clear(silent: true) }
    }

    private func clear(silent: Bool = false) {
        grease = false; oil = false; coolant = false; tyres = false; hydraulics = false; notes = ""
        if !silent { toast = ToastState(message: "Fields cleared", icon: "arrow.counterclockwise", color: "#8A9099") }
    }
}
