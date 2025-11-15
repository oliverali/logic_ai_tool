//
//  LogicController.swift
//  LogicVoiceControl
//
//  Executes commands to control Logic Pro via CGEvent keyboard injection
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

    // MARK: - Core CGEvent Functions

    /// Unified keystroke generator - sends a single key with optional modifiers
    private func sendKey(_ keyCode: CGKeyCode, modifiers: CGEventFlags = []) {
        let src = CGEventSource(stateID: .hidSystemState)

        guard let keyDown = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: false) else {
            print("Failed to create keyboard event")
            return
        }

        // Apply modifiers if provided
        if !modifiers.isEmpty {
            keyDown.flags = modifiers
            keyUp.flags = modifiers
        }

        keyDown.post(tap: .cgAnnotatedSessionEventTap)
        Thread.sleep(forTimeInterval: 0.05)
        keyUp.post(tap: .cgAnnotatedSessionEventTap)
    }

    /// Logic Pro activation manager - ensures Logic Pro is active before sending commands
    private func activateLogic() {
        if let app = NSWorkspace.shared.runningApplications.first(where: {
            $0.bundleIdentifier?.contains("com.apple.logic") == true ||
            $0.localizedName?.contains("Logic Pro") == true
        }) {
            app.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
            usleep(150_000) // 150ms delay for app activation
        }
    }

    // MARK: - Action Execution

    func execute(_ action: LogicAction, appState: AppState) {
        appState.setStatus(.executing)

        // Every action starts with activating Logic Pro
        activateLogic()

        switch action {
        case .play:
            // Use user's configured play key binding
            let binding = keybindingManager.playBinding
            sendKey(binding.keyCode, modifiers: binding.modifiers)

        case .stop:
            // Use user's configured play/stop key binding
            let binding = keybindingManager.playBinding
            sendKey(binding.keyCode, modifiers: binding.modifiers)

        case .record:
            // Use user's configured record key binding
            let binding = keybindingManager.recordBinding
            sendKey(binding.keyCode, modifiers: binding.modifiers)

        case .mute(let track):
            // Step 1: Select track using user's configured key binding
            guard let trackBinding = keybindingManager.getTrackSelectionBinding(track: track) else {
                appState.setError("Track selection not configured for track \(track)")
                return
            }
            sendKey(trackBinding.keyCode, modifiers: trackBinding.modifiers)
            usleep(300_000) // 300ms delay for track selection

            // Step 2: Toggle mute using user's configured key binding
            let muteBinding = keybindingManager.muteBinding
            sendKey(muteBinding.keyCode, modifiers: muteBinding.modifiers)

        case .unmute(let track):
            // Unmute is the same as mute (toggle)
            guard let trackBinding = keybindingManager.getTrackSelectionBinding(track: track) else {
                appState.setError("Track selection not configured for track \(track)")
                return
            }
            sendKey(trackBinding.keyCode, modifiers: trackBinding.modifiers)
            usleep(300_000)

            let muteBinding = keybindingManager.muteBinding
            sendKey(muteBinding.keyCode, modifiers: muteBinding.modifiers)

        case .solo(let track):
            // Step 1: Select track using user's configured key binding
            guard let trackBinding = keybindingManager.getTrackSelectionBinding(track: track) else {
                appState.setError("Track selection not configured for track \(track)")
                return
            }
            sendKey(trackBinding.keyCode, modifiers: trackBinding.modifiers)
            usleep(300_000)

            // Step 2: Toggle solo using user's configured key binding
            let soloBinding = keybindingManager.soloBinding
            sendKey(soloBinding.keyCode, modifiers: soloBinding.modifiers)

        case .unsolo(let track):
            // Unsolo is the same as solo (toggle)
            guard let trackBinding = keybindingManager.getTrackSelectionBinding(track: track) else {
                appState.setError("Track selection not configured for track \(track)")
                return
            }
            sendKey(trackBinding.keyCode, modifiers: trackBinding.modifiers)
            usleep(300_000)

            let soloBinding = keybindingManager.soloBinding
            sendKey(soloBinding.keyCode, modifiers: soloBinding.modifiers)

        case .setVolume(let track, _):
            // Volume control would require more complex UI scripting
            // For now, just select the track using user's configured key binding
            guard let trackBinding = keybindingManager.getTrackSelectionBinding(track: track) else {
                appState.setError("Track selection not configured for track \(track)")
                return
            }
            sendKey(trackBinding.keyCode, modifiers: trackBinding.modifiers)
            appState.setError("Volume control not yet implemented via keyboard shortcuts")
            return

        case .undo:
            // Use user's configured undo key binding
            let binding = keybindingManager.undoBinding
            sendKey(binding.keyCode, modifiers: binding.modifiers)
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
        // Check if Logic Pro is running using NSWorkspace
        let runningApps = NSWorkspace.shared.runningApplications
        return runningApps.contains(where: {
            $0.bundleIdentifier?.contains("com.apple.logic") == true ||
            $0.localizedName?.contains("Logic Pro") == true
        })
    }
}
