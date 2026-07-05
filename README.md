# SwipeTab

A lightweight macOS menu bar utility that lets you switch between Chrome tabs using a horizontal two-finger swipe on your trackpad — no matter which app is currently focused.

## How it works

SwipeTab installs a system-wide event tap (via macOS Accessibility permissions) that listens for trackpad scroll gestures. When it detects a deliberate horizontal swipe — filtering out normal vertical scrolling, momentum/inertial scrolling, and accidental brushes — it sends Chrome's built-in tab-switch keyboard shortcut (`Cmd+Shift+]` / `Cmd+Shift+[`) to move to the next or previous tab.

It only acts when Google Chrome is the frontmost application, so swiping in other apps won't trigger anything.

## Features

- 🖱️ System-wide two-finger horizontal swipe detection
- 🎯 Momentum-aware gesture recognition (ignores inertial scroll "coasting" after your fingers lift)
- 🧭 Automatically resolves the correct keystroke for the user's current keyboard layout (not hardcoded to US layout)
- 📍 Lives quietly in the menu bar — no Dock icon, no visible windows
- 🔁 Optional "Launch at Login" toggle
- 💻 Universal binary — runs natively on both Apple Silicon and Intel Macs

## Architecture

```
SwipeTab
├── PermissionManager     — checks/requests Accessibility permission
├── EventTapManager       — creates the system-wide CGEvent tap
├── GestureRecognizer     — detects horizontal swipes from the raw event stream
├── ChromeController      — sends the tab-switch keystroke to Chrome
├── LoginItemManager      — manages launch-at-login via SMAppService
└── AppDelegate           — menu bar icon (NSStatusItem) and app lifecycle
```

Each component has a single responsibility: `EventTapManager` only listens, `GestureRecognizer` only decides "was that a swipe?", and `ChromeController` only acts on the result. This keeps the pieces easy to reason about and replace independently — for example, swapping the current keystroke-based Chrome control for a native messaging / Apple Events approach later wouldn't require touching gesture detection at all.

## Requirements

- macOS 13 (Ventura) or later
- Xcode 15+ (to build from source)
- Google Chrome installed

## Building from source

1. Clone the repo:
   ```
   git clone https://github.com/mariyamambat/SwipeTab.git
   cd SwipeTab
   ```
2. Open `SwipeTab.xcodeproj` in Xcode
3. Under **Signing & Capabilities**, select your own Team (a free Apple ID/Personal Team works fine for local use)
4. Build and run (`⌘R`)
5. On first launch, grant Accessibility permission when prompted (or manually via **System Settings → Privacy & Security → Accessibility**)

### Building a distributable app

To produce a build that runs on other Macs without Xcode attached:

```
Product → Archive → Distribute App → Copy App
```

This produces a Universal (`arm64` + `x86_64`) `.app` bundle. Since this isn't notarized with a paid Apple Developer account, recipients will need to right-click the app → **Open** → **Open Anyway** the first time they launch it, to bypass Gatekeeper's unidentified-developer warning.

## Known limitations

- Depends on Chrome's default tab-switching shortcuts (`Cmd+Shift+]` / `Cmd+Shift+[`) remaining unchanged. If these are remapped under `chrome://extensions/shortcuts`, SwipeTab's keystrokes won't do anything.
- Only supports Google Chrome (stable channel) currently — not Chrome Beta/Canary, Safari, Arc, or other browsers.
- Not notarized/Developer ID signed, so each machine requires a one-time manual Gatekeeper override on first launch.

## Roadmap ideas

- [ ] Support additional browsers (Safari, Arc, Chrome Beta/Canary)
- [ ] User-configurable swipe sensitivity
- [ ] Native messaging / Apple Events-based tab control (more robust than keystroke simulation)
- [ ] Developer ID signing + notarization for frictionless distribution

## License

_Add a license here (e.g. MIT) if you'd like others to be able to freely use/modify this._
