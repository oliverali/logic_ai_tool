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

    /// Verifies that Logic Pro window is key (can receive HID events)
    private func verifyLogicProIsKey() -> Bool {
        guard let frontmost = NSWorkspace.shared.frontmostApplication,
              frontmost.bundleIdentifier == "com.apple.logic10" else {
            print("WARNING: Logic Pro is not frontmost application")
            return false
        }
        
        // Additional verification: Check if Logic Pro is in running applications
        let logicApps = NSWorkspace.shared.runningApplications.filter { $0.bundleIdentifier == "com.apple.logic10" }
        if logicApps.isEmpty {
            print("WARNING: Logic Pro not found in running applications")
            return false
        }
        
        print("SUCCESS: Logic Pro window is key and ready for HID events")
        return true
    }

    /// Sends a HID-level keyboard event with optional modifiers
    /// Enforces modifier safety and window verification before EVERY HID event
    private func sendHIDKey(_ keyCode: CGKeyCode, modifiers: CGEventFlags = []) {
        // CRITICAL: Verify window is key before EVERY HID event
        guard verifyLogicProIsKey() else {
            print("ERROR: Logic Pro window is not key, cannot send HID key")
            return
        }
        
        // Modifier safety sequence:
        // 1. Release all modifiers BEFORE sending key
        releaseAllModifiers()
        usleep(20_000) // 20-30ms delay after modifier release
        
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
        
        // 2. Release all modifiers AFTER sending key
        if !modifiers.isEmpty {
            releaseAllModifiers()
        }
        usleep(20_000) // 20-30ms delay after modifier release
        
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
        
        // Verify Logic Pro is frontmost and key
        if verifyLogicProIsKey() {
            print("SUCCESS: Logic Pro is now frontmost and key application")
        } else {
            print("WARNING: Logic Pro may not be key. Retrying activation...")
            // Retry activation once
            logic.activate(options: [.activateIgnoringOtherApps])
            usleep(150_000) // 100-150ms delay for retry
            if !verifyLogicProIsKey() {
                print("ERROR: Logic Pro window is not key after retry")
            }
        }
    }
    
    /// Pre-flight modifier flush with window verification
    /// Ensures clean HID state before starting any track-related action
    private func preFlightModifierFlush() -> Bool {
        releaseAllModifiers()
        usleep(80_000) // 50-80ms delay
        
        guard verifyLogicProIsKey() else {
            print("ERROR: Logic Pro window is not key after pre-flight flush")
            return false
        }
        
        return true
    }

    /// Selects a track using relative navigation (Previous/Next Track commands)
    /// Normalizes to Track 1, then navigates to target track
    private func selectTrackRelative(_ targetTrack: Int, appState: AppState) -> Bool {
        guard targetTrack >= 1 else {
            appState.setError("Invalid track number: \(targetTrack). Track must be 1 or higher.")
            return false
        }
        
        // Get Previous/Next Track bindings (user-defined only, no defaults)
        guard let previousBinding = keybindingManager.getPreviousTrackBinding() else {
            appState.setError("'Select Previous Track' command is not bound in Logic Pro. Please bind this command in Logic Pro > Key Commands. This command is required for track navigation.")
            return false
        }
        
        guard let nextBinding = keybindingManager.getNextTrackBinding() else {
            appState.setError("'Select Next Track' command is not bound in Logic Pro. Please bind this command in Logic Pro > Key Commands. This command is required for track navigation.")
            return false
        }
        
        print("Starting relative track navigation to track \(targetTrack)")
        
        // Pre-flight modifier flush
        guard preFlightModifierFlush() else {
            appState.setError("Logic Pro is not focused. Please ensure Logic Pro is the frontmost application.")
            return false
        }
        
        // Normalize to Track 1: Send "Select Previous Track" repeatedly (max 7-10 times)
        print("Normalizing to Track 1...")
        let maxNormalizationPresses = 10
        for i in 1...maxNormalizationPresses {
            // Verify window is key before each press
            guard verifyLogicProIsKey() else {
                print("ERROR: Logic Pro window lost focus during normalization")
                appState.setError("Logic Pro window lost focus during navigation. Please ensure Logic Pro remains the frontmost application.")
                return false
            }
            
            let prevModString = modifiersToString(previousBinding.modifiers)
            let prevModPrefix = prevModString.isEmpty ? "" : "\(prevModString)+"
            print("  Normalization press \(i)/\(maxNormalizationPresses): \(prevModPrefix)keyCode[\(previousBinding.keyCode)]")
            
            sendHIDKey(previousBinding.keyCode, modifiers: previousBinding.modifiers)
            usleep(80_000) // 80ms delay between each press (reliable under load)
        }
        print("Completed normalization to Track 1 (\(maxNormalizationPresses) presses)")
        
        // Move to requested track: Send "Select Next Track" (targetTrack - 1) times
        let nextPresses = targetTrack - 1
        if nextPresses > 0 {
            print("Navigating to track \(targetTrack) (\(nextPresses) 'Next Track' presses)...")
            for i in 1...nextPresses {
                // Verify window is key before each press
                guard verifyLogicProIsKey() else {
                    print("ERROR: Logic Pro window lost focus during navigation")
                    appState.setError("Logic Pro window lost focus during navigation. Please ensure Logic Pro remains the frontmost application.")
                    return false
                }
                
                let nextModString = modifiersToString(nextBinding.modifiers)
                let nextModPrefix = nextModString.isEmpty ? "" : "\(nextModString)+"
                print("  Navigation press \(i)/\(nextPresses): \(nextModPrefix)keyCode[\(nextBinding.keyCode)]")
                
                sendHIDKey(nextBinding.keyCode, modifiers: nextBinding.modifiers)
                usleep(80_000) // 80ms delay between each press (reliable under load)
            }
            print("Completed navigation to track \(targetTrack)")
        } else {
            print("Already at track 1 (target track)")
        }
        
        // Wait 300ms for Logic to update selection visually and internally
        usleep(300_000)
        
        // Add 150ms stabilization delay (Logic needs extra time to finalize selection during heavy sessions)
        usleep(150_000)
        
        // Post-flight modifier flush
        releaseAllModifiers()
        usleep(80_000) // 50-80ms delay
        
        print("Track navigation complete: Track \(targetTrack) selected")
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

    /// Executes mute command for a track using relative navigation
    private func executeMute(track: Int, appState: AppState) {
        focusLogic()
        
        // Pre-flight modifier flush
        guard preFlightModifierFlush() else {
            appState.setError("Logic Pro is not focused. Please ensure Logic Pro is the frontmost application.")
            return
        }
        
        // Navigate to track using relative navigation
        guard selectTrackRelative(track, appState: appState) else { return }

        // Get mute binding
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
        
        // Additional modifier flush after navigation (150ms stabilization already applied in selectTrackRelative)
        releaseAllModifiers()
        usleep(80_000) // 50-80ms delay after modifier release before mute key
        
        // Verify window is key before sending mute key
        guard verifyLogicProIsKey() else {
            print("ERROR: Logic Pro window is not key before mute")
            appState.setError("Logic Pro window is not active. Please ensure Logic Pro is the frontmost application.")
            return
        }
        
        sendHIDKey(muteBinding.keyCode, modifiers: muteBinding.modifiers)
        
        // Post-mute modifier flush
        releaseAllModifiers()
        
        print("Mute command executed successfully for track \(track)")
    }

    /// Executes solo command for a track using relative navigation
    private func executeSolo(track: Int, appState: AppState) {
        focusLogic()
        
        // Pre-flight modifier flush
        guard preFlightModifierFlush() else {
            appState.setError("Logic Pro is not focused. Please ensure Logic Pro is the frontmost application.")
            return
        }
        
        // Navigate to track using relative navigation
        guard selectTrackRelative(track, appState: appState) else { return }

        // Get solo binding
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
        
        // Additional modifier flush after navigation (150ms stabilization already applied in selectTrackRelative)
        releaseAllModifiers()
        usleep(80_000) // 50-80ms delay after modifier release before solo key
        
        // Verify window is key before sending solo key
        guard verifyLogicProIsKey() else {
            print("ERROR: Logic Pro window is not key before solo")
            appState.setError("Logic Pro window is not active. Please ensure Logic Pro is the frontmost application.")
            return
        }
        
        sendHIDKey(soloBinding.keyCode, modifiers: soloBinding.modifiers)
        
        // Post-solo modifier flush
        releaseAllModifiers()
        
        print("Solo command executed successfully for track \(track)")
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
            // For now, just select the track using relative navigation
            focusLogic()
            guard selectTrackRelative(track, appState: appState) else { return }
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
