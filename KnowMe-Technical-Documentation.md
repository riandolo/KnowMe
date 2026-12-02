# KnowMe — Technical Documentation

Internal reference for development, maintenance, and future work on KnowMe.

---

## Overview

KnowMe is a macOS menu bar utility built with Swift and SwiftUI. It gathers system information using native APIs (IOKit, SystemConfiguration, AppKit) and shell calls to `system_profiler`, and presents it in a menu bar popover and a full report window.

- **Bundle identifier**: `com.usefultoys.KnowMe`
- **Minimum macOS**: 13.5
- **Architecture**: Universal Binary (Apple Silicon + Intel)
- **Distribution**: Direct download from GitHub Releases (github.com/riandolo/KnowMe/releases), not currently App Store compatible (see [App Store Path](#app-store-path) below)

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
│       ├── Info.plist
│       └── Asset.xcassets           // AppIcon, AccentColor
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

The popover reaches the full window and the About window through callbacks (`onShowAll`, `onShowAbout`) passed in from `AppDelegate`. Looking up the delegate with `NSApp.delegate as? AppDelegate` does not work here, because the app uses `@NSApplicationDelegateAdaptor` and the cast returns `nil`.

### Concurrency model

- `SystemInfoGatherer` exposes `async` static functions. Most read from IOKit or run shell commands via `Process`, wrapped in `withCheckedContinuation` to bridge into Swift concurrency.
- `SystemInfoStore` is `@MainActor`. Its `load()` method uses `async let` to fetch all six data categories (model, system, network, displays, battery, devices) in parallel, then assigns them all at once.
- `ReportGenerator` is fully `@MainActor` because it constructs `NSView`/`NSTextView`/`NSPrintOperation`, all of which require the main thread. There is no `async` work inside it that benefits from being off the main thread — building an attributed string and triggering print/PDF are both fast, synchronous-feeling operations.

### Why `@MainActor` everywhere

`SystemInfoStore`, `ReportGenerator` and `AppDelegate` are all `@MainActor`. This was a deliberate choice, not an oversight: AppKit objects (`NSScreen`, `NSPrintOperation`, `NSTextView`) must be created and touched on the main thread, and `SystemInfoStore` is already main-actor-isolated, so chaining from it keeps everything consistent and avoids `Sendable` headaches across actor boundaries.

---

## Data Sources

| Category | Source | Notes |
|---|---|---|
| Model name, chip, RAM | `system_profiler SPHardwareDataType -json` | JSON output |
| Model identifier | IOKit (`IOPlatformExpertDevice`, `model` property) | |
| Catalog number | `system_profiler SPHardwareDataType` plain text, `Model Number:` field | JSON doesn't expose this field. The value is a market-specific part number (e.g. `MYD92T/A` on an Italian unit), not the `A2338`-style model number |
| Serial number | `system_profiler SPHardwareDataType` plain text, `Serial Number (system):` field | Read in the same loop as the catalog number |
| **Year** | `~/Library/Preferences/com.apple.SystemProfiler.plist`, `ModelNames` key | Same source as "About This Mac". `system_profiler` does **not** expose the year directly — this was discovered through trial and error (see `extractYear` regex pattern, handles "Late 2020" style strings) |
| Architecture | `uname()` via `utsname`, checks for `"arm"` in machine string | |
| Storage | `FileManager.attributesOfFileSystem(forPath: "/")` | `.systemSize` / `.systemFreeSize`. Shown in the Model section and, as "Disk", in the popover |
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

### Colors

- **Brand green**: `#158a69` (RGB 0.082 / 0.541 / 0.412), the central tone of the app icon gradient. Also set as `AccentColor` in `Asset.xcassets`.
- **Border green**: `#0a5240` (RGB 0.039 / 0.322 / 0.251), the dark end of the icon gradient.
- Section headers in `MainWindowView` and the "Show all" button in `MenuBarView` use solid brand green with white text. Pastel backgrounds were tried (teal, indigo, amber) and rejected as too washed out.
- The color constants are duplicated as `private extension Color` in both `MainWindowView.swift` and `MenuBarView.swift` rather than shared, for simplicity at this scale. In `MenuBarView.swift` they still carry the name `indigo*` from an earlier palette experiment; the values are green. A rename to `brand*` is pending.

### Appearance

- The app is forced to light appearance: `NSApp.appearance = NSAppearance(named: .aqua)` at launch, plus `.preferredColorScheme(.light)` on the popover, main window and About window root views.
- The popover's hosting view gets a solid white layer background, because the default popover material is translucent and became unreadable in system dark mode.

### Typography and layout

- Text in the popover and in the report window uses `.body`. `.callout` and `.subheadline` were too small to read comfortably.
- In the popover, labels are `.primary` and medium weight, values are `.secondary`. The reverse was tried and rejected.
- `KMGrid` rows alternate background color (`controlBackgroundColor` / `windowBackgroundColor`) for readability, with 4 pt vertical padding.
- All values use `.textSelection(.enabled)` for copy support — this allows per-field selection but not free-form drag-selection across the report (explicitly out of scope, see Known Limitations).

### Menu bar item

The status item shows a drawn badge instead of text: a 26×16 pt rounded rectangle in brand green with white bold "KM", rendered by `makeStatusImage()` in `AppDelegate`. `image.isTemplate = false` is required, otherwise macOS renders the image monochrome and the green disappears.

### Popover content

Model summary (name, chip, RAM), year and catalog number, serial number, macOS version, hostname, user, disk (total and free), active network interfaces with IP, then Show all / About KnowMe / Quit KnowMe.

### App icon

Rounded square with brand green gradient (`#26a882` → `#158a69` → `#0a5240`), "Know" in white over "Me" at 45% white. The current icon is a placeholder; the SVG mockup is meant as a brief for a final illustrated version.

---

## Print & PDF Export

`ReportGenerator` builds an `NSAttributedString` styled report (teal headers, separator lines, label/value rows via tab stops at 140 pt) and renders it into an offscreen `NSTextView`, which is then handed to `NSPrintOperation`.

- **Print** (`printReport`) shows the standard macOS print panel.
- **Download** (`saveAsPDF`) sets `printInfo.jobDisposition = .save` with a `jobSavingURL` pointing at `~/Downloads/KnowMe-<model>-<date>.pdf`, and runs with `showsPrintPanel = false` — silent PDF generation, no dialog.

The report still uses the earlier teal color for headings; aligning it with the brand green is pending. The `~/Downloads` write is sandbox-incompatible (see below).

---

## Auto-Updates (Sparkle)

KnowMe uses [Sparkle](https://github.com/sparkle-project/Sparkle), added via Swift Package Manager, same version as FileCatcher.

- `SPUStandardUpdaterController` is instantiated in `KnowMeApp.init()` with `startingUpdater: true`.
- `Info.plist` keys:
  - `SUFeedURL`: `https://usefultoys.me/knowme-appcast.xml`
  - `SUPublicEDKey`: shared EdDSA public key, same as FileCatcher (private key lives in Keychain, generated via Sparkle's `generate_keys`)
- The appcast XML file itself does not exist yet — needs to be created and hosted at the feed URL before the first release ships.
- Anyone forking the project must use their own `SUFeedURL` and their own EdDSA key pair.

---

## App Store Path

KnowMe is currently built for direct distribution only. The following are **not** sandbox-compatible and would need rework before an App Store submission:

| Current approach | Sandbox-incompatible because | Sandbox-compatible alternative |
|---|---|---|
| `Process`/shell calls to `system_profiler` | Shell execution not permitted | Native IOKit calls for hardware/chip/RAM/serial data |
| `defaults read` on `com.apple.SystemProfiler.plist` (year) | Shell execution; reading outside container | `PropertyListSerialization` reading the file directly — may still be blocked by sandbox file access; a static identifier→year lookup table may be the fallback (the current build uses the plist approach instead) |
| Direct write to `~/Downloads` for PDF export | Sandboxed apps can't write outside their container without user-granted access | `NSSavePanel` to let the user choose the destination |
| Sparkle auto-updates | App Store handles updates itself | Remove Sparkle entirely for the App Store target |

Estimated effort: 1–2 days, primarily replacing `SystemInfoGatherer`'s shell-based methods with IOKit/native equivalents. A separate build target or `#if` conditional compilation would be the cleanest way to maintain both a direct-distribution and an App Store version from the same codebase, but this hasn't been set up yet.

---

## Known Limitations (Deliberate)

- **No free-form text selection** — only per-field selection via `.textSelection(.enabled)`. A true document-style selection would require an `NSTextView`-based report view; considered, deprioritized.
- **No SSID** — see above.
- **No login item / launch at login** — explicitly descoped.
- **Light appearance only** — dark mode is deliberately not supported.
- **Display `isInternal` detection** is name-based (`"built-in"`, `"liquid retina"`, `"retina"` substring match on `NSScreen.localizedName`), not a robust API check. Works for current Apple hardware naming but could misclassify a third-party display with "Retina" in its marketing name.
- **Year lookup depends on `com.apple.SystemProfiler.plist` existing and containing `ModelNames`** — this is populated by macOS when "About This Mac" has been opened at least once on that user account. Untested: behavior on a fresh user account that has never opened About This Mac. If the plist key is empty, `model.year` will be an empty string and the UI gracefully omits the row (via `KMGrid`'s empty-value filtering).

---

## Ideas Not Yet Implemented

- **Memory usage** — used/total in the System section, readable via `host_statistics64`.
- **CPU alert** — a row that appears only when a single process exceeds roughly 80% CPU, showing its name and percentage, with a link that opens Activity Monitor. Not shown at all when everything is within normal range.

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
4. Resulting signed, notarized DMG ready to attach to a GitHub Release

For informal testing before notarization, a `.app` exported with Copy App and zipped works: the first launch needs right-click → Open to get past Gatekeeper.

---

*Last updated alongside the v1.0 development cycle. Update this document when revisiting Sparkle appcast setup, App Store conversion, or cross-Mac testing.*
