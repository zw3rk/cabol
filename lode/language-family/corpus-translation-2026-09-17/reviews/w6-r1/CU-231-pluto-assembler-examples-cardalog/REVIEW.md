# REVIEW — CU-231-pluto-assembler-examples x cardalog

**Verdict: ACCEPT** (accepted-pending-route per plan A6; `a6_confirmed: true`)

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- W6 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.clog`
  — sha256 `f8fdc97d8849285623dd4ab425bfc267bee76fe87cba318390f75be16fc42513`,
  recomputed this session (matches the ask's expected hash).
- Corpus source of record: `examples/contracts/sample/validator.pluto` at
  `Plutonomicon/pluto` pin `e0b3263702329be09a636a16b64251b15f5e1590`, read in full
  this session (63 lines); sha256 recomputed:
  `98ce993ea539a6fed24bfcdb8ffd7607de97e8b27c58d768468d403a6cf20b74` (matches
  SOURCE.md, the artifact header line 6, and the ask's expected hash).
- W6 framing: this row is one of the three compiler-artifact-collection picks
  (`waves/W6-selection.md:26,42`, verified) — a Pluto assembler on-chain validator,
  not a Marlowe yaml; judged against the unit's declared subject selection (the
  validator.pluto policy; off-chain driver out of scope) and the same-commit
  driver/twin evidence the artifact cites, not against a direct Plutus-port shape.

Zero blocking findings across the six rubric classes; two non-blocking
observations recorded below (O-1, O-2).

---

## 1. Fidelity (blocking) — PASS

The source policy is one leg: `(\pkh _ ctx -> … hasElem pkh (UnListData
(atProduct 7 (atProduct 0 ctx))) …)` — accept iff the datum-borne PubKeyHash is
a member of the transaction signatories (validator.pluto:50-62; empty-list arm
of hasElem :30-31 yields False → traceIfFalse :58 → `Error ()` :61). The
artifact renders exactly that leg: head binds `Beneficiary` from the wrapped
datum, body is the single goal `tx_signer(TxInfo, Beneficiary).`
(artifact:176-184). Every source element is traced or recorded:

- **Positional decode** `atProduct 0 ctx` (:53) and `UnListData (atProduct 7
  txInfo)` (:55) → the schema-checked head (header item 1, artifact:92-106);
  the TxInfo binding is fixture-form (fixture:10-17).
- **Signatory walk** fix/null/head/tail/hasElem with `EqualsData` (:2, :11-15,
  :17-26, :28-36, :33) → imported `tx_signer/2` (CLG-06; header item 2); the
  Z-combinator recursion drop is recorded as the gapped CLG-15 construct
  (LIMITATIONS cardalog bullet 2).
- **Rejection spelling** `Error ()` (:61) → no-solution (header item 4; CLG-03
  ordinary clause failure). **Accept spelling** `then ()` (:59) → solution.
- **Empty-signatories edge**: source rejects (hasElem empty arm :30-31);
  artifact: failing `tx_signer` leaves no solution — same direction.
- **Trace message** `"beneficiary's sig missing"` (:58) dropped, recorded
  (LIMITATIONS cardalog bullet 1); I re-ran the sweep — see checks.
- **Dead let-bindings** compose/traceIfTrue/cons/nil/fst/snd — my independent
  occurrence count over validator.pluto: each exactly 1 (own definition); the
  live helpers (fix, null, head, tail, atIndex, hasElem, products, atProduct,
  trace, traceIfFalse) occur 3-7 times. Matches the artifact's count claim
  verbatim.
- **ABI reading** (pkh = DATUM, ignored unit redeemer, ctx = third arg) is
  grounded in the same-commit driver, which I read and hash-verified at the
  pin: `Pluto.hs:11-19` (program → `Validator` with no parameter application),
  `Haskell.hs:22-28` (twin `mkValidator` parses arg 1 as pkh, `txSignedBy`),
  `Offchain.hs:43-48` (`Datum $ PlutusTx.toBuiltinData beneficiary` at :47),
  `Offchain.hs:61` (`Redeemer $ PlutusTx.toBuiltinData ()`), `Main.hs:126-139`
  (w3 give, w2 grab fails, w3 grabs). Both hash claims in the header
  (Offchain.hs `12ef87af…7644e1`, Haskell.hs `4310d365…8110dd`) recomputed and
  match. GUIDE.md citations verified: `:709` (runScript shape), `:781` ("the
  type of the datum, the redeemer and the script context"), `:1151` (unit
  datum/redeemer aside).
- **Purpose** spending (A9): stated structurally by `spending_script/2` in the
  head (artifact:180) and driver-verified (`mustSpendScriptOutput`,
  Offchain.hs:61); never swapped.
- **Datum-shape deviation** (the one gap): source datum is a bare
  `toBuiltinData beneficiary` Data value; the artifact wraps it as the
  one-field product `gift_datum(Beneficiary)`. Honestly recorded in the header
  (artifact:58-90) and LIMITATIONS (cardalog bullet 3) with a correct net
  acceptance relation per CLG-17: neither weaker nor stronger on the wrapped
  shape; strictly stronger on the source's bare encoding (a bare Data datum
  fails the wrapped head where the source conditionally accepts). I checked
  the direction: correct. The wrap follows the accepted CU-141 precedent
  wording (CU-141 LIMITATIONS: "the digest is wrapped as the one-field record
  GameDatum — a shape coarsening at equal policy"; karda: "bare-bytestring …
  becomes … CU-138 wording") — verified in CU-141's LIMITATIONS.md:22,52. The
  CU-148 ignore-datum alternative is refused on stated trust-model grounds
  (header:84-90) — rung (a) is correctly preferred under CLG-17.
- **No parameters, no constants**: verified — the source contains no key
  literal (the beneficiary key is datum-borne), and the artifact fabricates
  none (CLG-10, CLG-19.3; header:133-137).

## 2. Surface legality (blocking) — PASS (A3, A7)

Every code form (artifact:161-184) is attested by the locked fixture
`test/family/locked_fc01/family_vesting_claim.clog`:

- `:- module(cu231_pluto_assembler_examples, [beneficiary_grab/1]).` — fixture:1
  form; module name = the unit's lowercase snake identifier (CU-038 accepted
  precedent `cu038_…`, same pattern).
- `:- use_module(cardano_plutus_v3).` / `:- use_module(gift_datum_v1).` —
  fixture:2-3 pattern (schema module + contract datum module); `gift_datum/1`
  has canonical FC07 precedent (`examples/family/contracts/FC07-gift-simple/
  cardalog/port.clog:6`, `datum(D, gift_datum(Beneficiary))`); datum schema
  modules are recorded A6 unresolvable products (CLG-15 table last row;
  identical disclosure in accepted CU-038:87-90).
- `:- plutus(v3).`, `:- export_validator(beneficiary_grab/1).`,
  `:- traversal_bound(tx_signer/2, signatories_of(1)).` — fixture:5-7 verbatim;
  the bound is the fixture's own for the same relation and mode (Beneficiary
  bound in head, fixture:18).
- Head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef,
  just(gift_datum(Beneficiary))))` — fixture:10-17 form exactly (one-field
  datum instead of two; `_Redeemer`/`_TxOutRef` named ignores, each used once,
  CLG-05/LD-D1). Body `tx_signer(TxInfo, Beneficiary).` — fixture:18 form
  (CLG-06).
