//
//  KnowMeApp.swift
//  KnowMe
//
//  Created by Useful Toys
//  Copyright © 2026 Useful Toys. All rights reserved.
//

import SwiftUI
import Sparkle

@main
struct KnowMeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    private let updaterController: SPUStandardUpdaterController

    init() {
        updaterController = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
    }

    var body: some Scene {
        Settings { EmptyView() }
    }
}
