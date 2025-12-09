//
//  DeepgramManager.swift
//  LogicVoiceControl
//
//  Manages microphone capture and Deepgram streaming API connection
//

import Foundation
import AVFoundation
import Combine

class DeepgramManager: NSObject, ObservableObject {
    static let shared = DeepgramManager()
    
    private var audioEngine: AVAudioEngine?
    private var webSocketTask: URLSessionWebSocketTask?
    private var urlSession: URLSession?
    private var isConnected = false
    private var apiKey: String?
    
    weak var appState: AppState?
    
    private override init() {
        super.init()
        loadAPIKey()
    }
    
    private func loadAPIKey() {
        apiKey = ConfigLoader.shared.getDeepgramAPIKey()
    }
    
    func startListening(appState: AppState) {
        self.appState = appState
        
        guard let apiKey = apiKey, !apiKey.isEmpty else {
            appState.setError("Deepgram API key not configured. Please add your API key to Config.plist")
            return
        }
        
        // On macOS, microphone permission is handled by the system
        // We'll attempt to start and handle errors if permission is denied
        DispatchQueue.main.async {
            self.appState?.isListening = true
            self.appState?.setStatus(.listening)
        }
        
        connectToDeepgram(apiKey: apiKey)
        startAudioCapture()
    }
    
    func stopListening() {
        stopAudioCapture()
        disconnectFromDeepgram()
        appState?.isListening = false
        appState?.setStatus(.idle)
    }
    
    private func connectToDeepgram(apiKey: String) {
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
            return
        }
        
        var request = URLRequest(url: url)
        request.setValue("Token \(apiKey)", forHTTPHeaderField: "Authorization")
        
        urlSession = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
        webSocketTask = urlSession?.webSocketTask(with: request)
        webSocketTask?.resume()
        
        // Wait for connection before marking as connected
        // The delegate will set isConnected when connected
        receiveMessage()
    }
    
    
    private func disconnectFromDeepgram() {
        isConnected = false
        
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
                print("WebSocket receive error: \(error)")
                if self.isConnected {
                    self.appState?.setError("Connection error: \(error.localizedDescription)")
                    self.isConnected = false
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
                appState?.updateTranscript(transcript)
                // Process the final transcript for commands
                processFinalTranscript(transcript)
            } else {
                // Interim result - show current transcript
                appState?.updateTranscript(transcript)
            }
        } else if let message = json["message"] as? String {
            // Error message from Deepgram
            appState?.setError("Deepgram error: \(message)")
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
        audioEngine = AVAudioEngine()
        guard let audioEngine = audioEngine else { return }
        
        let inputNode = audioEngine.inputNode
        let inputFormat = inputNode.inputFormat(forBus: 0)
        
        // Create target format: 16kHz, mono, 16-bit PCM (Deepgram requirement)
        guard let targetFormat = AVAudioFormat(commonFormat: .pcmFormatInt16,
                                               sampleRate: 16000,
                                               channels: 1,
                                               interleaved: false) else {
            appState?.setError("Failed to create audio format")
            return
        }
        
        // Create converter if formats differ
        let useConverter = inputFormat.sampleRate != targetFormat.sampleRate ||
                          inputFormat.channelCount != targetFormat.channelCount
        
        if useConverter {
            guard let converter = AVAudioConverter(from: inputFormat, to: targetFormat) else {
                appState?.setError("Failed to create audio converter")
                return
            }
            
            // Install tap with converter
            inputNode.installTap(onBus: 0, bufferSize: 4096, format: inputFormat) { [weak self] buffer, time in
                self?.convertAndSendAudio(buffer, converter: converter, targetFormat: targetFormat)
            }
        } else {
            // Formats match, send directly
            inputNode.installTap(onBus: 0, bufferSize: 4096, format: inputFormat) { [weak self] buffer, time in
                self?.sendAudioBufferDirect(buffer)
            }
        }
        
        // Start audio engine
        do {
            try audioEngine.start()
        } catch {
            appState?.setError("Failed to start audio engine: \(error.localizedDescription). Please check microphone permissions in System Settings.")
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
                print("Error sending audio: \(error)")
                // Don't set error state for individual send failures to avoid spamming
            }
        }
    }
}

// MARK: - URLSessionWebSocketDelegate
extension DeepgramManager: URLSessionWebSocketDelegate {
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        print("WebSocket connected to Deepgram")
        isConnected = true
        DispatchQueue.main.async {
            self.appState?.setStatus(.listening)
        }
    }
    
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        print("WebSocket disconnected: \(closeCode)")
        isConnected = false
        
        if closeCode != .goingAway {
            // Unexpected disconnect
            if let reason = reason, let reasonString = String(data: reason, encoding: .utf8) {
                appState?.setError("WebSocket closed: \(reasonString)")
            } else {
                appState?.setError("WebSocket connection closed unexpectedly")
            }
        }
    }
}

