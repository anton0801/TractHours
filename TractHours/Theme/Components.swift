//
//  Components.swift
//  TractHours
//
//  The bespoke kit. Every control here is built from the instrument language in
//  Theme.swift: engraved surfaces (hairline + tonal fill, never a shadow),
//  14/8/4pt concentric geometry, monospaced ledger figures, and the tick-scale texture.
//
//  Nothing in this file is a restyled Apple default, and nothing is a capsule.
//

import SwiftUI

// MARK: - Press behaviour (shared by every tappable element)

/// Deliberate press-in, snappy release — applied to all buttons in the app.
struct THPressStyle: ButtonStyle {
    var scale: CGFloat = 0.97
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? scale : 1))
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(configuration.isPressed ? Motion.pressIn : Motion.pressOut,
                       value: configuration.isPressed)
    }
}

private enum Haptic {
    static func light() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func medium() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func rigid() { UIImpactFeedbackGenerator(style: .rigid).impactOccurred() }
    static func select() { UISelectionFeedbackGenerator().selectionChanged() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}

// MARK: - Buttons

/// Primary commit action. A solid amber plate with a tick scale bitten out of
/// its lower edge, so it reads as part of the instrument panel.
struct ActionButton: View {
    let title: String
    var systemImage: String? = nil
    var fullWidth: Bool = true
    let action: () -> Void

    var body: some View {
        Button {
            Haptic.medium()
            action()
        } label: {
            HStack(spacing: 8) {
                if let img = systemImage {
                    Image(systemName: img).font(.thText(15, .bold))
                }
                Text(title).font(.thLedger(16, .bold))
            }
            .foregroundColor(Theme.onPrimary)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 15)
            .padding(.horizontal, 20)
            .background(
                ZStack(alignment: .bottom) {
                    Theme.primary
                    TickScale(height: 6, spacing: 7, color: Theme.onPrimary.opacity(0.28))
                        .padding(.horizontal, 10)
                        .padding(.bottom, 3)
                }
            )
            .clipShape(Instrument.panelShape())
            .overlay(Instrument.panelShape().stroke(Theme.primaryActive, lineWidth: 1))
        }
        .buttonStyle(THPressStyle())
    }
}

/// Farm-green secondary action.
struct FarmButton: View {
    let title: String
    var systemImage: String? = nil
    var fullWidth: Bool = true
    let action: () -> Void

    var body: some View {
        Button {
            Haptic.light()
            action()
        } label: {
            HStack(spacing: 8) {
                if let img = systemImage {
                    Image(systemName: img).font(.thText(15, .semibold))
                }
                Text(title).font(.thLedger(16, .bold))
            }
            .foregroundColor(Theme.onFarm)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .background(Theme.farm)
            .clipShape(Instrument.panelShape())
            .overlay(Instrument.panelShape().stroke(Theme.farm.opacity(0.7), lineWidth: 1))
        }
        .buttonStyle(THPressStyle())
    }
}

/// Outlined tertiary action.
struct GhostButton: View {
    let title: String
    var systemImage: String? = nil
    var tint: Color = Theme.textSecondary
    var fullWidth: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            Haptic.light()
            action()
        } label: {
            HStack(spacing: 6) {
                if let img = systemImage {
                    Image(systemName: img).font(.thText(14, .semibold))
                }
                Text(title).font(.thLedger(15, .semibold))
            }
            .foregroundColor(tint)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(Theme.panel)
            .clipShape(Instrument.panelShape())
            .overlay(Instrument.panelShape().stroke(Theme.border, lineWidth: 1))
        }
        .buttonStyle(THPressStyle())
    }
}

/// Destructive action.
struct DangerButton: View {
    let title: String
    var systemImage: String? = nil
    var fullWidth: Bool = true
    let action: () -> Void

