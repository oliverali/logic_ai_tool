# How to Run LogicGPT as a macOS App

## Option 1: Open in Xcode (Recommended)

1. **Open the project in Xcode:**
   ```bash
   cd /Users/oliverali/Documents/GitHub/logic_ai_tool
   open Package.swift
   ```
   This will open the Swift Package in Xcode.

2. **In Xcode:**
   - Select the "LogicGPT" scheme (top toolbar)
   - Select "My Mac" as the destination
   - Click the ▶️ Run button (or press `Cmd+R`)

3. **Benefits:**
   - Full macOS app bundle is created
   - Window focus and keyboard input work correctly
   - You can debug and set breakpoints
   - The app appears in the Dock

## Option 2: Build and Run the Executable

1. **Build the app:**
   ```bash
   cd /Users/oliverali/Documents/GitHub/logic_ai_tool
   swift build -c release
   ```

2. **Run the executable:**
   ```bash
   .build/release/LogicGPT
   ```

   **Note:** This runs from Terminal, so keyboard focus might still go to Terminal. For proper focus, use Option 1 or Option 3.

## Option 3: Create and Run an .app Bundle

If you want to run it as a standalone app without Xcode:

1. **Build the release version:**
   ```bash
   cd /Users/oliverali/Documents/GitHub/logic_ai_tool
   swift build -c release
   ```

2. **Create an app bundle script** (save as `create_app_bundle.sh`):
   ```bash
   #!/bin/bash
   APP_NAME="LogicGPT"
   APP_DIR="$APP_NAME.app/Contents"
   mkdir -p "$APP_DIR/MacOS"
   cp .build/release/LogicGPT "$APP_DIR/MacOS/"
   chmod +x "$APP_DIR/MacOS/LogicGPT"
   
   # Create Info.plist
   cat > "$APP_DIR/Info.plist" << EOF
   <?xml version="1.0" encoding="UTF-8"?>
   <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
   <plist version="1.0">
   <dict>
       <key>CFBundleExecutable</key>
       <string>LogicGPT</string>
       <key>CFBundleIdentifier</key>
       <string>com.logicgpt.app</string>
       <key>CFBundleName</key>
       <string>LogicGPT</string>
       <key>CFBundlePackageType</key>
       <string>APPL</string>
       <key>CFBundleVersion</key>
       <string>1.0</string>
       <key>LSMinimumSystemVersion</key>
       <string>13.0</string>
   </dict>
   </plist>
   EOF
   
   echo "Created $APP_NAME.app"
   echo "Run it with: open $APP_NAME.app"
   ```

3. **Run the script:**
   ```bash
   chmod +x create_app_bundle.sh
   ./create_app_bundle.sh
   open LogicGPT.app
   ```

## Quick Start (Easiest Method)

**Just open in Xcode:**
```bash
cd /Users/oliverali/Documents/GitHub/logic_ai_tool
open Package.swift
```

Then press `Cmd+R` in Xcode to run!

