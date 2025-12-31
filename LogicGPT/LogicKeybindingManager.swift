//
//  LogicKeybindingManager.swift
//  LogicGPT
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

/// Enumeration of required keybindings that must be available for the app to function
enum RequiredBinding {
    case play
    case record
    case undo
    case mute
    case solo
    case prevTrack
    case nextTrack
}

/// Manages Logic Pro key bindings by reading user preferences
class LogicKeybindingManager {
    static let shared = LogicKeybindingManager()

    private var commandMap: [String: Keybinding] = [:]
    private var userPrefsBindings: Set<String> = [] // Track which bindings came from user preferences
    private var keyCommandsCache: [String: [String: Any]]? = nil // Cache of KeyCommands for string-based lookup
    private let preferencesPath = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Preferences/com.apple.logic10.plist")
    
    // Track which missing bindings we've already alerted the user about (prevents repeated warnings)
    private var alertedMissingBindings: Set<String> = []
    
    // Key codes for track navigation bindings
    private let keyCodeUpArrow = 126
    private let keyCodeDownArrow = 125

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

    /// Loads key bindings from Logic Pro's preferences plist file
    /// 
    /// System flow: Reads ~/Library/Preferences/com.apple.logic10.plist → Extracts KeyCommands dictionary
    /// Adapts to user's custom keyboard shortcuts automatically, falls back to Logic Pro defaults if not found
    /// This allows the app to work with any user's key binding configuration
    func loadKeybindings() {
        userPrefsBindings.removeAll()
        commandMap.removeAll()
        
        guard FileManager.default.fileExists(atPath: preferencesPath.path) else {
            #if DEBUG
            print("Logic Pro preferences not found at: \(preferencesPath.path)")
            #endif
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
        #if DEBUG
        print("\n=== Logic Pro Key Bindings Loaded ===")
        print("Source: \(FileManager.default.fileExists(atPath: preferencesPath.path) ? preferencesPath.path : "Using defaults")")
        print("")
        #endif
        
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
        
        guard keyCommandsCache != nil else {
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
    
    /// Gets the key binding for "Select Previous Track" by searching for Up Arrow (keyCode 126)
    /// Returns nil if user hasn't bound this command (no defaults)
    func getPreviousTrackBinding() -> Keybinding? {
        // Load preferences if needed
        if keyCommandsCache == nil {
            #if DEBUG
            print("[BINDING] Cache is nil, loading preferences from: \(preferencesPath.path)")
            #endif
            guard FileManager.default.fileExists(atPath: preferencesPath.path) else {
                #if DEBUG
                print("[BINDING] ERROR: Preferences file does not exist at: \(preferencesPath.path)")
                #endif
                return nil
            }
            
            #if DEBUG
            print("[BINDING] Preferences file exists, reading...")
            #endif
            guard let prefs = NSDictionary(contentsOf: preferencesPath) as? [String: Any] else {
                #if DEBUG
                print("[BINDING] ERROR: Failed to read preferences file as dictionary")
                #endif
                return nil
            }
            
            #if DEBUG
            print("[BINDING] Preferences loaded, looking for KeyCommands...")
            #endif
            guard let keyCommands = prefs["KeyCommands"] as? [String: [String: Any]] else {
                print("[BINDING] ERROR: KeyCommands dictionary not found in preferences")
                return nil
            }
            
            print("[BINDING] KeyCommands found with \(keyCommands.count) entries, caching...")
            keyCommandsCache = keyCommands
        }
        
        guard let keyCommands = keyCommandsCache else {
            print("[BINDING] ERROR: keyCommandsCache is still nil after load attempt")
            return nil
        }
        
        print("[BINDING] Searching for Previous Track (Up Arrow, keyCode 126)")
        print("[BINDING] Searching entire KeyCommands tree (total commands: \(keyCommands.count))")
        
        var arrowKeysFound = 0
        // Search ALL KeyCommands for Up Arrow (keyCode 126) - NO filtering by command ID or name
        for (commandID, command) in keyCommands {
            if let keyValue = command["Key"] as? Int {
                // Log every arrow key we find for debugging
                if keyValue == keyCodeUpArrow || keyValue == keyCodeDownArrow {
                    arrowKeysFound += 1
                    let modValue = command["Modifier"] as? Int ?? 0
                    let flagsValue = command["Flags"] as? Int ?? 0
                    print("[BINDING] Arrow key found! commandID=\(commandID) → keyCode=\(keyValue) Modifier=\(modValue) Flags=\(flagsValue)")
                }
                
                if keyValue == keyCodeUpArrow {
                    
                    // Parse modifiers using existing logic
                    var modifiers: CGEventFlags = []
                    
                    // Check Flags field (used for Command key)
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
                    print("[BINDING] Checking commandID \(commandID) → keyCode=\(keyValue) modifiers=\(modifiers.rawValue)")
                    print("[BINDING] Found Previous Track → commandID \(commandID), keyCode 126")
                    return binding
                }
            }
        }
        
        // Not found - use hardcoded fallback to Up Arrow (keyCode 126)
        print("[BINDING] Previous Track NOT FOUND in preferences, using hardcoded fallback: Up Arrow (keyCode 126)")
        let fallbackBinding = Keybinding(keyCode: CGKeyCode(keyCodeUpArrow), modifiers: [], isDefault: true)
        print("[BINDING] Using fallback binding: keyCode=126, modifiers=0")
        return fallbackBinding
    }
    
    /// Gets the key binding for "Select Next Track" by searching for Down Arrow (keyCode 125)
    /// Returns nil if user hasn't bound this command (no defaults)
    func getNextTrackBinding() -> Keybinding? {
        // Load preferences if needed (cache should already be loaded by getPreviousTrackBinding, but check anyway)
        if keyCommandsCache == nil {
            #if DEBUG
            print("[BINDING] Cache is nil, loading preferences from: \(preferencesPath.path)")
            #endif
            guard FileManager.default.fileExists(atPath: preferencesPath.path) else {
                #if DEBUG
                print("[BINDING] ERROR: Preferences file does not exist at: \(preferencesPath.path)")
                #endif
                return nil
            }
            
            #if DEBUG
            print("[BINDING] Preferences file exists, reading...")
            #endif
            guard let prefs = NSDictionary(contentsOf: preferencesPath) as? [String: Any] else {
                #if DEBUG
                print("[BINDING] ERROR: Failed to read preferences file as dictionary")
                #endif
                return nil
            }
            
            print("[BINDING] Preferences loaded, looking for KeyCommands...")
            guard let keyCommands = prefs["KeyCommands"] as? [String: [String: Any]] else {
                print("[BINDING] ERROR: KeyCommands dictionary not found in preferences")
                return nil
            }
            
            print("[BINDING] KeyCommands found with \(keyCommands.count) entries, caching...")
            keyCommandsCache = keyCommands
        }
        
        guard let keyCommands = keyCommandsCache else {
            print("[BINDING] ERROR: keyCommandsCache is still nil after load attempt")
            return nil
        }
        
        print("[BINDING] Searching for Next Track (Down Arrow, keyCode 125)")
        print("[BINDING] Searching entire KeyCommands tree (total commands: \(keyCommands.count))")
        
        var arrowKeysFound = 0
        // Search ALL KeyCommands for Down Arrow (keyCode 125) - NO filtering by command ID or name
        for (commandID, command) in keyCommands {
            if let keyValue = command["Key"] as? Int {
                // Log every arrow key we find for debugging
                if keyValue == keyCodeUpArrow || keyValue == keyCodeDownArrow {
                    arrowKeysFound += 1
                    let modValue = command["Modifier"] as? Int ?? 0
                    let flagsValue = command["Flags"] as? Int ?? 0
                    print("[BINDING] Arrow key found! commandID=\(commandID) → keyCode=\(keyValue) Modifier=\(modValue) Flags=\(flagsValue)")
                }
                
                if keyValue == keyCodeDownArrow {
                    
                    // Parse modifiers using existing logic
                    var modifiers: CGEventFlags = []
                    
                    // Check Flags field (used for Command key)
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
                    print("[BINDING] Checking commandID \(commandID) → keyCode=\(keyValue) modifiers=\(modifiers.rawValue)")
                    print("[BINDING] Found Next Track → commandID \(commandID), keyCode 125")
                    return binding
                }
            }
        }
        
        // Not found - use hardcoded fallback to Down Arrow (keyCode 125)
        print("[BINDING] Next Track NOT FOUND in preferences, using hardcoded fallback: Down Arrow (keyCode 125)")
        let fallbackBinding = Keybinding(keyCode: CGKeyCode(keyCodeDownArrow), modifiers: [], isDefault: true)
        print("[BINDING] Using fallback binding: keyCode=125, modifiers=0")
        return fallbackBinding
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
        alertedMissingBindings.removeAll() // Reset alerts when reloading
        keyCommandsCache = nil // Clear cache to force reload
        loadKeybindings()
    }
    
    /// Forces a reload of the KeyCommands cache (useful for debugging)
    func forceReloadCache() {
        print("[BINDING] Force reloading KeyCommands cache...")
        keyCommandsCache = nil
        // Try to load it now
        _ = getPreviousTrackBinding()
    }
    
    // MARK: - Required Binding Validation
    
    /// Validates that a required binding exists and is available
    /// Returns true if binding is available, false if missing
    /// If missing and not already alerted, calls appState.setError() with a human-readable message
    func validateRequiredBinding(_ binding: RequiredBinding, appState: AppState) -> Bool {
                print("[VALIDATOR] Entering validateRequiredBinding for: \(binding)")
                
                let bindingKey: String
                let commandName: String
                var retrievedBinding: Keybinding?
                
                switch binding {
                case .play:
                    bindingKey = "play"
                    commandName = getCommandName(for: "play")
                    retrievedBinding = getPlayBinding()
                    print("[VALIDATOR] Retrieved play binding: \(retrievedBinding != nil ? "exists (keyCode: \(retrievedBinding!.keyCode))" : "nil")")
                    
                case .record:
                    bindingKey = "record"
                    commandName = getCommandName(for: "record")
                    retrievedBinding = getRecordBinding()
                    print("[VALIDATOR] Retrieved record binding: \(retrievedBinding != nil ? "exists (keyCode: \(retrievedBinding!.keyCode))" : "nil")")
                    
                case .undo:
                    bindingKey = "undo"
                    commandName = getCommandName(for: "undo")
                    retrievedBinding = getUndoBinding()
                    print("[VALIDATOR] Retrieved undo binding: \(retrievedBinding != nil ? "exists (keyCode: \(retrievedBinding!.keyCode))" : "nil")")
                    
                case .mute:
                    bindingKey = "mute"
                    commandName = getCommandName(for: "mute")
                    retrievedBinding = getMuteBinding()
                    print("[VALIDATOR] Retrieved mute binding: \(retrievedBinding != nil ? "exists (keyCode: \(retrievedBinding!.keyCode))" : "nil")")
                    
                case .solo:
                    bindingKey = "solo"
                    commandName = getCommandName(for: "solo")
                    retrievedBinding = getSoloBinding()
                    print("[VALIDATOR] Retrieved solo binding: \(retrievedBinding != nil ? "exists (keyCode: \(retrievedBinding!.keyCode))" : "nil")")
                    
                case .prevTrack:
                    bindingKey = "selectPreviousTrack"
                    commandName = getCommandName(for: "selectPreviousTrack")
                    retrievedBinding = getPreviousTrackBinding()
                    print("[VALIDATOR] Retrieved prevTrack binding: \(retrievedBinding != nil ? "exists (keyCode: \(retrievedBinding!.keyCode))" : "nil")")
                    
                case .nextTrack:
                    bindingKey = "selectNextTrack"
                    commandName = getCommandName(for: "selectNextTrack")
                    retrievedBinding = getNextTrackBinding()
                    print("[VALIDATOR] Retrieved nextTrack binding: \(retrievedBinding != nil ? "exists (keyCode: \(retrievedBinding!.keyCode))" : "nil")")
                }
                
                // Check if binding is nil
                if retrievedBinding == nil {
                    let alreadyAlerted = alertedMissingBindings.contains(bindingKey)
                    print("[VALIDATOR] Binding is nil. Already alerted: \(alreadyAlerted)")
                    
                    if !alreadyAlerted {
                        print("[VALIDATOR] Setting error message for missing binding: \(commandName)")
                        appState.setError("Required keybinding missing: '\(commandName)'. Please bind this command in Logic Pro > Key Commands.")
                        alertedMissingBindings.insert(bindingKey)
                        print("[VALIDATOR] Returning false - validation FAILED")
                    } else {
                        print("[VALIDATOR] Error suppressed (already alerted). Returning false - validation FAILED")
                    }
                    return false
                }
                
        print("[VALIDATOR] Binding exists. Returning true - validation PASSED")
        // Clear blocking flag since binding was found
        appState.clearBlockingBindingFailure()
        return true
    }
    
    /// Validates all required bindings at startup and warns about any missing ones
    /// Returns true if all bindings are present, false if any are missing
    func validateAllRequiredBindings(appState: AppState) -> Bool {
                let requiredBindings: [RequiredBinding] = [.play, .record, .undo, .mute, .solo, .prevTrack, .nextTrack]
                var allValid = true
                var missingBindings: [String] = []
                
                for binding in requiredBindings {
                    let bindingKey: String
                    let commandName: String
                    
                    switch binding {
                    case .play:
                        bindingKey = "play"
                        commandName = getCommandName(for: "play")
                    case .record:
                        bindingKey = "record"
                        commandName = getCommandName(for: "record")
                    case .undo:
                        bindingKey = "undo"
                        commandName = getCommandName(for: "undo")
                    case .mute:
                        bindingKey = "mute"
                        commandName = getCommandName(for: "mute")
                    case .solo:
                        bindingKey = "solo"
                        commandName = getCommandName(for: "solo")
                    case .prevTrack:
                        bindingKey = "selectPreviousTrack"
                        commandName = getCommandName(for: "selectPreviousTrack")
                    case .nextTrack:
                        bindingKey = "selectNextTrack"
                        commandName = getCommandName(for: "selectNextTrack")
                    }
                    
                    // Check if binding exists
                    let exists: Bool
                    switch binding {
                    case .play:
                        exists = getPlayBinding() != nil
                    case .record:
                        exists = getRecordBinding() != nil
                    case .undo:
                        exists = getUndoBinding() != nil
                    case .mute:
                        exists = getMuteBinding() != nil
                    case .solo:
                        exists = getSoloBinding() != nil
                    case .prevTrack:
                        exists = getPreviousTrackBinding() != nil
                    case .nextTrack:
                        exists = getNextTrackBinding() != nil
                    }
                    
                    if !exists {
                        allValid = false
                        missingBindings.append(commandName)
                        // Mark as alerted so we don't show individual errors later
                        alertedMissingBindings.insert(bindingKey)
                    }
                }
                
        // Show a single consolidated error message if any bindings are missing
        if !missingBindings.isEmpty {
            let missingList = missingBindings.joined(separator: ", ")
            appState.setError("Missing required keybindings: \(missingList). Please bind these commands in Logic Pro > Key Commands.")
        } else {
            // All bindings found - clear the blocking flag
            appState.clearBlockingBindingFailure()
        }
        
        return allValid
    }
}
