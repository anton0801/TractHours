//
//  ServiceGaugeView.swift
//  TractHours
//
//  A compact arc gauge for a single service item: fills with the interval used,
//  turns amber "due soon" and red "overdue". Shows hours remaining in the middle.
//
//  This is also where the app's one celebration lives. Clearing a service item
//  that was overdue is rare and worth marking, so the arc sweeps back down into
//  the green and the needle settles once, with a success haptic. Everything the
//  user does dozens of times a day stays silent.
//
//  Dynamic Type: the gauge scales as a unit, capped at 1.5× like the hour meter.
//

import SwiftUI

struct ServiceGaugeView: View {
    let result: ServiceDueResult
    var size: CGFloat = 96
    /// Set true for a moment after an overdue item is cleared.
    var celebrating: Bool = false

    @State private var animated: Double = 0
    @State private var celebrated = false
    @ScaledMetric(relativeTo: .largeTitle) private var typeScale: CGFloat = 1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var dim: CGFloat { size * min(max(typeScale, 1), 1.5) }
    private var ringColor: Color { celebrating ? Theme.done : result.status.color }

    var body: some View {
        ZStack {
            // Unfilled track. It has to read as machined track, not as a hole
            // punched in the card, so it sits a step above the well colour.
            Circle()
                .trim(from: 0, to: 0.75)
                .stroke(Theme.border, style: StrokeStyle(lineWidth: dim * 0.11, lineCap: .butt))
                .rotationEffect(.degrees(135))
            Circle()
                .trim(from: 0, to: CGFloat(min(1, animated) * 0.75))
                .stroke(ringColor, style: StrokeStyle(lineWidth: dim * 0.11, lineCap: .butt))
                .rotationEffect(.degrees(135))

            VStack(spacing: 0) {
                Text(hoursLeftText)
                    .font(.system(size: dim * 0.21, weight: .heavy, design: .monospaced).monospacedDigit())
                    .foregroundColor(ringColor)
                    .lineLimit(1).minimumScaleFactor(0.5)
                Text(celebrating ? "clear" : (result.status == .overdue ? "over" : "left"))
                    .font(.system(size: dim * 0.10, weight: .semibold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundColor(Theme.textSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, dim * 0.12)
        }
        .frame(width: dim, height: dim)
        .onAppear { withAnimation(Motion.sweep(reduceMotion: reduceMotion)) { animated = result.progress } }
        .onChange(of: result.progress) { p in
            withAnimation(Motion.sweep(reduceMotion: reduceMotion)) { animated = p }
        }
        .onChange(of: celebrating) { on in
            guard on, !celebrated else { return }
            celebrated = true
            // The sweep back into the green — deliberately slower than a normal
            // state change, because this one is meant to be watched.
            withAnimation(reduceMotion ? .easeInOut(duration: 0.3) : .easeInOut(duration: 0.75)) {
                animated = result.progress
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(result.name), \(hoursLeftText) hours \(result.status == .overdue ? "overdue" : "remaining")")
    }

    private var hoursLeftText: String {
        Formatters.trim(abs(result.hoursLeft))
    }
}
