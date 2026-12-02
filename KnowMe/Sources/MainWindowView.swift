//
//  MainWindowView.swift
//  KnowMe
//
//  Created by Useful Toys
//  Copyright © 2026 Useful Toys. All rights reserved.
//

import SwiftUI

// MARK: - Colors

private extension Color {
    static let sectionHeaderBackground = Color(red: 0.082, green: 0.541, blue: 0.412) // #158a69
    static let sectionHeaderBorder     = Color(red: 0.039, green: 0.322, blue: 0.251) // #0a5240
    static let sectionHeaderText       = Color.white
}

// MARK: - MainWindowView

struct MainWindowView: View {
    @EnvironmentObject var store: SystemInfoStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {

                // Header
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(headerTitle)
                            .font(.title2.bold())
                        Text(headerSubtitle)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()

                    Button {
                        Task {
                            if let window = NSApp.keyWindow {
                                await ReportGenerator.printReport(store: store, window: window)
                            }
                        }
                    } label: {
                        Label("Print", systemImage: "printer")
                            .font(.subheadline)
                    }
                    .buttonStyle(.bordered)
                    .disabled(store.isLoading)

                    Button {
                        Task {
                            await ReportGenerator.saveAsPDF(store: store)
                        }
                    } label: {
                        Label("Download", systemImage: "arrow.down.circle")
                            .font(.subheadline)
                    }
                    .buttonStyle(.bordered)
                    .disabled(store.isLoading)

                    Button {
                        Task { await store.load() }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                            .font(.subheadline)
                    }
                    .buttonStyle(.bordered)
                    .disabled(store.isLoading)
                    .overlay {
                        if store.isLoading {
                            ProgressView().scaleEffect(0.6)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 12)

                Divider()
                    .padding(.horizontal, 16)

                VStack(alignment: .leading, spacing: 12) {

                    // MARK: Model
                    KMSection(title: "Model", icon: "laptopcomputer") {
                        KMGrid([
                            ("Name",         store.macModel.name),
                            ("Year",         store.macModel.year),
                            ("Identifier",   store.macModel.modelIdentifier),
                            ("Catalog",      store.macModel.catalogNumber),
                            ("Serial",       store.macModel.serialNumber),
                            ("Chip",         store.macModel.chip),
                            ("Architecture", store.macModel.architecture),
                            ("RAM",          store.macModel.ramGB > 0 ? "\(store.macModel.ramGB) GB" : ""),
                            ("Storage",      storageText),
                        ])
                    }

                    // MARK: System
                    KMSection(title: "System", icon: "gearshape") {
                        KMGrid([
                            ("macOS",    store.systemInfo.macOSVersion),
                            ("Hostname", store.systemInfo.hostname),
                            ("User",     store.systemInfo.currentUser),
                            ("Uptime",   store.systemInfo.uptime),
                        ])
                    }

                    // MARK: Network
                    KMSection(title: "Network", icon: "network") {
                        if store.networkInterfaces.isEmpty {
                            Text("No active network interfaces")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .padding(.vertical, 8)
                        } else {
                            ForEach(Array(store.networkInterfaces.enumerated()), id: \.offset) { index, iface in
                                KMNetworkRow(iface: iface)
                                if index < store.networkInterfaces.count - 1 {
                                    Divider().padding(.horizontal, 16)
                                }
                            }
                        }
                    }

                    // MARK: Connected Devices
                    KMSection(title: "Connected Devices", icon: "cable.connector") {
                        if store.connectedDevices.isEmpty {
                            Text("No devices detected")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .padding(.vertical, 8)
                        } else {
                            ForEach(store.connectedDevices) { device in
                                KMDeviceRow(device: device)
                            }
                        }
                    }

                    // MARK: Displays
                    KMSection(title: "Displays", icon: "display") {
                        if store.displays.isEmpty {
                            Text("No displays detected")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .padding(.vertical, 8)
                        } else {
                            ForEach(Array(store.displays.enumerated()), id: \.offset) { index, d in
                                KMGrid([
                                    ("Name",       d.name),
                                    ("Type",       d.isInternal ? "Built-in" : "External"),
                                    ("Resolution", d.resolution),
                                    ("Refresh",    d.refreshRate),
                                    ("HDR",        d.hdr ? "Yes" : "No"),
                                ])
                                if index < store.displays.count - 1 {
                                    Divider().padding(.horizontal, 16)
                                }
                            }
                        }
                    }

                    // MARK: Battery
                    if store.battery.hasBattery {
                        KMSection(title: "Battery", icon: "battery.75") {
                            KMGrid([
                                ("Charge",  "\(store.battery.percentage)%" + (store.battery.isCharging ? " · charging" : "")),
                                ("Cycles",  "\(store.battery.cycles)"),
                                ("Health",  store.battery.health),
                            ])
                        }
                    }
                }
                .padding(16)
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
        .frame(minWidth: 480, minHeight: 520)
    }

    // MARK: - Helpers

    private var headerTitle: String {
        var parts: [String] = []
        if !store.macModel.name.isEmpty { parts.append(store.macModel.name) }
        if !store.macModel.year.isEmpty { parts.append(store.macModel.year) }
        return parts.isEmpty ? "KnowMe" : parts.joined(separator: " ")
    }

    private var headerSubtitle: String {
        var parts: [String] = []
        if !store.macModel.chip.isEmpty { parts.append(store.macModel.chip) }
        if store.macModel.ramGB > 0 { parts.append("\(store.macModel.ramGB) GB RAM") }
        return parts.joined(separator: " · ")
    }

    private var storageText: String {
        let total = Int(store.macModel.storageTotalGB.rounded())
        let free  = Int(store.macModel.storageFreeGB.rounded())
        if total > 0 && free > 0 { return "\(total) GB · \(free) GB free" }
        if total > 0 { return "\(total) GB" }
        return "—"
    }
}

// MARK: - KMSection

struct KMSection<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundColor(.sectionHeaderText)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.sectionHeaderText)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.sectionHeaderBackground)

            Divider()
                .overlay(Color.sectionHeaderBorder)

            VStack(alignment: .leading, spacing: 0) {
                content()
            }
        }
        .background(Color(NSColor.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.sectionHeaderBorder, lineWidth: 0.5)
        )
    }
}

