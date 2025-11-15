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
