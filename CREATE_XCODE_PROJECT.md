# Creating the Xcode Project

Since manually creating a valid `project.pbxproj` file is complex and error-prone, here's the recommended approach:

## Option 1: Create Project in Xcode (Recommended - 5 minutes)

1. **Open Xcode**
2. **File → New → Project**
3. **Select:** macOS → App
4. **Configure:**
   - Product Name: `LogicVoiceControl`
   - Team: (your team or None)
   - Organization Identifier: `com.logicvoicecontrol`
   - Bundle Identifier: `com.logicvoicecontrol.app`
   - Interface: **SwiftUI**
   - Language: **Swift**
   - ✅ Use Core Data: **NO**
   - ✅ Include Tests: **NO** (optional)
5. **Save location:** Choose the parent directory (not inside `LogicVoiceControl/`)
6. **Click Create**

7. **Replace the default files:**
   - Delete the default `ContentView.swift` and `LogicVoiceControlApp.swift` that Xcode created
   - Drag all files from `LogicVoiceControl/` folder into the Xcode project
   - Make sure to:
     - ✅ Copy items if needed
     - ✅ Create groups (not folder references)
     - ✅ Add to target: LogicVoiceControl

8. **Configure Build Settings:**
   - Select the project in the navigator
   - Select the **LogicVoiceControl** target
   - **General tab:**
     - Minimum Deployments: macOS 13.0
   - **Signing & Capabilities:**
     - Code Signing Entitlements: `LogicVoiceControl/LogicVoiceControl.entitlements`
   - **Info tab:**
     - Set Info.plist File to: `LogicVoiceControl/Info.plist`

9. **Add Config.plist to Resources:**
   - Select `Config.plist` in the navigator
   - In the File Inspector (right panel), check **Target Membership → LogicVoiceControl**

10. **Build and Run:**
    - Press `Cmd+R` to build
    - The app should build successfully

## Option 2: Use Command Line (Advanced)

If you prefer command-line, you can use `xcodegen` or similar tools, but Option 1 is much simpler.

## Verification

After creating the project:

1. **Verify the project opens:**
   ```bash
   open LogicVoiceControl.xcodeproj
   ```

2. **Verify it builds:**
   ```bash
   xcodebuild -project LogicVoiceControl.xcodeproj -scheme LogicVoiceControl -configuration Debug
   ```

3. **Check the output:**
   - The `.app` bundle should be in: `~/Library/Developer/Xcode/DerivedData/LogicVoiceControl-*/Build/Products/Debug/LogicVoiceControl.app`

## Next Steps

After the project is created:

1. Build the app in Xcode (`Cmd+R`)
2. Grant Accessibility and Input Monitoring permissions (see BUILD_INSTRUCTIONS.md)
3. Test the mute command with Logic Pro

