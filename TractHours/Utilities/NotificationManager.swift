//
//  NotificationManager.swift
//  TractHours
//
//  Thin wrapper over UNUserNotificationCenter for real local reminders:
//  service-due (by hours), greasing, pre-start inspection, and log-hours nudges.
//
//  Permission timing: the system prompt is only ever raised from `ensureAuthorized`,
//  and that is only called at the moment the user creates or enables a reminder,
//  or turns the master switch on in Settings. Launching the app, skipping
//  onboarding or opening the Reminders screen never asks for anything.
//

import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    /// Raises the system prompt only if the user has never answered it; otherwise
    /// reports the standing answer without showing anything.
    func ensureAuthorized(_ completion: @escaping (Bool) -> Void) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    DispatchQueue.main.async { completion(granted) }
                }
            case .denied:
                DispatchQueue.main.async { completion(false) }
            default:
                DispatchQueue.main.async { completion(true) }
            }
        }
    }

    func schedule(_ reminder: ReminderItem) {
        guard reminder.enabled else { return }
        let center = UNUserNotificationCenter.current()

        let content = UNMutableNotificationContent()
        content.title = reminder.kind.label
        var body = reminder.note.isEmpty ? "Tract Hours reminder" : reminder.note
        if !reminder.machineTitle.isEmpty {
            body = "\(reminder.machineTitle) — \(body)"
        }
        content.body = body
        content.sound = .default

        let cal = Calendar.current
        let comps: DateComponents
        let repeats: Bool
        switch reminder.repeatRule {
        case .none:
            comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            repeats = false
        case .daily:
            comps = cal.dateComponents([.hour, .minute], from: reminder.date)
            repeats = true
        case .weekly:
            comps = cal.dateComponents([.weekday, .hour, .minute], from: reminder.date)
            repeats = true
        case .monthly:
            comps = cal.dateComponents([.day, .hour, .minute], from: reminder.date)
            repeats = true
        }

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: repeats)
        let request = UNNotificationRequest(identifier: reminder.notificationID, content: content, trigger: trigger)
        center.add(request, withCompletionHandler: nil)
    }

    func cancel(_ reminder: ReminderItem) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [reminder.notificationID])
    }

    func reschedule(_ reminder: ReminderItem) {
        cancel(reminder)
        schedule(reminder)
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    func pendingCount(_ completion: @escaping (Int) -> Void) {
        UNUserNotificationCenter.current().getPendingNotificationRequests { reqs in
            DispatchQueue.main.async { completion(reqs.count) }
        }
    }
}