- Comments are `%`-only (CLG-01); no `/* */`, `#`, or foreign markers. No
  invented directives, no Mercury declarations, no `->`/`;`/cut/`findall`
  (CLG-08), no hand positional accessors (CLG-04), no embedded UPLC or
  pseudo-imports (A7), no cross-language leakage. Purpose is structural, not
  a `:- purpose/1` invention (CLG-03).

Route behavior was not used as the legality test: the artifact exits nonzero
on the locked surface (reproduced below, class 6), which is the expected
pre-lock-route evidence per the style guide read-first item 1 and
HARNESS.md:74.

## 3. Idiomaticity (quality) — PASS

The code is the canonical FC07 gift policy rendered on the locked fixture
skeleton — the fixture minus the deadline leg this source does not have,
which is the best available idiomatic shape for a give/grab gift validator.
Naming is policy-descriptive (`beneficiary_grab/1`, `Beneficiary`,
`gift_datum/1`) per CLG-14/CLG-03; the traversal bound is the fixture's
verbatim bound. The long `%` provenance/traceability header matches uniform
accepted campaign practice (CU-141, CU-038, CU-169). Lane id
`w6-cu-231-cardalog` follows the wave-scoped convention uniform across
accepted waves (W4 CU-141 `w4-cu-0141-cardalog`, W5 CU-214
`w5-cu-0214-cardalog`, W6 CU-169 `w6-cu-169-cardalog` — the same-wave CU-169
form passed its w6-r1 ACCEPT review), so no deviation from accepted
precedent. (The style guide CLG-19(2)'s literal `wave-<unit-slug>-cardalog`
spelling lags this uniform practice — a guide/practice drift for the
controller, not an artifact defect.)

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md (cardalog
entries) was audited; none overstated, none fabricated:

