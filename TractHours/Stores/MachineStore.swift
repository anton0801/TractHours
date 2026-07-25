//
//  MachineStore.swift
//  TractHours
//
//  Single source of truth for all machines + reminders. Persists to
//  UserDefaults as JSON (key "tracthours.state.v1"), autosaving on any change
//  with a small debounce. MVVM: Views bind to this ObservableObject.
//

import SwiftUI
import Combine

struct PersistedState: Codable {
    var machines: [Machine]
    var reminders: [ReminderItem]
}

final class MachineStore: ObservableObject {
    @Published var machines: [Machine] = []
    @Published var reminders: [ReminderItem] = []
    @Published var selectedMachineID: UUID?

    private let key = "tracthours.state.v1"
    private var saveCancellable: AnyCancellable?
    private var isLoading = false

    init() {
        load()
        saveCancellable = objectWillChange
            .debounce(for: .milliseconds(400), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.save() }
    }

    // MARK: - Selection

    var selectedMachine: Machine? {
        guard let id = selectedMachineID else { return machines.first }
        return machines.first(where: { $0.id == id }) ?? machines.first
    }

    func binding(for id: UUID) -> Binding<Machine> {
        Binding(
            get: { self.machines.first(where: { $0.id == id }) ?? Machine() },
            set: { newValue in
                if let idx = self.machines.firstIndex(where: { $0.id == id }) {
                    self.machines[idx] = newValue
                }
            })
    }

    // MARK: - CRUD

    @discardableResult
    func addMachine(_ machine: Machine = Machine()) -> Machine {
        machines.insert(machine, at: 0)
        selectedMachineID = machine.id
        return machine
    }

    func update(_ machine: Machine) {
        if let idx = machines.firstIndex(where: { $0.id == machine.id }) {
            machines[idx] = machine
        }
    }

    func delete(_ machine: Machine) {
        PhotoStore.delete(machine.photoFile)
        machines.removeAll { $0.id == machine.id }
        for r in reminders where r.machineID == machine.id { NotificationManager.shared.cancel(r) }
        reminders.removeAll { $0.machineID == machine.id }
        if selectedMachineID == machine.id { selectedMachineID = machines.first?.id }
    }

    func delete(at offsets: IndexSet) {
        let doomed = offsets.map { machines[$0] }
        machines.remove(atOffsets: offsets)
        for m in doomed {
            PhotoStore.delete(m.photoFile)
            for r in reminders where r.machineID == m.id { NotificationManager.shared.cancel(r) }
            reminders.removeAll { $0.machineID == m.id }
            if selectedMachineID == m.id { selectedMachineID = machines.first?.id }
        }
    }

    @discardableResult
    func duplicate(_ machine: Machine) -> Machine {
        var copy = machine
        copy.id = UUID()
        copy.title = machine.displayTitle + " (copy)"
        copy.createdAt = Date()
        copy.approval = Approval()
        // Give the copy its own file so deleting either machine can't blank the
        // other's photo.
        if let source = machine.photoFile,
           let data = try? Data(contentsOf: PhotoStore.url(for: source)) {
            copy.photoFile = PhotoStore.save(data)
        } else {
            copy.photoFile = nil
        }
        if let idx = machines.firstIndex(where: { $0.id == machine.id }) {
            machines.insert(copy, at: idx + 1)
        } else {
            machines.append(copy)
        }
        selectedMachineID = copy.id
        return copy
    }

    // MARK: - Photos

    /// Attaches (or replaces) a machine photo, deleting the file it displaces.
    func setPhoto(_ image: UIImage?, for machineID: UUID) {
        guard let idx = machines.firstIndex(where: { $0.id == machineID }) else { return }
        let previous = machines[idx].photoFile
        if let image = image {
            guard let file = PhotoStore.store(image) else { return }
            machines[idx].photoFile = file
        } else {
            machines[idx].photoFile = nil
        }
        if previous != machines[idx].photoFile { PhotoStore.delete(previous) }
    }

    // MARK: - Meter corrections

    /// Records what the physical meter reads and folds the difference into the
    /// running total. Returns the signed delta that was applied.
    @discardableResult
    func correctMeter(to observed: Double, reason: String, for machineID: UUID) -> Double {
        guard let idx = machines.firstIndex(where: { $0.id == machineID }) else { return 0 }
        let delta = observed - machines[idx].currentHours
        let correction = MeterCorrection(date: Date(), observedHours: observed,
                                         delta: delta, reason: reason)
        machines[idx].corrections.insert(correction, at: 0)
        return delta
    }

    func removeCorrection(_ correction: MeterCorrection, from machineID: UUID) {
        guard let idx = machines.firstIndex(where: { $0.id == machineID }) else { return }
        machines[idx].corrections.removeAll { $0.id == correction.id }
    }

    // MARK: - Sub-record helpers (mutate + persist through @Published)

    func addShift(_ shift: ShiftLog, to machineID: UUID) {
        guard let idx = machines.firstIndex(where: { $0.id == machineID }) else { return }
        machines[idx].shifts.insert(shift, at: 0)
    }

