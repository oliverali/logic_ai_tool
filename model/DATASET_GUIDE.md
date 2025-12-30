# Dataset Creation Guide

## Quick Start

### Adding Examples (Batch Format)

When you receive examples in batches (Batch 1, Batch 2, etc.):

1. **Save the batch to a file** (e.g., `batch1.jsonl`)
2. **Validate the batch**:
   ```bash
   python model/validate_dataset.py batch1.jsonl
   ```
3. **Add to dataset**:
   ```bash
   python model/add_examples.py batch1.jsonl
   ```
4. **Re-validate the full dataset**:
   ```bash
   python model/validate_dataset.py model/finetune_dataset.jsonl
   ```

### Adding Examples (Interactive)

```bash
python model/add_examples.py --interactive
```

Then paste a single JSON example (one line).

### Example Format

Each example must be a single line of JSON:

```json
{"input": "mute track 1", "output": {"action": {"intent": "mute", "target": "track 1", "parameters": {"track": "1"}}, "instructions": "To mute track 1 in Logic Pro:\n1. Select track 1 by clicking on it in the track list.\n2. Press the M key or click the Mute button on the channel strip.\n3. The track will be muted and the M button will light up."}}
```

### Important Rules

1. **Preserve exactly as provided** - Do not normalize, rewrite, or transform
2. **One example per line** - JSONL format (no multi-line JSON)
3. **No trailing commas** - Invalid JSON
4. **All parameter values must be strings** - Even numbers should be strings (e.g., `"1"` not `1`)
5. **Optional fields can be `null`** - `target` and `parameters` can be `null` if not needed

### Current Dataset Status

- **Training examples**: Check `wc -l model/finetune_dataset.jsonl`
- **Evaluation examples**: Check `wc -l model/eval_set.jsonl`
- **Target size**: 300-500 training examples

### Validation Checklist

Before adding examples, ensure:
- [ ] Valid JSON (no syntax errors)
- [ ] Contains `input` (string)
- [ ] Contains `output` (object)
- [ ] `output.action` exists with `intent` (string)
- [ ] `output.instructions` exists (string)
- [ ] `target` is string or null (if present)
- [ ] `parameters` is object or null (if present)
- [ ] All parameter values are strings

### Fine-Tuning Workflow

1. **Collect examples** → Add to `finetune_dataset.jsonl`
2. **Validate dataset** → `python model/validate_dataset.py model/finetune_dataset.jsonl`
3. **Upload to OpenAI** → See `readme.md` for commands
4. **Start fine-tune** → Monitor progress
5. **Update model ID** → Replace in `UnifiedIntentEngine.swift`






