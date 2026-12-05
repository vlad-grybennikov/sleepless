// Sleepless — keep a MacBook running with the lid closed, and lock the screen when the lid closes.
// MIT License. Single file, no dependencies, no network access.

import AppKit
import IOKit
import IOKit.ps
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let toggleItem = NSMenuItem(title: "Stay Awake with Lid Closed", action: #selector(toggle), keyEquivalent: "")
    private let countdownItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let timerMenu = NSMenu()
    private let batteryMenu = NSMenu()
    private let loginItem = NSMenuItem(title: "Open at Login", action: #selector(toggleLogin), keyEquivalent: "")

    private let defaults = UserDefaults.standard
    private var enabled = false
    private var offAt: Date?            // when the auto-off timer fires
    private var wasUnattended = false
    private var tick: Timer?            // runs only while enabled

    private var autoOffHours: Int {      // 0 = never
        get { defaults.integer(forKey: "autoOffHours") }
        set { defaults.set(newValue, forKey: "autoOffHours") }
    }
    private var batteryFloor: Int {      // percent, 5–50
        get { defaults.object(forKey: "batteryFloor") as? Int ?? 15 }
        set { defaults.set(newValue, forKey: "batteryFloor") }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        toggleItem.target = self
        loginItem.target = self
        countdownItem.isEnabled = false

        for (title, hours) in [("Never", 0), ("1 Hour", 1), ("2 Hours", 2)] {
            let item = NSMenuItem(title: title, action: #selector(pickTimer(_:)), keyEquivalent: "")
            item.target = self
            item.tag = hours
            timerMenu.addItem(item)
        }
        for percent in [5, 10, 15, 20, 30, 40, 50] {
            let item = NSMenuItem(title: "\(percent)%", action: #selector(pickFloor(_:)), keyEquivalent: "")
            item.target = self
            item.tag = percent
            batteryMenu.addItem(item)
        }
        let timerItem = NSMenuItem(title: "Auto-Off Timer", action: nil, keyEquivalent: "")
        timerItem.submenu = timerMenu
        let batteryItem = NSMenuItem(title: "Auto-Off on Battery Below", action: nil, keyEquivalent: "")
        batteryItem.submenu = batteryMenu

        let menu = NSMenu()
        menu.addItem(toggleItem)
        menu.addItem(countdownItem)
        menu.addItem(.separator())
        menu.addItem(timerItem)
        menu.addItem(batteryItem)
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Sleepless", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu

        // Always start idle (sleep allowed), also cleaning up after a crash.
        _ = setSleepDisabled(false)
        update()
    }

    func applicationWillTerminate(_ notification: Notification) {
        _ = setSleepDisabled(false)
    }

    // MARK: Actions

    @objc private func toggle() {
        if enabled { setEnabled(false); return }
        if let level = batteryLevelIfOnBattery(), level <= batteryFloor {
            alert("Battery is at \(level)%",
                  "Sleepless turns off on battery below \(batteryFloor)%. Plug in or lower the limit.")
            return
        }
        // First use: install the permission rule (macOS shows its password dialog once), then retry.
        guard setSleepDisabled(true) || (installPermission() && setSleepDisabled(true)) else { return }
        setEnabled(true)
    }

    @objc private func pickTimer(_ sender: NSMenuItem) {
        autoOffHours = sender.tag
        if enabled { startCountdown() }
        update()
    }

    @objc private func pickFloor(_ sender: NSMenuItem) {
        batteryFloor = sender.tag
        update()
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            alert("Couldn't change login item", error.localizedDescription)
        }
        update()
    }

    // MARK: State

    /// Call with `true` only after `setSleepDisabled(true)` succeeded.
    private func setEnabled(_ on: Bool) {
        if !on { _ = setSleepDisabled(false) }
        enabled = on
        tick?.invalidate()
        tick = nil
        offAt = nil
        if on {
            wasUnattended = isLidClosed() && !hasExternalDisplay()
            startCountdown()
            let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.onTick() }
            timer.tolerance = 0.5
            RunLoop.main.add(timer, forMode: .common) // keeps ticking while the menu is open
            tick = timer
        }
        update()
    }

    private func startCountdown() {
        offAt = autoOffHours > 0 ? Date().addingTimeInterval(TimeInterval(autoOffHours * 3600)) : nil
    }

    private var tickCount = 0
    private func onTick() {
        tickCount += 1
        if let offAt, Date() >= offAt { setEnabled(false); return }
        if tickCount % 30 == 0, let level = batteryLevelIfOnBattery(), level <= batteryFloor {
            setEnabled(false); return
        }
        if tickCount % 2 == 0 { checkLid() }
        updateCountdown()
    }

    // MARK: Lid → lock screen

    private func checkLid() {
        // "Unattended" = lid closed and no external display (HDMI, USB-C, DisplayPort…) in use.
        // Lock when that starts: the lid closes with no monitor, or the monitor is unplugged
        // while the lid is closed. Docked clamshell mode with a monitor keeps working normally.
        let unattended = isLidClosed() && !hasExternalDisplay()
        defer { wasUnattended = unattended }
        if unattended && !wasUnattended { lockScreen() }
    }

    private func isLidClosed() -> Bool {
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != 0 else { return false }
        defer { IOObjectRelease(root) }
        let value = IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue()
        return (value as? Bool) ?? false
    }

    private func hasExternalDisplay() -> Bool {
        var count: UInt32 = 0
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        guard CGGetActiveDisplayList(16, &ids, &count) == .success else { return false }
        return ids.prefix(Int(count)).contains { CGDisplayIsBuiltin($0) == 0 }
    }

    /// Same as Control-Command-Q (the "Lock Screen" item in the Apple menu).
    private func lockScreen() {
        if let handle = dlopen("/System/Library/PrivateFrameworks/login.framework/Versions/Current/login", RTLD_LAZY),
           let symbol = dlsym(handle, "SACLockScreenImmediate") {
            typealias LockFn = @convention(c) () -> Int32
            _ = unsafeBitCast(symbol, to: LockFn.self)()
        } else {
            run("/usr/bin/pmset", ["displaysleepnow"])
        }
    }

    // MARK: Battery

    /// Battery percentage when running on battery; nil when on AC power or on a Mac without a battery.
    private func batteryLevelIfOnBattery() -> Int? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let type = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?,
              type == kIOPSBatteryPowerValue,
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for source in list {
            guard let desc = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  let current = desc[kIOPSCurrentCapacityKey] as? Int,
                  let max = desc[kIOPSMaxCapacityKey] as? Int, max > 0 else { continue }
            return current * 100 / max
        }
        return nil
    }

    // MARK: Helpers

    /// Runs `sudo -n /usr/bin/pmset -a disablesleep 0|1`, which the permission rule allows without a password.
    private func setSleepDisabled(_ disabled: Bool) -> Bool {
        run("/usr/bin/sudo", ["-n", "/usr/bin/pmset", "-a", "disablesleep", disabled ? "1" : "0"]) == 0
    }

    /// One-time setup: writes /etc/sudoers.d/sleepless, letting the current user (only) run exactly
    /// `pmset -a disablesleep 0` and `pmset -a disablesleep 1` without a password. Same rule as install.sh.
    private func installPermission() -> Bool {
        let user = NSUserName()
        guard user.range(of: "^[A-Za-z0-9._-]+$", options: .regularExpression) != nil else {
            alert("Setup failed", "Unsupported user name: \(user)")
            return false
        }
        let rule = "\(user) ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1"
        let shell = "f=$(/usr/bin/mktemp) && /bin/echo '\(rule)' > $f && /usr/sbin/visudo -cf $f >/dev/null"
            + " && /usr/bin/install -m 0440 -o root -g wheel $f /etc/sudoers.d/sleepless; r=$?; /bin/rm -f $f; exit $r"
        let prompt = "Sleepless needs your password once to keep your Mac awake with the lid closed."
        let script = "do shell script \"\(shell)\" with prompt \"\(prompt)\" with administrator privileges"
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-e", script]
        let err = Pipe()
        p.standardError = err
        p.standardOutput = FileHandle.nullDevice
        do { try p.run() } catch { return false }
        p.waitUntilExit()
        if p.terminationStatus != 0 {
            let message = String(data: err.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
            if !message.contains("-128") { alert("Setup failed", message) } // -128 = user pressed Cancel
            return false
        }
        return true
    }

    @discardableResult
    private func run(_ path: String, _ args: [String]) -> Int32 {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return -1 }
        p.waitUntilExit()
        return p.terminationStatus
    }

    private func update() {
        let name = enabled ? "cup.and.saucer.fill" : "cup.and.saucer"
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "Sleepless")
        image?.isTemplate = true
        statusItem.button?.image = image
        toggleItem.state = enabled ? .on : .off
        for item in timerMenu.items { item.state = item.tag == autoOffHours ? .on : .off }
        for item in batteryMenu.items { item.state = item.tag == batteryFloor ? .on : .off }
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        updateCountdown()
    }

    private func updateCountdown() {
        var label = enabled ? "Sleepless: Mac stays awake with lid closed" : "Sleepless: normal sleep"
        if enabled, let offAt {
            let s = max(0, Int(offAt.timeIntervalSinceNow.rounded()))
            let text = String(format: "Turns off in %d:%02d:%02d", s / 3600, s % 3600 / 60, s % 60)
            countdownItem.title = text
            countdownItem.isHidden = false
            label += " · " + text.lowercased()
        } else {
            countdownItem.isHidden = true
        }
        statusItem.button?.toolTip = label
    }

    private func alert(_ title: String, _ text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        a.runModal()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only, no Dock icon
app.run()