    func addServiceItem(_ item: ServiceItem, to machineID: UUID) {
        guard let idx = machines.firstIndex(where: { $0.id == machineID }) else { return }
        machines[idx].serviceItems.append(item)
    }

    func addServiceRecord(_ record: ServiceRecord, to machineID: UUID, resetItemNamed name: String) {
        guard let idx = machines.firstIndex(where: { $0.id == machineID }) else { return }
        machines[idx].serviceRecords.insert(record, at: 0)
        // Reset the matching interval item's "last done" to the completed hours.
        if let si = machines[idx].serviceItems.firstIndex(where: { $0.name == name }) {
            machines[idx].serviceItems[si].lastDoneHrs = record.atHours
        }
    }

    func addImplement(_ implement: Implement, to machineID: UUID) {
        guard let idx = machines.firstIndex(where: { $0.id == machineID }) else { return }
        machines[idx].implements.append(implement)
    }

    func addFuel(_ entry: FuelEntry, to machineID: UUID) {
        guard let idx = machines.firstIndex(where: { $0.id == machineID }) else { return }
        machines[idx].fuelEntries.insert(entry, at: 0)
    }

    func addDowntime(_ entry: DowntimeEntry, to machineID: UUID) {
        guard let idx = machines.firstIndex(where: { $0.id == machineID }) else { return }
        machines[idx].downtime.insert(entry, at: 0)
    }

    func addDailyCheck(_ check: DailyCheck, to machineID: UUID) {
        guard let idx = machines.firstIndex(where: { $0.id == machineID }) else { return }
        machines[idx].dailyChecks.insert(check, at: 0)
    }

    // MARK: - Reminders

    /// Creating a reminder is the moment permission is actually needed — this is
    /// the only path (with the Settings master switch) that can raise the prompt.
    /// `granted` reports whether the reminder will really fire.
    func addReminder(_ reminder: ReminderItem, granted: ((Bool) -> Void)? = nil) {
        reminders.insert(reminder, at: 0)
        guard reminder.enabled else { granted?(true); return }
        NotificationManager.shared.ensureAuthorized { ok in
            if ok { NotificationManager.shared.schedule(reminder) }
            granted?(ok)
        }
    }

    func deleteReminder(_ reminder: ReminderItem) {
        reminders.removeAll { $0.id == reminder.id }
        NotificationManager.shared.cancel(reminder)
    }

    func toggleReminder(_ reminder: ReminderItem) {
        guard let idx = reminders.firstIndex(where: { $0.id == reminder.id }) else { return }
        reminders[idx].enabled.toggle()
        let updated = reminders[idx]
        if updated.enabled {
            NotificationManager.shared.ensureAuthorized { ok in
                if ok { NotificationManager.shared.schedule(updated) }
            }
        } else {
            NotificationManager.shared.cancel(updated)
        }
    }

    func rescheduleAllReminders() {
        for r in reminders where r.enabled { NotificationManager.shared.reschedule(r) }
    }

    // MARK: - Clear

    func clearAll() {
        for m in machines { PhotoStore.delete(m.photoFile) }
        machines = []
        reminders = []
        selectedMachineID = nil
        NotificationManager.shared.cancelAll()
        PhotoStore.prune(keeping: [])
    }

    // MARK: - Persistence

    private func save() {
        guard !isLoading else { return }
        let state = PersistedState(machines: machines, reminders: reminders)
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        isLoading = true
        defer { isLoading = false }
        guard let data = UserDefaults.standard.data(forKey: key),
              let state = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            PhotoStore.prune(keeping: [])
            return
        }
        machines = state.machines
        reminders = state.reminders
        selectedMachineID = machines.first?.id

        migrateLegacyPhotos(from: data)
        PhotoStore.prune(keeping: Set(machines.compactMap { $0.photoFile }))
    }

    /// v1 stored the JPEG inline as `photo` on each machine. Lift any blob we
    /// still find onto disk once; the next save drops the key for good because
    /// `Machine` no longer has it.
    private func migrateLegacyPhotos(from data: Data) {
        struct LegacyMachine: Decodable {
            let id: UUID
            /// Reads the old inline blob. `Machine` itself no longer has this
            /// field at all — only this one-shot decoder knows the old key.
            let blob: Data?
            enum CodingKeys: String, CodingKey {
                case id
                case blob = "photo"
            }
        }
        struct LegacyState: Decodable {
            let machines: [LegacyMachine]
        }
        guard let legacy = try? JSONDecoder().decode(LegacyState.self, from: data) else { return }

        var migrated = false
        for entry in legacy.machines {
            guard let blob = entry.blob, !blob.isEmpty,
                  let idx = machines.firstIndex(where: { $0.id == entry.id }),
                  machines[idx].photoFile == nil,
                  let file = PhotoStore.save(blob) else { continue }
            machines[idx].photoFile = file
            migrated = true
        }
        // Force the blob-free shape out to disk immediately rather than waiting
        // for the next user edit to trigger the debounced autosave.
        if migrated {
            isLoading = false
            save()
            isLoading = true
        }
    }
}
