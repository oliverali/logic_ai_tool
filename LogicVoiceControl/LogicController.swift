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

        print("Track selection:", n)
        sendHIDKey(trackBinding.keyCode, modifiers: trackBinding.modifiers)
        usleep(200_000) // 200ms delay before applying mute/solo
        return true
    }

    /// Executes mute command for a track
    private func executeMute(track: Int, appState: AppState) {
        focusLogic()
        guard selectTrack(track, appState: appState) else { return }

        guard let muteBinding = keybindingManager.getMuteBinding() else {
            let commandName = keybindingManager.getCommandName(for: "mute")
            appState.setError("Your \(commandName) shortcut is not mapped in Logic Pro. Voice control requires this command to have a keybinding.")
            return
        }

        if keybindingManager.isBindingMissing(for: "mute") {
            print("Using default keybind for: mute")
        }

        sendHIDKey(muteBinding.keyCode, modifiers: muteBinding.modifiers)
    }

    /// Executes solo command for a track
    private func executeSolo(track: Int, appState: AppState) {
        focusLogic()
        guard selectTrack(track, appState: appState) else { return }

        guard let soloBinding = keybindingManager.getSoloBinding() else {
            let commandName = keybindingManager.getCommandName(for: "solo")
            appState.setError("Your \(commandName) shortcut is not mapped in Logic Pro. Voice control requires this command to have a keybinding.")
            return
        }

        if keybindingManager.isBindingMissing(for: "solo") {
            print("Using default keybind for: solo")
        }

        sendHIDKey(soloBinding.keyCode, modifiers: soloBinding.modifiers)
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
