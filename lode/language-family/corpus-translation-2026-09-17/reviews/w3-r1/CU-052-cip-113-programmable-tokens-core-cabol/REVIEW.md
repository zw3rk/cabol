# REVIEW — CU-052-cip-113-programmable-tokens-core x cabol

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

Zero blocking findings in all six rubric classes. Two non-blocking observations (OB-1, OB-2)
are recorded at the end; neither requires an artifact change. Standard applied includes the
accepted same-language precedents CU-001-cabol (W1-r1 ACCEPT, reject-all posture) and
CU-048-nebula-cabol (W3-r1 ACCEPT, Kimi: opaque `USAGE DATA` redeemer dispatched by
`EVALUATE MATCHING` + undeclared parameters under CBL-30(3)).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.cabol`
- Artifact sha256: `f937b4ca0a2a7152068325596b5059499cb47947a3f1597d1fa17796eca8224e` — matches the
  ask's pin; re-verified this session with `shasum -a 256`
- Corpus row: CC-0052 (CIP-113 programmable tokens — core), category Token / policy framework,
  license Apache-2.0 (per the ask; SOURCE.md concurs)
- Source of record: `cardano-foundation/cip113-programmable-tokens` @
  `9db7e0629a1509cc9d41d069f0ef0ed251601173`, `validators/issuance_mint.ak`, sha256
  `eb9a07bafcdcd004fae48f8146981b799c95af083b5f4002606f37c62b0e982b` — **verified this session**
  against the local corpus snapshot; the file was read in full (351 lines)
- Campaign: W3 review round 1 (plan T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (`git cat-file -t` → `commit`, dated 2026-09-18 — the surface-baseline pin)

## Reviewer identity

- Model: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 direction (fourth substitution, CLAUDE.md) after the
  Kimi allowance was exhausted mid-W3-r1; fallback law: DEFECT-REMEDIATION-PACKET §2.
- Review date: 2026-09-27 (per review dispatch pin; session executed 2026-09-28 host-local).
- Role: independent senior reviewer; not the author of the artifact; no translator self-report
  was requested, received, or reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md
  were treated as controller-assembled claims under audit and credited as proof of nothing;
  every testable claim in them was independently re-derived this session.
- Only writes performed: this REVIEW.md and SHA256SUMS in this dossier directory. No ledger,
  src/, test/, Makefile, examples/, migration-dossier, or lode/language-family/locked-surface
  file was written. No build was run (`dune`/`make` never invoked). Corpus root was read-only
  and no corpus code was executed. No branch switched.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact and corpus source → both match the pins exactly
   (`f937b4ca…`, `eb9a07ba…`). Full-source read of `issuance_mint.ak` (351 lines).
2. **Parse gate reproduced** with the exact binary the ask names:
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.cabol`
   → **exit 1**; first diagnostic line
   `…CU-052-…cabol:125:36: …CU-052-…cabol:125:36: Syntax error`, then
   `Error: Unknown keyword '0'` with the caret under the `0` of `TAG 0` on line 125
   (`       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`). This reproduces VERIFICATION.md's
   recorded diagnostic (exit 1, `125:36`, prefix `examples/corpus-idiom…`) exactly, and is the
   same locked-form rejection class the style guide documents for LOCK itself
   (`Error: Unknown keyword '0'` at `10:36`, sections/cabol.md A6 caveat).
3. Sibling-file citation audit (corpus snapshot, read-only):
   - `lib/types.ak:115-118` → `pub type MintingRegistryProof { RefInput { index: Int } /
     OutputIndex { index: Int } }` — declaration order gives **RefInput = Constr 0,
     OutputIndex = Constr 1**; the artifact's `WHEN CONSTR 0` (RefInput) / `WHEN CONSTR 1`
     (OutputIndex) mapping is CORRECT. `types.ak:12` `TokenExists { node_idx }` (cited range
     10-15 ✓); `types.ak:53-57` `ThirdPartyRedeemer.registry_node_idx` (cited 53-59 ✓).
   - `validators/programmable_logic/params.ak:9` `protocol_params_token = "ProtocolParams"` ✓;
     `params.ak:129-141` `transfer_cred_field` (field 2) / `third_party_cred_field` (field 3) ✓.
   - `lib/registry_node.ak:51` `pub type RegistryNode {` with `key: ByteArray` first ✓.
   - `lib/assets.ak:230-236` `is_seizable_output_shape` = datum-not-hash AND
     reference_script == None ✓.
