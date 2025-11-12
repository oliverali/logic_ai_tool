//
//  ContentView.swift
//  LogicVoiceControl
//
//  SwiftUI interface for the Logic Pro voice control app
//

import SwiftUI

struct ContentView: View {
    @StateObject private var appState = AppState()
    private let deepgramManager = DeepgramManager.shared
    private let logicController = LogicController.shared
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            Text("Logic Pro Voice Control")
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding(.top)
            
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
            
            // Transcript display
            VStack(alignment: .leading, spacing: 8) {
                Text("Live Transcript:")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                ScrollView {
                    Text(appState.currentTranscript.isEmpty ? "No transcript yet..." : appState.currentTranscript)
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
                // Start/Stop Listening button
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
            Text("Say commands like 'play', 'stop', 'record', or 'mute track 1'")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top)
            
            Spacer()
        }
        .frame(minWidth: 600, minHeight: 500)
        .padding()
        .onAppear {
            // Validate configuration on startup
            if !ConfigLoader.shared.validateConfig() {
                appState.setError("Deepgram API key not configured. Please add your API key to Config.plist")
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
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}

