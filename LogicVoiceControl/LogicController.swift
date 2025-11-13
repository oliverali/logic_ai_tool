//
//  LogicController.swift
//  LogicVoiceControl
//
//  Executes AppleScript commands to control Logic Pro
//

import Foundation
import Combine
import AppKit
import CoreGraphics
import ApplicationServices

class LogicController {
    static let shared = LogicController()
    
    private var lastSuccessfulAction: LogicAction? = nil
    
    private init() {}
    
    // Helper function to send keystrokes using CGEvent (alternative to AppleScript)
    private func sendKeystroke(_ key: String, modifiers: CGEventFlags = [], delay: TimeInterval = 0.1) {
        let keyCode: CGKeyCode
        switch key.lowercased() {
        case "1": keyCode = 18
        case "2": keyCode = 19
        case "3": keyCode = 20
        case "4": keyCode = 21
        case "5": keyCode = 23
        case "6": keyCode = 22
        case "7": keyCode = 26
        case "8": keyCode = 28
        case "9": keyCode = 25
        case "0": keyCode = 29
        case "m": keyCode = 46
        case "s": keyCode = 1
        default: keyCode = 0
        }
        
        // Create key down event
        let keyDownEvent = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true)
        keyDownEvent?.flags = modifiers
        keyDownEvent?.post(tap: .cghidEventTap)
        
        Thread.sleep(forTimeInterval: delay)
        
