#!/bin/bash

# Build script for CABOL VSCode Extension

set -e

echo "Building CABOL VSCode Extension..."

# Install dependencies
echo "Installing dependencies..."
npm install

# Compile TypeScript
echo "Compiling TypeScript..."
npm run compile

# Check if vsce is installed
if ! command -v vsce &> /dev/null; then
    echo "Installing vsce..."
    npm install -g @vscode/vsce
fi

# Package the extension
echo "Packaging extension..."
cd client
vsce package

echo "Build complete! Extension package created in client/ directory."
echo "To install: code --install-extension client/*.vsix"