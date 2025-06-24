# CABOL Language Server Protocol Implementation

This directory contains the LSP (Language Server Protocol) implementation for CABOL (Cardano Business Oriented Language).

## Overview

The CABOL LSP server provides IDE features including:

- **Syntax Validation**: Real-time syntax checking with detailed error messages
- **Go to Definition**: Navigate to where identifiers are declared
- **Find References**: Find all usages of identifiers
- **Hover Information**: Display type and documentation on hover
- **Document Symbols**: Outline view of program structure
- **Code Completion**: Context-aware completions
- **Rename**: Rename identifiers across the document
- **Document Formatting**: Format CABOL code with proper indentation
- **Diagnostics**: Parse and semantic errors

## Architecture

The LSP implementation consists of several modules:

- `lsp_protocol.ml`: LSP protocol types and conversion functions
- `lsp_state.ml`: Server state management (open documents, symbols, diagnostics)
- `lsp_utils.ml`: Utility functions for AST traversal and analysis
- `lsp_server.ml`: Main server implementation with request/notification handlers

## Features

### Implemented Features

1. **Document Synchronization**
   - Open/close document tracking
   - Full document synchronization on changes
   - Version tracking

2. **Diagnostics**
   - Syntax errors from parser
   - Basic semantic validation
   - Error locations with source context

3. **Navigation**
   - Go to definition for:
     - Data items (variables, records)
     - Paragraphs
     - Condition names
   - Find all references
   - Document symbols hierarchy

4. **Editing Support**
   - Basic code completion for identifiers
   - Rename refactoring
   - Document formatting

### Symbol Resolution

The server builds a symbol table from the AST containing:
- Data descriptions from all sections (WORKING-STORAGE, DATUM, REDEEMER, SCRIPT-CONTEXT)
- Paragraph names
- Condition names (88-level items)

References are tracked for:
- Variable usage in statements
- Field access (qualified names)
- Paragraph calls in PERFORM statements

### Source Location Tracking

Every AST node includes precise location information:
- Filename
- Start/end line and column
- This enables accurate navigation and error reporting

## Building

The LSP server is built as part of the CABOL project:

```bash
dune build src/lsp/cabol_lsp_new_main.exe
```

## Running

The LSP server communicates via stdin/stdout using JSON-RPC:

```bash
_build/default/src/lsp/cabol_lsp_new_main.exe
```

## Client Configuration

### VS Code

Create a VS Code extension with the following `package.json` configuration:

```json
{
  "contributes": {
    "languages": [{
      "id": "cabol",
      "extensions": [".cabol", ".cbl"],
      "aliases": ["CABOL", "cabol"]
    }],
    "configuration": {
      "type": "object",
      "title": "CABOL",
      "properties": {
        "cabol.serverPath": {
          "type": "string",
          "default": "cabol-lsp-new",
          "description": "Path to CABOL language server executable"
        }
      }
    }
  }
}
```

### Neovim

Configure using `nvim-lspconfig`:

```lua
local lspconfig = require('lspconfig')

lspconfig.cabol.setup {
  cmd = { "cabol-lsp-new" },
  filetypes = { "cabol" },
  root_dir = lspconfig.util.root_pattern(".git", "dune-project"),
}
```

## Extending

To add new LSP features:

1. Update `lsp_protocol.ml` with any new protocol types
2. Add analysis logic to `lsp_utils.ml`
3. Implement handlers in `lsp_server.ml`
4. Update server capabilities in `make_server_capabilities`

## Future Enhancements

- Type checking and type-based diagnostics
- Cross-file symbol resolution
- Code actions (quick fixes)
- Semantic highlighting
- Incremental parsing for better performance
- Integration with CPS transformation diagnostics
- UPLC compilation error reporting