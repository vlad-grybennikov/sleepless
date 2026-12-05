# Sleepless

Close your MacBook, put it aside, and let the agent, build or download keep running. The screen locks as soon as the lid shuts, so whoever opens the lid next needs your password.

The whole app is one Swift file you can read in five minutes ([Sleepless.swift](Sleepless.swift)): a single menu bar icon, no Dock icon, no dependencies and no network calls. MIT licensed.

## Getting it

Paste this into Terminal:

```bash
git clone https://github.com/vlad-grybennikov/sleepless.git Sleepless && bash Sleepless/install.sh
```

If you received the folder as a zip, unzip it and run `bash ~/Downloads/Sleepless/install.sh` (adjust the path if you unzipped it somewhere else).

The installer compiles the app on your Mac, so there's no "unidentified developer" warning. It asks for your password once, then copies the app to `/Applications` and opens it. You need macOS 13 or later and Apple's Command Line Tools; if those are missing, the installer starts their setup, and you run the same command again when it finishes.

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

## What the installer touches

| Path | Purpose |
|---|---|
| `/Applications/Sleepless.app` | The app |
| `/etc/sudoers.d/sleepless` | Lets your user, and nobody else, run `/usr/bin/pmset -a disablesleep 0` and `… 1` without a password. Nothing else. |

That's everything, and both are plain files you can inspect.

## FAQ

**Will it ask for my password when I toggle it?**
No. You enter it once, during installation.

**What if Sleepless crashes while Stay Awake is on?**
Your Mac stays awake until Sleepless starts again. On launch it always resets sleep to normal.

**Can I take the laptop with me while it's running?**
Not in a bag. A closed MacBook that's working gets warm, so turn Stay Awake off before you pack it.

## Removing it

```bash
bash Sleepless/uninstall.sh
```

This removes the app and the sudoers rule and restores normal sleep. If you turned on Open at Login, also remove Sleepless from System Settings → General → Login Items.

---

Thanks to [SuhelMakkad/sleepless](https://github.com/SuhelMakkad/sleepless) and [Aboudjem/Sleepless](https://github.com/Aboudjem/Sleepless) for the idea.
