# LogicGPT

A natural language assistant for Logic Pro that bridges typed and spoken commands with professional music production workflows. Built with Human-AI Interaction principles to keep creators in control.

## Overview

LogicGPT enables musicians and producers to control Logic Pro using natural language commands—either spoken or typed. The system interprets creative intent and translates it into DAW actions while maintaining transparency, allowing for clarification when needed, and keeping the human as the ultimate creative decision-maker.

**Built as part of Carnegie Mellon University's Human-AI Interaction course.**

## The Problem

Professional DAWs like Logic Pro have powerful capabilities, but they often require:
- Memorizing keyboard shortcuts or navigating complex menus
- Breaking creative flow to execute technical tasks
- Learning unintuitive workflows for common operations

LogicGPT addresses this by providing an intelligent interface that understands natural language commands like "make the drums punchier" or "fade in track 2 slowly" and translates them into precise DAW actions.

## System Flow

```
Voice/Text Input → Speech Recognition (Deepgram) → Intent Understanding (GPT) 
→ Command Execution (HID Events) → Logic Pro Action
```

1. **Input**: User speaks or types a command
2. **Speech Recognition**: Deepgram converts voice to text (if voice mode)
3. **Intent Parsing**: A GPT-based intent engine (fine-tuned when available) interprets the command and extracts structured intent
4. **Action Execution**: System sends keyboard events to Logic Pro via HID-level injection
5. **Feedback**: User sees interpreted command and can confirm, clarify, or cancel

## Human-AI Interaction Principles

### Ambiguity Handling
When a command is ambiguous (e.g., "make it brighter"), the system asks clarifying questions rather than making assumptions. This ensures the AI serves the user's intent, not its own interpretation.

### Transparency
All actions are visible to the user before execution. The system displays:
- What command was interpreted
- What action will be performed
- Step-by-step instructions for complex operations

### User Control & Override
- **Execute/Explain Toggle**: Users can preview instructions without executing
- **Cancellation**: Commands can be cancelled at any time
- **Manual Override**: System acknowledges when actions require manual steps
- **No Irreversible Actions**: The system never performs destructive operations without explicit confirmation

### Human as Creative Decision-Maker
The AI assists but never replaces creative judgment. Complex decisions like effect selection, automation curves, and mix adjustments always remain under user control, with the system providing guidance rather than automation.

## Tech Stack

- **SwiftUI**: Modern declarative UI framework for macOS
- **Deepgram**: Real-time speech recognition via WebSocket API
- **OpenAI (GPT family)**: Fine-tuned model for intent understanding and instruction generation
- **CoreGraphics/CGEvent**: Low-level HID keyboard event injection for DAW control
- **AppKit**: macOS integration, permissions, and system-level access

## Demo

🎥 **Full walkthrough (≈5 minutes)** demonstrating natural language commands
(typed and spoken), ambiguity handling, user override, and Human-AI Interaction
design principles.

