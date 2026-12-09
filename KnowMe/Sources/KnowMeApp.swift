//
//  KnowMeApp.swift
//  KnowMe
//
//  Created by Useful Toys
//  Copyright © 2026 Useful Toys
//

import SwiftUI

@main
struct KnowMeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}
