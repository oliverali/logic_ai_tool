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
        case .clarify:
            return "Clarification Needed"
        case .manualOnly:
            return "Manual Only"
        }
    }
}
