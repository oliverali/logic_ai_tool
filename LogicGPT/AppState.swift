//
//  AppState.swift
//  LogicGPT
//
//  Observable state manager for the app
//

import Foundation
import Combine

enum SystemStatus: String {
    case idle = "Idle"
    case listening = "Listening"
    case processing = "Processing"
    case executing = "Executing"
    case error = "Error"
}

enum InputMode {
    case voice
    case typed
}

class AppState: ObservableObject {
    @Published var isListening: Bool = false
    @Published var currentTranscript: String = ""
    @Published var systemStatus: SystemStatus = .idle
    @Published var errorMessage: String? = nil
    @Published var lastAction: LogicAction? = nil
    @Published var canUndo: Bool = false
    @Published var inputMode: InputMode = .voice
    @Published var typedInput: String = ""
    
    // Tracks if a required binding failure has occurred (blocks execution)
    @Published var hasBlockingBindingFailure: Bool = false
    
    // Unified Intent Engine state
    // Execute toggle - ON means attempt execution, OFF means instructions only
    @Published var isExecuteEnabled: Bool = true
    @Published var currentInstructions: String? = nil
    @Published var clarificationQuestion: String? = nil
    @Published var lastUserCommand: String? = nil
    @Published var currentIntentResponse: UnifiedIntentResponse? = nil
    
    func updateTranscript(_ text: String) {
        DispatchQueue.main.async {
            self.currentTranscript = text
        }
    }
    
    func setStatus(_ status: SystemStatus) {
        DispatchQueue.main.async {
            self.systemStatus = status
            if status != .error {
                self.errorMessage = nil
            }
        }
    }
    
    func setError(_ message: String) {
        DispatchQueue.main.async {
            self.systemStatus = .error
            self.errorMessage = message
            // Only set blocking flag for actual missing keybinding errors (not all errors)
            if message.contains("Required keybinding missing") || message.contains("Missing required keybindings") {
                self.hasBlockingBindingFailure = true
            }
        }
    }
    
    func clearBlockingBindingFailure() {
        DispatchQueue.main.async {
            self.hasBlockingBindingFailure = false
        }
    }
    
    func setLastAction(_ action: LogicAction) {
        DispatchQueue.main.async {
            self.lastAction = action
            // canUndo should be true if we have an action and it's not already an undo
            // After undo, action will be .undo, so canUndo will be false
            self.canUndo = (action != .undo)
        }
    }
    
    func clearLastAction() {
        DispatchQueue.main.async {
            self.lastAction = nil
            self.canUndo = false
        }
    }
    
    func clearError() {
        DispatchQueue.main.async {
            self.errorMessage = nil
            self.hasBlockingBindingFailure = false
            if self.systemStatus == .error {
                self.systemStatus = .idle
            }
        }
    }
    
    func toggleExecute() {
        DispatchQueue.main.async {
            self.isExecuteEnabled.toggle()
        }
    }
    
    func clearClarificationState() {
        DispatchQueue.main.async {
            self.clarificationQuestion = nil
        }
    }
    
    func setIntentResponse(_ response: UnifiedIntentResponse) {
        DispatchQueue.main.async {
            self.currentIntentResponse = response
            
            // Handle clarification intent
            if response.action.intent == "clarify" {
                self.clarificationQuestion = response.instructions
                self.currentInstructions = nil
            } else {
                self.clarificationQuestion = nil
                self.currentInstructions = response.instructions
            }
        }
    }
    
    func clearCommandInterpretation() {
        DispatchQueue.main.async {
            self.currentIntentResponse = nil
            self.currentInstructions = nil
            self.clarificationQuestion = nil
            self.errorMessage = nil
            if self.systemStatus == .error {
                self.systemStatus = .idle
            }
        }
    }
}

