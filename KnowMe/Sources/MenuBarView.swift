//
//  MenuBarView.swift
//  KnowMe
//
//  Created by Useful Toys
//  Copyright © 2026 Useful Toys
//

import SwiftUI

// MARK: - Colors

private extension Color {
    static let indigoBackground = Color(red: 0.082, green: 0.541, blue: 0.412) // #158a69
    static let indigoBorder     = Color(red: 0.039, green: 0.322, blue: 0.251) // #0a5240
    static let indigoText       = Color.white
}


// MARK: - MenuBarView

struct MenuBarView: View {
    let onShowAll: () -> Void
    let onShowAbout: () -> Void
    let onCheckForUpdates: () -> Void
    @EnvironmentObject var store: SystemInfoStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {

            // Model
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "laptopcomputer")
                    .font(.title3)
                    .foregroundColor(.secondary)
                VStack(alignment: .leading, spacing: 3) {
                    Text(modelSummary)
                        .font(.headline)
                    Text(modelDetail)
                        .font(.body)
                        .foregroundColor(.secondary)
                    Text(store.macModel.serialNumber)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .textSelection(.enabled)
                    Text(store.systemInfo.macOSVersion)
                        .font(.body)
                        .foregroundColor(.secondary)
                }
            }

            Divider()

            // System
            PopoverRow(label: "Hostname", value: store.systemInfo.hostname)
            PopoverRow(label: "User",     value: store.systemInfo.currentUser)
            PopoverRow(label: "Disk",     value: diskText)

            Divider()

            // Network
            if store.networkInterfaces.isEmpty {
                PopoverRow(label: "IP", value: "—")
            } else {
                ForEach(store.networkInterfaces, id: \.name) { iface in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: iface.isWiFi ? "wifi" : "cable.connector.horizontal")
                            .font(.body)
                            .foregroundColor(.primary)
                            .frame(width: 20)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(iface.ip)
                                .font(.body.weight(.medium))
                                .textSelection(.enabled)
                            Text(iface.displayName)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                }
            }

            Divider()

            // Show all — indigo button
            Button(action: onShowAll) {
                HStack {
                    Image(systemName: "list.bullet.rectangle")
                    Text("Show all")
                        .font(.body.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(Color.indigoBackground)
                .foregroundColor(.indigoText)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.indigoBorder, lineWidth: 0.5)
                )
            }
            .buttonStyle(.plain)
            .disabled(store.isLoading)

            if store.isLoading {
                HStack {
                    Spacer()
                    ProgressView().scaleEffect(0.7)
                    Spacer()
                }
            }

            Divider()

            Button("About KnowMe") {
                onShowAbout()
            }
            .buttonStyle(.plain)
            .font(.body)
            .foregroundColor(.primary)
            .frame(maxWidth: .infinity)

            Button("Check for Updates…") {
                onCheckForUpdates()
            }
            .buttonStyle(.plain)
            .font(.body)
            .foregroundColor(.primary)
            .frame(maxWidth: .infinity)

            Divider()

            Button("Quit KnowMe") {
                NSApp.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.body.weight(.bold))
            .foregroundColor(.primary)
            .frame(maxWidth: .infinity)
        }
        .padding(16)
        .frame(width: 320)
        .background(Color.white)
    }

    private var modelSummary: String {
        let m = store.macModel
        var parts: [String] = []
        if !m.name.isEmpty { parts.append(m.name) }
        if !m.chip.isEmpty { parts.append(m.chip) }
        if m.ramGB > 0 { parts.append("\(m.ramGB) GB") }
        return parts.joined(separator: " · ")
    }

    private var modelDetail: String {
        let m = store.macModel
        var parts: [String] = []
        if !m.year.isEmpty { parts.append(m.year) }
        if !m.catalogNumber.isEmpty { parts.append(m.catalogNumber) }
        return parts.joined(separator: " · ")
    }

    private var diskText: String {
        let total = Int(store.macModel.storageTotalGB.rounded())
        let free  = Int(store.macModel.storageFreeGB.rounded())
        if total > 0 && free > 0 { return "\(total) GB · \(free) GB free" }
        if total > 0 { return "\(total) GB" }
        return "—"
    }
}

// MARK: - PopoverRow

struct PopoverRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label)
                .font(.body.weight(.medium))
                .foregroundColor(.primary)
                .frame(width: 70, alignment: .trailing)
            Text(value)
                .font(.body)
                .foregroundColor(.secondary)
                .textSelection(.enabled)
            Spacer()
        }
    }
}
