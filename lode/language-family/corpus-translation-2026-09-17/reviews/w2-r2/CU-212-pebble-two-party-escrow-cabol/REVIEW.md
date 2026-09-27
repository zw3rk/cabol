# REVIEW — CU-212-pebble-two-party-escrow × cabol (W2 round 2, final)

**Verdict: ACCEPT** — coverage `accepted-pending-route` (a6_confirmed: the
route rejects authority-sanctioned locked-surface forms; rejection reproduced
and logged). Both round-1 corrections (F-1) are applied exactly, and all six
rubric classes pass on the revised artifact.
a6_confirmed: **true** — every locked-surface form used is authority-sanctioned
and the pre-lock route rejection is reproduced and logged (§2 below).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.cabol`
- Source of record: `HarmonicLabs/pebble@9f1ee2edb7d8a9e12093146bf0757118ac957ae1:examples/two-party-escrow/src/index.pebble`
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md). Review executed 2026-09-26 (system date). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 RE-REVIEW round 2 (plan L-5:
  revise round 1 of <=2 — this is the final round for this artifact).
  Reviewer is not the authoring lane and not the round-1 reviewer instance.
- Round-1 dossier: `reviews/w2-r1/CU-212-pebble-two-party-escrow-cabol/REVIEW.md`
  (REVISE, single blocking finding F-1, class 1 / CBL-28 net-relation
  consistency — wording-only corrections).

## 1. Round-1 correction verification (F-1, all three items)

Round-1 pinned bytes: artifact `b005e4530b6f6243357bc1063c6afd87058f18a8f17781eac6f45af7bc64660d`
(round-1 SHA256SUMS). Verified the pin matches the pre-revise commit blob:
`git show c7aa7641c:<artifact> | shasum -a 256` → `b005e453…660d` (exact
match). Revised artifact sha256 `aeb99fa4105c28c28211febb911cf9610b5a419c90236d85d3c3aaddb0833b6b`
(matches the dispatch record; my own `shasum -a 256`). Working tree clean for
the unit (`git status --porcelain` empty), so working bytes = commit `811403f23`
(the W2 revise-round-1 commit).

**Correction 1 — banner closing slogan: APPLIED EXACTLY.**
`git diff c7aa7641c 811403f23 -- <artifact>` shows exactly one hunk
(`@@ -136,8 +136,11 @@`): the old closing

```
      * datum rejects at the LINKAGE boundary where the source's
      * recover would claim it. Never weaker than the source.
```

replaced by

```
      * datum rejects at the LINKAGE
      * boundary where the source's recover would claim it. Under
      * inclusive validity bounds never weaker than the source; under
      * strict bounds the two fences are each at most one millisecond
      * weaker, as recorded above.
```

— verbatim the prescribed replacement text (round-1 REVIEW.md lines 54-61),
now at artifact:140-143. No other line of the artifact changed.

**Correction 2 — LIMITATIONS cabol-section final bullet: APPLIED EXACTLY.**
`git diff c7aa7641c 811403f23 -- LIMITATIONS.md` cabol hunk: "strictly
stronger; never weaker anywhere" → "strictly stronger on this corner; the only
weaker directions are the two recorded per-fence strict-bound slacks of at
most one millisecond each" — verbatim the prescribed replacement (round-1
REVIEW.md lines 62-65), now LIMITATIONS.md:29. (The same diff also carries
cardalog/pascard section edits — those answer the sibling artifacts' own
round-1 dossiers, outside this review's scope; the cabol section's only change
is the prescribed sentence.)

**Correction 3 — head-phrase consistency: satisfied without further edit, as
prescribed.** Artifact:128-134 retains "refund/settle neither weaker nor
stronger (signature legs exact; fences exact under inclusive validity bounds,
at most one millisecond weaker per fence under strict bounds)"; with the
closing sentence replaced the paragraph is internally consistent: qualified
per-fence slack disclosed at :131-132, stronger corners at :132-134 and
:137-139, and the closing at :140-143 now restates the same qualified relation
instead of contradicting it.

Net consistency re-read in full: banner :128-143 and LIMITATIONS cabol bullets
5-6 (:28-29) now agree — exact under inclusive bounds, at most 1 ms weaker per
fence under strict bounds, strictly stronger on the malformed-datum recover
corner, and no unqualified "never weaker" slogan anywhere. F-1 is resolved.

## 2. Parse evidence (class 6) — reproduced by this reviewer

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.cabol:185:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.cabol:185:36: Syntax error

 185 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?
EXIT=1
```

