//
//  SignoffView.swift
//  TractHours
//
//  Screen 17. Sign off the period with a finger signature and stamp — an
//  exportable local record of the machine's review.
//

import SwiftUI

struct SignoffView: View {
    @EnvironmentObject var store: MachineStore
    let machineID: UUID

    @State private var reviewer = ""
    @State private var result = "Passed"
    @State private var comment = ""
    @State private var signature: Data?
    @State private var toast = ToastState()
    @State private var loaded = false

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }
    private let results = ["Passed", "Needs work", "Failed"]

    var body: some View {
        DetailScaffold("Records Sign-off", subtitle: machine.displayTitle, accent: Theme.done) {
            if machine.approval.approved {
                THCard() {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.seal.fill").font(.thText(22)).foregroundColor(Theme.done)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Approved by \(machine.approval.reviewer.isEmpty ? "—" : machine.approval.reviewer)").font(.thHeadline()).foregroundColor(Theme.title)
                            if let d = machine.approval.date {
                                Text("\(machine.approval.result) · \(Formatters.shortDate(d))").font(.thCaption()).foregroundColor(Theme.textSecondary)
                            }
                        }
                        Spacer()
                    }
                }
            }

            SectionHeader(title: "Period summary", systemImage: "doc.plaintext.fill", accent: Theme.done)
            THCard {
                VStack(spacing: 10) {
                    summaryLine("Current hours", Formatters.hoursUnit(machine.currentHours))
                    summaryLine("Shifts logged", "\(machine.shifts.count)")
                    summaryLine("Overdue service", "\(ServiceDueEngine.summary(for: machine).overdueCount)")
                    summaryLine("Open breakdowns", "\(machine.downtime.filter { !$0.resolved }.count)")
                }
            }

            LabeledField(label: "Reviewer", text: $reviewer, placeholder: "Your name", systemImage: "person.fill")

            Text("RESULT").font(.thStamp(11, .bold)).thLabelTracking().foregroundColor(Theme.textDisabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 8) {
                ForEach(results, id: \.self) { r in
                    Chip(title: r, selected: result == r, color: r == "Failed" ? Theme.serviceDue : (r == "Needs work" ? Theme.statusSoon : Theme.done)) {
                        result = r
                    }
                }
            }

            NoteField(label: "Comment", text: $comment)

            SectionHeader(title: "Signature", systemImage: "signature", accent: Theme.done)
            SignaturePad(signature: $signature)

            ActionButton(title: "Approve Period", systemImage: "checkmark.seal.fill") { approve() }
            HStack(spacing: 10) {
                FarmButton(title: "Keep Record", systemImage: "tray.and.arrow.down.fill") { save(approved: false) }
                GhostButton(title: "Clear Fields", systemImage: "arrow.counterclockwise", fullWidth: true) { clear() }
            }

            NavRow(icon: "doc.text.fill", title: "Open Reports",
                   subtitle: "Include this sign-off in the PDF", accent: Theme.primary) {
                ReportsExportView(machineID: machineID)
            }
        }
        .toast($toast)
        .onAppear(perform: load)
    }

    private func summaryLine(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).font(.thBody()).foregroundColor(Theme.textSecondary)
            Spacer()
            Text(v).font(.thText(15, .bold)).foregroundColor(Theme.title)
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        let a = machine.approval
        reviewer = a.reviewer
        if !a.result.isEmpty { result = a.result }
        comment = a.comment
        signature = a.signature
    }

    private func approve() {
        guard !reviewer.trimmingCharacters(in: .whitespaces).isEmpty else {
            toast = ToastState(message: "Enter the reviewer name", icon: "exclamationmark.triangle.fill", color: "#D9483F")
            return
        }
        save(approved: true)
        toast = ToastState(message: "Period approved", icon: "checkmark.seal.fill", color: "#4FB477")
    }

    private func save(approved: Bool) {
        guard let mi = store.machines.firstIndex(where: { $0.id == machineID }) else { return }
        var a = Approval()
        a.reviewer = reviewer
        a.result = result
        a.comment = comment
        a.signature = signature
        a.date = approved ? Date() : store.machines[mi].approval.date
        store.machines[mi].approval = a
        if !approved { toast = ToastState(message: "Record kept", icon: "checkmark.circle.fill", color: "#4FB477") }
    }

    private func clear() {
        reviewer = ""; result = "Passed"; comment = ""; signature = nil
        toast = ToastState(message: "Fields cleared", icon: "arrow.counterclockwise", color: "#8A9099")
    }
}
