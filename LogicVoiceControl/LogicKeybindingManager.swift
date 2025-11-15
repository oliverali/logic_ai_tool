//
//  LogicKeybindingManager.swift
//  LogicVoiceControl
//
//  Dynamically loads Logic Pro key bindings from user preferences
//  Adapts to user's custom keyboard shortcuts instead of assuming defaults
//

import Foundation
import CoreGraphics

/// Represents a key binding with key code and modifiers
struct KeyBinding {
    let keyCode: CGKeyCode
    let modifiers: CGEventFlags

    init(keyCode: CGKeyCode, modifiers: CGEventFlags = []) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }
}

/// Manages Logic Pro key bindings by reading user preferences
class LogicKeybindingManager {
    static let shared = LogicKeybindingManager()

    private var commandMap: [String: KeyBinding] = [:]
    private let preferencesPath = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Preferences/com.apple.logic10.plist")

    // Logic Pro command IDs (internal identifiers from com.apple.logic10.plist)
    // These are the actual command IDs used by Logic Pro in the KeyCommands dictionary
    private let commandIDs = [
        "play": 920,          // Play/Stop (spacebar)
        "record": 7,          // Record (R key)
        "mute": 934,          // Mute Selected Tracks (M key)
        "solo": 902,          // Solo Selected Tracks (S key)
        "undo": 960,          // Undo (Cmd+Z)
        "selectTrack1": 1001, // Select Track 1 (Cmd+1)
        "selectTrack2": 1002, // Select Track 2 (Cmd+2)
        "selectTrack3": 1003, // Select Track 3 (Cmd+3)
        "selectTrack4": 1004, // Select Track 4 (Cmd+4)
        "selectTrack5": 1005, // Select Track 5 (Cmd+5)
        "selectTrack6": 1006, // Select Track 6 (Cmd+6)
        "selectTrack7": 1007, // Select Track 7 (Cmd+7)
        "selectTrack8": 1008, // Select Track 8 (Cmd+8)
        "selectTrack9": 1009  // Select Track 9 (Cmd+9)
    ]

    // Fallback default key bindings (Logic Pro defaults)
    private let defaultBindings: [String: KeyBinding] = [
        "play": KeyBinding(keyCode: 49),                    // Spacebar
        "record": KeyBinding(keyCode: 15),                  // R
        "mute": KeyBinding(keyCode: 46),                    // M
        "solo": KeyBinding(keyCode: 1),                     // S
        "undo": KeyBinding(keyCode: 6, modifiers: .maskCommand), // Cmd+Z
        "selectTrack1": KeyBinding(keyCode: 18, modifiers: .maskCommand), // Cmd+1
        "selectTrack2": KeyBinding(keyCode: 19, modifiers: .maskCommand), // Cmd+2
        "selectTrack3": KeyBinding(keyCode: 20, modifiers: .maskCommand), // Cmd+3
        "selectTrack4": KeyBinding(keyCode: 21, modifiers: .maskCommand), // Cmd+4
        "selectTrack5": KeyBinding(keyCode: 23, modifiers: .maskCommand), // Cmd+5
        "selectTrack6": KeyBinding(keyCode: 22, modifiers: .maskCommand), // Cmd+6
        "selectTrack7": KeyBinding(keyCode: 26, modifiers: .maskCommand), // Cmd+7
        "selectTrack8": KeyBinding(keyCode: 28, modifiers: .maskCommand), // Cmd+8
        "selectTrack9": KeyBinding(keyCode: 25, modifiers: .maskCommand)  // Cmd+9
    ]

    private init() {
        loadKeybindings()
    }

    /// Loads key bindings from Logic Pro preferences
    func loadKeybindings() {
        guard FileManager.default.fileExists(atPath: preferencesPath.path) else {
            print("Logic Pro preferences not found at: \(preferencesPath.path)")
            print("Using default key bindings")
            commandMap = defaultBindings
            return
        }

        guard let prefs = NSDictionary(contentsOf: preferencesPath) as? [String: Any] else {
            print("Failed to read Logic Pro preferences")
            print("Using default key bindings")
            commandMap = defaultBindings
            return
        }

        // Look for KeyCommands dictionary (not UserKeyCommands)
        if let keyCommands = prefs["KeyCommands"] as? [String: [String: Any]] {
            parseKeyCommands(keyCommands)
        } else {
            print("No KeyCommands found in preferences")
            print("Using default key bindings")
            commandMap = defaultBindings
        }

        // Fill in any missing commands with defaults
        for (key, defaultBinding) in defaultBindings {
            if commandMap[key] == nil {
                commandMap[key] = defaultBinding
            }
        }

        printLoadedBindings()
    }

