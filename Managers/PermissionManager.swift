//
//  PermissionManager.swift
//  SwipeTab
//
//  Created by ABDUL BASITH A on 03/07/26.
//

import Foundation
import ApplicationServices

/// Checks and requests macOS Accessibility permission, which is required
/// before this app can create a system-wide CGEvent tap (see EventTapManager).
final class PermissionManager {

    static let shared = PermissionManager()

    private init() {}

    /// Whether this app currently has Accessibility trust granted.
    var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Triggers macOS to prompt the user for Accessibility permission, or
    /// nudge them toward System Settings if a prompt can't be shown directly.
    func requestPermission() {
        let options = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ] as CFDictionary

        AXIsProcessTrustedWithOptions(options)
    }
}
