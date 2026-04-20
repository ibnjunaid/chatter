import Foundation
import ScreenCaptureKit
import Vision
import CoreMedia
import AppKit

@MainActor
class WindowScraper: NSObject, ObservableObject, @preconcurrency SCStreamOutput {
    @Published var isScraping: Bool = false

    private var stream: SCStream?
    private let targetBundleIDs = ["com.tinyspeck.slackmacgap", "com.apple.MobileSMS", "org.zulip.mac"]

    func startScraping() {
        Task {
            do {
                let shareableContent = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)

                // Find target windows
                guard let targetWindow = shareableContent.windows.first(where: { window in
                    guard let app = window.owningApplication else { return false }
                    return targetBundleIDs.contains(app.bundleIdentifier)
                }) else {
                    print("Target window not found.")
                    return
                }

                let filter = SCContentFilter(desktopIndependentWindow: targetWindow)
                let configuration = SCStreamConfiguration()
                configuration.showsCursor = false

                let stream = SCStream(filter: filter, configuration: configuration, delegate: nil)
                try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: DispatchQueue(label: "com.messagingassistant.scraperQueue"))
                try await stream.startCapture()

                DispatchQueue.main.async {
                    self.stream = stream
                    self.isScraping = true
                    print("Started scraping window: \(targetWindow.title ?? "Unknown")")
                }

            } catch {
                print("Failed to start scraping: \(error.localizedDescription)")
            }
        }
    }

    func stopScraping() {
        Task {
            if let stream = stream {
                do {
                    try await stream.stopCapture()
                    DispatchQueue.main.async {
                        self.stream = nil
                        self.isScraping = false
                        print("Stopped scraping.")
                    }
                } catch {
                    print("Failed to stop scraping: \(error.localizedDescription)")
                }
            }
        }
    }

    nonisolated func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen else { return }

        guard let pixelBuffer = sampleBuffer.imageBuffer else { return }

        let request = VNRecognizeTextRequest { request, error in
            Self.handleDetectedText(request: request, error: error)
        }

        request.recognitionLevel = .fast
        // Optimizing OCR for memory and speed
        request.usesLanguageCorrection = false

        let requestHandler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])

        do {
            try requestHandler.perform([request])
        } catch {
            print("Failed to perform OCR: \(error.localizedDescription)")
        }

        // CVPixelBuffer is released automatically when going out of scope,
        // fulfilling memory efficiency constraint.
    }

    nonisolated private static func handleDetectedText(request: VNRequest, error: Error?) {
        guard let observations = request.results as? [VNRecognizedTextObservation] else {
            return
        }

        let recognizedText = observations.compactMap { observation in
            observation.topCandidates(1).first?.string
        }.joined(separator: "\n")

        if !recognizedText.isEmpty {
            // In a real implementation, we would debounce this and process it.
            // For now, print to console as per Initial Task requirements.
            print("--- OCR Output ---")
            print(recognizedText)
            print("------------------")
        }
    }
}
