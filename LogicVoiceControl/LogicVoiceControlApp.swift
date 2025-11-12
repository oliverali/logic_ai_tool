//
//  LogicVoiceControlApp.swift
//  LogicVoiceControl
//
//  Main app entry point
//

import SwiftUI
import AppKit

@main
struct LogicVoiceControlApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    // Ensure window can become key and accept keyboard input
                    DispatchQueue.main.async {
                        if let window = NSApplication.shared.windows.first {
                            window.makeKeyAndOrderFront(nil)
                            window.acceptsMouseMovedEvents = true
                        }
                    }
                }
        }
        .windowStyle(.automatic)
        .defaultSize(width: 600, height: 500)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Force app to become the key, frontmost app
        // This is CRITICAL for keyboard input to work
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        
        // Also ensure window becomes key
        DispatchQueue.main.async {
            if let window = NSApplication.shared.windows.first {
                window.makeKeyAndOrderFront(nil)
            }
        }
    }
    
    func applicationDidBecomeActive(_ notification: Notification) {
        // Ensure window is key when app becomes active
        NSApp.activate(ignoringOtherApps: true)
        if let window = NSApplication.shared.keyWindow ?? NSApplication.shared.windows.first {
            window.makeKey()
        }
    }
}

