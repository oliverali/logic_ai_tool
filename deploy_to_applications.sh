#!/bin/bash

# Xcode Run Script Build Phase: Auto-Deploy LogicVoiceControl to /Applications
# Only runs for Release builds
# Preserves TCC permissions by keeping same bundle identifier

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if this is a Release build
if [ "${CONFIGURATION}" != "Release" ]; then
    echo "⏭️  Skipping deployment: Build configuration is '${CONFIGURATION}' (not Release)"
    exit 0
fi

echo "🚀 Starting deployment to /Applications..."

# Define paths
SOURCE_APP="${BUILT_PRODUCTS_DIR}/${WRAPPER_NAME}"
TARGET_APP="/Applications/LogicVoiceControl.app"

# Verify source app exists
if [ ! -d "${SOURCE_APP}" ]; then
    echo -e "${RED}❌ ERROR: Built app not found at: ${SOURCE_APP}${NC}"
    echo "   BUILT_PRODUCTS_DIR: ${BUILT_PRODUCTS_DIR}"
    echo "   WRAPPER_NAME: ${WRAPPER_NAME}"
    exit 1
fi

echo "✅ Found built app: ${SOURCE_APP}"

# Remove old version if it exists
if [ -d "${TARGET_APP}" ]; then
    echo "🗑️  Removing existing app from /Applications..."
    rm -rf "${TARGET_APP}"
    if [ $? -ne 0 ]; then
        echo -e "${RED}❌ ERROR: Failed to remove existing app${NC}"
        exit 1
    fi
    echo "✅ Removed old app"
else
    echo "ℹ️  No existing app found in /Applications"
fi

# Copy new app to /Applications
echo "📦 Copying app to /Applications..."
cp -R "${SOURCE_APP}" "${TARGET_APP}"
if [ $? -ne 0 ]; then
    echo -e "${RED}❌ ERROR: Failed to copy app to /Applications${NC}"
    exit 1
fi

# Verify copy succeeded
if [ ! -d "${TARGET_APP}" ]; then
    echo -e "${RED}❌ ERROR: App was not copied successfully${NC}"
    exit 1
fi

# Set proper permissions
echo "🔐 Setting permissions..."
chmod -R 755 "${TARGET_APP}"
if [ $? -ne 0 ]; then
    echo -e "${YELLOW}⚠️  WARNING: Failed to set permissions (may need sudo)${NC}"
fi

# Get app version for confirmation
APP_VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "${TARGET_APP}/Contents/Info.plist" 2>/dev/null || echo "unknown")
APP_BUILD=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "${TARGET_APP}/Contents/Info.plist" 2>/dev/null || echo "unknown")

echo ""
echo -e "${GREEN}✅ SUCCESS: LogicVoiceControl.app deployed to /Applications${NC}"
echo "   Version: ${APP_VERSION} (Build ${APP_BUILD})"
echo "   Location: ${TARGET_APP}"
echo ""
echo "ℹ️  Note: TCC permissions are preserved (same bundle identifier)"
echo "   If you need to grant permissions, go to:"
echo "   System Settings → Privacy & Security → Accessibility"
echo "   System Settings → Privacy & Security → Input Monitoring"



