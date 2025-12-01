//
//  LogicController.swift
//  LogicVoiceControl
//
//  Executes commands to control Logic Pro via HID-level CGEvent keyboard injection
//
//  ADAPTIVE BEHAVIOR:
//  - Dynamically reads user's Logic Pro key bindings from preferences
//  - Adapts to custom keyboard shortcuts automatically
//  - Falls back to Logic Pro defaults if preferences unavailable
//
//  Reference: Logic Pro Global Commands
//  https://support.apple.com/guide/logicpro/global-commands-lgcp02bf31b6/mac
//

import Foundation
import Combine
import AppKit
import CoreGraphics
import ApplicationServices

class LogicController {
    static let shared = LogicController()

    private var lastSuccessfulAction: LogicAction? = nil
    private let keybindingManager = LogicKeybindingManager.shared

    private init() {
        // Load user's Logic Pro key bindings
        keybindingManager.loadKeybindings()
    }

    // MARK: - Core HID Event Functions

    /// Explicitly releases all modifier keys (Command, Shift, Option, Control)
    /// This prevents modifiers from "sticking" and affecting subsequent key presses
    private func releaseAllModifiers() {
        let src = CGEventSource(stateID: .hidSystemState)
        
        // Release Command key (keyCode 55)
        if let cmdUp = CGEvent(keyboardEventSource: src, virtualKey: 55, keyDown: false) {
            cmdUp.post(tap: .cghidEventTap)
        }
        
        // Release Shift key (keyCode 56 for left, 60 for right - release both)
        if let shiftUp = CGEvent(keyboardEventSource: src, virtualKey: 56, keyDown: false) {
            shiftUp.post(tap: .cghidEventTap)
        }
        if let shiftUp = CGEvent(keyboardEventSource: src, virtualKey: 60, keyDown: false) {
            shiftUp.post(tap: .cghidEventTap)
        }
        
        // Release Option key (keyCode 58 for left, 61 for right - release both)
        if let optionUp = CGEvent(keyboardEventSource: src, virtualKey: 58, keyDown: false) {
            optionUp.post(tap: .cghidEventTap)
        }
        if let optionUp = CGEvent(keyboardEventSource: src, virtualKey: 61, keyDown: false) {
            optionUp.post(tap: .cghidEventTap)
        }
        
        // Release Control key (keyCode 59 for left, 62 for right - release both)
        if let ctrlUp = CGEvent(keyboardEventSource: src, virtualKey: 59, keyDown: false) {
            ctrlUp.post(tap: .cghidEventTap)
        }
        if let ctrlUp = CGEvent(keyboardEventSource: src, virtualKey: 62, keyDown: false) {
            ctrlUp.post(tap: .cghidEventTap)
        }
        
        print("Released all modifier keys")
    }

    /// Sends a HID-level keyboard event with optional modifiers
    private func sendHIDKey(_ keyCode: CGKeyCode, modifiers: CGEventFlags = []) {
        let src = CGEventSource(stateID: .hidSystemState)

        guard let keyDown = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: false) else {
            print("ERROR: Failed to create keyboard event for keyCode:", keyCode)
            return
        }

        // Apply modifiers if provided
        if !modifiers.isEmpty {
            keyDown.flags = modifiers
            keyUp.flags = modifiers
        }

        print("Sending HID key:", keyCode, "modifiers:", modifiers.rawValue)
        
        // Post key down event
        keyDown.post(tap: .cghidEventTap)
        usleep(30_000) // 30ms delay
        
        // Post key up event
        keyUp.post(tap: .cghidEventTap)
        
        // If modifiers were used, explicitly release them to prevent "sticking"
        if !modifiers.isEmpty {
            releaseAllModifiers()
        }
        
