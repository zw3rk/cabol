# REVIEW (W3 round 1) — CU-013-cardano-foundation-template-decentralize x cabol

**VERDICT: REVISE** — **a6_confirmed: true**; parse state `parse-rejected-route-prelock`
reproduced this session (exit 1, diagnostic at 159:36 `Unknown keyword '0'` — the expected
pre-lock rejection of the LOCK-sanctioned `USAGE DATA TAG 0` form, artifact:159). Classes 2
(surface legality), 5 (license/provenance), and 6 (parse evidence) pass clean; class 4
(honesty) carries no REJECT grounds (every testable companion claim verified true; see §4).
Two blocking corrections remain:

- **F-1 (class 1, fidelity / A2):** the continuing-output legs of identity.ak:57-58 filter by
  **full `Address` equality** (payment + staking credential); the artifact's census/read/sum
  probes match on the **payment credential only**, and neither the banner nor the cabol
  LIMITATIONS section records the difference. Every accepted precedent unit using these
  probes against a full-address source discloses it (CU-008:35,38; CU-011:30; CU-016:14).
  The banner additionally claims "exact on … both censuses" (artifact:108-109), which is
  overstated on the address-granularity dimension.
- **F-2 (class 3, idiomaticity / CBL-28):** the cabol section of LIMITATIONS.md has no
  net-acceptance-relation sentence, which CBL-28 makes mandatory for every LIMITATIONS
  language section; all four sibling sections carry one (LIMITATIONS.md:37, 52, 66, 86) and
  the banner already contains the text (artifact:102-115).

Exact corrections are spelled out in §7. This is round 1; at most 2 revise rounds apply
(plan L-5).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.cabol`
- Artifact sha256: `68afb17b6e07f135521a9c97f5f41561e5f1aac19f9c29f01bfde9537319b0a1`
  (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0013 (Cardano Foundation template — Decentralized identity (Aiken);
  category Identity / credential; license MIT — MIT re-verified this session against the
  corpus checkout's `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE`,
  "MIT License … Copyright (c) 2025 Cardano Foundation")
- Source of record: `identity.ak` at pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`,
  sha256 `8619fa852e75cc0a25ed758154523c7dccbfd3291a53c4516c717307b5ca1b8a` (re-computed
  this session; matches SOURCE.md:9 and the artifact banner line 6); 202 lines, read in full
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Post-base src/ deltas
  touch only `src/uplc/*` and `src/cps/optimize.ml`
  (`git diff --name-only 2c2700dcc..HEAD -- src/cps/ src/parser/` → `src/cps/optimize.ml`
  only), so the parser route and the probe dispatch table (`src/cps/transform.ml`,
  `src/cps/transform_v3_helpers.ml`, `src/cps/transform_expr.ml`) read this session are
  byte-identical to the baseline pin.
- Controller ledger cross-check (read-only): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
  row for this artifact records lane `w3-cu-0013-cabol`, `parse-rejected-route-prelock`,
  sha256 `68afb17b…` — consistent with this review's inputs. The W3 controller gate staging
  (`corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl`) carries the same sha256.

## Reviewer identity

Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md); date 2026-09-27;
campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 review round 1
(campaign plan T-21). Reviewer is not the author lane; the translator's self-report was
never seen or requested (bias control, plan §9). SOURCE.md / LIMITATIONS.md /
VERIFICATION.md claims were audited against reality; none were credited as proof.

## 1. Fidelity (blocking) — one finding (F-1)

Source legs traced to the artifact (identity.ak line → artifact line), all legs either
present or recorded in LIMITATIONS.md except as noted in F-1:

