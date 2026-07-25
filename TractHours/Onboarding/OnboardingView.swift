//
//  OnboardingView.swift
//  TractHours
//
//  Onboarding style: RUN THE METER — a task-driven first shift.
//
//  There is no pager, no dot row, no scene sequence, no question docket and no
//  form. A live instrument cluster sits at the top and the user is given the
//  app's real job, one task at a time: set the meter, log a shift, set the
//  interval. Each completed task wires another real instrument into the cluster
//  — the hour meter starts reading, the fuel plate lights, the service gauge
//  fills from ServiceDueEngine — so what assembles is the dashboard they are
//  about to use, built from the app's own components.
//
//  The shift logged here is a REAL shift. It is kept on the machine and shows up
//  in the Hours tab afterwards; nothing performed during onboarding is thrown
//  away, and nothing is seeded.
//
//  Skip is silent: no machine, no data, no permission prompt.
//

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: MachineStore
    @EnvironmentObject var app: AppState
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @StateObject private var model = OnboardingModel()
    @State private var didApplyDefaults = false

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                header
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        cluster
                        if model.isComplete { finishCard } else { taskCard }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 30)
                    .readableColumn()
                }
            }
        }
        .onAppear {
            if !didApplyDefaults {
                model.apply(defaults: app)
                model.lastServicedHrs = model.draft.baseHours
                didApplyDefaults = true
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text("FIRST SHIFT")
                    .font(.thStamp(11, .semibold)).thLabelTracking()
                    .foregroundColor(Theme.textSecondary)
                Spacer()
                Button(action: skip) {
                    Text("Skip")
                        .font(.thLedger(15, .semibold))
                        .foregroundColor(Theme.textSecondary)
                        .padding(.vertical, 6).padding(.horizontal, 10)
                }
                .buttonStyle(THPressStyle())
            }
            // Progress is a filling meter scale, not a row of dots.
            TickScale(height: 9, spacing: 6, color: Theme.border,
                      progress: model.progress, accent: Theme.primary)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 10)
        .readableColumn()
    }

    // MARK: - The cluster being wired up
    //
    // Built from the app's real instruments, so what the user learns here is
    // literally the screen they will use tomorrow.

    private var cluster: some View {
        THCard(live: model.shiftLogged, ticks: true) {
            VStack(spacing: 14) {
                HourMeterView(hours: model.meterReading,
                              intervalProgress: model.serviceSet ? (model.projection?.progress ?? 0) : 0,
                              size: 150,
                              caption: model.meterLive ? "ENGINE HOURS" : "METER OFF")
                    .opacity(model.meterLive ? 1 : 0.45)

                HStack(spacing: 8) {
                    clusterPlate(icon: model.draft.type.icon,
                                 text: model.draft.type.label,
                                 on: true)
                    clusterPlate(icon: "fuelpump.fill",
                                 text: model.fuelSet ? model.draft.fuelType.label : "—",
                                 on: model.fuelSet)
                    clusterPlate(icon: "wrench.and.screwdriver.fill",
                                 text: model.serviceSet ? "\(Formatters.trim(model.firstInterval)) h" : "—",
                                 on: model.serviceSet)
                }

                if model.shiftLogged, let first = model.draft.shifts.first {
                    // The real log entry the user just made.
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.thText(13, .bold)).foregroundColor(Theme.farm)
                        Text(first.task.isEmpty ? "Shift logged" : first.task)
                            .font(.thText(14, .medium)).foregroundColor(Theme.body)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Text("+\(Formatters.hoursUnit(first.hours))")
                            .font(.thFigure(15, .heavy)).foregroundColor(Theme.farm)
                    }
                    .wellSurface(padding: 10)
                }

                if model.serviceSet, let projected = model.projection {
                    HStack(spacing: 8) {
                        Image(systemName: projected.status.icon)
                            .font(.thText(12, .bold)).foregroundColor(projected.status.color)
                        Text(projectionText(projected))
                            .font(.thCaption()).foregroundColor(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                }
            }
            .animation(Motion.spring(reduceMotion: reduceMotion), value: model.done)
        }
    }

    private func projectionText(_ r: ServiceDueResult) -> String {
        guard let date = r.projectedDate else {
            return "Next service at \(Formatters.hours(r.nextDueHrs)) h"
        }
        return "Next service at \(Formatters.hours(r.nextDueHrs)) h — about \(Formatters.shortDate(date)) at \(model.draft.usageProfile.label.lowercased()) use"
    }

    private func clusterPlate(icon: String, text: String, on: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.thText(14, .bold))
                .foregroundColor(on ? Theme.primary : Theme.textDisabled)
            Text(text)
                .font(.thStamp(10, .semibold)).thLabelTracking()
                .foregroundColor(on ? Theme.body : Theme.textDisabled)
                .lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .wellSurface(padding: 9)
    }

    // MARK: - The current task

    private var taskCard: some View {
        VStack(alignment: .leading, spacing: 15) {
            VStack(alignment: .leading, spacing: 4) {
                Text(model.stage.task)
                    .font(.thTitle2()).foregroundColor(Theme.title)
                    .fixedSize(horizontal: false, vertical: true)
                Text(model.stage.help)
                    .font(.thCaption()).foregroundColor(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            TickScale(height: 6, spacing: 5, color: Theme.primary.opacity(0.35))

            controls

            HStack(spacing: 10) {
                if model.stage != .machine {
                    GhostButton(title: "Back", systemImage: "chevron.left") {
                        withAnimation(Motion.spring(reduceMotion: reduceMotion)) { model.back() }
                    }
                }
                ActionButton(title: model.stage.action, systemImage: "arrow.right") {
                    guard model.canAdvance else { return }
                    withAnimation(Motion.spring(reduceMotion: reduceMotion)) { model.advance() }
                }
                .opacity(model.canAdvance ? 1 : 0.5)
                .allowsHitTesting(model.canAdvance)
            }
        }
        .padding(16)
        .background(Theme.card)
        .clipShape(Instrument.panelShape())
        .overlay(Instrument.panelShape().stroke(Theme.border, lineWidth: 1))
        .id(model.stage)
    }

    @ViewBuilder
    private var controls: some View {
        switch model.stage {
        case .machine:
            VStack(alignment: .leading, spacing: 12) {
                ForEach(MachineType.allCases) { type in
                    typeRow(type)
                }
                stampLabel("WORKED")
                HStack(spacing: 8) {
                    ForEach(UseFrequency.allCases) { f in
                        Chip(title: f.label, selected: model.draft.useFrequency == f, color: Theme.farm) {
                            model.draft.useFrequency = f
                        }
                    }
                }
            }

        case .meter:
            NumberField(label: "Hour meter reading", value: $model.draft.baseHours,
                        unit: "h", systemImage: "gauge.with.needle")
                .onChange(of: model.draft.baseHours) { new in
                    if !model.done.contains(.service) { model.lastServicedHrs = new }
                }

        case .fuel:
            VStack(alignment: .leading, spacing: 13) {
                stampLabel("FUEL")
                HStack(spacing: 8) {
                    ForEach(FuelType.allCases) { f in
                        Chip(title: f.label, selected: model.draft.fuelType == f,
                             color: Theme.farm, systemImage: f.icon) {
                            model.draft.fuelType = f
                        }
                    }
                }
                stampLabel("MEASURED IN")
                SegmentedSelector(options: FuelUnit.allCases, selection: $model.draft.fuelUnit,
                                  label: { $0.label }, accent: Theme.farm)
                NumberField(label: "Tank / typical fill", value: $model.draft.tankSize,
                            unit: model.draft.fuelUnit.short, systemImage: "fuelpump.fill", accent: Theme.farm)
            }

        case .shift:
            VStack(alignment: .leading, spacing: 13) {
                NumberField(label: "Hours worked", value: $model.shiftHours,
                            unit: "h", systemImage: "gauge.with.needle")
                LabeledField(label: "What was it doing?", text: $model.shiftTask,
                             placeholder: "e.g. Ploughing north field", systemImage: "list.bullet")
                Text("The meter above climbs to \(Formatters.hours(model.draft.baseHours + model.shiftHours)) h when you log this.")
                    .font(.thCaption()).foregroundColor(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

        case .service:
            VStack(alignment: .leading, spacing: 13) {
                NumberField(label: "Service interval", value: $model.firstInterval, unit: "h",
                            systemImage: "wrench.and.screwdriver.fill", accent: Theme.serviceDue)
                NumberField(label: "Last serviced at", value: $model.lastServicedHrs, unit: "h",
                            systemImage: "clock.arrow.circlepath", accent: Theme.secondary)
                stampLabel("HOW HARD IT WORKS")
                VStack(spacing: 8) {
                    ForEach(UsageProfile.allCases) { profile in
                        loadRow(profile)
                    }
                }
                Toggle(isOn: $model.greasing) {
                    HStack(spacing: 8) {
                        Image(systemName: "drop.triangle.fill").foregroundColor(Theme.farm)
                        Text("Add a 50 h greasing round").font(.thText(15)).foregroundColor(Theme.body)
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: Theme.farm))
            }

        case .identity:
            VStack(alignment: .leading, spacing: 13) {
                LabeledField(label: "Name", text: $model.draft.title,
                             placeholder: model.defaultTitle, systemImage: "car.fill")
                stampLabel("PHOTO")
                PhotoSlot(image: model.photo) { picked in model.photo = picked }
                stampLabel("PRIORITY")
                HStack(spacing: 8) {
                    ForEach(Priority.allCases) { p in
                        Chip(title: p.label, selected: model.draft.priority == p, color: p.color) {
                            model.draft.priority = p
                        }
                    }
                }
            }
        }
    }

    // MARK: - Finish

    private var finishCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ZStack {
                    Instrument.tagShape().fill(Theme.farm.opacity(0.16)).frame(width: 34, height: 34)
                    Image(systemName: "checkmark.seal.fill")
                        .font(.thText(16, .bold)).foregroundColor(Theme.farm)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Meter is running")
                        .font(.thTitle2()).foregroundColor(Theme.title)
                    Text("\(Formatters.hoursUnit(model.shiftHours)) already logged against \(model.draft.title.isEmpty ? model.defaultTitle : model.draft.title)")
                        .font(.thCaption()).foregroundColor(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            TickScale(height: 7, spacing: 5, color: Theme.farm.opacity(0.4))
            ActionButton(title: "Open the yard", systemImage: "arrow.right") { finish() }
            GhostButton(title: "Start empty instead", systemImage: "square.dashed", fullWidth: true) { skip() }
        }
        .padding(16)
        .background(Theme.card)
        .clipShape(Instrument.panelShape())
        .overlay(Instrument.panelShape().stroke(Theme.farm.opacity(0.5), lineWidth: 1))
    }

    // MARK: - Rows

    private func typeRow(_ type: MachineType) -> some View {
        let selected = model.draft.type == type
        return Button {
            model.draft.type = type
            model.firstInterval = type.defaultServiceInterval
        } label: {
            HStack(spacing: 13) {
                ZStack {
                    Instrument.tagShape().fill(selected ? Theme.primary.opacity(0.18) : Theme.well)
                        .frame(width: 42, height: 42)
                    Image(systemName: type.icon)
                        .font(.thText(19, .bold))
                        .foregroundColor(selected ? Theme.primary : Theme.textSecondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(type.label).font(.thLedger(16, .bold)).foregroundColor(Theme.title)
                    Text("Serviced every \(Formatters.trim(type.defaultServiceInterval)) h as standard")
                        .font(.thCaption()).foregroundColor(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .font(.thText(18))
                    .foregroundColor(selected ? Theme.primary : Theme.textDisabled)
            }
            .padding(11)
            .background(Theme.well.opacity(selected ? 0 : 0.5))
            .clipShape(Instrument.wellShape())
            .overlay(
                Instrument.wellShape()
                    .stroke(selected ? Theme.primary : Theme.border, lineWidth: selected ? 1.5 : 1)
            )
        }
        .buttonStyle(THPressStyle(scale: 0.99))
    }

    private func loadRow(_ profile: UsageProfile) -> some View {
        let selected = model.draft.usageProfile == profile
        let effective = model.firstInterval * profile.intervalFactor
        return Button {
            model.draft.usageProfile = profile
        } label: {
            HStack(spacing: 13) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(profile.label).font(.thLedger(16, .bold)).foregroundColor(Theme.title)
                    Text("about \(Formatters.trim(profile.assumedHoursPerDay)) h a day")
                        .font(.thCaption()).foregroundColor(Theme.textSecondary)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 1) {
                    Text("\(Formatters.trim(effective)) h")
                        .font(.thFigure(16, .heavy))
                        .foregroundColor(selected ? Theme.primary : Theme.textSecondary)
                    Text("interval")
                        .font(.thStamp(9, .semibold)).thLabelTracking()
                        .foregroundColor(Theme.textDisabled)
                }
            }
            .padding(11)
            .background(Theme.well.opacity(selected ? 0 : 0.5))
            .clipShape(Instrument.wellShape())
            .overlay(
                Instrument.wellShape()
                    .stroke(selected ? Theme.primary : Theme.border, lineWidth: selected ? 1.5 : 1)
            )
        }
        .buttonStyle(THPressStyle(scale: 0.99))
    }

    private func stampLabel(_ text: String) -> some View {
        Text(text)
            .font(.thStamp(10, .semibold)).thLabelTracking()
            .foregroundColor(Theme.textDisabled)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Exits

    private func finish() {
        var machine = model.buildMachine()
        if let photo = model.photo, let file = PhotoStore.store(photo) {
            machine.photoFile = file
        }
        store.machines.insert(machine, at: 0)
        store.selectedMachineID = machine.id
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        complete()
    }

    /// Silent exit: nothing is written and nothing is asked for.
    private func skip() { complete() }

    private func complete() {
        withAnimation(Motion.sheet) { hasCompletedOnboarding = true }
    }
}
