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
    
    var appleScriptCommand: String {
        switch self {
        case .play:
            return "tell application \"Logic Pro\" to play"
        case .stop:
            return "tell application \"Logic Pro\" to stop"
        case .record:
            return "tell application \"Logic Pro\" to record"
        case .mute(let track):
            // Construct command directly in Swift to avoid AppleScript parsing issues with "track N"
            // Use single-line format that osascript can execute
            return "tell application \"Logic Pro\" to set mute of track \(track) of front document to true"
        case .unmute(let track):
            return "tell application \"Logic Pro\" to set mute of track \(track) of front document to false"
        case .solo(let track):
            return "tell application \"Logic Pro\" to set solo of track \(track) of front document to true"
        case .unsolo(let track):
            return "tell application \"Logic Pro\" to set solo of track \(track) of front document to false"
        case .setVolume(let track, let level):
            return "tell application \"Logic Pro\" to set volume of track \(track) of front document to \(level)"
        case .undo:
            return "tell application \"Logic Pro\" to undo"
        }
    }
    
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
        }
    }
}

