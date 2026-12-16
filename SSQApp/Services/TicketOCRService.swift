import Foundation
import SSQCore
#if canImport(UIKit)
import UIKit
#endif
#if canImport(Vision)
import Vision
#endif

public enum TicketOCRService {
    #if canImport(UIKit) && canImport(Vision)
    public static func recognizeTicket(from imageData: Data) async throws -> OCRParseResult {
        guard let image = UIImage(data: imageData), let cgImage = image.cgImage else {
            return OCRParseResult(targetIssue: nil, multiplier: nil, entries: [])
        }
        return try await recognizeTicket(cgImage: cgImage)
    }

    public static func recognizeTicket(from image: UIImage) async throws -> OCRParseResult {
        guard let cgImage = image.cgImage else {
            return OCRParseResult(targetIssue: nil, multiplier: nil, entries: [])
        }
        return try await recognizeTicket(cgImage: cgImage)
    }

    private static func recognizeTicket(cgImage: CGImage) async throws -> OCRParseResult {
        let lines: [String] = try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["zh-Hans", "en-US"]
            request.usesLanguageCorrection = false

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try handler.perform([request])

            let observations = request.results ?? []
            // 按从上到下排序（Vision 坐标系左下角为原点，y 越大越靠上）
            let sorted = observations.sorted { $0.boundingBox.midY > $1.boundingBox.midY }
            return sorted.compactMap { $0.topCandidates(1).first?.string }
        }.value
        return TicketOCRParser.parse(lines: lines)
    }
    #else
    public static func recognizeTicket(from imageData: Data) async throws -> OCRParseResult {
        OCRParseResult(targetIssue: nil, multiplier: nil, entries: [])
    }
    #endif
}
