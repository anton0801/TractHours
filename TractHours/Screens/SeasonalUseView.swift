//
//  SeasonalUseView.swift
//  TractHours
//
//  Screen 10. Plan the busy season and winter storage / lay-up for the machine.
//

import SwiftUI

struct SeasonalUseView: View {
    @EnvironmentObject var store: MachineStore
    let machineID: UUID

    @State private var toast = ToastState()

    var body: some View {
        let bind = store.binding(for: machineID)
        let machine = store.machines.first(where: { $0.id == machineID }) ?? Machine()
        return DetailScaffold("Seasonal Use", subtitle: machine.displayTitle, accent: Theme.secondary) {
            THCard {
                HStack(spacing: 10) {
                    Image(systemName: "leaf.fill").foregroundColor(Theme.farm)
                    Text("Plan peak-season work and lay the machine up correctly over winter.")
                        .font(.thCaption()).foregroundColor(Theme.textSecondary)
                }
            }

            LabeledField(label: "Busy Season", text: bind.seasonal.busySeason, placeholder: "e.g. Apr–Sep (silage & baling)", systemImage: "sun.max.fill")

            HStack {
                Toggle(isOn: bind.seasonal.winterStorage) {
                    HStack(spacing: 8) {
                        Image(systemName: "snowflake").foregroundColor(Theme.primary)
                        Text("Winter storage / lay-up").font(.thBody()).foregroundColor(Theme.body)
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: Theme.primary))
            }
            .panelSurface(padding: 14)

            LabeledField(label: "Prep", text: bind.seasonal.prep, placeholder: "Battery trickle, tank full, block heater", systemImage: "checklist")
            NoteField(label: "Notes", text: bind.seasonal.notes)

            // Storage checklist helper
            if machine.seasonal.winterStorage {
                THCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Winter lay-up checklist", systemImage: "snowflake", accent: Theme.primary)
                        checklistLine("Top up fuel tank to prevent condensation")
                        checklistLine("Battery on trickle or disconnected")
                        checklistLine("Grease all points and exposed rams")
                        checklistLine("Tyres inflated; chock or jack to relieve")
                        checklistLine("Store under cover, away from vermin")
                    }
                }
            }

            ActionButton(title: "Set Seasonal", systemImage: "checkmark") {
                toast = ToastState(message: "Seasonal plan saved", icon: "checkmark.circle.fill", color: "#4FB477")
            }
            HStack(spacing: 10) {
                FarmButton(title: "Keep Seasonal", systemImage: "tray.and.arrow.down.fill") {
                    toast = ToastState(message: "Kept", icon: "checkmark.circle.fill", color: "#4FB477")
                }
                GhostButton(title: "Clear Fields", systemImage: "arrow.counterclockwise", fullWidth: true) {
                    if let mi = store.machines.firstIndex(where: { $0.id == machineID }) {
                        store.machines[mi].seasonal = Seasonal()
                    }
                    toast = ToastState(message: "Fields cleared", icon: "arrow.counterclockwise", color: "#8A9099")
                }
            }

            NavRow(icon: "square.grid.2x2.fill", title: "Open Multi-machine Fleet",
                   subtitle: "Compare hours across the park", accent: Theme.primary) {
                FleetView()
            }
        }
        .toast($toast)
    }

    private func checklistLine(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle").font(.thText(13)).foregroundColor(Theme.farm)
            Text(text).font(.thCaption()).foregroundColor(Theme.body)
            Spacer()
        }
    }
}
