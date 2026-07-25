//
//  RemindersView.swift
//  TractHours
//
//  Screen 16. Local reminders via UNUserNotificationCenter: service due by
//  hours, greasing, pre-start inspection, and log-hours nudges.
//

import SwiftUI

struct RemindersView: View {
    @EnvironmentObject var store: MachineStore
    @EnvironmentObject var app: AppState
    let machineID: UUID

    @State private var kind: ReminderKind = .serviceDue
    @State private var when = Date().addingTimeInterval(3600)
    @State private var repeatRule: RepeatRule = .weekly
    @State private var note = ""
    @State private var toast = ToastState()
    @State private var showAuthNote = false

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }
    private var machineReminders: [ReminderItem] { store.reminders.filter { $0.machineID == machineID } }

    var body: some View {
        DetailScaffold("Reminders", subtitle: machine.displayTitle, accent: Theme.serviceDue) {
            if !app.notificationsEnabled {
                THCard() {
                    HStack(spacing: 10) {
                        Image(systemName: "bell.slash.fill").foregroundColor(Theme.serviceDue)
                        Text("Notifications are off in Settings. Reminders won't fire until you enable them.")
                            .font(.thCaption()).foregroundColor(Theme.textSecondary)
                    }
                }
            }

            SectionHeader(title: "New reminder", systemImage: "plus.circle.fill", accent: Theme.serviceDue)

            Text("TYPE").font(.thStamp(11, .bold)).thLabelTracking().foregroundColor(Theme.textDisabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: 8) {
                ForEach(ReminderKind.allCases) { k in
                    Button(action: { kind = k }) {
                        HStack(spacing: 12) {
                            Image(systemName: k.icon).font(.thText(15, .bold)).foregroundColor(k.color).frame(width: 26)
                            Text(k.label).font(.thBody()).foregroundColor(Theme.body)
                            Spacer()
                            Image(systemName: kind == k ? "largecircle.fill.circle" : "circle").foregroundColor(kind == k ? k.color : Theme.textDisabled)
                        }
                        .padding(12)
                        .background(Theme.card)
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(kind == k ? k.color : Theme.border, lineWidth: kind == k ? 1.5 : 1))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(THPressStyle())
                }
            }

            HStack {
                Text("When").font(.thText(13, .semibold)).foregroundColor(Theme.textSecondary)
                Spacer()
                DatePicker("", selection: $when, displayedComponents: [.date, .hourAndMinute]).labelsHidden()
            }
            .padding(.vertical, 10).padding(.horizontal, 14)
            .wellSurface(padding: 0)

            Text("REPEAT").font(.thStamp(11, .bold)).thLabelTracking().foregroundColor(Theme.textDisabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 8) {
                ForEach(RepeatRule.allCases) { r in
                    Chip(title: r.label, selected: repeatRule == r) { repeatRule = r }
                }
            }
            LabeledField(label: "Note", text: $note, placeholder: "Optional note", systemImage: "text.alignleft")

            ActionButton(title: "Add Reminder", systemImage: "bell.badge") { add() }
            HStack(spacing: 10) {
                FarmButton(title: "Keep Reminders", systemImage: "tray.and.arrow.down.fill") { add(keep: true) }
                GhostButton(title: "Clear Fields", systemImage: "arrow.counterclockwise", fullWidth: true) {
                    note = ""; toast = ToastState(message: "Fields cleared", icon: "arrow.counterclockwise", color: "#8A9099")
                }
            }

            NavRow(icon: "doc.text.fill", title: "Open Reports",
                   subtitle: "Build a report or PDF", accent: Theme.primary) {
                ReportsExportView(machineID: machineID)
            }

            if !machineReminders.isEmpty {
                SectionHeader(title: "Scheduled", subtitle: "\(machineReminders.count) reminders", systemImage: "bell.fill")
                ForEach(machineReminders) { r in
                    reminderRow(r)
                }
            }
        }
        .toast($toast)
    }

    private func reminderRow(_ r: ReminderItem) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(r.kind.color.opacity(0.16)).frame(width: 40, height: 40)
                Image(systemName: r.kind.icon).font(.thText(15, .bold)).foregroundColor(r.kind.color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(r.kind.label).font(.thBody()).foregroundColor(Theme.body).lineLimit(1)
                Text("\(Formatters.shortDate(r.date)) · \(r.repeatRule.label)").font(.thCaption()).foregroundColor(Theme.textSecondary)
            }
            Spacer()
            Toggle("", isOn: Binding(get: { r.enabled }, set: { _ in store.toggleReminder(r) })).labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: Theme.primary))
            Button(action: { store.deleteReminder(r); toast = ToastState(message: "Reminder removed", icon: "trash", color: "#8A9099") }) {
                Image(systemName: "trash").font(.thText(13, .semibold)).foregroundColor(Theme.serviceDue)
            }
            .buttonStyle(THPressStyle())
        }
        .panelSurface(padding: 12)
    }

    private func add(keep: Bool = false) {
        var r = ReminderItem(kind: kind, machineID: machineID, machineTitle: machine.displayTitle, date: when, repeatRule: repeatRule, enabled: true, note: note)
        r.machineTitle = machine.displayTitle
        // Creating a reminder is the first and only moment this app asks for
        // notification permission — the store raises the prompt from here.
        store.addReminder(r) { granted in
            toast = granted
                ? ToastState(message: "Reminder scheduled", icon: "bell.badge.fill", color: "#4FB477")
                : ToastState(message: "Saved — allow notifications in iOS Settings to be reminded",
                             icon: "bell.slash.fill", color: "#E0AE33")
        }
        if !keep { note = "" }
    }
}
