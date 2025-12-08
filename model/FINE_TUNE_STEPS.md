# Fine-Tuning Steps

## ✅ Dataset Ready!

Your dataset has been converted and validated:
- **262 training examples** in `finetune_dataset.jsonl`
- All examples validated and in correct format

## Next Steps

### 1. Install OpenAI CLI (if not already installed)

```bash
pip install openai
```

### 2. Set Your API Key

```bash
export OPENAI_API_KEY="your-openai-api-key-here"
```

Or add to your `~/.zshrc` or `~/.bashrc`:
```bash
echo 'export OPENAI_API_KEY="your-key-here"' >> ~/.zshrc
source ~/.zshrc
```

### 3. Upload Training Dataset

**Note:** OpenAI CLI v2.9.0+ uses `openai api` subcommands.

```bash
cd /Users/oliverali/Documents/GitHub/logic_ai_tool
openai api files.create \
  -f model/finetune_dataset.jsonl \
  -p fine-tune
```

**Save the file ID** from the response (look for `"id": "file-abc123xyz..."`)

### 4. Upload Evaluation Set (Optional but Recommended)

```bash
openai api files.create \
  -f model/eval_set.jsonl \
  -p fine-tune
```

**Save this file ID too.**

### 5. Create Fine-Tune Job

Replace `<training-file-id>` with the ID from step 3:

**Note:** Use `gpt-3.5-turbo` (most commonly available for fine-tuning). 
If you need a different model, check OpenAI's current fine-tuning documentation.

```bash
openai api fine_tuning.jobs.create \
  -m gpt-3.5-turbo \
  -F <training-file-id> \
  -s logic-voice-control \
  -H '{"n_epochs": 2}'
```

If you uploaded an eval set, add `-V <eval-file-id>`:
```bash
openai api fine_tuning.jobs.create \
  -m gpt-3.5-turbo \
  -F <training-file-id> \
  -V <eval-file-id> \
  -s logic-voice-control \
  -H '{"n_epochs": 2}'
```

**Save the fine-tune job ID** from the response.

### 6. Monitor Fine-Tune Progress

```bash
# List all fine-tunes
openai api fine_tuning.jobs.list

# Check specific fine-tune status
openai api fine_tuning.jobs.retrieve -i <fine-tune-job-id>

# Follow events in real-time
openai api fine_tuning.jobs.list_events -i <fine-tune-job-id>
```

### 7. Get Your Fine-Tuned Model ID

Once the fine-tune completes (usually 10-30 minutes), get the model ID:

```bash
openai api fine_tuning.jobs.retrieve -i <fine-tune-job-id>
```

The model ID will be in the format:
```
ft:gpt-3.5-turbo:<org>:<id>:logic-voice-control
```

### 8. Update UnifiedIntentEngine

1. Open `LogicVoiceControl/UnifiedIntentEngine.swift`
2. Find the line: `private let model = "gpt-4o-mini"`
3. Replace with your fine-tuned model ID:
   ```swift
   private let model = "ft:gpt-3.5-turbo:<org>:<id>:logic-voice-control"
   ```

### 9. Test Your Fine-Tuned Model

1. Build and run the app
2. Test commands from your dataset
3. Verify JSON parsing works correctly
4. Check that instructions are high-quality

## Cost Estimate

- **Training**: ~$0.008 per 1K tokens (gpt-3.5-turbo)
- **262 examples**: Approximately $0.50 - $2.00 total
- **Usage**: Same pricing as base gpt-3.5-turbo

## Troubleshooting

### "API key not found"
- Make sure `OPENAI_API_KEY` is set: `echo $OPENAI_API_KEY`
- Re-export if needed

### "File upload failed"
- Check file path is correct
- Ensure file is valid JSONL (validate first)

### "Fine-tune job failed"
- Check events: `openai fine_tunes events -i <job-id>`
- Review dataset format
- Try with fewer epochs (--n_epochs 1)

### Model not working after update
- Verify model ID is correct
- Check API key is still valid
- Review console logs for JSON parsing errors