| Source leg | Artifact | Status |
|---|---|---|
| :50 `find_input(inputs, spent_ref)` | `count-tx-inputs-at-script == 1` (281-285) | expressed; strengthening for multi-identity spends disclosed (banner 111-113; LIMITATIONS:16) |
| :54 `expect InlineDatum(input_data)` (input side) | boundary decode only | recorded gap (banner 37-45; LIMITATIONS:12) |
| :55 `expect IdentityDatum{owner,delegates}` | `IDENTITY-DATUM USAGE DATA TAG 0 OPTIONAL` with `ID-OWNER` / `ID-DELEGATES` (191-193) | expressed; tag/arity-not-reverified caveat recorded (LIMITATIONS:13) |
| :57-58 filter outputs by spent input's **full address** | `count-tx-outputs-at-script` keyed on `WS-OWN-HASH` (290-295) | **payment-credential-only matching NOT disclosed — F-1**; the spent-address→own-hash substitution IS disclosed (banner 65-70; LIMITATIONS:15) |
| :62 `length == 1` / :63 `head` | `== 1` census + read probes | expressed |
| :67-68 output inline-datum decode | `read-output-datum-field-bytes`/`-data` (301-304) | expressed; probes verified fail-closed on missing output / non-inline datum (transform_v3_helpers.ml:4744 `mk_error "matched output lacks inline datum"`, :4778 `mk_error "no output found at expected script-hash"`) |
| :70 `owner_signed = key_signed(extra_signatories, owner)` | `VALIDATE SIGNATURE OF ID-OWNER … USING TX-INFO …` (215-216), hoisted before dispatch | expressed; hoist mirrors the source's own ordering (:70 precedes the `when`) |
| :78 `new_state.owner == new_owner` | `FUNCTION EQUALS-BYTES(WS-NEW-OWNER, TO-NEW-OWNER)` (230-234) | expressed |
| :79 `new_state.delegates == delegates` | `CALL "data-equals"` → `WS-EQ = 1` (222-229) | expressed; `data-equals` returns 1/0 verified at transform.ml:2968-2984 |
| :80, :95, :107 `input_value == output_value` | `sum-input/output-value-at-script` lovelace equality (308-316), hoisted | expressed lovelace-only; native-token corner recorded (banner 95-98; LIMITATIONS:11); hoist disclosed as conjunct reorder (LIMITATIONS:17) |
| :89, :103 owner unchanged | `EQUALS-BYTES(WS-NEW-OWNER, ID-OWNER …)` (240-245, 262-267) | expressed |
| :90-91, :104-105 `has_delegate` membership legs | — | recorded gaps (banner 80-86; LIMITATIONS:9); CBL-25 confirms no list-membership spelling exists |
| :92, :106 length ±1 legs | — | recorded gaps (LIMITATIONS:10); CBL-25 confirms no list-length intrinsic |
| :93 `delegate != owner` | `IF AD-DELEGATE IS EQUAL TO ID-OWNER … REJECT` (246-250) | expressed |
| :94 `valid_before(validity_range, expires)` | `VALIDATE TIME-RANGE … IS BEFORE AD-EXPIRES` (254-255) | expressed; strict upper-bound reading per CBL-27's pinned vodka mirror; IS BEFORE precedents verified at CU-005:127-128, CU-012:271-272, CU-111:185-186 (all ACCEPT) |
| :114-202 Aiken tests | — | not translated; recorded (LIMITATIONS:19); campaign house form |
| purpose | spending; `TAG 1` SPENDING-INFO (183) is the one purpose declaration per LD-C3; no `SCRIPT-PURPOSE.` per CBL-04 | preserved (A9) |

