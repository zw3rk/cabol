# CardaLog corpus batteries (lane 94 r29, ADDENDUM 16)

Template: `CU-144-plutus-apps-use-case-multisig_battery.py` (PARTIAL).
Harness: `scripts/cost/battery_lib_cardalog.py` (`compile_levels`,
`run_cases`; approved pluc only).

## Battery file layout

1. `# PROVENANCE` header: unit, original `repo @ commit : path`,
   fetched blob sha + origin, source sha256 (must equal the SOURCE.md
   cardalog pin and the fetch manifest row).
2. `# DEPLOYMENT` note when the source is parameterised (instantiated
   values disclosed: enrolled key facts, sidecar file + threshold).
3. `# WIRE SHAPE`: `# ENCODER` cites (original type definitions fixing
   tag/arity/field order), `# WIRE-DATUM:` / `# WIRE-REDEEMER:` shape
   declarations with original-rooted cites, one `#   row N:` cite per
   battery row into the fetched original.
4. Module docstring: oracle description + class rationale.
5. `cases`: 6-tuples `(name, data, datum, redeemer, orig, art)`.
   `data` = full V3 ScriptContext via `scripts/cost/contexts.py`;
   `datum`/`redeemer` = the exact Data objects fed (None when absent).
   `orig` = the ORIGINAL's verdict (its execution, else a source-derived
   oracle with a `file:line` trailing comment per row); `art` = the
   documented artifact verdict. `B.compile_levels` compiles default + -O1
   (pass `extra=("--params", SIDECAR)` for `:- param` units);
   `B.run_cases` prints machine `ROW ...` lines (computed wire shapes,
   never author-typed) and `BATTERY-RESULT: <unit> PASS rows=B b d
   disclosed dflt_o1_agree`. Tallies: b = orig=accept/art=accept,
   d = orig=reject/art=reject, disclosed = the rest. FAITHFUL needs
   disclosed == 0 AND at least one honored original-shaped accept row.
   Rows where orig != art MUST be disclosed in the docstring with the
   reason; never relabel them.

## Classification rules (ADDENDUM 16)

- Classify on data in the ORIGINAL's own wire shape: datum/redeemer
  Data exactly as the original defines them (ENCODER cites), in V3
  ScriptContexts. A battery that feeds the artifact's shape fails.
- A compiled unit that accepts what the original rejects, or rejects
  every original-shaped input, is a RECORDED GAP unless rewritten with
  EXISTING locked features (enrolled key facts per FC06, `:- param` +
  sidecar integers, head patterns + library relations attested in
  `src/cardalog/lib/cardano_plutus_v3.clog` or the FC ports). Rewrite
  where possible; propose the rewrite as a scratch diff, never silent.
- Pilot LIMITATIONS.md text is STALE where the locked surface has grown
  (minting_script heads, tx_validity_end, negation, value traversal all
  exist now). Re-verify every "missing" claim against the current
  surface; a claim that compiles is FALSE — rewrite, don't gap.
- Gap records: unit, pinned original + blob sha, the LOCATED refusal
  (`cardalog check`/`compile` file:line:code, default and -O1), every
  `CAP-*` tag claimed with the probe file proving it, and the reason no
  rewrite with existing features exists. Gaps ship NO artifact.
- New `CAP-*` probes go in `../corpus_capability_probes/` (minimal
  locked module attempting exactly the claimed feature) + one manifest
  line; verify it refuses (record check/compile rc + code) before citing
  it. Never cite a probe that compiles.
- Ledger rows (`corpus-idiomatic/cardano-2026-08-29/cardalog-r29-ledger.jsonl`,
  one JSON per unit): unit, original{repo,commit,path,blob_sha}, class,
  rows_tested, accepts_matched "b/B", rejects_matched "d/D",
  dflt_o1_agree, battery (file, F/P) or refusal{route,code,location}
  (gaps), probes[], disclosure (one line).
