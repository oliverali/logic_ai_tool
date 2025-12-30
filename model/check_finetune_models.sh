#!/bin/bash
# Script to test which models are available for fine-tuning

if [ -z "$OPENAI_API_KEY" ]; then
    echo "❌ ERROR: OPENAI_API_KEY not set!"
    exit 1
fi

echo "Testing which models support fine-tuning..."
echo ""

# Test models (in order of preference)
MODELS=("gpt-3.5-turbo" "gpt-4-turbo-preview" "gpt-4o-mini" "gpt-4.1-mini" "gpt-4o")

# Use a dummy file ID for testing (we'll just check if the model name is accepted)
# Actually, we need a real file, so let's use the uploaded one if available
TRAINING_FILE_ID="${1:-file-2Ai1iygrkVpUWW5dunpnAP}"

echo "Using training file: $TRAINING_FILE_ID"
echo ""

for MODEL in "${MODELS[@]}"; do
    echo -n "Testing $MODEL... "
    
    # Try to create a fine-tune job (it will fail quickly if model doesn't support fine-tuning)
    RESULT=$(openai api fine_tuning.jobs.create \
        -m "$MODEL" \
        -F "$TRAINING_FILE_ID" \
        -s test-check \
        -H '{"n_epochs": 1}' 2>&1)
    
    if echo "$RESULT" | grep -q "model_not_available\|does not exist\|not available for fine-tuning"; then
        echo "❌ Not available"
    elif echo "$RESULT" | grep -q '"id"'; then
        JOB_ID=$(echo "$RESULT" | grep -o '"id": "[^"]*' | cut -d'"' -f4)
        echo "✅ Available! (Job ID: $JOB_ID)"
        echo "   Cancel this test job: openai api fine_tuning.jobs.cancel -i $JOB_ID"
        break
    else
        echo "⚠️  Unknown response"
        echo "$RESULT" | head -3
    fi
done






