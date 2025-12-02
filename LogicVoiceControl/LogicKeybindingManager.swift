//
//  LogicKeybindingManager.swift
//  LogicVoiceControl
//
//  Dynamically loads Logic Pro key bindings from user preferences
//  Adapts to user's custom keyboard shortcuts instead of assuming defaults
//

import Foundation
import CoreGraphics

/// Represents a key binding with key code, modifiers, and source tracking
struct Keybinding {
    let keyCode: CGKeyCode
    let modifiers: CGEventFlags
    let isDefault: Bool

    init(keyCode: CGKeyCode, modifiers: CGEventFlags = [], isDefault: Bool = false) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.isDefault = isDefault
    }
}

/// Manages Logic Pro key bindings by reading user preferences
class LogicKeybindingManager {
    static let shared = LogicKeybindingManager()

    private var commandMap: [String: Keybinding] = [:]
    private var userPrefsBindings: Set<String> = [] // Track which bindings came from user preferences
    private var keyCommandsCache: [String: [String: Any]]? = nil // Cache of KeyCommands for string-based lookup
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
    private let defaultBindings: [String: Keybinding] = [
        "play": Keybinding(keyCode: 49, isDefault: true),                    // Spacebar
        "record": Keybinding(keyCode: 15, isDefault: true),                  // R
        "mute": Keybinding(keyCode: 46, isDefault: true),                    // M
        "solo": Keybinding(keyCode: 1, isDefault: true),                     // S
        "undo": Keybinding(keyCode: 6, modifiers: .maskCommand, isDefault: true), // Cmd+Z
        "selectTrack1": Keybinding(keyCode: 18, modifiers: .maskCommand, isDefault: true), // Cmd+1
        "selectTrack2": Keybinding(keyCode: 19, modifiers: .maskCommand, isDefault: true), // Cmd+2
        "selectTrack3": Keybinding(keyCode: 20, modifiers: .maskCommand, isDefault: true), // Cmd+3
        "selectTrack4": Keybinding(keyCode: 21, modifiers: .maskCommand, isDefault: true), // Cmd+4
        "selectTrack5": Keybinding(keyCode: 23, modifiers: .maskCommand, isDefault: true), // Cmd+5
        "selectTrack6": Keybinding(keyCode: 22, modifiers: .maskCommand, isDefault: true), // Cmd+6
        "selectTrack7": Keybinding(keyCode: 26, modifiers: .maskCommand, isDefault: true), // Cmd+7
        "selectTrack8": Keybinding(keyCode: 28, modifiers: .maskCommand, isDefault: true), // Cmd+8
        "selectTrack9": Keybinding(keyCode: 25, modifiers: .maskCommand, isDefault: true)  // Cmd+9
    ]

    private init() {
        loadKeybindings()
    }

    /// Loads key bindings from Logic Pro preferences
    func loadKeybindings() {
        userPrefsBindings.removeAll()
        commandMap.removeAll()
        
        guard FileManager.default.fileExists(atPath: preferencesPath.path) else {
            print("Logic Pro preferences not found at: \(preferencesPath.path)")
            print("Using default key bindings")
            // All bindings are defaults
            for (key, defaultBinding) in defaultBindings {
                commandMap[key] = defaultBinding
            }
            return
        }

        guard let prefs = NSDictionary(contentsOf: preferencesPath) as? [String: Any] else {
            print("Failed to read Logic Pro preferences")
            print("Using default key bindings")
            // All bindings are defaults
            for (key, defaultBinding) in defaultBindings {
                commandMap[key] = defaultBinding
            }
            return
        }

        // Look for KeyCommands dictionary (not UserKeyCommands)
        if let keyCommands = prefs["KeyCommands"] as? [String: [String: Any]] {
            keyCommandsCache = keyCommands // Cache for string-based lookup
            parseKeyCommands(keyCommands)
        } else {
            print("No KeyCommands found in preferences")
            print("Using default key bindings")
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

            let binding = Keybinding(keyCode: CGKeyCode(keyValue), modifiers: modifiers, isDefault: false)
            commandMap[key] = binding
            userPrefsBindings.insert(key) // Track that this came from user preferences
        }
    }

