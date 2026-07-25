//
//  OnboardingModel.swift
//  TractHours
//
//  State for the "run the meter" first shift.
//
//  Onboarding is not a form and not a tour: the user performs the app's real
//  job once — set the meter, log a shift, set the interval — and the machine
//  falls out of it as a by-product. Every answer is consequential, and the
//  shift logged during onboarding is a REAL shift that is kept on the machine,
//  not a demo that gets thrown away.
//

import SwiftUI

/// One task in the first shift. Order is the order they are performed.
enum OnboardingStage: Int, CaseIterable, Identifiable {
    case machine, meter, fuel, shift, service, identity

    var id: Int { rawValue }

    var task: String {
        switch self {
        case .machine: return "Which machine?"
        case .meter: return "Read the meter"
        case .fuel: return "What does it burn?"
        case .shift: return "Log a shift"
        case .service: return "When is it serviced?"
        case .identity: return "Name it"
        }
    }

    var help: String {
        switch self {
        case .machine: return "Sets the starting service interval for its class."
        case .meter: return "Type what the dial shows now. The meter goes live on this number."
        case .fuel: return "Fuel is costed per engine hour, not per mile."
        case .shift: return "This is the job you'll do most. Do it once now — the hours are kept."
        case .service: return "Intervals are counted in engine hours. Heavy work shortens them."
        case .identity: return "How it appears in the yard."
        }
    }

    var action: String {
        switch self {
        case .machine: return "Boot the meter"
        case .meter: return "Set the meter"
        case .fuel: return "Next"
        case .shift: return "Log the hours"
        case .service: return "Set the interval"
        case .identity: return "Put it to work"
        }
    }
}

final class OnboardingModel: ObservableObject {
    @Published var draft = Machine()
    @Published var stage: OnboardingStage = .machine
    @Published var done: Set<OnboardingStage> = []

    // The first shift, logged for real.
    @Published var shiftHours: Double = 0
    @Published var shiftTask: String = ""

    // Service
    @Published var firstInterval: Double = 250
    @Published var lastServicedHrs: Double = 0
    @Published var greasing: Bool = true

    // Identity
    @Published var photo: UIImage?

    func apply(defaults app: AppState) {
        draft.type = app.defaultMachineType
        draft.usageProfile = app.defaultUsage
        draft.fuelUnit = app.fuelUnit
        firstInterval = app.defaultMachineType.defaultServiceInterval
    }

    // MARK: - Progress

    var isComplete: Bool { done.count == OnboardingStage.allCases.count }

    var progress: Double {
        Double(done.count) / Double(OnboardingStage.allCases.count)
    }

    /// True once the meter has a reading, so the cluster can show it.
    var meterLive: Bool { done.contains(.meter) }
    var fuelSet: Bool { done.contains(.fuel) }
    var shiftLogged: Bool { done.contains(.shift) }
    var serviceSet: Bool { done.contains(.service) }

    /// Whether the current task has enough to move on.
    var canAdvance: Bool {
        switch stage {
        case .meter: return draft.baseHours > 0
        case .shift: return shiftHours > 0
        case .service: return firstInterval > 0
        default: return true
        }
    }

    func advance() {
        // Logging the shift is the real action, so it writes a real record.
        if stage == .shift, shiftHours > 0, draft.shifts.isEmpty {
            draft.shifts.insert(ShiftLog(hours: shiftHours, task: shiftTask, date: Date()), at: 0)
        }
        done.insert(stage)
        if let next = OnboardingStage(rawValue: stage.rawValue + 1) { stage = next }
    }

    func back() {
        guard let previous = OnboardingStage(rawValue: stage.rawValue - 1) else { return }
        // Stepping back off the shift un-logs it so it can't be counted twice.
        if stage == .shift { draft.shifts.removeAll() }
        done.remove(previous)
        done.remove(stage)
        stage = previous
    }

    var defaultTitle: String { draft.type.label }

    // MARK: - Live values (the real engines, not mock-ups)

    /// The reading the cluster shows: base plus anything logged so far.
    var meterReading: Double { draft.currentHours }

    /// A throwaway machine matching the work done so far, so the cluster can
    /// show the schedule this machine will actually be on.
    var previewMachine: Machine {
        var m = draft
        if m.title.isEmpty { m.title = defaultTitle }
        m.serviceItems = [ServiceItem(name: "Engine oil & filter",
                                      intervalHrs: firstInterval,
                                      lastDoneHrs: min(lastServicedHrs, m.baseHours))]
        return m
    }

    /// Computed by ServiceDueEngine exactly as the Service tab will compute it.
    var projection: ServiceDueResult? {
        ServiceDueEngine.summary(for: previewMachine).nearest
    }

    // MARK: - Build

    /// The machine the first shift produced, first log entry included.
    func buildMachine() -> Machine {
        var m = draft
        if m.title.trimmingCharacters(in: .whitespaces).isEmpty { m.title = defaultTitle }
        if firstInterval > 0 {
            m.serviceItems.append(ServiceItem(name: "Engine oil & filter",
                                              intervalHrs: firstInterval,
                                              lastDoneHrs: min(lastServicedHrs, m.baseHours)))
        }
        if greasing {
            m.serviceItems.append(ServiceItem(name: "Grease all points",
                                              intervalHrs: 50,
                                              lastDoneHrs: m.baseHours))
            m.implements.append(Implement(name: "General greasing",
                                          usesPTO: false,
                                          maintenance: "Grease pivot points every 50h",
                                          lastGreasedHrs: m.baseHours,
                                          greaseIntervalHrs: 50))
        }
        return m
    }
}
