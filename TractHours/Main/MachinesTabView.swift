//
//  MachinesTabView.swift
//  TractHours
//
//  Tab 1. Fleet summary + machine list. Add opens Machine Setup; a row opens
//  the Machine Detail hub.
//

import SwiftUI

struct MachinesTabView: View {
    @EnvironmentObject var store: MachineStore
    @Binding var tab: MainTab
    @State private var goToNewMachine = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                VStack(spacing: 0) {
                    THHeader("Machines", subtitle: "\(store.machines.count) in the yard") { SettingsGear() }

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            // Fleet summary
                            fleetSummary

                            // Add machine
                            ActionButton(title: "Add Machine", systemImage: "plus") {
                                goToNewMachine = true
                            }

                            if store.machines.isEmpty {
                                EmptyStateCard(icon: "car.fill",
                                               title: "Nothing in the yard",
                                               message: "Book in your first tractor, loader or mower and Tract Hours starts counting its engine hours and service intervals.",
                                               actionTitle: "Add Machine") { goToNewMachine = true }
                            } else {
                                ForEach(Array(store.machines.enumerated()), id: \.element.id) { idx, machine in
                                    NavigationLink(destination: MachineDetailView(machineID: machine.id)) {
                                        MachineRow(machine: machine)
                                    }
                                    .buttonStyle(THPressStyle())
                                    .staggered(idx)
                                }
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 4)
                        .padding(.bottom, 96)
                        .readableColumn()
                    }
                }
            }
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $goToNewMachine) {
                MachineSetupView(machineID: nil)
            }
        }
    }

    private var fleetSummary: some View {
        let stats = FleetEngine.stats(machines: store.machines)
        return NavigationLink(destination: FleetView()) {
            THCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        SectionHeader(title: "Fleet", subtitle: "Total engine hours across the park", systemImage: "square.grid.2x2.fill")
                        Image(systemName: "chevron.right").font(.thText(13, .bold)).foregroundColor(Theme.textDisabled)
                    }
                    AdaptiveStack(spacing: 10) {
                        MetricTile(title: "Fleet hours", value: Formatters.hours(stats.totalHours), accent: Theme.primary, systemImage: "gauge.with.needle")
                        MetricTile(title: "Machines", value: "\(stats.machineCount)", accent: Theme.farm, systemImage: "car.fill")
                        MetricTile(title: "Overdue", value: "\(stats.overdueMachines)", accent: stats.overdueMachines > 0 ? Theme.serviceDue : Theme.statusOK, systemImage: "wrench.and.screwdriver.fill")
                    }
                    if let busiest = stats.busiest {
                        Text("Busiest: \(busiest.displayTitle) · \(Formatters.hoursUnit(HourMeterEngine.currentHours(busiest)))")
                            .font(.thCaption()).foregroundColor(Theme.textSecondary)
                    }
                }
            }
        }
        .buttonStyle(THPressStyle())
    }
}

// MARK: - Machine row

struct MachineRow: View {
    @EnvironmentObject var store: MachineStore
    let machine: Machine

    var body: some View {
        let readiness = ReadinessEngine.evaluate(machine)
        let service = ServiceDueEngine.summary(for: machine)
        return THCard {
            AdaptiveStack(spacing: 14, verticalAlignment: .top) {
                machineThumb
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(machine.displayTitle).font(.thHeadline()).foregroundColor(Theme.title).lineLimit(1)
                        StatusPill(text: machine.status.label, color: machine.status.color)
                    }
                    HStack(spacing: 8) {
                        MeterChip(hours: HourMeterEngine.currentHours(machine))
                        healthBadge(readiness.healthPercent)
                    }
                    if let nearest = service.nearest {
                        HStack(spacing: 5) {
                            Image(systemName: nearest.status.icon).font(.thText(11, .bold)).foregroundColor(nearest.status.color)
                            Text("\(nearest.name): \(nearest.status == .overdue ? "over by" : "in") \(Formatters.trim(abs(nearest.hoursLeft)))h")
                                .font(.thCaption()).foregroundColor(Theme.textSecondary).lineLimit(1)
                        }
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.thText(14, .bold)).foregroundColor(Theme.textDisabled)
            }
        }
    }

    private var machineThumb: some View {
        ZStack {
            Instrument.wellShape().fill(Theme.well).frame(width: 54, height: 54)
            if let ui = PhotoStore.image(machine.photoFile) {
                Image(uiImage: ui).resizable().scaledToFill().frame(width: 54, height: 54)
                    .clipShape(Instrument.wellShape())
            } else {
                Image(systemName: machine.type.icon).font(.thText(24, .bold)).foregroundColor(Theme.primary)
            }
            Instrument.wellShape().stroke(Theme.border, lineWidth: 1).frame(width: 54, height: 54)
        }
    }

    private func healthBadge(_ pct: Int) -> some View {
        let color = pct >= 80 ? Theme.statusOK : (pct >= 50 ? Theme.statusSoon : Theme.serviceDue)
        return HStack(spacing: 4) {
            Image(systemName: "heart.fill").font(.thText(10, .bold))
            Text("\(pct)%").font(.thText(13, .heavy))
        }
        .foregroundColor(color)
        .padding(.vertical, 6).padding(.horizontal, 10)
        .background(color.opacity(0.14)).clipShape(Instrument.tagShape())
    }
}
