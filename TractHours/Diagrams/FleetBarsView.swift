//
//  FleetBarsView.swift
//  TractHours
//
//  Horizontal comparison bars of engine hours across the fleet. The busiest
//  machine's bar is full-width; others scale relative to it.
//

import SwiftUI

struct FleetBarsView: View {
    let bars: [FleetBar]

    var body: some View {
        VStack(spacing: 12) {
            ForEach(bars) { bar in
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Circle().fill(bar.status.color).frame(width: 8, height: 8)
                        Text(bar.title).font(.thText(13, .semibold)).foregroundColor(Theme.body).lineLimit(1)
                        Spacer()
                        Text(Formatters.hoursUnit(bar.hours)).font(.thFigure(13, .heavy)).foregroundColor(Theme.primary)
                    }
                    GeometryReader { geo in
                        let w = geo.size.width
                        ZStack(alignment: .leading) {
                            Instrument.tagShape().fill(Theme.panel).frame(height: 10)
                            Instrument.tagShape().fill(Theme.amberGradient)
                                .frame(width: max(10, w * CGFloat(bar.fraction)), height: 10)
                        }
                    }
                    .frame(height: 10)
                }
            }
            if bars.isEmpty {
                Text("No machines to compare yet.")
                    .font(.thCaption()).foregroundColor(Theme.textSecondary)
            }
        }
    }
}