        print("HID key event sent successfully (keyCode: \(keyCode))")
    }

    /// Logic Pro activation manager - ensures Logic Pro is active before sending commands
    private func focusLogic() {
        guard let logic = NSWorkspace.shared.runningApplications.first(where: {
            $0.bundleIdentifier == "com.apple.logic10"
        }) else {
            print("ERROR: Logic Pro not found in running applications")
            return
        }

        print("Activating Logic Pro (PID: \(logic.processIdentifier))")
        logic.activate(options: [.activateIgnoringOtherApps])
        
        // Wait for activation to complete
        usleep(300_000) // 300ms warm-up required for Logic to accept HID events
        
        // Verify Logic Pro is frontmost
        let frontmostApp = NSWorkspace.shared.frontmostApplication
        if let frontmost = frontmostApp, frontmost.bundleIdentifier == "com.apple.logic10" {
            print("SUCCESS: Logic Pro is now frontmost application")
        } else {
            print("WARNING: Logic Pro may not be frontmost. Frontmost app:", frontmostApp?.bundleIdentifier ?? "unknown")
        }
    }

    /// Selects a track using key bindings
    private func selectTrack(_ n: Int, appState: AppState) -> Bool {
        guard let trackBinding = keybindingManager.getTrackSelectionBinding(track: n) else {
            let commandName = keybindingManager.getCommandName(for: "selectTrack\(n)")
            appState.setError("Your \(commandName) shortcut is not mapped in Logic Pro. Voice control requires this command to have a keybinding.")
            return false
        }

        if keybindingManager.isBindingMissing(for: "selectTrack\(n)") {
            print("Using default keybind for: selectTrack\(n)")
        }

        let modString = modifiersToString(trackBinding.modifiers)
        let modPrefix = modString.isEmpty ? "" : "\(modString)+"
        print("Track selection: \(n) - Using keybinding: \(modPrefix)keyCode[\(trackBinding.keyCode)]")
        
        // Hard-reset modifiers before track selection
        releaseAllModifiers()
        
        sendHIDKey(trackBinding.keyCode, modifiers: trackBinding.modifiers)
        
        // Hard-reset modifiers after track selection
        releaseAllModifiers()
        
        // Wait 300ms for Logic to process track selection, then additional 80ms after modifier release
        usleep(300_000) // 300ms delay for Logic to update selected track
        usleep(80_000)  // 80ms delay after modifier release
        
        return true
    }
    
    /// Converts modifier flags to readable string for logging
    private func modifiersToString(_ modifiers: CGEventFlags) -> String {
        var parts: [String] = []
        if modifiers.contains(.maskCommand) { parts.append("Cmd") }
        if modifiers.contains(.maskShift) { parts.append("Shift") }
        if modifiers.contains(.maskAlternate) { parts.append("Option") }
        if modifiers.contains(.maskControl) { parts.append("Ctrl") }
        return parts.joined(separator: "+")
    }

    /// Executes mute command for a track
    private func executeMute(track: Int, appState: AppState) {
        focusLogic()
        
        // Hard-reset modifiers before starting
        releaseAllModifiers()
        
        guard selectTrack(track, appState: appState) else { return }

        guard let muteBinding = keybindingManager.getMuteBinding() else {
            let commandName = keybindingManager.getCommandName(for: "mute")
            appState.setError("Your \(commandName) shortcut is not mapped in Logic Pro. Voice control requires this command to have a keybinding.")
            return
        }

        if keybindingManager.isBindingMissing(for: "mute") {
            print("Using default keybind for: mute")
        }
        
        // Log the actual keybindings being used
        let muteModString = modifiersToString(muteBinding.modifiers)
        let muteModPrefix = muteModString.isEmpty ? "" : "\(muteModString)+"
        print("Mute keybinding: \(muteModPrefix)keyCode[\(muteBinding.keyCode)]")
        print("Modifiers active before mute key: checking...")
        
        // Hard-reset modifiers before sending mute key
        releaseAllModifiers()
        usleep(50_000) // 50ms delay after modifier release before mute key
        
        sendHIDKey(muteBinding.keyCode, modifiers: muteBinding.modifiers)
        
        // Hard-reset modifiers after mute key
        releaseAllModifiers()
    }

    /// Executes solo command for a track
    private func executeSolo(track: Int, appState: AppState) {
        focusLogic()
        
        // Hard-reset modifiers before starting
        releaseAllModifiers()
        
        guard selectTrack(track, appState: appState) else { return }

        guard let soloBinding = keybindingManager.getSoloBinding() else {
            let commandName = keybindingManager.getCommandName(for: "solo")
            appState.setError("Your \(commandName) shortcut is not mapped in Logic Pro. Voice control requires this command to have a keybinding.")
            return
        }

        if keybindingManager.isBindingMissing(for: "solo") {
            print("Using default keybind for: solo")
        }
        
        // Log the actual keybindings being used
        let soloModString = modifiersToString(soloBinding.modifiers)
        let soloModPrefix = soloModString.isEmpty ? "" : "\(soloModString)+"
        print("Solo keybinding: \(soloModPrefix)keyCode[\(soloBinding.keyCode)]")
        
        // Hard-reset modifiers before sending solo key
        releaseAllModifiers()
        usleep(50_000) // 50ms delay after modifier release before solo key
        
        sendHIDKey(soloBinding.keyCode, modifiers: soloBinding.modifiers)
        
        // Hard-reset modifiers after solo key
        releaseAllModifiers()
    }

    // MARK: - Action Execution

    func execute(_ action: LogicAction, appState: AppState) {
        appState.setStatus(.executing)
        
        // Verify Logic Pro is running before executing
        guard checkLogicProRunning() else {
            appState.setError("Logic Pro is not running. Please open Logic Pro first.")
            return
        }
        
        // Verify permissions (warn but don't block)
        if !verifyPermissions() {
            print("WARNING: Permissions may be missing. Please check System Settings > Privacy & Security > Accessibility and Input Monitoring")
        }

        switch action {
        case .play, .stop:
            // Play and Stop use the same binding (Logic Pro toggles)
            print("Executing play/stop command")
            focusLogic()
            guard let binding = keybindingManager.getPlayBinding() else {
                let name = keybindingManager.getCommandName(for: "play")
                appState.setError("Your \(name) shortcut is not mapped in Logic Pro. Voice control requires this command to have a keybinding.")
                return
            }
            if keybindingManager.isBindingMissing(for: "play") {
                print("Using default keybind for: play/stop")
            }
            print("Sending play/stop key: keyCode=\(binding.keyCode), modifiers=\(binding.modifiers.rawValue)")
            sendHIDKey(binding.keyCode, modifiers: binding.modifiers)

        case .record:
            focusLogic()
            guard let binding = keybindingManager.getRecordBinding() else {
                let name = keybindingManager.getCommandName(for: "record")
                appState.setError("Your \(name) shortcut is not mapped in Logic Pro. Voice control requires this command to have a keybinding.")
                return
            }
            if keybindingManager.isBindingMissing(for: "record") {
                print("Using default keybind for: record")
            }
            sendHIDKey(binding.keyCode, modifiers: binding.modifiers)

        case .mute(let track), .unmute(let track):
            // Mute and Unmute use the same binding (Logic Pro toggles)
            executeMute(track: track, appState: appState)

        case .solo(let track), .unsolo(let track):
            // Solo and Unsolo use the same binding (Logic Pro toggles)
            executeSolo(track: track, appState: appState)

        case .setVolume(let track, _):
            // Volume control would require more complex UI scripting
            // For now, just select the track using user's configured key binding
            focusLogic()
            guard selectTrack(track, appState: appState) else { return }
            appState.setError("Volume control not yet implemented via keyboard shortcuts")
            return

        case .undo:
            focusLogic()
            guard let binding = keybindingManager.getUndoBinding() else {
                let name = keybindingManager.getCommandName(for: "undo")
                appState.setError("Your \(name) shortcut is not mapped in Logic Pro. Voice control requires this command to have a keybinding.")
                return
            }
            if keybindingManager.isBindingMissing(for: "undo") {
                print("Using default keybind for: undo")
            }
            sendHIDKey(binding.keyCode, modifiers: binding.modifiers)
        }

        // Mark action as successful
        lastSuccessfulAction = action
        appState.setLastAction(action)
        appState.setStatus(.idle)
    }

    func undo(appState: AppState) {
        guard lastSuccessfulAction != nil else {
            appState.setError("No action to undo")
            return
        }

        // Execute the undo command
        execute(.undo, appState: appState)

        // Clear the last action after undo
        lastSuccessfulAction = nil
        appState.clearLastAction()
    }

    func checkLogicProRunning() -> Bool {
        let apps = NSWorkspace.shared.runningApplications
        let isRunning = apps.contains { $0.bundleIdentifier == "com.apple.logic10" }
        print("Logic Pro running:", isRunning)
        return isRunning
    }
    
    /// Verifies that Accessibility and Input Monitoring permissions are likely granted
    /// Note: We can't directly check permissions, but we can verify CGEvent creation works
    func verifyPermissions() -> Bool {
        // Try to create a test event - if this fails, permissions are likely missing
        let src = CGEventSource(stateID: .hidSystemState)
        guard let testEvent = CGEvent(keyboardEventSource: src, virtualKey: 0, keyDown: true) else {
            print("WARNING: Cannot create CGEvent - Accessibility/Input Monitoring permissions may be missing")
            return false
        }
        return true
    }
}
