# Adding New Files to Xcode Project

If you're seeing "Cannot find 'UnifiedIntentEngine' in scope" errors, the files need to be added to your Xcode project target.

## Files That Need to Be Added:

1. `LogicVoiceControl/UnifiedIntentEngine.swift`
2. `LogicVoiceControl/Models/UnifiedIntent.swift`
3. `LogicVoiceControl/Prompts/UnifiedEnginePrompt.swift`

## How to Add Them in Xcode:

1. **Open Xcode:**
   ```bash
   open LogicVoiceControl.xcodeproj
   ```

2. **Right-click on the `LogicVoiceControl` folder** in the Project Navigator

3. **Select "Add Files to LogicVoiceControl..."**

4. **Navigate to and select these files:**
   - `UnifiedIntentEngine.swift`
   - `Models/UnifiedIntent.swift`
   - `Prompts/UnifiedEnginePrompt.swift`

5. **Important:** Make sure:
   - ✅ "Copy items if needed" is **UNCHECKED** (files are already in the right place)
   - ✅ "Add to targets: LogicVoiceControl" is **CHECKED**

6. **Click "Add"**

## Verify:

After adding, you should see the files in the Project Navigator, and the compilation errors should disappear.

## Alternative: Drag and Drop

You can also drag the files from Finder into the Xcode Project Navigator, making sure to check "Add to targets: LogicVoiceControl" in the dialog.





