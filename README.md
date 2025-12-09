# LogicGPT

A macOS app that allows you to control Logic Pro using natural language commands. Features a premium DAW plugin-style UI with voice and typed input modes, powered by Deepgram speech recognition and a fine-tuned GPT-3.5-Turbo model for intent understanding.

## Assignment Submission Information

### Open-Source Code
**No open-source code was imported or used in this project.** All code, architecture, and implementation are original work.

### Implementation Overview

This application is a complete, original implementation of a voice-controlled DAW (Digital Audio Workstation) companion app. The following components were implemented from scratch:

#### Core Architecture
- **Unified Intent Engine**: Custom-built natural language processing system that uses a fine-tuned GPT-3.5-Turbo model to parse user commands into structured actions
- **Deepgram Integration**: Real-time speech-to-text implementation using Deepgram's WebSocket API for voice input
- **Logic Pro Integration**: Custom HID (Human Interface Device) event system that sends keyboard commands to Logic Pro using CoreGraphics CGEvent API
- **Keybinding Manager**: System that reads and validates Logic Pro's key bindings from macOS preferences to ensure commands execute correctly

#### User Interface
- **Premium DAW Plugin-Style UI**: Custom SwiftUI interface designed to match professional audio software aesthetics
- **Dual Input Modes**: Voice and typed command input with seamless mode switching
- **Real-time Feedback**: Live transcript display, command interpretation visualization, and step-by-step instruction rendering
- **State Management**: Observable state system for managing app lifecycle, permissions, and command execution flow

#### Natural Language Processing
- **Fine-Tuned Model**: Created and trained a custom GPT-3.5-Turbo model on 330+ examples of natural language DAW commands
- **Intent Classification**: System that maps natural language to 30+ distinct Logic Pro actions (play, stop, effects, automation, etc.)
- **Clarification System**: Handles ambiguous commands by asking follow-up questions
- **Instruction Generation**: Automatically generates step-by-step instructions for complex or non-automatable commands

#### Command Execution
- **Keyboard Event Injection**: Low-level keyboard event system that simulates key presses in Logic Pro
- **Permission Management**: Handles macOS Accessibility and Input Monitoring permissions required for system-level keyboard control
- **Logic Pro Activation**: Ensures Logic Pro is active and focused before executing commands
- **Error Handling**: Comprehensive error handling for missing permissions, invalid commands, and API failures

#### Data & Configuration
- **Config Management**: System for securely storing and loading API keys and configuration
- **Fine-Tuning Pipeline**: Python scripts for dataset preparation, model fine-tuning, and deployment
- **Training Dataset**: Curated dataset of 330+ natural language command examples with structured responses

### Technical Implementation Details

All code was written in Swift using:
- **SwiftUI** for the user interface
- **AppKit** for macOS integration
- **CoreGraphics** for keyboard event injection
- **URLSession** for API communication (Deepgram WebSocket, OpenAI REST)
- **Foundation** for data structures and JSON parsing

The application integrates with external APIs (Deepgram for speech recognition, OpenAI for language understanding) but all integration code, error handling, and business logic are original implementations.

## ⚠️ Important: Project Structure Change

**This project has been converted from a Swift Package to a proper macOS App bundle (`.app`).** This is required for the app to request macOS Accessibility and Input Monitoring permissions, which are necessary for sending keyboard events to Logic Pro.

**See [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) for detailed build and setup instructions.**

## Prerequisites

- macOS 13.0 or later
- Xcode 15.0 or later
- Logic Pro installed
- Deepgram API key
- OpenAI API key (for Unified Intent Engine)

## Quick Start

1. **Add your API keys:**
   
   **Option A: Config.plist (Recommended for app bundle)**
   - Open `LogicVoiceControl/Config.plist`
   - Replace `DeepgramAPIKey` with your actual Deepgram API key
   - Replace `OpenAIAPIKey` with your actual OpenAI API key
   - Save the file
   
   **Option B: .env file (For development/scripts)**
   - Create a `.env` file in the project root:
     ```bash
     echo "OPENAI_API_KEY=your-openai-key-here" > .env
     ```
   - The fine-tuning script will use this automatically
   - Note: The app still needs keys in `Config.plist` to run

