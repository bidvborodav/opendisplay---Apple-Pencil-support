---
title: Install the Mac app
nav: Install
description: Install OpenDisplay, the Mac sender, from the DMG or with Homebrew, find it in the menu bar, Dock or neither, grant Screen Recording, Accessibility and Local Network, and keep it up to date.
order: 1
updated: 2026-12-15
---

The Mac app, **OpenDisplay**, needs macOS 14 Sonoma or later. It is a
universal app: the same download runs natively on Apple silicon and on Intel
Macs.

## Download

Get `OpenDisplay.dmg` from the
[latest release](https://github.com/peetzweg/opendisplay/releases/latest/download/OpenDisplay.dmg),
open it and drag **OpenDisplay** to Applications. The app is signed with a
Developer ID and notarized by Apple, so it opens with a normal double-click.

Or install it with [Homebrew](https://brew.sh):

```sh
brew install --cask opendisplay
```

It is not in the Mac App Store: it creates its displays with a macOS
interface that App Store apps may not use.

This is the sending half. The device that shows the display needs a
receiver app of its own; [Connect a device](/docs/mac/connect/) says which
one. To make a spare **Mac** the display, install
[OpenDisplay Receiver](/docs/mac/receiver/) on that Mac.

## Where the app lives

By default OpenDisplay sits in the **menu bar**. Its icon, two devices side
by side, is filled while a device is connected. Click it to open the panel
with the device list and the settings.

**Show app in** in the panel moves it:

| Show app in | What you get |
|---|---|
| Menu bar | The menu bar icon opens the panel. The default. |
| Dock | A Dock icon and a regular window named OpenDisplay. |
| Background only | No menu bar or Dock icon. Streaming keeps running. Open the app again from Spotlight or Finder to show its window. |

![The OpenDisplay panel's settings: Mode set to Extend, Quality set to Best with its explanation, Show app in, Display layout with an Arrange Displays button, and three Permissions rows with green checkmarks for Screen Recording, Accessibility and Local Network](/docs/mac/sender-settings@2x.webp)

## Permissions

macOS asks for up to three permissions (Local Network only on macOS 15 and
later). The **Permissions** section of the panel
shows each one with a green checkmark when it is granted. While Screen
Recording or touch input is missing, the section is at the top.

| Permission | What it is for | Without it |
|---|---|---|
| Screen Recording | Capturing the display | The device shows no picture |
| Accessibility | Touch input from the device, and sharing this Mac's mouse and keyboard with a [receiving Mac](/docs/mac/mac-to-mac/) | Taps on the device do nothing |
| Local Network | Finding devices over WiFi, and spare Macs on any connection | No WiFi device or spare Mac appears in the list. An iPhone, iPad or Android device on a cable works without it |

### macOS 27.3 and later

macOS 27.3 moved the permission to control your Mac from **Accessibility** to
**System & App Protection Override**, and apps add it from System Settings
instead of a dialog. The panel names the pane and lists the steps; **Open
Settings** takes you there.

- **Screen & System Audio Recording:** click **+**, choose OpenDisplay and
  turn it on.
- **System & App Protection Override:** click **+**, choose OpenDisplay, then
  **Override System Protections**. *Choose Apps* is not enough for touch
  input. macOS shows a warning and asks for your password.

If the panel says a permission was allowed before and OpenDisplay is still
listed, remove it with **−** and add it again.

### Earlier versions of macOS

For Screen Recording or Accessibility (*Device Control and Data Access* on
macOS 27.0 to 27.2), when it is missing, the row has two
buttons:

- **Grant…** asks macOS for it. If you dismissed the macOS dialog once
  already, this adds OpenDisplay to the list in System Settings instead; turn
  the switch on there.
- **Open Settings** opens the matching page under *System Settings > Privacy
  & Security*.

The Local Network row has only **Open Settings**. macOS has no way to ask
whether Local Network is allowed, so that row shows an orange question mark
until the first WiFi device turns up, and a red cross with *Off for
OpenDisplay on this Mac* once macOS has blocked the search. The device needs
the Local Network permission too: on an iPhone or iPad it is under
*Settings > Privacy & Security > Local Network*.

While OpenDisplay captures a display, macOS shows its purple screen-recording
indicator in the menu bar. It does that for every app that records the
screen.

## Updates

OpenDisplay checks for updates by itself and offers each new version.
**Check for Updates…** at the bottom of the panel checks right away. This
also works after a Homebrew install.

## Uninstall

Click **Quit** at the bottom of the panel and move OpenDisplay from
Applications to the Trash, or run `brew uninstall --cask opendisplay`.
