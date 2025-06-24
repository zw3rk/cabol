#!/bin/bash
# Test script for CABOL LSP server
# This script tests basic LSP functionality by sending JSON-RPC messages

echo "Testing CABOL LSP Server..."

# Create a test CABOL file
cat > test_lsp_sample.cabol << 'EOF'
       IDENTIFICATION DIVISION.
       CONTRACT-ID. test-contract.
       
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-COUNTER PIC S9(4) COMP VALUE 0.
       
       PROCEDURE DIVISION.
       MAIN-PARAGRAPH.
           MOVE 42 TO WS-COUNTER.
           VALIDATE TRUE.
EOF

# Test initialize request
echo "Sending initialize request..."
cat << 'EOF' | cabol-lsp
Content-Length: 205

{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":null,"rootUri":"file:///tmp/test","capabilities":{"textDocument":{"completion":{"completionItem":{"snippetSupport":true}}}}}}
EOF

# Clean up
rm -f test_lsp_sample.cabol

echo "LSP test completed."