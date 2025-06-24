# CABOL VSCode Extension Integration Guide

This guide explains how to integrate the VSCode extension with the CABOL compiler for advanced language features.

## Current Architecture

The extension currently consists of:

1. **TypeScript Language Server**: Provides basic syntax checking, completion, and hover information
2. **TextMate Grammar**: Provides syntax highlighting
3. **Language Client**: VSCode extension that connects to the language server

## Integration with CABOL Compiler

To enable advanced features like type checking, contract validation, and accurate diagnostics, the language server needs to communicate with the CABOL compiler.

### Option 1: Direct OCaml LSP Server

Create an OCaml-based LSP server that directly uses the CABOL compiler libraries:

```ocaml
(* src/lsp/cabol_lsp.ml *)
open Lsp.Types
open Cabol_parser
open Cabol_compiler

let handle_did_open (params : DidOpenTextDocumentParams.t) =
  let uri = params.textDocument.uri in
  let text = params.textDocument.text in
  (* Parse and validate using CABOL compiler *)
  match Parser.parse_string text with
  | Ok ast ->
    (* Run semantic analysis *)
    let diagnostics = Analyzer.check ast in
    (* Convert to LSP diagnostics *)
    publish_diagnostics uri diagnostics
  | Error e ->
    (* Report parse errors *)
    publish_parse_error uri e
```

### Option 2: Compiler Process Communication

The TypeScript server spawns the CABOL compiler as a subprocess:

```typescript
// server/src/compiler-interface.ts
import { spawn } from 'child_process';

export class CabolCompiler {
    async validate(filePath: string): Promise<Diagnostic[]> {
        return new Promise((resolve, reject) => {
            const proc = spawn('cabol', ['check', filePath, '--json']);
            let output = '';
            
            proc.stdout.on('data', (data) => {
                output += data.toString();
            });
            
            proc.on('close', (code) => {
                if (code === 0) {
                    const results = JSON.parse(output);
                    resolve(this.convertToDiagnostics(results));
                } else {
                    reject(new Error(`Compiler exited with code ${code}`));
                }
            });
        });
    }
}
```

### Option 3: Shared Library Integration

Use node-ffi or similar to call OCaml functions directly:

```typescript
// server/src/cabol-native.ts
import * as ffi from 'ffi-napi';

const cabolLib = ffi.Library('./libcabol', {
    'parse_string': ['pointer', ['string']],
    'validate_ast': ['pointer', ['pointer']],
    'free_result': ['void', ['pointer']]
});

export function parseCABOL(source: string): ParseResult {
    const resultPtr = cabolLib.parse_string(source);
    // Convert result to JavaScript object
    const result = parseResult(resultPtr);
    cabolLib.free_result(resultPtr);
    return result;
}
```

## Required Compiler Features

To support LSP integration, the CABOL compiler needs:

1. **JSON Output Mode**: 
   ```bash
   cabol check file.cabol --json
   ```

2. **Incremental Parsing**: Parse partial documents for real-time feedback

3. **Source Map Support**: Map errors back to source locations

4. **Symbol Table Export**: For go-to-definition and find-references

5. **Type Information Export**: For hover and completion

## Implementation Steps

1. **Add JSON output to CABOL compiler**:
   - Modify error reporting to support JSON format
   - Export AST and type information as JSON

2. **Create compiler interface module**:
   - Define TypeScript interfaces matching compiler output
   - Implement subprocess communication
   - Add caching for performance

3. **Enhance language server features**:
   - Use compiler for accurate diagnostics
   - Implement go-to-definition using symbol table
   - Add type-aware completions

4. **Add configuration options**:
   - Allow users to specify compiler path
   - Configure compiler flags
   - Set validation triggers (on save, on type, etc.)

## Example Integration

Here's how the enhanced server would work:

```typescript
// server/src/enhanced-server.ts
import { CabolCompiler } from './compiler-interface';

const compiler = new CabolCompiler();

async function validateTextDocument(textDocument: TextDocument): Promise<void> {
    try {
        // Save document to temporary file
        const tempFile = await saveTempFile(textDocument.getText());
        
        // Run compiler validation
        const diagnostics = await compiler.validate(tempFile);
        
        // Send diagnostics to client
        connection.sendDiagnostics({
            uri: textDocument.uri,
            diagnostics: diagnostics
        });
        
        // Clean up
        await deleteTempFile(tempFile);
    } catch (error) {
        console.error('Validation error:', error);
    }
}
```

## Testing the Integration

1. **Unit Tests**: Test compiler interface separately
2. **Integration Tests**: Test full LSP flow with sample files
3. **Performance Tests**: Ensure responsive editing experience

## Future Enhancements

- **Incremental compilation**: Only recompile changed parts
- **Background compilation**: Use web workers for non-blocking validation
- **Source map visualization**: Show UPLC output inline
- **Contract simulation**: Test contracts directly from VSCode