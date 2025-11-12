//
//  CommandParser.swift
//  LogicVoiceControl
//
//  Parses voice commands and maps them to Logic Pro actions
//

import Foundation

class CommandParser {
    static let shared = CommandParser()
    
    private init() {}
    
    // Basic command mappings
    private let commandMappings: [String: LogicAction] = [
        "play": .play,
        "start": .play,
        "begin": .play,
        "stop": .stop,
        "pause": .stop,
        "record": .record,
        "rec": .record,
    ]
    
    // Command patterns with regex support
    private let patterns: [(pattern: String, action: (String) -> LogicAction?)] = [
        // Mute commands
        (pattern: #"(?:mute|silence)\s+track\s+(\d+)"#, action: { match in
            if let track = Int(match) {
                return .mute(track: track)
            }
            return nil
        }),
        (pattern: #"unmute\s+track\s+(\d+)"#, action: { match in
            if let track = Int(match) {
                return .unmute(track: track)
            }
            return nil
        }),
        // Solo commands
        (pattern: #"solo\s+track\s+(\d+)"#, action: { match in
            if let track = Int(match) {
                return .solo(track: track)
            }
            return nil
        }),
        (pattern: #"unsolo\s+track\s+(\d+)"#, action: { match in
            if let track = Int(match) {
                return .unsolo(track: track)
            }
            return nil
        }),
        // Volume commands
        (pattern: #"set\s+volume\s+(?:of\s+)?track\s+(\d+)\s+to\s+(\d+(?:\.\d+)?)"#, action: { match in
            // This will need special handling for two captures
            return nil
        }),
    ]
    
    func parseCommand(from text: String) -> LogicAction? {
        let normalizedText = text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        // First, try direct mappings
        if let action = commandMappings[normalizedText] {
            return action
        }
        
        // Try fuzzy matching for direct commands
        for (key, action) in commandMappings {
            if normalizedText.contains(key) {
                return action
            }
        }
        
        // Try pattern matching for complex commands
        for (pattern, actionBuilder) in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                let range = NSRange(normalizedText.startIndex..., in: normalizedText)
                if let match = regex.firstMatch(in: normalizedText, options: [], range: range) {
                    if match.numberOfRanges > 1 {
                        let matchRange = Range(match.range(at: 1), in: normalizedText)!
                        let matchString = String(normalizedText[matchRange])
                        return actionBuilder(matchString)
                    }
                }
            }
        }
        
        // Special handling for volume commands (needs two captures)
        if let volumeRegex = try? NSRegularExpression(pattern: #"set\s+volume\s+(?:of\s+)?track\s+(\d+)\s+to\s+(\d+(?:\.\d+)?)"#, options: .caseInsensitive) {
            let range = NSRange(normalizedText.startIndex..., in: normalizedText)
            if let match = volumeRegex.firstMatch(in: normalizedText, options: [], range: range),
               match.numberOfRanges > 2 {
                if let trackRange = Range(match.range(at: 1), in: normalizedText),
                   let levelRange = Range(match.range(at: 2), in: normalizedText),
                   let track = Int(String(normalizedText[trackRange])),
                   let level = Float(String(normalizedText[levelRange])) {
                    return .setVolume(track: track, level: level)
                }
            }
        }
        
        return nil
    }
    
    func parseCommands(from text: String) -> [LogicAction] {
        // Split by sentences and parse each
        let sentences = text.components(separatedBy: CharacterSet(charactersIn: ".!?"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        
        var actions: [LogicAction] = []
        for sentence in sentences {
            if let action = parseCommand(from: sentence) {
                actions.append(action)
            }
        }
        
        return actions
    }
}

