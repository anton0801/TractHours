//
//  SignaturePad.swift
//  TractHours
//
//  Finger-drawn signature capture for period sign-off. Strokes are drawn with
//  a Path and rendered to a PNG on demand. Uses DragGesture (iOS 14 safe).
//

import SwiftUI

struct SignaturePad: View {
    @Binding var signature: Data?
    @State private var strokes: [[CGPoint]] = []
    @State private var current: [CGPoint] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topLeading) {
                Theme.panel
                if strokes.isEmpty && current.isEmpty {
                    Text("Sign here")
                        .font(.thText(14, .medium))
                        .foregroundColor(Theme.textDisabled)
                        .padding(12)
                }
                SignatureShape(strokes: strokes, current: current)
                    .stroke(Theme.primary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
            .frame(height: 150)
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.border, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in current.append(v.location) }
                    .onEnded { _ in
                        if !current.isEmpty { strokes.append(current); current = [] }
                        render()
                    }
            )

            HStack {
                GhostButton(title: "Clear", systemImage: "eraser") {
                    strokes = []; current = []; signature = nil
                }
                Spacer()
                if signature != nil {
                    HStack(spacing: 5) {
                        Image(systemName: "checkmark.seal.fill").font(.thText(12, .bold))
                        Text("Captured").font(.thText(12, .semibold))
                    }.foregroundColor(Theme.done)
                }
            }
        }
        .onAppear {
            // If a signature already exists we leave the canvas empty; the badge shows it's captured.
        }
    }

    private func render() {
        let size = CGSize(width: 300, height: 150)
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            UIColor.clear.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            ctx.cgContext.setStrokeColor(UIColor(hex: "#E89B2A").cgColor)
            ctx.cgContext.setLineWidth(2.5)
            ctx.cgContext.setLineCap(.round)
            ctx.cgContext.setLineJoin(.round)
            for stroke in strokes {
                guard let first = stroke.first else { continue }
                ctx.cgContext.move(to: first)
                for p in stroke.dropFirst() { ctx.cgContext.addLine(to: p) }
                ctx.cgContext.strokePath()
            }
        }
        signature = img.pngData()
    }
}

private struct SignatureShape: Shape {
    let strokes: [[CGPoint]]
    let current: [CGPoint]
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for stroke in strokes { addStroke(stroke, to: &path) }
        addStroke(current, to: &path)
        return path
    }
    private func addStroke(_ points: [CGPoint], to path: inout Path) {
        guard let first = points.first else { return }
        path.move(to: first)
        for p in points.dropFirst() { path.addLine(to: p) }
    }
}
