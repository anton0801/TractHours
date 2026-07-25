//
//  MainTabView.swift
//  TractHours
//
//  Custom 5-tab shell: Machines · Hours · Service · Implements · Reports.
//  Each tab is its own NavigationStack; the instrument tab bar sits under them.
//

import SwiftUI

enum MainTab: Int, CaseIterable {
    case machines, hours, service, implements, reports

    var title: String {
        switch self {
        case .machines: return "Machines"
        case .hours: return "Hours"
        case .service: return "Service"
        case .implements: return "Implements"
        case .reports: return "Reports"
        }
    }
    var icon: String {
        switch self {
        case .machines: return "car.fill"
        case .hours: return "gauge.with.needle"
        case .service: return "wrench.and.screwdriver.fill"
        case .implements: return "gearshape.2.fill"
        case .reports: return "doc.text.fill"
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var store: MachineStore
    @State private var tab: MainTab = .machines

    init() {
        // Honour -startTab debug flag.
        if let idx = ProcessInfo.processInfo.arguments.firstIndex(of: "-startTab"),
           idx + 1 < ProcessInfo.processInfo.arguments.count,
           let raw = Int(ProcessInfo.processInfo.arguments[idx + 1]),
           let t = MainTab(rawValue: raw) {
            _tab = State(initialValue: t)
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.bg.ignoresSafeArea()

            Group {
                switch tab {
                case .machines: MachinesTabView(tab: $tab)
                case .hours: HoursTabView()
                case .service: ServiceTabView()
                case .implements: ImplementsTabView()
                case .reports: ReportsTabView()
                }
            }

            THTabBar(selection: $tab)
        }
    }
}

// MARK: - Custom tab bar

struct THTabBar: View {
    @Binding var selection: MainTab
    @Namespace private var indicator
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 0) {
            ForEach(MainTab.allCases, id: \.rawValue) { t in
                tabButton(t)
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 4)
        .background(
            Theme.panel
                // The tick scale runs along the top of the bar — the same
                // texture that edges every card in the app.
                .overlay(alignment: .top) {
                    VStack(spacing: 0) {
                        Rectangle().fill(Theme.border).frame(height: 1)
                        TickScale(height: 5, spacing: 7, color: Theme.border)
                            .padding(.horizontal, 14)
                    }
                }
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func tabButton(_ t: MainTab) -> some View {
        let active: Bool = selection == t
        let tint: Color = active ? Theme.primary : Theme.textDisabled
        let iconWeight: Font.Weight = active ? .bold : .regular
        let labelWeight: Font.Weight = active ? .bold : .medium

        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(Motion.spring(reduceMotion: reduceMotion)) { selection = t }
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    if active {
                        Instrument.tagShape()
                            .fill(Theme.primary.opacity(0.18))
                            .frame(width: 44, height: 30)
                            .matchedGeometryEffect(id: "tabPlate", in: indicator)
                    }
                    Image(systemName: t.icon)
                        .font(.thText(17, iconWeight))
                        .foregroundColor(tint)
                }
                // Five labels cannot survive the accessibility sizes across one
                // bar, so past that point the icons carry the tabs alone and the
                // names live on the accessibility label instead.
                if !typeSize.isAccessibilitySize {
                    Text(t.title)
                        .font(.thStamp(10, labelWeight))
                        .tracking(0.6)
                        .foregroundColor(tint)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(THPressStyle())
        .accessibilityLabel(t.title)
    }
}