Redeemer ABI: Aiken declaration order TransferOwner/AddDelegate/RemoveDelegate → Constr
0/1/2; the artifact's `WHEN CONSTR 0 (TO-NEW-OWNER)` / `WHEN CONSTR 1 (AD-DELEGATE,
AD-EXPIRES)` / `WHEN CONSTR 2 (RM-DELEGATE)` (218, 235, 256) bind every field of each
constructor in source order (verified against identity.ak:30-34). `WHEN OTHER` rejects
unknown actions as the source's total match does (268-270).

Datum-opt fold: the source's `datum_opt` parameter (identity.ak:42) is never read — verified
by grep (`datum_opt` occurs only at :42); the source re-derives state via `find_input` +
inline-datum decode (:50-55), which is exactly the value the V3 `SPENDING-INFO` optional
datum carries. The fold into one boundary decode (banner 37-45; LIMITATIONS:18) is faithful.

## 2. Surface legality (blocking) — PASS

Every locked-surface form the artifact uses is authority-sanctioned:

- Tagged positional LINKAGE `USAGE DATA TAG 0` / `TAG 1` / `OPTIONAL` / `OCCURS DYNAMIC` /
  `PAYMENT-KEY-HASH` / `POSIX-TIME-RANGE` / `BYTE-STRING` / `INTEGER` (159-193) — LOCK:10-43
  verbatim shape; the 16 TxInfo positional fields match LOCK:12-29 one-for-one (added
  `(census probe)` comment annotations only). LD-C3 text re-verified in
  `phase8-action-ledger.json` ("Put the complete projection in LINKAGE SECTION … Use TAG for
  a Plutus Data constructor alternative … FILLER consumes one unused position").
- `ID-DELEGATES USAGE DATA` opaque datum child (193) — accepted precedent CU-008:210
  (`04 PLAYER-2 USAGE DATA.`), w2-r2 ACCEPT.
- `IF IDENTITY-DATUM IS NOT OMITTED` (213) — LOCK:47.
- `VALIDATE SIGNATURE OF … USING TX-INFO OF SCRIPT-CONTEXT` (215-216) — LOCK:48-49 (CBL-17).
- `EVALUATE MATCHING REDEEMER … WHEN CONSTR n (binds) … WHEN OTHER` (217-271) — CBL-15, FC05
  pattern; `EVALUATE MATCHING REDEEMER` is attested in ≥20 accepted campaign artifacts
  (grep: CU-005/006/008/012/030/047/048/061/086/097/105/131/135/138/147/204/205/210/213…).
  Per-arm bind targets declared as `01 WS-BIND-<ARM>` / `05 <FIELD>` groups (149-155) — the
  FC05 pattern verified at FC05-vault-claim-cancel/cabol/ref.cabol:46-55.
- All seven CALL spellings — attested in the base-pin dispatch table (transform.ml:3573-3601:
  `count-tx-inputs-at-script`, `sum-input-value-at-script`, `count-tx-outputs-at-script`,
  `sum-output-value-at-script`, `read-output-datum-field-bytes`,
  `read-output-datum-field-data`, `data-equals`), each used with its required arity
  (hash / hash+policy+name / hash+literal-index / two operands + RETURNING).
- `FUNCTION EQUALS-BYTES` (230, 240, 262) — grammar catalogue (`docs/CABOL - Formal Grammar
  Specification.md:210`) and implementation (transform_expr.ml:877).
- `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS BEFORE` (254-255) — CBL-27's pinned
  `valid_before` mirror; accepted precedent spellings verified (CU-005:127-128,
  CU-012:271-272, CU-111:185-186).
- `PIC X(1) VALUE x""` lovelace selectors (133-134) — CU-040:157-158 accepted idiom; the
  lovelace selection semantics verified at transform.ml:3374-3413 (empty policy/name →
  lovelace sum path; with identifier operands the general path compares against the empty
  bytestring values, which is precisely the lovelace entry in the Plutus Value map).
- `WS-OWN-HASH PIC X(28) VALUE SPACES` disclosed placeholder (129) — CBL-30(3); CU-084:50
  accepted spelling with the same #151 VALUE-width rationale.
- No CBL-25 banned constructs (no PROGRAM-ID / FILE SECTION / TRANSACTION SECTION / REMARKS /
  COPY / GO TO / invented intrinsics); single self-contained file (CBL-24); no tabs; COBOL
  fixed columns maintained (CBL-02); no `SCRIPT-PURPOSE.` on the tagged linkage (CBL-04).
- The W3 minting-route caveat is inapplicable (spending unit; no FC04 mint forms).

Route behavior is not the legality test (rubric §5): the exit-1 rejection is the expected
pre-lock behavior on LOCK-sanctioned forms, reproduced and logged (§6).

## 3. Idiomaticity (quality) — one finding (F-2)

The artifact reads like an extended LOCK: four divisions in fixed order (CBL-01),
verb-noun paragraphs `VALIDATE-IDENTITY` / `CHECK-STATE-CELL` (CBL-06/CBL-20), `WS-`
scratch prefix and exemplar PIC conventions (CBL-21/CBL-22), column-7 `*` banners and `*>`
tails (CBL-23), distinct REJECT reason literals per branch (CBL-07), numbered policy-step
comments keyed to source line numbers (FC04 style). Deviations from accepted precedent:
none beyond F-2.

**F-2 (CBL-28):** CBL-28 mandates "Every LIMITATIONS language section must state the net
acceptance relation against the source — weaker / stronger / 'neither weaker nor
stronger'". The cabol section of LIMITATIONS.md (lines 7-21) carries no such sentence;
pascard (:37), adabasic (:52), karda (:66) and cardalog (:86) all do, and the pilot forced
exactly this sentence into CU-017's cardalog section (CBL-28's own ground note). The
artifact banner (102-115) already contains the full analysis — the omission is in
LIMITATIONS.md only.

## 4. Honesty (blocking) — PASS (no REJECT grounds)

Every testable companion claim was audited and found true:

- SOURCE.md fields all verified (§5).
- LIMITATIONS cabol claims verified: no list-membership/length spelling exists (CBL-25;
  grammar §6 catalogue lacks them); lovelace-only value equality matches the compiler's
  empty-operand semantics (transform.ml:3374-3413); input-side inline-vs-hashed
  inseparability and continuing-side inline assertion verified against the read-probe
  helper (transform_v3_helpers.ml:4725-4779); `datum_opt`-never-read verified by grep;
  delegate list lazily forced only inside `has_delegate` confirmed (identity.ak:36-38,
  delegates' element shapes otherwise untouched); test block :114-202 confirmed as tests.
- Lane uncertainties are candid and accurate: "CU-123 records the same" X(28) fill-behavior
  caveat verified (CU-123 LIMITATIONS:43); "both halves attested (CU-123, CU-008)" for the
  data-equals composition verified (CU-123:319-352 read probes; CU-008:256+ data-equals on
  opaque USAGE DATA); IS BEFORE grounding verified (§1).
- VERIFICATION.md data reproduced exactly (§6). No fake or overstated verification data.
- The F-1 omission (staking-credential dimension) and the banner's "exact on … both
  censuses" phrasing are bounded and sit alongside an otherwise exhaustive disclosure
  practice (the unit discloses far subtler corners, e.g. the 28-byte typing strengthening);
  judged an oversight repairable in a revise round (class 1), not a concealment pattern —
  so class 4 does not convert this to REJECT.

## 5. License/provenance (blocking) — PASS

Artifact banner (1-12) carries every A1 field: unit-id, corpus-row CC-0013, source-repo,
pinned commit, source path, source sha256 (verified), license MIT (verified against the
corpus checkout LICENSE), purpose spending, base commit, date 2026-09-27, lane
`w3-cu-0013-cabol` (matches coverage.jsonl and the sibling convention `w3-cu-0014-cabol`;
CBL-30(2)), `reviewer: queued` — correct for a first review round (CBL-30(1); never
self-filled). No GPL/AGPL involved (A8).

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

VERIFICATION.md cabol entry: command `dune exec cabol -- parse <artifact>` (via
`_build/install/default/bin/cabol` snapshot), exit 1, state `parse-rejected-route-prelock`,
diagnostic recorded with the `…cabol:159:36` location (text truncated after the location
prefix — the location, which is the load-bearing content, is intact).

Reproduced this session (from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.cabol
examples/.../CU-013-cardano-foundation-template-decentralize.cabol:159:36: examples/.../CU-013-cardano-foundation-template-decentralize.cabol:159:36: Syntax error
 159 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
EXIT: 1
```