2. **Open the project in Xcode:**
   ```bash
   open LogicVoiceControl.xcodeproj
   ```

3. **Build and run:**
   - Press `Cmd + R` to build and run
   - The app will launch with a premium DAW plugin-style interface

4. **Grant permissions:**
   - **Accessibility:** System Settings → Privacy & Security → Accessibility → Enable LogicGPT
   - **Input Monitoring:** System Settings → Privacy & Security → Input Monitoring → Enable LogicGPT
   - **Microphone:** The app will prompt you on first use (for voice mode)

## Fine-Tuning the Intent Engine

The app uses a fine-tuned GPT-3.5-Turbo model for natural language understanding. To create your own fine-tuned model:

1. **Prepare your dataset:**
   - Format: JSONL file with `{"messages": [...]}` format
   - See `model/finetune_dataset.jsonl` for examples

2. **Run the fine-tuning script:**
   ```bash
   python Scripts/finetune_gpt.py model/finetune_dataset.jsonl
   ```
   
   The script will:
   - Upload your dataset to OpenAI
   - Create a fine-tuning job
   - Monitor progress and save the model ID to `Config/finetuned_model.txt`

3. **Verify the model is loaded:**
   - The app automatically uses the fine-tuned model if `Config/finetuned_model.txt` exists
   - Falls back to base `gpt-3.5-turbo` if not found
   - Check console logs to see which model is being used
   - **Note:** This project includes a pre-trained fine-tuned model (`ft:gpt-3.5-turbo-0125:personal:logic-voice-control:CkeDdW7h`) trained on 330 examples

**Note:** The fine-tuning script requires an OpenAI API key. You can provide it via:
- `.env` file in project root (automatically loaded)
- Environment variable: `export OPENAI_API_KEY='your-key-here'`

The app itself uses the API key from `Config.plist` for runtime operation.

## Usage

### Interface Overview

The app features a premium DAW plugin-style interface with:
- **Dark theme** with neon accent colors (cyan, purple, amber)
- **Status LED** showing current system state (idle, listening, processing, executing)
- **Mode toggles** for Input Mode (VOICE/TYPED) and Execution Mode (EXECUTE/EXPLAIN)
- **Command engine panel** with glowing text input field
- **Output panel** showing command interpretation and instructions

### Using the App

1. **Make sure Logic Pro is running** (required for EXECUTE mode)
2. **Choose input mode:**
   - **VOICE**: Click "Start Listening" to use voice commands
   - **TYPED**: Type commands directly in the text field
3. **Choose execution mode:**
   - **EXECUTE**: Performs actions in Logic Pro (requires Logic Pro running)
   - **EXPLAIN**: Shows step-by-step instructions only (no execution)
4. **Enter commands:**
   - Basic: "play", "stop", "record"
   - Track control: "mute track 1", "unmute track 2"
   - Effects: "make the drums underwater", "add reverb"
   - Automation: "pan left slowly", "fade in the drums"
   - Multi-effect: "make it brighter and punchier"
   - And 30+ more supported intents

### Keyboard Shortcuts

- **⌘K**: Focus the command input field (typed mode)
- **⌘↩ (Command+Return)**: Submit the current command
- **Return/Enter**: Also submits the command (when field is focused)

### Voice Mode

- Click "Start Listening" to begin voice capture
- Speak your command clearly
- The app processes the final transcript automatically
- Click "Stop Listening" to pause voice capture

## Permissions

The app requires **three permissions** to function properly:

1. **Microphone** - For voice input (prompted automatically)
2. **Accessibility** - Required for sending keyboard events to Logic Pro
3. **Input Monitoring** - Required for CGEvent keyboard injection

**See [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) for detailed permission setup instructions.**

## Supported Intents

The Unified Intent Engine supports 30+ intents including:

