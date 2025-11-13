# Logic Pro Voice Control

A macOS app that allows you to control Logic Pro using voice commands powered by Deepgram.

## ⚠️ Important: Project Structure Change

**This project has been converted from a Swift Package to a proper macOS App bundle (`.app`).** This is required for the app to request macOS Accessibility and Input Monitoring permissions, which are necessary for sending keyboard events to Logic Pro.

**See [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) for detailed build and setup instructions.**

## Prerequisites

- macOS 13.0 or later
- Xcode 15.0 or later
- Logic Pro installed
- Deepgram API key

## Quick Start

1. **Add your Deepgram API key:**
   - Open `LogicVoiceControl/Config.plist`
   - Replace the API key with your actual Deepgram API key
   - Save the file

2. **Open the project in Xcode:**
   ```bash
   open LogicVoiceControl.xcodeproj
   ```

3. **Build and run:**
   - Press `Cmd + R` to build and run
   - The app will launch and you'll see the voice control interface

4. **Grant permissions:**
   - **Accessibility:** System Settings → Privacy & Security → Accessibility → Enable LogicVoiceControl
   - **Input Monitoring:** System Settings → Privacy & Security → Input Monitoring → Enable LogicVoiceControl
   - **Microphone:** The app will prompt you on first use

## Usage

1. **Make sure Logic Pro is running** before starting voice control
2. Click "Start Listening" to begin capturing voice commands
3. Speak commands like:
   - "play"
   - "stop"
   - "record"
   - "mute track 1"
   - "unmute track 2"
   - etc.

4. Click "Stop Listening" to pause voice capture
5. Use "Undo" to undo the last command
6. Use "Retry" if you encounter an error

## Permissions

The app requires **three permissions** to function properly:

1. **Microphone** - For voice input (prompted automatically)
2. **Accessibility** - Required for sending keyboard events to Logic Pro
3. **Input Monitoring** - Required for CGEvent keyboard injection

**See [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) for detailed permission setup instructions.**

## Troubleshooting

- **"Deepgram API key not configured"**: Make sure you've added your API key to `Config.plist`
- **"Logic Pro is not running"**: Open Logic Pro before starting voice control
- **Microphone not working**: Check System Settings > Privacy & Security > Microphone and ensure the app has permission
- **"Permission denied" or keyboard events not working**: 
  - Ensure **Accessibility** permission is enabled in System Settings
  - Ensure **Input Monitoring** permission is enabled in System Settings
  - **Quit and restart** the app after granting permissions
- **App not found in System Settings**: Make sure you've built the app at least once in Xcode

## Project Structure

This is now a standard Xcode macOS App project:
- `LogicVoiceControl.xcodeproj` - Xcode project file
- `LogicVoiceControl/` - Source files directory
- `Package.swift.old` - Archived (no longer used)

For detailed build instructions, see [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md).