        // Create key up event
        let keyUpEvent = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: false)
        keyUpEvent?.flags = modifiers
        keyUpEvent?.post(tap: .cghidEventTap)
    }
    
    // Execute track commands using Accessibility API to click buttons directly
    private func executeTrackCommand(_ action: LogicAction, appState: AppState) {
        // Step 1: Properly activate Logic Pro with all windows
        let runningApps = NSWorkspace.shared.runningApplications
        if let logicPro = runningApps.first(where: { 
            $0.bundleIdentifier?.contains("com.apple.logic") == true || 
            $0.localizedName == "Logic Pro" 
        }) {
            logicPro.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
        } else {
            appState.setError("Logic Pro is not running")
            return
        }
        
        Thread.sleep(forTimeInterval: 1.0)
        
        // Get Logic Pro process
        guard let logicPro = runningApps.first(where: { $0.bundleIdentifier?.contains("com.apple.logic") == true || $0.localizedName == "Logic Pro" }) else {
            appState.setError("Logic Pro is not running")
            return
        }
        
        let pid = logicPro.processIdentifier
        let appRef = AXUIElementCreateApplication(pid)
        
        // Extract track number and button name
        let track: Int
        let buttonName: String
        
        switch action {
        case .mute(let t), .unmute(let t):
            track = t
            buttonName = "Mute"
        case .solo(let t), .unsolo(let t):
            track = t
            buttonName = "Solo"
        default:
            appState.setError("Invalid track command")
            return
        }
        
        // Get the main window
        var windowValue: CFTypeRef?
        let windowResult = AXUIElementCopyAttributeValue(appRef, kAXWindowsAttribute as CFString, &windowValue)
        
        guard windowResult == .success,
              let windows = windowValue as? [AXUIElement],
              let mainWindow = windows.first else {
            // Fallback: try using keyboard shortcuts
            executeTrackCommandKeyboard(action, appState: appState)
            return
        }
        
        // Try to find the track list and mute button
        // Logic Pro's UI structure: window -> groups -> track headers with buttons
        var children: CFTypeRef?
        let childrenResult = AXUIElementCopyAttributeValue(mainWindow, kAXChildrenAttribute as CFString, &children)
        
        guard childrenResult == .success,
              let childrenArray = children as? [AXUIElement] else {
            // Fallback to keyboard
            executeTrackCommandKeyboard(action, appState: appState)
            return
        }
        
        // Search for buttons with "Mute" or "Solo" in their description
        for child in childrenArray {
            if findAndClickButton(in: child, buttonName: buttonName, trackNumber: track) {
                lastSuccessfulAction = action
                appState.setLastAction(action)
                appState.setStatus(.idle)
                return
            }
        }
        
        // If we couldn't find the button, fallback to keyboard
        executeTrackCommandKeyboard(action, appState: appState)
    }
    
    // Helper to recursively find and click a button
    private func findAndClickButton(in element: AXUIElement, buttonName: String, trackNumber: Int) -> Bool {
        var role: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        
        if let roleString = role as? String, roleString == kAXButtonRole {
            var description: CFTypeRef?
            AXUIElementCopyAttributeValue(element, kAXDescriptionAttribute as CFString, &description)
            
            if let desc = description as? String, desc.contains(buttonName) {
                // Found the button, click it
                AXUIElementPerformAction(element, kAXPressAction as CFString)
                return true
            }
        }
        
        // Recursively search children
        var children: CFTypeRef?
        if AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children) == .success,
           let childrenArray = children as? [AXUIElement] {
            for child in childrenArray {
                if findAndClickButton(in: child, buttonName: buttonName, trackNumber: trackNumber) {
                    return true
                }
            }
        }
        
        return false
    }
    
    // Fallback: Use CGEvent with proper DAW-compatible pattern
    private func executeTrackCommandKeyboard(_ action: LogicAction, appState: AppState) {
        let track: Int
        let key: String
        
        switch action {
        case .mute(let t), .unmute(let t):
            track = t
            key = "m"
        case .solo(let t), .unsolo(let t):
            track = t
            key = "s"
        default:
            return
        }
        
        // Step 1: Properly activate Logic Pro with all windows
        let runningApps = NSWorkspace.shared.runningApplications
        if let logicPro = runningApps.first(where: { 
            $0.bundleIdentifier?.contains("com.apple.logic") == true || 
            $0.localizedName == "Logic Pro" 
        }) {
            logicPro.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
        }
        
        Thread.sleep(forTimeInterval: 0.8)
        
        // Step 2: Select track 1 using AppleScript (Logic Pro responds well to this)
        let selectTrackScript = "tell application \"Logic Pro\" to select track \(track)"
        if let script = NSAppleScript(source: selectTrackScript) {
            var errorDict: NSDictionary?
            _ = script.executeAndReturnError(&errorDict)
        }
        
        Thread.sleep(forTimeInterval: 0.5)
        
        // Step 3: Send the keypress using CGEvent with DAW-compatible pattern
        let keyCode: CGKeyCode = (key == "m") ? 0x2E : 0x01 // kVK_ANSI_M = 0x2E, kVK_ANSI_S = 0x01
        
        // Use CGEventSource with hidSystemState (required for DAW compatibility)
        let src = CGEventSource(stateID: .hidSystemState)
        
        // Create key down event
        guard let keyDown = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: true) else {
            appState.setError("Failed to create keyboard event")
            return
        }
        
        // Create key up event
        guard let keyUp = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: false) else {
            appState.setError("Failed to create keyboard event")
            return
        }
        
        // Post using cgAnnotatedSessionEventTap (required for Logic Pro)
        keyDown.post(tap: .cgAnnotatedSessionEventTap)
        Thread.sleep(forTimeInterval: 0.05)
        keyUp.post(tap: .cgAnnotatedSessionEventTap)
        
        lastSuccessfulAction = action
        appState.setLastAction(action)
        appState.setStatus(.idle)
    }
    
    func execute(_ action: LogicAction, appState: AppState) {
        appState.setStatus(.executing)
        
        // For track commands, always use CGEvent directly (AppleScript has permission issues)
        switch action {
        case .mute, .unmute, .solo, .unsolo:
            executeTrackCommand(action, appState: appState)
            return
        default:
            break
        }
        
        // For non-track commands, use AppleScript
        let appleScript = action.appleScriptCommand
        guard let script = NSAppleScript(source: appleScript) else {
            appState.setError("Failed to compile AppleScript")
            return
        }
        
        var errorDict: NSDictionary?
        let result = script.executeAndReturnError(&errorDict)
        
        if let error = errorDict {
            let errorMessage = error[NSAppleScript.errorMessage] as? String ?? "Unknown error"
            let errorNumber = error[NSAppleScript.errorNumber] as? Int ?? 0
                
                // Check if Logic Pro is running
                if errorMessage.contains("Logic Pro") && errorMessage.contains("not running") {
                    appState.setError("Logic Pro is not running. Please open Logic Pro first.")
                } else {
                appState.setError("Failed to execute command: \(errorMessage) (Error \(errorNumber))")
            }
        } else {
            // Success
            let resultString = result.stringValue ?? ""
            if resultString.contains("Error:") {
                appState.setError(resultString)
            } else {
                lastSuccessfulAction = action
                appState.setLastAction(action)
                appState.setStatus(.idle)
            }
        }
    }
    
    func undo(appState: AppState) {
        guard lastSuccessfulAction != nil else {
            appState.setError("No action to undo")
            return
        }
        
        // Execute the undo command
        // Note: execute is synchronous, so we can clear lastSuccessfulAction after it completes
        // If undo fails, execute will set an error in appState
        execute(.undo, appState: appState)
        
        // Clear the last action after undo
        // After undo, we clear the reference so undo can't be called again
        // If undo failed, an error will be shown in the UI
        lastSuccessfulAction = nil
        appState.clearLastAction()
    }
    
    func checkLogicProRunning() -> Bool {
        // Check for "Logic Pro X" (the actual process name) or "Logic Pro" (for compatibility)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        // Check for both "Logic Pro X" and "Logic Pro" to handle different versions
        let appleScript = "tell application \"System Events\" to (name of processes) contains \"Logic Pro X\" or (name of processes) contains \"Logic Pro\""
        process.arguments = ["-e", appleScript]
        
        let pipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = pipe
        process.standardError = errorPipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let status = process.terminationStatus
            if status == 0 {
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if let output = String(data: data, encoding: .utf8) {
                    let trimmedOutput = output.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                    print("Logic Pro check result: '\(trimmedOutput)'")
                    return trimmedOutput == "true"
                }
            } else {
                // Read error output for debugging
                let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                if let errorOutput = String(data: errorData, encoding: .utf8) {
                    print("Error checking Logic Pro: \(errorOutput)")
                }
            }
        } catch {
            print("Error checking if Logic Pro is running: \(error.localizedDescription)")
        }
        
        return false
    }
}

