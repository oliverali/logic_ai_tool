# Build Instructions for LogicVoiceControl

## Overview

This project has been converted from a Swift Package to a proper macOS App bundle (`.app`). This is **required** for the app to request macOS Accessibility and Input Monitoring permissions, which are necessary for sending `CGEvent` keyboard events to Logic Pro.

## Prerequisites

- macOS 13.0 or later
- Xcode 15.0 or later
- Logic Pro installed (for testing)

## Building the App

### Option 1: Build in Xcode (Recommended)

1. **Open the project:**
   ```bash
   open LogicVoiceControl.xcodeproj
   ```

2. **Select the scheme:**
   - In Xcode, ensure "LogicVoiceControl" is selected as the scheme
   - Select "My Mac" as the destination

3. **Build and run:**
   - Press `Cmd+R` to build and run
   - Or go to **Product → Run**

4. **Find the built app:**
   - The `.app` bundle will be created in:
     ```
     ~/Library/Developer/Xcode/DerivedData/LogicVoiceControl-*/Build/Products/Debug/LogicVoiceControl.app
     ```

### Option 2: Build from Command Line

1. **Build the project:**
   ```bash
   xcodebuild -project LogicVoiceControl.xcodeproj \
              -scheme LogicVoiceControl \
              -configuration Debug \
              -derivedDataPath ./build
   ```

2. **Find the built app:**
   ```
   ./build/Build/Products/Debug/LogicVoiceControl.app
   ```

## Setting Up Permissions

**CRITICAL:** The app **must** be granted the following permissions to work:

### 1. Accessibility Permission

1. Open **System Settings** → **Privacy & Security** → **Accessibility**
2. Click the **"+"** button (bottom left)
3. Navigate to the built app:
   - If running from Xcode: `~/Library/Developer/Xcode/DerivedData/LogicVoiceControl-*/Build/Products/Debug/LogicVoiceControl.app`
   - Or wherever you built/installed it
4. Select **LogicVoiceControl.app** and click **Open**
5. **Enable the toggle** next to LogicVoiceControl

### 2. Input Monitoring Permission

1. Open **System Settings** → **Privacy & Security** → **Input Monitoring**
2. Click the **"+"** button (bottom left)
3. Navigate to the built app (same location as above)
4. Select **LogicVoiceControl.app** and click **Open**
5. **Enable the toggle** next to LogicVoiceControl

### 3. Microphone Permission

The app will prompt for microphone access when you first use voice input. Click **Allow**.

## Verifying Permissions

After granting permissions:

1. **Quit and restart LogicVoiceControl** (permissions only take effect after restart)
2. Try the "mute track 1" command
3. If you see permission errors, check:
   - System Settings → Privacy & Security → Accessibility
   - System Settings → Privacy & Security → Input Monitoring
   - Both should show LogicVoiceControl as enabled

## Project Structure

```
logic_ai_tool/
├── LogicVoiceControl.xcodeproj/     # Xcode project file
│   ├── project.pbxproj              # Project configuration
│   └── xcshareddata/
│       └── xcschemes/
│           └── LogicVoiceControl.xcscheme
├── LogicVoiceControl/                # Source files
│   ├── LogicVoiceControlApp.swift   # App entry point (@main)
│   ├── ContentView.swift             # SwiftUI interface
│   ├── AppState.swift                # Observable state
│   ├── CommandParser.swift           # Command parsing
│   ├── ConfigLoader.swift            # Configuration loading
│   ├── DeepgramManager.swift         # Speech-to-text
│   ├── LogicController.swift         # Logic Pro control (CGEvent)
│   ├── Models/
│   │   └── LogicAction.swift         # Action definitions
│   ├── Config.plist                 # Deepgram API key
│   ├── Info.plist                   # App metadata & permissions
│   └── LogicVoiceControl.entitlements # App entitlements
├── Package.swift.old                 # Archived (no longer used)
└── README.md                         # Project documentation
```

## Key Differences from Swift Package

1. **App Bundle:** The project now builds a `.app` bundle instead of a CLI executable
2. **Bundle Identifier:** Set to `com.logicvoicecontrol.app` in Info.plist
3. **Entitlements:** Properly configured for microphone and Accessibility
4. **Info.plist:** Contains usage descriptions for permissions
5. **Xcode Project:** Full Xcode project structure with schemes and build configurations

## Troubleshooting

### "App not found in System Settings"

- Make sure you're looking at the **built app** (`.app` bundle), not the source code
- The app must be built at least once before it appears in permission dialogs
- Try rebuilding: **Product → Clean Build Folder** (`Cmd+Shift+K`), then rebuild

### "Permission denied" errors

- Ensure both **Accessibility** and **Input Monitoring** are enabled
- **Quit and restart** the app after granting permissions
- If running from Xcode, also enable permissions for **Xcode** itself

### "CGEvent not working"

- Verify Accessibility permission is enabled
- Verify Input Monitoring permission is enabled
- Check that Logic Pro is running and activated
- Ensure the app is not sandboxed (check entitlements file)

### Build errors

- Ensure you're using Xcode 15.0 or later
- Check that all source files are included in the project
- Try cleaning: **Product → Clean Build Folder**

## Next Steps

1. Build the app in Xcode
2. Grant Accessibility and Input Monitoring permissions
3. Test with Logic Pro running
4. Verify "mute track 1" command works

## Notes

- The old `Package.swift` has been archived as `Package.swift.old`
- The project is now a standard Xcode macOS App project
- All source files remain in the `LogicVoiceControl/` directory
- The app bundle will be created in DerivedData during builds

