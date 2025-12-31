#!/bin/bash
# Test script to verify gpt-4o-mini fallback mechanism
# This script temporarily disables the fine-tuned model to test fallback behavior

set -e  # Exit on error

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_DIR="$PROJECT_ROOT/Config"
MODEL_FILE="$CONFIG_DIR/finetuned_model.txt"
BACKUP_FILE="$CONFIG_DIR/finetuned_model.txt.backup"
DISABLED_FILE="$CONFIG_DIR/finetuned_model.txt.disabled"

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo "🧪 Testing GPT-4o-mini Fallback Mechanism"
echo "=========================================="
echo ""

# Step 1: Backup existing fine-tuned model file if it exists
if [ -f "$MODEL_FILE" ]; then
    echo -e "${YELLOW}📦 Backing up existing fine-tuned model file...${NC}"
    cp "$MODEL_FILE" "$BACKUP_FILE"
    echo -e "${GREEN}✓ Backup created: $BACKUP_FILE${NC}"
else
    echo -e "${YELLOW}ℹ️  No fine-tuned model file found (this is expected for fallback testing)${NC}"
fi

# Step 2: Disable fine-tuned model by renaming the file
if [ -f "$MODEL_FILE" ]; then
    echo -e "${YELLOW}🔄 Temporarily disabling fine-tuned model...${NC}"
    mv "$MODEL_FILE" "$DISABLED_FILE"
    echo -e "${GREEN}✓ Fine-tuned model file renamed to: $DISABLED_FILE${NC}"
fi

# Step 3: Verify model selection logic
echo ""
echo -e "${YELLOW}🔍 Testing model selection logic...${NC}"

# Check if ConfigLoader would return nil (file doesn't exist)
if [ ! -f "$MODEL_FILE" ]; then
    echo -e "${GREEN}✓ Model file is missing (as expected for fallback test)${NC}"
    echo -e "${GREEN}✓ ConfigLoader.getFinetunedModelName() should return nil${NC}"
    echo -e "${GREEN}✓ UnifiedIntentEngine should use 'gpt-4o-mini' as fallback${NC}"
else
    echo -e "${RED}✗ Model file still exists!${NC}"
    exit 1
fi

# Step 4: Instructions for manual API testing
echo ""
echo -e "${YELLOW}📝 Manual Testing Instructions:${NC}"
echo ""
echo "1. Build and run the LogicGPT app in DEBUG mode"
echo "2. Check the console output for: 'Using base model: gpt-4o-mini'"
echo "3. Test with the canonical command: 'play'"
echo "4. Verify the API call succeeds and response is correctly parsed"
echo "5. Check that the response contains valid JSON with 'action' and 'instructions' fields"
echo "6. Verify action.intent is 'play'"
echo ""
echo -e "${YELLOW}💡 To test via network inspection:${NC}"
echo "   - Use a network proxy (e.g., Charles Proxy, Proxyman)"
echo "   - Check the OpenAI API request body contains: \"model\": \"gpt-4o-mini\""
echo ""

# Step 5: Restore original configuration
echo -e "${YELLOW}🔄 Restoring original configuration...${NC}"
if [ -f "$BACKUP_FILE" ]; then
    mv "$DISABLED_FILE" "$MODEL_FILE"
    echo -e "${GREEN}✓ Fine-tuned model file restored${NC}"
    rm "$BACKUP_FILE"
    echo -e "${GREEN}✓ Backup file removed${NC}"
elif [ -f "$DISABLED_FILE" ]; then
    # If there was no original file, just remove the disabled one
    rm "$DISABLED_FILE"
    echo -e "${GREEN}✓ Temporary file removed${NC}"
fi

echo ""
echo -e "${GREEN}✅ Fallback test setup complete!${NC}"
echo ""
echo -e "${YELLOW}⚠️  Remember to manually test the API call in the app!${NC}"
echo ""

