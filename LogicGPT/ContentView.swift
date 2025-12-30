//
//  ContentView.swift
//  LogicGPT
//
//  Premium DAW plugin-style UI redesign
//

import SwiftUI
import AppKit

struct ContentView: View {
    @StateObject private var appState = AppState()
    @FocusState private var isTextFieldFocused: Bool
    @State private var typedInput: String = ""
    @State private var inputModeIndex: Int = 0
    @Namespace private var cardNamespace
    
    private let deepgramManager = DeepgramManager.shared
    private let logicController = LogicController.shared
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient.pluginBackground
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top Bar (Plugin Header)
                pluginHeader
                
                // Central Panel (Command Engine)
                commandEnginePanel
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                
                // Output Panel (Feedback Display)
                outputPanel
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                
                // Footer
                footer
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 16)
                
                Spacer()
            }
        }
        .frame(minWidth: 600, minHeight: 640)
        .onTapGesture {
            // Activate app when clicking anywhere in the window (when in typed mode)
            if appState.inputMode == .typed {
                activateAppAndFocus()
            }
        }
        .onAppear {
            setupInitialState()
            
            // Validate configuration on startup
            if !ConfigLoader.shared.validateConfig() {
                appState.setError("Deepgram API key not configured. Please add your API key to Config.plist")
            }
            
            // Force reload cache and validate required keybindings on startup
            LogicKeybindingManager.shared.forceReloadCache()
            logicController.validateStartupBindings(appState: appState)
            
            // Validate OpenAI API key on startup
            if !ConfigLoader.shared.validateOpenAIConfig() {
                print("WARNING: OpenAI API key not configured. Execute mode will be disabled.")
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
        .onChange(of: appState.inputMode) { newMode in
            handleModeChange(newMode)
        }
    }
    
    // MARK: - Plugin Header
    private var pluginHeader: some View {
        HStack {
            // Branded title
            Text("LogicGPT")
                .font(.system(size: 14, weight: .bold, design: .default))
                .tracking(2)
                .foregroundColor(.neonCyan)
            
            Spacer()
            
            // Compact mode toggles
            HStack(spacing: 12) {
                // Input Mode
                PluginToggle(
                    options: ["VOICE", "TYPED"],
                    selection: Binding(
                        get: { inputModeIndex },
                        set: { newValue in
                            inputModeIndex = newValue
                            appState.inputMode = newValue == 0 ? .voice : .typed
                        }
                    ),
                    accentColor: .neonPurple
                )
                .frame(width: 120)
                
                // Execute Toggle (ON/OFF)
                PluginToggle(
                    options: ["OFF", "ON"],
                    selection: Binding(
                        get: { appState.isExecuteEnabled ? 1 : 0 },
                        set: { newValue in
                            appState.isExecuteEnabled = (newValue == 1)
                        }
                    ),
                    accentColor: appState.isExecuteEnabled ? .neonCyan : .textTertiary
                )
                .frame(width: 100)
                .disabled(!ConfigLoader.shared.validateOpenAIConfig())
                .overlay(alignment: .bottom) {
                    Text("EXECUTE")
                        .font(.system(size: 9, weight: .semibold, design: .default))
                        .tracking(1)
                        .foregroundColor(.textTertiary)
                        .offset(y: 18)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(
            Rectangle()
                .fill(Color.pluginPanel.opacity(0.5))
                .overlay(
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [.white.opacity(0.05), .clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
        )
    }
    
    // MARK: - Command Engine Panel
    private var commandEnginePanel: some View {
        PluginPanel {
            VStack(spacing: 16) {
                // Section header with status indicator
                HStack(spacing: 10) {
                    Text("COMMAND ENGINE")
                        .font(.system(size: 10, weight: .semibold, design: .default))
                        .tracking(1.5)
                        .foregroundColor(.textTertiary)
                    
                    // Status LED - shows processing state
                    StatusLED(status: appState.systemStatus)
                    
                    Spacer()
                }
                
                // Input field and send button
                if appState.inputMode == .typed {
                    HStack(spacing: 12) {
                        GlowingTextField(
                            placeholder: appState.clarificationQuestion != nil
                                ? "Provide clarification..."
                                : "Enter command (e.g., 'play', 'mute track 1')",
                            text: $typedInput,
                            isFocused: $isTextFieldFocused,
                            onSubmit: {
                                processInput()
                            }
                        )
                        
                        TransportButton(icon: "arrow.right.circle.fill") {
                            processInput()
                        }
                    }
                } else {
                    // Voice mode - show transcript and controls
                    VStack(spacing: 12) {
                        HStack {
                        Button(action: {
                            toggleListening()
                        }) {
                                HStack {
                                    Circle()
                                        .fill(appState.isListening ? Color.neonMagenta : Color.textTertiary)
                                        .frame(width: 8, height: 8)
                                    Text(appState.isListening ? "LISTENING" : "START LISTENING")
                                        .font(.system(size: 11, weight: .semibold, design: .default))
                                        .tracking(1)
                                }
                                .foregroundColor(.textPrimary)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(appState.isListening ? Color.neonMagenta.opacity(0.2) : Color.pluginElevated)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .strokeBorder(
                                                    appState.isListening ? Color.neonMagenta : Color.white.opacity(0.1),
                                                    lineWidth: 1
                                                )
                                        )
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                            
                            Spacer()
                        }
                        
                        // Live transcript display
                        ScrollView {
                            Text(appState.currentTranscript.isEmpty
                                 ? "Waiting for voice input..."
                                 : appState.currentTranscript)
                                .font(.system(size: 13, weight: .regular, design: .monospaced))
                                .foregroundColor(.textSecondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.pluginElevated.opacity(0.5))
                                )
                                .frame(minHeight: 60)
                        }
                    }
                }
                
                // Warning if OpenAI API key is missing
                if !ConfigLoader.shared.validateOpenAIConfig() {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.neonAmber)
                        Text("OpenAI API key missing. Add it to Config.plist to use Execute mode.")
                            .font(.system(size: 10, weight: .regular, design: .default))
                            .foregroundColor(.textTertiary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.neonAmber.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .strokeBorder(Color.neonAmber.opacity(0.3), lineWidth: 1)
                            )
                    )
                }
            }
        }
    }
    
    // MARK: - Output Panel
    private var outputPanel: some View {
        PluginPanel {
            VStack(spacing: 16) {
                // Section header
                HStack {
                    Text("COMMAND INTERPRETATION")
                        .font(.system(size: 10, weight: .semibold, design: .default))
                        .tracking(1.5)
                        .foregroundColor(.textTertiary)
                    Spacer()
                    
                    // Clear button
                    if appState.currentIntentResponse != nil || appState.clarificationQuestion != nil {
                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                appState.clearCommandInterpretation()
                            }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 11, weight: .semibold))
                                Text("CLEAR")
                                    .font(.system(size: 9, weight: .semibold, design: .default))
                                    .tracking(1)
                            }
                            .foregroundColor(.textSecondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color.pluginElevated)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                                    )
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                
                // Command card or instructions
                if let intentResponse = appState.currentIntentResponse {
                    // Show command interpretation
                    CommandCard(
                        icon: iconForIntent(intentResponse.action.intent),
                        text: formatCommandText(intentResponse),
                        categoryColor: colorForIntent(intentResponse.action.intent)
                    )
                    .transition(.asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal: .move(edge: .bottom).combined(with: .opacity)
                    ))
                    .matchedGeometryEffect(id: "commandCard", in: cardNamespace)
                    
                    // Always show instructions when available
                    if let instructions = appState.currentInstructions {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "list.number")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.neonAmber)
                                Text("INSTRUCTIONS")
                                    .font(.system(size: 10, weight: .semibold, design: .default))
                                    .tracking(1.5)
                                    .foregroundColor(.textTertiary)
                            }
                            
                            ScrollView {
                                Text(instructions)
                                    .font(.system(size: 12, weight: .regular, design: .default))
                                    .foregroundColor(.textSecondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(Color.pluginElevated.opacity(0.5))
                                    )
                            }
                            .frame(minHeight: 40, maxHeight: 200)
                        }
                        .padding(.top, 8)
                    }
                } else if let clarification = appState.clarificationQuestion {
                    // Clarification needed
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "questionmark.circle.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.neonAmber)
                            Text("CLARIFICATION NEEDED")
                                .font(.system(size: 10, weight: .semibold, design: .default))
                                .tracking(1.5)
                                .foregroundColor(.textTertiary)
                        }
                        
                        Text(clarification)
                            .font(.system(size: 13, weight: .medium, design: .default))
                            .foregroundColor(.textPrimary)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.neonAmber.opacity(0.1))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .strokeBorder(Color.neonAmber.opacity(0.3), lineWidth: 1)
                                    )
                            )
                        
                        if appState.inputMode == .typed {
                            HStack(spacing: 12) {
                                GlowingTextField(
                                    placeholder: "Type your response...",
                                    text: $typedInput,
                                    isFocused: $isTextFieldFocused,
                                    onSubmit: {
                                        processClarificationInput()
                                    }
                                )
                                
                                TransportButton(icon: "arrow.right.circle.fill") {
                                    processClarificationInput()
                                }
                            }
                        }
                    }
                } else {
                    // Empty state
                    VStack(spacing: 8) {
                        Image(systemName: "waveform")
                            .font(.system(size: 32, weight: .light))
                            .foregroundColor(.textTertiary)
                        Text("Waiting for command...")
                            .font(.system(size: 12, weight: .regular, design: .default))
                            .foregroundColor(.textTertiary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                }
                
                // Error message (always show errors - voice input errors should be visible even when execute is off)
                if let error = appState.errorMessage {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.statusError)
                        Text(error)
                            .font(.system(size: 11, weight: .regular, design: .default))
                            .foregroundColor(.textSecondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.statusError.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .strokeBorder(Color.statusError.opacity(0.3), lineWidth: 1)
                            )
                    )
                }
            }
        }
    }
    
    // MARK: - Footer
    private var footer: some View {
        HStack {
            Text("⌘K to focus • ⌘↩ to send")
                .font(.system(size: 9, weight: .regular, design: .default))
                .tracking(0.5)
                .foregroundColor(.textTertiary)
            Spacer()
            Text("Your DAW, in plain English.")
                .font(.system(size: 9, weight: .regular, design: .default))
                .tracking(0.5)
                .foregroundColor(.textTertiary)
        }
    }
    
    // MARK: - Helper Functions
    private func setupInitialState() {
        inputModeIndex = appState.inputMode == .voice ? 0 : 1
        
        if appState.inputMode == .typed {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                activateAppAndFocus()
            }
        }
    }
    
    private func handleModeChange(_ newMode: InputMode) {
        inputModeIndex = newMode == .voice ? 0 : 1
        
        // Stop voice listening if switching away from voice mode
        if newMode != .voice && appState.isListening {
            deepgramManager.stopListening()
        }
        
        // Clear transcript when switching modes
        appState.updateTranscript("")
        typedInput = ""
        
        // If switching to typed mode, activate app and focus text field
        if newMode == .typed {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                activateAppAndFocus()
            }
        } else {
            isTextFieldFocused = false
        }
    }
    
    private func processInput() {
        let input = typedInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return }
        
        // Check if Logic Pro is running (when execute is enabled)
        if appState.isExecuteEnabled && !logicController.checkLogicProRunning() {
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
        typedInput = ""
        appState.clearClarificationState()
        
        // Clear any previous error messages when starting a new command
        appState.clearError()
        
        UnifiedIntentEngine.shared.parseIntent(
            input: input,
            lastUserCommand: appState.lastUserCommand
        ) { (result: Result<UnifiedIntentResponse, UnifiedIntentFailure>) in
            switch result {
            case .success(let intentResponse):
                appState.setIntentResponse(intentResponse)
                handleIntentResponse(intentResponse)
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
    
    private func processClarificationInput() {
        let clarification = typedInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clarification.isEmpty else { return }
        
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
        
        UnifiedIntentEngine.shared.parseIntent(
            input: clarification,
            lastUserCommand: lastCommand
        ) { (result: Result<UnifiedIntentResponse, UnifiedIntentFailure>) in
            switch result {
            case .success(let intentResponse):
                appState.setIntentResponse(intentResponse)
                handleIntentResponse(intentResponse)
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
    
    private func handleIntentResponse(_ response: UnifiedIntentResponse) {
        // Instructions are always set in setIntentResponse, so they'll always be visible
        
        if response.action.intent == "clarify" {
            // Clarification needed - just show the question
            appState.setStatus(.idle)
            appState.clearError()
        } else if response.action.intent == "manual_only" {
            // Manual only - show instructions, never execute
            appState.setStatus(.idle)
            appState.clearError()
        } else {
            // Attempt execution only if execute is enabled
            if appState.isExecuteEnabled {
                if let action = convertIntentToLogicAction(response) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        LogicController.shared.execute(action, appState: appState)
                    }
                } else {
                    appState.setError("Could not convert intent to action")
                }
            } else {
                // Execute is OFF - just show instructions, no execution attempt
                appState.setStatus(.idle)
                appState.clearError()
            }
        }
    }
    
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
        case "apply_lowpass_filter":
            return .applyLowpassFilter(parameters: parameters)
        case "apply_highpass_filter":
            return .applyHighpassFilter(parameters: parameters)
        case "adjust_pan":
            return .adjustPan(parameters: parameters)
        case "adjust_stereo_width":
            return .adjustStereoWidth(parameters: parameters)
        case "apply_delay":
            return .applyDelay(parameters: parameters)
        case "apply_saturation":
            return .applySaturation(parameters: parameters)
        case "apply_chorus":
            return .applyChorus(parameters: parameters)
        case "apply_modulation":
            return .applyModulation(parameters: parameters)
        case "apply_widening":
            return .applyWidening(parameters: parameters)
        case "noise_reduction":
            return .noiseReduction(parameters: parameters)
        case "time_stretch":
            return .timeStretch(parameters: parameters)
        case "automate_effect":
            return .automateEffect(parameters: parameters)
        case "multi_effect":
            return .multiEffect(parameters: parameters)
        case "select_next_track":
            return .selectNextTrack
        case "select_previous_track":
            return .selectPreviousTrack
        case "clarify", "manual_only":
            return nil
        default:
            return nil
        }
    }
    
    private func iconForIntent(_ intent: String) -> String {
        switch intent {
        case "play": return "play.circle.fill"
        case "stop": return "stop.circle.fill"
        case "record": return "record.circle.fill"
        case "mute": return "speaker.slash.fill"
        case "solo": return "speaker.wave.2.fill"
        case "undo": return "arrow.uturn.backward.circle.fill"
        case "apply_reverb": return "waveform.path"
        case "apply_eq": return "slider.horizontal.3"
        case "apply_compression": return "waveform"
        case "quantize": return "metronome.fill"
        default: return "command.circle.fill"
        }
    }
    
    private func colorForIntent(_ intent: String) -> Color {
        switch intent {
        case "play", "stop", "record":
            return .categoryTransport
        case "mute", "solo", "undo":
            return .categoryEditing
        case "apply_reverb", "apply_eq", "apply_compression":
            return .categoryEffects
        case "quantize", "quantize_region", "enhance_transients":
            return .categoryProcessing
        default:
            return .neonCyan
        }
    }
    
    private func formatCommandText(_ response: UnifiedIntentResponse) -> String {
        let intent = response.action.intent
        let target = response.action.target ?? ""
        
        switch intent {
        case "play":
            return "Play"
        case "stop":
            return "Stop"
        case "record":
            return "Record"
        case "mute":
            return target.isEmpty ? "Mute Track" : "Mute \(target)"
        case "solo":
            return target.isEmpty ? "Solo Track" : "Solo \(target)"
        case "undo":
            return "Undo"
        case "apply_reverb":
            return "Apply Reverb"
        case "apply_eq":
            return "Apply EQ"
        case "apply_compression":
            return "Apply Compression"
        case "quantize":
            return "Quantize"
        default:
            return intent.replacingOccurrences(of: "_", with: " ").capitalized
        }
    }
    
    private func toggleListening() {
        print("[ContentView] toggleListening() called - isListening: \(appState.isListening)")
        
        if appState.isListening {
            print("[ContentView] Stopping listening...")
            deepgramManager.stopListening()
        } else {
            print("[ContentView] Starting listening...")
            
            // Validate API key (required for voice input)
            let configValid = ConfigLoader.shared.validateConfig()
            print("[ContentView] Config validation result: \(configValid)")
            
            if !configValid {
                let errorMsg = "Deepgram API key not configured. Please add your API key to Config.plist"
                print("[ContentView] ERROR: \(errorMsg)")
                appState.setError(errorMsg)
                return
            }
            
            // Only check Logic Pro if execute is enabled (voice input works without Logic Pro)
            if appState.isExecuteEnabled {
                let logicProRunning = logicController.checkLogicProRunning()
                print("[ContentView] Logic Pro running check: \(logicProRunning) (execute enabled: \(appState.isExecuteEnabled))")
                
                if !logicProRunning {
                    let errorMsg = "Logic Pro is not running. Please open Logic Pro first, or turn off Execute mode to use voice input without Logic Pro."
                    print("[ContentView] ERROR: \(errorMsg)")
                    appState.setError(errorMsg)
                    return
                }
            } else {
                print("[ContentView] Execute mode disabled - skipping Logic Pro check")
            }
            
            print("[ContentView] Calling deepgramManager.startListening()...")
            deepgramManager.startListening(appState: appState)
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
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}

