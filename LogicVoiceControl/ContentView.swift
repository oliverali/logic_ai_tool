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
                        TextField("Enter command (e.g., 'play', 'stop', 'mute track 1')", text: $typedInput)
                            .textFieldStyle(.roundedBorder)
                            .focused($isTextFieldFocused)
                            .onSubmit {
                                processTypedInput()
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
                            processTypedInput()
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
        
        // Check if Logic Pro is running
        if !logicController.checkLogicProRunning() {
            appState.setError("Logic Pro is not running. Please open Logic Pro first.")
            return
        }
        
        // Update transcript to show what was typed
        appState.updateTranscript(input)
        
        // Parse and execute the command
        if let action = CommandParser.shared.parseCommand(from: input) {
            appState.setStatus(.processing)
            typedInput = "" // Clear input field
            
            // Execute the command
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                LogicController.shared.execute(action, appState: appState)
            }
        } else {
            appState.setError("Command not recognized: '\(input)'. Try commands like 'play', 'stop', 'record', or 'mute track 1'")
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
