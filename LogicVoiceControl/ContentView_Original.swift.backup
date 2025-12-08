//
//  ContentView.swift
//  LogicVoiceControl
//
//  SwiftUI interface for the Logic Pro voice control app
//

import SwiftUI
import AppKit

struct ContentView: View {
    @StateObject private var appState = AppState()
    @FocusState private var isTextFieldFocused: Bool
    @State private var typedInput: String = ""
    private let deepgramManager = DeepgramManager.shared
    private let logicController = LogicController.shared
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            Text("Logic Pro Voice Control")
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding(.top)
            
            // Input mode toggle
            HStack {
                Text("Input Mode:")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Picker("", selection: $appState.inputMode) {
                    Text("Voice").tag(InputMode.voice)
                    Text("Typed").tag(InputMode.typed)
                }
                .pickerStyle(SegmentedPickerStyle())
                .frame(width: 150)
                .onChange(of: appState.inputMode) { newMode in
                    handleModeChange(newMode)
                }
            }
            .padding(.horizontal)
            
            // Execution mode toggle
            HStack {
                Text("Execution Mode:")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Picker("", selection: $appState.executionMode) {
                    Text("Execute").tag(ExecutionMode.execute)
                    Text("Explain").tag(ExecutionMode.explain)
                }
                .pickerStyle(SegmentedPickerStyle())
                .frame(width: 150)
                .disabled(!ConfigLoader.shared.validateOpenAIConfig())
                .onChange(of: appState.executionMode) { newMode in
                    appState.toggleExecutionMode()
                }
            }
            .padding(.horizontal)
            
            // Warning if OpenAI API key is missing
            if !ConfigLoader.shared.validateOpenAIConfig() {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("OpenAI API key missing. Add it to Config.plist to use Execute/Explain modes.")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
                .padding(.horizontal)
            }
            
            // Status indicator
            HStack {
                Circle()
                    .fill(statusColor)
                    .frame(width: 12, height: 12)
                Text(appState.systemStatus.rawValue)
                    .font(.headline)
                    .foregroundColor(statusColor)
            }
            .padding(.horizontal)
            
            // Text input (for typed mode)
            if appState.inputMode == .typed {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Type Command:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        if !isTextFieldFocused {
                            Text("(Click text field to start typing)")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                    }
                    
                    HStack {
                        TextField(
                            appState.clarificationQuestion != nil 
                                ? "Provide clarification..." 
                                : "Enter command (e.g., 'play', 'stop', 'mute track 1')",
                            text: $typedInput
                        )
                            .textFieldStyle(.roundedBorder)
                            .focused($isTextFieldFocused)
                            .onSubmit {
                                if appState.clarificationQuestion != nil {
                                    processClarificationInput()
                                } else {
                                    processTypedInput()
                                }
                            }
                            .onTapGesture {
                                // Force activation when clicking on text field
                                activateAppAndFocus()
                            }
                            .onAppear {
                                // Focus when appearing in typed mode
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    activateAppAndFocus()
                                }
                            }
                            .onChange(of: appState.inputMode) { newMode in
                                if newMode == .typed {
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                        activateAppAndFocus()
                                    }
                                } else {
                                    isTextFieldFocused = false
                                }
                            }
                        
