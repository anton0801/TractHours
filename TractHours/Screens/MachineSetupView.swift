//
//  MachineSetupView.swift
//  TractHours
//
//  Screen 01. Enter/edit the machine and its hour meter — the base of all
//  hours, service, implements and downtime tracking.
//
//  The meter base is editable only until the first shift is logged. After that
//  every service item's `lastDoneHrs` is anchored to it, so silently rewriting
//  it would move the whole service history; the machine passport's "Correct
//  meter reading" flow is the way to reconcile drift instead.
//

import SwiftUI

struct MachineSetupView: View {
    @EnvironmentObject var store: MachineStore
    @EnvironmentObject var app: AppState
    @Environment(\.presentationMode) private var presentationMode

    let machineID: UUID?

    @State private var draft = Machine()
    @State private var savedID: UUID?
    @State private var loaded = false
    @State private var toast = ToastState()
    /// Photo chosen before the machine exists on disk (create flow).
    @State private var pendingPhoto: UIImage?

    private var isEditing: Bool { savedID != nil && store.machines.contains(where: { $0.id == savedID }) }
    private var baseLocked: Bool { isEditing && draft.isBaseLocked }

    var body: some View {
        DetailScaffold(machineID == nil ? "Machine Setup" : "Edit Machine",
                       subtitle: "Machine & hour meter") {

            SectionHeader(title: "Photo", subtitle: "Optional — helps pick the right machine fast",
                          systemImage: "camera.viewfinder")
            THCard {
                PhotoSlot(image: currentPhoto) { picked in
                    setPhoto(picked)
                }
            }

            SectionHeader(title: "Identity", systemImage: "tag.fill")
            LabeledField(label: "Machine", text: $draft.title, placeholder: "e.g. Yard tractor", systemImage: "car.fill")

            fieldTitle("TYPE")
            HStack(spacing: 8) {
                ForEach(MachineType.allCases) { t in
                    Chip(title: t.label, selected: draft.type == t, systemImage: t.icon) {
                        draft.type = t
                    }
                }
            }

            SectionHeader(title: "Hour meter", systemImage: "gauge.with.needle")
            if baseLocked {
                lockedMeterCard
            } else {
                NumberField(label: "Meter reading at setup", value: $draft.baseHours, unit: "h",
                            systemImage: "gauge.with.needle")
                Text("Set this to whatever the physical meter shows today. Once you log a shift it locks, and drift is fixed with a meter correction.")
                    .font(.thCaption()).foregroundColor(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            fieldTitle("FUEL")
            HStack(spacing: 8) {
                ForEach(FuelType.allCases) { f in
                    Chip(title: f.label, selected: draft.fuelType == f, color: Theme.farm, systemImage: f.icon) {
                        draft.fuelType = f
                    }
                }
            }

            NumberField(label: "Tolerance (due-soon window)", value: $draft.tolerance, unit: "h",
                        systemImage: "slider.horizontal.below.rectangle", accent: Theme.secondary)

            fieldTitle("STATUS")
            HStack(spacing: 8) {
                ForEach(MachineStatus.allCases) { s in
                    Chip(title: s.label, selected: draft.status == s, color: s.color) {
                        draft.status = s
                    }
                }
            }

            VStack(spacing: 10) {
                ActionButton(title: "Lock Machine", systemImage: "lock.fill") { save(dismiss: true) }
                HStack(spacing: 10) {
                    FarmButton(title: "Keep Setup", systemImage: "checkmark") { save(dismiss: false) }
                    GhostButton(title: "Clear Fields", systemImage: "arrow.counterclockwise", fullWidth: true) { clear() }
                }
                if let id = savedID {
                    NavRow(icon: "gauge.with.needle", title: "Open Hours Log",
                           subtitle: "Log this machine's shift hours", accent: Theme.primary) {
                        HoursLogView(machineID: id)
                    }
                }
            }
            .padding(.top, 6)
        }
        .toast($toast)
        .onAppear(perform: load)
    }

    // MARK: - Meter lock

    private var lockedMeterCard: some View {
        THCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.fill").font(.thText(13, .bold)).foregroundColor(Theme.textSecondary)
                    Text("Base reading locked")
                        .font(.thStamp(11, .bold)).thLabelTracking()
                        .foregroundColor(Theme.textSecondary)
                    Spacer()
                    Text("\(Formatters.hours(draft.baseHours)) h")
                        .font(.thFigure(17, .heavy)).foregroundColor(Theme.title)
                }
                TickScale(height: 7, spacing: 5, color: Theme.border)
                Text("\(draft.shifts.count) shift\(draft.shifts.count == 1 ? "" : "s") are counted from this reading. To match the physical meter, use Correct meter reading on the machine passport.")
                    .font(.thCaption()).foregroundColor(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Photo

    private var currentPhoto: UIImage? {
        if let id = savedID, let m = store.machines.first(where: { $0.id == id }) {
            return PhotoStore.image(m.photoFile)
        }
        return pendingPhoto
    }

    private func setPhoto(_ image: UIImage?) {
        if let id = savedID, store.machines.contains(where: { $0.id == id }) {
            store.setPhoto(image, for: id)
            draft.photoFile = store.machines.first(where: { $0.id == id })?.photoFile
        } else {
            // Not saved yet — hold it until the machine is created.
            pendingPhoto = image
        }
        toast = image == nil
            ? ToastState(message: "Photo removed", icon: "trash", color: "#8A9099")
            : ToastState(message: "Photo attached", icon: "checkmark.circle.fill", color: "#4FB477")
    }

    private func fieldTitle(_ t: String) -> some View {
        HStack {
            Text(t).font(.thStamp(11, .bold)).thLabelTracking().foregroundColor(Theme.textDisabled)
            Spacer()
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let id = machineID, let m = store.machines.first(where: { $0.id == id }) {
            draft = m
            savedID = id
        } else {
            draft.type = app.defaultMachineType
            draft.usageProfile = app.defaultUsage
            draft.fuelUnit = app.fuelUnit
        }
    }

    private func save(dismiss: Bool) {
        guard !draft.title.trimmingCharacters(in: .whitespaces).isEmpty else {
            toast = ToastState(message: "Enter a machine name", icon: "exclamationmark.triangle.fill", color: "#D9483F")
            return
        }
        if let id = savedID, store.machines.contains(where: { $0.id == id }) {
            // Never let a locked base slip out of the draft.
            if draft.isBaseLocked, let live = store.machines.first(where: { $0.id == id }) {
                draft.baseHours = live.baseHours
            }
            store.update(draft)
        } else {
            let added = store.addMachine(draft)
            savedID = added.id
            draft = added
            if let photo = pendingPhoto {
                store.setPhoto(photo, for: added.id)
                draft.photoFile = store.machines.first(where: { $0.id == added.id })?.photoFile
                pendingPhoto = nil
            }
        }
        toast = ToastState(message: "Machine saved", icon: "checkmark.circle.fill", color: "#4FB477")
        if dismiss {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                presentationMode.wrappedValue.dismiss()
            }
        }
    }

    private func clear() {
        draft.title = ""
        if !baseLocked { draft.baseHours = 0 }
        draft.tolerance = 15
        toast = ToastState(message: "Fields cleared", icon: "arrow.counterclockwise", color: "#8A9099")
    }
}