[Watch demo video](https://youtu.be/nn-Gqurrey8)

**Timestamps:**
- 0:00–0:18 — Introduction & problem overview  
- 0:18–0:44 — Application UI/UX walkthrough  
- 0:44–3:01 — End-to-end usage: natural language commands in real production workflows  
- 3:01–3:22 — Pilot user study takeaways  
- 3:22–5:48 — End-to-end usage continued, highlighting Human-AI Interaction principles

## Setup & Requirements

### Prerequisites
- macOS 13.0 or later
- Xcode 15.0 or later
- Logic Pro installed and configured
- Deepgram API key ([get one here](https://deepgram.com))
- OpenAI API key ([get one here](https://platform.openai.com))

### Quick Start

1. **Clone the repository:**
   ```bash
   git clone <repository-url>
   cd LogicGPT
   ```

2. **Configure API keys:**
   
   Copy the example configuration file:
     ```bash
   cp LogicGPT/Config.plist.example LogicGPT/Config.plist
   ```
   
   Edit `LogicGPT/Config.plist` and replace:
   - `YOUR_DEEPGRAM_API_KEY_HERE` with your Deepgram API key
   - `YOUR_OPENAI_API_KEY_HERE` with your OpenAI API key
   
   **Important**: After creating `Config.plist`, you must add it to the Xcode project:
   1. In Xcode, right-click the `LogicGPT` folder in Project Navigator
   2. Select **"Add Files to LogicGPT..."**
   3. Select `LogicGPT/Config.plist`
   4. Ensure **"Add to targets: LogicGPT"** is checked
   5. Click **"Add"**
   
   **Note**: This repository intentionally does not include API keys or account-specific model IDs; users must provide their own credentials at runtime. This project requires users to provide their own API credentials; no hosted services or shared models are provided.

3. **Open in Xcode:**
   ```bash
   open LogicGPT.xcodeproj
   ```

4. **Build and run:**
   - Press `Cmd + R` to build and run
   - Grant required permissions when prompted

5. **Grant permissions:**
   - **Microphone**: Prompted automatically on first use (for voice mode)
   - **Accessibility**: System Settings → Privacy & Security → Accessibility → Enable LogicGPT
   - **Input Monitoring**: System Settings → Privacy & Security → Input Monitoring → Enable LogicGPT
   
   **Important**: Quit and restart the app after granting permissions.

See [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) for detailed setup instructions.

## Usage

### Input Modes

**Voice Mode**: 
- Click "Start Listening" to activate voice capture
- Speak your command naturally
- The system processes the final transcript automatically

**Typed Mode**:
- Type commands directly in the text field
- Use `⌘K` to focus the input field
- Press `Enter` or `⌘↩` to submit

### Execution Modes

**EXECUTE Mode (ON)**:
- Commands are automatically executed in Logic Pro
- Requires Logic Pro to be running
- Shows preview of actions before execution

**EXPLAIN Mode (OFF)**:
- Shows step-by-step instructions only
- No execution occurs—perfect for learning or previewing
- Works without Logic Pro running

### Example Commands

- Basic transport: "play", "stop", "record"
- Track control: "mute track 1", "solo track 2"
- Effects: "add reverb to the drums", "make it brighter"
- Automation: "pan left slowly", "fade in track 3"
- Complex: "make the drums punchier and brighter"

The system supports 30+ distinct intents covering transport, effects, automation, and more.

## Fine-Tuning

The intent understanding engine uses a fine-tuned GPT model trained on 330+ examples of natural language DAW commands. To create your own fine-tuned model:

1. Prepare your dataset in JSONL format (see `model/finetune_dataset.jsonl` for examples)
2. Run the fine-tuning script:
   ```bash
   python Scripts/finetune_gpt.py model/finetune_dataset.jsonl
   ```
3. The model ID will be saved to `Config/finetuned_model.txt`
4. The app automatically uses the fine-tuned model if available, falling back to the base model otherwise

**Note**: Specific fine-tuned model IDs are omitted from the public repository to avoid leaking account-specific resources. See `Config/finetuned_model.txt.example` for setup instructions.

## Limitations

- Requires macOS 13.0+ and Logic Pro installed
- Some complex operations require manual steps (system provides instructions)
- Keyboard shortcut execution depends on Logic Pro's key bindings (system adapts automatically)
- Fine-tuned model performance depends on training data quality
- Voice mode requires stable internet connection for Deepgram API

## Future Improvements

- Support for more DAW actions and complex workflows
- Local speech recognition option (no internet required)
- Multi-DAW support (Ableton Live, Pro Tools, etc.)
- Context-aware command suggestions
- User-customizable command vocabulary
- Batch command execution
- Voice profile personalization

## Project Structure

```
LogicGPT/
├── LogicGPT/              # Main source code
│   ├── Models/            # Data models (LogicAction, UnifiedIntent)
│   ├── Prompts/           # LLM system prompts
│   ├── UI/                # SwiftUI components
│   └── Config.plist.example  # Configuration template
├── Config/                # Configuration files
│   └── finetuned_model.txt.example  # Model ID template
├── Scripts/               # Utility scripts
│   └── finetune_gpt.py    # Fine-tuning automation
├── model/                 # Training dataset and tools
│   └── finetune_dataset.jsonl  # Training examples
└── README.md              # This file
```

## Architecture

- **DeepgramManager**: Handles real-time speech recognition via WebSocket
- **UnifiedIntentEngine**: Processes natural language and extracts structured intents
- **LogicController**: Executes commands via HID keyboard event injection
- **LogicKeybindingManager**: Reads and adapts to user's Logic Pro key bindings
- **AppState**: Centralized observable state management
- **ContentView**: Premium DAW plugin-style SwiftUI interface

## Troubleshooting

### API Key Issues
- Ensure `Config.plist` contains valid API keys (copy from `.example` file)
- Restart the app after adding keys

### Permission Issues
- Check System Settings → Privacy & Security for all three permissions
- Quit and restart the app after granting permissions
- The app must be built and run at least once to appear in System Settings

### Logic Pro Issues
- Ensure Logic Pro is running for EXECUTE mode
- Check that required keyboard shortcuts are bound in Logic Pro preferences
- The system automatically adapts to your key bindings

See [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) for detailed troubleshooting.

## License

MIT License

## Acknowledgments

Built as a course project for Carnegie Mellon University's Human-AI Interaction course, exploring principles of transparency, user control, and keeping humans in the loop of AI-assisted creative tools.
