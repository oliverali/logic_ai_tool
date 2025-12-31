# LogicGPT - Technical Documentation

## Table of Contents
1. [Overview](#overview)
2. [Tech Stack](#tech-stack)
3. [Architecture](#architecture)
4. [Component Breakdown](#component-breakdown)
5. [Data Flow](#data-flow)
6. [Key Technologies & APIs](#key-technologies--apis)
7. [Configuration](#configuration)
8. [Permissions & Security](#permissions--security)
9. [Development Setup](#development-setup)
10. [Code Patterns & Conventions](#code-patterns--conventions)
11. [Future Considerations](#future-considerations)

---

## Overview

**LogicGPT** is a macOS application that enables voice and typed command control of Logic Pro X using natural language. The app features a premium DAW plugin-style interface and uses a fine-tuned GPT-3.5-Turbo model for intent understanding, combined with Deepgram's streaming API for real-time speech recognition.

### Key Features
- **Premium DAW Plugin-Style UI**: Modern dark-themed interface with neon accents, status LEDs, and professional audio software aesthetics
- **Dual Input Modes**: Voice (real-time speech recognition) and typed command entry
- **Fine-Tuned GPT Model**: Custom-trained GPT-3.5-Turbo model (330+ examples) for natural language understanding
- **Unified Intent Engine**: Intelligent command parsing that handles 30+ distinct intents with clarification support
- **Instruction Generation**: Automatically generates step-by-step instructions for complex or non-automatable commands
- **Adaptive Key Bindings**: Automatically reads user's Logic Pro keyboard shortcuts from preferences
- **HID-Level CGEvent Injection**: Direct HID-level keyboard event injection for reliable DAW control
- **Execute/Explain Modes**: Toggle between executing commands or showing instructions only
- **Clear Command State**: Reset command interpretation with a single button

### Supported Intents (30+)
- **Transport**: play, stop, record, undo
- **Track Control**: mute, solo, select_next_track, select_previous_track
- **Volume**: adjust_volume
- **Effects**: apply_reverb, apply_eq, apply_compression, apply_delay, apply_saturation
- **Modulation**: apply_chorus, apply_modulation, apply_widening
- **Filtering**: apply_lowpass_filter, apply_highpass_filter
- **Panning**: adjust_pan, adjust_stereo_width
- **Processing**: enhance_transients, quantize, quantize_region, noise_reduction, time_stretch
- **Automation**: automate_effect (unified automation for filter/volume/pan)
- **Multi-Effect**: multi_effect (combines multiple effects in one command)
- **Special**: clarify (asks for clarification), manual_only (shows instructions only)

---

## Tech Stack

### Core Technologies
- **Language**: Swift 5.9+
- **UI Framework**: SwiftUI
- **Platform**: macOS 13.0+ (Ventura and later)
- **Build System**: Xcode 15.0+ with Xcode project

### Key Frameworks
- **SwiftUI**: Modern declarative UI framework
- **AppKit**: macOS application framework (for window management)
- **AVFoundation**: Audio capture and processing
- **CoreGraphics**: Low-level graphics and event handling
- **ApplicationServices**: CGEvent keyboard injection
- **Combine**: Reactive programming for state management
- **Foundation**: Core utilities and networking

### External Services
- **Deepgram Streaming API**: Real-time speech-to-text service
  - Model: `nova-2`
  - Format: Linear16 PCM, 16kHz, mono
  - Protocol: WebSocket (WSS)
- **OpenAI GPT-3.5-Turbo API**: Natural language understanding
  - Base model: `gpt-4o-mini`
  - Fine-tuned model: Custom model trained on 330+ examples
  - Model ID stored in `Config/finetuned_model.txt`
  - Falls back to base model if fine-tuned model not found
  - JSON response format for structured output

### Project Structure
```
LogicGPT/
├── LogicGPTApp.swift      # App entry point & lifecycle
├── ContentView.swift               # Main UI view (premium DAW plugin-style)
├── AppState.swift                  # Observable state management
├── DeepgramManager.swift           # Speech-to-text service
├── CommandParser.swift             # Fallback regex-based parsing
├── UnifiedIntentEngine.swift       # GPT-powered intent parsing engine
├── LogicController.swift           # Logic Pro control execution
├── LogicKeybindingManager.swift    # Key binding management
├── ConfigLoader.swift              # Configuration loading
├── Models/
│   ├── LogicAction.swift           # Command action enum (30+ cases)
│   ├── UnifiedIntent.swift         # Intent response models
│   └── UnifiedIntentEngine.swift   # Intent engine models
├── Prompts/
│   └── UnifiedEnginePrompt.swift   # System prompt for GPT model
├── UI/
│   ├── PluginColors.swift          # Color palette and gradients
│   └── PluginComponents.swift      # Reusable UI components
├── Config.plist                    # API keys (Deepgram, OpenAI)
├── Info.plist                      # App metadata & permissions
└── LogicGPT.entitlements  # App capabilities
```

---

## Architecture

### High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        LogicGPT App                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│  ┌──────────────────┐         ┌──────────────────┐             │
│  │   ContentView     │────────▶│    AppState       │             │
│  │ (Premium DAW UI)  │◀────────│  (Observable)    │             │
│  │                  │         │                   │             │
│  │ • Voice/Typed    │         │ • Status          │             │
│  │ • Execute Toggle │         │ • Transcript      │             │
│  │ • Status LED     │         │ • Intent Response │             │
│  │ • Instructions   │         │ • Instructions   │             │
│  └──────┬───────────┘         └──────┬───────────┘             │
│         │                             │                          │
│         │                             │                          │
│  ┌──────▼──────────┐    ┌─────────────▼──────────┐              │
│  │DeepgramManager  │    │ UnifiedIntentEngine    │              │
│  │                 │    │                       │              │
│  │ • Audio Capture │    │ • GPT-3.5-Turbo API   │              │
│  │ • WebSocket     │    │ • Fine-tuned Model    │              │
│  │ • Streaming     │    │ • Intent Parsing      │              │
│  └──────┬──────────┘    │ • Instruction Gen     │              │
│         │               │ • Clarification        │              │
│         │               └───────────┬────────────┘              │
│         │                          │                            │
│         │               ┌───────────▼────────────┐              │
│         │               │   CommandParser        │              │
│         │               │   (Fallback)           │              │
│         │               │                        │              │
│         │               │ • Regex Patterns       │              │
│         │               │ • Basic Commands       │              │
│         │               └───────────┬────────────┘              │
│         │                          │                            │
│         └──────────────┬───────────┘                            │
│                        │                                        │
│                 ┌──────▼──────────┐                            │
│                 │ LogicController │                            │
│                 │                 │                            │
│                 │ • CGEvent      │                            │
│                 │ • Key Bindings │                            │
│                 │ • Activation   │                            │
│                 │ • Track Nav    │                            │
│                 └─────────────────┘                            │
│                                                                   │
└───────────────────────────┬───────────────────────────────────┘
                            │
                            ▼
                    ┌───────────────┐
                    │  Logic Pro X  │
                    └───────────────┘
```

### Design Patterns

1. **Singleton Pattern**: All managers use singleton pattern (`shared` instance)
   - `DeepgramManager.shared`
   - `LogicController.shared`
   - `CommandParser.shared`
   - `ConfigLoader.shared`
   - `LogicKeybindingManager.shared`

2. **Observable Pattern**: `AppState` uses `@Published` properties with Combine
   - State changes automatically update UI
   - Thread-safe updates via `DispatchQueue.main.async`

3. **Command Pattern**: `LogicAction` enum represents commands
   - Type-safe command representation
   - Extensible for new commands

4. **Strategy Pattern**: `CommandParser` uses multiple parsing strategies
   - Direct mapping for simple commands
   - Fuzzy matching for variations
   - Regex pattern matching for complex commands

---

## Component Breakdown

### 1. LogicGPTApp.swift
**Purpose**: Application entry point and lifecycle management

**Key Responsibilities**:
- Initialize SwiftUI app
- Configure window behavior
- Ensure app can become key window (critical for keyboard input)
- Handle app activation events

**Key Code**:
```swift
@main
struct LogicGPTApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    // ...
}
```

**Important Notes**:
- Uses `AppDelegate` to force app activation
- Window must be key for keyboard input to work
- Sets activation policy to `.regular` (shows in Dock)

---

### 2. ContentView.swift
**Purpose**: Premium DAW plugin-style user interface

**Key Features**:
- **Premium Design**: Dark theme with neon accent colors (cyan, purple, amber)
- **Dual Input Modes**: Voice and Typed with seamless switching
- **Execute Toggle**: ON/OFF toggle for execution mode (execute vs instructions only)
- **Status LED**: Real-time visual status indicator (idle, listening, processing, executing, error)
- **Command Engine Panel**: Input field with glowing focus effect
- **Command Interpretation Panel**: Shows parsed command with icon and category color
- **Instructions Display**: Expandable text area for step-by-step instructions
- **Clear Button**: Resets command interpretation state
- **Error Display**: Prominent error messages with icons
- **Clarification UI**: Special interface for follow-up questions

**State Management**:
- Uses `@StateObject` for `AppState`
- Uses `@FocusState` for text field focus
- Uses `@State` for local UI state
- Uses `@Namespace` for matched geometry effects

**Key Functions**:
- `toggleListening()`: Start/stop voice capture
- `processInput()`: Process typed commands via Unified Intent Engine
- `processClarificationInput()`: Handle clarification responses
- `handleIntentResponse()`: Process UnifiedIntentResponse and execute if enabled
- `convertIntentToLogicAction()`: Convert intent to LogicAction for execution
- `activateAppAndFocus()`: Ensure window is key and focused
- `handleModeChange()`: Switch between voice/typed modes

**UI Components** (from PluginComponents.swift):
- `PluginToggle`: Glassy toggle switch for mode selection
- `StatusLED`: Pulsing status indicator with color coding
- `TransportButton`: Circular button with neon glow effect
- `CommandCard`: Command display with icon and category color
- `GlowingTextField`: Text input with focus glow effect
- `PluginPanel`: Container with glassmorphism styling

**Color System** (from PluginColors.swift):
- Category colors: Transport (cyan), Editing (orange), Effects (purple), Processing (amber)
- Status colors: Idle (gray), Listening (magenta), Processing (cyan), Error (red)
- Text colors: Primary, Secondary, Tertiary with proper contrast
- Background gradients: Plugin background, panel, card, elevated surfaces

---

### 3. AppState.swift
**Purpose**: Centralized observable state management

**Published Properties**:
```swift
@Published var isListening: Bool
@Published var currentTranscript: String
@Published var systemStatus: SystemStatus
@Published var errorMessage: String?
@Published var lastAction: LogicAction?
@Published var canUndo: Bool
@Published var inputMode: InputMode
@Published var isExecuteEnabled: Bool          // Execute toggle state
@Published var currentInstructions: String?    // Generated instructions
@Published var clarificationQuestion: String?  // Clarification prompt
@Published var lastUserCommand: String?        // Last command for context
@Published var currentIntentResponse: UnifiedIntentResponse?  // Current parsed intent
@Published var hasBlockingBindingFailure: Bool // Permission/binding errors
```

**State Machine**:
```
idle → listening → processing → executing → idle
  ↓                                    ↓
error ←───────────────────────────────┘
```

**Thread Safety**:
- All state updates use `DispatchQueue.main.async`
- Ensures UI updates happen on main thread

**Key Methods**:
- `updateTranscript(_:)`: Update transcript text
- `setStatus(_:)`: Change system status
- `setError(_:)`: Set error state and message
- `setLastAction(_:)`: Track last executed action
- `clearLastAction()`: Clear undo state
- `setIntentResponse(_:)`: Set UnifiedIntentResponse and handle clarification
- `clearCommandInterpretation()`: Clear intent response, instructions, and errors
- `clearClarificationState()`: Clear clarification question
- `toggleExecute()`: Toggle execution mode

---

### 4. DeepgramManager.swift
**Purpose**: Real-time speech-to-text via Deepgram streaming API

**Architecture**:
```
Audio Input → AVAudioEngine → Format Conversion → WebSocket → Deepgram
                                                                    ↓
                                                            Transcript ←
```

**Key Components**:

#### Audio Capture
- Uses `AVAudioEngine` for microphone input
- Captures at native sample rate
- Converts to Deepgram format: 16kHz, mono, 16-bit PCM
- Uses `AVAudioConverter` if format conversion needed

#### WebSocket Connection
- Connects to `wss://api.deepgram.com/v1/listen`
- Sends audio as binary data
- Receives JSON transcripts
- Handles connection lifecycle

#### Message Handling
- **Interim Results**: Show live transcription
- **Final Results**: Process for commands
- **Error Messages**: Display to user

**Key Methods**:
- `startListening(appState:)`: Begin voice capture
- `stopListening()`: Stop capture and disconnect
- `connectToDeepgram(apiKey:)`: Establish WebSocket
- `startAudioCapture()`: Initialize audio engine
- `processFinalTranscript(_:)`: Parse final transcript for commands

**Configuration**:
- Model: `nova-2` (latest Deepgram model)
- Language: `en` (English)
- Sample Rate: `16000` Hz
- Channels: `1` (mono)
- Encoding: `linear16` (16-bit PCM)
- Punctuation: `true`
- Interim Results: `true`

---

### 5. UnifiedIntentEngine.swift
**Purpose**: GPT-powered natural language intent parsing and instruction generation

**Architecture**:
- Uses OpenAI GPT-3.5-Turbo API (fine-tuned model preferred)
- Structured JSON response format
- Handles clarification requests
- Generates step-by-step instructions for complex commands

**Key Features**:
- **Fine-Tuned Model**: Custom GPT-3.5-Turbo model trained on 330+ examples
  - Fine-tuning was performed on gpt-3.5-turbo due to OpenAI fine-tuning availability constraints at the time; base fallback uses gpt-4o-mini for improved general reliability.
  - When no fine-tuned model is present, the system falls back to a modern general-purpose GPT model to prioritize instruction-following reliability and safe behavior.
- **Intent Classification**: Maps natural language to 30+ distinct intents
- **Instruction Generation**: Automatically creates actionable step-by-step instructions
- **Clarification System**: Asks follow-up questions for ambiguous commands
- **Manual-Only Mode**: Returns instructions without execution for non-automatable commands
- **Error Handling**: Retry logic for malformed JSON responses

**Response Structure**:
```swift
struct UnifiedIntentResponse {
    let action: IntentAction      // Intent + parameters
    let instructions: String      // Step-by-step instructions or clarification question
}
```

**Key Methods**:
- `parseIntent(input:lastUserCommand:completion:)`: Main parsing entry point
- `makeAPIRequest(...)`: Handles API communication with retry logic
- `extractJSON(from:)`: Extracts JSON from markdown code blocks

**Model Configuration**:
- Base model: `gpt-4o-mini`
- Fine-tuned model: Loaded from `Config/finetuned_model.txt`
- Temperature: 0.5
- Max tokens: 500
- Response format: JSON object

### 6. CommandParser.swift
**Purpose**: Fallback regex-based parsing for basic commands (used when OpenAI API unavailable)

**Parsing Strategy** (in order):

1. **Direct Mapping**: Exact string match
   ```swift
   "play" → .play
   "stop" → .stop
   "record" → .record
   ```

2. **Fuzzy Matching**: Substring match
   ```swift
   "please play" → .play (contains "play")
   ```

3. **Pattern Matching**: Regex patterns
   ```swift
   "mute track 1" → .mute(track: 1)
   "solo track 5" → .solo(track: 5)
   ```

**Supported Patterns**:
- `(?:mute|silence)\s+track\s+(\d+)` → Mute track N
- `unmute\s+track\s+(\d+)` → Unmute track N
- `solo\s+track\s+(\d+)` → Solo track N
- `unsolo\s+track\s+(\d+)` → Unsolo track N
- `set\s+volume\s+(?:of\s+)?track\s+(\d+)\s+to\s+(\d+(?:\.\d+)?)` → Set volume

**Command Aliases**:
- Play: "play", "start", "begin"
- Stop: "stop", "pause"
- Record: "record", "rec"

**Key Methods**:
- `parseCommand(from:)`: Parse single command
- `parseCommands(from:)`: Parse multiple commands (sentence splitting)

**Note**: This is a fallback parser. The primary parsing is done by `UnifiedIntentEngine`.

---

### 7. LogicController.swift
**Purpose**: Execute commands by injecting HID-level keyboard events into Logic Pro

**Core Architecture**:

#### Activation Flow
1. Find Logic Pro using exact bundle ID: `"com.apple.logic10"`
2. Activate using `NSWorkspace.activate()` with `.activateIgnoringOtherApps` only
3. Wait 300ms for stabilization (critical for Logic Pro to accept HID events)
4. Verify Logic Pro is frontmost application

#### Key Injection Flow
1. Get key binding from `LogicKeybindingManager` (with isDefault tracking)
2. Create `CGEvent` with key code and modifiers using `CGEventSource(stateID: .hidSystemState)`
3. Post to `.cghidEventTap` (HID-level event tap)
4. Wait 30ms between key down and key up

**Key Methods**:
- `execute(_:appState:)`: Main execution entry point
- `sendHIDKey(_:modifiers:)`: Send single HID-level keystroke
- `focusLogic()`: Activate Logic Pro with verification
- `selectTrack(_:appState:)`: Select track using key bindings
- `executeMute(track:appState:)`: Execute mute command sequence
- `executeSolo(track:appState:)`: Execute solo command sequence
- `undo(appState:)`: Undo last action
- `checkLogicProRunning()`: Verify Logic Pro is running
- `verifyPermissions()`: Check if Accessibility/Input Monitoring permissions are granted

**Helper Functions**:

**sendHIDKey(_:modifiers:)**:
- Verifies Logic Pro window is key before EVERY HID event (via `verifyLogicProIsKey()`)
- Releases all modifiers BEFORE sending key (via `releaseAllModifiers()`)
- Waits 20ms after modifier release
- Creates CGEvent with HID system state source
- Posts to `.cghidEventTap` (HID-level event tap)
- 30ms delay between key down and key up
- Releases all modifiers AFTER sending key (if modifiers were used)
- Waits 20ms after post-key modifier release
- Logs key code and modifiers for debugging

**releaseAllModifiers()**:
- Explicitly releases all modifier keys (Command, Shift, Option, Control)
- Prevents modifiers from "sticking" and affecting subsequent key presses
- Releases both left and right variants of Shift, Option, and Control
- Used before and after HID key events for modifier safety

**verifyLogicProIsKey()**:
- Verifies Logic Pro is frontmost application
- Checks bundle identifier matches "com.apple.logic10"
- Verifies Logic Pro exists in running applications
- Returns Bool indicating if window is key and ready for HID events
- Called before EVERY HID event to ensure proper delivery

**preFlightModifierFlush()**:
- Performs modifier flush before starting track-related actions
- Releases all modifiers
- Waits 80ms delay
- Verifies Logic Pro window is key
- Returns Bool for success/failure

**focusLogic()**:
- Finds Logic Pro using exact bundle ID `"com.apple.logic10"`
- Activates with `.activateIgnoringOtherApps` only
- Waits 300ms for Logic Pro to become active
- Verifies Logic Pro is frontmost application
- Logs activation status and PID

**selectTrackRelative(_:appState:)**:
- Uses relative navigation (Previous/Next Track commands) instead of direct track selection
- Requires user to have "Select Previous Track" and "Select Next Track" bound in Logic Pro
- Normalizes to Track 1 by sending "Select Previous Track" repeatedly (max 10 times)
- Navigates to target track by sending "Select Next Track" (targetTrack - 1) times
- Verifies window is key before each navigation press
- Uses 80ms delay between each navigation press
- Waits 300ms + 150ms stabilization delay after navigation completes
- Performs pre-flight and post-flight modifier flushes
- Returns Bool for success/failure

**executeMute(track:appState:)** and **executeSolo(track:appState:)**:
- Calls `focusLogic()` to activate Logic Pro
- Calls `selectTrack()` to select the track
- Gets mute/solo binding from LogicKeybindingManager
- Checks if binding is missing (shows warning if default)
- Sends mute/solo key via HID

**Command Execution**:

**Simple Commands** (Play, Stop, Record, Undo):
```swift
case .play, .stop:
    focusLogic()  // Activate with 300ms delay
    guard let binding = keybindingManager.getPlayBinding() else { return }
    if keybindingManager.isBindingMissing(for: "play") {
        // Show warning if using default
    }
    sendHIDKey(binding.keyCode, modifiers: binding.modifiers)
```

**Track Commands** (Mute, Solo):
```swift
case .mute(let track):
    executeMute(track: track, appState: appState)
    // Which calls:
    // 1. focusLogic() - activates Logic Pro, waits 300ms
    // 2. preFlightModifierFlush() - releases modifiers, verifies window is key
    // 3. selectTrackRelative() - relative navigation to track:
    //    a. Normalizes to Track 1 (Previous Track × 10, 80ms between)
    //    b. Navigates to target (Next Track × (target-1), 80ms between)
    //    c. Waits 300ms + 150ms stabilization
    //    d. Post-flight modifier flush
    // 4. Additional modifier flush (80ms delay)
    // 5. verifyLogicProIsKey() - verifies window is key
    // 6. sendHIDKey() - sends mute key with modifier safety
    // 7. Post-mute modifier flush
```

**Critical Implementation Details**:
- Uses `CGEventSource(stateID: .hidSystemState)` for DAW compatibility
- Posts to `.cghidEventTap` (HID-level event tap, required for Logic Pro)
- **Modifier Safety**:
  - Releases all modifiers before and after every HID event
  - Pre-flight modifier flush before track navigation
  - Post-flight modifier flush after track navigation
  - Prevents modifier keys from "sticking"
- **Window Verification**:
  - Verifies Logic Pro window is key before EVERY HID event
  - Checks bundle identifier and running applications
  - Retries activation if window is not key
- **Timing delays** (using `usleep()` for microsecond precision):
  - 300ms delay after app activation (critical for Logic Pro)
  - 80ms delay between track navigation presses (reliable under load)
  - 300ms + 150ms stabilization delay after track navigation completes
  - 20ms delay after modifier release (before/after keys)
  - 30ms delay between key down and key up
- **Track Navigation**:
  - Uses relative navigation (Previous/Next Track) instead of direct selection
  - Normalizes to Track 1 first, then navigates to target
  - Requires user to bind "Select Previous Track" and "Select Next Track" in Logic Pro
  - No defaults for relative navigation commands (must be user-bound)
- Uses exact bundle ID `"com.apple.logic10"` (not partial match)
- Only uses `.activateIgnoringOtherApps` (no `.activateAllWindows`)
- Verifies Logic Pro is frontmost after activation
- Checks for missing key bindings and shows warnings
- Enhanced logging for debugging HID events and navigation

---

### 8. LogicKeybindingManager.swift
**Purpose**: Dynamically load and manage Logic Pro keyboard shortcuts with source tracking

**Key Features**:
- Reads from `~/Library/Preferences/com.apple.logic10.plist`
- Parses `KeyCommands` dictionary
- Tracks binding source (user preferences vs defaults)
- Falls back to defaults if preferences unavailable
- Supports custom user key bindings
- Provides human-readable command names for error messages

**Keybinding Struct**:
```swift
struct Keybinding {
    let keyCode: CGKeyCode
    let modifiers: CGEventFlags
    let isDefault: Bool  // Tracks if binding came from user prefs or default
}
```

**Preference File Structure**:
```xml
<dict>
    <key>KeyCommands</key>
    <dict>
        <key>920</key>  <!-- Command ID -->
        <dict>
            <key>Key</key>
            <integer>49</integer>  <!-- Key code (spacebar) -->
            <key>Modifier</key>
            <integer>0</integer>  <!-- Modifier flags -->
        </dict>
    </dict>
</dict>
```

**Command ID Mapping**:
- `920`: Play/Stop
- `7`: Record
- `934`: Mute Selected Tracks
- `902`: Solo Selected Tracks
- `960`: Undo
- `1001-1009`: Select Track 1-9 (direct selection, used for reference)
- **Relative Navigation**: Previous/Next Track commands searched dynamically (no fixed IDs)
  - Searches command ID ranges: 1010-1050, 2000-2050, 3000-3050
  - First match in range = Previous Track
  - Second match in range = Next Track
  - **No defaults** - user must bind these commands in Logic Pro

**Modifier Encoding**:
- `1`: Command (⌘)
- `2`: Shift (⇧)
- `4`: Option (⌥)
- `8`: Control (⌃)
- Combinations are additive (e.g., `5` = Command + Option)

**Key Methods**:
- `loadKeybindings()`: Load from preferences, track source
- `parseKeyCommands(_:)`: Parse KeyCommands dictionary, mark as user bindings
- `isBindingMissing(for:)`: Check if binding came from user prefs or default
- `getCommandName(for:)`: Get human-readable command name for error messages
- `getPlayBinding() -> Keybinding?`: Get play/stop binding
- `getRecordBinding() -> Keybinding?`: Get record binding
- `getMuteBinding() -> Keybinding?`: Get mute binding
- `getSoloBinding() -> Keybinding?`: Get solo binding
- `getUndoBinding() -> Keybinding?`: Get undo binding
- `getTrackSelectionBinding(track:) -> Keybinding?`: Get direct track selection binding (1-9, for reference)
- `getPreviousTrackBinding() -> Keybinding?`: Get "Select Previous Track" binding (user-defined only, no defaults)
- `getNextTrackBinding() -> Keybinding?`: Get "Select Next Track" binding (user-defined only, no defaults)
- `findBindingByCommandName(_:)`: Search KeyCommands by name variations (internal helper)
- `reload()`: Reload from preferences

**Binding Source Tracking**:
- `userPrefsBindings: Set<String>`: Tracks which commands were found in user preferences
- Bindings from user prefs: `isDefault: false`
- Bindings from defaults: `isDefault: true`
- `isBindingMissing(for:)` returns `true` if command not in `userPrefsBindings`

**Fallback Defaults**:
If preferences unavailable, uses Logic Pro defaults:
- Play: Spacebar (49)
- Record: R (15)
- Mute: M (46)
- Solo: S (1)
- Undo: Cmd+Z (6 + Command)
- Track Selection (Direct): Cmd+1-9 (for reference, not used in navigation)
- **Relative Navigation**: No defaults - user must bind "Select Previous Track" and "Select Next Track" in Logic Pro

**Error Handling**:
- When `isBindingMissing(for:)` returns `true`, shows warning:
  - "Your [command name] shortcut is not mapped in Logic Pro. Voice control requires this command to have a keybinding."
- Uses `getCommandName(for:)` to provide human-readable names:
  - "play" → "Play/Stop"
  - "mute" → "Mute Selected Tracks"
  - "selectTrack1" → "Select Track 1"

---

### 9. LogicAction.swift
**Purpose**: Type-safe representation of Logic Pro commands

**Enum Cases** (30+ total):
```swift
enum LogicAction: Equatable {
    // Transport
    case play
    case stop
    case record
    case undo
    
    // Track Control
    case mute(track: Int)
    case unmute(track: Int)
    case solo(track: Int)
    case unsolo(track: Int)
    case setVolume(track: Int, level: Float)
    case selectNextTrack
    case selectPreviousTrack
    
    // Effects (with parameters)
    case applyReverb(parameters: [String: String]?)
    case applyEQ(parameters: [String: String]?)
    case applyCompression(parameters: [String: String]?)
    case applyDelay(parameters: [String: String]?)
    case applySaturation(parameters: [String: String]?)
    case applyChorus(parameters: [String: String]?)
    case applyModulation(parameters: [String: String]?)
    case applyWidening(parameters: [String: String]?)
    
    // Filtering
    case applyLowpassFilter(parameters: [String: String]?)
    case applyHighpassFilter(parameters: [String: String]?)
    
    // Panning & Stereo
    case adjustPan(parameters: [String: String]?)
    case adjustStereoWidth(parameters: [String: String]?)
    
    // Processing
    case enhanceTransients(parameters: [String: String]?)
    case quantize(parameters: [String: String]?)
    case quantizeRegion(parameters: [String: String]?)
    case adjustVolume(parameters: [String: String]?)
    case noiseReduction(parameters: [String: String]?)
    case timeStretch(parameters: [String: String]?)
    
    // Automation
    case automateEffect(parameters: [String: String]?)
    
    // Multi-effect
    case multiEffect(parameters: [String: String]?)
    
    // Special
    case clarify
    case manualOnly
}
```

**Properties**:
- `description`: Human-readable string representation

**Usage**:
- Created by `UnifiedIntentEngine` (primary) or `CommandParser` (fallback)
- Converted from `UnifiedIntentResponse` in `ContentView.convertIntentToLogicAction()`
- Executed by `LogicController`
- Tracked in `AppState` for undo

---

### 10. ConfigLoader.swift
**Purpose**: Load configuration from `Config.plist` and model configuration

**Configuration**:
- `DeepgramAPIKey`: API key for Deepgram speech recognition service
- `OpenAIAPIKey`: API key for OpenAI GPT-3.5-Turbo API

**Loading Strategy**:
1. Try `Bundle.main` (app bundle)
2. Try source directory (development)
3. Try executable directory (SwiftPM builds)
4. Try Resources subdirectory
5. Try project root relative paths

**Key Methods**:
- `getDeepgramAPIKey()`: Get Deepgram API key
- `getOpenAIAPIKey()`: Get OpenAI API key
- `validateConfig()`: Validate Deepgram configuration exists
- `validateOpenAIConfig()`: Validate OpenAI configuration exists
- `getFinetunedModelName()`: Load fine-tuned model ID from `Config/finetuned_model.txt`
  - Returns model ID string if file exists
  - Returns nil if file not found (falls back to base model)
  - **Note**: Specific fine-tuned model IDs are omitted from the public repository to avoid leaking account-specific resources

### 11. UnifiedEnginePrompt.swift
**Purpose**: System prompt for GPT-3.5-Turbo fine-tuned model

**Key Features**:
- **Locked Prompt**: Never user-updatable or stored in config
- **Mode-Agnostic**: Works for both execute and explain modes
- **Structured Output**: Enforces JSON response format
- **Intent Classification**: Maps natural language to 30+ intents
- **Instruction Generation**: Generates actionable step-by-step instructions
- **Clarification Handling**: Detects ambiguous commands and requests clarification

**Prompt Structure**:
- System message defining engine behavior
- Intent definitions with parameters
- Instruction format requirements
- Clarification guidelines
- Error handling rules

**Response Format**:
```json
{
  "action": {
    "intent": "apply_reverb",
    "target": "selected_track",
    "parameters": {"amount": "medium"}
  },
  "instructions": "To add reverb:\n1. Select the track.\n2. Add Reverb plugin..."
}
```

### 12. PluginColors.swift
**Purpose**: Color palette and gradient definitions for premium DAW plugin-style UI

**Color Categories**:
- **Status Colors**: Idle, Listening, Processing, Executing, Error
- **Category Colors**: Transport (cyan), Editing (orange), Effects (purple), Processing (amber)
- **Text Colors**: Primary, Secondary, Tertiary with proper contrast
- **Background Colors**: Plugin background, panel, card, elevated surfaces
- **Neon Accents**: Cyan, Purple, Magenta, Amber for highlights

**Gradients**:
- Plugin background gradient
- Panel overlays
- Button highlights
- Status indicators

### 13. PluginComponents.swift
**Purpose**: Reusable UI components for premium DAW plugin-style interface

**Components**:
- **PluginToggle**: Glassy toggle switch with accent colors
- **StatusLED**: Pulsing status indicator with color coding
- **TransportButton**: Circular button with neon glow effect
- **CommandCard**: Command display with icon and category color
- **GlowingTextField**: Text input with focus glow effect (no focus ring)
- **PluginPanel**: Container with glassmorphism styling
- **TextFieldNoFocusRing**: Custom NSTextField wrapper that disables macOS focus ring

**Design Principles**:
- Dark theme with neon accents
- Glassmorphism effects
- Smooth animations
- Professional audio software aesthetics

---

## Data Flow

### Voice Command Flow

```
1. User speaks → Microphone
2. AVAudioEngine captures audio
3. Audio converted to 16kHz mono PCM
4. Audio sent via WebSocket to Deepgram
5. Deepgram returns transcript (interim/final)
6. Transcript displayed in UI (interim results shown live)
7. Final transcript → UnifiedIntentEngine.parseIntent()
8. UnifiedIntentEngine:
   a. Checks OpenAI API key
   b. Builds conversation context with system prompt
   c. Sends request to GPT-based model (fine-tuned when available, otherwise base fallback)
   d. Receives structured JSON response
   e. Parses UnifiedIntentResponse (intent + instructions)
   f. Handles clarification requests if needed
9. UnifiedIntentResponse → AppState.setIntentResponse()
10. ContentView.handleIntentResponse():
    a. If clarification needed: Shows clarification UI
    b. If manual_only: Shows instructions only (no execution)
    c. If execute enabled: Converts intent to LogicAction
    d. If execute disabled: Shows instructions only
11. LogicAction → LogicController.execute()
12. LogicController:
    a. Verifies Logic Pro is running (if execute enabled)
    b. Verifies permissions (Accessibility/Input Monitoring)
    c. Activates Logic Pro (focusLogic) with exact bundle ID "com.apple.logic10"
    d. Waits 300ms for Logic Pro to become active
    e. Verifies Logic Pro is frontmost
    f. For track commands: Performs pre-flight modifier flush
    g. For track commands: Uses relative navigation (selectTrackRelative):
       - Normalizes to Track 1 (Previous Track × 10, 80ms between)
       - Navigates to target (Next Track × (target-1), 80ms between)
       - Waits 300ms + 150ms stabilization
       - Post-flight modifier flush
    h. Gets key binding from LogicKeybindingManager (checks if default)
    i. Shows warning if binding is missing from user preferences
    j. Verifies Logic Pro window is key before EVERY HID event
    k. Releases all modifiers before sending key
    l. Sends HID-level CGEvent keyboard event via .cghidEventTap
    m. Waits 30ms between key down/up
    n. Releases all modifiers after sending key (if modifiers used)
    o. For non-automatable commands: Shows error "I am unable to execute..."
13. Logic Pro receives HID keyboard event (if executed)
14. Action executed in Logic Pro (if executed)
15. AppState updated (status, lastAction, instructions)
16. UI reflects new state (command card, instructions, error messages)
```

### Typed Command Flow

```
1. User types command → GlowingTextField
2. User presses Enter (⌘↩) or clicks TransportButton
3. processInput() called
4. Text → UnifiedIntentEngine.parseIntent()
5. (Same as voice flow steps 8-16)
```

### Fallback Flow (OpenAI API Unavailable)

```
1. User input → CommandParser.parseCommand() (regex fallback)
2. CommandParser → LogicAction (basic commands only)
3. LogicAction → LogicController.execute()
4. (Same execution flow as above)
```

### Undo Flow

```
1. User clicks Undo button
2. LogicController.undo() called
3. Checks lastSuccessfulAction exists
4. Executes .undo action
5. Clears lastSuccessfulAction
6. AppState.canUndo = false
```

---

## Key Technologies & APIs

### CGEvent (CoreGraphics)
**Purpose**: Low-level HID keyboard event injection

**Key Concepts**:
- `CGKeyCode`: Virtual key code (e.g., 49 = spacebar)
- `CGEventFlags`: Modifier keys (Command, Shift, Option, Control)
- `CGEventSource`: Event source (`.hidSystemState` for DAW compatibility)
- `CGEventTap`: Event delivery mechanism (`.cghidEventTap` for HID-level injection)

**Why `.cghidEventTap`?**
- HID-level event injection for maximum compatibility with DAWs
- Direct hardware-level event posting
- Required for Logic Pro to reliably receive keyboard events
- More reliable than session-level event taps for DAW applications

**Event Posting Flow**:
1. Create `CGEventSource` with `stateID: .hidSystemState`
2. Create key down event with `keyboardEventSource:src, virtualKey:keyCode, keyDown:true`
3. Create key up event with `keyboardEventSource:src, virtualKey:keyCode, keyDown:false`
4. Apply modifiers to both events if needed
5. Post key down to `.cghidEventTap`
6. Wait 30ms
7. Post key up to `.cghidEventTap`

**Key Code Reference**:
- Spacebar: 49
- R: 15
- M: 46
- S: 1
- Z: 6
- 1-9: 18, 19, 20, 21, 23, 22, 26, 28, 25

### NSWorkspace
**Purpose**: Application management

**Key Methods**:
- `runningApplications`: Get all running apps
- `frontmostApplication`: Get currently frontmost app
- `activate(options:)`: Activate application
  - `.activateIgnoringOtherApps`: Force activation (used for Logic Pro)
  - Note: `.activateAllWindows` is NOT used (causes issues with Logic Pro)

**Logic Pro Activation**:
- Uses exact bundle ID: `"com.apple.logic10"` (not partial match)
- Only uses `.activateIgnoringOtherApps` option
- Verifies frontmost app after activation
- 300ms delay required for Logic Pro to accept HID events

### AVAudioEngine
**Purpose**: Audio capture and processing

**Key Components**:
- `AVAudioEngine`: Audio processing engine
- `AVAudioNode`: Audio processing nodes
- `AVAudioFormat`: Audio format specification
- `AVAudioConverter`: Format conversion

**Audio Format**:
- Input: Native microphone format (varies)
- Output: 16kHz, mono, 16-bit PCM (Deepgram requirement)

### URLSessionWebSocketTask
**Purpose**: WebSocket communication with Deepgram

**Key Methods**:
- `webSocketTask(with:)`: Create WebSocket task
- `send(_:)`: Send message (string or data)
- `receive(completionHandler:)`: Receive message
- `cancel(with:reason:)`: Close connection

**Message Types**:
- `.string(String)`: Text messages (JSON)
- `.data(Data)`: Binary messages (audio)

### SwiftUI
**Purpose**: Modern declarative UI

**Key Features Used**:
- `@StateObject`: Observable object ownership
- `@Published`: Reactive property publishing
- `@State`: Local component state
- `@FocusState`: Text field focus management
- `ObservableObject`: Combine integration

---

## Configuration

### Config.plist
**Location**: `LogicGPT/Config.plist`

**Structure**:
```xml
<dict>
    <key>DeepgramAPIKey</key>
    <string>YOUR_DEEPGRAM_API_KEY_HERE</string>
    <key>OpenAIAPIKey</key>
    <string>YOUR_OPENAI_API_KEY_HERE</string>
</dict>
```

**Setup**:
1. Get Deepgram API key from [Deepgram](https://www.deepgram.com/)
2. Get OpenAI API key from [OpenAI](https://platform.openai.com/)
3. Replace placeholders with actual keys
4. Ensure file is included in app bundle

**Note**: Both API keys are required for full functionality:
- Deepgram: Required for voice input mode
- OpenAI: Required for Unified Intent Engine (natural language understanding)

### Info.plist
**Purpose**: App metadata and permission descriptions

**Key Entries**:
- `NSMicrophoneUsageDescription`: Microphone permission
- `NSAppleEventsUsageDescription`: Apple Events permission
- `NSInputMonitoringUsageDescription`: Input monitoring permission
- `CFBundleIdentifier`: `com.logicgpt.app`

### LogicGPT.entitlements
**Purpose**: App capabilities

**Key Entries**:
- `com.apple.security.device.microphone`: Microphone access
- `com.apple.security.app-sandbox`: `false` (required for CGEvent)
- `com.apple.security.network.client`: Network access (for APIs)

**Important**: App is NOT sandboxed. This is required for:
- CGEvent keyboard injection
- Reading Logic Pro preferences
- Input monitoring
- Network access to Deepgram and OpenAI APIs

---

## Permissions & Security

### Required Permissions

1. **Microphone** (`NSMicrophoneUsageDescription`)
   - Purpose: Capture voice input
   - Requested: Automatically on first use
   - Location: System Settings → Privacy & Security → Microphone

2. **Accessibility** (No explicit description, but required)
   - Purpose: Send keyboard events to Logic Pro
   - Location: System Settings → Privacy & Security → Accessibility
   - **Critical**: Must be enabled for CGEvent to work

3. **Input Monitoring** (`NSInputMonitoringUsageDescription`)
   - Purpose: Monitor keyboard input (required for CGEvent)
   - Location: System Settings → Privacy & Security → Input Monitoring
   - **Critical**: Must be enabled for CGEvent to work

### Permission Flow

1. App requests microphone on first use
2. User must manually enable Accessibility and Input Monitoring
3. App checks permissions on startup
4. If missing, shows error message

### Security Considerations

- **Not Sandboxed**: Required for CGEvent functionality
- **API Key Storage**: Stored in `Config.plist` (should be in `.gitignore`)
- **No Network Security**: Uses standard HTTPS/WSS
- **Local Only**: No data sent outside Deepgram API

---

## Development Setup

### Prerequisites
- macOS 13.0+ (Ventura)
- Xcode 15.0+
- Logic Pro X installed (for testing)
- Deepgram API key

### Build Steps

1. **Clone Repository**
   ```bash
   git clone <repository-url>
   cd LogicGPT
   ```

2. **Configure API Key**
   - Open `LogicGPT/Config.plist`
   - Replace `YOUR_DEEPGRAM_API_KEY_HERE` with actual key

3. **Open in Xcode**
   ```bash
   open LogicGPT.xcodeproj
   ```

4. **Build and Run**
   - Select "LogicGPT" scheme
   - Select "My Mac" as destination
   - Press `Cmd+R` to build and run

5. **Grant Permissions**
   - System Settings → Privacy & Security → Accessibility → Enable LogicGPT
   - System Settings → Privacy & Security → Input Monitoring → Enable LogicGPT
   - Restart app after granting permissions

### Project Structure

```
LogicGPT/
├── LogicGPT.xcodeproj/    # Xcode project
├── LogicGPT/               # Source code
│   ├── LogicGPTApp.swift
│   ├── ContentView.swift
│   ├── AppState.swift
│   ├── DeepgramManager.swift
│   ├── CommandParser.swift
│   ├── LogicController.swift
│   ├── LogicKeybindingManager.swift
│   ├── ConfigLoader.swift
│   ├── Models/
│   │   └── LogicAction.swift
│   ├── Config.plist
│   ├── Info.plist
│   └── LogicGPT.entitlements
├── BUILD_INSTRUCTIONS.md
├── RUN_INSTRUCTIONS.md
└── README.md
```

---

## Code Patterns & Conventions

### Naming Conventions
- **Classes**: PascalCase (e.g., `LogicController`)
- **Methods**: camelCase (e.g., `execute(_:appState:)`)
- **Properties**: camelCase (e.g., `isListening`)
- **Constants**: camelCase (e.g., `commandMappings`)
- **Enums**: PascalCase (e.g., `SystemStatus`)

### Error Handling
- Errors set via `AppState.setError(_:)`
- UI displays error messages
- No exceptions thrown (Swift error handling)

### Threading
- UI updates: `DispatchQueue.main.async`
- Audio processing: Background threads
- WebSocket: URLSession delegate queue

### State Management
- Centralized: `AppState` (ObservableObject)
- Local: `@State` in SwiftUI views
- Reactive: Combine `@Published` properties

### Singleton Pattern
```swift
class Manager {
    static let shared = Manager()
    private init() {}
}
```

### Dependency Injection
- Managers accessed via singletons
- `AppState` passed to methods that need it
- No constructor injection

---

## Future Considerations

### Potential Enhancements

1. **Command Automation**
   - Implement automation for currently instruction-only effects
   - Add support for more complex automation curves
   - Multi-track operations

2. **Natural Language Understanding**
   - Context awareness across multiple commands
   - Multi-step command sequences
   - Reference previous commands ("do that again", "undo that")

3. **UI Improvements**
   - Command history with undo/redo
   - Customizable UI themes
   - Visual feedback for executed actions
   - Command suggestions/autocomplete

4. **Reliability**
   - Retry logic for failed API calls
   - Connection recovery for WebSocket
   - Offline mode with cached responses
   - Better error recovery

5. **Performance**
   - Audio buffering optimization
   - Reduced API latency
   - Background processing
   - Response caching

6. **Advanced Features**
   - Track selection by name
   - Loop toggle, Metronome toggle
   - Zoom controls
   - Project navigation commands
   - Plugin management

### Technical Debt
- Many effects show instructions only (need automation implementation)
- No command history
- Limited error recovery for API failures
- Hard-coded command ID ranges in LogicKeybindingManager
- Fine-tuned model requires manual training and deployment

### Known Limitations
- Requires Logic Pro to be running (for EXECUTE mode)
- Requires manual permission setup (Accessibility and Input Monitoring)
- Requires OpenAI API key for full functionality (falls back to basic regex parsing)
- Limited to tracks 1-9 (relative navigation)
- No support for custom track names
- Many effects show instructions only (not yet automated):
  - Low-pass filter, High-pass filter
  - Pan adjustment, Stereo width
  - Delay, Saturation, Chorus, Modulation
  - Widening, Noise reduction, Time stretch
  - Effect automation, Multi-effect processing
- Track navigation requires user to bind "Select Previous Track" and "Select Next Track" in Logic Pro
- Fine-tuned model requires training dataset and OpenAI fine-tuning API access

### Recent Improvements (2024)
- **HID-Level Event Injection**: Switched from `.cgAnnotatedSessionEventTap` to `.cghidEventTap` for better DAW compatibility
- **Exact Bundle ID Matching**: Uses exact bundle ID `"com.apple.logic10"` instead of partial matching
- **Enhanced Activation**: 300ms activation delay with frontmost verification
- **Binding Source Tracking**: Tracks whether key bindings come from user preferences or defaults
- **Missing Binding Warnings**: Shows helpful warnings when user key bindings are missing
- **Enhanced Logging**: Comprehensive logging for debugging HID event delivery
- **Permission Verification**: Checks if Accessibility/Input Monitoring permissions are granted
- **Relative Track Navigation**: Switched from direct track selection (Cmd+1-9) to relative navigation (Previous/Next Track)
  - More reliable under load and with custom key bindings
  - Normalizes to Track 1 first, then navigates to target
  - Requires user to bind "Select Previous Track" and "Select Next Track" in Logic Pro
- **Modifier Safety System**: Comprehensive modifier key management
  - Releases all modifiers before and after every HID event
  - Pre-flight and post-flight modifier flushes for track navigation
  - Prevents modifier keys from "sticking" and affecting subsequent commands
- **Window Verification**: Verifies Logic Pro window is key before EVERY HID event
  - Ensures proper event delivery
  - Retries activation if window is not key
- **Precise Timing**: Uses `usleep()` for microsecond-precision delays
  - 80ms delays between track navigation presses (reliable under load)
  - 300ms + 150ms stabilization delay after track navigation
  - 20ms delays after modifier releases

---

## Troubleshooting

### Common Issues

**"Logic Pro is not running"**
- Ensure Logic Pro X is launched before using app
- Check `checkLogicProRunning()` implementation
- Verify bundle ID is exactly `"com.apple.logic10"`

**"Permission denied" errors**
- Verify Accessibility permission enabled in System Settings
- Verify Input Monitoring permission enabled in System Settings
- Restart app after granting permissions (required for permissions to take effect)
- Check console logs for permission warnings

**"Deepgram API key not configured"**
- Check `Config.plist` exists
- Verify API key is set (not placeholder)
- Ensure file is included in app bundle

**Commands not executing / HID events not working**
- **Check permissions first**: System Settings → Privacy & Security → Accessibility and Input Monitoring
- Check console logs for:
  - "Activating Logic Pro (PID: ...)"
  - "SUCCESS: Logic Pro is now frontmost application" (or warning if not)
  - "Sending HID key: ..." messages
  - "HID key event sent successfully"
- Verify Logic Pro is actually frontmost when key is sent
- Check if key bindings are loaded correctly (see console output)
- Verify key bindings match your Logic Pro settings
- Try increasing activation delay if Logic Pro is slow to activate

**Audio not capturing**
- Verify microphone permission
- Check system audio settings
- Ensure no other app is using microphone

**Key bindings not working**
- Check console for "Using default keybind for: ..." messages
- Verify your Logic Pro key bindings in Logic Pro preferences
- Check if warnings appear about missing key bindings
- Ensure Logic Pro preferences file exists at `~/Library/Preferences/com.apple.logic10.plist`
- **For track commands**: Ensure "Select Previous Track" and "Select Next Track" are bound in Logic Pro > Key Commands
  - These commands are required for relative track navigation
  - No defaults are provided - user must bind these commands
  - Check console for "WARNING: 'Select Previous/Next Track' binding not found" messages

### Debugging HID Events

**Console Logging**:
The app logs detailed information about HID event delivery:
- Activation status and PID
- Frontmost app verification
- Key codes and modifiers being sent
- Binding source (user vs default)
- Permission warnings

**Key Indicators**:
- ✅ "SUCCESS: Logic Pro is now frontmost application" - Activation working
- ✅ "SUCCESS: Logic Pro window is key and ready for HID events" - Window verification passed
- ⚠️ "WARNING: Logic Pro may not be frontmost" - Activation may have failed
- ⚠️ "WARNING: Logic Pro window is not key" - Window verification failed
- ⚠️ "WARNING: Permissions may be missing" - Check System Settings
- ✅ "HID key event sent successfully" - Event posted correctly
- ✅ "Released all modifier keys" - Modifier safety system active
- ✅ "Track navigation complete: Track X selected" - Relative navigation successful
- ⚠️ "WARNING: 'Select Previous/Next Track' binding not found" - User must bind these commands

---

## Additional Resources

- [Deepgram API Documentation](https://developers.deepgram.com/)
- [Logic Pro Global Commands](https://support.apple.com/guide/logicpro/global-commands-lgcp02bf31b6/mac)
- [CGEvent Documentation](https://developer.apple.com/documentation/coregraphics/cgevent)
- [SwiftUI Documentation](https://developer.apple.com/documentation/swiftui/)
- [AVFoundation Documentation](https://developer.apple.com/av-foundation/)

---

**Last Updated**: 2024-12-19
**Version**: 2.0
**Maintainer**: Development Team

---

## Change Log

### Version 2.0 (2024-12-19)
- **Unified Intent Engine**: GPT-3.5-Turbo powered natural language understanding
- **Fine-Tuned Model**: Custom-trained model on 330+ examples
- **Premium DAW UI**: Complete redesign with plugin-style interface
- **30+ Supported Intents**: Expanded from basic commands to comprehensive effect and automation support
- **Instruction Generation**: Automatic step-by-step instruction generation
- **Clarification System**: Handles ambiguous commands with follow-up questions
- **Execute/Explain Modes**: Toggle between execution and instruction-only modes
- **Clear Command State**: Reset command interpretation with single button
- **Enhanced Error Handling**: Better error messages and recovery
- **OpenAI Integration**: Full API integration with retry logic and JSON parsing

### Version 1.1 (2024-12-19)
- **Relative Track Navigation**: Switched from direct track selection to relative navigation using Previous/Next Track commands
- **Modifier Safety System**: Added comprehensive modifier key management to prevent "sticky" modifiers
- **Window Verification**: Added verification before every HID event to ensure proper delivery
- **Precise Timing**: Switched to `usleep()` for microsecond-precision delays
- **Enhanced Error Messages**: Improved error messages for missing key bindings, especially for relative navigation commands

### Version 1.0 (2024)
- Initial release with HID-level event injection
- Direct track selection support
- Deepgram streaming integration
- Adaptive key binding management
- Basic regex-based command parsing

