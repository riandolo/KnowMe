//
//  SystemInfoGatherer.swift
//  KnowMe
//
//  Created by Useful Toys
//  Copyright © 2026 Useful Toys. All rights reserved.
//

import Foundation
import IOKit
import SystemConfiguration
import AppKit
import CoreWLAN

// MARK: - SystemInfoGatherer

enum SystemInfoGatherer {

    // MARK: - Mac Model

    static func getMacModel() async -> MacModel {
        var model = MacModel()

        // IOKit: model identifier
        let entry = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPlatformExpertDevice"))
        defer { IOObjectRelease(entry) }

        if let modelProp = IORegistryEntryCreateCFProperty(entry, "model" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? Data {
            model.modelIdentifier = String(data: modelProp, encoding: .utf8)?
                .trimmingCharacters(in: .controlCharacters) ?? ""
        }

        // system_profiler JSON: name, chip, RAM
        let spJSON = await shell("system_profiler SPHardwareDataType -json")
        if let data = spJSON.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let hw = (json["SPHardwareDataType"] as? [[String: Any]])?.first {

            model.name = hw["machine_name"] as? String ?? ""
            model.chip = hw["chip_type"] as? String ?? hw["cpu_type"] as? String ?? ""

            if let ramStr = hw["physical_memory"] as? String {
                let digits = ramStr.filter { $0.isNumber }
                model.ramGB = Int(digits) ?? 0
            }
        }

        // system_profiler plain text: catalog number (Model Number field)
        let spPlain = await shell("system_profiler SPHardwareDataType")
        for line in spPlain.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("Model Number:") {
                model.catalogNumber = trimmed
                    .replacingOccurrences(of: "Model Number:", with: "")
                    .trimmingCharacters(in: .whitespaces)
            }
            if trimmed.hasPrefix("Serial Number (system):") {
                model.serialNumber = trimmed
                    .replacingOccurrences(of: "Serial Number (system):", with: "")
                    .trimmingCharacters(in: .whitespaces)
            }
        }
        
        // Year from SystemProfiler plist — same source as "About This Mac"
        let plistPath = NSHomeDirectory() + "/Library/Preferences/com.apple.SystemProfiler.plist"
        let plistOut = await shell("defaults read '\(plistPath)' ModelNames")
        for line in plistOut.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.contains("=") else { continue }
            let parts = trimmed.components(separatedBy: "=")
            guard parts.count >= 2 else { continue }
            let value = parts[1]
                .trimmingCharacters(in: .whitespaces)
                .trimmingCharacters(in: CharacterSet(charactersIn: "\";"))
            let year = extractYear(from: value)
            if !year.isEmpty {
                model.year = year
                break
            }
        }

        // Architecture
        var sysinfo = utsname()
        uname(&sysinfo)
        let machine = withUnsafeBytes(of: &sysinfo.machine) { ptr -> String in
            let bytes = ptr.bindMemory(to: CChar.self)
            return String(cString: bytes.baseAddress!)
        }
        model.architecture = machine.contains("arm") ? "Apple Silicon" : "Intel"

        // Storage
        if let attrs = try? FileManager.default.attributesOfFileSystem(forPath: "/"),
           let total = attrs[.systemSize] as? Int64,
           let free = attrs[.systemFreeSize] as? Int64 {
            model.storageTotalGB = Double(total) / 1_000_000_000
            model.storageFreeGB = Double(free) / 1_000_000_000
        }

