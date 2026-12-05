<p align="center"><img src="icon/AppIcon.png" width="128" alt="Sleepless icon"></p>

# Sleepless

Close your MacBook, put it aside, and let the agent, build or download keep running. The screen locks as soon as the lid shuts, so whoever opens the lid next needs your password.

The whole app is one Swift file you can read in five minutes ([Sleepless.swift](Sleepless.swift)): a single menu bar icon, no Dock icon, no dependencies and no network calls. MIT licensed.

## Getting it

### Option 1: Double-click (no Terminal)

1. Download **[Sleepless.dmg](https://github.com/vlad-grybennikov/sleepless/releases/latest/download/Sleepless.dmg)**, open it, and drag the cup onto **Applications**.
2. Open Sleepless from Applications. The first time, macOS says it can't verify the app, because the app isn't notarized by Apple yet. Click **Done**, then go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to Sleepless. You do this only once.
3. Click the cup in the menu bar and choose **Stay Awake with Lid Closed**. macOS asks for your password once, to allow the app to change the sleep setting. Toggling never asks again.

### Option 2: Build it yourself (no warnings)

```bash
git clone https://github.com/vlad-grybennikov/sleepless.git Sleepless && bash Sleepless/install.sh
```

The script compiles the app on your Mac, so Gatekeeper never shows a warning. It asks for your password once. You need macOS 13 or later and Apple's Command Line Tools; if those are missing, the script starts their setup, and you run the same command again when it finishes. You can also download [Sleepless.zip](https://github.com/vlad-grybennikov/sleepless/releases/latest/download/Sleepless.zip) (the source) and run `bash ~/Downloads/Sleepless/install.sh`.

## The menu

```
☕  Stay Awake with Lid Closed   ✓
    Turns off in 1:42:10
    ─────────────────────────────
    Auto-Off Timer             ▸   Never · 1 Hour · 2 Hours
    Auto-Off on Battery Below  ▸   5% … 50%   (default 15%)
    Open at Login
    ─────────────────────────────
    Quit Sleepless
```

The cup is filled while Stay Awake is on. The countdown line appears only while a timer is running. The battery limit applies only on battery; on the charger it's ignored. Sleepless always starts with Stay Awake off, including when it opens at login.

## How it works

- **Staying awake:** with Stay Awake on, Sleepless runs `pmset -a disablesleep 1`; turning it off or quitting runs `pmset -a disablesleep 0`. A normal app can't keep a closed MacBook awake, so this command is the only way.
- **Locking:** every 2 seconds Sleepless reads the lid sensor and checks for an external display. When the lid is closed and no monitor is attached, it locks the screen (the same as Control-Command-Q). That covers closing the lid on its own, and unplugging the monitor while the lid is already closed.
- **Docked:** with an HDMI, USB-C or DisplayPort monitor attached, closing the lid doesn't lock, and you keep working on the monitor. That also works on battery.
- **Auto-off:** the timer and the battery check (every 30 seconds) turn Stay Awake off. If the lid is closed then, the Mac sleeps as usual.
- **Cost:** when Stay Awake is off, Sleepless does nothing. When it's on, the checks above add no measurable CPU load.

## What gets installed

| Path | Purpose |
|---|---|
| `/Applications/Sleepless.app` | The app |
| `/etc/sudoers.d/sleepless` | Lets your user, and nobody else, run `/usr/bin/pmset -a disablesleep 0` and `… 1` without a password. Nothing else. |

That's everything, and both are plain files you can inspect. The rule is created the first time you turn Stay Awake on (Option 1), or by `install.sh` (Option 2).

## FAQ

**Will it ask for my password when I toggle it?**
No. You enter it once: the first time you turn it on, or during `install.sh`.

**What if Sleepless crashes while Stay Awake is on?**
Your Mac stays awake until Sleepless starts again. On launch it always resets sleep to normal.

**Can I take the laptop with me while it's running?**
Not in a bag. A closed MacBook that's working gets warm, so turn Stay Awake off before you pack it.

## Removing it

Quit Sleepless and drag it from Applications to the Trash. If you turned on Open at Login, also remove it from System Settings → General → Login Items.

To also remove the permission rule, run `bash Sleepless/uninstall.sh`, or in Terminal: `sudo rm /etc/sudoers.d/sleepless`. Left in place, the rule can only switch lid-closed sleep on or off.
