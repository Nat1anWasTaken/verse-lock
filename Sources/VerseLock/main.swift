import AppKit
import os
import SwiftUI

let log = Logger(subsystem: "tw.nath.verse-lock", category: "app")

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private let controller = Controller()
    private let signInWindow = SignInWindow()
    private var statusItem: NSStatusItem?
    private let enabledItem = NSMenuItem(title: "Show on Lock Screen", action: #selector(toggleEnabled), keyEquivalent: "")
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Settings.registerDefaults()

        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(enabledItem)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Preview", action: #selector(preview), keyEquivalent: "")
        menu.addItem(withTitle: "Sign In to Spotify…", action: #selector(signIn), keyEquivalent: "")
        menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Verse Lock", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        for item in menu.items where item.action != #selector(NSApplication.terminate) { item.target = self }

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "quote.bubble", accessibilityDescription: "Verse Lock")
        item.menu = menu
        statusItem = item

        NSApp.mainMenu = Self.shortcuts()
        controller.start()
        if CommandLine.arguments.contains("--preview") { controller.preview() }
        if CommandLine.arguments.contains("--settings") { openSettings() }
    }

    /// Never seen, as the app has no menu bar of its own, but without these items
    /// ⌘V, ⌘C and the like do nothing in the sign-in window.
    private static func shortcuts() -> NSMenu {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll), keyEquivalent: "a")
        edit.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose), keyEquivalent: "w")

        let main = NSMenu()
        for menu in [NSMenu(title: "Verse Lock"), edit] {
            let item = NSMenuItem()
            item.submenu = menu
            main.addItem(item)
        }
        return main
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        enabledItem.state = Settings.enabled ? .on : .off
    }

    @objc private func toggleEnabled() { Settings.enabled.toggle() }
    @objc private func preview() { controller.preview() }
    @objc private func signIn() { signInWindow.open() }

    @objc private func openSettings() {
        if settingsWindow == nil {
            let view = SettingsView(model: SettingsModel(), preview: { [weak self] in self?.preview() }, signIn: { [weak self] in self?.signIn() })
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = "Verse Lock Settings"
            window.styleMask = [.titled, .closable, .resizable]
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    /// Frees the settings window's views.
    func windowWillClose(_ notification: Notification) { settingsWindow = nil }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    withExtendedLifetime(delegate) { app.run() }
}
