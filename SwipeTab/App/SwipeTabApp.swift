//
//  SwipeTabApp.swift
//  SwipeTab
//
//  Created by ABDUL BASITH A on 03/07/26.
//

import SwiftUI

@main
struct SwipeTabApp: App {

    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // Empty settings scene — we have no windows, everything lives in
        // the status item's menu. Settings{} is the lightest valid scene
        // SwiftUI allows for an app with no visible window.
        Settings {
            EmptyView()
        }
    }
}