    var body: some View {
        Button {
            Haptic.rigid()
            action()
        } label: {
            HStack(spacing: 8) {
                if let img = systemImage {
                    Image(systemName: img).font(.thText(15, .semibold))
                }
                Text(title).font(.thLedger(16, .bold))
            }
            .foregroundColor(Theme.onDanger)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .background(Theme.statusDefect)
            .clipShape(Instrument.panelShape())
            .overlay(Instrument.panelShape().stroke(Theme.statusDefect.opacity(0.7), lineWidth: 1))
        }
        .buttonStyle(THPressStyle())
    }
}

/// Small routing tag used inside cards. Square-cut, not a pill.
struct LinkPill: View {
    let title: String
    var systemImage: String = "arrow.right"
    var color: Color = Theme.primary
    let action: () -> Void

    var body: some View {
        Button {
            Haptic.select()
            action()
        } label: {
            HStack(spacing: 6) {
                Text(title).font(.thStamp(12, .semibold)).thLabelTracking()
                Image(systemName: systemImage).font(.thText(11, .bold))
            }
            .foregroundColor(color)
            .padding(.vertical, 7).padding(.horizontal, 10)
            .background(color.opacity(0.12))
            .clipShape(Instrument.tagShape())
            .overlay(Instrument.tagShape().stroke(color.opacity(0.4), lineWidth: 1))
        }
        .buttonStyle(THPressStyle())
    }
}

// MARK: - Card

/// The raised panel. `live` lights the single permitted glow — used only for a
/// machine that is running right now.
struct THCard<Content: View>: View {
    var padding: CGFloat = 14
    var live: Bool = false
    /// Draws the meter tick scale along the top edge (the app-wide texture).
    var ticks: Bool = false
    let content: Content

    init(padding: CGFloat = 14, live: Bool = false, ticks: Bool = false,
         @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.live = live
        self.ticks = ticks
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            if ticks {
                TickScale(height: 7, spacing: 6, color: Theme.border)
                    .padding(.horizontal, padding)
                    .padding(.top, 8)
            }
            content
                .padding(padding)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.card)
        .clipShape(Instrument.panelShape())
        .overlay(
            Instrument.panelShape()
                .stroke(live ? Theme.primary.opacity(0.55) : Theme.border, lineWidth: 1)
        )
        .overlay(
            // The one glow in the app: a live machine's panel edge warms up.
            live ? Instrument.panelShape().stroke(Theme.liveGlow, lineWidth: 3).blur(radius: 4) : nil
        )
    }
}

// MARK: - Readout well
//
// The signature detail: a value cut into the panel with a 4pt inset, hairline
// bevel and a tick scale along its foot.

struct ReadoutWell<Content: View>: View {
    var label: String? = nil
    var accent: Color = Theme.primary
    /// 0...1 position lit along the foot scale, when the value has a range.
    var progress: Double? = nil
    let content: Content

    init(label: String? = nil, accent: Color = Theme.primary, progress: Double? = nil,
         @ViewBuilder content: () -> Content) {
        self.label = label
        self.accent = accent
        self.progress = progress
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let label = label {
                Text(label)
                    .font(.thStamp(11, .semibold)).thLabelTracking()
                    .foregroundColor(Theme.textSecondary)
            }
            content
            TickScale(height: 7, spacing: 5, color: Theme.border,
                      progress: progress, accent: accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .wellSurface(padding: 12)
    }
}

// MARK: - Section header (texture: hatched tick rule beneath)

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var systemImage: String? = nil
    var accent: Color = Theme.primary

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 10) {
                if let img = systemImage {
                    ZStack {
                        Instrument.tagShape().fill(accent.opacity(0.14)).frame(width: 32, height: 32)
                        Instrument.tagShape().stroke(accent.opacity(0.35), lineWidth: 1).frame(width: 32, height: 32)
                        Image(systemName: img).font(.thText(15, .bold)).foregroundColor(accent)
                    }
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.thStamp(12, .bold)).thLabelTracking()
                        .foregroundColor(Theme.title)
                    if let s = subtitle {
                        Text(s).font(.thCaption()).foregroundColor(Theme.textSecondary)
                    }
                }
                Spacer(minLength: 0)
            }
            TickScale(height: 6, spacing: 5, color: accent.opacity(0.4))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Fields (engraved wells)

