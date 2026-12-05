# Sleepless

A tiny macOS menu bar app (one cup icon, no Dock icon) that keeps your MacBook running with the lid closed, so long jobs like Claude Code, builds and downloads keep going. When you close the lid, the screen locks, and opening it asks for your password as usual.

- About 250 lines of Swift in one file ([Sleepless.swift](Sleepless.swift)). No dependencies, no network access, no telemetry.
- Uses almost no CPU or memory. While it's on, it checks the lid every 2 seconds and the battery every 30 seconds; while it's off, it does nothing.
- MIT licensed.

## Install

You need macOS 13 or later.

**From a zip file** (easiest for sharing):
1. Download [Sleepless.zip](https://github.com/vlad-grybennikov/sleepless/releases/latest/download/Sleepless.zip), then double-click it to unzip it (usually into `~/Downloads`).
2. Open Terminal and run:
   ```bash
   bash ~/Downloads/Sleepless/install.sh
   ```

**From git:**
```bash
git clone https://github.com/vlad-grybennikov/sleepless.git Sleepless && bash Sleepless/install.sh
```

The script builds the app from source on your Mac, so Gatekeeper shows no "unidentified developer" warnings. It asks for your password once, then opens Sleepless. If the Swift compiler isn't installed, the script starts Apple's Command Line Tools installer; when that finishes, run the same command again.

## Use

Click the cup in the menu bar:

| | |
|---|---|
| ☕ **Stay Awake with Lid Closed** | Turns the feature on or off. The cup is filled while it's on. |
| ⏲️ **Auto-Off Timer** | Never, 1 hour or 2 hours. While it runs, the menu shows a live countdown; at zero, Stay Awake turns off. |
| 🔋 **Auto-Off on Battery Below** | 5–50% (default 15%). On battery, Stay Awake turns off at this level. On AC power, the limit doesn't apply. |
| 🚀 **Open at Login** | Optional, off by default. Sleepless always starts with Stay Awake off. |

**Locking:** Sleepless locks the screen whenever the Mac becomes unattended, that is, the lid is closed and no external monitor is in use. That happens when you close the lid with no monitor attached, or when you unplug the monitor (HDMI, USB-C or DisplayPort) while the lid is closed. Your processes keep running. If you close the lid while a monitor is connected, Sleepless doesn't lock and you keep working on the monitor; unlike macOS's own clamshell mode, this also works on battery.

## What it changes on your system (full list)

1. It adds `/Applications/Sleepless.app`.
2. It adds `/etc/sudoers.d/sleepless`, which lets **your user only** run **exactly** these two commands without a password:
   ```
   /usr/bin/pmset -a disablesleep 0
   /usr/bin/pmset -a disablesleep 1
   ```
   macOS has no way to stay awake with the lid closed without root access. This rule is the smallest grant that works, and you can read the whole file.
3. While Stay Awake is on, the system setting `disablesleep` is 1. Quitting the app sets it back to 0.

## Uninstall

```bash
./uninstall.sh
```

This removes all of the above and restores normal sleep. If you turned on Open at Login, also remove Sleepless from System Settings → General → Login Items.

## Heads-up

A Mac that's awake inside a closed bag can get hot and drain its battery. Turn Stay Awake off before you pack the laptop.

Inspired by [SuhelMakkad/sleepless](https://github.com/SuhelMakkad/sleepless) and [Aboudjem/Sleepless](https://github.com/Aboudjem/Sleepless).
