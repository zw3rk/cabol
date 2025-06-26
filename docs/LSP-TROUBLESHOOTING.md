# LSP Troubleshooting Guide

## Current Issues

1. **Hover not working** - VSCode doesn't send hover requests
2. **Formatting prompts to install formatter** - VSCode doesn't recognize our formatting capability
3. **Only `on_notification_doc_did_open` is logged** - Missing initialization

## Debugging Steps

### 1. Check if LSP is Starting

```bash
# Check wrapper log
cat ~/.cabol-lsp-wrapper.log

# Check LSP log
cat ~/.cabol-lsp.log

# Should see:
# - "CABOL LSP Main starting"
# - "Starting JSON-RPC on stdio"
# - "CABOL LSP Server class initialized"
# - "on_request_init called"
```

### 2. Enable VSCode Trace Logging

In VSCode settings (Cmd+,):
- Search for "cabol.trace.server"
- Set to "verbose"
- Restart VSCode

Then check Output panel → "CABOL Language Server"

### 3. Test the Extension

To properly test after changes:

```bash
# 1. Build the LSP server
cd /path/to/cabol
dune build

# 2. Reload the extension in VSCode
# - Press Cmd+Shift+P
# - Run "Developer: Reload Window"

# 3. Open a .cabol file
# - Check Output panel for initialization
```

### 4. Check Initialization Sequence

The expected sequence is:
1. VSCode starts LSP server
2. Server logs "CABOL LSP Main starting"
3. VSCode sends `initialize` request
4. Server logs "on_request_init called"
5. Server returns capabilities
6. VSCode sends `initialized` notification
7. VSCode opens document
8. Server logs "on_notification_doc_did_open called"

## Common Problems

### Problem: No initialization request

**Symptom**: Only see "on_notification_doc_did_open" but not "on_request_init"

**Possible Causes**:
1. Server crashed during startup
2. VSCode cached a failed connection
3. Extension not properly loaded

**Solutions**:
1. Check for errors in ~/.cabol-lsp.log
2. Restart VSCode completely (Cmd+Q, then reopen)
3. Check extension is active: Cmd+Shift+P → "CABOL: Show Language Server Output"

### Problem: Capabilities not recognized

**Symptom**: VSCode asks to install formatter, hover doesn't work

**Possible Causes**:
1. Initialization response incorrect
2. Capabilities not properly advertised
3. VSCode client configuration issue

**Solutions**:
1. Check initialization response in trace log
2. Verify ServerCapabilities include all features
3. Ensure documentSelector matches in client options

## Manual Testing

### Test LSP Server Directly

```bash
# Start server manually
dune exec bin/cabol-lsp

# Send initialization request (paste this JSON)
Content-Length: 2077

{"jsonrpc":"2.0","id":0,"method":"initialize","params":{"processId":12345,"clientInfo":{"name":"test"},"rootUri":"file:///path/to/project","capabilities":{"textDocument":{"hover":{"contentFormat":["markdown","plaintext"]}}}}}

# Should see response with capabilities
```

### Check Extension Loading

1. Open VSCode Developer Tools: Cmd+Alt+I
2. Go to Console tab
3. Look for errors related to "cabol" extension
4. Check Network tab for LSP communication

## Next Steps

If initialization is missing:
1. The issue is likely in how Linol expects us to handle the initialize request
2. We may need to implement a different method signature
3. Check if we need to explicitly handle the JSON-RPC protocol

The key issue seems to be that we're not receiving or not properly handling the initialization request, which prevents VSCode from knowing our capabilities.