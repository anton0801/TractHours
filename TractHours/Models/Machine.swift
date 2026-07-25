//
//  Machine.swift
//  TractHours
//
//  Root record: one piece of machinery tracked by engine-hours. Everything
//  else (shifts, service, implements, fuel, downtime, checks) hangs off it.
//
//  The hour meter is a composition, not a single number:
//
//      current = baseHours + Σ shifts ± Σ meter corrections
//
//  `baseHours` is the reading the meter showed when the machine was set up. It
//  is editable only until the first shift is logged — after that, editing it
//  would silently move every service item's `lastDoneHrs` reference point, so
//  drift is reconciled through a dated MeterCorrection instead.
//

import Foundation

struct Machine: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String = ""
    var type: MachineType = .tractor
    var fuelType: FuelType = .diesel
    var fuelUnit: FuelUnit = .litre
    var usageProfile: UsageProfile = .standard
    var useFrequency: UseFrequency = .daily

    /// Hour-meter reading recorded when the machine was set up in the app.
    var baseHours: Double = 0
    /// Tolerance (hours) before due — how early "due soon" lights up.
    var tolerance: Double = 15
    /// Tank / typical fuel use per fill (informational).
    var tankSize: Double = 0
    /// Operator hourly rate used to cost downtime.
    var downtimeRate: Double = 0

    var priority: Priority = .normal
    var status: MachineStatus = .active
    var createdAt: Date = Date()
    /// File name in PhotoStore. The bytes never travel in the state JSON.
    var photoFile: String? = nil
    var notes: String = ""

    // Collections
    var shifts: [ShiftLog] = []
    var serviceItems: [ServiceItem] = []
    var serviceRecords: [ServiceRecord] = []
    var implements: [Implement] = []
    var fuelEntries: [FuelEntry] = []
    var downtime: [DowntimeEntry] = []
    var dailyChecks: [DailyCheck] = []
    var corrections: [MeterCorrection] = []
    var seasonal: Seasonal = Seasonal()
    var approval: Approval = Approval()

    // MARK: - Meter composition

    /// Hours logged as shifts since setup.
    var loggedHours: Double {
        shifts.reduce(0) { $0 + $1.hours }
    }

    /// Net adjustment from all reconciliations against the physical meter.
    var correctionHours: Double {
        corrections.reduce(0) { $0 + $1.delta }
    }

    /// What the app believes the meter reads right now.
    var currentHours: Double {
        baseHours + loggedHours + correctionHours
    }

    /// Once a shift exists, service history is anchored to the old base, so the
    /// base becomes read-only and drift is fixed with a correction instead.
    var isBaseLocked: Bool { !shifts.isEmpty }

    var displayTitle: String {
        title.isEmpty ? "Untitled machine" : title
    }
}