Exit 1 at 159:36 — the first locked-surface line (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`),
the same rejection shape LOCK itself produces at 10:36 (style-guide A6 caveat, verified
2026-09-22 at the base pin; parser unchanged since base per §header). Per rubric §5:
(a) every rejected/locked form is authority-sanctioned (§2 enumeration), and (b) the
failure is reproduced and logged → **a6_confirmed = true**; on ACCEPT-equivalent completion
of the revise round the coverage row is `accepted-pending-route`, not plain `accepted`.

## 7. REVISE corrections (exact)

**Correction 1 (F-1, class 1 / A2).** Record the payment-credential-only keying of the
continuing-output legs. Ground: identity.ak:57-58 `list.filter(outputs, fn(output) {
output.address == address })` is full-`Address` equality (payment + staking credential);
`count-tx-outputs-at-script`, `read-output-datum-field-{bytes,data}` and
`sum-{input,output}-value-at-script` match on the payment credential only
(transform.ml:2756-2760 and 3039-3043 doc comments; the read walker inspects only address
field 0 — transform_v3_helpers.ml:4760-4771 `access_field_at addr_flds 0`). Consequence to
state: a continuing output at the same script payment credential with a *different staking
credential* is counted/read/summed where the source's full-address filter excludes it
(weaker corner; staking-credential migration of the state cell is not rejected). Required
edits:
- (a) LIMITATIONS.md cabol section: add a bullet in the CU-011:30 / CU-016:14 register,
  e.g. "continuing-output and value probes key on the payment credential only: the source's
  :57-58 full-address equality additionally pins the staking credential, which these probes
  do not compare (CU-008 recorded gap) — weaker on that corner";
- (b) artifact banner address-keying note (artifact:65-70): add the same sentence;
- (c) banner net-relation (artifact:108-109): replace "exact on owner signature, both
  censuses, …" with wording exact on census *cardinality* but payment-credential-keyed
  (e.g. "exact on owner signature and census cardinalities (payment-credential-keyed), …"),
  and mirror the amended relation in the new LIMITATIONS sentence under correction 2.

**Correction 2 (F-2, class 3 / CBL-28).** Add the net-acceptance-relation sentence to the
cabol section of LIMITATIONS.md, in the register of the four sibling sections
(LIMITATIONS.md:37, 52, 66, 86). The banner text (artifact:102-115) supplies the content;
restate it there with the correction-1 staking corner folded into the "weaker" list
(weaker on membership/length, native-token pinning, input-side inline-ness, and
staking-credential equality; stronger on multi-identity spends, the 28-byte owner typing,
and the unresolved-placeholder fail-closed corner; exact elsewhere).

No other changes are demanded: the artifact body itself (the probe-based translation) is
the campaign-sanctioned spelling of these legs and must not be weakened to satisfy the
pre-lock route (rubric §5).

## Checks run (this session)

- `shasum -a 256` on the artifact → `68afb17b…b0a1` (matches the ask's pin).
- `shasum -a 256` on the corpus source → `8619fa85…1b8a` (matches SOURCE.md / banner).
- `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic at 159:36
  `Unknown keyword '0'` (§6; the exact command named in the ask).
- `grep`/`sed` audits of `src/cps/transform.ml` (dispatch table 3573-3601; data-equals
  2968-2984; census docs 2756-2775/3039-3058; lovelace selection 3374-3413;
  `is_empty_literal_operand` 37-39), `src/cps/transform_v3_helpers.ml`
  (`read_output_datum_field_lookup` 4669-4779), `src/cps/transform_expr.ml` (EQUALS-BYTES
  875-877) — all byte-identical to the base pin (`git diff --name-only 2c2700dcc..HEAD --
  src/cps/ src/parser/` → only `src/cps/optimize.ml`).
- Precedent verification (file + line): CU-005:127-128, CU-012:271-272, CU-111:185-186
  (`IS BEFORE`); CU-084:50 (`VALUE SPACES` placeholder + #151 note); CU-008:210 (opaque
  `USAGE DATA` datum child), CU-008:256+ (`data-equals`); CU-011:188 (record-element
  `OCCURS DYNAMIC`); CU-040:157-158 (`PIC X(1) VALUE x""`); CU-123:319-352 (read probes),
  CU-123 LIMITATIONS:43 (X(28) fill caveat); FC05 ref.cabol:46-55 (WS-BIND pattern);
  grammar doc:210 (EQUALS-BYTES catalogue entry).
- Precedent acceptance status (latest dossier verdict line per unit): CU-005 pilot-r1
  ACCEPT (a6 true); CU-008 w2-r2 ACCEPT (a6 true); CU-011 w2-r1 ACCEPT (a6 true); CU-012
  w2-r1 ACCEPT (a6 true); CU-040 w1-r2 ACCEPT (a6 true); CU-084 pilot-r2 ACCEPT (a6 true);
  CU-111 w1-r2 ACCEPT; CU-123 w2-r2 ACCEPT (a6 true).
- Staking-disclosure precedent: CU-008 LIMITATIONS:35,38,44; CU-011 LIMITATIONS:30; CU-016
  LIMITATIONS:14,16 — all disclose payment-credential-only probe keying against
  full-address sources.
- Sibling net-relation sentences: LIMITATIONS.md:37 (pascard), :52 (adabasic), :66 (karda),
  :86 (cardalog); cabol section (7-21) has none (grep `Net acceptance relation` ×3 hits,
  none in the cabol section).
- `grep -n datum_opt identity.ak` → line 42 only.
- Corpus LICENSE head → "MIT License / Copyright (c) 2025 Cardano Foundation".
- Tab check on the artifact (literal-tab grep) → no hits.
- Phase 8 LD-C3 text re-read from
  `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`.
- Read-only ledger cross-checks: `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
  (CU-013 cabol row: lane `w3-cu-0013-cabol`, `parse-rejected-route-prelock`, sha256
  `68afb17b…`) and `corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl` (same
  sha256, a1_ok true).

## What I did NOT check

- I did not run `dune build`/`make` or recompile anything (ask law); the installed binary's
  provenance is taken as the campaign's snapshot — the reproduced diagnostic matches
  VERIFICATION.md and the LOCK failure shape, so route identity is not in doubt.
- I did not execute any corpus code or any compiled UPLC; fidelity is judged by trace, not
  execution.
- I did not verify the internal CPS semantics of the probes beyond their doc comments and
  the walker code quoted above (e.g. I did not re-derive the bounded/unbounded lookup
  selection's performance implications).
- I did not review the sibling .pascard/.abas/.karda/.clog artifacts of this unit except
  where their LIMITATIONS sections served as cross-checks for F-2/CBL-28 conventions.
- I did not see, request, or reconstruct the translator's self-report (bias control).
- The `x""` zero-length hex literal's byte-level initialization semantics in the compiler
  (padding behavior into PIC X(1)) was not re-derived from compiler source; it is credited
  as the accepted CU-040 idiom, and the lovelace selection claim was verified at the
  operand-semantics level (transform.ml:3374-3413).
