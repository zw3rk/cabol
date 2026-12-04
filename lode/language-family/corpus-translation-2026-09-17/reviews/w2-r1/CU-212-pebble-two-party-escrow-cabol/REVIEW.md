# REVIEW — CU-212-pebble-two-party-escrow × cabol (W2 round 1)

**Verdict: REVISE** (one blocking finding, class 1 fidelity-recording / CBL-28
net-relation consistency; wording-only corrections, no surface-form change).
a6_confirmed: **true** — every locked-surface form used is authority-sanctioned
and the pre-lock route rejection is reproduced and logged (§6 below).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.cabol`
- Source of record: `HarmonicLabs/pebble@9f1ee2edb7d8a9e12093146bf0757118ac957ae1:examples/two-party-escrow/src/index.pebble`
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md). Review executed 2026-09-26 (system date); dispatch header named
  reference date 2026-09-22. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review round 1 (plan T-21).
  Reviewer is not the authoring lane.

## Finding F-1 (REVISE, class 1 / CBL-28): net-acceptance-relation sentences contradict the recorded per-fence direction

The artifact and LIMITATIONS correctly quantify a ≤1 ms weaker direction per
time fence under strict (open) validity bounds, and then state an unqualified
"never weaker" slogan that contradicts it:

- Artifact banner, `CU-212-pebble-two-party-escrow.cabol:129-140`:
  line 130-132 records "refund/settle neither weaker nor stronger (… fences
  exact under inclusive validity bounds, **at most one millisecond weaker per
  fence under strict bounds**)" — then line 140 closes with
  "**Never weaker than the source.**"
- `LIMITATIONS.md` cabol section, final bullet: "…time fences … **at most one
  millisecond weaker per fence under strict bounds**" (line 28) and then
  "recover corner: … strictly stronger; **never weaker anywhere**" (line 29).

The weakening itself is real and correctly derived elsewhere in the same text:
the source compares the RAW `IntervalBoundary` value (index.pebble:50
`txLatest <= deadline`, :81 `txEarliest > deadline`; preludeTypesSrc.ts:226-229
shows `isInclusive` exists and index.pebble never reads it), while the locked
surface exposes closure-adjusted effective endpoints
(`src/cps/transform_v3_helpers.ml:2099-2113` doc: strict upper → −1 ms, strict
lower → +1 ms). Under a strict bound the artifact therefore accepts a bound
value the source's raw comparison rejects (one millisecond of slack per fence).
Disclosed — but then contradicted by the closing slogan in both files.

Why REVISE and not REJECT: the weaker direction is disclosed with full
derivation in the same paragraph and in LIMITATIONS; nothing is concealed or
fabricated, and the parse evidence is genuine (reproduced, §6). Campaign
precedent treats a false/contradictory net-relation claim as a REVISE
correction, not dishonesty (pilot-t17 §5: CU-017 cardalog's false
"fail-closed" claim was corrected by an exact replacement sentence in round 1
and the artifact was later accepted; CBL-28 requires the net-relation
sentence). The defect is wording, not evidence.

Exact corrections for the fresh revise lane (wording only; no code, no
surface-form change):

1. `CU-212-pebble-two-party-escrow.cabol` banner line 140 — replace
   `*     corner: a present-but-malformed datum rejects at the LINKAGE`
   … `*     Never weaker than the source.`
   the final sentence with:
   `*     boundary where the source's recover would claim it. Under`
   `*     inclusive validity bounds never weaker than the source; under`
   `*     strict bounds the two fences are each at most one millisecond`
   `*     weaker, as recorded above.`
2. `LIMITATIONS.md` cabol section final bullet — replace
   "strictly stronger; never weaker anywhere" with
   "strictly stronger on this corner; the only weaker directions are the two
   recorded per-fence strict-bound slacks of at most one millisecond each".
3. (same scope) banner line 129-130 head phrase "refund/settle neither weaker
   nor stronger" already carries the parenthetical quantification; after
   correction 1 the paragraph is internally consistent. No change required
   there beyond what corrections 1–2 imply.

## Per-class audit

### 1. Fidelity (blocking) — one finding (F-1, above); the translation itself traces completely

Every policy-bearing element of `index.pebble` (96 lines, read in full) traces
to the artifact or to a recorded LIMITATIONS entry:

- params buyer/seller/price (index.pebble:33-35) → `WS-BUYER`/`WS-SELLER`
  `PIC X(28) VALUE SPACES`, `WS-PRICE PIC S9(18) COMP-5 VALUE 0`
  (artifact:164-167). CBL-30(3) disclosed-placeholder is the sanctioned choice
  here because datum relocation would change the policy — the source documents
  params-as-address-proof (index.pebble:17-19). Recorded: LIMITATIONS cabol
  bullet 4; banner:93-102. Fail-closed as shipped (28 space bytes match no key
  hash) — stated and correct.
