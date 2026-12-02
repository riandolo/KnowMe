//
//  SystemInfoStore.swift
//  KnowMe
//
//  Created by Useful Toys
//  Copyright © 2026 Useful Toys. All rights reserved.
//

import Foundation
import Combine

@MainActor
final class SystemInfoStore: ObservableObject {

    // MARK: - Published State

    @Published var macModel = MacModel()
    @Published var systemInfo = SystemInfo()
    @Published var networkInterfaces: [NetworkInterface] = []
    @Published var displays: [DisplayInfo] = []
    @Published var battery = BatteryInfo()
    @Published var connectedDevices: [ConnectedDevice] = []
    @Published var isLoading = false

    // MARK: - Init

    init() {
        Task { await load() }
    }

    // MARK: - Load

    func load() async {
        isLoading = true
        async let model = SystemInfoGatherer.getMacModel()
        async let system = SystemInfoGatherer.getSystemInfo()
        async let network = SystemInfoGatherer.getNetworkInterfaces()
        async let disps = SystemInfoGatherer.getDisplays()
        async let bat = SystemInfoGatherer.getBattery()
        async let devices = SystemInfoGatherer.getConnectedDevices()
        (macModel, systemInfo, networkInterfaces, displays, battery, connectedDevices) =
            await (model, system, network, disps, bat, devices)
        isLoading = false
    }
}
