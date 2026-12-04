#!/usr/bin/env bash
# Quick smoke-test the live LSP via raw JSON-RPC over stdio.
#
# Drives a hand-crafted session against the running cabol-lsp:
#   initialize → didOpen <contract> → execute compileToUplc → shutdown
#
# Usage:
#   scripts/lsp_probe.sh path/to/file.cabol
#
# Output is the raw JSON-RPC stream from the server. Look for
# the responses to ids 1 (initialize capabilities) and 3 (the
# compiled UPLC payload).
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0
set -euo pipefail

CABOL_FILE="${1:-test/contracts/arithmetic_proper.cabol}"
if [ ! -f "$CABOL_FILE" ]; then
  echo "File not found: $CABOL_FILE" >&2
  exit 1
fi

LSP=${LSP:-_build/install/default/bin/cabol-lsp}
if [ ! -x "$LSP" ]; then
  echo "LSP binary not found at $LSP — run 'nix develop -c make build' first" >&2
  exit 1
fi

# LSP frames each JSON message with a Content-Length header. This
# helper does the framing so we don't have to hand-count bytes.
frame() {
  local body="$1"
  # DEF-G-11: Content-Length counts BYTES, not locale characters — multibyte
  # text in the body would desynchronize the LSP framing with ${#body}.
  local len
  len=$(printf '%s' "$body" | wc -c | tr -d ' ')
  printf 'Content-Length: %d\r\n\r\n%s' "$len" "$body"
}

URI="file://$(pwd)/$CABOL_FILE"
CONTENT=$(jq -Rs . < "$CABOL_FILE")

INIT='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":null,"rootUri":null,"capabilities":{}}}'
INITIALIZED='{"jsonrpc":"2.0","method":"initialized","params":{}}'
OPEN=$(jq -nc --arg uri "$URI" --arg text "$(cat "$CABOL_FILE")" \
  '{jsonrpc:"2.0",method:"textDocument/didOpen",
    params:{textDocument:{uri:$uri,languageId:"cabol",version:1,text:$text}}}')
COMPILE=$(jq -nc --arg uri "$URI" \
  '{jsonrpc:"2.0",id:3,method:"workspace/executeCommand",
    params:{command:"cabol.compileToUplc",arguments:[$uri]}}')
SHUTDOWN='{"jsonrpc":"2.0","id":99,"method":"shutdown","params":null}'
EXIT='{"jsonrpc":"2.0","method":"exit","params":null}'

{
  frame "$INIT"
  frame "$INITIALIZED"
  frame "$OPEN"
  # Give the server a moment to publish initial diagnostics before
  # we ask it to compile.
  sleep 0.2
  frame "$COMPILE"
  sleep 0.5
  frame "$SHUTDOWN"
  frame "$EXIT"
} | "$LSP" 2>&1