        return model
    }
    

    // MARK: - System Info

    static func getSystemInfo() async -> SystemInfo {
        var info = SystemInfo()
        let version = ProcessInfo.processInfo.operatingSystemVersion
        info.macOSVersion = "macOS \(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
        info.hostname = Host.current().localizedName ?? ""
        info.currentUser = NSUserName()
        info.uptime = uptimeString()
        return info
    }

    // MARK: - Network

    static func getNetworkInterfaces() async -> [NetworkInterface] {
        var result: [NetworkInterface] = []

        guard let ifList = SCNetworkInterfaceCopyAll() as? [SCNetworkInterface] else { return result }

        // Build IP map via getifaddrs
        var ipMap: [String: [String]] = [:]
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        if getifaddrs(&ifaddr) == 0 {
            var ptr = ifaddr
            while let current = ptr {
                let name = String(cString: current.pointee.ifa_name)
                let family = current.pointee.ifa_addr?.pointee.sa_family
                if family == UInt8(AF_INET) {
                    var addr = current.pointee.ifa_addr!.withMemoryRebound(to: sockaddr_in.self, capacity: 1) {
                        $0.pointee.sin_addr
                    }
                    var ipStr = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
                    inet_ntop(AF_INET, &addr, &ipStr, socklen_t(INET_ADDRSTRLEN))
                    let ip = String(cString: ipStr)
                    if ip != "127.0.0.1" {
                        ipMap[name, default: []].append(ip)
                    }
                }
                ptr = current.pointee.ifa_next
            }
            freeifaddrs(ifaddr)
        }

        // MAC address via IOKit
        func macAddress(for bsdName: String) -> String {
            var macStr = ""
            let matchingDict = IOBSDNameMatching(kIOMainPortDefault, 0, bsdName)
            var service = IOServiceGetMatchingService(kIOMainPortDefault, matchingDict)
            while service != 0 {
                if let macData = IORegistryEntryCreateCFProperty(
                    service, "IOMACAddress" as CFString, kCFAllocatorDefault, 0
                )?.takeRetainedValue() as? Data {
                    macStr = macData.map { String(format: "%02x", $0) }.joined(separator: ":")
                    IOObjectRelease(service)
                    break
                }
                var parent: io_object_t = 0
                IORegistryEntryGetParentEntry(service, kIOServicePlane, &parent)
                IOObjectRelease(service)
                service = parent
            }
            return macStr
        }

        for iface in ifList {
                    guard let bsdName = SCNetworkInterfaceGetBSDName(iface) as String? else { continue }
                    guard let ips = ipMap[bsdName], !ips.isEmpty else { continue }

                    let ifType = SCNetworkInterfaceGetInterfaceType(iface) as String? ?? ""
                    let isWiFi = ifType == (kSCNetworkInterfaceTypeIEEE80211 as String)
                    let displayName = SCNetworkInterfaceGetLocalizedDisplayName(iface) as String? ?? bsdName

                    result.append(NetworkInterface(
                        name: bsdName,
                        displayName: displayName,
                        ip: ips.joined(separator: ", "),
                        macAddress: macAddress(for: bsdName),
                        isWiFi: isWiFi
                    ))
                }

                return result
            }

    // MARK: - Displays

    static func getDisplays() async -> [DisplayInfo] {
        // NSScreen must be accessed on the main thread
        return await MainActor.run {
            NSScreen.screens.map { screen in
                let backing = screen.backingScaleFactor
                let w = Int(screen.frame.width * backing)
                let h = Int(screen.frame.height * backing)

                let refreshRate: String
                if #available(macOS 12.0, *) {
                    refreshRate = "\(Int(screen.maximumFramesPerSecond)) Hz"
                } else {
                    refreshRate = "—"
                }

                let hdr: Bool
                if #available(macOS 10.15, *) {
                    hdr = screen.maximumPotentialExtendedDynamicRangeColorComponentValue > 1.0
                } else {
                    hdr = false
                }

                // isInternal: check if this screen is the built-in display
                let isInternal = screen.localizedName.lowercased().contains("built-in")
                    || screen.localizedName.lowercased().contains("liquid retina")
                    || screen.localizedName.lowercased().contains("retina")

                return DisplayInfo(
                    name: screen.localizedName,
                    resolution: "\(w) × \(h)",
                    refreshRate: refreshRate,
                    hdr: hdr,
                    isInternal: isInternal
                )
            }
        }
    }

    // MARK: - Battery

    static func getBattery() async -> BatteryInfo {
        var info = BatteryInfo()

        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return info }
        defer { IOObjectRelease(service) }

        info.hasBattery = true

        // Charge percentage
        if let cap = ioIntProperty(service, "CurrentCapacity"),
           let max = ioIntProperty(service, "MaxCapacity"), max > 0 {
            info.percentage = Int(Double(cap) / Double(max) * 100)
        }

        // Cycle count
        if let cycles = ioIntProperty(service, "CycleCount") {
            info.cycles = cycles
        }

        // Charging state
        if let charging = IORegistryEntryCreateCFProperty(
            service, "IsCharging" as CFString, kCFAllocatorDefault, 0
        )?.takeRetainedValue() as? Bool {
            info.isCharging = charging
        }

        // Health — use AppleRawMaxCapacity vs DesignCapacity (correct on Apple Silicon)
        let rawMax = ioIntProperty(service, "AppleRawMaxCapacity")
            ?? ioIntProperty(service, "MaxCapacity")
        if let raw = rawMax,
           let design = ioIntProperty(service, "DesignCapacity"), design > 0 {
            let pct = min(100, Int(Double(raw) / Double(design) * 100))
            info.health = "\(pct)%"
        }

        return info
    }
    
    // MARK: - Connected Devices

    static func getConnectedDevices() async -> [ConnectedDevice] {
        var devices: [ConnectedDevice] = []

        // USB via IOKit
        for matchClass in ["IOUSBDevice", "IOUSBHostDevice"] {
            let matching = IOServiceMatching(matchClass)
            var iter: io_iterator_t = 0
            guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iter) == KERN_SUCCESS else { continue }
            defer { IOObjectRelease(iter) }

            var service = IOIteratorNext(iter)
            while service != 0 {
                defer {
                    IOObjectRelease(service)
                    service = IOIteratorNext(iter)
                }

                let name = ioStringProperty(service, "USB Product Name")
                    ?? ioStringProperty(service, "IORegistryEntryName")
                    ?? "Unknown"
                let vendor = ioStringProperty(service, "USB Vendor Name") ?? ""

                let lower = name.lowercased()
                if lower.contains("hub") || lower.contains("root") || lower.contains("controller") { continue }
                if name == "Unknown" && vendor.isEmpty { continue }

                devices.append(ConnectedDevice(name: name, vendor: vendor, connectionType: "USB"))
            }
        }

        // Thunderbolt via system_profiler
        let tbOutput = await shell("system_profiler SPThunderboltDataType -json")
        if let data = tbOutput.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let tbItems = json["SPThunderboltDataType"] as? [[String: Any]] {
            for item in tbItems {
                if let connections = item["_items"] as? [[String: Any]] {
                    for conn in connections {
                        let name = conn["device_name_key"] as? String ?? ""
                        let vendor = conn["vendor_name_key"] as? String ?? ""
                        let lower = name.lowercased()
                        if name.isEmpty || lower.contains("thunderbolt") || lower.contains("cable") { continue }
                        devices.append(ConnectedDevice(name: name, vendor: vendor, connectionType: "Thunderbolt"))
                    }
                }
            }
        }

        // Deduplicate
        var seen = Set<String>()
        return devices.filter { seen.insert("\($0.name)|\($0.vendor)").inserted }
    }

    // MARK: - Helpers

    static func shell(_ cmd: String) async -> String {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.launchPath = "/bin/zsh"
                process.arguments = ["-c", cmd]
                let pipe = Pipe()
                process.standardOutput = pipe
                process.standardError = Pipe()
                try? process.run()
                process.waitUntilExit()
                let output = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
                continuation.resume(returning: output)
            }
        }
    }

    private static func extractYear(from string: String) -> String {
        let pattern = #"((?:Early|Mid|Late)\s+20\d{2}|20\d{2})"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: string, range: NSRange(string.startIndex..., in: string)),
              let swiftRange = Range(match.range(at: 1), in: string) else {
            return ""
        }
        return String(string[swiftRange])
    }
    
    

    private static func ioStringProperty(_ service: io_service_t, _ key: String) -> String? {
        guard let val = IORegistryEntryCreateCFProperty(
            service, key as CFString, kCFAllocatorDefault, 0
        )?.takeRetainedValue() as? String else { return nil }
        let trimmed = val.trimmingCharacters(in: .controlCharacters)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func ioIntProperty(_ service: io_service_t, _ key: String) -> Int? {
        IORegistryEntryCreateCFProperty(
            service, key as CFString, kCFAllocatorDefault, 0
        )?.takeRetainedValue() as? Int
    }

    private static func uptimeString() -> String {
        var tv = timeval()
        var mib = [CTL_KERN, KERN_BOOTTIME]
        var size = MemoryLayout<timeval>.stride
        sysctl(&mib, 2, &tv, &size, nil, 0)
        let bootTime = Date(timeIntervalSince1970: Double(tv.tv_sec))
        let elapsed = Int(Date().timeIntervalSince(bootTime))
        let days = elapsed / 86400
        let hours = (elapsed % 86400) / 3600
        let minutes = (elapsed % 3600) / 60
        if days > 0 { return "\(days)d \(hours)h \(minutes)m" }
        if hours > 0 { return "\(hours)h \(minutes)m" }
        return "\(minutes)m"
    }
}
