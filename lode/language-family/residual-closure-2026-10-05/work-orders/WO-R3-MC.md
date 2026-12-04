# WORK ORDER — Lane R3-M/cabol (minting purpose wave)

Stage R3 wave 1 of RESIDUAL-CLOSURE-2026-10-05 (goal §0.3: MINTING first).
Worktree `/Users/angerman/Projects/zw3rk/cabol-mc-res01`, branch
`family/mc-res01`; branched from the controller HEAD at dispatch (>= the R2-exit 5fde2b05d; includes this work order). Common laws:
`work-orders/COMMON-LAWS.md` (binding — read first).

## Mission

Close cabol's MINTING purpose to a terminal state per the goal §0.3 law:
sanctioned + implemented where a policy leg is expressible on the locked
surface; recorded posture otherwise. The census says cabol already carries
the MINTING-INFO boundary (X-R's record: "cabol has the MINTING-INFO
boundary already") — so this lane's job is to VERIFY that record live,
close any gap between it and the four-part purpose law (per-purpose
gating, FAM-2 identity, fail-closed wrong-purpose), and sharpen the
register row to the terminal posture:

1. Run the minting surface live: a MINTING-purpose program through
   parse/check/compile — what exists today (purpose declaration or
   tagged-LINKAGE equivalent, mint-value views via the CALL probes, the
   GEN-10 CONTEXT minting machinery)? Quote the refusing path for
   anything the census record claims but the route refuses.
2. Ship the missing policy leg ONLY where the register sanctions it: the
   minting policy reads the minted value (asset name + quantity views,
   the MINTING-INFO CALL forms) and enforces a policy over it; identity
   from context only (FAM-2); wrong ScriptInfo shape rejects located.
3. Otherwise record the terminal posture per row (shipped-form list or
   the exact missing form + owner stage).

## Ground truth

1. `sections/cabol.md` — the purpose rows, CBL-36/37/38 + amended CBL-33
   (the R2 tails); the CONTEXT-minting machinery record (LANGUAGE-READINESS.md's GEN-10 line + the X-R gap-closure WO — sections/cabol.md carries no GEN-10 row).
2. The substrate's purpose model: Plutus V3 ScriptInfo — MintingScript =
   Constr 0 [PolicyId] (src/cps/transform.ml:5406's ScriptInfo walk; the S-02
   family validations mirror how SPENDING binds CURRENT-SPENDING-UTXO).
3. The X-R rewarding precedent (CBL-35, applied at 23cf25885): the purpose
   boundary's idiom for cabol.

## Design constraints

Carrier = the existing MINTING-INFO/CALL idiom, extended additively only;
fail-closed wrong-purpose; FAM-2 unchanged; additive-only law (existing
programs byte-stable; sweep vs sweep-r2-final.jsonl).

## ACL (write only)

`src/parser/`, `src/cps/`, `src/test_move_parse.ml`,
`test/test_call_cps.ml`, `test/test_call_statement.ml`,
`test/test_features.ml`, your report
`lode/language-family/residual-closure-2026-10-05/lanes/MC-REPORT.md`.

## Definition of done

Per COMMON-LAWS (no coverage rows owned — dispositions file N/A) plus: (a) value-level accept/reject on concrete V3
ScriptContext fixtures (minting + spending both — wrong-purpose rejects
located); (b) located diagnostics for malformed purpose shapes; (c)
failure-set gate vs base-test-failures.txt (17, 0 NEW, --force); (d)
sweep `--langs cabol` vs sweep-r2-final (0 REGRESS); (e) REGISTER
PROPOSAL with the terminal minting posture.
