//
//  LoginItemManager.swift
//  SwipeTab
//
//  Created by ABDUL BASITH A on 05/07/26.
//

import Foundation
import ServiceManagement
import Combine

/// Manages whether SwipeTab launches automatically at login, using the
/// modern SMAppService API (macOS 13+). No separate helper app target is
/// needed — this registers the main app bundle itself as a login item.
final class LoginItemManager: ObservableObject {

    @Published private(set) var isEnabled: Bool = false

    init() {
        refreshStatus()
    }

    /// Reads the actual current registration status from the system,
    /// rather than trusting our own cached assumption.
    func refreshStatus() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }

    /// Enables or disables launch-at-login.
    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            refreshStatus()
        } catch {
            print("LoginItemManager: failed to update login item — \(error)")
            refreshStatus()
        }
    }
}
