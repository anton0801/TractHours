//
//  PhotoPicker.swift
//  TractHours
//
//  PHPickerViewController bridge for attaching a machine photo.
//
//  Built with the out-of-process picker (a PHPickerConfiguration with no
//  photoLibrary attached), so the app never touches PHPhotoLibrary and iOS
//  never asks the user for photo access. That is why the app ships with no
//  camera and no photo-library usage strings at all — there is nothing to
//  authorise.
//

import SwiftUI
import PhotosUI

struct PhotoPicker: UIViewControllerRepresentable {
    /// Called with the chosen image, or nil if the user cancelled.
    var onPicked: (UIImage?) -> Void
    @Environment(\.presentationMode) private var presentationMode

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        config.preferredAssetRepresentationMode = .current
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: PhotoPicker
        init(_ parent: PhotoPicker) { self.parent = parent }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard let provider = results.first?.itemProvider,
                  provider.canLoadObject(ofClass: UIImage.self) else {
                finish(with: nil)
                return
            }
            provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
                self?.finish(with: object as? UIImage)
            }
        }

        private func finish(with image: UIImage?) {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.parent.onPicked(image)
                self.parent.presentationMode.wrappedValue.dismiss()
            }
        }
    }
}

// MARK: - Photo slot
//
// The shared control for attaching, replacing and removing a machine photo.
// Used identically on machine create, machine edit and the machine passport, so
// a photo is never something you can only add during onboarding.

struct PhotoSlot: View {
    /// Currently attached image, if any.
    let image: UIImage?
    /// Called with a new image, or nil to remove the current one.
    let onChange: (UIImage?) -> Void

    var size: CGFloat = 66
    var showsRemove: Bool = true

    @State private var showPicker = false

    var body: some View {
        HStack(spacing: 12) {
            Button {
                showPicker = true
            } label: {
                ZStack {
                    Instrument.wellShape().fill(Theme.well)
                        .frame(width: size, height: size)
                    if let image = image {
                        Image(uiImage: image)
                            .resizable().scaledToFill()
                            .frame(width: size, height: size)
                            .clipShape(Instrument.wellShape())
                    } else {
                        VStack(spacing: 3) {
                            Image(systemName: "photo.badge.plus")
                                .font(.thText(18, .semibold))
                                .foregroundColor(Theme.primary)
                            Text("ADD")
                                .font(.thStamp(9, .bold)).thLabelTracking()
                                .foregroundColor(Theme.textSecondary)
                        }
                    }
                    Instrument.wellShape()
                        .stroke(Theme.border, lineWidth: 1)
                        .frame(width: size, height: size)
                }
            }
            .buttonStyle(THPressStyle())
            .accessibilityLabel(image == nil ? "Add machine photo" : "Replace machine photo")

            VStack(alignment: .leading, spacing: 6) {
                Text(image == nil ? "No photo" : "Photo attached")
                    .font(.thStamp(11, .semibold)).thLabelTracking()
                    .foregroundColor(Theme.textSecondary)
                HStack(spacing: 8) {
                    LinkPill(title: image == nil ? "Add" : "Replace",
                             systemImage: "photo.on.rectangle",
                             color: Theme.primary) { showPicker = true }
                    if showsRemove, image != nil {
                        LinkPill(title: "Remove", systemImage: "trash",
                                 color: Theme.statusDefect) { onChange(nil) }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .sheet(isPresented: $showPicker) {
            PhotoPicker { picked in
                if let picked = picked { onChange(picked) }
            }
        }
    }
}