// MARK: - KMGrid

struct KMGrid: View {
    let rows: [(String, String)]

    init(_ rows: [(String, String)]) {
        self.rows = rows.filter { !$0.1.isEmpty && $0.1 != "0" && $0.1 != "0 GB" }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(alignment: .top, spacing: 12) {
                    Text(row.0)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .frame(width: 90, alignment: .trailing)
                    Text(row.1)
                        .font(.body)
                        .textSelection(.enabled)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
                .background(index % 2 == 0
                    ? Color(NSColor.controlBackgroundColor)
                    : Color(NSColor.windowBackgroundColor))
            }
        }
    }
}

// MARK: - KMNetworkRow

struct KMNetworkRow: View {
    let iface: NetworkInterface

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: iface.isWiFi ? "wifi" : "cable.connector.horizontal")
                .font(.body)
                .foregroundColor(.secondary)
                .frame(width: 90, alignment: .trailing)
            VStack(alignment: .leading, spacing: 3) {
                Text(iface.displayName + " (\(iface.name))")
                    .font(.body.weight(.medium))
                Text(iface.ip)
                    .font(.body)
                    .textSelection(.enabled)
                if !iface.macAddress.isEmpty {
                    Text("MAC: \(iface.macAddress)")
                        .font(.body)
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

// MARK: - KMDeviceRow

struct KMDeviceRow: View {
    let device: ConnectedDevice

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: device.connectionType == "Thunderbolt" ? "bolt" : "cable.connector")
                .font(.body)
                .foregroundColor(.secondary)
                .frame(width: 90, alignment: .trailing)
            VStack(alignment: .leading, spacing: 2) {
                Text(device.name)
                    .font(.body.weight(.medium))
                if !device.vendor.isEmpty {
                    Text(device.vendor)
                        .font(.callout)
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
            Text(device.connectionType)
                .font(.callout)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.sectionHeaderBackground)
                .foregroundColor(.sectionHeaderText)
                .clipShape(Capsule())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}
