//
//  ToastModifier.swift
//  TractHours
//
//  Lightweight confirmation toast. Bind a message string; setting it non-empty
//  shows the toast, which auto-dismisses. Takes a Binding (never inout).
//  iOS 14 safe — drives the transition via onChange + withAnimation rather than
//  the iOS-15 `.animation(_:value:)` modifier.
//

import SwiftUI

struct ToastState: Equatable {
    var message: String = ""
    var icon: String = "checkmark.circle.fill"
    var color: String = "#4FB477" // done green by default
}

struct ToastModifier: ViewModifier {
    @Binding var toast: ToastState
    @State private var show = false
    @State private var workItem: DispatchWorkItem?

    func body(content: Content) -> some View {
        ZStack(alignment: .bottom) {
            content
            if show {
                HStack(spacing: 10) {
                    Image(systemName: toast.icon)
                        .font(.thText(16, .bold))
                        .foregroundColor(Color(hex: toast.color))
                    Text(toast.message)
                        .font(.thText(14, .semibold))
                        .foregroundColor(Theme.title)
                }
                .padding(.vertical, 12).padding(.horizontal, 16)
                .background(Theme.card)
                .clipShape(Instrument.wellShape())
                .overlay(Instrument.wellShape().stroke(Theme.border, lineWidth: 1))
                .padding(.bottom, 100)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(999)
            }
        }
        .onChange(of: toast.message) { message in
            if message.isEmpty {
                withAnimation(.easeInOut(duration: 0.22)) { show = false }
            } else {
                withAnimation(Motion.spring) { show = true }
                scheduleDismiss()
            }
        }
    }

    private func scheduleDismiss() {
        workItem?.cancel()
        let item = DispatchWorkItem {
            withAnimation(.easeInOut(duration: 0.3)) { show = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { toast.message = "" }
        }
        workItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8, execute: item)
    }
}

extension View {
    func toast(_ toast: Binding<ToastState>) -> some View {
        modifier(ToastModifier(toast: toast))
    }
}
