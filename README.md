<img src="docs/icon.png" width="128" alt="Edges icon">

# Edges

A menu bar app that turns the edges of a MacBook trackpad into controls.

<img src="docs/panel.png" width="340" alt="The Edges panel">

| Gesture | Default |
|---|---|
| Slide left edge | Screen brightness |
| Slide right edge | Volume |
| Slide top edge | Keyboard backlight |
| Swipe bottom edge left / right | Previous / next track |
| Double-tap top left / top right | Mute / play-pause |
| Double-tap bottom corners | Nothing |

Click the menu bar icon for the panel, where you can change any of these. Swipes and double-taps can also open an app or run a shortcut.

Needs a MacBook and the Xcode command line tools. Built and tried on macOS 27.

Build and run: `./build.sh && open build/Edges.app`

Accessibility permission is needed for pointer freeze and the media keys.
Uses private macOS frameworks (MultitouchSupport, DisplayServices, CoreBrightness), so a macOS update can break it.
