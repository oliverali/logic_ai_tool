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
            // Logic Pro's AppleScript doesn't support "track N" syntax
            // Use keyboard shortcuts: select track number, then mute with Control+M
            // First activate Logic Pro directly, then use System Events for keystrokes
            return "tell application \"Logic Pro\" to activate\n\tdelay 0.5\n\ttell application \"System Events\"\n\t\ttell process \"Logic Pro X\"\n\t\t\ttry\n\t\t\t\t-- Select the track by number (Cmd+number)\n\t\t\t\tkeystroke \"\(track)\" using {command down}\n\t\t\t\tdelay 0.5\n\t\t\t\t-- Mute the selected track (Control+M)\n\t\t\t\tkeystroke \"m\" using {control down}\n\t\t\t\treturn \"Success\"\n\t\t\ton error errMsg\n\t\t\t\treturn \"Error: \" & errMsg\n\t\t\tend try\n\t\tend tell\n\tend tell"
        case .unmute(let track):
            // Unmute is the same as mute (toggle)
            return "tell application \"Logic Pro\" to activate\n\tdelay 0.5\n\ttell application \"System Events\"\n\t\ttell process \"Logic Pro X\"\n\t\t\ttry\n\t\t\t\t-- Select the track by number (Cmd+number)\n\t\t\t\tkeystroke \"\(track)\" using {command down}\n\t\t\t\tdelay 0.3\n\t\t\t\t-- Mute/unmute the selected track (Control+M)\n\t\t\t\tkeystroke \"m\" using {control down}\n\t\t\tend try\n\t\tend tell\n\tend tell"
        case .solo(let track):
            // Use keyboard shortcut: select track, then solo with Control+S
            return "tell application \"Logic Pro\" to activate\n\tdelay 0.5\n\ttell application \"System Events\"\n\t\ttell process \"Logic Pro X\"\n\t\t\ttry\n\t\t\t\t-- Select the track by number (Cmd+number)\n\t\t\t\tkeystroke \"\(track)\" using {command down}\n\t\t\t\tdelay 0.3\n\t\t\t\t-- Solo the selected track (Control+S)\n\t\t\t\tkeystroke \"s\" using {control down}\n\t\t\tend try\n\t\tend tell\n\tend tell"
        case .unsolo(let track):
            // Unsolo is the same as solo (toggle)
            return "tell application \"Logic Pro\" to activate\n\tdelay 0.5\n\ttell application \"System Events\"\n\t\ttell process \"Logic Pro X\"\n\t\t\ttry\n\t\t\t\t-- Select the track by number (Cmd+number)\n\t\t\t\tkeystroke \"\(track)\" using {command down}\n\t\t\t\tdelay 0.3\n\t\t\t\t-- Solo/unsolo the selected track (Control+S)\n\t\t\t\tkeystroke \"s\" using {control down}\n\t\t\tend try\n\t\tend tell\n\tend tell"
        case .setVolume(let track, let level):
            // Volume control: select track, then use keyboard to adjust volume
            // Note: This is a simplified approach - precise volume control may require UI scripting
            return "tell application \"System Events\"\n\ttell process \"Logic Pro X\"\n\t\tactivate\n\t\tdelay 0.1\n\t\ttry\n\t\t\t-- Select the track by number (Cmd+number)\n\t\t\tkeystroke \"\(track)\" using {command down}\n\t\t\tdelay 0.2\n\t\t\t-- Note: Volume control via keyboard shortcuts is limited\n\t\t\t-- This would need UI scripting for precise control\n\t\tend try\n\tend tell\nend tell"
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

