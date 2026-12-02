//
//  SystemInfo.swift
//  KnowMe
//
//  Created by Useful Toys
//  Copyright © 2026 Useful Toys. All rights reserved.
//

import Foundation

// MARK: - Models

struct MacModel {
    var name: String = ""
    var year: String = ""
    var modelIdentifier: String = ""
    var catalogNumber: String = ""
    var serialNumber: String = ""
    var chip: String = ""
    var architecture: String = ""
    var ramGB: Int = 0
    var storageTotalGB: Double = 0
    var storageFreeGB: Double = 0
}

struct SystemInfo {
    var macOSVersion: String = ""
    var hostname: String = ""
    var currentUser: String = ""
    var uptime: String = ""
}

struct NetworkInterface {
    var name: String
    var displayName: String
    var ip: String
    var macAddress: String
    var isWiFi: Bool
}

struct DisplayInfo {
    var name: String
    var resolution: String
    var refreshRate: String
    var hdr: Bool
    var isInternal: Bool
}

struct BatteryInfo {
    var percentage: Int = 0
    var cycles: Int = 0
    var health: String = ""
    var isCharging: Bool = false
    var hasBattery: Bool = false
}

struct ConnectedDevice: Identifiable {
    let id = UUID()
    var name: String
    var vendor: String
    var connectionType: String
}
