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
    
    /// Performs startup validation of all required keybindings
    /// Call this once at app startup to warn about any missing bindings
    func validateStartupBindings(appState: AppState) {
        keybindingManager.validateAllRequiredBindings(appState: appState)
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
    private func sendHIDKey(_ keyCode: CGKeyCode, modifiers: CGEventFlags = [], validationPassed: Bool = true) {
        print("[HID] Attempting HID send but validation = \(validationPassed)")
        
        if !validationPassed {
            print("[HID] BLOCKED: Validation failed, not sending HID key")
            return
        }
        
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
        print("[selectTrackRelative] Entering selectTrackRelative for track \(targetTrack)")
        
        guard targetTrack >= 1 else {
            appState.setError("Invalid track number: \(targetTrack). Track must be 1 or higher.")
            return false
        }
        
        // Validate required bindings before proceeding
        print("[selectTrackRelative] Validating prevTrack binding...")
        let prevTrackValid = keybindingManager.validateRequiredBinding(.prevTrack, appState: appState)
        print("[selectTrackRelative] prevTrack validation result: \(prevTrackValid)")
        
        guard prevTrackValid else {
            print("[selectTrackRelative] BLOCKED: prevTrack validation failed, returning false immediately")
            return false
        }
        
        print("[selectTrackRelative] Validating nextTrack binding...")
        let nextTrackValid = keybindingManager.validateRequiredBinding(.nextTrack, appState: appState)
        print("[selectTrackRelative] nextTrack validation result: \(nextTrackValid)")
        
        guard nextTrackValid else {
            print("[selectTrackRelative] BLOCKED: nextTrack validation failed, returning false immediately")
            return false
        }
        
        // Get Previous/Next Track bindings (user-defined only, no defaults)
        guard let previousBinding = keybindingManager.getPreviousTrackBinding() else {
            // Validation should have caught this, but double-check
            return false
        }
        
        guard let nextBinding = keybindingManager.getNextTrackBinding() else {
            // Validation should have caught this, but double-check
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
            
            sendHIDKey(previousBinding.keyCode, modifiers: previousBinding.modifiers, validationPassed: true)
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
                
                sendHIDKey(nextBinding.keyCode, modifiers: nextBinding.modifiers, validationPassed: true)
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
        print("[executeMute] Entering executeMute for track \(track)")
        
        // Step 0 — Validate ALL bindings required for this action BEFORE any activation
        print("[executeMute] Step 0: Validating all required bindings (prevTrack, nextTrack, mute)...")
        
        guard keybindingManager.validateRequiredBinding(.prevTrack, appState: appState) else {
            print("[executeMute] BLOCKED: prevTrack validation failed, stopping execution")
            return
        }
        
        guard keybindingManager.validateRequiredBinding(.nextTrack, appState: appState) else {
            print("[executeMute] BLOCKED: nextTrack validation failed, stopping execution")
            return
        }
        
        guard keybindingManager.validateRequiredBinding(.mute, appState: appState) else {
            print("[executeMute] BLOCKED: mute validation failed, stopping execution")
            return
        }
        
        print("[executeMute] All validations passed, proceeding with execution")
        
        // Step 1 — Focus Logic (only after validation passes)
        print("[executeMute] Step 1: Focusing Logic Pro...")
        focusLogic()
        
        // Step 2 — Pre-flight modifier flush
        print("[executeMute] Step 2: Pre-flight modifier flush...")
        guard preFlightModifierFlush() else {
            appState.setError("Logic Pro is not focused. Please ensure Logic Pro is the frontmost application.")
            return
        }
        
        // Step 3 — Navigate to track using relative navigation
        print("[executeMute] Step 3: Navigating to track \(track)...")
        guard selectTrackRelative(track, appState: appState) else {
            print("[executeMute] BLOCKED: selectTrackRelative failed")
            return
        }
        
        // Step 4 — Validate mute binding again (safety check)
        print("[executeMute] Step 4: Safety validation of mute binding...")
        guard keybindingManager.validateRequiredBinding(.mute, appState: appState) else {
            print("[executeMute] BLOCKED: mute validation failed in safety check")
            return
        }

        // Get mute binding
        guard let muteBinding = keybindingManager.getMuteBinding() else {
            // Validation should have caught this, but double-check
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
        
        print("[executeMute] Step 5: Sending mute HID key...")
        sendHIDKey(muteBinding.keyCode, modifiers: muteBinding.modifiers, validationPassed: true)
        
        // Post-mute modifier flush
        releaseAllModifiers()
        
        print("Mute command executed successfully for track \(track)")
    }

    /// Executes solo command for a track using relative navigation
    private func executeSolo(track: Int, appState: AppState) {
        print("[executeSolo] Entering executeSolo for track \(track)")
        
        // Step 0 — Validate ALL bindings required for this action BEFORE any activation
        print("[executeSolo] Step 0: Validating all required bindings (prevTrack, nextTrack, solo)...")
        
        guard keybindingManager.validateRequiredBinding(.prevTrack, appState: appState) else {
            print("[executeSolo] BLOCKED: prevTrack validation failed, stopping execution")
            return
        }
        
        guard keybindingManager.validateRequiredBinding(.nextTrack, appState: appState) else {
            print("[executeSolo] BLOCKED: nextTrack validation failed, stopping execution")
            return
        }
        
        guard keybindingManager.validateRequiredBinding(.solo, appState: appState) else {
            print("[executeSolo] BLOCKED: solo validation failed, stopping execution")
            return
        }
        
        print("[executeSolo] All validations passed, proceeding with execution")
        
        // Step 1 — Focus Logic (only after validation passes)
        print("[executeSolo] Step 1: Focusing Logic Pro...")
        focusLogic()
        
        // Step 2 — Pre-flight modifier flush
        print("[executeSolo] Step 2: Pre-flight modifier flush...")
        guard preFlightModifierFlush() else {
            appState.setError("Logic Pro is not focused. Please ensure Logic Pro is the frontmost application.")
            return
        }
        
        // Step 3 — Navigate to track using relative navigation
        print("[executeSolo] Step 3: Navigating to track \(track)...")
        guard selectTrackRelative(track, appState: appState) else {
            print("[executeSolo] BLOCKED: selectTrackRelative failed")
            return
        }
        
        // Step 4 — Validate solo binding again (safety check)
        print("[executeSolo] Step 4: Safety validation of solo binding...")
        guard keybindingManager.validateRequiredBinding(.solo, appState: appState) else {
            print("[executeSolo] BLOCKED: solo validation failed in safety check")
            return
        }

        // Get solo binding
        guard let soloBinding = keybindingManager.getSoloBinding() else {
            // Validation should have caught this, but double-check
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
        
        print("[executeSolo] Step 5: Sending solo HID key...")
        sendHIDKey(soloBinding.keyCode, modifiers: soloBinding.modifiers, validationPassed: true)
        
        // Post-solo modifier flush
        releaseAllModifiers()
        
        print("Solo command executed successfully for track \(track)")
    }

    // MARK: - Action Execution

    func execute(_ action: LogicAction, appState: AppState) {
        print("[execute] Entering execute() for action: \(action)")
        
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
        
        // Validate required bindings BEFORE switch statement and BEFORE any activation
        print("[execute] Pre-switch validation: Checking required bindings for action...")
        
        switch action {
        case .play, .stop:
            // Play and Stop use the same binding (Logic Pro toggles)
            print("[execute] Action: play/stop")
            
            // Validate required play binding BEFORE activation
            guard keybindingManager.validateRequiredBinding(.play, appState: appState) else {
                print("[execute] BLOCKED: play binding validation failed")
                return
            }
            
            print("[execute] Validation passed, focusing Logic Pro...")
            focusLogic()
            
            guard let binding = keybindingManager.getPlayBinding() else {
                print("[execute] ERROR: getPlayBinding returned nil after validation passed")
                return
            }
            if keybindingManager.isBindingMissing(for: "play") {
                print("Using default keybind for: play/stop")
            }
            print("Sending play/stop key: keyCode=\(binding.keyCode), modifiers=\(binding.modifiers.rawValue)")
            sendHIDKey(binding.keyCode, modifiers: binding.modifiers, validationPassed: true)

        case .record:
            print("[execute] Action: record")
            
            // Validate required record binding BEFORE activation
            guard keybindingManager.validateRequiredBinding(.record, appState: appState) else {
                print("[execute] BLOCKED: record binding validation failed")
                return
            }
            
            print("[execute] Validation passed, focusing Logic Pro...")
            focusLogic()
            
            guard let binding = keybindingManager.getRecordBinding() else {
                print("[execute] ERROR: getRecordBinding returned nil after validation passed")
                return
            }
            if keybindingManager.isBindingMissing(for: "record") {
                print("Using default keybind for: record")
            }
            sendHIDKey(binding.keyCode, modifiers: binding.modifiers, validationPassed: true)

        case .mute(let track), .unmute(let track):
            // Mute and Unmute use the same binding (Logic Pro toggles)
            executeMute(track: track, appState: appState)

        case .solo(let track), .unsolo(let track):
            // Solo and Unsolo use the same binding (Logic Pro toggles)
            executeSolo(track: track, appState: appState)

        case .setVolume(let track, _):
            print("[execute] Action: setVolume")
            
            // Validate required bindings BEFORE activation
            guard keybindingManager.validateRequiredBinding(.prevTrack, appState: appState) else {
                print("[execute] BLOCKED: prevTrack binding validation failed")
                return
            }
            
            guard keybindingManager.validateRequiredBinding(.nextTrack, appState: appState) else {
                print("[execute] BLOCKED: nextTrack binding validation failed")
                return
            }
            
            print("[execute] Validation passed, focusing Logic Pro...")
            focusLogic()
            guard selectTrackRelative(track, appState: appState) else { return }
            appState.setError("Volume control not yet implemented via keyboard shortcuts")
            return

        case .undo:
            print("[execute] Action: undo")
            
            // Validate required undo binding BEFORE activation
            guard keybindingManager.validateRequiredBinding(.undo, appState: appState) else {
                print("[execute] BLOCKED: undo binding validation failed")
                return
            }
            
            print("[execute] Validation passed, focusing Logic Pro...")
            focusLogic()
            
            guard let binding = keybindingManager.getUndoBinding() else {
                print("[execute] ERROR: getUndoBinding returned nil after validation passed")
                return
            }
            if keybindingManager.isBindingMissing(for: "undo") {
                print("Using default keybind for: undo")
            }
            sendHIDKey(binding.keyCode, modifiers: binding.modifiers, validationPassed: true)
            
        case .applyReverb(let parameters):
            print("[execute] Action: applyReverb")
            // NYI: Not yet implemented
            appState.setError("Reverb application is not yet implemented. Showing instructions instead.")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            return
            
        case .applyEQ(let parameters):
            print("[execute] Action: applyEQ")
            // NYI: Not yet implemented
            appState.setError("EQ application is not yet implemented. Showing instructions instead.")
            return
            
        case .applyCompression(let parameters):
            print("[execute] Action: applyCompression")
            // NYI: Not yet implemented
            appState.setError("Compression application is not yet implemented. Showing instructions instead.")
            return
            
        case .enhanceTransients(let parameters):
            print("[execute] Action: enhanceTransients")
            // NYI: Not yet implemented
            appState.setError("Transient enhancement is not yet implemented. Showing instructions instead.")
            return
            
        case .quantize(let parameters), .quantizeRegion(let parameters):
            print("[execute] Action: quantize")
            // NYI: Not yet implemented
            appState.setError("Quantization is not yet implemented. Showing instructions instead.")
            return
            
        case .adjustVolume(let parameters):
            print("[execute] Action: adjustVolume")
            // NYI: Not yet implemented (different from setVolume which uses track numbers)
            appState.setError("Volume adjustment is not yet implemented. Showing instructions instead.")
            return
            
        case .applyLowpassFilter(let parameters):
            print("[execute] Action: applyLowpassFilter")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Low-pass filter is not yet automated. Showing instructions only.")
            return
            
        case .applyHighpassFilter(let parameters):
            print("[execute] Action: applyHighpassFilter")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("High-pass filter is not yet automated. Showing instructions only.")
            return
            
        case .adjustPan(let parameters):
            print("[execute] Action: adjustPan")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Pan adjustment is not yet automated. Showing instructions only.")
            return
            
        case .adjustStereoWidth(let parameters):
            print("[execute] Action: adjustStereoWidth")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Stereo width adjustment is not yet automated. Showing instructions only.")
            return
            
        case .applyDelay(let parameters):
            print("[execute] Action: applyDelay")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Delay application is not yet automated. Showing instructions only.")
            return
            
        case .applySaturation(let parameters):
            print("[execute] Action: applySaturation")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Saturation is not yet automated. Showing instructions only.")
            return
            
        case .applyChorus(let parameters):
            print("[execute] Action: applyChorus")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Chorus application is not yet automated. Showing instructions only.")
            return
            
        case .applyModulation(let parameters):
            print("[execute] Action: applyModulation")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Modulation is not yet automated. Showing instructions only.")
            return
            
        case .applyWidening(let parameters):
            print("[execute] Action: applyWidening")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Stereo widening is not yet automated. Showing instructions only.")
            return
            
        case .noiseReduction(let parameters):
            print("[execute] Action: noiseReduction")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Noise reduction is not yet automated. Showing instructions only.")
            return
            
        case .timeStretch(let parameters):
            print("[execute] Action: timeStretch")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Time stretching is not yet automated. Showing instructions only.")
            return
            
        case .automateEffect(let parameters):
            print("[execute] Action: automateEffect")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Effect automation is not yet automated. Showing instructions only.")
            return
            
        case .multiEffect(let parameters):
            print("[execute] Action: multiEffect")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Multi-effect processing is not yet automated. Showing instructions only.")
            return
            
        case .selectNextTrack:
            print("[execute] Action: selectNextTrack")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Track navigation is not yet automated. Showing instructions only.")
            return
            
        case .selectPreviousTrack:
            print("[execute] Action: selectPreviousTrack")
            if let instructions = appState.currentInstructions {
                // Instructions already set by UnifiedIntentEngine
            }
            appState.setError("Track navigation is not yet automated. Showing instructions only.")
            return
            
        case .clarify:
            print("[execute] Action: clarify")
            // Clarification is handled in AppState, should not reach here
            appState.setStatus(.idle)
            return
            
        case .manualOnly:
            print("[execute] Action: manualOnly")
            // NEVER send HID events
            // NEVER attempt execution
            // Instructions already set by UnifiedIntentEngine
            appState.setStatus(.idle)
            return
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
