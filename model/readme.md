# Fine-Tuning Dataset for Unified Intent Engine

## Overview

This directory contains the training dataset for fine-tuning GPT-4o-mini to power the Unified Intent Engine. The model will parse natural-language musical commands and output structured JSON with both executable actions and step-by-step instructions.

## File Structure

- `finetune_dataset.jsonl` - Main training dataset (line-delimited JSON)
- `eval_set.jsonl` - Held-out evaluation examples (never used in training)
- `readme.md` - This file

## Dataset Format

Each line in the JSONL files is a single training example:

```json
{"input": "<user natural language command>", "output": {"action": {"intent": "...", "target": "...", "parameters": {...}}, "instructions": "Step 1...\nStep 2..."}}
```

### Format Rules

1. **One JSON object per line** (JSONL format)
2. **input** is always a string (the user's natural language command)
3. **output** is always a JSON object with exactly two fields:
   - `action` - Structured object with `intent`, `target` (optional), and `parameters` (optional)
   - `instructions` - String containing step-by-step manual instructions
4. **No trailing commas**
5. **No multi-line JSON blocks** (must be single-line for JSONL)
6. **All parameter values must be strings** (not numbers or mixed types)

### Output Schema

```json
{
  "action": {
    "intent": "play | stop | adjust_volume | apply_reverb | apply_eq | clarify | manual_only | ...",
    "target": "<optional string>",
    "parameters": {
      "<string>": "<string>"
    }
  },
  "instructions": "Step 1...\nStep 2...\nStep 3..."
}
```

### Intent Types

- **Basic controls**: `play`, `stop`, `record`, `mute`, `solo`, `undo`
- **Volume**: `adjust_volume`
- **Effects**: `apply_reverb`, `apply_eq`, `apply_compression`
- **Processing**: `enhance_transients`, `quantize`, `quantize_region`
- **Special**: `clarify` (when ambiguous), `manual_only` (when automation impossible)

### Parameter Semantic Keys

Parameters must use fixed semantic keys per intent:

- **Volume adjustments**: `"direction"` (increase/decrease), `"amount"` (small/medium/large)
- **Reverb**: `"amount"` (increase/decrease/preset), `"preset"` (hall/room/plate/cathedral)
- **Compression**: `"ratio"`, `"threshold"`, `"attack"`, `"release"`
- **Quantize**: `"strength"` (0-100), `"note_value"` (1/4, 1/8, 1/16, 1/32)
- **Transient enhancement**: `"amount"` (subtle/moderate/aggressive)

## Adding Examples

When new examples are provided (Batch 1, Batch 2, etc.):

1. **Append exactly as provided** - Do not normalize, rewrite, or transform
2. **Validate JSON structure** - Ensure each line is valid JSON
3. **Maintain order** - Insert examples in the order received
4. **Target size**: 300-500 examples for training

### Validation

Use the validation script to check JSON structure:

```bash
python validate_dataset.py model/finetune_dataset.jsonl
```

## Fine-Tuning Instructions

### Prerequisites

1. Install OpenAI CLI: `pip install openai`
2. Set API key: `export OPENAI_API_KEY="your-key-here"`

### Step 1: Upload Training Dataset

```bash
openai files upload \
  --purpose fine-tune \
  --file model/finetune_dataset.jsonl
```

Save the file ID from the response (e.g., `file-abc123...`)

### Step 2: Upload Evaluation Set (Optional)

```bash
openai files upload \
  --purpose fine-tune \
  --file model/eval_set.jsonl
```

### Step 3: Create Fine-Tune Job

```bash
openai api fine_tuning.jobs.create \
  -m gpt-4.1-mini \
  -F <training-file-id> \
  -V <eval-file-id> \
  -s logic-voice-control \
  -H '{"n_epochs": 2}'
```

### Step 4: Monitor Fine-Tune

```bash
openai fine_tunes.list
openai fine_tunes get -i <fine-tune-id>
```

### Step 5: Use Fine-Tuned Model

Once complete, the model ID will be in the format:
```
ft:gpt-4.1-mini:<org>:<id>:<suffix>
```

Update `UnifiedIntentEngine.swift` to use this model ID instead of `gpt-4o-mini` (or `gpt-4.1-mini` if using the fine-tuned model).

## Integration

After fine-tuning:

1. **Get your fine-tuned model ID**:
   ```bash
   openai fine_tunes get -i <fine-tune-id>
   ```
   The model ID will be in the format: `ft:gpt-4.1-mini:<org>:<id>:<suffix>`

2. **Update `UnifiedIntentEngine.swift`**:
   - Open `LogicVoiceControl/UnifiedIntentEngine.swift`
   - Find the line: `private let model = "gpt-4o-mini"`
   - Replace with: `private let model = "ft:gpt-4.1-mini:<org>:<id>:<suffix>"`
   - Use your actual fine-tuned model ID from step 1

3. **Test with evaluation set examples**:
   - Run the app and test commands from `eval_set.jsonl`
   - Verify JSON parsing works correctly
   - Check that instructions are high-quality

4. **Monitor for issues**:
   - Watch for JSON parsing errors in console logs
   - Check that `rawResponse` field helps with debugging
   - Adjust retry logic if needed

## Mode-Agnostic Behavior

The dataset enforces that:
- Every example outputs both `action` and `instructions`
- Execution mode is decided in the app (AppState), never in the engine
- The dataset ensures consistent semantics between both modes

## Notes

- All examples are treated as ground truth
- Examples are preserved exactly as provided
- Dataset grows iteratively (Batch 1, Batch 2, etc.)
- Evaluation set is never used in training

