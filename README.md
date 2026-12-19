<img src="docs/icon.png" width="128" alt="Edges icon">

# Edges

A menu bar app that turns the edges of a MacBook trackpad into controls. Slide a finger along an edge to change volume or brightness, swipe the bottom to skip tracks, or double-tap a corner to mute.

<img src="docs/panel.png" width="340" alt="The Edges panel">

## Contents

- [Install](#install)
- [Gestures](#gestures)
- [Edge sliders](#edge-sliders)
- [Swipe and double-tap actions](#swipe-and-double-tap-actions)
- [The panel](#the-panel)
- [On-screen bar](#on-screen-bar)
- [Haptics](#haptics)
- [Permissions](#permissions)
- [Troubleshooting](#troubleshooting)
- [For developers](#for-developers)

## Install

Needs a MacBook with macOS 26 or later. It was built and tried on macOS 27, on Apple silicon. The Intel build is untested.

**Download**

1. Get `Edges.dmg` from the [latest release](https://github.com/dhvanilsharma49/edges/releases/latest).
2. Open it and drag **Edges** into **Applications**.
3. Open Edges. macOS blocks it the first time, because it is not notarised by Apple. Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.

**Or build it yourself** (needs Xcode or its command line tools):

```sh
git clone https://github.com/dhvanilsharma49/edges.git
cd edges
./build.sh
open build/Edges.app
```

Edges has no window or Dock icon. Look for its icon in the menu bar and click it. It does not start at login.

## Gestures

| Gesture | Default |
|---|---|
| Slide the left edge | Screen brightness |
| Slide the right edge | Volume |
| Slide the top edge | Keyboard backlight |
| Slide the bottom edge left / right | Seek back / forward in whatever is playing |
| Double-tap the middle of the bottom edge | Play / pause |
| Double-tap the top left corner | Mute |
| Double-tap the top right corner | Play / pause |
| Double-tap the bottom corners | Nothing |

How to do them:

- **Slide:** start right at the edge, with one finger, and move along it.
- **Swipe:** move about a fifth of the trackpad's width along the bottom edge. Lift before swiping again.
- **Double-tap:** two quick, light taps in the same spot.

A second finger cancels the gesture, so normal scrolling and clicking are left alone. The pointer stays still while you slide, once Accessibility is allowed.

## Edge sliders

Each of the four edges can be any of these. The bottom edge can also be set to **Swipes**, for previous and next track.

| Choice | What sliding does |
|---|---|
| Volume | Sets the output volume |
| Screen brightness | Sets the built-in display's brightness |
| Keyboard backlight | Sets the key light |
| Seek what's playing | Moves through the current video or song, in any app. A short slide moves a few seconds, a long one several percent |
| Fast scroll | Scrolls quickly |
| Zoom | ⌘ plus and ⌘ minus |
| Switch tabs | Control-Tab and Control-Shift-Tab |
| Nothing | Turns the edge off |

## Swipe and double-tap actions

Every swipe direction, corner and the bottom middle can be set to one of these:

| Group | Actions |
|---|---|
| Sound and media | Mute, mute microphone, play / pause, next track, previous track |
| System | Mission Control, Spotlight, screenshot a selection, turn display off, lock screen |
| Editing | Copy, paste, undo |
| Windows and tabs | New tab, close tab, reopen closed tab, full screen, hide app |
| Your own | Open any app, or run any Shortcut from the Shortcuts app |

## The panel

| Part | What it does |
|---|---|
| Status badge | **Ready**, or **Needs access** (click it) |
| Side bars | Show the left and right edge levels. Drag to change them |
| Top strip | Choose what the top edge does |
| Bottom strip | Media buttons, or the bottom edge's slider |
| Corner rings | Set each corner's double-tap |
| **Haptics** tile | Click to step through Off, Soft, Medium, Strong, Max |
| **Corners** tile | Set the four corner double-taps |
| **Bottom edge** tile | Swipes or slider, swipe actions, and the middle double-tap |
| **Key light** tile | Choose what the top edge does |
| **Haptic strength** | 0% (off) to 100% |
| **Sensitivity** | 0.5× to 3×: how far a slide moves the level |
| **Edge width** | 3% to 15% of the trackpad: how close to the edge a gesture must start |
| Sliders button | All edge choices, and **Only while holding ⌥** |
| **…** button | Allow Accessibility |
| Power button | Quit Edges |

Turn on **Only while holding ⌥** if you set off gestures by accident.

## On-screen bar

Changing a level shows a bar in the lower middle of the screen, coloured to match. Swipes, taps and stepped sliders show a short label there instead.

<img src="docs/hud.png" width="320" alt="Volume, brightness and keyboard light bars">

## Haptics

The trackpad ticks every 5% as a level changes, clicks harder at 0% and 100%, and ticks once for each swipe, tap or step. The motor has only a few fixed pulses, so the strength slider changes feel about every 25%.

## Permissions

Allow **Edges** under **System Settings → Privacy & Security → Accessibility**. It is needed to hold the pointer still and to send keys: play / pause, track skipping, stepped sliders, and the editing, tab and window actions. Volume, brightness, key light and mute work without it.

## Troubleshooting

- **Accessibility is on but Edges still asks for it.** The app is signed ad hoc, so macOS treats each rebuild as a new app. Run `tccutil reset Accessibility local.edges`, reopen Edges and allow it again. Signing with your own Apple Development certificate (in `build.sh`) avoids this.
- **No menu bar icon.** The menu bar may be full, especially beside the notch.
- **A double-tap also clicks.** This can happen with *Tap to click* on. Use **Only while holding ⌥** or change the gesture.

## For developers

| Path | Contents |
|---|---|
| `Sources/Recognizer.swift` | Gesture detection, with no system calls |
| `Sources/Multitouch.swift`, `Actuator.swift` | Trackpad input and haptics |
| `Sources/Actions.swift` | Sliders, actions and saved settings |
| `Sources/Panel.swift`, `HUD.swift`, `Glass.swift` | Interface |
| `Tests/main.swift` | Gesture tests, run by `build.sh` |
| `tools/icon.swift` | Draws the icon |
| `tools/dmg.sh` | Makes `build/Edges.dmg` |

Edges relies on private macOS frameworks (MultitouchSupport, DisplayServices and CoreBrightness), so a macOS update can break it, and it cannot go on the Mac App Store.

## Licence

[MIT](LICENSE)
