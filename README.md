# MyNotch

A personal fork of [Vorssaint](https://github.com/vorssaint/vorssaint-utils), the open source menu bar toolkit for macOS, with two extra pages in its Dynamic Island.

[![CI](https://github.com/pastapomodoro/MyNotch/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/pastapomodoro/MyNotch/actions/workflows/ci.yml)
[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-blue)](LICENSE)

**MyNotch is unofficial.** It is not affiliated with or endorsed by the Vorssaint project, which wrote nearly all of the code here. For a signed, supported app, install [the original](https://github.com/vorssaint/vorssaint-utils#install).

## What MyNotch adds

| Page | What it does |
| --- | --- |
| **LED** | Sets the color, brightness and power of a Bluetooth LED strip with an ELK-BLEDOM controller, the kind sold with the LotusLantern app. |
| **Screenshots** | Shows the latest screenshots and recordings from the folder macOS saves them to. Click to open, drag out, or right-click to copy, reveal or trash. |

Everything else behaves as it does upstream. [What changes from Vorssaint](docs/MYNOTCH.md) has the full comparison, the design notes and the known limits.

## Build

You need an Apple Silicon Mac, macOS 14 or newer, and the Xcode Command Line Tools.

```sh
git clone https://github.com/pastapomodoro/MyNotch.git
cd MyNotch
./build.sh --dev            # build
./build.sh --dev --install  # build, install in /Applications and launch
```

The app has its own preferences and permissions, so it can sit beside the official one. It still appears as **Vorssaint (Developer)**, the name upstream gives local builds. MyNotch publishes source only, with no downloads or releases.

## Tests

```sh
./build.sh --test                      # everything
./build.sh --test --test-suite=mynotch # only the pages added here
```

Every push to any branch is built and tested by [CI](docs/CI.md).

## Documentation

- [What changes from Vorssaint](docs/MYNOTCH.md)
- [Continuous integration](docs/CI.md)
- Inherited from upstream: [permissions](docs/PERMISSIONS.md), [privacy](docs/PRIVACY.md), [troubleshooting](docs/TROUBLESHOOTING.md), [contributing](CONTRIBUTING.md), [changelog](CHANGELOG.md)

## License and credits

[GPL-3.0-or-later](LICENSE), like the original. Vorssaint is made by [@vorssaint](https://github.com/vorssaint) and its contributors. Its name, logo and icon are not covered by the GPL; see [TRADEMARKS.md](TRADEMARKS.md).
