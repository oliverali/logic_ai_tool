//
//  DeepgramManager.swift
//  LogicGPT
//
//  Manages microphone capture and Deepgram streaming API connection
//

import Foundation
import AVFoundation
import Combine
import AppKit

class DeepgramManager: NSObject, ObservableObject {
    static let shared = DeepgramManager()
    
    private var audioEngine: AVAudioEngine?
    private var webSocketTask: URLSessionWebSocketTask?
    private var urlSession: URLSession?
    private var isConnected = false
    private var apiKey: String?
    private var connectionTimeoutTimer: Timer?
    
    weak var appState: AppState?
    
    private override init() {
        super.init()
        loadAPIKey()
        logBundleIdentifier()
    }
    
    private func logBundleIdentifier() {
        if let bundleID = Bundle.main.bundleIdentifier {
            print("[DeepgramManager] Bundle Identifier: \(bundleID)")
        } else {
            print("[DeepgramManager] WARNING: Bundle identifier not found")
        }
        print("[DeepgramManager] Bundle Name: \(Bundle.main.bundlePath)")
    }
    
    private func loadAPIKey() {
        apiKey = ConfigLoader.shared.getDeepgramAPIKey()
        if let key = apiKey {
            print("[DeepgramManager] API key loaded successfully (length: \(key.count))")
        } else {
            print("[DeepgramManager] WARNING: API key not loaded - Config.plist may not be found or key is missing")
        }
    }
    
