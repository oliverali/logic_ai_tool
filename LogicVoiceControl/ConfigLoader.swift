//
//  ConfigLoader.swift
//  LogicVoiceControl
//
//  Utility to load configuration from Config.plist
//

import Foundation

class ConfigLoader {
    static let shared = ConfigLoader()
    
    private var config: [String: Any]?
    
    private init() {
        loadConfig()
    }
    
    private func loadConfig() {
        guard let path = Bundle.main.path(forResource: "Config", ofType: "plist"),
              let plist = NSDictionary(contentsOfFile: path) as? [String: Any] else {
            print("Warning: Config.plist not found or invalid")
            return
        }
        config = plist
    }
    
    func getDeepgramAPIKey() -> String? {
        guard let config = config,
              let apiKey = config["DeepgramAPIKey"] as? String,
              apiKey != "YOUR_DEEPGRAM_API_KEY_HERE" else {
            return nil
        }
        return apiKey
    }
    
    func validateConfig() -> Bool {
        return getDeepgramAPIKey() != nil
    }
}

