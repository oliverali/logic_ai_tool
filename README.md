# Logic Pro Voice Control

A macOS app that allows you to control Logic Pro using voice commands powered by Deepgram.

## Prerequisites

- macOS 13.0 or later
- Xcode 14.0 or later
- Logic Pro installed
- Deepgram API key

## Setup

1. **Add your Deepgram API key:**
   - Open `LogicVoiceControl/Config.plist`
   - Replace `YOUR_DEEPGRAM_API_KEY_HERE` with your actual Deepgram API key
   - Save the file

2. **Open the project in Xcode:**
   ```bash
   open Package.swift
   ```

## Running the App

### Option 1: Using Xcode (Recommended)

1. Open the project in Xcode:
   ```bash
   open Package.swift
   ```

2. Select the `LogicVoiceControl` scheme
3. Press `Cmd + R` to build and run
4. The app will launch and you'll see the voice control interface

### Option 2: Using Swift Package Manager

1. Build the project:
   ```bash
   swift build
   ```

2. Run the app:
   ```bash
   swift run LogicVoiceControl
   ```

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

The app requires microphone access. macOS will prompt you to grant permission when you first run the app.

## Troubleshooting

- **"Deepgram API key not configured"**: Make sure you've added your API key to `Config.plist`
- **"Logic Pro is not running"**: Open Logic Pro before starting voice control
- **Microphone not working**: Check System Settings > Privacy & Security > Microphone and ensure the app has permission

