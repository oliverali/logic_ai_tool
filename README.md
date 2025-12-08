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
- OpenAI API key (for Unified Intent Engine)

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

**Note:** You need an OpenAI API key in your `.env` file or environment:
```bash
export OPENAI_API_KEY='your-key-here'
```

## Usage

1. **Make sure Logic Pro is running** before starting voice control
2. Choose input mode: **VOICE** or **TYPED**
3. Choose execution mode: **EXECUTE** (performs actions) or **EXPLAIN** (shows instructions)
4. Speak or type commands like:
   - "play", "stop", "record"
   - "mute track 1", "unmute track 2"
   - "make the drums underwater"
   - "pan left slowly"
   - "make it brighter and punchier" (multi-effect)
   - "fade in the drums" (automation)
   - etc.

5. Click "Stop Listening" to pause voice capture (voice mode)
6. Use "Undo" to undo the last command
7. Use "Retry" if you encounter an error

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

- **"Deepgram API key not configured"**: Make sure you've added your API key to `Config.plist`
- **"OpenAI API key missing"**: Add your OpenAI API key to `Config.plist` or `.env` file for Unified Intent Engine
- **"Logic Pro is not running"**: Open Logic Pro before starting voice control (in EXECUTE mode)
- **Microphone not working**: Check System Settings > Privacy & Security > Microphone and ensure the app has permission
- **"Permission denied" or keyboard events not working**: 
  - Ensure **Accessibility** permission is enabled in System Settings
  - Ensure **Input Monitoring** permission is enabled in System Settings
  - **Quit and restart** the app after granting permissions
- **App not found in System Settings**: Make sure you've built the app at least once in Xcode
- **Fine-tuned model not loading**: Check that `Config/finetuned_model.txt` exists and contains a valid model ID

## Project Structure

This is now a standard Xcode macOS App project:
- `LogicVoiceControl.xcodeproj` - Xcode project file
- `LogicVoiceControl/` - Source files directory
- `Package.swift.old` - Archived (no longer used)

For detailed build instructions, see [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md).

