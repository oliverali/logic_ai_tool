//
//  UnifiedIntent.swift
//  LogicVoiceControl
//
//  Models for the Unified Intent Engine response structure
//

import Foundation

/// Response from the Unified Intent Engine
/// Always contains both action and instructions (mode-agnostic)
struct UnifiedIntentResponse: Codable {
    let action: IntentAction
    let instructions: String  // Overloaded: manual instructions OR clarification question
    var rawResponse: String? = nil  // Optional: raw LLM response for debugging (mutable for assignment)
    
    // When intent = "clarify", instructions contains the clarification question
    // For "manual_only", instructions must ALWAYS be actionable, high-quality step-by-step
    
    enum CodingKeys: String, CodingKey {
        case action
        case instructions
        // rawResponse is not encoded/decoded (internal use only)
    }
}

/// Action structure describing what Logic Pro should do
struct IntentAction: Codable {
    let intent: String
    let target: String?
    let parameters: [String: String]?  // For most intents: flat string key-value pairs
    
    // Parameters must use fixed semantic keys per intent:
    // - Volume: "direction" (increase/decrease), "amount" (small/medium/large)
    // - Reverb: "amount" (increase/decrease) or "preset" (hall/room/plate)
    // - Compression: "ratio", "threshold", "attack", "release"
    // - Quantize: "strength" (0-100), "note_value" (1/4, 1/8, etc.)
    // - Transient enhancement: "amount" (subtle/moderate/aggressive)
    // - Panning: "direction" (left/right), "amount" (small/medium/large)
    // - Filtering: "cutoff" (low/medium/high)
    // - Delay: "type" (slapback/quarter/eighth/dotted_eighth), "feedback" (low/medium/high), "mix" (low/medium/high)
    // - Saturation: "amount" (subtle/moderate/aggressive)
    // - Chorus: "amount" (light/medium/heavy)
    // - Modulation: "type" (chorus/flanger/phaser), "amount" (light/medium/heavy)
    // - Widening: "amount" (light/medium/heavy)
    // - Noise reduction: "amount" (small/medium/large)
    // - Time stretch: "direction" (faster/slower), "amount" (small/medium/large)
    // - Automation: "parameter" (filter/volume/pan), "start_value", "end_value", "duration"
    // - Multi-effect: "effects" (JSON string representation of array - handled specially during decoding)
    
    // Custom decoder to handle multi_effect nested parameters
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        intent = try container.decode(String.self, forKey: .intent)
        target = try container.decodeIfPresent(String.self, forKey: .target)
        
        // For multi_effect, parameters contains nested arrays which can't be [String: String]
        // We'll decode it as JSON string and handle it separately
        if intent == "multi_effect" {
            // Try to decode as flexible JSON first
            if let paramsDict = try? container.decode([String: AnyCodable].self, forKey: .parameters) {
                // Convert AnyCodable values to strings where possible, keep nested structures
                var stringParams: [String: String] = [:]
                for (key, value) in paramsDict {
                    if let strValue = value.value as? String {
                        stringParams[key] = strValue
                    } else if let jsonData = try? JSONEncoder().encode(value),
                              let jsonString = String(data: jsonData, encoding: .utf8) {
                        stringParams[key] = jsonString
                    }
                }
                parameters = stringParams.isEmpty ? nil : stringParams
            } else {
                // Fallback: try standard string decoding
                parameters = try container.decodeIfPresent([String: String].self, forKey: .parameters)
            }
        } else {
            // Standard decoding for all other intents
            parameters = try container.decodeIfPresent([String: String].self, forKey: .parameters)
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case intent
        case target
        case parameters
    }
}

// Helper type for flexible JSON decoding
struct AnyCodable: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "AnyCodable value cannot be decoded")
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        switch value {
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dict as [String: Any]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        default:
            throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: encoder.codingPath, debugDescription: "AnyCodable value cannot be encoded"))
        }
    }
}

/// Supported intent types
enum SupportedIntent: String, CaseIterable {
    // Basic controls
    case play = "play"
    case stop = "stop"
    case record = "record"
    case mute = "mute"
    case solo = "solo"
    case undo = "undo"
    
    // Volume
    case adjustVolume = "adjust_volume"
    
    // Effects
    case applyReverb = "apply_reverb"
    case applyEQ = "apply_eq"
    case applyCompression = "apply_compression"
    case applyDelay = "apply_delay"
    case applySaturation = "apply_saturation"
    case applyChorus = "apply_chorus"
    case applyModulation = "apply_modulation"
    case applyWidening = "apply_widening"
    
    // Filtering
    case applyLowpassFilter = "apply_lowpass_filter"
    case applyHighpassFilter = "apply_highpass_filter"
    
    // Panning & Stereo
    case adjustPan = "adjust_pan"
    case adjustStereoWidth = "adjust_stereo_width"
    
    // Processing
    case enhanceTransients = "enhance_transients"
    case quantize = "quantize"
    case quantizeRegion = "quantize_region"
    case noiseReduction = "noise_reduction"
    case timeStretch = "time_stretch"
    
    // Automation
    case automateEffect = "automate_effect"
    
    // Multi-effect (combines multiple effects)
    case multiEffect = "multi_effect"
    
    // Transport
    case selectNextTrack = "select_next_track"
    case selectPreviousTrack = "select_previous_track"
    
    // Special
    case clarify = "clarify"
    case manualOnly = "manual_only"
}

/// Failure types for Unified Intent Engine
enum UnifiedIntentFailure: Error {
    case apiUnavailable
    case invalidJSON
    case apiKeyMissing
    case rateLimitExceeded
    case networkError(String)
}

