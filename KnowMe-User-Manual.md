# KnowMe — User Manual

**Know your Mac at a glance.**

KnowMe is a free macOS menu bar utility that shows you everything about your Mac in one place — model, system, network, connected devices, displays, and battery — without digging through System Information, Terminal, or Disk Utility.

---

## Why KnowMe

A few situations where having everything in one glance comes in handy:

- **On a call with support** — quickly read off your Mac's model, macOS version, and serial-adjacent details without hunting through menus.
- **Setting up on a new network** — check your IP address and active interface in two clicks, especially useful when moving between studios, offices, or client sites.
- **Buying or selling a Mac** — confirm the exact model, year, RAM, and storage before a transaction.
- **Checking battery health over time** — keep an eye on cycle count and health percentage without opening System Information.
- **Quick inventory of what's plugged in** — see every USB and Thunderbolt device connected, useful when working with multiple peripherals.

---

## Installation

1. Download KnowMe from the [Releases page on GitHub](https://github.com/riandolo/KnowMe/releases)
2. Open the downloaded file and drag **KnowMe** into your Applications folder
3. Launch KnowMe — it will appear in your menu bar as **KnowMe**

KnowMe does not appear in the Dock. It lives quietly in your menu bar.

---

## Using KnowMe

### The menu bar popover

Click **KnowMe** in the menu bar to see a quick summary:

- Your Mac's model, chip, and RAM
- Year, catalog number and serial number
- macOS version
- Hostname and logged-in user
- Disk space (total and free)
- Active network interfaces with IP address

Click **Show all** to open the full report window. Click **About KnowMe** to see version information. Click **Quit KnowMe** to close the app.

### The full report window

The **Show all** window organizes everything into clear sections:

| Section | What you'll find |
|---|---|
| **Model** | Name, year, model identifier, catalog number, chip, architecture, RAM, storage |
| **System** | macOS version, hostname, user, uptime |
| **Network** | All active network interfaces, IP addresses, MAC addresses |
| **Connected Devices** | Everything physically connected via USB or Thunderbolt — including devices macOS hasn't recognized with a driver |
| **Displays** | Internal and external displays, resolution, refresh rate, HDR support |
| **Battery** | Charge percentage, cycle count, health (MacBook only) |

Click **Refresh** at any time to update all information.

### Connected Devices — what it shows

KnowMe lists everything physically connected via USB or Thunderbolt, exactly as macOS sees it at the hardware level — regardless of whether a driver is installed or the device is otherwise recognized by an app.

A few ways this is useful:

- **Quick inventory** — see at a glance everything plugged into your Mac, without opening System Information.
- **Troubleshooting an unrecognized device** — if a device doesn't appear in the list at all, the issue is likely the cable, the port, or the device itself, since macOS isn't seeing it even at the hardware level. If it does appear, macOS sees it but may be missing a driver or compatible software.
- **Checking before a session** — confirm your audio interface, capture card, or external drive is properly connected before starting work.

KnowMe doesn't try to determine whether a driver is installed or whether the device is fully functional — it simply shows what's there.

### Printing and saving a report

In the full report window:

- Click **Print** to open the standard macOS print dialog (you can also save as PDF from there)
- Click **Download** to save a formatted PDF report directly to your Downloads folder

### Copying information

Any value in the report (names, IP addresses, identifiers, etc.) can be selected and copied individually — double-click a value or use Cmd+C after selecting it.

---

## Frequently Asked Questions

**Does KnowMe send any data over the network?**
No. KnowMe reads information directly from your Mac using local system APIs. Nothing is ever sent anywhere.

**Why doesn't KnowMe show Wi-Fi SSID?**
Apple restricts SSID access on recent macOS versions for privacy reasons. Showing it would require requesting Location permission, which KnowMe intentionally avoids.

**Why doesn't KnowMe appear in the Dock?**
KnowMe is designed as a lightweight menu bar utility, not a full application. This keeps it out of your way.

**Does KnowMe update automatically?**
Yes. KnowMe checks for updates periodically and will notify you when a new version is available.

**Is KnowMe free?**
Yes, completely free, with no ads and no in-app purchases.

---

## Support

For questions, feedback, or issues, open an issue on [GitHub](https://github.com/riandolo/KnowMe/issues).

---

*KnowMe is developed by Useful Toys.*
*© 2026 Useful Toys. All rights reserved.*
