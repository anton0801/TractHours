//
//  MachineDetailView.swift
//  TractHours
//
//  Screen 14. The machine "passport" hub: hours, next service, status and a
//  tile grid routing to every per-machine screen. Update / duplicate / delete.
//

import SwiftUI

struct MachineDetailView: View {
    @EnvironmentObject var store: MachineStore
    @Environment(\.presentationMode) private var presentationMode
    let machineID: UUID

    @State private var showDelete = false
    @State private var toast = ToastState()

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }

    /// Two tiles on a phone, more when the panel is wide enough to earn them.
    private let columns = [GridItem(.adaptive(minimum: 132, maximum: 200), spacing: 12)]

    var body: some View {
        let bind = store.binding(for: machineID)
        let service = ServiceDueEngine.summary(for: machine)
        let readiness = ReadinessEngine.evaluate(machine)
        let meter = HourMeterEngine.stats(for: machine)

        return DetailScaffold(machine.displayTitle, subtitle: machine.type.label) {
            // Passport — the one card allowed to glow, and only while running.
            THCard(live: machine.status == .active, ticks: true) {
                VStack(spacing: 14) {
                    AdaptiveStack(spacing: 14, verticalAlignment: .top) {
                        thumb
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                StatusPill(text: machine.status.label, color: machine.status.color, filled: true)
                                StatusPill(text: "\(readiness.healthPercent)% health", color: healthColor(readiness.healthPercent))
                            }
                            MeterChip(hours: machine.currentHours)
                            if let nearest = service.nearest {
                                HStack(spacing: 5) {
                                    Image(systemName: nearest.status.icon).font(.thText(11, .bold)).foregroundColor(nearest.status.color)
                                    Text("\(nearest.name) \(nearest.status == .overdue ? "over by" : "in") \(Formatters.trim(abs(nearest.hoursLeft)))h")
                                        .font(.thCaption()).foregroundColor(Theme.textSecondary).lineLimit(1)
                                }
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    // How the hour reading is made up.
                    HStack(spacing: 6) {
                        Image(systemName: "function").font(.thText(11, .semibold)).foregroundColor(Theme.textDisabled)
                        Text(meter.composition)
                            .font(.thCaption()).foregroundColor(Theme.textSecondary)
                            .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    ForEach(Array(readiness.advice.prefix(2).enumerated()), id: \.offset) { _, line in
                        HStack(spacing: 6) {
                            Image(systemName: "info.circle.fill").font(.thText(11)).foregroundColor(Theme.primary)
                            Text(line).font(.thCaption()).foregroundColor(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                    }
                }
            }

            // Photo — addable, replaceable and removable right here, not only at setup.
            SectionHeader(title: "Photo", systemImage: "camera.viewfinder")
            THCard {
                PhotoSlot(image: PhotoStore.image(machine.photoFile)) { picked in
                    store.setPhoto(picked, for: machineID)
                    toast = picked == nil
                        ? ToastState(message: "Photo removed", icon: "trash", color: "#8A9099")
                        : ToastState(message: "Photo attached", icon: "checkmark.circle.fill", color: "#4FB477")
                }
            }

            // Meter reconciliation
            NavRow(icon: "checkmark.gobackward", title: "Correct meter reading",
                   subtitle: machine.corrections.isEmpty
                        ? "Match the app to the dial on the machine"
                        : "\(machine.corrections.count) correction\(machine.corrections.count == 1 ? "" : "s") recorded",
                   accent: Theme.secondary) {
                MeterCorrectionView(machineID: machineID)
            }

            // Status picker
            SectionHeader(title: "Status", systemImage: "bolt.fill")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(MachineStatus.allCases) { s in
                        Chip(title: s.label, selected: machine.status == s, color: s.color) {
                            if let mi = store.machines.firstIndex(where: { $0.id == machineID }) { store.machines[mi].status = s }
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            NoteField(label: "Notes", text: bind.notes)

            // Tile hub
            SectionHeader(title: "Machine tools", subtitle: "Everything for this machine", systemImage: "square.grid.2x2.fill")
            LazyVGrid(columns: columns, spacing: 12) {
                tile(0, "Hours Log", "gauge.with.needle", Theme.primary) { HoursLogView(machineID: machineID) }
                tile(1, "Hours Board", "list.bullet.rectangle.fill", Theme.primary) { HoursBoardView(machineID: machineID) }
                tile(2, "Service by Hours", "slider.horizontal.3", Theme.serviceDue) { ServiceByHoursView(machineID: machineID) }
                tile(3, "Due Tracker", "clock.badge.exclamationmark.fill", Theme.serviceDue) { DueTrackerView(machineID: machineID) }
                tile(4, "Service Log", "checkmark.seal.fill", Theme.done) { ServiceLogView(machineID: machineID) }
                tile(5, "Implements", "gearshape.2.fill", Theme.farm) { ImplementsView(machineID: machineID) }
                tile(6, "Fuel", "fuelpump.fill", Theme.primary) { FuelView(machineID: machineID) }
                tile(7, "Downtime", "exclamationmark.triangle.fill", Theme.statusDefect) { DowntimeView(machineID: machineID) }
                tile(8, "Greasing & Checks", "drop.triangle.fill", Theme.farm) { GreasingChecksView(machineID: machineID) }
                tile(9, "Seasonal", "snowflake", Theme.secondary) { SeasonalUseView(machineID: machineID) }
                tile(10, "Cost / Hour", "sterlingsign.circle.fill", Theme.farm) { CostPerHourView(machineID: machineID) }
                tile(11, "Reminders", "bell.badge.fill", Theme.serviceDue) { RemindersView(machineID: machineID) }
                tile(12, "Sign-off", "signature", Theme.done) { SignoffView(machineID: machineID) }
                tile(13, "Reports", "doc.text.fill", Theme.primary) { ReportsExportView(machineID: machineID) }
            }

            // Actions
            NavRow(icon: "square.and.pencil", title: "Update Machine",
                   subtitle: "Edit name, type, photo, tolerance", accent: Theme.primary) {
                MachineSetupView(machineID: machineID)
            }
            HStack(spacing: 10) {
                FarmButton(title: "Duplicate", systemImage: "plus.square.on.square") {
                    store.duplicate(machine)
                    toast = ToastState(message: "Machine duplicated", icon: "plus.square.on.square", color: "#4FB477")
                }
                DangerButton(title: "Delete", systemImage: "trash") { showDelete = true }
            }
        }
        .toast($toast)
        .alert(isPresented: $showDelete) {
            Alert(title: Text("Delete machine?"),
                  message: Text("This removes \(machine.displayTitle), its photo and all its records. This cannot be undone."),
                  primaryButton: .destructive(Text("Delete")) {
                    store.delete(machine)
                    presentationMode.wrappedValue.dismiss()
                  },
                  secondaryButton: .cancel())
        }
    }

    private var thumb: some View {
        ZStack {
            Instrument.wellShape().fill(Theme.well).frame(width: 66, height: 66)
            if let ui = PhotoStore.image(machine.photoFile) {
                Image(uiImage: ui).resizable().scaledToFill().frame(width: 66, height: 66)
                    .clipShape(Instrument.wellShape())
            } else {
                Image(systemName: machine.type.icon).font(.thText(26, .bold)).foregroundColor(Theme.primary)
            }
            Instrument.wellShape().stroke(Theme.border, lineWidth: 1).frame(width: 66, height: 66)
        }
    }

    private func tile<Destination: View>(_ index: Int, _ title: String, _ icon: String, _ color: Color,
                                         @ViewBuilder destination: () -> Destination) -> some View {
        NavigationLink(destination: destination()) {
            VStack(alignment: .leading, spacing: 10) {
                ZStack {
                    Instrument.tagShape().fill(color.opacity(0.14)).frame(width: 38, height: 38)
                    Instrument.tagShape().stroke(color.opacity(0.32), lineWidth: 1).frame(width: 38, height: 38)
                    Image(systemName: icon).font(.thText(17, .bold)).foregroundColor(color)
                }
                Text(title).font(.thLedger(14, .bold)).foregroundColor(Theme.title)
                    .lineLimit(2).minimumScaleFactor(0.75)
                    .fixedSize(horizontal: false, vertical: true)
                TickScale(height: 5, spacing: 5, color: color.opacity(0.3))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .panelSurface(padding: 13)
        }
        .buttonStyle(THPressStyle())
        .staggered(index)
    }

    private func healthColor(_ pct: Int) -> Color {
        pct >= 80 ? Theme.statusOK : (pct >= 50 ? Theme.statusSoon : Theme.serviceDue)
    }
}
