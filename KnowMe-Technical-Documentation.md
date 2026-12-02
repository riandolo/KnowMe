# KnowMe — Technical Documentation

Internal reference for development, maintenance, and future work on KnowMe.

---

## Overview

KnowMe is a macOS menu bar utility built with Swift and SwiftUI. It gathers system information using native APIs (IOKit, SystemConfiguration, AppKit) and shell calls to `system_profiler`, and presents it in a menu bar popover and a full report window.

- **Bundle identifier**: `com.usefultoys.KnowMe`
- **Minimum macOS**: 13.5
- **Architecture**: Universal Binary (Apple Silicon + Intel)
- **Distribution**: Direct download from usefultoys.me, not currently App Store compatible (see [App Store Path](#app-store-path) below)

---

## Project Structure

```
KnowMe/
├── KnowMe/
│   ├── Sources/
│   │   ├── KnowMeApp.swift          // App entry point, Sparkle updater init
│   │   ├── AppDelegate.swift        // Status item, popover, window management
│   │   ├── SystemInfo.swift         // Data model structs
│   │   ├── SystemInfoGatherer.swift // Data collection (IOKit, shell, etc.)
│   │   ├── SystemInfoStore.swift    // @MainActor ObservableObject, shared state
│   │   ├── MenuBarView.swift        // Popover UI
│   │   ├── MainWindowView.swift     // Full report window UI
│   │   ├── AboutView.swift          // About window
│   │   └── ReportGenerator.swift    // Print and PDF export
│   └── Resources/
│       └── Info.plist
```

---

## Architecture

### Data flow

```
SystemInfoGatherer (async static functions)
        ↓
SystemInfoStore (@MainActor ObservableObject)
        ↓
   ┌────┴────┐
MenuBarView  MainWindowView
   (popover)    (full window)
```

Both views observe the same `SystemInfoStore` instance via `@EnvironmentObject`, injected once from `AppDelegate`. Data is gathered exactly once per refresh and shared — no duplicate system calls between the popover and the full window.

### Concurrency model

- `SystemInfoGatherer` exposes `async` static functions. Most read from IOKit or run shell commands via `Process`, wrapped in `withCheckedContinuation` to bridge into Swift concurrency.
- `SystemInfoStore` is `@MainActor`. Its `load()` method uses `async let` to fetch all six data categories (model, system, network, displays, battery, devices) in parallel, then assigns them all at once.
- `ReportGenerator` is fully `@MainActor` because it constructs `NSView`/`NSTextView`/`NSPrintOperation`, all of which require the main thread. There is no `async` work inside it that benefits from being off the main thread — building an attributed string and triggering print/PDF are both fast, synchronous-feeling operations.

### Why `@MainActor` everywhere

`SystemInfoStore` and `ReportGenerator` are both `@MainActor`. This was a deliberate choice, not an oversight — see the conversation history if revisiting: AppKit objects (`NSScreen`, `NSPrintOperation`, `NSTextView`) must be created and touched on the main thread, and `SystemInfoStore` is already main-actor-isolated, so chaining from it keeps everything consistent and avoids `Sendable` headaches across actor boundaries.

---

## Data Sources

| Category | Source | Notes |
|---|---|---|
| Model name, chip, RAM | `system_profiler SPHardwareDataType -json` | JSON output |
| Model identifier | IOKit (`IOPlatformExpertDevice`, `model` property) | |
| Catalog number | `system_profiler SPHardwareDataType` plain text, `Model Number:` field | JSON doesn't expose this field |
| **Year** | `~/Library/Preferences/com.apple.SystemProfiler.plist`, `ModelNames` key | Same source as "About This Mac". `system_profiler` does **not** expose the year directly — this was discovered through trial and error (see `extractYear` regex pattern, handles "Late 2020" style strings) |
| Architecture | `uname()` via `utsname`, checks for `"arm"` in machine string | |
| Storage | `FileManager.attributesOfFileSystem(forPath: "/")` | `.systemSize` / `.systemFreeSize` |
| macOS version | `ProcessInfo.processInfo.operatingSystemVersion` | Formatted manually, not the verbose `operatingSystemVersionString` |
| Hostname, user | `Host.current().localizedName`, `NSUserName()` | |
| Uptime | `sysctl(KERN_BOOTTIME)` | |
| Network interfaces | `SCNetworkInterfaceCopyAll()` + `getifaddrs()` for IPs | |
| MAC address | IOKit, walks the registry parent chain from the BSD interface to find `IOMACAddress` | |
| Connected devices (USB) | IOKit, `IOUSBDevice` + `IOUSBHostDevice` matching, filtered to exclude hubs/controllers | |
| Connected devices (Thunderbolt) | `system_profiler SPThunderboltDataType -json` | |
| Displays | `NSScreen.screens`, must run on `@MainActor` | |
| Battery charge/cycles | IOKit, `AppleSmartBattery` service | |
| Battery health | `AppleRawMaxCapacity` vs `DesignCapacity` | **Not** `MaxCapacity` vs `DesignCapacity` — on Apple Silicon, `MaxCapacity` and `DesignCapacity` use different units, producing wildly wrong percentages (observed: 1%). `AppleRawMaxCapacity` is the corrected key. |

### SSID — deliberately not implemented

KnowMe does **not** show Wi-Fi SSID. This was investigated and explicitly abandoned:

- `airport -I` is deprecated/removed on recent macOS.
- `networksetup -getairportnetwork` returned "not associated" even when connected, unreliable.
- `ipconfig getsummary` returns `<redacted>` for SSID/BSSID on recent macOS for privacy reasons.
- The only reliable path (`CoreWLAN` / `NEHotspotNetwork`) requires Location permission (`NSLocationWhenInUseUsageDescription` + CoreLocation authorization), which was judged not worth the added complexity and permission prompt for a "nice to have" field.

If this is revisited, the CoreLocation path is the only viable one on current macOS.

---

## UI Design

- **Accent color**: teal, `#158a69` (also used as `AccentColor` in Assets.xcassets)
- Section headers in `MainWindowView` use a light teal background (`sectionHeaderBackground`, RGB 0.882/0.961/0.933) with teal text (`sectionHeaderText`, RGB 0.059/0.431/0.337) — colors are duplicated as `private extension Color` in both `MainWindowView.swift` and `MenuBarView.swift` rather than shared, for simplicity at this scale.
- `KMGrid` rows alternate background color (`controlBackgroundColor` / `windowBackgroundColor`) for readability.
- All values use `.textSelection(.enabled)` for copy support — this allows per-field selection but not free-form drag-selection across the report (explicitly out of scope, see Known Limitations).

---

## Print & PDF Export

`ReportGenerator` builds an `NSAttributedString` styled report (teal headers, separator lines, label/value rows via tab stops) and renders it into an offscreen `NSTextView`, which is then handed to `NSPrintOperation`.

- **Print** (`printReport`) shows the standard macOS print panel.
- **Download** (`saveAsPDF`) sets `printInfo.jobDisposition = .save` with a `jobSavingURL` pointing at `~/Downloads/KnowMe-<model>-<date>.pdf`, and runs with `showsPrintPanel = false` — silent PDF generation, no dialog.

This `~/Downloads` write is sandbox-incompatible (see below).

---

## Auto-Updates (Sparkle)

KnowMe uses [Sparkle](https://github.com/sparkle-project/Sparkle), added via Swift Package Manager, same version as FileCatcher.

- `SPUStandardUpdaterController` is instantiated in `KnowMeApp.init()` with `startingUpdater: true`.
- `Info.plist` keys:
  - `SUFeedURL`: `https://usefultoys.me/knowme-appcast.xml`
  - `SUPublicEDKey`: shared EdDSA public key, same as FileCatcher (private key lives in Keychain, generated via Sparkle's `generate_keys`)
- The appcast XML file itself does not exist yet — needs to be created and hosted at the feed URL before the first release ships.

---

## App Store Path

KnowMe is currently built for direct distribution only. The following are **not** sandbox-compatible and would need rework before an App Store submission:

| Current approach | Sandbox-incompatible because | Sandbox-compatible alternative |
|---|---|---|
| `Process`/shell calls to `system_profiler` | Shell execution not permitted | Native IOKit calls for hardware/chip/RAM data |
| `defaults read` on `com.apple.SystemProfiler.plist` (year) | Shell execution; reading outside container | `PropertyListSerialization` reading the file directly — may still be blocked by sandbox file access; a static identifier→year lookup table may be the fallback (a draft of this table exists in conversation history, removed from the current build in favor of the plist approach) |
| `ipconfig getsummary` (previously used for SSID, now removed) | N/A — already removed | — |
| Direct write to `~/Downloads` for PDF export | Sandboxed apps can't write outside their container without user-granted access | `NSSavePanel` to let the user choose the destination |
| Sparkle auto-updates | App Store handles updates itself | Remove Sparkle entirely for the App Store target |

Estimated effort: 1–2 days, primarily replacing `SystemInfoGatherer`'s shell-based methods with IOKit/native equivalents. A separate build target or `#if` conditional compilation would be the cleanest way to maintain both a direct-distribution and an App Store version from the same codebase, but this hasn't been set up yet.

---

## Known Limitations (Deliberate)

- **No free-form text selection** — only per-field selection via `.textSelection(.enabled)`. A true document-style selection would require an `NSTextView`-based report view; considered, deprioritized.
- **No SSID** — see above.
- **No login item / launch at login** — explicitly descoped.
- **Display `isInternal` detection** is name-based (`"built-in"`, `"liquid retina"`, `"retina"` substring match on `NSScreen.localizedName`), not a robust API check. Works for current Apple hardware naming but could misclassify a third-party display with "Retina" in its marketing name.
- **Year lookup depends on `com.apple.SystemProfiler.plist` existing and containing `ModelNames`** — this is populated by macOS when "About This Mac" has been opened at least once on that user account. Untested: behavior on a fresh user account that has never opened About This Mac. If the plist key is empty, `model.year` will be an empty string and the UI gracefully omits the row (via `KMGrid`'s empty-value filtering).

---

## Testing Notes

Developed and tested primarily on a MacBook Pro 13" (2020, M1, `MacBookPro17,1`). Areas needing verification on other hardware:

- Intel Macs (architecture detection, IOKit key availability for battery on older models)
- Desktop Macs (Mac mini, Mac Studio, iMac — no battery section, verify `hasBattery` correctly hides it)
- Multi-display setups (external display detection, HDR flag accuracy)
- Year extraction for model name strings using "Early"/"Mid" prefixes (only "2020" with no prefix has been observed so far)
- Multiple simultaneous network interfaces (Wi-Fi + Ethernet + VPN) — logic exists but not stress-tested

---

## Build & Signing

Not yet finalized. Planned process (same as FileCatcher):

1. Xcode → Signing & Capabilities → Developer Team, automatic signing
2. Product → Archive
3. Xcode Organizer → Distribute App → Direct Distribution (handles notarization automatically)
4. Resulting signed, notarized DMG ready for hosting on usefultoys.me

---

*Last updated alongside the v1.0 development cycle. Update this document when revisiting Sparkle appcast setup, App Store conversion, or cross-Mac testing.*