/// Decimal numeric field bound to a Double.
struct NumberField: View {
    let label: String
    @Binding var value: Double
    var unit: String = ""
    var systemImage: String? = nil
    var accent: Color = Theme.primary
    var isEnabled: Bool = true
    @State private var textValue: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.thStamp(11, .semibold)).thLabelTracking()
                .foregroundColor(isEnabled ? Theme.textSecondary : Theme.textDisabled)
            HStack(spacing: 8) {
                if let img = systemImage {
                    Image(systemName: img).font(.thText(14, .semibold))
                        .foregroundColor(isEnabled ? accent : Theme.textDisabled)
                }
                TextField("0", text: Binding(
                    get: { textValue },
                    set: { newVal in
                        textValue = newVal
                        let filtered = newVal.replacingOccurrences(of: ",", with: ".")
                        if let d = Double(filtered) { value = d }
                        else if newVal.isEmpty { value = 0 }
                    }))
                    .font(.thFigure(17, .semibold))
                    .foregroundColor(isEnabled ? Theme.body : Theme.textDisabled)
                    .keyboardType(.decimalPad)
                    .disabled(!isEnabled)
                if !unit.isEmpty {
                    Text(unit).font(.thStamp(12, .medium)).foregroundColor(Theme.textDisabled)
                }
            }
            .wellSurface(padding: 12)
            .opacity(isEnabled ? 1 : 0.6)
        }
        .onAppear { textValue = value == 0 ? "" : Formatters.trim(value) }
        .onChange(of: value) { newValue in
            // Only resync the text when the model changed programmatically.
            let parsed = Double(textValue.replacingOccurrences(of: ",", with: "."))
            if parsed != newValue {
                textValue = newValue == 0 ? "" : Formatters.trim(newValue)
            }
        }
    }
}

/// Free-text field bound to a String.
struct LabeledField: View {
    let label: String
    @Binding var text: String
    var placeholder: String = ""
    var systemImage: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.thStamp(11, .semibold)).thLabelTracking()
                .foregroundColor(Theme.textSecondary)
            HStack(spacing: 8) {
                if let img = systemImage {
                    Image(systemName: img).font(.thText(14, .semibold)).foregroundColor(Theme.primary)
                }
                TextField(placeholder, text: $text)
                    .font(.thText(16, .medium))
                    .foregroundColor(Theme.body)
            }
            .wellSurface(padding: 12)
        }
    }
}

/// Multi-line note editor.
struct NoteField: View {
    let label: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.thStamp(11, .semibold)).thLabelTracking()
                .foregroundColor(Theme.textSecondary)
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("Notes…").font(.thText(15)).foregroundColor(Theme.textDisabled)
                        .padding(.top, 8).padding(.leading, 5)
                }
                TextEditor(text: $text)
                    .font(.thText(15))
                    .foregroundColor(Theme.body)
                    .frame(minHeight: 76)
            }
            .wellSurface(padding: 10)
        }
    }
}

// MARK: - Tags

/// Selectable tag. Square-cut with a hairline, never a capsule.
struct Chip: View {
    let title: String
    let selected: Bool
    var color: Color = Theme.primary
    var systemImage: String? = nil
    let action: () -> Void

    var body: some View {
        Button {
            Haptic.select()
            action()
        } label: {
            HStack(spacing: 6) {
                if let img = systemImage {
                    Image(systemName: img).font(.thText(12, .bold))
                }
                Text(title).font(.thLedger(14, .semibold))
            }
            .foregroundColor(selected ? Theme.onPrimary : Theme.body)
            .padding(.vertical, 9).padding(.horizontal, 12)
            .background(selected ? color : Theme.panel)
            .clipShape(Instrument.tagShape())
            .overlay(Instrument.tagShape().stroke(selected ? color : Theme.border, lineWidth: 1))
        }
        .buttonStyle(THPressStyle())
    }
}