    /// Parses KeyCommands dictionary from Logic Pro preferences
    private func parseKeyCommands(_ keyCommands: [String: [String: Any]]) {
        for (key, commandID) in commandIDs {
            let idString = String(commandID)

            guard let command = keyCommands[idString],
                  let keyValue = command["Key"] as? Int else {
                continue
            }

            // Parse modifiers
            var modifiers: CGEventFlags = []

            // Check Flags field (used for Command key in track selection)
            if let flags = command["Flags"] as? Int, flags == 1 {
                modifiers.insert(.maskCommand)
            }

            // Check Modifier field (used for other modifier keys)
            if let modifierValue = command["Modifier"] as? Int {
                // Logic Pro modifier encoding:
                // 1 = Command
                // 2 = Shift
                // 4 = Option
                // 8 = Control
                // Combinations are additive (e.g., 5 = Command + Option)
                if modifierValue & 1 != 0 { modifiers.insert(.maskCommand) }
                if modifierValue & 2 != 0 { modifiers.insert(.maskShift) }
                if modifierValue & 4 != 0 { modifiers.insert(.maskAlternate) }
                if modifierValue & 8 != 0 { modifiers.insert(.maskControl) }
            }

            let binding = KeyBinding(keyCode: CGKeyCode(keyValue), modifiers: modifiers)
            commandMap[key] = binding
        }
    }

    /// Prints loaded key bindings for debugging
    private func printLoadedBindings() {
        print("\n=== Logic Pro Key Bindings Loaded ===")
        for (key, binding) in commandMap.sorted(by: { $0.key < $1.key }) {
            let modString = modifiersToString(binding.modifiers)
            let modPrefix = modString.isEmpty ? "" : "\(modString)+"
            print("  \(key): \(modPrefix)keyCode[\(binding.keyCode)]")
        }
        print("=====================================\n")
    }

    /// Converts modifier flags to readable string
    private func modifiersToString(_ modifiers: CGEventFlags) -> String {
        var parts: [String] = []
        if modifiers.contains(.maskCommand) { parts.append("Cmd") }
        if modifiers.contains(.maskShift) { parts.append("Shift") }
        if modifiers.contains(.maskAlternate) { parts.append("Option") }
        if modifiers.contains(.maskControl) { parts.append("Ctrl") }
        return parts.joined(separator: "+")
    }

    // MARK: - Public API

    /// Gets the key binding for a specific command
    func getBinding(for command: String) -> KeyBinding? {
        return commandMap[command]
    }

    /// Gets the key binding for play/stop
    var playBinding: KeyBinding {
        return commandMap["play"] ?? defaultBindings["play"]!
    }

    /// Gets the key binding for record
    var recordBinding: KeyBinding {
        return commandMap["record"] ?? defaultBindings["record"]!
    }

    /// Gets the key binding for mute
    var muteBinding: KeyBinding {
        return commandMap["mute"] ?? defaultBindings["mute"]!
    }

    /// Gets the key binding for solo
    var soloBinding: KeyBinding {
        return commandMap["solo"] ?? defaultBindings["solo"]!
    }

    /// Gets the key binding for undo
    var undoBinding: KeyBinding {
        return commandMap["undo"] ?? defaultBindings["undo"]!
    }

    /// Gets the key binding for selecting a specific track (1-9)
    func getTrackSelectionBinding(track: Int) -> KeyBinding? {
        guard track >= 1 && track <= 9 else { return nil }
        let key = "selectTrack\(track)"
        return commandMap[key] ?? defaultBindings[key]
    }

    /// Reloads key bindings from preferences (call if user changes Logic Pro settings)
    func reload() {
        commandMap.removeAll()
        loadKeybindings()
    }
}
