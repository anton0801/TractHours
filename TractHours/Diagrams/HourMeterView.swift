//
//  HourMeterView.swift
//  TractHours
//
//  The app's central instrument: an hour-meter dial with a service arc, a
//  needle and a compressed digital readout in a recessed window.
//
//  Dynamic Type: the whole instrument scales as one unit rather than letting
//  its text outgrow its face. `@ScaledMetric` drives the diameter and every
//  interior measurement is a fraction of it, so at XL the dial and its digits
//  grow together and stay legible. Growth is capped at 1.5× so the instrument
//  can never push past the card that holds it.
//

import SwiftUI

struct HourMeterView: View {
    let hours: Double
    var intervalProgress: Double = 0    // 0..1 through current service interval
    var size: CGFloat = 180
    var caption: String = "ENGINE HOURS"

    @State private var animatedProgress: Double = 0
    @ScaledMetric(relativeTo: .largeTitle) private var typeScale: CGFloat = 1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Diameter after Dynamic Type, capped so the dial stays inside its card.
    private var dim: CGFloat { size * min(max(typeScale, 1), 1.5) }

    var body: some View {
        ZStack {
            Circle().fill(Theme.dialGradient)
            Circle().stroke(Theme.border, lineWidth: 1)

            // Service progress arc
            Circle()
                .trim(from: 0, to: CGFloat(min(1, animatedProgress) * 0.78))
                .stroke(progressColor, style: StrokeStyle(lineWidth: dim * 0.055, lineCap: .butt))
                .rotationEffect(.degrees(126))
                .padding(dim * 0.05)

            // The meter scale: a major tick every fifth, exactly as elsewhere.
            ForEach(0..<40, id: \.self) { i in
                let major = i % 5 == 0
                Rectangle()
                    .fill(major ? Theme.textSecondary.opacity(0.7) : Theme.textSecondary.opacity(0.3))
                    .frame(width: 1, height: dim * (major ? 0.055 : 0.03))
                    .offset(y: -dim * 0.40)
                    .rotationEffect(.degrees(Double(i) / 40 * 360))
            }

            // Recessed readout window
            VStack(spacing: 1) {
                Text(Formatters.hours(hours))
                    .font(.system(size: dim * 0.19, weight: .heavy, design: .monospaced).monospacedDigit())
                    .foregroundColor(Theme.primary)
                    .lineLimit(1).minimumScaleFactor(0.5)
                Text(caption)
                    .font(.system(size: dim * 0.048, weight: .semibold, design: .monospaced))
                    .tracking(1.2)
                    .foregroundColor(Theme.textSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, dim * 0.07)
            .padding(.vertical, dim * 0.04)
            .background(Theme.well)
            .clipShape(RoundedRectangle(cornerRadius: Instrument.tag, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Instrument.tag, style: .continuous)
                    .stroke(Theme.border, lineWidth: 1)
            )

            // Pointer. It rides the scale near the rim rather than sweeping out
            // of the centre, so it can never cross the readout window.
            Capsule()
                .fill(Theme.farm)
                .frame(width: dim * 0.028, height: dim * 0.105)
                .overlay(Capsule().stroke(Theme.bgDepth.opacity(0.35), lineWidth: 1))
                .offset(y: -dim * 0.335)
                .rotationEffect(.degrees(needleAngle))
        }
        .frame(width: dim, height: dim)
        .onAppear {
            withAnimation(Motion.sweep(reduceMotion: reduceMotion)) { animatedProgress = intervalProgress }
        }
        .onChange(of: intervalProgress) { newValue in
            withAnimation(Motion.sweep(reduceMotion: reduceMotion)) { animatedProgress = newValue }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(caption.lowercased()) \(Formatters.hours(hours))")
    }

    private var needleAngle: Double {
        -126 + min(1, animatedProgress) * 0.78 * 360
    }

    private var progressColor: Color {
        if intervalProgress >= 1 { return Theme.serviceDue }
        if intervalProgress >= 0.85 { return Theme.statusSoon }
        return Theme.primary
    }
}
