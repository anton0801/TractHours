//
//  Theme.swift
//  TractHours
//
//  The instrument-panel design system. Amber hour-meter dominant with a farm
//  green accent on warm cream / graphite — the palette family is fixed.
//
//  Everything that makes this app *look* like itself and not like its siblings
//  lives here:
//
//    Type      SF compressed black for readouts, condensed bold for titles,
//              monospaced micro-labels. Never rounded, never serif. Every size
//              is bound to a Dynamic Type text style, so all text scales.
//    Shape     Instrument geometry: 14pt panels, 8pt recessed wells (concentric
//              with 6pt padding), 4pt tags. No capsules.
//    Elevation ONE strategy — engraved. Hairline borders + tonal fills, wells
//              cut into the panel with a top inner hairline. Zero drop shadows.
//              Glow exists only on a live/running indicator.
//    Motion    One spring, tuned heavy: response 0.34, damping 0.88. Machinery
//              settles, it does not bounce.
//    Texture   The hour-meter tick scale, repeated app-wide (see TickScale).
//

import SwiftUI

// MARK: - Hex helpers

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let r, g, b, a: Double
        switch cleaned.count {
        case 8:
            r = Double((value & 0xFF00_0000) >> 24) / 255.0
            g = Double((value & 0x00FF_0000) >> 16) / 255.0
            b = Double((value & 0x0000_FF00) >> 8) / 255.0
            a = Double(value & 0x0000_00FF) / 255.0
        default:
            r = Double((value & 0xFF0000) >> 16) / 255.0
            g = Double((value & 0x00FF00) >> 8) / 255.0
            b = Double(value & 0x0000FF) / 255.0
            a = 1.0
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

extension UIColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let r = CGFloat((value & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((value & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(value & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }

    /// Dynamic colour that resolves differently in light vs dark appearance.
    static func dynamic(light: String, dark: String) -> UIColor {
        UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        }
    }
}

// MARK: - Colour tokens

enum Theme {
    // Surfaces. Light is a warm workshop paper; dark is a graphite dash panel.
    static let bg = Color(UIColor.dynamic(light: "#F3EFE6", dark: "#14171B"))
    static let bgDepth = Color(UIColor.dynamic(light: "#E9E3D6", dark: "#0D0F13"))
    static let panel = Color(UIColor.dynamic(light: "#FBF8F1", dark: "#1D2126"))

    /// Card face — the raised part of the panel.
    static let card = Color(UIColor.dynamic(light: "#FFFDF8", dark: "#22262C"))
    /// Well face — cut *into* the panel, always a shade below `card`.
    static let well = Color(UIColor.dynamic(light: "#EDE7DA", dark: "#171A1F"))
    static let border = Color(UIColor.dynamic(light: "#DBD3C0", dark: "#333941"))
    /// The bright inner hairline that reads as a machined edge on a well.
    static let engraved = Color(UIColor.dynamic(light: "#FFFFFF", dark: "#3A414A"))
    static let divider = Color(UIColor.dynamic(light: "#E6DFCE", dark: "#292E35"))

    // Primary — the hour meter.
    static let primary = Color(hex: "#E89B2A")
    static let primaryActive = Color(hex: "#C87F16")
    static let primaryHi = Color(hex: "#FFBE55")

    // Farm green — implements and logged work.
    static let farm = Color(hex: "#6FA84A")
    static let farmHi = Color(hex: "#8FC169")

    // Secondary warm yellow — the "due soon" family.
    static let secondary = Color(hex: "#E0AE33")

    // Semantic
    static let hourMeter = Color(hex: "#E89B2A")
    static let implement = Color(hex: "#6FA84A")
    static let serviceDue = Color(hex: "#D9483F")
    static let done = Color(hex: "#4FB477")

    // Status
    static let statusOK = Color(hex: "#4FB477")
    static let statusWork = Color(hex: "#E89B2A")
    static let statusSoon = Color(hex: "#E0AE33")
    static let statusDefect = Color(hex: "#D9483F")

    // Text
    static let title = Color(UIColor.dynamic(light: "#211A0C", dark: "#F4F0E6"))
    static let body = Color(UIColor.dynamic(light: "#3A3120", dark: "#C7CCD4"))
    static let textSecondary = Color(UIColor.dynamic(light: "#6C6350", dark: "#8A9099"))
    static let textDisabled = Color(UIColor.dynamic(light: "#A69D87", dark: "#5A6069"))

    // Ink on filled surfaces
    static let onPrimary = Color(hex: "#1A1206")
    static let onFarm = Color(hex: "#0A2008")
    static let onDanger = Color.white

    /// The ONE permitted glow: a machine that is live/running right now.
    static let liveGlow = Color(hex: "#E89B2A").opacity(0.34)

    // Gradients — used only inside instruments (dial faces), never as chrome.
    static var amberGradient: LinearGradient {
        LinearGradient(colors: [primaryHi, primary], startPoint: .top, endPoint: .bottom)
    }
    static var greenGradient: LinearGradient {
        LinearGradient(colors: [farmHi, farm], startPoint: .top, endPoint: .bottom)
    }
    static var dialGradient: RadialGradient {
        RadialGradient(colors: [Color(UIColor.dynamic(light: "#FFFDF8", dark: "#282D34")),
                                Color(UIColor.dynamic(light: "#E7E0D0", dark: "#12151A"))],
                       center: .init(x: 0.5, y: 0.36), startRadius: 4, endRadius: 190)
    }
}

// MARK: - Shape language (instrument geometry, concentric)

enum Instrument {
    /// Outer panel / card.
    static let panel: CGFloat = 14
    /// A readout cut into a panel — concentric with 6pt of padding.
    static let well: CGFloat = 8
    /// Tags, chips, ticks.
    static let tag: CGFloat = 4
    /// Padding that makes `panel` and `well` concentric.
    static let inset: CGFloat = 6

    static func panelShape() -> RoundedRectangle { RoundedRectangle(cornerRadius: panel, style: .continuous) }
    static func wellShape() -> RoundedRectangle { RoundedRectangle(cornerRadius: well, style: .continuous) }
    static func tagShape() -> RoundedRectangle { RoundedRectangle(cornerRadius: tag, style: .continuous) }
}

// MARK: - Motion (this app's own numbers — heavy machinery, no bounce)

enum Motion {
    /// The app spring. Nothing else is used for state changes.
    static let spring = Animation.spring(response: 0.34, dampingFraction: 0.88)
    /// Slightly longer for sheets / full-screen changes.
    static let sheet = Animation.spring(response: 0.42, dampingFraction: 0.9)
    /// Press-in is deliberate, release is snappy.
    static let pressIn = Animation.easeOut(duration: 0.14)
    static let pressOut = Animation.spring(response: 0.24, dampingFraction: 0.7)
    /// Instrument needles and arcs sweeping to a new reading.
    static let sweep = Animation.easeOut(duration: 0.42)
    /// Per-item stagger for lists, capped so long lists never crawl.
    static let staggerStep: Double = 0.04
    static let staggerCap = 8

    static func stagger(_ index: Int) -> Double {
        Double(min(index, staggerCap)) * staggerStep
    }

    /// Reduce Motion swaps movement for a plain crossfade.
    static func spring(reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : spring
    }
    static func sweep(reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : sweep
    }
}

// MARK: - Typography
//
// Every helper is anchored to a Dynamic Type text style, so all text scales
// with the user's setting. Base sizes are kept in the call signature purely to
// preserve visual rhythm — they pick the closest style, they do not freeze it.

//
// Type combination: LEDGER MONO.
//
// The display face, the titles and every figure are monospaced — the app reads
// like the service book it replaces, where each line was written in the same
// hand and the columns line up because the letters are the same width. Body
// copy stays standard-width SF so paragraphs remain comfortable, and the
// micro-labels are standard-width caps with open tracking.
//
// Deliberately NOT: rounded (Bask, Driftline), serif display (Levain,
// Henstand), expanded (TreadTracker), compressed-black display with mono
// metrics (TyreTrack), condensed display (Agitate), or heavy standard-width
// display with wide-tracked caps (PourCast, Farm Stall).
//
extension Font {

    /// Closest Dynamic Type style for a legacy point size.
    static func thStyle(for size: CGFloat) -> Font.TextStyle {
        switch size {
        case 34...: return .largeTitle
        case 27..<34: return .title
        case 21..<27: return .title2
        case 19..<21: return .title3
        case 16.5..<19: return .body
        case 15.5..<16.5: return .callout
        case 14.5..<15.5: return .subheadline
        case 12.5..<14.5: return .footnote
        case 11.5..<12.5: return .caption
        default: return .caption2
        }
    }

    /// Running text. Standard width so paragraphs stay comfortable to read.
    static func thText(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(thStyle(for: size), weight: weight)
    }

    /// A ledger figure. Monospaced, so a column of hours, litres and costs lines
    /// up on the decimal without any layout help.
    static func thFigure(_ size: CGFloat, _ weight: Font.Weight = .heavy) -> Font {
        .system(thStyle(for: size), design: .monospaced, weight: weight).monospacedDigit()
    }

    /// Titles and headings — the same typewriter hand as the figures.
    static func thLedger(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(thStyle(for: size), design: .monospaced, weight: weight)
    }

    /// Micro-labels stamped on the panel: standard-width caps, opened up with
    /// `.thLabelTracking()`. Standard width here is what keeps them distinct
    /// from the mono headings above them.
    static func thStamp(_ size: CGFloat = 11, _ weight: Font.Weight = .semibold) -> Font {
        .system(thStyle(for: size), weight: weight)
    }

    // MARK: Named scale

    /// The hour-meter readout — the app's single loudest piece of type.
    static func thMeter() -> Font { thFigure(40, .heavy) }
    /// Large numbers inside cards.
    static func thNumber() -> Font { thFigure(28, .heavy) }
    static func thTitle1() -> Font { .system(.title, design: .monospaced, weight: .heavy) }
    static func thTitle2() -> Font { .system(.title3, design: .monospaced, weight: .bold) }
    static func thHeadline() -> Font { .system(.headline, design: .monospaced, weight: .semibold) }
    static func thBody() -> Font { .system(.body) }
    static func thCaption() -> Font { .system(.footnote) }
}

extension View {
    /// Section / field micro-label: uppercase with open tracking.
    func thLabelTracking() -> some View {
        self.tracking(1.4).textCase(.uppercase)
    }
}

// MARK: - Texture: the hour-meter tick scale
//
// The one repeated machine-true detail. A meter scale is minor ticks with a
// taller major every fifth — drawn along a card edge or under a section head.
// Appears app-wide; nothing else in the app draws a dashed or hatched rule.

struct TickScale: View {
    var height: CGFloat = 9
    var spacing: CGFloat = 6
    var color: Color = Theme.border
    /// Highlight through the scale, 0...1 — used where a value has a position.
    var progress: Double? = nil
    var accent: Color = Theme.primary

    var body: some View {
        GeometryReader { geo in
            let count = max(1, Int(geo.size.width / spacing))
            HStack(alignment: .top, spacing: 0) {
                ForEach(0..<count, id: \.self) { i in
                    let major = i % 5 == 0
                    let lit = progress.map { Double(i) / Double(count) <= $0 } ?? false
                    Rectangle()
                        .fill(lit ? accent : color)
                        .frame(width: 1, height: major ? height : height * 0.5)
                        .frame(width: spacing, alignment: .leading)
                        .opacity(major ? 1 : 0.55)
                }
            }
        }
        .frame(height: height)
        .allowsHitTesting(false)
    }
}

// MARK: - Layout
//
// On iPad a full-width column of 14pt cards is just a stretched phone. The
// content is capped to a readable measure and centred, and grids get more
// columns when there is room, so the panel keeps its proportions on any screen.

extension View {
    func readableColumn(_ maxWidth: CGFloat = 640) -> some View {
        self
            .frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }
}

// MARK: - Elevation: engraved surfaces
//
// Two treatments, and only two. `panelSurface` is the raised card face;
// `wellSurface` is cut into it. Neither casts a shadow.

extension View {
    /// A raised panel: tonal fill + hairline border.
    func panelSurface(padding: CGFloat = 14, radius: CGFloat = Instrument.panel,
                      fill: Color = Theme.card, stroke: Color = Theme.border,
                      lineWidth: CGFloat = 1) -> some View {
        self
            .padding(padding)
            .background(fill)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(stroke, lineWidth: lineWidth)
            )
    }

    /// A readout cut into the panel: darker fill, hairline, and a lit top edge
    /// that reads as a machined bevel.
    func wellSurface(padding: CGFloat = 12, radius: CGFloat = Instrument.well,
                     fill: Color = Theme.well) -> some View {
        self
            .padding(padding)
            .background(fill)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Theme.border, lineWidth: 1)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .trim(from: 0.55, to: 0.95)
                    .stroke(Theme.engraved.opacity(0.5), lineWidth: 1)
                    .blendMode(.plusLighter)
                    .allowsHitTesting(false)
            )
    }
}