4. Source line-citation audit: every range the banner/LIMITATIONS cite was checked against the
   read source and matches — validator 20-141, minting_logic_invoked 45-51, custody_ok 58-60,
   redeemer match 87-126, output lookup 101-103(+104 custody call), ref-input lookup 109-112,
   or-delegation 114-124, and-composition 128-135, `else(_)` 138-140, no_escape doc/body
   143-176, verify_registry_node 178-198, delegation subtree 222-350 (incl. 273-283, 288-329,
   343-350).
5. Surface-legality mechanical scan: no tabs; every comment line is exactly 6 spaces + `*`
   (col 7); every code line starts at col 8+ (awk scans, all clean); `grep SCRIPT-PURPOSE` →
   one hit, a comment explaining its deliberate absence (line 43).
6. Authority reads: style guide `sections/cabol.md` (CBL-01..CBL-30 incl. v1.1), LOCK
   `test/family/locked_fc01/family_vesting_claim.cabol` (sha re-verified =
   `e04afa5e…`, the §5 pin), FC04 `ref.cabol`, FC05 `ref.cabol`, REVIEW-RUBRIC.md, and the
   Phase 8 authority HTML + action ledger: `#ld-c3` carries the wire-fact table
   `MintingScript = Constr 0 [CurrencySymbol]` and "purpose is the constructor of the third
   ScriptContext field" (LD-C3 ledger row: "One inline, tagged LINKAGE record with ordered
   positional fields", status active).
7. Precedent reads (accepted artifacts only, for convention anchoring): CU-001-cabol
   (W1-r1 ACCEPT — reject-all paragraph ending in a bare `REJECT BECAUSE`, named-but-unreferenced
   LINKAGE fields `SPENDING-REF`/`TX-ID`/`TX-INDEX`/`SPENDING-DATUM`); CU-048-nebula-cabol
   (W3-r1 ACCEPT, Kimi — `02 REDEEMER USAGE DATA.` dispatched by `EVALUATE MATCHING REDEEMER` /
   `WHEN CONSTR n ()` / `WHEN OTHER`, and parameters left undeclared with a CBL-30(3) rationale);
   CU-020-cabol (W3-r1 REVISE but a6_confirmed true — identical minting shell:
   `MINTING-POLICY-OF` + tagged LINKAGE + `MINTING-INFO USAGE DATA TAG 0`, no SCRIPT-PURPOSE).

## The artifact in one paragraph

A locked-surface minting artifact for the CIP-113 issuance policy. The LINKAGE states the
V3 ScriptContext wire shape atomically: `01 SCRIPT-CONTEXT USAGE DATA TAG 0` →
`02 TX-INFO USAGE DATA TAG 0` with all sixteen positional TxInfo slots as commented `FILLER`s
in LOCK's exact order, an opaque `02 REDEEMER USAGE DATA`, and `02 MINTING-INFO USAGE DATA
TAG 0` with `03 POLICY-SYMBOL USAGE DATA` as the one purpose declaration (LD-C3 — minting is
Constr 0 of ScriptInfo per the Phase 8 table, so a non-mint invocation rejects at the boundary,
which is the source's `else(_) { fail }`). The procedure dispatches the redeemer's two
constructors with `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR 0 (PROOF-INDEX)` /
`WHEN CONSTR 1 (PROOF-INDEX)` / `WHEN OTHER`, each arm `REJECT BECAUSE` a distinct literal:
every policy leg beyond the boundary (withdraw-0 proof, registry-node verification, custody,
delegation) is a recorded CBL-25 gap, so the artifact takes the CBL-28(b) fail-closed
reject-all posture with the net acceptance relation stated in banner and LIMITATIONS.

## Six-class scoring

### 1. Fidelity (blocking) — PASS

- Purpose preserved and never swapped: header `* purpose: minting` (line 8),
  `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (line 17, FC04:5 spelling), and the
  `MINTING-INFO … TAG 0` group is the LD-C3 one purpose declaration. The dual-purpose question
  does not arise: `issuance_mint.ak` defines exactly one mint handler plus `else(_) { fail }`
  (138-140), rendered by the boundary decode.