- datum = one state Escrow `Constr 0 [deadline]` (index.pebble:37-39; driver
  escrow.ts:10,42-43) → `ESCROW-DATUM USAGE DATA TAG 0 OPTIONAL` /
  `DEADLINE USAGE POSIX-TIME` (artifact:212-213). ✓
- redeemer numbering accept=Constr 0 / refund=Constr 1 / settle=Constr 2,
  recover shares Constr 0 and fires only when the datum does not parse
  (escrow.ts:12-17 — verified against the pinned driver) →
  `EVALUATE MATCHING REDEEMER WHEN CONSTR 0/1/2 (), WHEN OTHER REJECT`
  (artifact:222-245), with tag 0 split on `IF ESCROW-DATUM IS NOT OMITTED`
  (artifact:227-229) so the omitted-datum case falls through to `ACCEPT.` —
  the bare recover. ✓ faithful, including the WHEN OTHER reject for
  non-0/1/2 tags (no such endpoint exists in the source).
- accept legs in source order (index.pebble:41-70 → artifact:248-300):
  1. seller signs (:45) → `VALIDATE SIGNATURE OF WS-SELLER` (:254) ✓
  2. Finite upper `txLatest <= deadline` (:49-50) → `CALL "tx-valid-to"` +
     `IS GREATER THAN … REJECT` (:263-266) ✓; infinite/missing upper errors
     the probe exactly as the source's Finite destructure fails
     (transform_v3_helpers.ml:2099-2113, verified: "on a NegInf / PosInf …
     the underlying PUnConstrData navigation will error at runtime").
  3. exactly one input at own payment credential (:54-56) →
     `CALL "count-tx-inputs-at-script" USING WS-OWN-HASH … IS NOT EQUAL TO 1
     REJECT` (:272-277) ✓ with the self-hash placeholder recorded
     (LIMITATIONS bullet 3; CU-040:100-108 precedent verified verbatim).
  4. seller paid >= price (:61-64) → `CALL "value-paid-to-pubkey" …
     IS LESS THAN WS-PRICE REJECT` (:284-291) ✓; first-output vs sum
     divergence recorded (LIMITATIONS bullet 2) and correctly judged
     subsumed by the terminal reject.
  5. inline TxOutRef payment tag (:66-69) → keyed fail-closed
     `REJECT BECAUSE "ESCROW PAYMENT TAG NOT EXPRESSIBLE"` (:300) per
     CBL-28(b); inexpressibility verified: the payment goes to the seller's
     PUBKEY credential (index.pebble:62 `Credential.PubKey`) and the
     read-output-datum-field-* helper only proceeds on script credentials —
     `src/cps/transform_v3_helpers.ml:4638-4645` `TIf (TVar is_script,
     check_hash, continue)` with `PEq cred_tag one_int`. Double-satisfaction
     rationale matches the source's own comment (:59-60). ✓
- refund (index.pebble:72-82 → artifact:302-313): buyer signs (:76 → :310);
  raw lower `txEarliest > deadline` (:80-81) →
  `VALIDATE TIME-RANGE … IS AFTER DEADLINE OF ESCROW-DATUM` (:312-313) —
  correct strict spelling per CBL-27 logic (IS AT OR AFTER would be the
  CU-041 one-tick fail-open on closed bounds); effective-vs-raw 1 ms slack
  under strict bounds recorded (F-1's subject).
- settle (index.pebble:84-89 → artifact:315-323): both signatures, exact. ✓
- recover (index.pebble:92-95 → artifact:223-229 fall-through): no checks. ✓
  Malformed-present-datum corner (source recover accepts; artifact rejects at
  the LINKAGE boundary) is recorded in banner:36-38,136-140 and LIMITATIONS —
  grounded in LD-C3 ("Missing and extra fields reject", PHASE8 LD-C3 detail
  section, verified in the authority HTML).
- Off-chain drivers (escrow.ts build*/preprod) correctly out of scope
  (banner:151-155).

No silent simplification found. Purpose preserved: spending (all four source
endpoints are `spend` — index.pebble:41,73,85,95; artifact header states
`purpose: spending` per CBL-04's tagged-linkage exception).

### 2. Surface legality (blocking) — clean

Every form is sanctioned by LOCK, the Phase 8 authority, the style guide, or
an attested accepted sibling:

- Tagged positional LINKAGE (`USAGE DATA TAG 0/1`, `FILLER USAGE DATA` + `*>`
  tails, `POSIX-TIME-RANGE`, `PAYMENT-KEY-HASH OCCURS DYNAMIC`, `BYTE-STRING`,
  `INTEGER`, `OPTIONAL`) — identical in kind to LOCK:10-43 (read in full);
  LD-C3 detail text verified in PHASE8-DESIGN-ACTIONS.html ("One inline,
  tagged LINKAGE record with ordered positional fields… Missing and extra
  fields reject").
- No `SCRIPT-PURPOSE.` — correct per CBL-04's locked-tagged-linkage exception
  (LOCK carries none; purpose stated in banner).
- `EVALUATE MATCHING REDEEMER WHEN CONSTR n ()` — CBL-15; empty-bind `()`
  attested in accepted siblings CU-138:234,237 and CU-005:119,129,133.
- `IF ESCROW-DATUM IS [NOT] OMITTED` — LOCK:47 omission guard.
- `VALIDATE SIGNATURE OF <WS leaf> USING TX-INFO OF SCRIPT-CONTEXT` — CBL-17;
  WS-leaf composition attested at CU-205:155, CU-024:321, CU-007:231,
  CU-031:154 (all four line numbers verified by grep; self-flagged in
  banner:142-145).
- `CALL "tx-valid-to"`, `CALL "count-tx-inputs-at-script"`,
  `CALL "value-paid-to-pubkey"` — all three are registered LD-C4 canonical
  builtin spellings (`src/cps/transform.ml:3570,3572,3573`, "V3 ScriptContext
  probes" registry) with accepted-sibling precedent (CU-089:164; CU-040:251,
  350, 420, 447, 469).
- `PIC X(1) VALUE x""` lovelace selector — CU-040:156-158 idiom (verified).
- `VALUE SPACES` disclosed placeholders — CBL-30(3), CU-084:50 spelling
  (verified).
- Word relationals only (CBL-13); distinct REJECT literals per policy branch
  (CBL-07); `ACCEPT.` last; `END CONTRACT CU-212-PEBBLE-ESCROW.` (CBL-01).
- No COPY/imports/embedded UPLC/host-language leakage (CBL-24, A7); single
  self-contained file.
- Per-arm datum guards INSIDE the EVALUATE deviate from CU-138:232-233 /
  CU-005:117-118 outside-gating — self-flagged in banner:146-149 with a sound
  justification: gating datum-present outside would make tag-0 + omitted
  datum reject, stranding the source's bare recover (which shares Constr 0
  per escrow.ts:16-17 and must stay reachable with an OMITTED datum). The
  composition uses only sanctioned forms; reviewed and accepted as legal.

### 3. Idiomaticity (quality) — clean

Reads like the canonical set: verb-noun paragraphs (VALIDATE-ESCROW,
CHECK-ACCEPT/REFUND/SETTLE — CBL-20), numbered policy steps as comments
(CBL-23 / FC04 pattern), WS- prefixes (CBL-21), PIC conventions (CBL-22:
X(28) key hashes, X(32) tx-id, S9(18) COMP-5), Area A/Area B column
discipline (CBL-02), four divisions in fixed order (CBL-01), provenance in
the `*` banner (CBL-03), long design banner within the FC05:6-32 / CU-040
corpus norm. No non-idiomatic-but-legal construct worth a rewrite.

### 4. Honesty (blocking) — clean apart from F-1's contradictory slogan (scored under class 1 per pilot-t17 §5 precedent)

Independently audited LIMITATIONS/SOURCE claims, all found accurate:

- "read-output-datum-field-* matches script credentials only,
  transform_v3_helpers.ml:4640-4645" — verified (script-tag gate at
  4638-4645).
- "tx-valid-to runtime error on infinite upper,
  transform_v3_helpers.ml:2099-2113" — verified (doc comment: PUnConstrData
  navigation errors on NegInf/PosInf; closure honoring +1/−1 ms also
  confirmed there).
- "no self-hash binding on this surface (CU-040:100-108)" — verified
  verbatim at CU-040:100-108.
- Textual checks claimed: "6/6 IF-END-IF, 1/1 EVALUATE, single END CONTRACT,
  line widths <=72 except the sha256 token line" — reproduced: 6 END-IF, 1
  END-EVALUATE, 1 END CONTRACT; `awk` width sweep shows only line 6 (the
  sha256 token, len 87) over 72 columns.
- Driver citations escrow.ts:6-8 (plain UPLC constants), :12-17 (redeemer
  numbering + recover sharing tag 0), :50-54 (txOutRefData = Constr 0 [B id,
  I index]), :83-85 ("invalidAfter must sit at or before the deadline"),
  :119-123 ("invalidBefore must be strictly past the deadline") — all
  verified line-by-line against the pinned offchain/escrow.ts.
- preludeTypesSrc.ts:226-234 (IntervalBoundary carries isInclusive; the
  source reads only `.boundary`) — verified at 226-234 and
  index.pebble:49,80.
- "no parse/compile run (forbidden by the work order)" by the lane +
  controller-run mechanical gate in VERIFICATION.md — consistent pair; the
  gate is real (reproduced, §6). Lane uncertainties (uncompiled pebble
  encodings taken from the driver header; tx-valid-to equivalence grounded
  not executed) are disclosed, not hidden.
- The `reviewer: queued` token is correct per CBL-30(1) (first review round).

### 5. License/provenance (blocking) — clean

Header carries every A1 field: unit-id, corpus-row CC-0212, source-repo,
pinned commit `9f1ee2edb7d8a9e12093146bf0757118ac957ae1`, source-path,
source-sha256 (matches my own shasum), license Apache-2.0 (verified against
the repo's LICENSE file: "Apache License Version 2.0, January 2004"),
purpose spending, base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`,
date, lane `w2-cu-0212-cabol` (matches the accepted W1 convention
`w1-cu-0211-cabol` / `w1-cu-0040-cabol` / `w1-cu-0089-cabol` per CBL-30(2)),
reviewer `queued`. Banner date 2026-09-24 vs SOURCE.md translation date
2026-09-26 is the accepted campaign norm (accepted W1 sibling CU-211:
banner 2026-09-22 vs SOURCE.md 2026-09-23) — noted, not a finding.

### 6. Parse evidence (blocking) — clean; a6_confirmed = true

VERIFICATION.md records: command `dune exec cabol -- parse <artifact>`
(executed via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic at 182:36 on the
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line.

Reproduced by this reviewer (from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.cabol:182:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.cabol:182:36: Syntax error

 182 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?
EXIT=1
```

First diagnostic line matches VERIFICATION.md and the dispatch's expected
line exactly; exit 1 matches. The failure is the documented A6 pre-lock
rejection of the sanctioned `USAGE DATA TAG 0` form (identical failure mode
as LOCK at 10:36 per the style-guide §"Surface-baseline caveat", verified
2026-09-22 there). VERIFICATION.md's diagnostic field truncates the tail
("Did you me" vs the full "Did you mean 'IF'?") — cosmetic; the recorded
substance (line:col, Syntax error, source line, caret, Unknown keyword '0')
is complete and accurate. A6 determination: (a) every locked-surface form
used is authority-sanctioned (§2); (b) the parse failure is reproduced and
logged. **a6_confirmed = true.**

## Checks run (all by this reviewer, this session)

- `shasum -a 256` artifact → `b005e4530b6f6243357bc1063c6afd87058f18a8f17781eac6f45af7bc64660d` (matches dispatch); source → `01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff` (matches dispatch and SOURCE.md/header).
- Full reads: artifact (325 lines), index.pebble (96 lines), offchain/escrow.ts (176 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK fixture (56 lines).
- `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic reproduced (above). Binary present (symlink to `../../../default/src/cabol.exe`); no build run (forbidden).
- grep/sed verification of: transform.ml:3570-3573 builtin registry; transform_v3_helpers.ml:4630-4650 (script-credential gate) and :2090-2118 (tx-valid-to doc); CU-089:50-70,163-164; CU-040:95-112,150-160,251,447; CU-084:46-50; CU-005:117-146 (`IS AFTER` at 142-143); CU-138:232-243; CU-205:155; CU-024:321; CU-007:231; CU-031:154; LD-C3/LD-C4 sections of PHASE8-DESIGN-ACTIONS.html; pebble LICENSE head; W1 lane-id headers.
- `awk` line-width sweep of the artifact (only line 6 > 72 cols, the sha256 token — as LIMITATIONS claims).
- Structural counts: 6 END-IF, 1 EVALUATE/END-EVALUATE, 1 END CONTRACT (as LIMITATIONS claims).

## Not checked

- No compilation beyond `parse` (the pre-lock route is the named gate; UPLC
  lowering of the locked surface is not reviewable at this base).
- Pebble source not compiled (forbidden and unnecessary; encodings rest on
  the pinned driver's own header, disclosed by the lane).
- Campaign ledger files (coverage.jsonl etc.): not present under
  `lode/language-family/corpus-translation-2026-09-17/`; lane-id convention
  verified against accepted W1 artifact headers instead. Ledgers not
  modified (hard law).
- On-chain reachability of strict (open) validity bounds under the Cardano
  ledger's script-context construction — the artifact's own text does not
  rely on it; F-1 orders the text to be consistent either way.
- The sibling artifacts of this unit (adabasic/cardalog/karda/pascard) —
  out of scope for this single-artifact review; their LIMITATIONS sections
  were read only as context for shared-source claims.

## Verdict restated

**REVISE** — correction set F-1 (three wording edits, two files, no
surface-form change). Once applied, this artifact is acceptable as
`accepted-pending-route` (a6_confirmed, route rejection reproduced and
logged). Fresh revise lane per L-5; this is round 1 of at most 2.
