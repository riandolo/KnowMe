//
//  ReportGenerator.swift
//  KnowMe
//
//  Created by Useful Toys
//  Copyright © 2026 Useful Toys. All rights reserved.
//

import AppKit
import Foundation

// MARK: - ReportGenerator

enum ReportGenerator {

    // MARK: - Public
    
    @MainActor
    static func printReport(store: SystemInfoStore, window: NSWindow?) async {
        let view = await MainActor.run { buildPrintView(store: store) }
        let op = NSPrintOperation(view: view)
        op.printInfo.topMargin = 36
        op.printInfo.bottomMargin = 36
        op.printInfo.leftMargin = 48
        op.printInfo.rightMargin = 48
        if let window {
            op.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
        } else {
            op.run()
        }
    }

    @MainActor
    static func saveAsPDF(store: SystemInfoStore) async {
        let view = await MainActor.run { buildPrintView(store: store) }
        let printInfo = NSPrintInfo.shared.copy() as! NSPrintInfo
        printInfo.topMargin = 36
        printInfo.bottomMargin = 36
        printInfo.leftMargin = 48
        printInfo.rightMargin = 48
        printInfo.jobDisposition = .save

        let dateStr = formattedDate()
        let filename = "KnowMe-\(store.macModel.name.replacingOccurrences(of: " ", with: "-"))-\(dateStr).pdf"
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Downloads")
            .appendingPathComponent(filename)
        printInfo.dictionary().setValue(url, forKey: NSPrintInfo.AttributeKey.jobSavingURL.rawValue)

        let op = NSPrintOperation(view: view, printInfo: printInfo)
        op.showsPrintPanel = false
        op.showsProgressPanel = true
        op.run()
    }
    
    // MARK: - Build View