                        Button(action: {
                            if appState.clarificationQuestion != nil {
                                processClarificationInput()
                            } else {
                                processTypedInput()
                            }
                        }) {
                            Text("Send")
                                .padding(.horizontal, 20)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(6)
                    }
                    .onTapGesture {
                        activateAppAndFocus()
                    }
                }
                .padding(.horizontal)
            }
            
            // Transcript display (for both modes)
            VStack(alignment: .leading, spacing: 8) {
                Text(appState.inputMode == .voice ? "Live Transcript:" : "Last Command:")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                ScrollView {
                    Text(appState.currentTranscript.isEmpty 
                         ? (appState.inputMode == .voice ? "No transcript yet..." : "No command entered yet...")
                         : appState.currentTranscript)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color(NSColor.controlBackgroundColor))
                        .cornerRadius(8)
                        .frame(minHeight: 100)
                }
            }
            .padding(.horizontal)
            
            // Clarification UI
            if let clarificationQuestion = appState.clarificationQuestion {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "questionmark.circle.fill")
                            .foregroundColor(.blue)
                        Text("Clarification Needed")
                            .font(.headline)
                            .foregroundColor(.blue)
                    }
                    Text(clarificationQuestion)
                        .font(.body)
                        .foregroundColor(.primary)
                        .padding(.leading, 24)
                }
                .padding()
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
                .padding(.horizontal)
            }
            
            // Instructions display (when in Explain mode or manual_only)
            if let instructions = appState.currentInstructions,
               (appState.executionMode == .explain || (appState.currentIntentResponse?.action.intent ?? "") == "manual_only") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "list.number")
                            .foregroundColor(.green)
                        Text("Instructions")
                            .font(.headline)
                            .foregroundColor(.green)
                    }
                    Text(instructions)
                        .font(.body)
                        .foregroundColor(.primary)
                        .padding(.leading, 24)
                }
                .padding()
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
                .padding(.horizontal)
            }
            
            // Error message display
            if let errorMessage = appState.errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(.red)
                }
                .padding()
                .background(Color.red.opacity(0.1))
                .cornerRadius(8)
                .padding(.horizontal)
            }
            
            // Control buttons
            HStack(spacing: 15) {
                // Start/Stop Listening button (only shown in voice mode)
                if appState.inputMode == .voice {
                    Button(action: {
                        toggleListening()
                    }) {
                        HStack {
                            Image(systemName: appState.isListening ? "mic.fill" : "mic.slash.fill")
                            Text(appState.isListening ? "Stop Listening" : "Start Listening")
                        }
                        .frame(minWidth: 150)
                        .padding()
                        .background(appState.isListening ? Color.red : Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                
                // Undo button
                Button(action: {
                    logicController.undo(appState: appState)
                }) {
                    HStack {
                        Image(systemName: "arrow.uturn.backward")
                        Text("Undo")
                    }
                    .frame(minWidth: 100)
                    .padding()
                    .background(appState.canUndo ? Color.blue : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(!appState.canUndo)
                
                // Retry button (only shown in error state)
                if appState.systemStatus == .error {
                    Button(action: {
                        appState.clearError()
                        if appState.isListening {
                            deepgramManager.stopListening()
                            deepgramManager.startListening(appState: appState)
                        }
                    }) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("Retry")
                        }
                        .frame(minWidth: 100)
                        .padding()
                        .background(Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal)
            
            // Info text
            Text(appState.inputMode == .voice 
                 ? "Say commands like 'play', 'stop', 'record', or 'mute track 1'"
                 : "Type commands like 'play', 'stop', 'record', or 'mute track 1'")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top)
            
            Spacer()
        }
        .frame(minWidth: 600, minHeight: 500)
        .padding()
        .background(Color(NSColor.windowBackgroundColor))
        .onTapGesture {
            // Activate app when clicking anywhere in the window (when in typed mode)
            if appState.inputMode == .typed {
                activateAppAndFocus()
            }
        }
        .onAppear {
            // Validate configuration on startup
            if !ConfigLoader.shared.validateConfig() {
                appState.setError("Deepgram API key not configured. Please add your API key to Config.plist")
            }
            
            // Force reload cache and validate required keybindings on startup
            LogicKeybindingManager.shared.forceReloadCache()
            logicController.validateStartupBindings(appState: appState)
            
            // Validate OpenAI API key on startup
            if !ConfigLoader.shared.validateOpenAIConfig() {
                print("WARNING: OpenAI API key not configured. Execute/Explain modes will be disabled.")
            }
            
            // Set up window observer to ensure window becomes key when app activates
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                if let window = NSApplication.shared.windows.first {
                    // Observe when window becomes key
                    NotificationCenter.default.addObserver(
                        forName: NSWindow.didBecomeKeyNotification,
                        object: window,
                        queue: .main
                    ) { _ in
                        // When window becomes key and we're in typed mode, focus the text field
                        if appState.inputMode == .typed {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                isTextFieldFocused = true
                            }
                        }
                    }
                }
            }
        }
    }
    
    private var statusColor: Color {
        switch appState.systemStatus {
        case .idle:
            return .gray
        case .listening:
            return .green
        case .processing:
            return .yellow
        case .executing:
            return .blue
        case .error:
            return .red
        }
    }
    
    private func toggleListening() {
        if appState.isListening {
            deepgramManager.stopListening()
        } else {
            // Check if Logic Pro is running
            if !logicController.checkLogicProRunning() {
                appState.setError("Logic Pro is not running. Please open Logic Pro first.")
                return
            }
            
            // Validate API key
            if !ConfigLoader.shared.validateConfig() {
                appState.setError("Deepgram API key not configured. Please add your API key to Config.plist")
                return
            }
            
            deepgramManager.startListening(appState: appState)
        }
    }
    
    private func handleModeChange(_ newMode: InputMode) {
        // Stop voice listening if switching away from voice mode
        if newMode != .voice && appState.isListening {
            deepgramManager.stopListening()
        }
        
        // Clear transcript when switching modes
        appState.updateTranscript("")
        typedInput = ""
        
        // If switching to typed mode, activate app and focus text field
        if newMode == .typed {
            // Immediate activation
            activateAppAndFocus()
        }
    }
    
    private func activateAppAndFocus() {
        // CRITICAL: Activate the application FIRST - this brings it to front
        NSApplication.shared.activate(ignoringOtherApps: true)
        
        // Immediately try to make window key
        DispatchQueue.main.async {
            // Get the window
            let window = NSApplication.shared.keyWindow ?? NSApplication.shared.windows.first
            
            if let window = window {
                // Make window key and bring to front
                window.makeKeyAndOrderFront(nil)
                window.orderFrontRegardless()
                window.makeKey()
                
                // Small delay to ensure window is ready, then focus text field
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    // Double-check app is still active
                    NSApplication.shared.activate(ignoringOtherApps: true)
                    window.makeKey()
                    
                    // Set focus state - this will trigger SwiftUI to focus the text field
                    isTextFieldFocused = true
                }
            } else {
                // If no window yet, try again after a delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    if let window = NSApplication.shared.keyWindow ?? NSApplication.shared.windows.first {
                        NSApplication.shared.activate(ignoringOtherApps: true)
                        window.makeKeyAndOrderFront(nil)
                        window.makeKey()
                        isTextFieldFocused = true
                    }
                }
            }
        }
    }
    
    private func processTypedInput() {
        let input = typedInput.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !input.isEmpty else {
            return
        }
        
        // Check if Logic Pro is running (for execute mode)
        if appState.executionMode == .execute && !logicController.checkLogicProRunning() {
            appState.setError("Logic Pro is not running. Please open Logic Pro first.")
            return
        }
        
        // Check OpenAI API key if using Unified Intent Engine
        if !ConfigLoader.shared.validateOpenAIConfig() {
            // Fallback to regex parser for basic commands
            if let action = CommandParser.shared.parseCommand(from: input) {
                appState.setStatus(.processing)
                typedInput = ""
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    LogicController.shared.execute(action, appState: appState)
                }
            } else {
                appState.setError("OpenAI API key missing. Add it to Config.plist or use basic commands like 'play', 'stop', 'mute track 1'")
            }
            return
        }
        
        // Update transcript to show what was typed
        appState.updateTranscript(input)
        appState.lastUserCommand = input
        appState.setStatus(.processing)
        typedInput = "" // Clear input field
        
        // Use Unified Intent Engine
        UnifiedIntentEngine.shared.parseIntent(
            input: input,
            lastUserCommand: appState.lastUserCommand
        ) { (result: Result<UnifiedIntentResponse, UnifiedIntentFailure>) in
            
            switch result {
            case .success(let intentResponse):
                // Store response in AppState
                appState.setIntentResponse(intentResponse)
                
                // Handle based on execution mode and intent
                if intentResponse.action.intent == "clarify" {
                    // Clarification needed - already handled in setIntentResponse
                    appState.setStatus(.idle)
                } else if intentResponse.action.intent == "manual_only" {
                    // Manual only - show instructions, never execute
                    appState.setStatus(.idle)
                } else if appState.executionMode == .explain {
                    // Explain mode - show instructions
                    appState.setStatus(.idle)
                } else {
                    // Execute mode - convert to LogicAction and execute
                    if let action = self.convertIntentToLogicAction(intentResponse) {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            LogicController.shared.execute(action, appState: appState)
                        }
                    } else {
                        appState.setError("Could not convert intent to action")
                    }
                }
                
            case .failure(let error):
                // Handle errors with fallback to regex parser for basic commands
                switch error {
                case .apiKeyMissing:
                    appState.setError("Missing OpenAI API Key. Add it in Config.plist")
                case .apiUnavailable, .invalidJSON:
                    // Fallback to regex parser for basic commands
                    if let action = CommandParser.shared.parseCommand(from: input) {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            LogicController.shared.execute(action, appState: appState)
                        }
                    } else {
                        appState.setError("Could not parse command. Please try again.")
                    }
                case .rateLimitExceeded:
                    appState.setError("API rate limit exceeded. Please try again later.")
                case .networkError(let message):
                    appState.setError("Network error: \(message)")
                }
            }
        }
    }
    
    /// Processes clarification input from user
    private func processClarificationInput() {
        let clarification = typedInput.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !clarification.isEmpty else {
            return
        }
        
        guard let lastCommand = appState.lastUserCommand else {
            appState.clearClarificationState()
            return
        }
        
        // Combine last command with clarification
        let fullInput = "\(lastCommand) \(clarification)"
        appState.updateTranscript(fullInput)
        appState.lastUserCommand = fullInput
        appState.setStatus(.processing)
        typedInput = ""
        appState.clearClarificationState()
        
        // Parse with context
        UnifiedIntentEngine.shared.parseIntent(
            input: clarification,
            lastUserCommand: lastCommand
        ) { (result: Result<UnifiedIntentResponse, UnifiedIntentFailure>) in
            
            switch result {
            case .success(let intentResponse):
                appState.setIntentResponse(intentResponse)
                
                if intentResponse.action.intent == "clarify" {
                    appState.setStatus(.idle)
                } else if intentResponse.action.intent == "manual_only" {
                    appState.setStatus(.idle)
                } else if appState.executionMode == .explain {
                    appState.setStatus(.idle)
                } else {
                    if let action = self.convertIntentToLogicAction(intentResponse) {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            LogicController.shared.execute(action, appState: appState)
                        }
                    } else {
                        appState.setError("Could not convert intent to action")
                    }
                }
                
            case .failure(let error):
                switch error {
                case .apiKeyMissing:
                    appState.setError("Missing OpenAI API Key. Add it in Config.plist")
                case .apiUnavailable, .invalidJSON:
                    appState.setError("Could not parse clarification. Please try again.")
                case .rateLimitExceeded:
                    appState.setError("API rate limit exceeded. Please try again later.")
                case .networkError(let message):
                    appState.setError("Network error: \(message)")
                }
            }
        }
    }
    
    /// Converts UnifiedIntentResponse to LogicAction for execution
    private func convertIntentToLogicAction(_ response: UnifiedIntentResponse) -> LogicAction? {
        let intent = response.action.intent
        let parameters = response.action.parameters
        
        switch intent {
        case "play":
            return .play
        case "stop":
            return .stop
        case "record":
            return .record
        case "mute":
            // Extract track number from parameters or target
            if let target = response.action.target {
                let trackStr = target.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                if !trackStr.isEmpty, let track = Int(trackStr) {
                    return .mute(track: track)
                }
            }
            if let trackStr = parameters?["track"], let track = Int(trackStr) {
                return .mute(track: track)
            }
            return nil
        case "solo":
            if let target = response.action.target {
                let trackStr = target.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                if !trackStr.isEmpty, let track = Int(trackStr) {
                    return .solo(track: track)
                }
            }
            if let trackStr = parameters?["track"], let track = Int(trackStr) {
                return .solo(track: track)
            }
            return nil
        case "undo":
            return .undo
        case "adjust_volume":
            return .adjustVolume(parameters: parameters)
        case "apply_reverb":
            return .applyReverb(parameters: parameters)
        case "apply_eq":
            return .applyEQ(parameters: parameters)
        case "apply_compression":
            return .applyCompression(parameters: parameters)
        case "enhance_transients":
            return .enhanceTransients(parameters: parameters)
        case "quantize":
            return .quantize(parameters: parameters)
        case "quantize_region":
            return .quantizeRegion(parameters: parameters)
        case "clarify", "manual_only":
            return nil
        default:
            return nil
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
