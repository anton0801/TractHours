//
//  DueTrackerView.swift
//  TractHours
//
//  Screen 04. The hour-based due tracker: nearest service by hours, "soon" and
//  "overdue" on view, with a projected calendar date from the usage rate.
//

import SwiftUI

struct DueTrackerView: View {
    @EnvironmentObject var store: MachineStore
    let machineID: UUID

    @State private var toast = ToastState()

    private var machine: Machine { store.machines.first(where: { $0.id == machineID }) ?? Machine() }

    var body: some View {
        let summary = ServiceDueEngine.summary(for: machine)
        return DetailScaffold("Hour-based Due", subtitle: machine.displayTitle, accent: Theme.serviceDue) {
            // Headline
            THCard(ticks: true) {
                AdaptiveStack(spacing: 16, verticalAlignment: .top) {
                    if let nearest = summary.nearest {
                        ServiceGaugeView(result: nearest, size: 104)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(nearest.name).font(.thHeadline()).foregroundColor(Theme.title).lineLimit(2)
                            Text(nearest.status.label).font(.thBody()).foregroundColor(nearest.status.color)
                            Text("Next at \(Formatters.trim(nearest.nextDueHrs))h · now \(Formatters.trim(machine.currentHours))h")
                                .font(.thCaption()).foregroundColor(Theme.textSecondary)
                            if let d = nearest.projectedDate {
                                Text("Projected \(Formatters.shortDate(d)) (\(Formatters.relativeDays(d)))")
                                    .font(.thCaption()).foregroundColor(Theme.textSecondary)
                            }
                        }
                        Spacer()
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("No service items yet").font(.thHeadline()).foregroundColor(Theme.title)
                            Text("Add intervals in Service by Hours.").font(.thCaption()).foregroundColor(Theme.textSecondary)
                        }
                        Spacer()
                    }
                }
            }

            AdaptiveStack(spacing: 10) {
                MetricTile(title: "Overdue", value: "\(summary.overdueCount)", accent: summary.overdueCount > 0 ? Theme.serviceDue : Theme.statusOK, systemImage: "exclamationmark.octagon.fill")
                MetricTile(title: "Due soon", value: "\(summary.soonCount)", accent: summary.soonCount > 0 ? Theme.statusSoon : Theme.statusOK, systemImage: "clock.badge.exclamationmark.fill")
                MetricTile(title: "Health", value: "\(summary.healthPercent)%", accent: Theme.primary, systemImage: "heart.fill")
            }

            if summary.results.isEmpty {
                EmptyStateCard(icon: "wrench.and.screwdriver.fill", title: "Nothing scheduled",
                               message: "Set service intervals to see what's due by hours.")
                NavRow(icon: "slider.horizontal.3", title: "Set Service Intervals", accent: Theme.primary) {
                    ServiceByHoursView(machineID: machineID)
                }
            } else {
                SectionHeader(title: "All items by urgency", systemImage: "list.number")
                ForEach(summary.results) { r in
                    dueRow(r)
                }
            }

            NavRow(icon: "gearshape.2.fill", title: "Open Implements",
                   subtitle: "Attachments and their service", accent: Theme.farm) {
                ImplementsView(machineID: machineID)
            }
        }
        .toast($toast)
    }

    private func dueRow(_ r: ServiceDueResult) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(r.status.color.opacity(0.16)).frame(width: 40, height: 40)
                Image(systemName: r.status.icon).font(.thText(16, .bold)).foregroundColor(r.status.color)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(r.name).font(.thBody()).foregroundColor(Theme.body).lineLimit(1)
                // progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Instrument.tagShape().fill(Theme.panel).frame(height: 6)
                        Instrument.tagShape().fill(r.status.color).frame(width: max(6, geo.size.width * CGFloat(min(1, r.progress))), height: 6)
                    }
                }
                .frame(height: 6)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(r.hoursLeft < 0 ? "\(Formatters.trim(abs(r.hoursLeft)))h over" : "\(Formatters.trim(r.hoursLeft))h")
                    .font(.thText(14, .heavy)).foregroundColor(r.status.color)
                if let d = r.projectedDate {
                    Text(Formatters.relativeDays(d)).font(.thText(10, .medium)).foregroundColor(Theme.textSecondary)
                }
            }
        }
        .panelSurface(padding: 12)
    }
}