/// Read-only status tag.
struct StatusPill: View {
    let text: String
    let color: Color
    var filled: Bool = false

    var body: some View {
        Text(text)
            .font(.thStamp(11, .bold)).thLabelTracking()
            .foregroundColor(filled ? Theme.onPrimary : color)
            .padding(.vertical, 5).padding(.horizontal, 8)
            .background(filled ? color : color.opacity(0.14))
            .clipShape(Instrument.tagShape())
            .overlay(Instrument.tagShape().stroke(color.opacity(filled ? 0 : 0.35), lineWidth: 1))
    }
}

/// Hour reading tag — compressed monospaced figures so columns align.
struct MeterChip: View {
    let hours: Double
    var label: String = "h"

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "gauge.with.needle").font(.thText(12, .bold))
            Text(Formatters.hours(hours)).font(.thFigure(15, .heavy))
            Text(label).font(.thStamp(11, .medium))
        }
        .foregroundColor(Theme.hourMeter)
        .padding(.vertical, 6).padding(.horizontal, 9)
        .background(Theme.hourMeter.opacity(0.12))
        .clipShape(Instrument.tagShape())
        .overlay(Instrument.tagShape().stroke(Theme.hourMeter.opacity(0.32), lineWidth: 1))
    }
}

// MARK: - Metric tile (a small readout well)

struct MetricTile: View {
    let title: String
    let value: String
    var accent: Color = Theme.primary
    var systemImage: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                if let img = systemImage {
                    Image(systemName: img).font(.thText(11, .bold)).foregroundColor(accent)
                }
                // Tiles sit three-up, so the label gets tighter tracking and a
                // second line rather than being clipped.
                Text(title)
                    .font(.thStamp(10, .semibold))
                    .tracking(0.6).textCase(.uppercase)
                    .foregroundColor(Theme.textSecondary)
                    .lineLimit(2).minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(value)
                .font(.thFigure(20, .heavy)).foregroundColor(Theme.title)
                .lineLimit(1).minimumScaleFactor(0.6)
            TickScale(height: 5, spacing: 5, color: accent.opacity(0.35))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .wellSurface(padding: 11)
    }
}

// MARK: - Custom segmented selector

/// Bespoke segmented control: a machined selector plate where the active
/// segment is a recessed well that slides.
struct SegmentedSelector<T: Hashable>: View {
    let options: [T]
    @Binding var selection: T
    var label: (T) -> String
    var accent: Color = Theme.primary

    @Namespace private var slider
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 3) {
            ForEach(options, id: \.self) { option in
                let active = option == selection
                Button {
                    Haptic.select()
                    withAnimation(Motion.spring(reduceMotion: reduceMotion)) { selection = option }
                } label: {
                    Text(label(option))
                        .font(.thLedger(14, active ? .bold : .medium))
                        .foregroundColor(active ? Theme.onPrimary : Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            ZStack {
                                if active {
                                    Instrument.tagShape().fill(accent)
                                        .matchedGeometryEffect(id: "seg", in: slider)
                                }
                            }
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(THPressStyle(scale: 0.98))
            }
        }
        .padding(3)
        .wellSurface(padding: 0)
    }
}

// MARK: - Empty state
//
// A designed composition: an instrument face with a dead needle, a line of
// guidance, and the action that fixes it.

