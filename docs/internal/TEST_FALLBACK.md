# Manual Testing Procedure: GPT-4o-mini Fallback

This document describes the manual testing procedure to verify that the fallback to `gpt-4o-mini` works correctly when no fine-tuned model is configured.

## Prerequisites

- LogicGPT app built in DEBUG mode
- OpenAI API key configured in `Config.plist`
- Access to Xcode console or network inspection tool (optional)

## Test Procedure

### Step 1: Backup Fine-Tuned Model Configuration

1. Navigate to the `Config` directory
2. If `finetuned_model.txt` exists, create a backup:
   ```bash
   cp Config/finetuned_model.txt Config/finetuned_model.txt.backup
   ```

### Step 2: Disable Fine-Tuned Model

Temporarily disable the fine-tuned model by renaming the file:

```bash
mv Config/finetuned_model.txt Config/finetuned_model.txt.disabled
```

Or simply delete it (if you have a backup):

```bash
rm Config/finetuned_model.txt
```

### Step 3: Build and Run in DEBUG Mode

1. Open the project in Xcode
2. Ensure you're building in DEBUG configuration
3. Build and run the app (⌘R)

### Step 4: Verify Model Selection Logging

1. Check the Xcode console output
2. Look for the DEBUG log message:
   ```
   Using base model: gpt-4o-mini
   ```
3. **Expected**: This message should appear, confirming the fallback is active

### Step 5: Test Canonical Command

Use the canonical test command `"play"` to avoid ambiguity-induced clarification paths:

1. In the app, enter the command: **"play"**
2. Submit the command (via voice or text input)

### Step 6: Verify API Call Success

**Option A: Via Console Logging (DEBUG mode)**

Check the console for:
- No error messages
- Successful API response
- Parsed intent response

**Option B: Via Network Inspection**

1. Use a network proxy tool (Charles Proxy, Proxyman, etc.)
2. Inspect the OpenAI API request
3. Verify the request body contains:
   ```json
   {
     "model": "gpt-4o-mini",
     ...
   }
   ```
4. Verify the response status is `200 OK`

### Step 7: Verify Response Format

Verify that the response is correctly parsed:

1. **Expected Response Structure**:
   ```json
   {
     "action": {
       "intent": "play",
       "target": "...",
       "parameters": {}
     },
     "instructions": "Step-by-step instructions..."
   }
   ```

2. **Expected Values**:
   - `action.intent` should be `"play"` (deterministic expectation)
   - `instructions` should contain a non-empty string
   - Response should be successfully parsed into `UnifiedIntentResponse`

3. **Verify in App**:
   - The app should display the parsed intent
   - Instructions should be visible (if in Explain Mode)
   - No parsing errors should occur

### Step 8: Restore Original Configuration

After testing, restore the original fine-tuned model configuration:

```bash
# If you renamed the file:
mv Config/finetuned_model.txt.disabled Config/finetuned_model.txt

# If you deleted it and have a backup:
cp Config/finetuned_model.txt.backup Config/finetuned_model.txt
```

## Test Cases

### Test Case 1: Model Selection - File Missing

- **Setup**: Ensure `Config/finetuned_model.txt` does not exist
- **Expected**: 
  - `ConfigLoader.shared.getFinetunedModelName()` returns `nil`
  - `UnifiedIntentEngine` uses `"gpt-4o-mini"`
  - DEBUG log shows: `"Using base model: gpt-4o-mini"`

### Test Case 2: Model Selection - File Empty

- **Setup**: Create empty `Config/finetuned_model.txt` (or file with only whitespace)
- **Expected**: 
  - `ConfigLoader.shared.getFinetunedModelName()` returns `nil`
  - `UnifiedIntentEngine` uses `"gpt-4o-mini"`
  - DEBUG log shows: `"Using base model: gpt-4o-mini"`

### Test Case 3: API Call Success

- **Setup**: No fine-tuned model configured
- **Action**: Call `UnifiedIntentEngine.shared.parseIntent(input: "play")`
- **Rationale**: Use "play" to avoid ambiguity-induced clarification paths, demonstrating HAII dynamics understanding
- **Expected**: 
  - API call succeeds with `gpt-4o-mini`
  - Response contains valid JSON with `action` and `instructions` fields
  - Network request shows `"model": "gpt-4o-mini"` in request body

### Test Case 4: Response Format Validation

- **Setup**: No fine-tuned model configured
- **Action**: Parse canonical command `"play"`
- **Expected**: 
  - Response matches `UnifiedIntentResponse` structure
  - `action.intent` is `"play"` (deterministic expectation)
  - `instructions` field contains non-empty string
  - No parsing errors occur

### Test Case 5: Restore Original Configuration

- **Action**: Restore `Config/finetuned_model.txt` from backup
- **Expected**: 
  - Fine-tuned model is used again (if it existed before)
  - DEBUG log shows: `"Using fine-tuned model: <model-id>"`
  - App functions normally with fine-tuned model

## Success Criteria

✅ Model selection correctly returns `gpt-4o-mini` when fine-tuned model is unavailable  
✅ DEBUG logging clearly shows which model is being used  
✅ API calls to `gpt-4o-mini` succeed  
✅ Responses are correctly parsed into `UnifiedIntentResponse`  
✅ System can restore to fine-tuned model after testing  
✅ No errors occur during fallback operation

## Troubleshooting

### Issue: DEBUG log not appearing

- **Solution**: Ensure you're building in DEBUG configuration, not RELEASE
- Check Xcode scheme settings: Product → Scheme → Edit Scheme → Run → Build Configuration

### Issue: API call fails

- **Solution**: Verify OpenAI API key is correctly configured in `Config.plist`
- Check network connectivity
- Verify API key has sufficient credits/quota

### Issue: Response parsing fails

- **Solution**: Check console for JSON parsing errors
- Verify the API response format matches expected structure
- Check if `gpt-4o-mini` supports `response_format: { "type": "json_object" }`

### Issue: Model still using fine-tuned version

- **Solution**: Verify `Config/finetuned_model.txt` is actually missing/empty
- Check that the app was restarted after removing the file
- Verify `ConfigLoader` is looking in the correct location

## Automated Testing

For automated testing, use the provided script:

```bash
./Scripts/test_fallback_model.sh
```

This script automates the backup/restore process and provides testing instructions.

