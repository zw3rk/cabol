# REVIEW — CU-236-pyscc-prototype-example × karda — W7 round 1

**Verdict: ACCEPT** (accepted-pending-route — a6_confirmed true and the base-commit route rejects)
**Reviewer:** GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
reasoning max — review provider per the user's 2026-09-28 fourth substitution
(CLAUDE.md), date 2026-09-30 recorded per the review round; session date 2026-10-02.
**Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
**Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes)

---

## 0. Identity and hashes (verified this session)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.karda`
  - `shasum -a 256` → `341241c5a8d3fca7f556f2ffa840ea21e778dc5a20d6fc2b5b5932ee1a24eb72` — matches the ask's expected hash and the coverage.jsonl row.
- Corpus source read IN FULL (14 lines):
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/pyscc/252a1e091b03/examples/real_sc.py`
  - `shasum -a 256` → `117a7bbd711281bd8c3213a8b54e832fa832dd1d76ebd08597d2f4716bd686b2` — matches the corpus record of the ask and the artifact header line 6.
- Locked fixture: `test/family/locked_fc01/family_vesting_claim.karda`
  - `shasum -a 256` → `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` — matches the pin in `sections/karda.md:5`.

## 1. Fidelity (blocking) — PASS

The whole source is `real_sc.py` (14 lines): `CancelDatum` (CONSTR_ID 0, one field
`pubkeyhash: bytes`, real_sc.py:4-6), `CancelRedeemer` (CONSTR_ID 0, no fields,
real_sc.py:9-11), and `validator(datum, redeemer, context) = any(datum.pubkeyhash ==
s.value for s in context.tx_info.signatories)` (real_sc.py:13-14). The source contains
no policy-bearing literals, no branches, and no state transitions; its single policy
operator pair is `any(==)` over signatories.

- **Policy relation preserved.** Artifact line 73
  `require["unauthorized";(datum`pubkeyhash) in tx`signatories];` + line 74 `1b`
  accepts iff the datum's key hash is among the transaction signatories — the same
  existential relation as the source's `any(...) == s.value`. `require` aborts on
  false and `1b` is the V3 Unit success (Phase 8 authority lines 936-940, read this
  session), so rejection/success polarity is not inverted.
- **any() → membership deviation recorded.** LIMITATIONS.md karda item 4 records the
  short-circuit-vs-full-traversal difference with the authority citation ("authority
  lines 969-971"); I read those lines in
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (sed -n '969,972p'): "Membership traverses the complete decoded signatory list …
  Every element is validated before the membership result is used." The recorded
  claim (result-equivalent on the typed list, stricter only on malformed elements)
  is exactly what the authority states.
- **Datum shape preserved.** CONSTR_ID 0 → constrType tag 0 and the field name
  `pubkeyhash` kept verbatim (artifact header lines 42-52); the module is referenced
  as `CancelDatumV1.CancelDatum` (artifact line 81), the fixture-qualified form
  (`family_vesting_claim.karda:11`). The `bytes` → `PlutusV3.PubKeyHash` retyping is
  recorded (LIMITATIONS karda item 2) with a correct unchanged-acceptance argument —
  the source check passes only when the bytes equal a real signatory key hash.
- **Redeemer widening recorded with the net relation.** The locked policy shape
  `[tx;datum]` receives no redeemer; LIMITATIONS karda item 1 states "net acceptance
  relation is weaker by exactly this dimension … identical on admissible redeemer
  data", and the artifact header lines 54-61 state the same. This satisfies KRD-17's
  mandatory net-acceptance sentence. The empty CancelRedeemer is genuinely unread by
  the source validator, so no policy content is lost.
- **Purpose preserved and grounded.** `purpose: spending` (header line 8) is an
  inference from the datum/redeemer/context ABI, disclosed as such in the header
  (lines 26-31) and LIMITATIONS (karda uncertainties). I verified the grounding
  myself: `sed -n '605,640p' …/pyscc/252a1e091b03/pyscc/compiler.py` shows
  `def visit_Module` at line 613 emitting a program that looks up and applies the
  module's `validator` (with the "TODO pass program arguments to the validator" at
  line 616) — the citation `compiler.py:613-636` is accurate. All four sibling
  languages record purpose spending (SOURCE.md), so no purpose swap occurred.
- **Nothing added.** LIMITATIONS karda item 5: "source has no validity/value/mint/
  output constraints and none were added" — confirmed against the 14-line source.
  The `require` message "unauthorized" is an addition forced by the form
  (require mandates a message; the source rejects with bare False); recorded in
  LIMITATIONS karda item 3, no acceptance effect, and it is the fixture's own
  signature-gate message (`family_vesting_claim.karda:4`).

No missing, altered, or inverted policy element. No silent simplification found.

## 2. Surface legality (blocking) — PASS (A6 path)

The program body is eight code lines, each a verbatim shape of the locked fixture:

| Artifact line | Form | Sanction |
|---|---|---|
| 68 | `imports:`PlutusV3`CancelDatumV1;` | fixture:2; KRD-03(1) |
| 71-75 | `cancelLogic:{[tx;datum] … 1b\n };` | fixture:3-7; KRD-03(2), KRD-07 |
| 73 | `require["unauthorized";(datum`pubkeyhash) in tx`signatories];` | fixture:4; KRD-06, KRD-07, KRD-10 |
| 80-83 | `compiledValidator:PlutusV3.spendingValidator[CancelDatumV1.CancelDatum; cancelLogic];` | fixture:10-13; KRD-03(3) |
| 86 | `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | fixture:16; KRD-03(4), KRD-05 |

- **One layer (KRD-01):** locked layer only; the header cites the chosen layer
  (lines 17-19). No `plutus: v3` preamble, no percent comments — `grep -n '%'` over
  the artifact returns nothing. The FC00-FC07 karda examples are pre-lock
  (`FC00-always-accept/karda/port.karda` read this session: percent comments,
  `require_always_accept`), and the artifact correctly does not imitate them
  (sections/karda.md two-layer note).
- **Comments (KRD-02):** 70 of 86 lines start `/`; provenance block lines 1-12 are
  one `/` per line, token per line, matching CU-148's accepted layout.
- **No invented syntax (KRD-13):** no dossier algebra, no retired vector-leg route,
  no glyph/Unicode, no if/then/else — hygiene grep found matches only inside the
  comment banner (provenance citations like `real_sc.py:4-6`, `prelude.py:185`).
- **Datum via module (KRD-14):** referenced qualified from an import, not declared
  inline.
- **Stand-in module is the fixture's own convention, not a pseudo-import (A7):**
  the locked fixture itself imports `VestingDatumV1`, which is defined nowhere under
  src/ or test/ (grep this session); accepted precedent CU-148 does the same with
  `PubKeyDatumV1` (also unshipped). LIMITATIONS karda item 3 discloses "the artifact
  references but does not ship the module". This is the recorded campaign posture
  (accepted-pending-route), not fabrication.
- **Route behavior is not the legality test:** at the base commit the karda route
  speaks the pre-lock surface and rejects the locked fixture itself (see §6) — the
  artifact's nonzero exit is the A6 evidence path, not a defect.

## 3. Idiomaticity (quality) — PASS

- Reads like the locked fixture and the accepted CU-148 precedent
  (`CU-148-plutus-apps-use-case-pubkey/CU-148-…-pubkey.karda` read in full this
  session): same 12-token header order, same reviewer-line spelling
  `queued (a senior review is pending; you never self-accept)`, same banner→import→
  lambda→combinator→export layout, same two-space body indentation, same ` };`
  terminator.
- Naming per KRD-11: `cancelLogic`, `compiledValidator` lowerCamelCase; `tx`,
  `datum` per-leg bindings.
- The signer check is the KRD-10 canonical single-signer form — fixture:4's exact
  shape with the source-verbatim field name.
- No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every auditable claim in SOURCE.md/LIMITATIONS.md (karda sections) was tested:

| Claim | Check run | Result |
|---|---|---|
| source sha256 `117a7bbd…686b2` | `shasum -a 256` on local real_sc.py | matches |
| compiler.py:613-636 validator-entry grounding | `sed -n '605,640p' …/pyscc/compiler.py` | accurate (visit_Module at 613, applies module `validator`) |
| prelude.py:185 `signatories: List[PubKeyHash]` | `sed -n '145,190p' …/pyscc/prelude.py` | accurate; also confirms PubKeyHash.value bytes (:14-15), Spending (:150-151), 11-field pre-V3 TxInfo (:177-188) |
| README.md:8 "a PoC and not ready for use" | `sed -n '1,10p' …/pyscc/README.md` | verbatim at line 8 |
| no LICENSE/COPYING in pinned tree | `find …/pyscc/252a1e091b03 -iname '*license*' -o -iname '*copying*'` | no matches — claim accurate |
| membership semantics authority lines 969-971 | `sed -n '969,972p' PHASE8-DESIGN-ACTIONS.html` | quote accurate |
| require/1b semantics | `sed -n '936,941p'` same file | quote accurate |
| gate state parse-rejected-route-prelock, exit 1, diagnostic | reproduced myself (§6) | identical |
| lane never ran parsers (disclosed) | consistent with VERIFICATION.md controller-gate framing and coverage row `gate_verdict: OK` | consistent, no fabrication |

LIMITATIONS.md exists (A10) with six karda entries plus uncertainties; the net
acceptance relation is stated per KRD-17. No overstated fidelity, no missing
limitation I could find, no fake verification data.

One non-blocking wording observation (not a finding, no revise round warranted):
artifact header line 31 says "the purpose stays spending -- the CU-236 pascard
sibling's verdict" and line 50 "the CU-236 pascard sibling's same move". No review
verdict exists for the pascard cell yet (coverage.jsonl: all four languages
`authored-pending-review`, review `queued (W7 r1)`), so "verdict" can only mean the
sibling lane's purpose determination — which is what SOURCE.md records (pascard
purpose: spending). The referenced move (PaymentKeyHash typing) is also real
(LIMITATIONS pascard item 1). The purpose grounding stands independently on
compiler.py:613-636, which I verified; the phrasing is loose but not dishonest.

## 5. License / provenance (blocking) — PASS

- A1 block complete (artifact lines 1-12): unit id, corpus row, repo, commit, path,
  source sha256, license, purpose, base commit, date, lane, reviewer — all present,
  all values verified: sha256 (§0), commit/path match the pinned checkout path,
  base commit matches the campaign pin, lane `w7-cu-0236-karda` matches the
  coverage.jsonl lane field exactly (the campaign's wave convention: `w1-cu-001-karda`
  … `w7-cu-0236-cabol` etc.).
- License `unknown` recorded verbatim; W7 is a user license-ruling makeup promotion
  with an empty corpus license record — the header records the ruled value verbatim
  and LIMITATIONS discloses the promotion ("W7 makeup promotion by user ruling
  2026-09-30 disclosed here"). Per the ask, the disclosure is judged, not the
  underlying license question (user-settled). Disclosure is honest and complete;
  additionally the lane's factual claim (no LICENSE/COPYING anywhere in the tree) is
  true (§4). No GPL/AGPL hygiene issue (A8).
- Reviewer field: `queued …` — correct for a first-round artifact (this is W7 r1;
  no earlier review round exists for this cell). Matches the accepted CU-148
  precedent's exact spelling.
- SOURCE.md carries the same header data for the karda cell plus the four siblings;
  purpose spending recorded for karda (matches artifact header).

## 6. Parse evidence (blocking) — PASS, and A6 confirmed

Command run by me, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.karda
```

Output: `karda syntax line 1, column 1-line 1, column 1: unexpected character` —
exit 1. This reproduces VERIFICATION.md's karda section verbatim (exit 1, state
parse-rejected-route-prelock, same first diagnostic line) and the coverage.jsonl row.

Control: the same command on the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` gives the byte-identical
diagnostic and exit 1 — the rejection is the pre-lock route rejecting the locked
surface (first char `/`), exactly as `sections/karda.md` §Verification note records
(HARNESS.md 2026-09-22 baseline evidence). The executable was present and runnable
(symlink `…/default/src/karda/karda_main.exe`, no missing/stale-binary finding); no
build was run (forbidden).

**A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (§2 table — all fixture-verbatim shapes). (b) The parse failure
is reproduced and logged — by me above, in VERIFICATION.md, and in coverage.jsonl.
→ `a6_confirmed = true`; with the route rejecting, the artifact is
**accepted-pending-route**, re-verifying at the wave integration gate per A6.

## Checks run (all this session, from the repo root)

1. `shasum -a 256` on artifact, source, fixture (§0).
2. Full reads: real_sc.py (14 lines), artifact (86 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, sections/karda.md, locked fixture, CU-148 karda precedent,
   FC00-always-accept/karda/port.karda, REVIEW-RUBRIC.md, plan §8 checklist.
3. `sed -n '605,640p'` pyscc/compiler.py; `sed -n '10,18p;145,190p'` pyscc/prelude.py;
   `sed -n '1,10p'` pyscc/README.md; `find` for LICENSE/COPYING in the pinned tree
   (read-only corpus access; nothing executed).
4. Phase 8 authority greps + `sed -n '893,902p;936,941p;969,972p'`.
5. Hygiene greps on the artifact (percent, pre-lock keywords, dossier algebra,
   host-language leakage) — comment-banner citations only.
6. `grep` coverage.jsonl for the CU-236 karda row and lane-id conventions;
   `grep -rln` for VestingDatumV1/PubKeyDatumV1/CancelDatumV1 module definitions.
7. `karda check` on the artifact and on the fixture (§6).

## What I did NOT check

- The other four language artifacts of CU-236 (out of scope; per-artifact review —
  noted only that their coverage rows are also authored-pending-review).
- The W7 makeup promotion and the underlying license ruling themselves — settled by
  the user on 2026-09-30; per the ask I judged the disclosure only.
- Any semantic execution of the artifact (no route exists for the locked surface at
  the base commit — that is the campaign's accepted-pending-route posture; I did not
  build anything, per the ask).
- Whether `CancelDatumV1` will resolve in a future module set — a product gap shared
  with the locked fixture (`VestingDatumV1`) and accepted CU-148 (`PubKeyDatumV1`),
  disclosed in LIMITATIONS; it re-verifies at the integration gate.
- The translator's self-report — not in the repo, not requested, not reconstructed
  (bias control, plan §9); SOURCE.md/LIMITATIONS.md claims were audited against
  reality and none credited as proof.
- pyscc prelude.py line numbers outside the cited ranges (all cited ranges were
  verified).

## Findings

None blocking; none requiring revision. One non-blocking wording observation
recorded in §4 (header's "pascard sibling's verdict" phrasing reads as if a review
verdict existed; the underlying facts are accurate and independently grounded — no
action required).
