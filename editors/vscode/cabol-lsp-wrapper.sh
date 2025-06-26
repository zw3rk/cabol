#!/bin/bash
# Wrapper script to run cabol-lsp from the build directory

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$SCRIPT_DIR/../.."

# Log to help debug
LOG_FILE="$HOME/.cabol-lsp-wrapper.log"
echo "[$(date)] cabol-lsp-wrapper starting..." >> "$LOG_FILE"
echo "[cabol-lsp-wrapper] Starting LSP server..." >&2
echo "[cabol-lsp-wrapper] Project root: $PROJECT_ROOT" >&2

# Always use dune exec to ensure we're running the latest version
# dune exec will automatically rebuild if source files have changed
echo "[cabol-lsp-wrapper] Running via dune exec (auto-rebuild if needed)" >&2
cd "$PROJECT_ROOT" && exec dune exec cabol-lsp --profile=release -- "$@" 2>> "$LOG_FILE"