    @MainActor
    private static func buildPrintView(store: SystemInfoStore) -> NSView {
        let pageWidth: CGFloat = 540
        let attributed = buildAttributedString(store: store, pageWidth: pageWidth)

        let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: pageWidth, height: 10))
        textView.isEditable = false
        textView.isSelectable = false
        textView.drawsBackground = false
        textView.textStorage?.setAttributedString(attributed)

        // Size to fit content
        textView.sizeToFit()
        let height = textView.frame.height + 20
        textView.frame = NSRect(x: 0, y: 0, width: pageWidth, height: height)
        return textView
    }

    // MARK: - Attributed String

    @MainActor
    private static func buildAttributedString(store: SystemInfoStore, pageWidth: CGFloat) -> NSAttributedString {
        let result = NSMutableAttributedString()

        let tealColor = NSColor(red: 0.059, green: 0.431, blue: 0.337, alpha: 1)

        // Header
        result.append(line(
            "KnowMe — System Report",
            font: .systemFont(ofSize: 16, weight: .semibold),
            color: tealColor
        ))
        result.append(line(
            "\(store.macModel.name)  ·  \(formattedDate())",
            font: .systemFont(ofSize: 10),
            color: .secondaryLabelColor,
            spacing: 2
        ))
        result.append(separator(color: tealColor, width: pageWidth))
        result.append(spacer(8))

        // Model
        result.append(sectionTitle("Model", color: tealColor, width: pageWidth))
        let m = store.macModel
        let storageText: String = {
            let total = Int(m.storageTotalGB.rounded())
            let free = Int(m.storageFreeGB.rounded())
            if total > 0 && free > 0 { return "\(total) GB · \(free) GB free" }
            return total > 0 ? "\(total) GB" : "—"
        }()
        for (label, value) in [
            ("Name", m.name),
            ("Year", m.year),
            ("Identifier", m.modelIdentifier),
            ("Catalog", m.catalogNumber),
            ("Serial", m.serialNumber),
            ("Chip", m.chip),
            ("Architecture", m.architecture),
            ("RAM", m.ramGB > 0 ? "\(m.ramGB) GB" : ""),
            ("Storage", storageText),
        ] where !value.isEmpty && value != "0" {
            result.append(row(label: label, value: value))
        }

        // System
        result.append(spacer(6))
        result.append(sectionTitle("System", color: tealColor, width: pageWidth))
        let s = store.systemInfo
        for (label, value) in [
            ("macOS", s.macOSVersion),
            ("Hostname", s.hostname),
            ("User", s.currentUser),
            ("Uptime", s.uptime),
        ] where !value.isEmpty {
            result.append(row(label: label, value: value))
        }

        // Network
        if !store.networkInterfaces.isEmpty {
            result.append(spacer(6))
            result.append(sectionTitle("Network", color: tealColor, width: pageWidth))
            for iface in store.networkInterfaces {
                result.append(row(label: iface.isWiFi ? "Wi-Fi (\(iface.name))" : "\(iface.displayName) (\(iface.name))", value: iface.ip))
                if !iface.macAddress.isEmpty {
                    result.append(row(label: "MAC", value: iface.macAddress))
                }
            }
        }

        // Connected Devices
        if !store.connectedDevices.isEmpty {
            result.append(spacer(6))
            result.append(sectionTitle("Connected Devices", color: tealColor, width: pageWidth))
            for device in store.connectedDevices {
                let label = device.connectionType
                let value = device.vendor.isEmpty ? device.name : "\(device.name) · \(device.vendor)"
                result.append(row(label: label, value: value))
            }
        }

        // Displays
        if !store.displays.isEmpty {
            result.append(spacer(6))
            result.append(sectionTitle("Displays", color: tealColor, width: pageWidth))
            for d in store.displays {
                let type = d.isInternal ? "Built-in" : "External"
                let hdr = d.hdr ? " · HDR" : ""
                result.append(row(label: type, value: "\(d.name) · \(d.resolution) · \(d.refreshRate)\(hdr)"))
            }
        }

        // Battery
        if store.battery.hasBattery {
            result.append(spacer(6))
            result.append(sectionTitle("Battery", color: tealColor, width: pageWidth))
            let charging = store.battery.isCharging ? " · charging" : ""
            for (label, value) in [
                ("Charge", "\(store.battery.percentage)%\(charging)"),
                ("Cycles", "\(store.battery.cycles)"),
                ("Health", store.battery.health),
            ] where !value.isEmpty {
                result.append(row(label: label, value: value))
            }
        }

        // Footer
        result.append(spacer(16))
        result.append(separator(color: NSColor(red: 0.624, green: 0.882, blue: 0.796, alpha: 1), width: pageWidth))
        result.append(spacer(4))
        result.append(line(
            "Generated by KnowMe · Useful Toys · \(formattedDate())",
            font: .systemFont(ofSize: 9),
            color: .tertiaryLabelColor
        ))

        return result
    }

    // MARK: - Helpers

    private static func line(_ text: String, font: NSFont, color: NSColor, spacing: CGFloat = 4) -> NSAttributedString {
        let para = NSMutableParagraphStyle()
        para.paragraphSpacing = spacing
        return NSAttributedString(string: text + "\n", attributes: [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: para,
        ])
    }

    private static func sectionTitle(_ text: String, color: NSColor, width: CGFloat) -> NSAttributedString {
        let result = NSMutableAttributedString()
        let para = NSMutableParagraphStyle()
        para.paragraphSpacing = 4
        result.append(NSAttributedString(string: text + "\n", attributes: [
            .font: NSFont.systemFont(ofSize: 10, weight: .semibold),
            .foregroundColor: color,
            .paragraphStyle: para,
        ]))
        return result
    }

    private static func separator(color: NSColor, width: CGFloat) -> NSAttributedString {
        let para = NSMutableParagraphStyle()
        para.paragraphSpacing = 0
        // Use a series of dashes as separator
        let line = String(repeating: "─", count: 72)
        return NSAttributedString(string: line + "\n", attributes: [
            .font: NSFont.systemFont(ofSize: 6),
            .foregroundColor: color,
            .paragraphStyle: para,
        ])
    }

    private static func spacer(_ points: CGFloat) -> NSAttributedString {
        let para = NSMutableParagraphStyle()
        para.paragraphSpacing = points
        return NSAttributedString(string: "\n", attributes: [
            .font: NSFont.systemFont(ofSize: 2),
            .paragraphStyle: para,
        ])
    }

    private static func row(label: String, value: String) -> NSAttributedString {
        let result = NSMutableAttributedString()
        let para = NSMutableParagraphStyle()
        para.paragraphSpacing = 3
        para.tabStops = [NSTextTab(textAlignment: .left, location: 140)]
        para.defaultTabInterval = 140

        result.append(NSAttributedString(string: label + "\t", attributes: [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: NSColor.secondaryLabelColor,
            .paragraphStyle: para,
        ]))
        result.append(NSAttributedString(string: value + "\n", attributes: [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: para,
        ]))

        return result
    }

    private static func formattedDate() -> String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        f.locale = Locale(identifier: "en_US")
        return f.string(from: Date())
    }
}
