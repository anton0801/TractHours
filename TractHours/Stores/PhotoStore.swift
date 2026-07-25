//
//  PhotoStore.swift
//  TractHours
//
//  Machine photos live on disk, not in the state blob. The whole app state is
//  a single JSON document in UserDefaults; a few JPEGs inline would bloat it
//  and slow every launch, so a machine only carries a `photoFile` name and the
//  bytes sit in Documents/MachinePhotos.
//
//  Writes are atomic. Files are deleted when a photo is replaced or removed and
//  when its machine is deleted, and anything orphaned is pruned at launch.
//

import UIKit

enum PhotoStore {

    private static let folderName = "MachinePhotos"
    private static let cache = NSCache<NSString, UIImage>()

    // MARK: - Location

    static var directory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent(folderName, isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    static func url(for file: String) -> URL {
        directory.appendingPathComponent(file)
    }

    // MARK: - Write

    /// Writes JPEG data and returns the file name to store on the machine.
    /// Returns nil if the write failed, so callers never record a dangling name.
    @discardableResult
    static func save(_ data: Data) -> String? {
        let name = "\(UUID().uuidString).jpg"
        do {
            try data.write(to: url(for: name), options: .atomic)
            if let image = UIImage(data: data) {
                cache.setObject(image, forKey: name as NSString)
            }
            return name
        } catch {
            return nil
        }
    }

    /// Downscale + compress exactly as the picker did before: longest edge
    /// 1000px, JPEG quality 0.75.
    static func encode(_ image: UIImage, maxDimension: CGFloat = 1000) -> Data? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = min(1, maxDimension / max(size.width, size.height))
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: newSize)) }
        return resized.jpegData(compressionQuality: 0.75)
    }

    /// Convenience: encode and save in one step.
    static func store(_ image: UIImage) -> String? {
        guard let data = encode(image) else { return nil }
        return save(data)
    }

    // MARK: - Read

    static func image(_ file: String?) -> UIImage? {
        guard let file = file, !file.isEmpty else { return nil }
        if let cached = cache.object(forKey: file as NSString) { return cached }
        guard let data = try? Data(contentsOf: url(for: file)),
              let image = UIImage(data: data) else { return nil }
        cache.setObject(image, forKey: file as NSString)
        return image
    }

    // MARK: - Delete

    static func delete(_ file: String?) {
        guard let file = file, !file.isEmpty else { return }
        cache.removeObject(forKey: file as NSString)
        try? FileManager.default.removeItem(at: url(for: file))
    }

    /// Removes every file that no machine references any more.
    static func prune(keeping referenced: Set<String>) {
        guard let files = try? FileManager.default.contentsOfDirectory(atPath: directory.path) else { return }
        for file in files where !referenced.contains(file) {
            cache.removeObject(forKey: file as NSString)
            try? FileManager.default.removeItem(at: url(for: file))
        }
    }
}