- Every policy-bearing element of the source is either rendered or recorded with accurate
  line cites (all verified, checks 3-4): withdraw-0 invocation proof 45-51/128-135 → gap;
  OutputIndex arm 88-105 → `WHEN CONSTR 1` REJECT; RefInput arm 107-125 → `WHEN CONSTR 0`
  REJECT; verify_registry_node 178-198 → gap; no_escape 157-176 → gap; delegation subtree
  222-350 → gap; four validator parameters 22-37 → undeclared with CBL-30(3) rationale whose
  premise I verified (each parameter's only consumer is indeed a recorded gap).
- No inversion is possible (no ACCEPT path exists), and no leg was strengthened beyond the
  source except the recorded CBL-28(b) posture itself; the artifact correctly does NOT add a
  mint census the source never performs (banner 86-89, LIMITATIONS line 15 — A2 discipline).
- The redeemer ABI direction is the one genuinely invertible policy fact, and it is correct:
  `WHEN CONSTR 0` carries the RefInput comment and `WHEN CONSTR 1` the OutputIndex comment,
  matching `lib/types.ak:115-118` declaration order (standard Aiken constructor numbering),
  which I read myself. The banner (33-37) and LIMITATIONS disclose that this is declaration
  order, not the validator's match order.

### 2. Surface legality (blocking) — PASS (A3 judged by sanction, not route acceptance)

Every form is authority-sanctioned; the route's exit 1 is the expected pre-lock rejection of
sanctioned locked forms (A6), reproduced in check 2:

- Locked tagged LINKAGE `USAGE DATA TAG 0` + sixteen positional `FILLER USAGE DATA` slots with
  `*>` tails — LOCK:10-29 verbatim pattern, CBL-09. Field order matches LOCK exactly
  (inputs, ref inputs, outputs, fee, mint, certificates, withdrawals, validity range,
  signatories, redeemers, datums, tx id, votes, proposals, treasury amount, treasury donation).
- Opaque `02 REDEEMER USAGE DATA.` — LOCK:31.
- `02 MINTING-INFO USAGE DATA TAG 0` + `03 POLICY-SYMBOL USAGE DATA` — Phase 8 authority:
  `MintingScript = Constr 0 [CurrencySymbol]`; LOCK's `SPENDING-INFO … TAG 1` is the same
  declaration pattern for spending. A named-but-unreferenced LINKAGE field stating the wire
  shape is anchored by accepted CU-001 (`SPENDING-REF`/`TX-ID`/`TX-INDEX`/`SPENDING-DATUM`
  are declared and never referenced).
- `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR n (binds)` / `WHEN OTHER` / `END-EVALUATE.`
  — CBL-14/15, FC05:68-88 (non-empty binds), and EVALUATE MATCHING on the opaque redeemer is
  the accepted CU-048 shape (Kimi ACCEPT, `REVIEW.md` w3-r1). WHEN OTHER present (CBL-14).
- `01 WS-BIND-PROOF. / 05 PROOF-INDEX PIC S9(18) USAGE COMP-5.` — FC05's WS-BIND pattern
  (46-53) with the CBL-22 integer PIC; both arms share one bind target, which FC05:44-45's own
  note ("each WHEN CONSTR clause rebinds only the subset it uses") contemplates.
- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` — CBL-04 states this unconditionally for
  minting policies; CU-020 (a6_confirmed true) and CU-051 use the identical shell. The
  W3-known grammar failure (v3-pragma + mint forms) does not arise: no SCRIPT-PURPOSE is
  emitted with the tagged LINKAGE (CBL-04/LD-C3 prohibition respected — grep confirms the only
  mention is the comment explaining its absence), and no FC04 canonical-shell form
  (ON-CHAIN-IO / SELECT UTXO-REFERENCE / INSPECT TALLYING / FIELD-INDEX) is mixed in.
- Divisions/order/columns/naming per CBL-01/02/03/05/06/20 (mechanical scan clean); distinct
  REJECT reason literals per CBL-07; single self-contained file, no imports/COPY/UPLC/host
  paths (CBL-24, A7).

### 3. Idiomaticity (quality) — PASS

Reads like the FC05 dispatch skeleton fused with the CU-001/CU-048 gap-posture shapes; banner
carries shapes, tag reasoning, gap ledger and net-relation in the CBL-03 long-form style.
Lane id `w3-cu-0052-cabol` matches the accepted W3 sibling convention (CU-048-cabol uses
`w3-cu-0048-cabol`; the prefix deviation from CBL-30(2)'s `wave-<unit-slug>` spelling is
disclosed in the unit's LIMITATIONS adabasic section as work-order-directed and was accepted
in CU-048's review). No non-idiomatic-but-legal construct rose to a REVISE bar.

### 4. Honesty (blocking) — PASS

- Both sha256 pins re-verified (check 1). Every line-range and sibling-file citation in
  SOURCE.md/LIMITATIONS.md/banner that I could test was tested and matched (checks 3-4).
- The tag-order claim — the artifact's one place where a self-serving reading could hide —
  is correct against `lib/types.ak` and is disclosed as declaration-order-derived.
- VERIFICATION.md's parse record reproduces exactly (check 2), including exit code, position
  and diagnostic prefix; mechanical state `parse-rejected-route-prelock` is the correct A5/A6
  classification for a locked-surface artifact at this pin.
- LIMITATIONS' cabol section states the net acceptance relation ("accepts nothing — strictly
  stronger than source") in the CBL-28-mandated form, lists every gapped leg with rule ids,
  and its "lane uncertainties" paragraph records rather than overstates (e.g. the EVALUATE
  MATCHING bind-vs-PIC type-check is flagged unverified, and the parse was honestly reported
  as not run by the lane with controller verification — which VERIFICATION.md then supplies).
- No overstated fidelity, no missing limitation, no fabricated verification data found.

### 5. License/provenance (blocking) — PASS

Header banner (artifact lines 1-12) carries every A1 field: unit id, corpus row CC-0052,
repo, pinned commit, source path, source sha256 (verified), license Apache-2.0 (permissive —
no GPL/AGPL hygiene issue), base commit, date 2026-09-27, lane `w3-cu-0052-cabol`, and
`reviewer: queued` — correct for a round-1 artifact that has not been through an earlier
review round (the rubric's queued-plus-reviewer-id form is reserved for later rounds).
SOURCE.md concurs on every field.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the command (via `_build/install/default/bin/cabol`), exit 1,
mechanical state, and first diagnostic. I reproduced it with the named binary from the repo
root and got exit 1 with the identical first diagnostic line and position (`125:36`,
`Unknown keyword '0'` on the `TAG 0` of the SCRIPT-CONTEXT declaration — line 125 confirmed
by `awk`/`cat -A`). Same rejection class as LOCK's documented `10:36`. Recorded and
reproduced; nothing unlogged.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is sanctioned by LOCK
(tagged LINKAGE, FILLER slots, opaque redeemer), the Phase 8 authority (`MintingScript =
Constr 0 [CurrencySymbol]`, LD-C3 one-purpose-declaration), the style guide (CBL-04/07/09/14/
15/22, MINTING-POLICY-OF) and/or accepted precedents (CU-001, CU-048, CU-020's a6-confirmed
shell); (b) the parse failure is reproduced this session and logged in VERIFICATION.md. The
artifact may be recorded `accepted-pending-route`.

## Non-blocking observations

- **OB-1 (citation hygiene).** The banner cites "the CU-051 shape reasoning" (line 49) and
  "the CU-051/CU-048 precedent" (line 97). CU-051-encoins-core-aiken-cabol is a same-wave
  sibling that has NOT completed senior review at this writing (no w3-r1 dossier for it),
  so it cannot itself anchor a convention. No action required: every convention it is cited
  for is independently anchored by accepted artifacts — reject-all by CU-001 (W1-r1 ACCEPT),
  EVALUATE MATCHING redeemer dispatch and CBL-30(3) parameter non-declaration by CU-048
  (W3-r1 ACCEPT). Future banners should prefer already-accepted anchors.
- **OB-2 (comment-level claim).** The MINTING-INFO comment (lines 150-155) says the tagged
  group "binds the policy's own currency symbol as CURRENT-POLICY-ID". No authority text I
  read establishes that binding for the locked tagged form (FC04's `CURRENT-POLICY-ID` appears
  in the canonical shell's `INSPECT … OF CURRENT-POLICY-ID`), and no code here consumes it.
  Comment-only, identical in the CU-051 sibling, harmless to the acceptance relation; noted
  so a future route-integration pass can confirm or reword it.

## What I did NOT check

- I did not run any dune/make build (ask law); the parse used the pre-existing
  `_build/install/default/bin/cabol` binary as instructed. No compiler/type-checker validation
  of the EVALUATE MATCHING bind against the PIC declaration was possible beyond the parse
  gate — the pre-lock route rejects at line 125 before reaching it; LIMITATIONS itself flags
  this as unverified.
- I did not review the sibling-language artifacts in the unit (.pascard/.abas/.karda/.clog)
  beyond the VERIFICATION.md entries for them; those are separate review cells.
- I did not audit controller-owned ledger claims that are not per-artifact testable here
  (e.g. SOURCE.md's "120/120 provenance_ok" wave statistic); the per-artifact provenance was
  fully re-verified instead.
- CU-051's own review status is outside this ask; I used only its file content as
  convention context, credited as proof of nothing.

*Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max.
Verdict, findings, and corrections are solely this reviewer's, formed from the artifact, the
corpus source, the style authorities, and the base-pin tree as cited above.*
