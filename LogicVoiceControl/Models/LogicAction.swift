//
//  LogicAction.swift
//  LogicVoiceControl
//
//  Represents structured commands that can be executed on Logic Pro
//

import Foundation

enum LogicAction: Equatable {
    case play
    case stop
    case record
    case mute(track: Int)
    case unmute(track: Int)
    case solo(track: Int)
    case unsolo(track: Int)
    case setVolume(track: Int, level: Float)
    case undo
    
    // New intents from Unified Intent Engine
    case applyReverb(parameters: [String: String]?)
    case applyEQ(parameters: [String: String]?)
    case applyCompression(parameters: [String: String]?)
    case enhanceTransients(parameters: [String: String]?)
    case quantize(parameters: [String: String]?)
    case quantizeRegion(parameters: [String: String]?)
    case adjustVolume(parameters: [String: String]?)
    
    // Filtering
    case applyLowpassFilter(parameters: [String: String]?)
    case applyHighpassFilter(parameters: [String: String]?)
    
    // Panning & Stereo
    case adjustPan(parameters: [String: String]?)
    case adjustStereoWidth(parameters: [String: String]?)
    
    // Effects
    case applyDelay(parameters: [String: String]?)
    case applySaturation(parameters: [String: String]?)
    case applyChorus(parameters: [String: String]?)
    case applyModulation(parameters: [String: String]?)
    case applyWidening(parameters: [String: String]?)
    
    // Processing
    case noiseReduction(parameters: [String: String]?)
    case timeStretch(parameters: [String: String]?)
    
    // Automation
    case automateEffect(parameters: [String: String]?)
    
    // Multi-effect (parameters may contain JSON string for nested effects array)
    case multiEffect(parameters: [String: String]?)
    
    // Transport
    case selectNextTrack
    case selectPreviousTrack
    
    // Special
    case clarify
    case manualOnly

    var description: String {
        switch self {
        case .play:
            return "Play"
        case .stop:
            return "Stop"
        case .record:
            return "Record"
        case .mute(let track):
            return "Mute Track \(track)"
        case .unmute(let track):
            return "Unmute Track \(track)"
        case .solo(let track):
            return "Solo Track \(track)"
        case .unsolo(let track):
            return "UnSolo Track \(track)"
        case .setVolume(let track, let level):
            return "Set Volume Track \(track) to \(level)"
        case .undo:
            return "Undo"
        case .applyReverb:
            return "Apply Reverb"
        case .applyEQ:
            return "Apply EQ"
        case .applyCompression:
            return "Apply Compression"
        case .enhanceTransients:
            return "Enhance Transients"
        case .quantize:
            return "Quantize"
        case .quantizeRegion:
            return "Quantize Region"
        case .adjustVolume:
            return "Adjust Volume"
        case .applyLowpassFilter:
            return "Apply Low-Pass Filter"
        case .applyHighpassFilter:
            return "Apply High-Pass Filter"
        case .adjustPan:
            return "Adjust Pan"
        case .adjustStereoWidth:
            return "Adjust Stereo Width"
        case .applyDelay:
            return "Apply Delay"
        case .applySaturation:
            return "Apply Saturation"
        case .applyChorus:
            return "Apply Chorus"
        case .applyModulation:
            return "Apply Modulation"
        case .applyWidening:
            return "Apply Widening"
        case .noiseReduction:
            return "Noise Reduction"
        case .timeStretch:
            return "Time Stretch"
        case .automateEffect:
            return "Automate Effect"
        case .multiEffect:
            return "Multi-Effect"
        case .selectNextTrack:
            return "Select Next Track"
        case .selectPreviousTrack:
            return "Select Previous Track"
        case .clarify:
            return "Clarification Needed"
        case .manualOnly:
            return "Manual Only"
        }
    }
}
