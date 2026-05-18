# CABOL Language Server (LSP)

Language Server Protocol implementation for CABOL. Communicates over
stdio per the LSP spec.

## Capabilities

Advertised by `initialize` and verified live:

| Capability | Status | Notes |
|------------|--------|-------|
| Document sync (open/close/change) | DONE | Full-content sync, no incremental yet |
| Diagnostics | PARTIAL | Parse errors + a small semantic check. Does NOT yet match the full validator chain `cabol compile` runs (see GAP entries) |
| Go to definition | DONE | Variables, paragraphs, condition-names |
| Find references | DONE | Same scope; handled in `on_unknown_request` |
| Hover | DONE | Symbol kind + PIC clause example |
| Document symbols | DONE | Hierarchical (level-01 → subordinates) |
| Folding range | DONE | Division, section, paragraph blocks |
| Completion | DONE | Context-aware (after PERFORM → paragraphs; after MOVE → vars; after IF → condition names; after PIC → common clauses) |
| Document formatting | DONE | Whole-document only |
| Rename | NOT IMPLEMENTED | Tracked as a separate task; do not advertise as a capability |
| Code actions | NOT IMPLEMENTED | Planned |
| Inlay hints | NOT IMPLEMENTED | Planned |
| Semantic tokens | NOT IMPLEMENTED | Static TextMate grammar still used by the VSCode extension |

## Modules

- `cabol_lsp_main.ml` — executable entry point
- `cabol_lsp_server.ml` — `class cabol_lsp_server` with the `on_req_*` / `on_notif_*` overrides
- `lsp_protocol.ml` / `.mli` — Linol protocol glue
- `lsp_state.ml` / `.mli` — per-server state (open documents, symbol tables, diagnostics)
- `lsp_utils.ml` / `.mli` — AST traversal, `extract_symbols` / `find_references` / `find_definition` / `build_document_symbols`
- `diagnostics.ml` — parse-error and semantic diagnostics
- `document_manager.ml` — document open/change/close bookkeeping
- `lsp_folding.ml` / `.mli` — folding ranges
- `lsp_logger.ml` — file logging
- `lsp_types.ml` / `.mli` — small shared types

## Building & running

```bash
make build-lsp          # dune build src/lsp/cabol_lsp_main.exe
make lsp                # dune exec cabol-lsp
```

## Editor integration

### Visual Studio Code

Extension lives in `editors/vscode/`. Build:

```bash
cd editors/vscode
npm install
npm run compile
```

Either install the prebuilt `cabol-vscode-0.1.0.vsix` or press F5 in
VSCode to launch a dev instance.

### Emacs (lsp-mode)

```elisp
(lsp-register-client
 (make-lsp-client :new-connection (lsp-stdio-connection "cabol-lsp")
                  :major-modes '(cabol-mode)
                  :server-id 'cabol-lsp))
```

### Neovim

```lua
vim.lsp.start({
  name = 'cabol-lsp',
  cmd = {'cabol-lsp'},
  root_dir = vim.fs.dirname(vim.fs.find({'.git', 'dune-project'}, { upward = true })[1]),
  filetypes = {'cabol'},
})
```

## Logging

The server logs to `~/.cabol-lsp.log` (see `lsp_logger.ml`). Set
`CABOL_LSP_LOG=debug` for verbose output.

## Roadmap

Tracked separately in the project task list. Current priorities (top-down):

1. **Diagnostic parity** — make LSP diagnostics match `cabol compile`
   by running the full validator chain (`Cabol_validation.Validator`,
   `Cabol_validation.Type_checker`, `Cabol_cps.Cps_validator`,
   `Cabol_uplc.Structural_validator`).
2. **Source-map-backed UPLC preview** — leverages the GAP-L10 source
   map we just landed.
3. **Inlay hints** — PIC type, FIELD-INDEX position, encoding
   (PlutusData / ChurchEncoded).
4. **Rename refactoring**.
5. **Semantic tokens** — replaces the static TextMate highlighting.
6. **Code actions / quick fixes**.
