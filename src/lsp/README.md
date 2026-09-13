# CABOL Language Server (LSP)

Language Server Protocol implementation for CABOL. Communicates over
stdio per the LSP spec.

## Capabilities

Advertised by `initialize` and verified live:

| Capability | Status | Notes |
|------------|--------|-------|
| Document sync (open/close/change) | DONE | Full-content sync, no incremental yet |
| Diagnostics | DONE | Same validator chain `cabol compile` runs: parse → semantic validation → unsafe-type check → CPS transform/well-formedness. Stages accumulate; an internal exception surfaces as a `cabol-internal` diagnostic instead of wiping earlier results (H8) |
| Go to definition | DONE | Variables, paragraphs, condition-names |
| Find references | DONE | Definitions and operand occurrences with real source locations (operands carry the enclosing node's location since H7) |
| Hover | DONE | Symbol kind + PIC clause example |
| Document symbols | DONE | Hierarchical (level-01 → subordinates) |
| Folding range | DONE | Division, section, paragraph blocks |
| Completion | DONE | Context-aware (after PERFORM → paragraphs; after MOVE → vars; after IF → condition names; after PIC → common clauses) |
| Document formatting | DONE | Whole-document only |
| Rename | DONE | Textual word-boundary scan; in-buffer only. Cross-file rename deliberately deferred — CABOL contracts are file-scoped (no shared namespace) until COPY-directive tracking lands |
| Workspace symbols | DONE | Recursive scan of `.cabol` files under the workspace root; case-insensitive query; capped at 256 results |
| Code actions | DONE | Two classes: END-CONTRACT-name alignment + scope-terminator (END-IF/END-EVALUATE/END-PERFORM) insertion when the parser reports "Missing END-..." |
| Inlay hints | DONE | PIC clause over MOVE/ADD/SUBTRACT/COMPUTE operands, IF/EVALUATE conditions, PERFORM bounds, INSPECT targets, CALL params, GOBACK RETURNING. Qualified/array operands extracted by base identifier. **Encoding annotation** at each level-01 declaration (`[ChurchEncoded]` for WS, `[PlutusData]` for LINKAGE) |
| Semantic tokens | DONE | AST-classified: paragraph→function, level-01→parameter, WS→variable, 88-level→enumMember (P5) |
| `cabol.compileToUplc` executeCommand | DONE | Cardano-only; returns `{uplc, sourcemap, errors}` for an open URI (P2) |
| `cabol.compileToMidnight` executeCommand | DONE | Midnight-only; returns `{backendMode, backendModePolicy, compact, midnightIr, midnightAbi, midnightPreviewSummary, proofPlan, directZkirPlan, directZkirBoundary, directZkirDraft, directZkirWireProgram, directZkirEncoderInput, directZkirOfficialEmitter, directZkirOfficialEmitterMap, directZkirOfficialText, directZkirRawPreview, directZkirRawPreviewMaps, directZkirRawPreviewPrograms, directZkirRawEncoder, directZkirRawEncoderPrograms, directZkirRawTextCandidate, directZkirRawTextCandidateFiles, directZkirRawTextCandidateMaps, directZkirRawArtifact, directZkirRawArtifactFiles, directZkirRawArtifactMaps, directZkirComparison, diagnostics, diagnosticsJson, errors}` without invoking Compact/ZKIR tooling; `midnightPreviewSummary` gives editors stable artifact names, backend readiness, preview sidecar counts, redaction policy, machine diagnostics, and a preview-only proof-runner machine summary plus navigation paths for later manifest/proof-index artifacts; `backendMode` is `experimental-direct-handoff` for preview-only output |
| Code lens "Show generated ..." | DONE | One lens per paragraph, using the target-appropriate preview command (P2) |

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

P0–P6 from the 2026-05-18 LSP overhaul have all landed (diagnostic
parity, executeCommand + CodeLens, inlay hints, rename, semantic
tokens, code actions). Follow-up work — none currently tracked,
but candidates:

- Broaden inlay hints to walk IF / EVALUATE conditions and
  qualified / array operands (would need richer AST loc info).
- More code actions: rename-on-reserved-keyword-collision, insert
  missing END-IF / END-PERFORM tied to specific parse errors.
- Workspace symbols / workspace-wide rename.
- Incremental document sync (currently full-content).
- VSCode-side wiring of `cabol.compileToUplc` / `cabol.compileToMidnight`
  to side-by-side views. UPLC previews can consume the returned source
  map for click-through navigation; Midnight previews can show Compact,
  Midnight IR diagnostics, the standalone Midnight ABI, and the
  `midnightPreviewSummary` artifact-navigation surface plus a preview-only
  proof-runner machine summary and paths for the later manifest/proof-index artifacts and the
  CABOL-owned direct-ZKIR plan/boundary/
  draft/encoder-input/raw-preview/raw-preview-map/raw-preview-program/
  raw-encoder/raw-encoder-program/raw-text-candidate/
  raw-text-candidate-map/raw-artifact/raw-artifact-map/comparison artifacts
  before filesystem artifact generation. Midnight comparison previews use
  in-memory sidecar content for direct sidecar digest checks, then wait
  for managed Compact runtime/ZKIR references when those references have
  not been generated.