    func startListening(appState: AppState) {
        self.appState = appState
        
        guard let apiKey = apiKey, !apiKey.isEmpty else {
            appState.setError("Deepgram API key not configured. Please add your API key to Config.plist")
            return
        }
        
        // Update UI state
        DispatchQueue.main.async {
            self.appState?.isListening = true
            self.appState?.setStatus(.listening)
        }
        
        print("[DeepgramManager] Starting voice input...")
        
        // Step 1: Check current permission status first
        let currentStatus = checkMicrophonePermissionStatus()
        if currentStatus == .authorized {
            print("[DeepgramManager] Permission already granted, proceeding directly to connection")
            // Permission already granted, proceed to connection
            self.connectToDeepgram(apiKey: apiKey)
            return
        }
        
        // Step 2: Request microphone permission if not already granted
        requestMicrophonePermission { [weak self] granted in
            guard let self = self else { return }
            
            if !granted {
                DispatchQueue.main.async {
                    let bundleID = Bundle.main.bundleIdentifier ?? "unknown"
                    let errorMessage = "Microphone permission denied. Please enable microphone access for LogicGPT (bundle ID: \(bundleID)) in System Settings > Privacy & Security > Microphone.\n\nNote: If you see 'LogicVoiceControl' in the list, that's the old app name. You need to enable 'LogicGPT' instead."
                    self.appState?.setError(errorMessage)
                    self.appState?.isListening = false
                    self.appState?.setStatus(.idle)
                    
                    // Offer to open System Settings with clear bundle ID information
                    let alert = NSAlert()
                    alert.messageText = "Microphone Permission Required"
                    alert.informativeText = "LogicGPT needs microphone access to capture voice commands.\n\nYour app is running with bundle ID: \(bundleID)\n\nPlease enable microphone access for \"LogicGPT\" (or \(bundleID)) in System Settings.\n\nNote: If you see \"LogicVoiceControl\" in the list, that's the old app name - you need to enable \"LogicGPT\" instead."
                    alert.alertStyle = .informational
                    alert.addButton(withTitle: "Open System Settings")
                    alert.addButton(withTitle: "Cancel")
                    
                    if alert.runModal() == .alertFirstButtonReturn {
                        // Open System Settings to Privacy & Security > Microphone
                        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                }
                print("[DeepgramManager] Microphone permission denied")
                return
            }
            
            print("[DeepgramManager] Microphone permission granted")
            
            // Step 2: Connect to Deepgram WebSocket
            // Audio capture will start after connection is established
            self.connectToDeepgram(apiKey: apiKey)
        }
    }
    
    private func requestMicrophonePermission(completion: @escaping (Bool) -> Void) {
        // Log bundle identifier for debugging
        if let bundleID = Bundle.main.bundleIdentifier {
            print("[DeepgramManager] Checking microphone permission for bundle: \(bundleID)")
        }
        
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        
        // Log exact permission status enum value
        let statusString: String
        switch status {
        case .authorized:
            statusString = ".authorized"
        case .denied:
            statusString = ".denied"
        case .restricted:
            statusString = ".restricted"
        case .notDetermined:
            statusString = ".notDetermined"
        @unknown default:
            statusString = ".unknown(\(status.rawValue))"
        }
        print("[DeepgramManager] Current microphone permission status: \(statusString) (rawValue: \(status.rawValue))")
        
        switch status {
        case .authorized:
            print("[DeepgramManager] Microphone permission already granted - proceeding with audio capture")
            completion(true)
        case .notDetermined:
            print("[DeepgramManager] Microphone permission not determined - requesting permission...")
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                DispatchQueue.main.async {
                    // Re-check status after request
                    let newStatus = AVCaptureDevice.authorizationStatus(for: .audio)
                    let newStatusString: String
                    switch newStatus {
                    case .authorized: newStatusString = ".authorized"
                    case .denied: newStatusString = ".denied"
                    case .restricted: newStatusString = ".restricted"
                    case .notDetermined: newStatusString = ".notDetermined"
                    @unknown default: newStatusString = ".unknown(\(newStatus.rawValue))"
                    }
                    print("[DeepgramManager] Permission request completed - status: \(newStatusString), granted: \(granted)")
                    
                    if granted {
                        print("[DeepgramManager] Microphone permission granted by user")
                    } else {
                        print("[DeepgramManager] Microphone permission denied by user")
                    }
                    completion(granted)
                }
            }
        case .denied:
            print("[DeepgramManager] Microphone permission denied - user must grant via System Settings")
            
            // Show helpful error message with bundle ID information
            DispatchQueue.main.async {
                let bundleID = Bundle.main.bundleIdentifier ?? "unknown"
                let errorMessage = "Microphone permission denied. Please enable microphone access for LogicGPT (bundle ID: \(bundleID)) in System Settings > Privacy & Security > Microphone.\n\nNote: If you see 'LogicVoiceControl' in the list, that's the old app name. You need to enable 'LogicGPT' instead."
                self.appState?.setError(errorMessage)
                
                // Show alert dialog with option to open System Settings
                let alert = NSAlert()
                alert.messageText = "Microphone Permission Required"
                alert.informativeText = "LogicGPT needs microphone access to capture voice commands.\n\nYour app is running with bundle ID: \(bundleID)\n\nPlease enable microphone access for \"LogicGPT\" (or \(bundleID)) in System Settings.\n\nNote: If you see \"LogicVoiceControl\" in the list, that's the old app name - you need to enable \"LogicGPT\" instead."
                alert.alertStyle = .informational
                alert.addButton(withTitle: "Open System Settings")
                alert.addButton(withTitle: "Cancel")
                
                if alert.runModal() == .alertFirstButtonReturn {
                    // Open System Settings to Privacy & Security > Microphone
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
                        NSWorkspace.shared.open(url)
                    }
                }
            }
            
            completion(false)
        case .restricted:
            print("[DeepgramManager] Microphone permission restricted - cannot be changed by user (parental controls or MDM)")
            completion(false)
        @unknown default:
            print("[DeepgramManager] Unknown microphone permission status: \(status.rawValue)")
            completion(false)
        }
    }
    
    /// Checks current microphone permission status without requesting
    /// Returns the current authorization status
    func checkMicrophonePermissionStatus() -> AVAuthorizationStatus {
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        
        // Log bundle identifier and status
        if let bundleID = Bundle.main.bundleIdentifier {
            print("[DeepgramManager] Permission status check for bundle: \(bundleID)")
        }
        
        let statusString: String
        switch status {
        case .authorized: statusString = ".authorized"
        case .denied: statusString = ".denied"
        case .restricted: statusString = ".restricted"
        case .notDetermined: statusString = ".notDetermined"
        @unknown default: statusString = ".unknown(\(status.rawValue))"
        }
        print("[DeepgramManager] Current microphone permission status: \(statusString)")
        
        return status
    }
    
    func stopListening() {
        stopAudioCapture()
        disconnectFromDeepgram()
        appState?.isListening = false
        appState?.setStatus(.idle)
    }
    
    private func connectToDeepgram(apiKey: String) {
        print("[DeepgramManager] Connecting to Deepgram WebSocket...")
        
        // Deepgram streaming WebSocket URL with parameters
        var urlComponents = URLComponents(string: "wss://api.deepgram.com/v1/listen")
        urlComponents?.queryItems = [
            URLQueryItem(name: "model", value: "nova-2"),
            URLQueryItem(name: "language", value: "en"),
            URLQueryItem(name: "punctuate", value: "true"),
            URLQueryItem(name: "interim_results", value: "true"),
            URLQueryItem(name: "encoding", value: "linear16"),
            URLQueryItem(name: "sample_rate", value: "16000"),
            URLQueryItem(name: "channels", value: "1")
        ]
        
        guard let url = urlComponents?.url else {
            appState?.setError("Invalid Deepgram URL")
            print("[DeepgramManager] ERROR: Invalid Deepgram URL")
            return
        }
        
        var request = URLRequest(url: url)
        request.setValue("Token \(apiKey)", forHTTPHeaderField: "Authorization")
        
        urlSession = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
        webSocketTask = urlSession?.webSocketTask(with: request)
        webSocketTask?.resume()
        
        // Set up connection timeout (5 seconds)
        connectionTimeoutTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            if !self.isConnected {
                print("[DeepgramManager] ERROR: WebSocket connection timeout")
                DispatchQueue.main.async {
                    self.appState?.setError("Failed to connect to Deepgram. Please check your internet connection and API key.")
                    self.appState?.isListening = false
                    self.appState?.setStatus(.idle)
                }
                self.disconnectFromDeepgram()
            }
        }
        
        // Start receiving messages (connection will be confirmed in delegate)
        receiveMessage()
    }
    
    
    private func disconnectFromDeepgram() {
        print("[DeepgramManager] Disconnecting from Deepgram...")
        isConnected = false
        
        // Cancel connection timeout timer
        connectionTimeoutTimer?.invalidate()
        connectionTimeoutTimer = nil
        
        // Send close message
        let closeMessage: [String: Any] = ["type": "CloseStream"]
        if let data = try? JSONSerialization.data(withJSONObject: closeMessage),
           let jsonString = String(data: data, encoding: .utf8) {
            let message = URLSessionWebSocketTask.Message.string(jsonString)
            webSocketTask?.send(message) { _ in }
        }
        
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        webSocketTask = nil
        urlSession = nil
        print("[DeepgramManager] Disconnected from Deepgram")
    }
    
    private func receiveMessage() {
        webSocketTask?.receive { [weak self] result in
            guard let self = self else { return }
            
            switch result {
            case .success(let message):
                switch message {
                case .string(let text):
                    self.handleMessage(text)
                case .data(let data):
                    if let text = String(data: data, encoding: .utf8) {
                        self.handleMessage(text)
                    }
                @unknown default:
                    break
                }
                
                // Continue receiving if still connected or connecting
                if self.isConnected || self.webSocketTask != nil {
                    self.receiveMessage()
                }
                
            case .failure(let error):
                print("[DeepgramManager] WebSocket receive error: \(error)")
                if self.isConnected {
                    let errorMessage = "Connection error: \(error.localizedDescription)"
                    print("[DeepgramManager] ERROR: \(errorMessage)")
                    self.appState?.setError(errorMessage)
                    self.isConnected = false
                    
                    // Stop audio capture and reset state
                    self.stopAudioCapture()
                    DispatchQueue.main.async {
                        self.appState?.isListening = false
                        self.appState?.setStatus(.idle)
                    }
                }
            }
        }
    }
    
    private func handleMessage(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            // Not a JSON message, might be a control message
            return
        }
        
        // Handle Deepgram response format
        if let channel = json["channel"] as? [String: Any],
           let alternatives = channel["alternatives"] as? [[String: Any]],
           let firstAlternative = alternatives.first,
           let transcript = firstAlternative["transcript"] as? String,
           !transcript.isEmpty {
            
            // Update transcript (accumulate or replace based on is_final)
            let isFinal = json["is_final"] as? Bool ?? false
            
            if isFinal {
                // Final result - use this transcript
                print("[DeepgramManager] Final transcript received: \(transcript)")
                appState?.updateTranscript(transcript)
                // Process the final transcript for commands
                processFinalTranscript(transcript)
            } else {
                // Interim result - show current transcript
                appState?.updateTranscript(transcript)
            }
        } else if let message = json["message"] as? String {
            // Error message from Deepgram
            let errorMessage = "Deepgram error: \(message)"
            print("[DeepgramManager] ERROR: \(errorMessage)")
            appState?.setError(errorMessage)
        }
    }
    
    private func processFinalTranscript(_ transcript: String) {
        guard let appState = appState else { return }
        
        // Store transcript for conversation memory
        appState.lastUserCommand = transcript
        appState.setStatus(.processing)
        
        // Use Unified Intent Engine (architecture: Deepgram → AppState → UnifiedIntentEngine)
        UnifiedIntentEngine.shared.parseIntent(
            input: transcript,
            lastUserCommand: appState.lastUserCommand
        ) { [weak self] (result: Result<UnifiedIntentResponse, UnifiedIntentFailure>) in
            guard let self = self, let appState = self.appState else { return }
            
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
                } else {
                    // Attempt execution only if execute is enabled
                    if appState.isExecuteEnabled {
                        // Execute mode - convert to LogicAction and execute
                        if let action = self.convertIntentToLogicAction(intentResponse) {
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
                
            case .failure(let error):
                // Handle errors with fallback to regex parser for basic commands
                switch error {
                case .apiKeyMissing:
                    appState.setError("Missing OpenAI API Key. Add it in Config.plist")
                case .apiUnavailable, .invalidJSON:
                    // Fallback to regex parser for basic commands
                    if let action = CommandParser.shared.parseCommand(from: transcript) {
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
            // Fallback: try to extract from parameters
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
            // These are handled separately, should not reach here
            return nil
        default:
            return nil
        }
    }
    
    private func startAudioCapture() {
        print("[DeepgramManager] Starting audio capture...")
        
        // Only start audio capture if WebSocket is connected
        guard isConnected else {
            print("[DeepgramManager] WARNING: Attempted to start audio capture before WebSocket connection")
            return
        }
        
        audioEngine = AVAudioEngine()
        guard let audioEngine = audioEngine else {
            appState?.setError("Failed to create audio engine")
            print("[DeepgramManager] ERROR: Failed to create audio engine")
            return
        }
        
        let inputNode = audioEngine.inputNode
        let inputFormat = inputNode.inputFormat(forBus: 0)
        
        print("[DeepgramManager] Input format: \(inputFormat.sampleRate)Hz, \(inputFormat.channelCount) channels")
        
        // Create target format: 16kHz, mono, 16-bit PCM (Deepgram requirement)
        guard let targetFormat = AVAudioFormat(commonFormat: .pcmFormatInt16,
                                               sampleRate: 16000,
                                               channels: 1,
                                               interleaved: false) else {
            appState?.setError("Failed to create audio format")
            print("[DeepgramManager] ERROR: Failed to create target audio format")
            return
        }
        
        // Create converter if formats differ
        let useConverter = inputFormat.sampleRate != targetFormat.sampleRate ||
                          inputFormat.channelCount != targetFormat.channelCount
        
        if useConverter {
            print("[DeepgramManager] Using audio converter (input format differs from target)")
            guard let converter = AVAudioConverter(from: inputFormat, to: targetFormat) else {
                appState?.setError("Failed to create audio converter")
                print("[DeepgramManager] ERROR: Failed to create audio converter")
                return
            }
            
            // Install tap with converter
            inputNode.installTap(onBus: 0, bufferSize: 4096, format: inputFormat) { [weak self] buffer, time in
                self?.convertAndSendAudio(buffer, converter: converter, targetFormat: targetFormat)
            }
        } else {
            print("[DeepgramManager] Using direct audio format (no conversion needed)")
            // Formats match, send directly
            inputNode.installTap(onBus: 0, bufferSize: 4096, format: inputFormat) { [weak self] buffer, time in
                self?.sendAudioBufferDirect(buffer)
            }
        }
        
        // Start audio engine
        do {
            try audioEngine.start()
            print("[DeepgramManager] Audio engine started successfully")
        } catch {
            let errorMessage = "Failed to start audio engine: \(error.localizedDescription). Please check microphone permissions in System Settings > Privacy & Security > Microphone."
            appState?.setError(errorMessage)
            print("[DeepgramManager] ERROR: \(errorMessage)")
            print("[DeepgramManager] Error details: \(error)")
            
            // Reset listening state on error
            DispatchQueue.main.async {
                self.appState?.isListening = false
                self.appState?.setStatus(.idle)
            }
        }
    }
    
    private func stopAudioCapture() {
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
    }
    
    private func convertAndSendAudio(_ buffer: AVAudioPCMBuffer, converter: AVAudioConverter, targetFormat: AVAudioFormat) {
        guard isConnected else {
            return
        }
        
        let inputFrameCapacity = buffer.frameLength
        guard let convertedBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: inputFrameCapacity) else {
            return
        }
        
        var error: NSError?
        var inputProvided = false
        
        let inputBlock: AVAudioConverterInputBlock = { inNumPackets, outStatus in
            if !inputProvided {
                outStatus.pointee = .haveData
                inputProvided = true
                return buffer
            } else {
                outStatus.pointee = .noDataNow
                return nil
            }
        }
        
        converter.convert(to: convertedBuffer, error: &error, withInputFrom: inputBlock)
        
        if let error = error {
            print("Audio conversion error: \(error)")
            return
        }
        
        sendAudioBufferDirect(convertedBuffer)
    }
    
    private func sendAudioBufferDirect(_ buffer: AVAudioPCMBuffer) {
        guard isConnected,
              let channelData = buffer.int16ChannelData else {
            // Audio buffer dropped - not connected yet
            // This is expected during initial connection, so we don't log every dropped buffer
            return
        }
        
        let channelDataValue = channelData.pointee
        let frameLength = Int(buffer.frameLength)
        
        // For Int16 format, each sample is 2 bytes
        // For mono audio, each frame has 1 sample
        let bytesPerSample = MemoryLayout<Int16>.size
        let dataCount = frameLength * bytesPerSample
        
        // Create data from audio buffer
        let data = Data(bytes: channelDataValue, count: dataCount)
        
        // Send to Deepgram
        let message = URLSessionWebSocketTask.Message.data(data)
        webSocketTask?.send(message) { error in
            if let error = error {
                print("[DeepgramManager] Error sending audio: \(error)")
                // Don't set error state for individual send failures to avoid spamming
            }
        }
    }
}

// MARK: - URLSessionWebSocketDelegate
extension DeepgramManager: URLSessionWebSocketDelegate {
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        print("[DeepgramManager] WebSocket connected to Deepgram")
        isConnected = true
        
        // Cancel connection timeout timer
        connectionTimeoutTimer?.invalidate()
        connectionTimeoutTimer = nil
        
        DispatchQueue.main.async {
            self.appState?.setStatus(.listening)
        }
        
        // Now that WebSocket is connected, start audio capture
        print("[DeepgramManager] Starting audio capture after WebSocket connection...")
        startAudioCapture()
    }
    
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        print("[DeepgramManager] WebSocket disconnected: \(closeCode)")
        isConnected = false
        
        // Cancel connection timeout timer
        connectionTimeoutTimer?.invalidate()
        connectionTimeoutTimer = nil
        
        // Stop audio capture if still running
        stopAudioCapture()
        
        if closeCode != .goingAway {
            // Unexpected disconnect
            if let reason = reason, let reasonString = String(data: reason, encoding: .utf8) {
                let errorMessage = "WebSocket closed: \(reasonString)"
                print("[DeepgramManager] ERROR: \(errorMessage)")
                appState?.setError(errorMessage)
            } else {
                let errorMessage = "WebSocket connection closed unexpectedly"
                print("[DeepgramManager] ERROR: \(errorMessage)")
                appState?.setError(errorMessage)
            }
            
            // Reset listening state on unexpected disconnect
            DispatchQueue.main.async {
                self.appState?.isListening = false
                self.appState?.setStatus(.idle)
            }
        }
    }
}