- Source-sha "hash-verified this session" — true (I recomputed: match).
- Offchain.hs/Haskell.hs sha256s — recomputed, both match.
- All driver/guide/stack.yaml line citations — read at the pin, all carry the
  claimed content (Pluto.hs:11-19; Haskell.hs:22-28; Offchain.hs:39,43-48,47,61;
  Main.hs:126-139; GUIDE.md:709,781,1151; stack.yaml:176-185 pins plutus
  `ae5f8b3ff…963b8`, and it is indeed not locally checked out — the disclosed
  non-verification is honest).
- "zero trace tokens in code lines tree-wide" — reproduced: my
  `sed 's/%.*//'` + `grep -i trace` sweep over all 127 campaign `.clog` files
  returned no code-line hits.
- Dead-binding occurrence counts — reproduced exactly (each = 1).
- CU-141 / CU-038 / CU-148 precedent citations — verified in those units'
  artifacts and LIMITATIONS.
- "125 .clog files at sweep time, concurrent sibling lanes still landing" —
  count now 127; consistent with the disclosed live-count caveat.
- Sibling note (all four siblings read the same ABI / wrapped one-field datum)
  — consistent with the unit's own LIMITATIONS sections (cabol "Constr 0
  [key]", adabasic "one-field BeneficiaryDatum record", karda "tag-0
  single-field record", pascard "one-field record encoding") and all four
  sibling artifacts present in the unit directory.
- No fidelity is overstated: the datum wrap is disclosed as the one deviation
  with the correct net-relation direction; the fail-open CU-148 alternative is
  explicitly refused; the Pluto ToData instance line is disclosed as
  unverifiable here.

## 5. License/provenance (blocking) — PASS (A1, A8)

Header (artifact:1-12) carries all required fields: unit id, corpus row
CC-0231, repo Plutonomicon/pluto, pin e0b3263…, path, source sha256, license
Apache-2.0, purpose spending, base commit 2c2700dcc…, date 2026-09-30, lane
w6-cu-231-cardalog, reviewer `queued` — correct for a first-round artifact
(never previously reviewed; the ask's "queued-plus-reviewer-id only after an
earlier round" rule). Apache-2.0 matches the pinned repo's LICENSE (read:
"Apache License / Version 2.0") and `waves/W6-selection.md:42`. No
GPL/AGPL exposure (A8).

## 6. Parse evidence (blocking) — PASS (A5, A6)

VERIFICATION.md (cardalog section, :37-42) records the mechanical gate:
command, exit 1, state parse-rejected-route-prelock, first diagnostic
`cardalog check: CLOG-LC2-E-PARSE: …CU-231….clog:161:43-161:43:`. I reproduced
it myself from the repo root:

```
$ _build/install/default/bin/cardalog check \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.clog:161:43-161:43: invalid character '['
EXIT:1
```

Exit, diagnostic prefix and span match VERIFICATION.md exactly (their log
elides the trailing message text; my run supplies it: `invalid character '['`).
Column 43 of artifact line 161 is the `[` of the `module/2` export list — the
identical locked form and error class as the fixture's own baseline rejection
(HARNESS.md:74, `1:33 invalid character '['`; style guide read-first item 1).
The rejection therefore stems from a sanctioned locked form, not an
unsanctioned construct.

**A6 determination: confirmed (a6_confirmed = true).** (a) Every locked-surface
form the artifact uses is authority-sanctioned — fixture-attested skeleton
plus the CLG-15-recorded A6 datum-module import (class 2 above). (b) The parse
failure is reproduced by me and logged in VERIFICATION.md.

---

## Non-blocking observations (recorded, no revise round required)

