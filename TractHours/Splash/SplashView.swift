//
//  SplashView.swift
//  TractHours
//
//  Construction: SEAMLESS LOOP. There are no phases and no beat structure —
//  a single TimelineView clock drives everything as a continuous function of
//  elapsed time, so the scene has no seam and no "act one / act two" shape.
//
//  The motif is the machine's own hour meter:
//    · a mechanical counter drum whose right wheel rolls without stopping and
//      whose left wheels only turn as the wheel beside them completes,
//    · a needle breathing against its stop,
//    · the meter tick scale travelling past under the readout,
//    · the run lamp warming and cooling on the same slow sine.
//
//  Exit is this app's signature transition — the SHUTTER: the readout wells
//  close vertically, the way an instrument goes dark when the key is turned.
//
//  Lifetime: the whole sequence is one `.task`, so it is cancelled the moment
//  the view disappears. Nothing outlives the splash. Reduce Motion drops the
//  clock entirely and shows the settled dial.
//

import SwiftUI

struct SplashView: View {
    let onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var exiting = false

    /// Time on screen before the shutter starts, plus the shutter itself,
    /// stays under the 2.5s budget.
    private let holdSeconds: UInt64 = 2_150_000_000
    private let shutterSeconds: UInt64 = 320_000_000

    var body: some View {
        ZStack {
            Theme.bgDepth.ignoresSafeArea()

            if reduceMotion {
                meterPanel(t: 0)
            } else {
                TimelineView(.animation) { context in
                    meterPanel(t: context.date.timeIntervalSinceReferenceDate)
                }
            }
        }
        .task {
            try? await Task.sleep(nanoseconds: holdSeconds)
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.3)) { exiting = true }
            try? await Task.sleep(nanoseconds: shutterSeconds)
            guard !Task.isCancelled else { return }
            onFinished()
        }
    }

    // MARK: - The instrument

    private func meterPanel(t: TimeInterval) -> some View {
        // One slow sine drives every breathing element, so nothing beats
        // against anything else.
        let breath = sin(t * 1.5)
        let hours = 1240.0 + t.truncatingRemainder(dividingBy: 10_000) * 41

        return VStack(spacing: 26) {
            Spacer(minLength: 0)

            VStack(spacing: 14) {
                Text("ENGINE HOURS")
                    .font(.thStamp(11, .bold)).thLabelTracking()
                    .foregroundColor(Theme.textSecondary)

                counterDrum(hours: hours)

                // The texture, in motion: the meter scale travelling past.
                travellingScale(t: t)
                    .frame(height: 10)
                    .frame(maxWidth: 210)

                needle(breath: breath)
                    .frame(height: 46)
            }
            .padding(.vertical, 22)
            .padding(.horizontal, 26)
            .background(Theme.card)
            .clipShape(Instrument.panelShape())
            .overlay(Instrument.panelShape().stroke(Theme.border, lineWidth: 1))
            .overlay(alignment: .topTrailing) { runLamp(breath: breath) }
            // The shutter: the instrument closes on itself.
            .scaleEffect(x: 1, y: exiting ? 0.02 : 1, anchor: .center)
            .opacity(exiting ? 0 : 1)

            VStack(spacing: 6) {
                Text("TRACT HOURS")
                    .font(.thTitle1()).tracking(1)
                    .foregroundColor(Theme.title)
                Text("Run by hours, serviced on time.")
                    .font(.thCaption()).foregroundColor(Theme.textSecondary)
            }
            .opacity(exiting ? 0 : 1)

            Spacer(minLength: 0)

            Text("FARM & UTILITY MACHINERY")
                .font(.thStamp(10, .semibold)).thLabelTracking()
                .foregroundColor(Theme.textDisabled)
                .opacity(exiting ? 0 : 1)
                .padding(.bottom, 26)
        }
        .padding(.horizontal, 28)
        .readableColumn(420)
    }

    // MARK: - Mechanical counter
    //
    // Wheel 0 turns continuously; every wheel to its left only moves through
    // the last tenth of its neighbour's revolution, exactly like the real thing.

    private func counterDrum(hours: Double) -> some View {
        HStack(spacing: 3) {
            ForEach((0..<5).reversed(), id: \.self) { place in
                let position = hours / pow(10, Double(place))
                let digit = Int(floor(position).truncatingRemainder(dividingBy: 10))
                let fraction = position - floor(position)
                let roll = place == 0 ? fraction : (fraction > 0.9 ? (fraction - 0.9) / 0.1 : 0)
                digitWheel(digit: (digit + 10) % 10, roll: reduceMotion ? 0 : roll)
            }
        }
    }

    private func digitWheel(digit: Int, roll: Double) -> some View {
        let height: CGFloat = 46
        return ZStack {
            Text("\(digit)")
                .offset(y: -CGFloat(roll) * height)
            Text("\((digit + 1) % 10)")
                .offset(y: height - CGFloat(roll) * height)
        }
        .font(.thFigure(38, .heavy))
        .foregroundColor(Theme.primary)
        .frame(width: 30, height: height)
        .clipped()
        .background(Theme.well)
        .clipShape(Instrument.tagShape())
        .overlay(Instrument.tagShape().stroke(Theme.border, lineWidth: 1))
    }

    // MARK: - Travelling tick scale

    private func travellingScale(t: TimeInterval) -> some View {
        let spacing: CGFloat = 9
        let shift = reduceMotion ? 0 : CGFloat((t * 26).truncatingRemainder(dividingBy: Double(spacing * 5)))
        return GeometryReader { geo in
            let count = Int(geo.size.width / spacing) + 8
            HStack(alignment: .top, spacing: 0) {
                ForEach(0..<count, id: \.self) { i in
                    let major = i % 5 == 0
                    Rectangle()
                        .fill(major ? Theme.primary.opacity(0.7) : Theme.border)
                        .frame(width: 1, height: major ? 10 : 5)
                        .frame(width: spacing, alignment: .leading)
                }
            }
            .offset(x: -shift)
            .frame(width: geo.size.width, alignment: .leading)
            .clipped()
        }
    }

    // MARK: - Needle & lamp

    private func needle(breath: Double) -> some View {
        ZStack(alignment: .bottom) {
            Capsule()
                .fill(Theme.farm)
                .frame(width: 4, height: 40)
                .rotationEffect(.degrees(-24 + breath * 5), anchor: .bottom)
            Circle()
                .fill(Theme.primary)
                .frame(width: 13, height: 13)
                .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                .offset(y: 6)
        }
    }

    private func runLamp(breath: Double) -> some View {
        let warmth = 0.45 + 0.4 * (breath * 0.5 + 0.5)
        return Circle()
            .fill(Theme.primary.opacity(warmth))
            .frame(width: 9, height: 9)
            .overlay(Circle().stroke(Theme.primaryActive.opacity(0.6), lineWidth: 1))
            .padding(12)
    }
}
