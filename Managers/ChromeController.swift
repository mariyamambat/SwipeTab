//
//  ChromeController.swift
//  SwipeTab
//
//  Created by ABDUL BASITH A on 05/07/26.
//
import Foundation
import AppKit

final class ChromeController {

    static let shared = ChromeController()

    private let chromeBundleID = "com.google.Chrome"

    private init() {}

    func switchTab(direction: SwipeDirection) {

        guard let frontmostApp = NSWorkspace.shared.frontmostApplication,
              frontmostApp.bundleIdentifier == chromeBundleID else {
            print("ChromeController: Chrome is not frontmost, ignoring swipe")
            return
        }

        switch direction {
        case .left:
            postTabSwitchKeystroke(previous: true)
        case .right:
            postTabSwitchKeystroke(previous: false)
        }
    }

    private func postTabSwitchKeystroke(previous: Bool) {

        let character: Character = previous ? "[" : "]"

        guard let keyCode = KeyCodeHelper.virtualKeyCode(for: character) else {
            print("ChromeController: couldn't resolve keycode for '\(character)' on current layout")
            return
        }

        let source = CGEventSource(stateID: .hidSystemState)

        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false) else {
            print("ChromeController: failed to create synthetic key events")
            return
        }

        keyDown.flags = [.maskCommand, .maskShift]
        keyUp.flags = [.maskCommand, .maskShift]

        keyDown.post(tap: .cgSessionEventTap)
        keyUp.post(tap: .cgSessionEventTap)

        print("ChromeController: sent \(previous ? "previous" : "next") tab shortcut")
    }
}
