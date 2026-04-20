import Foundation
import Cocoa
import ApplicationServices

@MainActor
class PermissionManager: ObservableObject {
    @Published var hasAccessibilityPermission: Bool = false
    @Published var hasScreenRecordingPermission: Bool = false

    init() {
        checkPermissions()
    }

    func checkPermissions() {
        self.hasAccessibilityPermission = checkAccessibilityPermission()
        self.hasScreenRecordingPermission = checkScreenRecordingPermission()
    }

    func requestPermissions() {
        if !hasAccessibilityPermission {
            requestAccessibilityPermission()
        }
        if !hasScreenRecordingPermission {
            requestScreenRecordingPermission()
        }

        // Re-check after short delay to update UI if user granted permissions
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.checkPermissions()
        }
    }

    private func checkAccessibilityPermission() -> Bool {
        let checkOptPrompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as NSString
        let options = [checkOptPrompt: false] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    private func requestAccessibilityPermission() {
        let checkOptPrompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as NSString
        let options = [checkOptPrompt: true] as CFDictionary
        let _ = AXIsProcessTrustedWithOptions(options)
    }

    private func checkScreenRecordingPermission() -> Bool {
        // macOS 10.15+ Screen Recording check
        guard let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else {
            return false
        }

        // If we can see window titles of other processes, we have screen recording permission
        // Without permission, kCGWindowName is often omitted or restricted.
        // For macOS 14.4+, CGWindowList is deprecated in favor of ScreenCaptureKit,
        // but checking via ScreenCaptureKit requires async which complicates simple state checks.
        // We'll use a basic check here.
        for window in windowList {
            if let windowName = window[kCGWindowName as String] as? String, !windowName.isEmpty {
                return true
            }
        }
        return false
    }

    private func requestScreenRecordingPermission() {
        // Trigger screen recording prompt by attempting to capture
        guard let stream = CGDisplayStream(dispatchQueueDisplay: CGMainDisplayID(), outputWidth: 1, outputHeight: 1, pixelFormat: Int32(kCVPixelFormatType_32BGRA), properties: nil, handler: { _, _, _, _ in }) else {
            return
        }
        stream.start()
        stream.stop()
    }
}