(run from `/Users/angerman/Projects/zw3rk/cabol`; binary is the prebuilt
symlink `_build/install/default/bin/cabol -> ../../../default/src/cabol.exe`;
no build run, per the hard law). First diagnostic line matches VERIFICATION.md
(cabol section, line 21) and the dispatch's recorded mechanical state
`parse-rejected-route-prelock` exactly; exit 1 matches. The diagnostic moved
182:36 → 185:36 relative to round 1, exactly the +3 lines the correction-1
hunk adds above it — internally consistent. VERIFICATION.md's diagnostic field
still truncates the tail ("Did you me"); substance (line:col, Syntax error,
source line, caret, Unknown keyword '0') is complete and accurate — cosmetic,
as round 1 already judged, not a finding.

A6 determination (rubric §5): (a) the rejected form `01 SCRIPT-CONTEXT USAGE
DATA TAG 0.` (artifact:185) is LOCK-sanctioned verbatim — LOCK
(`test/family/locked_fc01/family_vesting_claim.cabol`):10 carries the identical
line, re-read this session, sha256 `e04afa5e…79e3c` matching the round-1 pin;
(b) the failure is reproduced above and logged in VERIFICATION.md
(regenerated 2026-09-26, header notes "regenerated after W2 revise round 1").
**a6_confirmed = true.**

## 3. Six-class re-score on the revised artifact

### 1. Fidelity (blocking) — PASS (F-1 resolved; trace re-verified)

I re-read the source (`index.pebble`, 96 lines, sha256 `01a193df…9dff` —
unchanged, matches round-1 pin and header) and the full revised artifact (329
lines) and confirm the round-1 trace end to end:

- params buyer/seller/price (index.pebble:33-35) → disclosed `VALUE SPACES` /
  `VALUE 0` placeholders (artifact:168-170; LIMITATIONS cabol bullet 4;
  banner:93-114) — CBL-30(3) disclosed-placeholder is the sanctioned choice
  because datum relocation would change the params-as-address-proof policy
  (index.pebble:17-19). Fail-closed as shipped, correctly stated.
- datum = Constr 0 [deadline] (index.pebble:37-39; driver escrow.ts:9,42-43)
  → `ESCROW-DATUM USAGE DATA TAG 0 OPTIONAL` / `DEADLINE USAGE POSIX-TIME`
  (artifact:215-216). ✓
- redeemer numbering accept=0/refund=1/settle=2, recover shares Constr 0 and
  "is reached only when the datum does not parse as a state" — re-verified
  verbatim at escrow.ts:12-17 (sha256 `9e9671ca…31cf7`, unchanged) →
  `EVALUATE MATCHING REDEEMER WHEN CONSTR 0/1/2 (), WHEN OTHER REJECT`
  (artifact:225-248) with tag 0 split on `IF ESCROW-DATUM IS NOT OMITTED`
  (:230-232) so tag-0 + omitted datum falls through to `ACCEPT.` (:249) — the
  bare recover. Tag 1/2 + omitted datum rejects ("SPENDING DATUM IS REQUIRED",
  :236-238/:242-244), consistent with the pinned reading that recover's
  encoding is Constr 0 only (a non-0 tag with an unparseable datum matches no
  source endpoint). WHEN OTHER rejects non-0/1/2 tags — no such endpoint
  exists; fail-closed is faithful. ✓
