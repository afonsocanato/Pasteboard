import Carbon.HIToolbox
import AppKit
import SwiftUI
import ServiceManagement

final class FloatingPanel: NSPanel {
    var onResign: (() -> Void)?

    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 290, height: 320),
                   styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isFloatingPanel = true
        level = .floating
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovableByWindowBackground = false   // dragging is done by DragArea in the header/footer
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func resignKey() {
        super.resignKey()
        onResign?()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let store = ClipStore()
    private lazy var monitor = PasteboardMonitor(store: store)
    private let hotKey = HotKey()
    private var statusItem: NSStatusItem!
    private let panel = FloatingPanel()
    private var model: PanelModel?
    private var keyMonitor: Any?
    private let menu = NSMenu()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "doc.on.clipboard",
                                           accessibilityDescription: "Pasteboard")
        statusItem.button?.image = Icon.menuBar()
        menu.delegate = self
        statusItem.menu = menu

        hotKey.onPress = { [weak self] in self?.togglePanel() }
        if !hotKey.register(Prefs.currentHotKey) {
            NSLog("Pasteboard: could not register hotkey")
        }
        panel.onResign = { [weak self] in self?.hidePanel() }

        monitor.start()
        if CommandLine.arguments.contains("--show") {   // used to take README/portfolio screenshots
            let args = CommandLine.arguments
            if let v = args.first(where: { $0.hasPrefix("--apps=") }) {
                monitor.scriptedApps = v.dropFirst(7).components(separatedBy: ",")
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let self else { return }
                if args.contains("--dark") { NSApp.appearance = NSAppearance(named: .darkAqua) }
                if args.contains("--light") { NSApp.appearance = NSAppearance(named: .aqua) }
                self.showPanel()
                if let q = args.first(where: { $0.hasPrefix("--query=") }) {
                    self.model?.query = String(q.dropFirst(8))
                }
                self.panel.onResign = nil   // keep open while capturing
                if let s = NSScreen.screens.max(by: { $0.backingScaleFactor < $1.backingScaleFactor }) {
                    let f = s.visibleFrame
                    self.panel.setFrameOrigin(NSPoint(x: f.midX - 145, y: f.midY - 160))
                }
                FileHandle.standardError.write(Data("WINDOW \(self.panel.windowNumber)\n".utf8))
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.wipeFiles()
    }

    // MARK: Panel

    private func togglePanel() {
        panel.isVisible ? hidePanel() : showPanel()
    }

    private func showPanel() {
        let model = PanelModel(store: store)
        model.onPick = { [weak self] in self?.paste($0) }
        model.onClear = { [weak self] in
            self?.store.clearAll()
            self?.hidePanel()
        }
        self.model = model
        panel.contentView = NSHostingView(rootView: PanelView(model: model))

        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        if let f = screen?.visibleFrame {
            let size = panel.frame.size
            panel.setFrameOrigin(NSPoint(x: f.midX - size.width / 2, y: f.minY + 12))   // bottom-center, just above the Dock
        }
        panel.makeKeyAndOrderFront(nil)
        installKeyMonitor()
    }

    private func hidePanel() {
        guard panel.isVisible else { return }
        panel.orderOut(nil)
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        model = nil
    }

    private func installKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self, self.panel.isVisible, let model = self.model else { return e }
            let cmd = e.modifierFlags.contains(.command)
            switch e.keyCode {
            case 126: model.move(-1); return nil                       // ↑
            case 125: model.move(1); return nil                        // ↓
            case 53: self.hidePanel(); return nil                      // esc
            case 51 where cmd: model.deleteSelected(); return nil      // ⌘⌫
            default: break
            }
            return e
        }
    }

    private func paste(_ item: ClipItem) {
        hidePanel()
        store.markUsed(item.id)
        monitor.write(item)
        // The panel is non-activating, so the previous app is still frontmost.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            self?.monitor.simulatePaste()
        }
    }

    // MARK: Menu bar menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let preset = Prefs.currentHotKey

        menu.addItem(item("Abrir histórico  (\(preset.label))", #selector(openPanel)))
        if !PasteboardMonitor.canPaste {
            menu.addItem(item("⚠︎ Permitir colar automático…", #selector(openAccessibility)))
        }
        menu.addItem(.separator())

        menu.addItem(item("Limpar histórico", #selector(clearHistory)))

        let keys = NSMenu()
        for (idx, p) in Prefs.hotKeyPresets.enumerated() {
            let i = item(p.label, #selector(setHotKey(_:)), tag: idx)
            i.state = Prefs.hotKeyIndex == idx ? .on : .off
            keys.addItem(i)
        }
        keys.addItem(.separator())
        let custom = item(Prefs.hotKeyIndex == -1 ? "Personalizado: \(Prefs.currentHotKey.label)  —  alterar…" : "Personalizar…",
                          #selector(recordHotKey))
        custom.state = Prefs.hotKeyIndex == -1 ? .on : .off
        keys.addItem(custom)
        menu.addItem(submenu("Atalho: \(preset.label)", keys))

        menu.addItem(.separator())
        let pause = item("Pausar captura", #selector(togglePause))
        pause.state = Prefs.paused ? .on : .off
        menu.addItem(pause)
        let login = item("Abrir automaticamente quando o Mac arranca", #selector(toggleLogin))
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(item("Sair do Pasteboard", #selector(quit), key: "q"))
    }

    private func item(_ title: String, _ action: Selector, tag: Int = 0, key: String = "") -> NSMenuItem {
        let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
        i.target = self
        i.tag = tag
        return i
    }

    private func submenu(_ title: String, _ menu: NSMenu) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        i.submenu = menu
        return i
    }

    @objc private func openAccessibility() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func openPanel() {
        DispatchQueue.main.async { self.showPanel() }
    }

    @objc private func clearHistory() { store.clearAll() }

    @objc private func setHotKey(_ sender: NSMenuItem) {
        Prefs.hotKeyIndex = sender.tag
        hotKey.register(Prefs.currentHotKey)
    }

    @objc private func recordHotKey() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Prime o novo atalho"
        alert.informativeText = "Use pelo menos ⌃, ⌥ ou ⌘ juntamente com uma tecla (ex.: ⌃V)."
        alert.addButton(withTitle: "Cancelar")
        var captured: HotKeyPreset?
        let mon = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
            let f = e.modifierFlags.intersection(.deviceIndependentFlagsMask)
            guard f.contains(.command) || f.contains(.control) || f.contains(.option) else { return nil }
            var mods = 0, label = ""
            if f.contains(.control) { mods |= controlKey; label += "⌃" }
            if f.contains(.option) { mods |= optionKey; label += "⌥" }
            if f.contains(.shift) { mods |= shiftKey; label += "⇧" }
            if f.contains(.command) { mods |= cmdKey; label += "⌘" }
            let names: [UInt16: String] = [49: "Espaço", 36: "↩", 48: "⇥", 51: "⌫"]
            label += names[e.keyCode] ?? (e.charactersIgnoringModifiers ?? "?").uppercased()
            captured = HotKeyPreset(label: label, keyCode: UInt32(e.keyCode), modifiers: UInt32(mods))
            NSApp.stopModal(withCode: .OK)
            return nil
        }
        alert.runModal()
        if let mon { NSEvent.removeMonitor(mon) }
        if let c = captured {
            Prefs.setCustomHotKey(c)
            if !hotKey.register(c) { NSLog("Pasteboard: could not register custom hotkey") }
        }
    }

    @objc private func togglePause() { Prefs.paused.toggle() }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSLog("Pasteboard: launch at login failed: \(error)")
        }
    }

    @objc private func quit() { NSApp.terminate(nil) }
}
