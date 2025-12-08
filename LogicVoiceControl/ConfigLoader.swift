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
        // Try multiple methods to find Config.plist
        var configPath: String?
        
        // Method 1: Try Bundle.main (works when running from Xcode or as app bundle)
        if let bundlePath = Bundle.main.path(forResource: "Config", ofType: "plist") {
            configPath = bundlePath
            print("Found Config.plist in Bundle.main: \(bundlePath)")
        }
        // Method 2: Try the source directory (development fallback)
        else {
            let sourcePath = URL(fileURLWithPath: #file)
                .deletingLastPathComponent()
                .appendingPathComponent("Config.plist")
                .path
            if FileManager.default.fileExists(atPath: sourcePath) {
                configPath = sourcePath
                print("Found Config.plist in source directory: \(sourcePath)")
            }
            // Method 3: Try looking relative to executable (for SwiftPM builds)
            else if let executablePath = Bundle.main.executablePath {
                let execPath = executablePath as NSString
                let executableDir = execPath.deletingLastPathComponent
                // Try in the executable directory
                let possiblePath1 = (executableDir as NSString).appendingPathComponent("Config.plist")
                // Try in a Resources subdirectory (where SwiftPM might put it)
                let possiblePath2 = (executableDir as NSString).appendingPathComponent("Resources/Config.plist")
                // Try going up to project root
                let parentDir = (executableDir as NSString).deletingLastPathComponent
                let projectRoot = (parentDir as NSString).deletingLastPathComponent
                let possiblePath3 = (projectRoot as NSString).appendingPathComponent("LogicVoiceControl/Config.plist")
                
                for path in [possiblePath1, possiblePath2, possiblePath3] {
                    if FileManager.default.fileExists(atPath: path) {
                        configPath = path
                        print("Found Config.plist at: \(path)")
                        break
                    }
                }
            }
        }
        
        guard let path = configPath,
              let plist = NSDictionary(contentsOfFile: path) as? [String: Any] else {
            print("Warning: Config.plist not found. Tried:")
            print("  - Bundle.main.resourcePath")
            print("  - Source directory")
            print("  - Executable directory")
            print("Bundle.main.bundlePath: \(Bundle.main.bundlePath)")
            print("Bundle.main.resourcePath: \(Bundle.main.resourcePath ?? "nil")")
            if let execPath = Bundle.main.executablePath {
                print("Executable path: \(execPath)")
            }
            return
        }
        
        config = plist
        print("Successfully loaded Config.plist from: \(path)")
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
    
    func getOpenAIAPIKey() -> String? {
        guard let config = config,
              let apiKey = config["OpenAIAPIKey"] as? String,
              apiKey != "YOUR_OPENAI_API_KEY_HERE",
              !apiKey.isEmpty else {
            return nil
        }
        return apiKey
    }
    
    func validateOpenAIConfig() -> Bool {
        return getOpenAIAPIKey() != nil
    }
}