struct EmptyStateCard: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().stroke(Theme.border, lineWidth: 1).frame(width: 74, height: 74)
                ForEach(0..<12, id: \.self) { i in
                    Rectangle()
                        .fill(Theme.border)
                        .frame(width: 1, height: i % 3 == 0 ? 8 : 5)
                        .offset(y: -32)
                        .rotationEffect(.degrees(Double(i) / 12 * 360))
                }
                // Needle resting at zero — the instrument has nothing to show.
                Capsule().fill(Theme.textDisabled)
                    .frame(width: 3, height: 26)
                    .offset(y: -11)
                    .rotationEffect(.degrees(-128))
                Image(systemName: icon)
                    .font(.thText(17, .semibold))
                    .foregroundColor(Theme.textDisabled)
                    .offset(y: 14)
            }
            VStack(spacing: 5) {
                Text(title).font(.thTitle2()).foregroundColor(Theme.title)
                Text(message)
                    .font(.thCaption()).foregroundColor(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let actionTitle = actionTitle, let action = action {
                ActionButton(title: actionTitle, systemImage: "plus", fullWidth: false, action: action)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 20)
        .background(Theme.card)
        .clipShape(Instrument.panelShape())
        .overlay(
            Instrument.panelShape()
                .stroke(Theme.border, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
        )
    }
}

// MARK: - Adaptive layout
//
// A gauge beside a paragraph works at normal type sizes and crushes the text
// column into one character per line at the accessibility sizes. These stacks
// turn vertical at that point instead.

struct AdaptiveStack<Content: View>: View {
    var spacing: CGFloat = 12
    var alignment: HorizontalAlignment = .leading
    var verticalAlignment: VerticalAlignment = .center
    @Environment(\.dynamicTypeSize) private var typeSize
    let content: Content

    init(spacing: CGFloat = 12,
         alignment: HorizontalAlignment = .leading,
         verticalAlignment: VerticalAlignment = .center,
         @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.alignment = alignment
        self.verticalAlignment = verticalAlignment
        self.content = content()
    }

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: alignment, spacing: spacing) { content }
        } else {
            HStack(alignment: verticalAlignment, spacing: spacing) { content }
        }
    }
}

// MARK: - Staggered entry
//
// List and grid items settle in with a short cascade, capped so long lists
// never make the user wait. Movement is dropped under Reduce Motion.

struct StaggeredEntry: ViewModifier {
    let index: Int
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : (reduceMotion ? 0 : 8))
            .onAppear {
                guard !shown else { return }
                withAnimation(Motion.spring(reduceMotion: reduceMotion)
                    .delay(Motion.stagger(index))) { shown = true }
            }
    }
}

extension View {
    func staggered(_ index: Int) -> some View { modifier(StaggeredEntry(index: index)) }
}

// MARK: - Flow chips (wrapping tag layout)

struct FlowChips<Item: Identifiable, ChipView: View>: View {
    let items: [Item]
    var spacing: CGFloat = 8
    let chip: (Item) -> ChipView

    init(_ items: [Item], spacing: CGFloat = 8, @ViewBuilder chip: @escaping (Item) -> ChipView) {
        self.items = items
        self.spacing = spacing
        self.chip = chip
    }

    @State private var totalHeight: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            self.content(in: geo.size.width)
                .background(HeightReader(height: $totalHeight))
        }
        .frame(height: totalHeight)
    }

    private func content(in maxWidth: CGFloat) -> some View {
        var x: CGFloat = 0
        var y: CGFloat = 0
        return ZStack(alignment: .topLeading) {
            ForEach(items) { item in
                chip(item)
                    .alignmentGuide(.leading) { d in
                        if abs(x - d.width) > maxWidth {
                            x = 0; y -= d.height + spacing
                        }
                        let result = x
                        if item.id == items.last?.id { x = 0 } else { x -= d.width + spacing }
                        return result
                    }
                    .alignmentGuide(.top) { _ in
                        let result = y
                        if item.id == items.last?.id { y = 0 }
                        return result
                    }
            }
        }
    }
}

private struct HeightReader: View {
    @Binding var height: CGFloat
    var body: some View {
        GeometryReader { geo -> Color in
            let h = geo.frame(in: .local).size.height
            DispatchQueue.main.async { self.height = h }
            return Color.clear
        }
    }
}
