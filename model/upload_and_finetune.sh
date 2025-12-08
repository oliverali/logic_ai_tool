#!/bin/bash
# Quick script to upload dataset and start fine-tuning
# Loads API key from .env file if it exists, or uses environment variable

set -e

# Load .env file if it exists
if [ -f .env ]; then
    echo "📁 Loading API key from .env file..."
    export $(grep -v '^#' .env | xargs)
fi

echo "🚀 Starting fine-tuning process..."
echo ""

# Check API key
if [ -z "$OPENAI_API_KEY" ]; then
    echo "❌ ERROR: OPENAI_API_KEY not set!"
    echo "   Create a .env file with: OPENAI_API_KEY=your-key-here"
    echo "   Or run: export OPENAI_API_KEY='your-key-here'"
    exit 1
fi

echo "✅ API key found"
echo ""

# Upload training dataset
echo "📤 Uploading training dataset..."
TRAINING_FILE_ID=$(openai api files.create -f model/finetune_dataset.jsonl -p fine-tune | grep -o '"id": "[^"]*' | cut -d'"' -f4)

if [ -z "$TRAINING_FILE_ID" ]; then
    echo "❌ Failed to upload training dataset"
    exit 1
fi

echo "✅ Training file uploaded: $TRAINING_FILE_ID"
echo ""

# Upload eval set (optional)
echo "📤 Uploading evaluation set..."
EVAL_FILE_ID=$(openai api files.create -f model/eval_set.jsonl -p fine-tune | grep -o '"id": "[^"]*' | cut -d'"' -f4)

if [ -z "$EVAL_FILE_ID" ]; then
    echo "⚠️  Failed to upload eval set (continuing without it)"
    EVAL_FILE_ID=""
else
    echo "✅ Eval file uploaded: $EVAL_FILE_ID"
fi
echo ""

# Create fine-tune job
# Try gpt-3.5-turbo first (most commonly available for fine-tuning)
# If that fails, you may need to check OpenAI docs for available models
MODEL_NAME="gpt-3.5-turbo"

echo "🔧 Creating fine-tune job with model: $MODEL_NAME..."
if [ -z "$EVAL_FILE_ID" ]; then
    FINE_TUNE_ID=$(openai api fine_tuning.jobs.create \
        -m "$MODEL_NAME" \
        -F "$TRAINING_FILE_ID" \
        -s logic-voice-control \
        -H '{"n_epochs": 2}' 2>&1 | grep -o '"id": "[^"]*' | cut -d'"' -f4)
else
    FINE_TUNE_ID=$(openai api fine_tuning.jobs.create \
        -m "$MODEL_NAME" \
        -F "$TRAINING_FILE_ID" \
        -V "$EVAL_FILE_ID" \
        -s logic-voice-control \
        -H '{"n_epochs": 2}' 2>&1 | grep -o '"id": "[^"]*' | cut -d'"' -f4)
fi

if [ -z "$FINE_TUNE_ID" ]; then
    echo "❌ Failed to create fine-tune job"
    exit 1
fi

echo "✅ Fine-tune job created: $FINE_TUNE_ID"
echo ""
echo "📊 Monitor progress with:"
echo "   openai api fine_tuning.jobs.retrieve -i $FINE_TUNE_ID"
echo ""
echo "📋 List all jobs:"
echo "   openai api fine_tuning.jobs.list"
echo ""
echo "🎉 Done! Your fine-tune job is running."

