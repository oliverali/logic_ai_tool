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
    let parameters: [String: String]?  // SAFE: All strings, no AnyCodable
    
    // Parameters must use fixed semantic keys per intent:
    // - Volume: "direction" (increase/decrease), "amount" (small/medium/large)
    // - Reverb: "amount" (increase/decrease) or "preset" (hall/room/plate)
    // - Compression: "ratio", "threshold", "attack", "release"
    // - Quantize: "strength" (0-100), "note_value" (1/4, 1/8, etc.)
    // - Transient enhancement: "amount" (subtle/moderate/aggressive)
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
    
    // Processing
    case enhanceTransients = "enhance_transients"
    case quantize = "quantize"
    case quantizeRegion = "quantize_region"
    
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

