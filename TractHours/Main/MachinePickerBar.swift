//
//  MachinePickerBar.swift
//  TractHours
//
//  Horizontal chips to pick the active machine for the Hours / Service /
//  Implements / Reports tabs. Bound to store.selectedMachineID.
//
//  The bar scrolls sideways, so it deliberately does NOT take the readable
//  column cap the rest of the app uses — capping the width of scrolling content
//  clips the first chip instead of centring it.
//

import SwiftUI

struct MachinePickerBar: View {
    @EnvironmentObject var store: MachineStore

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.machines) { machine in
                    chip(for: machine)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 2)
        }
    }

    private func isSelected(_ machine: Machine) -> Bool {
        if let id = store.selectedMachineID { return id == machine.id }
        return machine.id == store.machines.first?.id
    }

    private func chip(for machine: Machine) -> some View {
        let selected = isSelected(machine)
        let ink: Color = selected ? Theme.onPrimary : Theme.body
        let fill: Color = selected ? Theme.primary : Theme.card
        let edge: Color = selected ? Theme.primary : Theme.border

        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            store.selectedMachineID = machine.id
        } label: {
            HStack(spacing: 6) {
                Image(systemName: machine.type.icon).font(.thText(12, .bold))
                // One line: a long name is reached by scrolling the bar, not by
                // growing taller than the row that contains it.
                Text(machine.displayTitle)
                    .font(.thText(13, .semibold))
                    .lineLimit(1)
                    .fixedSize()
            }
            .foregroundColor(ink)
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(fill)
            .clipShape(Instrument.tagShape())
            .overlay(Instrument.tagShape().stroke(edge, lineWidth: 1))
        }
        .buttonStyle(THPressStyle())
        .accessibilityLabel(machine.displayTitle)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

/// Shown when a tab needs a machine but none exists yet.
struct NoMachinePrompt: View {
    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 40)
            EmptyStateCard(icon: "car.fill",
                           title: "No machine selected",
                           message: "Add a machine in the Machines tab and its hours, service and fuel all appear here.")
                .padding(.horizontal, 18)
                .readableColumn()
            Spacer()
        }
    }
}
