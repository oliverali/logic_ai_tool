//
//  AppState.swift
//  LogicVoiceControl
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
            if self.systemStatus == .error {
                self.systemStatus = .idle
            }
        }
    }
}