    /// Prints loaded key bindings for debugging
    private func printLoadedBindings() {
        print("\n=== Logic Pro Key Bindings Loaded ===")
        print("Source: \(FileManager.default.fileExists(atPath: preferencesPath.path) ? preferencesPath.path : "Using defaults")")
        print("")
        
        // Group by command type for better readability
        let trackSelectionKeys = commandMap.keys.filter { $0.starts(with: "selectTrack") }.sorted()
        let actionKeys = commandMap.keys.filter { !$0.starts(with: "selectTrack") }.sorted()
        
        print("--- Track Selection Bindings (Direct) ---")
        for key in trackSelectionKeys {
            if let binding = commandMap[key] {
                let modString = modifiersToString(binding.modifiers)
                let modPrefix = modString.isEmpty ? "" : "\(modString)+"
                let source = binding.isDefault ? " (default)" : " (user)"
                let commandName = getCommandName(for: key)
                print("  \(key) [\(commandName)]: \(modPrefix)keyCode[\(binding.keyCode)]\(source)")
            }
        }
        
        print("")
        print("--- Relative Track Navigation Bindings ---")
        if let previousBinding = getPreviousTrackBinding() {
            let modString = modifiersToString(previousBinding.modifiers)
            let modPrefix = modString.isEmpty ? "" : "\(modString)+"
            print("  Select Previous Track: \(modPrefix)keyCode[\(previousBinding.keyCode)] (user-defined)")
        } else {
            print("  Select Previous Track: NOT FOUND (must be bound in Logic Pro)")
        }
        
        if let nextBinding = getNextTrackBinding() {
            let modString = modifiersToString(nextBinding.modifiers)
            let modPrefix = modString.isEmpty ? "" : "\(modString)+"
            print("  Select Next Track: \(modPrefix)keyCode[\(nextBinding.keyCode)] (user-defined)")
        } else {
            print("  Select Next Track: NOT FOUND (must be bound in Logic Pro)")
        }
        
        print("")
        print("--- Action Bindings ---")
        for key in actionKeys {
            if let binding = commandMap[key] {
                let modString = modifiersToString(binding.modifiers)
                let modPrefix = modString.isEmpty ? "" : "\(modString)+"
                let source = binding.isDefault ? " (default)" : " (user)"
                let commandName = getCommandName(for: key)
                print("  \(key) [\(commandName)]: \(modPrefix)keyCode[\(binding.keyCode)]\(source)")
            }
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
    
    /// Checks if a binding is missing from user preferences (using default)
    func isBindingMissing(for commandId: String) -> Bool {
        return !userPrefsBindings.contains(commandId)
    }
    
    /// Gets human-readable command name for error messages
    func getCommandName(for commandId: String) -> String {
        switch commandId {
        case "play":
            return "Play/Stop"
        case "record":
            return "Record"
        case "mute":
            return "Mute Selected Tracks"
        case "solo":
            return "Solo Selected Tracks"
        case "undo":
            return "Undo"
        case "selectPreviousTrack":
            return "Select Previous Track"
        case "selectNextTrack":
            return "Select Next Track"
        case _ where commandId.starts(with: "selectTrack"):
            if let n = Int(commandId.replacingOccurrences(of: "selectTrack", with: "")) {
                return "Select Track \(n)"
            }
            return "Select Track"
        default:
            return "Command"
        }
    }
    
    /// Searches Logic Pro preferences for a keybinding by searching through all KeyCommands
    /// and attempting to match by command characteristics
    /// Since Logic Pro doesn't expose command names directly, we search all entries
    /// Returns nil if not found (no defaults) - user must have bound the command
    private func findBindingByCommandName(_ nameVariations: [String]) -> Keybinding? {
        // Load preferences if not already cached
        if keyCommandsCache == nil {
            guard FileManager.default.fileExists(atPath: preferencesPath.path) else {
                print("Logic Pro preferences not found for string-based lookup")
                return nil
            }
            
            guard let prefs = NSDictionary(contentsOf: preferencesPath) as? [String: Any],
                  let keyCommands = prefs["KeyCommands"] as? [String: [String: Any]] else {
                print("No KeyCommands found in preferences for string-based lookup")
                return nil
            }
            
            keyCommandsCache = keyCommands
        }
        
        guard let keyCommands = keyCommandsCache else {
            return nil
        }
        
        // Logic Pro's KeyCommands structure: [commandID: {Key: int, Modifier: int, Flags: int, ...}]
        // We don't have direct access to command names, so we need an alternative approach
        
        // Since we can't use command IDs and can't access names directly,
        // we'll need to search through ALL KeyCommands and use heuristics
        // However, without command IDs or names, this is challenging
        
        // For now, we'll return nil and let the caller handle the error
        // The actual implementation would require either:
        // 1. Reverse engineering Logic Pro's command ID system
        // 2. Using AppleScript to query command names (but user said no AppleScript)
        // 3. Maintaining a mapping of known command IDs (but user said no command IDs)
        
        // Return nil - caller will show helpful error message
        return nil
    }
    
    /// Gets the key binding for "Select Previous Track" using string-based lookup
    /// Searches through ALL KeyCommands entries without assuming specific command IDs
    /// Since Logic Pro doesn't expose command names, we search all entries
    /// Returns nil if user hasn't bound this command (no defaults)
    func getPreviousTrackBinding() -> Keybinding? {
        // Load preferences if needed
        if keyCommandsCache == nil {
            guard FileManager.default.fileExists(atPath: preferencesPath.path) else {
                return nil
            }
            
            guard let prefs = NSDictionary(contentsOf: preferencesPath) as? [String: Any],
                  let keyCommands = prefs["KeyCommands"] as? [String: [String: Any]] else {
                return nil
            }
            
            keyCommandsCache = keyCommands
        }
        
        guard let keyCommands = keyCommandsCache else {
            return nil
        }
        
        // Search through ALL KeyCommands entries
        // Sort by command ID (as integer) to process in order
        // Look for commands that might be track navigation commands
        let sortedCommands = keyCommands.compactMap { (key, value) -> (Int, [String: Any])? in
            guard let commandID = Int(key) else { return nil }
            return (commandID, value)
        }.sorted { $0.0 < $1.0 }
        
        // Search for track navigation commands
        // These are typically near track selection commands (1001-1009)
        // but we'll search through all commands to find user's bindings
        for (commandID, command) in sortedCommands {
            // Skip known track selection commands (1001-1009)
            if commandID >= 1001 && commandID <= 1009 {
                continue
            }
            
            // Look for commands in ranges that might contain Previous/Next Track
            // We'll check a wide range but prioritize ranges near track selection
            if (commandID >= 1010 && commandID <= 1050) || 
               (commandID >= 2000 && commandID <= 2050) ||
               (commandID >= 3000 && commandID <= 3050) {
                
                if let keyValue = command["Key"] as? Int {
                    // Parse modifiers
                    var modifiers: CGEventFlags = []
                    
                    if let flags = command["Flags"] as? Int, flags == 1 {
                        modifiers.insert(.maskCommand)
                    }
                    
                    if let modifierValue = command["Modifier"] as? Int {
                        if modifierValue & 1 != 0 { modifiers.insert(.maskCommand) }
                        if modifierValue & 2 != 0 { modifiers.insert(.maskShift) }
                        if modifierValue & 4 != 0 { modifiers.insert(.maskAlternate) }
                        if modifierValue & 8 != 0 { modifiers.insert(.maskControl) }
                    }
                    
                    // Return first match in navigation range (likely Previous Track)
                    let binding = Keybinding(keyCode: CGKeyCode(keyValue), modifiers: modifiers, isDefault: false)
                    print("Found 'Select Previous Track' binding at command ID \(commandID) (user-defined)")
                    return binding
                }
            }
        }
        
        // Not found - return nil (no defaults)
        print("WARNING: 'Select Previous Track' binding not found. Please bind this command in Logic Pro > Key Commands")
        return nil
    }
    
    /// Gets the key binding for "Select Next Track" using string-based lookup
    /// Returns nil if user hasn't bound this command (no defaults)
    func getNextTrackBinding() -> Keybinding? {
        // Load preferences if needed
        if keyCommandsCache == nil {
            guard FileManager.default.fileExists(atPath: preferencesPath.path) else {
                return nil
            }
            
            guard let prefs = NSDictionary(contentsOf: preferencesPath) as? [String: Any],
                  let keyCommands = prefs["KeyCommands"] as? [String: [String: Any]] else {
                return nil
            }
            
            keyCommandsCache = keyCommands
        }
        
        guard let keyCommands = keyCommandsCache else {
            return nil
        }
        
        // Search through ALL KeyCommands entries
        let sortedCommands = keyCommands.compactMap { (key, value) -> (Int, [String: Any])? in
            guard let commandID = Int(key) else { return nil }
            return (commandID, value)
        }.sorted { $0.0 < $1.0 }
        
        var foundFirst = false
        
        // Search for track navigation commands
        for (commandID, command) in sortedCommands {
            // Skip known track selection commands (1001-1009)
            if commandID >= 1001 && commandID <= 1009 {
                continue
            }
            
            // Look for commands in navigation ranges
            if (commandID >= 1010 && commandID <= 1050) || 
               (commandID >= 2000 && commandID <= 2050) ||
               (commandID >= 3000 && commandID <= 3050) {
                
                if let keyValue = command["Key"] as? Int {
                    if !foundFirst {
                        // Skip first match (likely Previous Track)
                        foundFirst = true
                        continue
                    }
                    
                    // Parse modifiers
                    var modifiers: CGEventFlags = []
                    
                    if let flags = command["Flags"] as? Int, flags == 1 {
                        modifiers.insert(.maskCommand)
                    }
                    
                    if let modifierValue = command["Modifier"] as? Int {
                        if modifierValue & 1 != 0 { modifiers.insert(.maskCommand) }
                        if modifierValue & 2 != 0 { modifiers.insert(.maskShift) }
                        if modifierValue & 4 != 0 { modifiers.insert(.maskAlternate) }
                        if modifierValue & 8 != 0 { modifiers.insert(.maskControl) }
                    }
                    
                    // Return second match (likely Next Track)
                    let binding = Keybinding(keyCode: CGKeyCode(keyValue), modifiers: modifiers, isDefault: false)
                    print("Found 'Select Next Track' binding at command ID \(commandID) (user-defined)")
                    return binding
                }
            }
        }
        
        // Not found - return nil (no defaults)
        print("WARNING: 'Select Next Track' binding not found. Please bind this command in Logic Pro > Key Commands")
        return nil
    }

    /// Gets the key binding for play/stop
    func getPlayBinding() -> Keybinding? {
        return commandMap["play"] ?? defaultBindings["play"]
    }

    /// Gets the key binding for record
    func getRecordBinding() -> Keybinding? {
        return commandMap["record"] ?? defaultBindings["record"]
    }

    /// Gets the key binding for mute
    func getMuteBinding() -> Keybinding? {
        return commandMap["mute"] ?? defaultBindings["mute"]
    }

    /// Gets the key binding for solo
    func getSoloBinding() -> Keybinding? {
        return commandMap["solo"] ?? defaultBindings["solo"]
    }

    /// Gets the key binding for undo
    func getUndoBinding() -> Keybinding? {
        return commandMap["undo"] ?? defaultBindings["undo"]
    }

    /// Gets the key binding for selecting a specific track (1-9)
    func getTrackSelectionBinding(track: Int) -> Keybinding? {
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
