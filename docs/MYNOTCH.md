# What changes from Vorssaint

MyNotch is [Vorssaint](https://github.com/vorssaint/vorssaint-utils) plus the changes on this page. If something is not listed here, it comes from upstream.

## At a glance

| | Vorssaint | MyNotch |
| --- | --- | --- |
| LED page in the notch | No | Yes, `⌥⌘L` |
| Screenshots page in the notch | No | Yes, `⌥⌘H` |
| Use of Bluetooth | Accessory batteries, Bluetooth on sleep | The same, plus the LED strip |
| Local build (`./build.sh --dev`) | Vorssaint (Developer) | MyNotch, with its own icon and bundle identifier |
| Distribution | Signed and notarized releases | Source only |
| CI | Pushes to `main` and pull requests | Every push to every branch |
| Release and issue automation | Yes | Removed, it belongs to upstream |

Both pages can be hidden or reordered in the Dynamic Island settings, like any other page. No upstream page is replaced or removed.

## LED

Controls strips that use an ELK-BLEDOM controller. A dial offers 36 hues, with the power button at its center; a 20-step meter sets the brightness.

- **Permission.** Bluetooth is first used when the page opens, so launching the app never asks for it. The permission text says so in every language the app ships.
- **Connection.** The strip is recognized by its Bluetooth name (`ELK…`, `MELK…` or `…BLEDOM…`) and remembered. If the remembered one does not answer in 12 seconds, the page looks for another.
- **Sharing with a phone.** The controller accepts one connection at a time, so the page lets go after a minute without commands.
- **Commands.** Brightness is scaled into the color, and off is black. Dragging sends at most one color every 60 ms.

Limits: one strip at a time, plain colors only, and no reading of the strip's current state, because the page only sends commands. With several compatible strips in range, it takes the first that answers.

## Screenshots

Lists the 60 newest images and recordings from the folder set in macOS, or the Desktop when none is set. The list updates when files are added or removed. It shows every supported file in that folder, not only screenshots, so a dedicated folder works best.

It differs from the upstream **Captures** page, which keeps what Vorssaint's own capture tools produced. Nothing is copied or uploaded: thumbnails are made by macOS and kept in memory.

## Identity

`./build.sh --dev` produces **MyNotch**, bundle identifier `io.github.pastapomodoro.mynotch.dev`. The `.dev` ending is what tells the app it is a local build, which never checks for updates. Its icon is `Resources/Brand/MyNotch.png`, a recolor of the original.

A plain `./build.sh` still produces upstream's Vorssaint, with its name and update source. CI uses it to check that the shared code builds as it does upstream. Do not install or hand out that build: use `--dev`.

## Where the code is

| File | Role |
| --- | --- |
| `Sources/Vorssaint/Services/Notch/LEDStripSupport.swift` | Controller commands and dial arithmetic |
| `Sources/Vorssaint/Services/Notch/LEDStripController.swift` | Bluetooth connection and sending |
| `Sources/Vorssaint/UI/Notch/NotchLEDView.swift` | LED page |
| `Sources/Vorssaint/Services/Notch/NotchScreenshotSupport.swift` | Finding and listing screenshots |
| `Sources/Vorssaint/Services/Notch/NotchScreenshotFolderService.swift` | Folder watching, thumbnails and file actions |
| `Sources/Vorssaint/UI/Notch/NotchScreenshotsView.swift` | Screenshots page |
| `Sources/Vorssaint/Core/Notch{LED,Screenshot}Strings.swift` | Text, in English and Italian |
| `Tests/MyNotchTests.swift` | Tests for both pages |

The pages join the app through `NotchModule` in `NotchSupport.swift`. The other upstream files change only where a `switch` has to name the new cases.

## Known limits

- The text on the two pages is in English and Italian; other languages see English.
- Automated tests cover commands, dial arithmetic and folder listing. Bluetooth and the interface need a check by hand.
- Many texts inside the app still say Vorssaint, and feedback and temporary share links still go to Vorssaint's services.
- The icon is recolored, not redesigned, and the mark inside the app is the original. [TRADEMARKS.md](../TRADEMARKS.md) asks forks for a different icon, so both need replacing, along with the texts and services above, before anyone distributes a build.

## Following upstream

```sh
git remote add upstream https://github.com/vorssaint/vorssaint-utils.git
git fetch upstream
git merge upstream/main
```

`README.md` and the removed workflows are the likely conflicts: keep MyNotch's side. Update this page whenever a change sets MyNotch further apart from upstream; `CHANGELOG.md` stays upstream's.