- accept legs in source order (index.pebble:41-70 → artifact:251-303):
  seller signs (:45 → :257-258) ✓; Finite upper `txLatest <= deadline`
  (:49-50 → `CALL "tx-valid-to"` + `IS GREATER THAN … REJECT` :266-269) ✓,
  missing/infinite upper errors the probe as the source's destructure fails
  (doc re-verified: `src/cps/transform_v3_helpers.ml:2099-2113` — "honoring
  the Bound closure boolean … −1 when the bound is STRICT … assumes the
  relevant bound is [Finite n]; on a NegInf / PosInf … the underlying
  PUnConstrData navigation will error"); exactly one input at own credential
  (:54-56 → :275-280) ✓ with the no-self-hash placeholder recorded
  (LIMITATIONS bullet 3); seller paid >= price (:61-64 → :287-294) ✓ with
  first-output vs sum divergence recorded (LIMITATIONS bullet 2); inline
  TxOutRef payment tag (:66-69 → keyed fail-closed `REJECT BECAUSE "ESCROW
  PAYMENT TAG NOT EXPRESSIBLE"` :303, CBL-28(b)) — inexpressibility re-verified:
  the payment goes to the seller's PUBKEY credential (index.pebble:62) and the
  read-output-datum-field-* helper proceeds only on script credentials
  (`src/cps/transform_v3_helpers.ml:4638-4645`, `TIf (TVar is_script,
  check_hash, continue)` gate re-read this session). ✓
- refund (index.pebble:72-82 → artifact:305-316): buyer signs (:76 →
  :313-314); raw lower `txEarliest > deadline` (:80-81) → `VALIDATE TIME-RANGE
  … IS AFTER DEADLINE OF ESCROW-DATUM` (:315-316) — the CBL-27 strict spelling;
  the `IS AFTER` precedent re-verified at
  `CU-005-cardano-foundation-template-auction-aike.cabol:142-143`
  (`VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT / IS AFTER EXPIRATION OF
  AUCTION-DATUM`). ✓
- settle (index.pebble:84-89 → artifact:318-326): both signatures, exact. ✓
- recover (index.pebble:92-95 → artifact:226-232,249 fall-through): no
  checks. ✓ Malformed-present-datum corner (stronger) recorded at
  banner:137-143 and LIMITATIONS:29.
- Purpose preserved: spending (all four source endpoints are `spend`). ✓
- Off-chain drivers correctly out of scope (banner:154-158).

No silent simplification; no new fidelity issue introduced by the revise (the
only artifact change is the banner wording).

### 2. Surface legality (blocking) — PASS

No surface form changed in the revise. Every form re-confirmed sanctioned this
session: the tagged positional LINKAGE block (artifact:185-216) is identical
in kind to LOCK:10-43 (re-read in full — `USAGE DATA TAG 0/1`, `FILLER USAGE
DATA` + `*>` tails, `POSIX-TIME-RANGE`, `PAYMENT-KEY-HASH OCCURS DYNAMIC`,
`BYTE-STRING`, `INTEGER`, `OPTIONAL`); no `SCRIPT-PURPOSE.` (CBL-04 locked
exception, purpose in banner); `EVALUATE MATCHING … WHEN CONSTR n ()`
(CBL-15, sections/cabol.md:159); `IF … IS [NOT] OMITTED` (LOCK:47);
`VALIDATE SIGNATURE OF <WS leaf> USING TX-INFO OF SCRIPT-CONTEXT` (CBL-17,
sections/cabol.md:176; LOCK:48-49); the three `CALL` probes are registered
LD-C4 canonical spellings — re-verified at `src/cps/transform.ml:3565-3574`
("V3 ScriptContext probes": `value-paid-to-pubkey` :3570, `tx-valid-to` :3572,
`count-tx-inputs-at-script` :3573); `PIC X(1) VALUE x""` lovelace selector
(CU-040 idiom); `VALUE SPACES` placeholders (CBL-30(3), sections/cabol.md:359
ff.); word relationals only; distinct REJECT literals per branch; `ACCEPT.`
last; `END CONTRACT CU-212-PEBBLE-ESCROW.` No COPY/imports/embedded
UPLC/host-language leakage; single self-contained file.

### 3. Idiomaticity (quality) — PASS

Unchanged apart from the banner wording; the replacement sentences keep Area
A/B column discipline and the 72-column limit (my `awk` sweep: only line 6,
the sha256 token, len 87, exceeds 72 — exactly as LIMITATIONS claims).
Verb-noun paragraphs, numbered policy steps, WS- prefixes, PIC conventions,
four divisions in fixed order, provenance banner — all as round 1 found.

### 4. Honesty (blocking) — PASS

The contradictory slogan that round 1 scored here via F-1 is gone from both
files; the replacement sentences are accurate (they restate the recorded
per-fence strict-bound slacks). Claims independently re-verified this session:
escrow.ts:12-17 recover semantics (verbatim); transform.ml probe registry;
transform_v3_helpers.ml tx-valid-to closure/error doc and script-credential
gate; CU-005 `IS AFTER` spelling; textual-check claims (6/6 `END-IF`, 1
`EVALUATE MATCHING` + 1 `END-EVALUATE`, single `END CONTRACT`, width sweep) —
all reproduced by me (§4 checks). VERIFICATION.md regenerated 2026-09-26 with
the new diagnostic location 185:36 — reproduced exactly (§2). Header
`reviewer: queued` remains correct per CBL-30(1) (controller fills after
ACCEPT). SOURCE.md unchanged (sha256 `0bf78d03…7060`, matches the round-1
pin). No fabricated or overstated claim found.

### 5. License/provenance (blocking) — PASS

Header unchanged and complete (A1): unit-id, corpus-row CC-0212, source-repo,
pinned commit, source-path, source-sha256 (matches my own shasum of the pinned
corpus file), license Apache-2.0 (round-1 verified against the repo LICENSE;
file unchanged), purpose spending, base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`,
lane `w2-cu-0212-cabol` (CBL-30(2) unit-based convention). Banner/header date
2026-09-24 retained after a wording-only revise — consistent with the
campaign's accepted dating norm; not a finding.

### 6. Parse evidence (blocking) — PASS; a6_confirmed = true

See §2: reproduced exit 1, first diagnostic line matching VERIFICATION.md and
the recorded mechanical state; rejected form LOCK-sanctioned. VERIFICATION.md
present and accurate (A5 logged failure at the baseline pin).

## 4. Checks run (all by this reviewer, this session)

- `shasum -a 256` on artifact (`aeb99fa4…b6b` — matches dispatch record),
  SOURCE.md (`0bf78d03…7060` — unchanged vs round-1 pin), LIMITATIONS.md
  (`64491fef…d26b` — changed per correction 2 + sibling sections),
  VERIFICATION.md (`3aca9b95…b34b` — regenerated), LOCK fixture
  (`e04afa5e…79e3c` — matches round-1 pin), index.pebble (`01a193df…9dff` —
  matches round-1 pin and header), escrow.ts (`9e9671ca…31cf7` — matches
  round-1 pin).
- `git show c7aa7641c:<artifact> | shasum -a 256` → `b005e453…660d` (round-1
  reviewed bytes = round-1 pin, exact); `wc -l` 325 → 328 on the artifact.
- `git diff c7aa7641c 811403f23 -- <artifact>` → exactly one hunk, the
  prescribed correction-1 replacement; `-- LIMITATIONS.md SOURCE.md` →
  correction 2 verbatim in the cabol section (plus sibling-language sections,
  out of scope); SOURCE.md unchanged. `git status --porcelain <unit>` clean.
- `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic at
  185:36 reproduced in full (§2). No build run (forbidden); binary is the
  prebuilt symlink.
- Full reads: revised artifact (329 lines), index.pebble (96 lines),
  escrow.ts:1-60, LOCK fixture (56 lines), sections/cabol.md CBL-27/CBL-28/
  CBL-30 (:296-380) and CBL-15/CBL-17 anchors, REVIEW-RUBRIC.md, round-1
  dossier (REVIEW.md + SHA256SUMS), LIMITATIONS.md, VERIFICATION.md.
- grep/sed re-verification: `src/cps/transform.ml:3565-3574` (probe registry);
  `src/cps/transform_v3_helpers.ml:2095-2115` (tx-valid-to doc) and
  `:4636-4646` (script-credential gate);
  `CU-005-cardano-foundation-template-auction-aike.cabol:140-145` (`IS AFTER`
  at :142-143).
- Structural counts: `grep -c` → 6 `END-IF`, 1 `EVALUATE MATCHING`, 1
  `END-EVALUATE`, 1 `END CONTRACT`, 1 `ACCEPT.`; `awk` width sweep → only
  line 6 (sha256 token, len 87) over 72 columns.

## Not checked

- No compilation beyond `parse` (the pre-lock route is the named gate; UPLC
  lowering of the locked surface is not reviewable at this base).
- Pebble source not compiled (forbidden; encodings rest on the pinned driver's
  own header, disclosed by the lane).
- Sibling artifacts of this unit (adabasic/cardalog/karda/pascard) — out of
  scope for this single-artifact review; their LIMITATIONS sections were read
  only as diff context (their sections changed under their own round-1
  dossiers).
- Campaign ledger files: not modified (hard law); verdict integration is the
  controller's step.

## Verdict restated

**ACCEPT** — both prescribed F-1 corrections are applied exactly, nothing else
in the artifact changed, and all six rubric classes pass. Coverage:
`accepted-pending-route` — a6_confirmed (every form authority-sanctioned; the
pre-lock route rejection at 185:36 on `USAGE DATA TAG 0` reproduced and
logged). This concludes the final round (L-5: round 2 of at most 2) for
CU-212-pebble-two-party-escrow × cabol.
