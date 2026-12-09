//
//  AppDelegate.swift
//  KnowMe
//
//  Created by Useful Toys
//  Copyright © 2026 Useful Toys
//

import AppKit
import SwiftUI
import Sparkle

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    var popover: NSPopover!
    private var mainWindowController: NSWindowController?
    private var store = SystemInfoStore()

    private let updaterController = SPUStandardUpdaterController(
        startingUpdater: true,
        updaterDelegate: nil,
        userDriverDelegate: nil
    )

    // MARK: - Launch

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.appearance = NSAppearance(named: .aqua)
        NSApp.setActivationPolicy(.accessory)
        setupStatusItem()
        setupPopover()
    }

    // MARK: - Status Item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }
        button.image = makeStatusImage()
        button.title = ""
        button.action = #selector(togglePopover)
        button.target = self
    }

    private func makeStatusImage() -> NSImage {
        let size = NSSize(width: 26, height: 16)
        let image = NSImage(size: size, flipped: false) { rect in
            NSColor(red: 0.082, green: 0.541, blue: 0.412, alpha: 1).setFill()
            NSBezierPath(roundedRect: rect, xRadius: 4, yRadius: 4).fill()

            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 11, weight: .bold),
                .foregroundColor: NSColor.white
            ]
            let text = NSAttributedString(string: "KM", attributes: attributes)
            let textSize = text.size()
            text.draw(at: NSPoint(x: (rect.width - textSize.width) / 2,
                                  y: (rect.height - textSize.height) / 2))
            return true
        }
        image.isTemplate = false
        return image
    }

    // MARK: - Popover

    private func setupPopover() {
        popover = NSPopover()
        popover.contentSize = NSSize(width: 320, height: 320)
        popover.behavior = .transient
        let hostingController = NSHostingController(
            rootView: MenuBarView(
                onShowAll: showMainWindow,
                onShowAbout: showAboutWindow,
                onCheckForUpdates: checkForUpdates
            )
                .environmentObject(store)
                .preferredColorScheme(.light)
        )
        hostingController.view.wantsLayer = true
        hostingController.view.layer?.backgroundColor = NSColor.white.cgColor
        popover.contentViewController = hostingController
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    // MARK: - Updates

    func checkForUpdates() {
        popover.performClose(nil)
        NSApp.activate(ignoringOtherApps: true)
        updaterController.checkForUpdates(nil)
    }

    // MARK: - Main Window

    func showMainWindow() {
        popover.performClose(nil)

        if mainWindowController == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 660, height: 780),
                styleMask: [.titled, .closable, .resizable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            window.title = "KnowMe"
            window.center()
            window.contentViewController = NSHostingController(
                rootView: MainWindowView()
                    .environmentObject(store)
                    .preferredColorScheme(.light)
            )
            window.setFrameAutosaveName("KnowMeMainWindow")
            mainWindowController = NSWindowController(window: window)
        }

        mainWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - Quit

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private var aboutWindowController: NSWindowController?

    func showAboutWindow() {
        if aboutWindowController == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 280, height: 320),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.title = "About KnowMe"
            window.center()
            window.contentViewController = NSHostingController(
                rootView: AboutView()
                    .preferredColorScheme(.light)
            )
            window.setFrameAutosaveName("KnowMeAboutWindow")
            aboutWindowController = NSWindowController(window: window)
        }
        aboutWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
