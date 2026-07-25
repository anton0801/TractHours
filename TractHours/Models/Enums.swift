//
//  Enums.swift
//  TractHours
//
//  All enumerations used across the app. Every enum is Codable + CaseIterable
//  where useful so it round-trips through JSON and drives pickers/chips.
//

import SwiftUI

// MARK: - Machine type

enum MachineType: String, Codable, CaseIterable, Identifiable {
    case tractor
    case loaderSkid
    case mowerOther

    var id: String { rawValue }
    var label: String {
        switch self {
        case .tractor: return "Tractor"
        case .loaderSkid: return "Loader / Skid"
        case .mowerOther: return "Mower / Other"
        }
    }
    var icon: String {
        switch self {
        case .tractor: return "car.fill"
        case .loaderSkid: return "cube.box.fill"
        case .mowerOther: return "scissors"
        }
    }
    /// Sensible default service interval (hours) for this class.
    var defaultServiceInterval: Double {
        switch self {
        case .tractor: return 250
        case .loaderSkid: return 200
        case .mowerOther: return 100
        }
    }
}

// MARK: - Fuel

enum FuelType: String, Codable, CaseIterable, Identifiable {
    case diesel, petrol, other
    var id: String { rawValue }
    var label: String {
        switch self {
        case .diesel: return "Diesel"
        case .petrol: return "Petrol"
        case .other: return "Other"
        }
    }
    var icon: String {
        switch self {
        case .diesel: return "fuelpump.fill"
        case .petrol: return "fuelpump"
        case .other: return "drop.fill"
        }
    }
}

// MARK: - Usage profile (load severity → default view)

enum UsageProfile: String, Codable, CaseIterable, Identifiable {
    case standard, heavy, light
    var id: String { rawValue }
    var label: String {
        switch self {
        case .standard: return "Standard"
        case .heavy: return "Heavy"
        case .light: return "Light"
        }
    }
    /// Multiplier applied to service intervals — heavy work shortens intervals.
    var intervalFactor: Double {
        switch self {
        case .standard: return 1.0
        case .heavy: return 0.75
        case .light: return 1.25
        }
    }
    /// Rough hours/day when there are no logged shifts yet (projection fallback).
    var assumedHoursPerDay: Double {
        switch self {
        case .standard: return 4
        case .heavy: return 7
        case .light: return 2
        }
    }
}

// MARK: - Use frequency (onboarding)

enum UseFrequency: String, Codable, CaseIterable, Identifiable {
    case daily, weekly, seasonal
    var id: String { rawValue }
    var label: String {
        switch self {
        case .daily: return "Daily"
        case .weekly: return "Weekly"
        case .seasonal: return "Seasonal"
        }
    }
}

// MARK: - Priority

enum Priority: String, Codable, CaseIterable, Identifiable {
    case low, normal, high
    var id: String { rawValue }
    var label: String {
        switch self {
        case .low: return "Low"
        case .normal: return "Normal"
        case .high: return "High"
        }
    }
    var color: Color {
        switch self {
        case .low: return Theme.textSecondary
        case .normal: return Theme.primary
        case .high: return Theme.statusDefect
        }
    }
}

// MARK: - Machine operating status

enum MachineStatus: String, Codable, CaseIterable, Identifiable {
    case active, idle, down, stored

    var id: String { rawValue }
    var label: String {
        switch self {
        case .active: return "Active"
        case .idle: return "Idle"
        case .down: return "Down"
        case .stored: return "Stored"
        }
    }
    var color: Color {
        switch self {
        case .active: return Theme.statusOK
        case .idle: return Theme.statusWork
        case .down: return Theme.statusDefect
        case .stored: return Theme.textSecondary
        }
    }
    var icon: String {
        switch self {
        case .active: return "bolt.fill"
        case .idle: return "pause.circle.fill"
        case .down: return "exclamationmark.triangle.fill"
        case .stored: return "archivebox.fill"
        }
    }
}

// MARK: - Service due status (computed)

enum ServiceStatus: String, Codable {
    case ok, soon, overdue, done

    var label: String {
        switch self {
        case .ok: return "OK"
        case .soon: return "Due soon"
        case .overdue: return "Overdue"
        case .done: return "Done"
        }
    }
    var color: Color {
        switch self {
        case .ok: return Theme.statusOK
        case .soon: return Theme.statusSoon
        case .overdue: return Theme.statusDefect
        case .done: return Theme.done
        }
    }
    var icon: String {
        switch self {
        case .ok: return "checkmark.circle.fill"
        case .soon: return "clock.badge.exclamationmark.fill"
        case .overdue: return "exclamationmark.octagon.fill"
        case .done: return "checkmark.seal.fill"
        }
    }
}

// MARK: - Reminders

enum ReminderKind: String, Codable, CaseIterable, Identifiable {
    case serviceDue, grease, preStart, logHours

    var id: String { rawValue }
    var label: String {
        switch self {
        case .serviceDue: return "Service due (hours)"
        case .grease: return "Grease the joints"
        case .preStart: return "Pre-start inspection"
        case .logHours: return "Log the shift hours"
        }
    }
    var icon: String {
        switch self {
        case .serviceDue: return "wrench.and.screwdriver.fill"
        case .grease: return "drop.triangle.fill"
        case .preStart: return "checklist"
        case .logHours: return "gauge.with.needle"
        }
    }
    var color: Color {
        switch self {
        case .serviceDue: return Theme.statusDefect
        case .grease: return Theme.farm
        case .preStart: return Theme.primary
        case .logHours: return Theme.primary
        }
    }
}

enum RepeatRule: String, Codable, CaseIterable, Identifiable {
    case none, daily, weekly, monthly
    var id: String { rawValue }
    var label: String {
        switch self {
        case .none: return "Once"
        case .daily: return "Daily"
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        }
    }
}

// MARK: - App theme mode

enum AppThemeMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - Units label (fuel volume)

enum FuelUnit: String, Codable, CaseIterable, Identifiable {
    case litre, gallon
    var id: String { rawValue }
    var label: String {
        switch self {
        case .litre: return "Litres"
        case .gallon: return "Gallons"
        }
    }
    var short: String {
        switch self {
        case .litre: return "L"
        case .gallon: return "gal"
        }
    }
}
