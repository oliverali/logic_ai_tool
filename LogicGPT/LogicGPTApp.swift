//
//  LogicGPTApp.swift
//  LogicGPT
//
//  Main app entry point
//

import SwiftUI
import AppKit

@main
struct LogicGPTApp: App {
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
        // Log bundle identifier at app startup for debugging
        if let bundleID = Bundle.main.bundleIdentifier {
            print("[App] Bundle Identifier: \(bundleID)")
        } else {
            print("[App] WARNING: Bundle identifier not found")
        }
        print("[App] Bundle Path: \(Bundle.main.bundlePath)")
        if let bundleName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String {
            print("[App] Bundle Name: \(bundleName)")
        }
        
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

