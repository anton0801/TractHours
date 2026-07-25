//
//  SupportModels.swift
//  TractHours
//
//  Nested Codable value types that hang off a Machine, plus the standalone
//  ReminderItem. All are simple structs with UUID ids for ForEach stability.
//

import Foundation

// MARK: - Shift hours log

struct ShiftLog: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var hours: Double = 0          // engine hours added this shift
    var task: String = ""          // e.g. "Ploughing north field"
    var date: Date = Date()
}

// MARK: - Service interval item (in hours)

struct ServiceItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String = ""          // e.g. "Engine oil & filter"
    var intervalHrs: Double = 250  // service every N hours
    var lastDoneHrs: Double = 0    // machine hours at last service
    var notes: String = ""
}

// MARK: - Completed service record

struct ServiceRecord: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var itemName: String = ""
    var atHours: Double = 0        // machine hours when performed
    var parts: String = ""
    var cost: Double = 0
    var date: Date = Date()
}

// MARK: - Implement / attachment

struct Implement: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String = ""          // e.g. "Rotary tiller"
    var usesPTO: Bool = false
    var maintenance: String = ""   // greasing / blades / driveline
    var lastGreasedHrs: Double = 0
    var greaseIntervalHrs: Double = 50
    var notes: String = ""
}

// MARK: - Fuel entry

struct FuelEntry: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var amount: Double = 0         // volume added
    var pricePerUnit: Double = 0
    var atHours: Double = 0        // meter reading at fill
    var date: Date = Date()

    var cost: Double { amount * pricePerUnit }
}

// MARK: - Downtime / repair

struct DowntimeEntry: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var breakdown: String = ""
    var downtimeHrs: Double = 0    // hours the machine was out of service
    var repairCost: Double = 0
    var date: Date = Date()
    var resolved: Bool = true
    var notes: String = ""
}

// MARK: - Daily grease + pre-start check

struct DailyCheck: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var date: Date = Date()
    var greaseDone: Bool = false
    var oilOK: Bool = false
    var coolantOK: Bool = false
    var tyresOK: Bool = false
    var hydraulicsOK: Bool = false
    var notes: String = ""

    var completedCount: Int {
        [greaseDone, oilOK, coolantOK, tyresOK, hydraulicsOK].filter { $0 }.count
    }
    var total: Int { 5 }
    var ratio: Double { total == 0 ? 0 : Double(completedCount) / Double(total) }
}

// MARK: - Meter correction
//
// A real hour meter drifts away from the sum of logged shifts — shifts get
// forgotten, or the machine runs while someone else is on it. The user reads
// the physical meter, the app records the signed difference, and every hours
// figure from then on includes it. History is never rewritten.

struct MeterCorrection: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var date: Date = Date()
    /// What the physical hour meter actually showed.
    var observedHours: Double = 0
    /// observedHours − what the app computed at that moment. Signed.
    var delta: Double = 0
    var reason: String = ""
}

// MARK: - Seasonal use / storage

struct Seasonal: Codable, Hashable {
    var busySeason: String = ""
    var winterStorage: Bool = false
    var prep: String = ""
    var notes: String = ""
}

// MARK: - Period sign-off / approval

struct Approval: Codable, Hashable {
    var reviewer: String = ""
    var result: String = ""
    var comment: String = ""
    var signature: Data? = nil     // PNG of finger signature
    var date: Date? = nil
    var approved: Bool { date != nil }
}

// MARK: - Reminder

struct ReminderItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var kind: ReminderKind = .serviceDue
    var machineID: UUID? = nil
    var machineTitle: String = ""
    var date: Date = Date()
    var repeatRule: RepeatRule = .none
    var enabled: Bool = true
    var note: String = ""

    var notificationID: String { "tracthours.reminder.\(id.uuidString)" }
}
