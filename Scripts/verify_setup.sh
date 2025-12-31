#!/bin/bash
# Verify LogicGPT setup is complete before building
# Usage: ./Scripts/verify_setup.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG_FILE="$PROJECT_ROOT/LogicGPT/Config.plist"
PROJECT_FILE="$PROJECT_ROOT/LogicGPT.xcodeproj/project.pbxproj"

echo "🔍 Checking LogicGPT setup..."
echo ""

# Check if Config.plist exists
if [ ! -f "$CONFIG_FILE" ]; then
    echo "❌ ERROR: Config.plist not found!"
    echo "   Run: cp LogicGPT/Config.plist.example LogicGPT/Config.plist"
    echo "   Then edit it with your API keys"
    exit 1
fi
echo "✅ Config.plist exists"

# Check if API keys are still placeholders
if grep -q "YOUR_DEEPGRAM_API_KEY_HERE" "$CONFIG_FILE" || \
   grep -q "YOUR_OPENAI_API_KEY_HERE" "$CONFIG_FILE"; then
    echo "⚠️  WARNING: Config.plist still contains placeholder values"
    echo "   Please replace YOUR_*_API_KEY_HERE with your actual API keys"
    exit 1
fi
echo "✅ API keys configured (no placeholders found)"

# Check if Config.plist is in Xcode project
if ! grep -q "Config.plist" "$PROJECT_FILE" 2>/dev/null; then
    echo "⚠️  WARNING: Config.plist may not be in Xcode project"
    echo "   Add it via: Xcode → Right-click LogicGPT folder → Add Files → Select Config.plist"
    echo "   Ensure 'Add to targets: LogicGPT' is checked"
    exit 1
fi
echo "✅ Config.plist found in Xcode project"

# Check for duplicate Config 2.plist (should not exist in project)
if grep -q "Config 2.plist" "$PROJECT_FILE" 2>/dev/null; then
    echo "⚠️  WARNING: 'Config 2.plist' found in Xcode project (duplicate)"
    echo "   This should be removed from the project"
fi

echo ""
echo "✅ Setup looks good! You can now build the project."

