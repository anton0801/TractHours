//
//  AppState.swift
//  TractHours
//
//  App-wide preferences (theme, units, currency, defaults) as an
//  EnvironmentObject. Backed by @AppStorage so everything persists across
//  launches. Default appearance is dark to match the instrument-panel theme.
//

import SwiftUI
import Combine

final class AppState: ObservableObject {
    @AppStorage("themeMode") var themeModeRaw: String = AppThemeMode.dark.rawValue {
        didSet { objectWillChange.send() }
    }
    @AppStorage("currency") var currency: String = "£" {
        didSet { objectWillChange.send() }
    }
    @AppStorage("fuelUnit") var fuelUnitRaw: String = FuelUnit.litre.rawValue {
        didSet { objectWillChange.send() }
    }
    @AppStorage("defaultMachineType") var defaultMachineTypeRaw: String = MachineType.tractor.rawValue {
        didSet { objectWillChange.send() }
    }
    @AppStorage("defaultUsage") var defaultUsageRaw: String = UsageProfile.standard.rawValue {
        didSet { objectWillChange.send() }
    }
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = true {
        didSet { objectWillChange.send() }
    }
    @AppStorage("hapticsEnabled") var hapticsEnabled: Bool = true {
        didSet { objectWillChange.send() }
    }

    // MARK: - Typed accessors

    var themeMode: AppThemeMode {
        get { AppThemeMode(rawValue: themeModeRaw) ?? .dark }
        set { themeModeRaw = newValue.rawValue }
    }
    var fuelUnit: FuelUnit {
        get { FuelUnit(rawValue: fuelUnitRaw) ?? .litre }
        set { fuelUnitRaw = newValue.rawValue }
    }
    var defaultMachineType: MachineType {
        get { MachineType(rawValue: defaultMachineTypeRaw) ?? .tractor }
        set { defaultMachineTypeRaw = newValue.rawValue }
    }
    var defaultUsage: UsageProfile {
        get { UsageProfile(rawValue: defaultUsageRaw) ?? .standard }
        set { defaultUsageRaw = newValue.rawValue }
    }

    var colorScheme: ColorScheme? { themeMode.colorScheme }
}
