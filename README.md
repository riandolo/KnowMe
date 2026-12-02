<p align="center"><img src="docs/useful-toys-logo.png" alt="Useful Toys" width="320"></p>

# KnowMe

**Know your Mac at a glance.**

KnowMe is a free macOS menu bar utility that shows everything about your Mac in one place: model, system, network, connected devices, displays and battery. No digging through System Information, Terminal or Disk Utility.

Made by Useful Toys.

<p align="center"><img src="docs/screenshot.png" alt="KnowMe menu bar popover" width="300"></p>

## Features

- Menu bar popover with a quick summary: model, chip, RAM, year, catalog and serial number, macOS version, hostname, user, disk space, active network interfaces and IP
- Full report window with Model, System, Network, Connected Devices (USB and Thunderbolt), Displays and Battery (health, cycles)
- Print or export the report as PDF (see a [sample report](docs/KnowMe-Sample-Report.pdf))
- Everything is read locally. KnowMe never sends data over the network
- Automatic updates via [Sparkle](https://github.com/sparkle-project/Sparkle)

## Requirements

- macOS 13.5 or later
- To build from source: a recent version of Xcode (developed with Xcode 27, Swift 6.4 toolchain; the project uses Swift 5 language mode)

## Download

Download the latest signed and notarized build from the [Releases](https://github.com/riandolo/KnowMe/releases/latest) page, unzip it and drag **KnowMe** into your Applications folder. You can also build it from source (see below).

## Build from source

```bash
git clone https://github.com/riandolo/KnowMe.git
cd KnowMe
open KnowMe.xcodeproj
```

Then in Xcode:

1. Select the **KnowMe** target, then Signing & Capabilities, and choose your own Team
2. Wait for Swift Package Manager to fetch Sparkle
3. Press Cmd+R to run

KnowMe has no Dock icon. Look for the green **KM** badge in the menu bar.

## Forking

If you publish your own build, please:

- Set your own `SUFeedURL` in `Info.plist`
- Generate your own Sparkle EdDSA key pair (`generate_keys`) and replace `SUPublicEDKey`
- Change the bundle identifier, app name and icon (see [License](#license))

Otherwise your users could receive updates from, or be verified against, the original project.

## Documentation

- [User Manual](KnowMe-User-Manual.md)
- [Technical Documentation](KnowMe-Technical-Documentation.md)

## License

The source code is released under the [MIT License](LICENSE).

The name "KnowMe", the app icon and the Useful Toys name and logo are not covered by the MIT License and may not be used to promote derived works without permission.

## Credits

Uses [Sparkle](https://github.com/sparkle-project/Sparkle) (MIT) for updates.

© 2026 Useful Toys
