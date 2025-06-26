#!/bin/bash
# Build script for VSCode extension

cd "$(dirname "$0")"

echo "Building CABOL VSCode Extension..."

# Install dependencies if needed
if [ ! -d "node_modules" ]; then
    echo "Installing dependencies..."
    nix develop -c npm install
fi

# Compile TypeScript
echo "Compiling TypeScript..."
nix develop -c npm run compile

echo "Build complete!"