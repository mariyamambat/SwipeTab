//
//  AppDelegate.swift
//  SwipeTab
//
//  Created by ABDUL BASITH A on 05/07/26.
//

import AppKit
import SwiftUI

/// Bridges AppKit's NSStatusItem (menu bar icon) into our SwiftUI app.
/// SwiftUI's MenuBarExtra can be unreliable about actually rendering when
/// the menu bar is crowded — NSStatusItem is the lower-level, battle-tested
/// API that apps like Rectangle use directly.
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem?
    private let loginItemManager = LoginItemManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)


        print("Bundle ID:", Bundle.main.bundleIdentifier ?? "nil")
        print("App Path:", Bundle.main.bundleURL.path)

        setupStatusItem()

        let permissionManager = PermissionManager.shared

        print("Trusted before request: \(permissionManager.isTrusted)")

        if !permissionManager.isTrusted {
            permissionManager.requestPermission()
        }

        print("Trusted after request: \(permissionManager.isTrusted)")

        if permissionManager.isTrusted {
            print("Starting Event Tap")
            EventTapManager.shared.start()
        }
    }

    private func setupStatusItem() {
        // .squareLength gives a fixed-size icon-only status item.
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem?.button {
            // Using a system symbol so it scales/themes correctly automatically.
            button.image = NSImage(
                systemSymbolName: "hand.draw",
                accessibilityDescription: "SwipeTab"
            )
        }

        let menu = NSMenu()

        let loginItem = NSMenuItem(
            title: "Launch at Login",
            action: #selector(toggleLoginItem),
            keyEquivalent: ""
        )
        loginItem.target = self
        loginItem.state = loginItemManager.isEnabled ? .on : .off
        menu.addItem(loginItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(
            title: "Quit SwipeTab",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem?.menu = menu
    }

    @objc private func toggleLoginItem(_ sender: NSMenuItem) {
        let newValue = !loginItemManager.isEnabled
        loginItemManager.setEnabled(newValue)
        sender.state = loginItemManager.isEnabled ? .on : .off
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
