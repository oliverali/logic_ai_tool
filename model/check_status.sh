#!/bin/bash
# Check fine-tuning job status
# Loads API key from .env file if it exists

# Load .env file if it exists
if [ -f .env ]; then
    export $(grep -v '^#' .env | xargs)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo "❌ ERROR: OPENAI_API_KEY not set!"
    echo "   Create a .env file with: OPENAI_API_KEY=your-key-here"
    exit 1
fi

if [ -z "$1" ]; then
    echo "📋 Listing all fine-tuning jobs..."
    echo ""
    openai api fine_tuning.jobs.list
else
    echo "📊 Checking status of job: $1"
    echo ""
    openai api fine_tuning.jobs.retrieve -i "$1"
    echo ""
    echo "📈 Recent events:"
    openai api fine_tuning.jobs.list_events -i "$1" | head -20
fi