- **O-1 (LIMITATIONS completeness, minor).** The cardalog LIMITATIONS bullet on
  traces names only the policy-bearing label `"beneficiary's sig missing"`
  (:58). The four observation-only debug traces inside the mapped walk
  (`"Head"` :14, `"Tail"` :15, `"hasElem: empty"` :31, `"hasElem: eq"` :33)
  are covered only by the general no-trace-spelling bullet and the header's
  walk-mapping items, while the cabol/pascard sections of the same unit
  enumerate them. No acceptance effect (pure instrumentation inside helpers
  that are wholesale-mapped by a recorded disposition); wording tightening at
  the controller's option.
- **O-2 (sweep wording, minor).** Header claim "campaign-wide sweep this
  session: zero bare-variable payloads in any artifact's just() position"
  (artifact:61-63) holds under the payload-vs-ignore reading: my tree-wide
  sweep found zero non-underscore `just(<Var>)` in any code line (only two
  hits, both inside `%` comments). The single underscore case,
  CU-214:206 `just(_ExpectedVoter)`, is a CLG-05 named ignore that the
  campaign's own W5-r1 CU-214 cardalog review explicitly classified as a
  grounded ignore ("novel composition … `_ExpectedVoter` is a CLG-05 named
  ignore"), not a payload binding. Suggest future sweeps say "zero
  non-ignore bare-variable payloads" to preclude the reading ambiguity.

## Checks run (this session, by me)

1. `shasum -a 256` on the artifact and validator.pluto — both match the
   expected/recorded hashes (above).
2. `shasum -a 256` on Offchain.hs and Haskell.hs at the pin — match the
   header's two hash claims.
3. Read validator.pluto in full (63 lines); read Pluto.hs, Haskell.hs,
   Offchain.hs (35-65), Main.hs (126-139), GUIDE.md (705-712, 778-783,
   1148-1153), stack.yaml (174-186), LICENSE at the pin — all cited line
   claims verified.
4. Occurrence-count grep over validator.pluto for all 16 prelude bindings —
   dead-binding counts verified (compose/traceIfTrue/cons/nil/fst/snd = 1
   each).
5. `_build/install/default/bin/cardalog check <artifact>` from the repo root —
   exit 1, `CLOG-LC2-E-PARSE … :161:43-161:43: invalid character '['`
   (reproduces VERIFICATION.md).
6. Trace sweep: `sed 's/%.*//'` + `grep -i trace` over the artifact — zero
   code-line hits; tree-wide over all 127 campaign `.clog` files — zero
   code-line hits.
7. Bare-variable `just()` sweeps: `grep "just(_"` (one hit: CU-214:206, an
   accepted named ignore) and `grep "just([A-Z]"` excluding `just(_` (two
   hits, both `%` comments) — see O-2.
8. Cross-checked style authorities: locked fixture (full read), FC07
   port.clog (full read), style guide cardalog.md (full read), Phase 8
   authority §cardalog LD-D1/LD-D2 (extracted), HARNESS.md cardalog baseline.
9. Precedent verifications: CU-141 LIMITATIONS wrap wording (:22, :52), CU-038
   datum-module/payment_key_hash paragraph (:85-90) and skeleton (:93-95),
   CU-148 LIMITATIONS off-chain-scope entries, CU-169 w6-r1 ACCEPT review
   (lane-id and reviewer-field conventions), W6-selection.md row 231.

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the
  `_build/install/default/bin/cardalog` binary already existed and is what
  both VERIFICATION.md and my reproduction used.
- I did not deep-read the four sibling artifacts (.cabol/.pascard/.abas/.karda)
  in full; sibling-consistency is the controller's per-unit reconciliation. I
  verified their presence and their LIMITATIONS-level agreement on ABI, datum
  wrap and net relation only.
- I did not verify the Pluto ToData instance for PubKeyHash at the plutus pin
  (`ae5f8b3…`) — not locally checked out; the artifact itself discloses this
  as unverifiable, and the datum-wrap deviation does not depend on it (the
  wrap is recorded either way).
- I did not audit campaign ledgers (units.jsonl, catalogue-map.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — out of reviewer scope and
  write-prohibited; W6-selection.md:42 was used as the row cross-check.
- I did not run the other four routes' parse gates (out of scope for this
  cardalog artifact review).
- `cardalog parse` was not run — not a subcommand (style guide read-first
  item 1); `check` is the mechanical gate the ask names.

## Verdict

**ACCEPT** — accepted-pending-route per A6 (a6_confirmed: true): the locked
surface is authority-sanctioned throughout, the parse rejection is the
sanctioned-form pre-lock rejection, reproduced and logged. Zero blocking
findings; O-1/O-2 are wording notes only.
