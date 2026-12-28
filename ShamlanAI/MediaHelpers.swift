import Foundation
import UIKit
import Vision
import AVFoundation

enum MediaHelpers {
    /// استخراج النص من صورة على الجهاز نفسه (Vision).
    static func recognizeText(in image: UIImage) async -> String {
        guard let cgImage = image.cgImage else { return "" }
        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                let lines = (request.results as? [VNRecognizedTextObservation] ?? [])
                    .compactMap { $0.topCandidates(1).first?.string }
                continuation.resume(returning: lines.joined(separator: "\n"))
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["ar-SA", "en-US"]
            request.usesLanguageCorrection = true
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            DispatchQueue.global(qos: .userInitiated).async {
                try? handler.perform([request])
            }
        }
    }

    static func videoInfo(url: URL) async -> (duration: Double, sizeMB: Double, thumbnail: UIImage?) {
        let asset = AVURLAsset(url: url)
        var duration = 0.0
        if let loaded = try? await asset.load(.duration) {
            duration = CMTimeGetSeconds(loaded)
        }
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?
            .doubleValue ?? 0
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        var thumbnail: UIImage?
        if let cg = try? generator.copyCGImage(
            at: CMTime(seconds: min(1, duration / 2), preferredTimescale: 600),
            actualTime: nil) {
            thumbnail = UIImage(cgImage: cg)
        }
        return (duration, size / 1_048_576, thumbnail)
    }

    static func formatDuration(_ seconds: Double) -> String {
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
