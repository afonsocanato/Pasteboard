import Foundation
import Carbon.HIToolbox

struct HotKeyPreset {
    let label: String
    let keyCode: UInt32
    let modifiers: UInt32
}

enum Prefs {
    private static let d = UserDefaults.standard

    static let hotKeyPresets: [HotKeyPreset] = [
        HotKeyPreset(label: "⌃V", keyCode: UInt32(kVK_ANSI_V), modifiers: UInt32(controlKey)),
        HotKeyPreset(label: "⌃⌘V", keyCode: UInt32(kVK_ANSI_V), modifiers: UInt32(controlKey | cmdKey)),
        HotKeyPreset(label: "⇧⌘V", keyCode: UInt32(kVK_ANSI_V), modifiers: UInt32(shiftKey | cmdKey)),
        HotKeyPreset(label: "⌥⌘V", keyCode: UInt32(kVK_ANSI_V), modifiers: UInt32(optionKey | cmdKey)),
        HotKeyPreset(label: "⌃⌥V", keyCode: UInt32(kVK_ANSI_V), modifiers: UInt32(controlKey | optionKey)),
        HotKeyPreset(label: "⌃⇧V", keyCode: UInt32(kVK_ANSI_V), modifiers: UInt32(controlKey | shiftKey)),
    ]

    /// Index into `hotKeyPresets`, or -1 when a custom shortcut is in use.
    static var hotKeyIndex: Int {
        get {
            let v = d.object(forKey: "hotKeyChoice") as? Int ?? 0
            return v == -1 || hotKeyPresets.indices.contains(v) ? v : 0
        }
        set { d.set(newValue, forKey: "hotKeyChoice") }
    }

    static func setCustomHotKey(_ p: HotKeyPreset) {
        d.set(Int(p.keyCode), forKey: "customKeyCode")
        d.set(Int(p.modifiers), forKey: "customModifiers")
        d.set(p.label, forKey: "customLabel")
        hotKeyIndex = -1
    }

    static var currentHotKey: HotKeyPreset {
        let i = hotKeyIndex
        if i >= 0 { return hotKeyPresets[i] }
        return HotKeyPreset(label: d.string(forKey: "customLabel") ?? "?",
                            keyCode: UInt32(d.integer(forKey: "customKeyCode")),
                            modifiers: UInt32(d.integer(forKey: "customModifiers")))
    }

    static var paused: Bool {
        get { d.bool(forKey: "paused") }
        set { d.set(newValue, forKey: "paused") }
    }

    static var askedAccessibility: Bool {
        get { d.bool(forKey: "askedAccessibility") }
        set { d.set(newValue, forKey: "askedAccessibility") }
    }
}
