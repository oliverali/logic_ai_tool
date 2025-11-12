//
//  LogicController.swift
//  LogicVoiceControl
//
//  Executes AppleScript commands to control Logic Pro
//

import Foundation
import Combine

class LogicController {
    static let shared = LogicController()
    
    private var lastSuccessfulAction: LogicAction? = nil
    
    private init() {}
    
    func execute(_ action: LogicAction, appState: AppState) {
        appState.setStatus(.executing)
        
        let appleScript = action.appleScriptCommand
        
        // Execute AppleScript using osascript
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        
        // Use temporary file for commands that might have parsing issues (like "track N")
        // This avoids AppleScript's parser limitations with certain syntax patterns
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("logic_script_\(UUID().uuidString).applescript")
        
        do {
            // Write script to temporary file
            try appleScript.write(to: tempFile, atomically: true, encoding: .utf8)
            
            // Execute using the temporary file (osascript can execute .applescript files directly)
            process.arguments = [tempFile.path]
            
            // Note: We'll clean up the temp file after the process completes
        } catch {
            appState.setError("Failed to create temporary script file: \(error.localizedDescription)")
            return
        }
        
        let pipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = pipe
        process.standardError = errorPipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            // Clean up temporary file
            try? FileManager.default.removeItem(at: tempFile)
            
            let status = process.terminationStatus
            
            if status == 0 {
                // Success
                lastSuccessfulAction = action
                appState.setLastAction(action)
                appState.setStatus(.idle)
                
                // Read output if any
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if let output = String(data: data, encoding: .utf8), !output.isEmpty {
                    print("AppleScript output: \(output)")
                }
            } else {
                // Error
                let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                let errorMessage = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                
                // Check if Logic Pro is running
                if errorMessage.contains("Logic Pro") && errorMessage.contains("not running") {
                    appState.setError("Logic Pro is not running. Please open Logic Pro first.")
                } else {
                    appState.setError("Failed to execute command: \(errorMessage)")
                }
            }
        } catch {
            // Clean up temporary file on error
            try? FileManager.default.removeItem(at: tempFile)
            appState.setError("Failed to execute AppleScript: \(error.localizedDescription)")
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

