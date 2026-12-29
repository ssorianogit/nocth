import AVFoundation
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum Compressor {
    enum Action {
        case squish, zip, jpeg, unzip
    }

    struct Outcome {
        let action: Action
        let output: URL
        let before: Int64
        let after: Int64
    }

    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    /// Writes the result next to the original. The original is never touched.
    static func compress(_ url: URL, action: Action = .squish) async throws -> Outcome {
        let before = sizeOf(url)
        let output: URL
        switch action {
        case .squish: output = try await squish(url)
        case .zip: output = try await zip(url)
        case .jpeg: output = try await Task.detached(priority: .userInitiated) { try convertToJPEG(url) }.value
        case .unzip: output = try await unzip(url)
        }
        return Outcome(action: action, output: output, before: before, after: sizeOf(output))
    }

    private static func squish(_ url: URL) async throws -> URL {
        let type = (try? url.resourceValues(forKeys: [.contentTypeKey]))?.contentType
        if type?.conforms(to: .movie) == true {
            return try await recompressVideo(url)
        }
        if type?.conforms(to: .image) == true,
           let image = try await Task.detached(priority: .userInitiated, operation: { try recompressImage(url) }).value {
            return image
        }
        return try await zip(url)
    }

    private static func recompressImage(_ url: URL) throws -> URL? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              CGImageSourceGetCount(source) == 1,
              let sourceType = CGImageSourceGetType(source).flatMap({ UTType($0 as String) })
        else { return nil }

        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let hasAlpha = (properties?[kCGImagePropertyHasAlpha] as? Bool) ?? false
        let target: UTType = (hasAlpha || sourceType.conforms(to: .heic)) ? .heic : .jpeg

        let stem = url.deletingPathExtension().lastPathComponent
        let out = uniqueURL(dir: url.deletingLastPathComponent(), name: "\(stem)-compressed", ext: target.preferredFilenameExtension ?? "jpg")
        guard let dest = CGImageDestinationCreateWithURL(out as CFURL, target.identifier as CFString, 1, nil) else { return nil }

        let options: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: 0.7]
        CGImageDestinationAddImageFromSource(dest, source, 0, options as CFDictionary)
        guard CGImageDestinationFinalize(dest) else {
            try? FileManager.default.removeItem(at: out)
            return nil
        }
        return out
    }

    /// High-quality JPEG copy; transparent images are flattened onto white.
    private static func convertToJPEG(_ url: URL) throws -> URL {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), CGImageSourceGetCount(source) >= 1 else {
            throw Failure(message: "Not an image")
        }
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let hasAlpha = (properties?[kCGImagePropertyHasAlpha] as? Bool) ?? false

        let stem = url.deletingPathExtension().lastPathComponent
        let out = uniqueURL(dir: url.deletingLastPathComponent(), name: stem, ext: "jpg")
        guard let dest = CGImageDestinationCreateWithURL(out as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else {
            throw Failure(message: "Cannot write JPEG")
        }
        let options = [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary
        if hasAlpha {
            guard let image = CGImageSourceCreateImageAtIndex(source, 0, nil), let flat = flatten(image) else {
                throw Failure(message: "Cannot flatten image")
            }
            CGImageDestinationAddImage(dest, flat, options)
        } else {
            CGImageDestinationAddImageFromSource(dest, source, 0, options)
        }
        guard CGImageDestinationFinalize(dest) else {
            try? FileManager.default.removeItem(at: out)
            throw Failure(message: "JPEG encoding failed")
        }
        return out
    }

    private static func flatten(_ image: CGImage) -> CGImage? {
        guard let context = CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        let rect = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(rect)
        context.draw(image, in: rect)
        return context.makeImage()
    }

    private static func recompressVideo(_ url: URL) async throws -> URL {
        let stem = url.deletingPathExtension().lastPathComponent
        let out = uniqueURL(dir: url.deletingLastPathComponent(), name: "\(stem)-compressed", ext: "mp4")
        guard let session = AVAssetExportSession(asset: AVURLAsset(url: url), presetName: AVAssetExportPresetHEVC1920x1080) else {
            throw Failure(message: "Cannot create a video export session")
        }
        try await session.export(to: out, as: .mp4)
        return out
    }

    private static func zip(_ url: URL) async throws -> URL {
        let isDirectory = (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
        let name = isDirectory ? url.lastPathComponent : url.deletingPathExtension().lastPathComponent
        let out = uniqueURL(dir: url.deletingLastPathComponent(), name: name, ext: "zip")
        try await ditto(["-c", "-k", "--sequesterRsrc", "--keepParent", url.path, out.path])
        return out
    }

    private static func unzip(_ url: URL) async throws -> URL {
        let out = uniqueURL(dir: url.deletingLastPathComponent(), name: url.deletingPathExtension().lastPathComponent, ext: "")
        try await ditto(["-x", "-k", url.path, out.path])
        return out
    }

    private static func ditto(_ arguments: [String]) async throws {
        try await Task.detached(priority: .userInitiated) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
            process.arguments = arguments
            let errors = Pipe()
            process.standardError = errors
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else {
                let text = String(data: errors.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
                throw Failure(message: "ditto failed: \(text)")
            }
        }.value
    }

    private static func uniqueURL(dir: URL, name: String, ext: String) -> URL {
        let suffix = ext.isEmpty ? "" : ".\(ext)"
        var candidate = dir.appendingPathComponent(name + suffix)
        var n = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = dir.appendingPathComponent("\(name) \(n)\(suffix)")
            n += 1
        }
        return candidate
    }

    static func sizeOf(_ url: URL) -> Int64 {
        let isDirectory = (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
        guard isDirectory else {
            return Int64((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        var total: Int64 = 0
        if let walker = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey]) {
            for case let file as URL in walker {
                total += Int64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
            }
        }
        return total
    }
}
