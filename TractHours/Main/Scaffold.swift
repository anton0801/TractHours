//
//  Scaffold.swift
//  TractHours
//
//  Shared page chrome: a themed header (with optional back / trailing) plus
//  scaffolds for tab roots and pushed detail screens. Nav bars are hidden and
//  we draw our own so the dark instrument styling is fully under our control.
//

import SwiftUI

// MARK: - Header

struct THHeader<Trailing: View>: View {
    let title: String
    var subtitle: String? = nil
    var showBack: Bool = false
    var accent: Color = Theme.primary
    let trailing: Trailing

    @Environment(\.presentationMode) private var presentationMode

    init(_ title: String, subtitle: String? = nil, showBack: Bool = false,
         accent: Color = Theme.primary, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.showBack = showBack
        self.accent = accent
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 12) {
            if showBack {
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.thText(17, .bold))
                        .foregroundColor(accent)
                        .frame(width: 38, height: 38)
                        .background(Theme.card)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                }
                .buttonStyle(THPressStyle())
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.thTitle2()).foregroundColor(Theme.title)
                    .lineLimit(2).minimumScaleFactor(0.7)
                    .fixedSize(horizontal: false, vertical: true)
                if let s = subtitle {
                    Text(s).font(.thCaption()).foregroundColor(Theme.textSecondary)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            trailing
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .readableColumn()
    }
}

extension THHeader where Trailing == EmptyView {
    init(_ title: String, subtitle: String? = nil, showBack: Bool = false, accent: Color = Theme.primary) {
        self.init(title, subtitle: subtitle, showBack: showBack, accent: accent) { EmptyView() }
    }
}

// MARK: - Detail scaffold (pushed screens)

struct DetailScaffold<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var accent: Color = Theme.primary
    let content: Content

    init(_ title: String, subtitle: String? = nil, accent: Color = Theme.primary, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.accent = accent
        self.content = content()
    }

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                THHeader(title, subtitle: subtitle, showBack: true, accent: accent)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) { content }
                        .padding(.horizontal, 18)
                        .padding(.top, 4)
                        .padding(.bottom, 100)
                        .readableColumn()
                }
            }
        }
        .navigationBarHidden(true)
        .navigationBarBackButtonHidden(true)
    }
}

// MARK: - Navigation row (card that pushes a destination)

struct NavRow<Destination: View>: View {
    let icon: String
    let title: String
    var subtitle: String? = nil
    var accent: Color = Theme.primary
    var badge: String? = nil
    var badgeColor: Color = Theme.serviceDue
    let destination: Destination

    init(icon: String, title: String, subtitle: String? = nil, accent: Color = Theme.primary,
         badge: String? = nil, badgeColor: Color = Theme.serviceDue, @ViewBuilder destination: () -> Destination) {
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.accent = accent
        self.badge = badge
        self.badgeColor = badgeColor
        self.destination = destination()
    }

    var body: some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous).fill(accent.opacity(0.16)).frame(width: 44, height: 44)
                    Image(systemName: icon).font(.thText(18, .bold)).foregroundColor(accent)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.thHeadline()).foregroundColor(Theme.title)
                    if let s = subtitle {
                        Text(s).font(.thCaption()).foregroundColor(Theme.textSecondary).lineLimit(2)
                    }
                }
                Spacer()
                if let badge = badge {
                    Text(badge).font(.thText(12, .heavy))
                        .foregroundColor(.white)
                        .padding(.vertical, 4).padding(.horizontal, 9)
                        .background(badgeColor).clipShape(Instrument.tagShape())
                }
                Image(systemName: "chevron.right").font(.thText(14, .bold)).foregroundColor(Theme.textDisabled)
            }
            .panelSurface(padding: 14)
        }
        .buttonStyle(THPressStyle())
    }
}

// MARK: - Settings gear (used in tab headers)

struct SettingsGear: View {
    var body: some View {
        NavigationLink(destination: SettingsView()) {
            Image(systemName: "gearshape.fill")
                .font(.thText(17, .semibold))
                .foregroundColor(Theme.textSecondary)
                .frame(width: 38, height: 38)
                .background(Theme.card)
                .clipShape(Circle())
                .overlay(Circle().stroke(Theme.border, lineWidth: 1))
        }
        .buttonStyle(THPressStyle())
    }
}