- **Transport:** play, stop, record, undo
- **Track Control:** mute, solo, select next/previous track
- **Volume:** adjust_volume
- **Effects:** apply_reverb, apply_eq, apply_compression, apply_delay, apply_saturation
- **Modulation:** apply_chorus, apply_modulation, apply_widening
- **Filtering:** apply_lowpass_filter, apply_highpass_filter
- **Panning:** adjust_pan, adjust_stereo_width
- **Processing:** enhance_transients, quantize, noise_reduction, time_stretch
- **Automation:** automate_effect (unified automation for filter/volume/pan)
- **Multi-effect:** multi_effect (combines multiple effects in one command)

## Troubleshooting

### API Key Issues

- **"Deepgram API key not configured"**: 
  - Add your Deepgram API key to `LogicVoiceControl/Config.plist` under `DeepgramAPIKey`
  - Restart the app after adding the key

- **"OpenAI API key missing"**: 
  - Add your OpenAI API key to `LogicVoiceControl/Config.plist` under `OpenAIAPIKey`
  - Or create a `.env` file in the project root (for fine-tuning scripts)
  - The app requires the key in `Config.plist` to function

### Logic Pro Issues

- **"Logic Pro is not running"**: 
  - Open Logic Pro before using EXECUTE mode
  - This error only appears in EXECUTE mode (EXPLAIN mode works without Logic Pro)

### Permission Issues

- **Microphone not working**: 
  - Check System Settings > Privacy & Security > Microphone
  - Ensure LogicGPT has permission
  - Restart the app after granting permission

- **"Permission denied" or keyboard events not working**: 
  - Ensure **Accessibility** permission is enabled: System Settings → Privacy & Security → Accessibility
  - Ensure **Input Monitoring** permission is enabled: System Settings → Privacy & Security → Input Monitoring
  - **Quit and restart** the app after granting permissions
  - The app must be built and run at least once for it to appear in System Settings

### App Issues

- **App not found in System Settings**: 
  - Make sure you've built the app at least once in Xcode
  - The app must be run from Xcode or launched as a .app bundle

- **Fine-tuned model not loading**: 
  - Check that `Config/finetuned_model.txt` exists and contains a valid model ID
  - The file should be in the project root `Config/` directory
  - The app will fall back to base `gpt-3.5-turbo` if the file is not found
  - Check Xcode console logs to see which model is being used

- **Commands not being recognized**: 
  - Ensure you're using the fine-tuned model (check console logs)
  - Try commands from your training dataset
  - Check that OpenAI API key is valid and has sufficient credits

## Project Structure

This is a standard Xcode macOS App project:

```
LogicVoiceControl/
├── LogicVoiceControl.xcodeproj/    # Xcode project
├── LogicVoiceControl/              # Source files
│   ├── Models/                     # Data models (LogicAction, UnifiedIntent, etc.)
│   ├── Prompts/                    # System prompts for LLM
│   ├── UI/                         # UI components (PluginColors, PluginComponents)
│   ├── Config.plist                # API keys configuration
│   └── [Other Swift files]
├── Config/                         # Configuration files
│   └── finetuned_model.txt         # Fine-tuned model ID (auto-generated)
├── Scripts/                        # Utility scripts
│   └── finetune_gpt.py             # Fine-tuning automation script
├── model/                          # Fine-tuning dataset and tools
│   └── finetune_dataset.jsonl      # Training dataset (330 examples)
└── README.md                       # This file
```

For detailed build instructions, see [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md).

## Architecture

- **DeepgramManager**: Handles voice recognition via Deepgram WebSocket API
- **UnifiedIntentEngine**: GPT-3.5-Turbo fine-tuned model for intent parsing
- **LogicController**: Executes commands in Logic Pro via HID keyboard events
- **LogicKeybindingManager**: Reads and validates Logic Pro key bindings
- **AppState**: Centralized observable state management
- **ContentView**: Premium DAW plugin-style UI with SwiftUI

## Technology Stack

- **SwiftUI**: Modern declarative UI framework
- **Deepgram**: Real-time speech recognition
- **OpenAI GPT-3.5-Turbo**: Fine-tuned for intent classification
- **CoreGraphics/CGEvent**: Keyboard event injection
- **AppKit**: macOS integration and permissions

