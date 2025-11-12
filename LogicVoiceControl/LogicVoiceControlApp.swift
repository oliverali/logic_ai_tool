//
//  LogicVoiceControlApp.swift
//  LogicVoiceControl
//
//  Main app entry point
//

import SwiftUI

@main
struct LogicVoiceControlApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.automatic)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
}

