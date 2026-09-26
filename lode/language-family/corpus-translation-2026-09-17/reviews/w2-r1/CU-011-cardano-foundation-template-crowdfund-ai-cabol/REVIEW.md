# Senior review — CU-011-cardano-foundation-template-crowdfund-ai × cabol (W2 round 1)

**VERDICT: ACCEPT** — **a6_confirmed: true**; parse state `parse-rejected-route-prelock`
reproduced this session (exit 1, `:152:36` on the LOCK-identical `TAG 0` line) → the
controller records **accepted-pending-route** (plan §8 A6; rubric §5), fills the reviewer
id per CBL-30(1), and may fold observations O-1..O-3 into the wave integration gate
reconciliation.

Reviewer identity: model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh
context, reasoning max — review provider per the user's 2026-09-24 third substitution
(CLAUDE.md "Third review-provider substitution — 2026-09-24 (Kimi K3)"). The ask's
identity block carries date 2026-09-22 (recorded as instructed); review executed
2026-09-26. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W2 review
round 1 (campaign plan T-21). I am not the authoring lane; I formed the verdict from the
artifact, the corpus source, the style authorities, and the rubric only. The translator's
self-report is not in the repo and was not requested; SOURCE.md/LIMITATIONS.md were
audited against reality and credited as proof of nothing on their own.

Artifact reviewed:
`examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.cabol`
sha256 `9fca592e54921c23cc88f01ddf91e52a666b6b581470e1a67a7f4db51c3aea39` (verified
this session; matches the ask and the coverage row).

Source of record:
`…/cardano-templates/cbc86fc5d5a2/crowdfund/onchain/aiken/validators/crowdfund.ak`,
sha256 `a2a83372428f20a4858d15f14b4ce10720770f3a9cfc73fa086e18528b7e2d31` — read IN FULL
(129 lines) and hash-verified this session against the ask's expected value.

---

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing literal, branch, operator, and state transition of the source is
traceable in the artifact or recorded in LIMITATIONS.md. Line-by-line mapping I verified
(artifact line numbers = `.cabol`; source = `crowdfund.ak`):

| Source policy element | Artifact / recording | Evidence |
|---|---|---|
| Validator parameters `beneficiary, goal, deadline` (ak:27-31) | Relocated into spending datum fields 1-3 of CROWDFUND-DATUM ahead of WALLETS; instance/trust-model change disclosed | `.cabol:184-187`; banner `:36-46`; LIMITATIONS cabol bullet 1; CBL-30(3) default |
| Datum `wallets: Pairs<VerificationKeyHash, Int>` (ak:23-25) | `04 WALLETS OCCURS DYNAMIC` of `05 DONATION USAGE DATA TAG 0` with `06 DONOR PIC X(28) USAGE PAYMENT-KEY-HASH` / `06 AMOUNT USAGE INTEGER` — the Aiken Pair = Constr 0 [k, v] encoding | `.cabol:188-191`; banner `:30-32`; see O-1 |
| Redeemer `Action { DONATE, WITHDRAW, RECLAIM }` (ak:17-21) | `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR 0/1/2 ()` — declaration order = tag order, fieldless constructors = empty binds; `WHEN OTHER REJECT` covers unknown tags | `.cabol:209-274`; CBL-15 |
| `Some(datum)` branch precondition `expect Some(spent_utxo) = find_input(inputs, utxo)` (ak:42) | `CALL "count-tx-inputs-at-script" … IF WS-IN-COUNT IS NOT EQUAL TO 1 REJECT` in both DONATE and WITHDRAW — stricter at the multi-script-input corner, disclosed | `.cabol:217-221, 244-248`; banner `:91-95`; LIMITATIONS bullet 4 |
| WITHDRAW leg `valid_after(validity_range, deadline)` (ak:47) | `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER DEADLINE OF CROWDFUND-DATUM` — vodka `valid_after` is STRICT per CBL-27; correct spelling | `.cabol:249-250`; vodka 0.1.23 verified in the pin's `aiken.lock` (hash in SHA256SUMS) |
| WITHDRAW leg `lovelace_of(spent_utxo.output.value) >= goal` (ak:48) | `CALL "sum-input-value-at-script"` + `IF WS-POT-IN IS LESS THAN GOAL OF CROWDFUND-DATUM REJECT` — boundary exact (`>=` kept; reject on `<`); equals the own input's lovelace under the ==1 census | `.cabol:251-257` |
| WITHDRAW leg `key_signed(extra_signatories, beneficiary)` (ak:49) | `VALIDATE SIGNATURE OF BENEFICIARY OF CROWDFUND-DATUM USING TX-INFO OF SCRIPT-CONTEXT` | `.cabol:258-260`; LOCK:48-49 form |
| RECLAIM arm whole (ak:51-94): signer-filtered ledger fold (56-60), `donated == lovelace` split (62), drain legs (66-67), partial path: continuing output (73-74), inline-datum decode (76-77), anti-replay deletion (80-86, 88), conservation (89), deadline (90), `< goal` (91) | Fail-closed `REJECT BECAUSE "RECLAIM LEDGER POLICY NOT EXPRESSIBLE"` (CBL-28(b)) — every sub-leg recorded; justification stated (deadline+goal alone would let any signer drain the pot); net relation "strictly stronger on this arm" stated | `.cabol:261-270`; banner `:74-81`; LIMITATIONS bullet 2 (cites ak 51-94) |
| DONATE `get_output_by_address` + `expect Some` (ak:101-103) | `CALL "count-tx-outputs-at-script" … == 1` — stricter at the multi-output corner, disclosed (first-match vs ==1, staking part not compared) | `.cabol:222-227`; banner `:96-98`; LIMITATIONS bullets 4, 7 |
| DONATE inline-datum decode + datum re-expect (ak:104-105) | NOT restated — recorded gap | banner `:85-90`; LIMITATIONS bullet 3 |
| DONATE ledger fold `donated_amount` (ak:106-109) and `donated_amount == lovelace_of(script_output.value)` (ak:114) | NOT restated — recorded gap ("a donation may leave an arbitrary datum while the pot must still strictly grow … so lovelace cannot leave the script through DONATE") | banner `:85-90`; LIMITATIONS bullet 3 |
| DONATE `lovelace_of(spent) < lovelace_of(script_output)` strict growth (ak:111-113) | `sum-input`/`sum-output` probes + `IF WS-POT-IN IS GREATER THAN OR EQUAL TO WS-POT-OUT REJECT` — exact strictness (accept iff `<`) | `.cabol:228-237` |
| `None -> True` dust rescue (ak:119-121) | `IF CROWDFUND-DATUM IS OMITTED ACCEPT` — exact unconditional accept | `.cabol:206-207`; LOCK:47 guard family |
| `else(_) { fail }` non-spending purposes (ak:125-127) | TAG 1 boundary rejection on SPENDING-INFO (LD-C3); no SCRIPT-PURPOSE per CBL-04; disclosed | `.cabol:175`; banner `:111-113`; LIMITATIONS bullet 8 |
| Purpose: spending (A9) | Preserved; never swapped; `* purpose: spending` in banner + TAG 1 declaration | `.cabol:8, 175` |

No silent simplification found. The stated net acceptance relation (banner `:115-123`:
datum-less exact; WITHDRAW exact strengthened only by reject-only census legs; DONATE
weaker on the ledger-integrity leg, stronger at the census corners; RECLAIM strictly
stronger; non-spending rejects) matches my independent reading of both files.

## Class 2 — Surface legality (blocking): PASS (with observation O-1)

Every form the artifact uses is sanctioned by LOCK, the Phase 8 authority, the style
guide, or final accepted campaign precedent:

- Tagged positional LINKAGE skeleton (`USAGE DATA TAG 0/1`, positional FILLER + `*>`
  comments, `TIME-RANGE USAGE POSIX-TIME-RANGE`, `SIGNATORY … OCCURS DYNAMIC`,
  `SPENDING-REF`/`TX-ID PIC X(32) USAGE BYTE-STRING`/`TX-INDEX USAGE INTEGER`,
  `…-DATUM USAGE DATA TAG 0 OPTIONAL`): `.cabol:152-183` vs LOCK:10-43 — same 16 TxInfo
  positions in the same order (7 FILLER, TIME-RANGE, SIGNATORY, 7 FILLER), same nesting
  levels; LD-C3 ("One inline, tagged LINKAGE record with ordered positional fields…
  FILLER consumes one unused position… The direct children of each tagged group also
  state its exact arity"). Renames only (VESTING-DATUM → CROWDFUND-DATUM) plus the
  WALLETS subtree (O-1).
- `IF CROWDFUND-DATUM IS OMITTED` (:206) — LOCK:47's `IS NOT OMITTED` guard family,
  CBL-13.
- `EVALUATE MATCHING REDEEMER / WHEN CONSTR n () / WHEN OTHER REJECT / END-EVALUATE`
  (:209-274) — CBL-15 + FC05:68-88; empty bind lists for fieldless constructors attested
  across the accepted W1 set (my sweep: CU-005:119, CU-006:167, CU-008:162, CU-047:131,
  CU-105:138, CU-123:327, CU-138:234, CU-204:121 — all `WHEN CONSTR n ()`).
- Probe CALLs `count-tx-inputs-at-script` / `count-tx-outputs-at-script` /
  `sum-input-value-at-script` / `sum-output-value-at-script` — registered in the shipped
  "V3 ScriptContext probes" CALL table (`src/cps/transform.ml:3565` comment; entries at
  `:3572-3585`; dispatch sites `:1337,1397,1503,1512`; my grep output). LD-C4/CBL-25
  satisfied per the adjudicated CU-040 basis (w1-r1 CU-040-cabol REVIEW.md F-1:
  "The probe table is the shipped intrinsic catalogue for context introspection…
  everything inside it is on the near side of the gap line"; CU-040 r2 final ACCEPT,
  a6_confirmed true) and CU-201 pilot precedent. `git log --oneline 2c2700dcc..HEAD --
  src/` → empty: the table I verified IS the baseline-pin compiler (identical
  transform.ml sha256 as the CU-040 r2 dossier's, `64cd4f15…`).
- `VALIDATE SIGNATURE OF … USING TX-INFO OF SCRIPT-CONTEXT` (:258-260) and
  `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER …` (:249-250) — LOCK:48-51
  locked qualified forms; `IS AFTER` correct per CBL-27 (vodka 0.1.23 pin verified).
- Word relationals only (`IS NOT EQUAL TO`, `IS GREATER THAN OR EQUAL TO`,
  `IS LESS THAN`) — CBL-13; no C-family operators anywhere.
- `WS-OWN-HASH PIC X(28) VALUE SPACES` (:137) — CBL-30(3) disclosed-placeholder spelling,
  DO form byte-matching accepted CU-084:50 / CU-040:153; disclosed banner `:99-105`.
- `WS-ADA-POL/WS-ADA-NAME PIC X(1) VALUE x""` (:141-142) — byte-identical to the
  accepted CU-040 idiom (:157-158).
- No `SCRIPT-PURPOSE.` on a tagged-linkage artifact — CBL-04 correct (purpose stated in
  banner `:8` instead).
- Four divisions in fixed order, `END CONTRACT CU-011-CROWDFUND.` (:277) — CBL-01.
- Columns: divisions/01-level in Area A (col 8: lines 13, 125, 129, 152, 193 verified),
  full-line comments `*` at col 7 — CBL-02/CBL-23. Hygiene: no tabs, no trailing
  whitespace, final newline present, max line 87 = the sha256 header line (accepted
  CU-040 also peaks at 87); 11 non-ASCII comment lines (em-dashes) — canonical-set
  precedent FC05 has 3, accepted CU-005 has 2; comment-only, no lexical impact.
- Single self-contained file; no COPY/import/embedded UPLC/host-language code — CBL-24,
  A7. No cross-language leakage (no Aiken `when … is`, no host paths — CBL-12 qualified
  `OF` access throughout).

**O-1 (observation, non-blocking): group-level `OCCURS DYNAMIC` is a novel but disclosed
composition.** `04 WALLETS OCCURS DYNAMIC.` whose element is the record
`05 DONATION USAGE DATA TAG 0` + `06` children (:188-191) is the ONLY group-level
OCCURS DYNAMIC across all 170+ campaign cabol artifacts (my sweep: every other
occurrence is an elementary item, LOCK:20-22 shape). LOCK attests the elementary form
only, and LD-C3's per-element sentence speaks of "the item's picture and usage". My
ruling: sanctioned by composition of three explicit LD-C3 laws — "OCCURS DYNAMIC is the
CABOL spelling for a self-delimiting ledger list", "Direct subordinate items consume
successive fields in source order, as an ordinary record does", "Use TAG for a Plutus
Data constructor alternative" — with LD-C3's only composition ban (OPTIONAL + OCCURS on
the same entry) not engaged (the OPTIONAL sits on CROWDFUND-DATUM, the OCCURS on its
child; wrapper order unambiguous). The composition is the faithful boundary decode of the
source's typed datum (Aiken decodes `CrowdfundDatum` at the Some-boundary for all arms; a
malformed ledger rejects there), where the conservative fallback (`04 WALLETS USAGE
DATA.` opaque leaf) would silently admit malformed ledgers — weakening fidelity, which
rubric §5 forbids demanding. The lane disclosed the novelty prominently (LIMITATIONS
bullet 6 + lane uncertainties: "pending route confirmation"). Residual risk: the eventual
locked route may not implement group OCCURS DYNAMIC; if so this returns at the wave
integration gate, where route confirmation is queued anyway. Recommend the controller
flag this composition for explicit route confirmation at that gate.

## Class 3 — Idiomaticity (quality): PASS

Reads as LOCK extended per CBL-09/15/17/18 with the CU-040 probe idiom. Verb-shaped
paragraph `VALIDATE-CROWDFUND` (CBL-20); `WS-` scratch prefixes (CBL-21); PIC conventions
per CBL-22 (`X(28)` key hashes, `X(32)` tx-id, `S9(18) USAGE COMP-5` lovelace/amounts);
`TIME-RANGE` named as LOCK binds it (CBL-18, :161); qualified `OF` chains (CBL-12);
distinct REJECT reason literals per branch (CBL-07, e.g. :220, :226, :236, :256, :270,
:273); datum/redeemer Constr documentation in the banner per CBL-03/CBL-15 (:30-34);
numbered policy steps in comments (:196-204, FC04 idiom); guards-first, `ACCEPT` last
(:275, CBL-07). The banner is long but FC05:6-32 sets the long-banner precedent, and
every section of it carries provenance, encoding, or posture content. No
non-idiomatic-but-legal constructs found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md / LIMITATIONS.md / VERIFICATION.md claim I audited held:

- SOURCE.md row id CC-0011, repo, pin, path, license MIT, base commit — all match the
  ask's corpus row and the W2-selection.md row 4 (`waves/W2-selection.md:69`); source
  sha256 re-verified by me (exact match). MIT license text verified at the pin's LICENSE
  ("MIT License, Copyright (c) 2025 Cardano Foundation"; hash in SHA256SUMS).
- LIMITATIONS cabol bullets 1-8: each source line cite checked against crowdfund.ak —
  parameters 27-31 ✓, RECLAIM 51-94 ✓, DONATE gaps 104-105/114 ✓, else-fail 125-127 ✓,
  find_input 42 ✓. "Not [attested] by prior artifacts (elementary OCCURS DYNAMIC only)"
  — verified true by my all-artifact sweep (CU-011 is the sole group-level occurrence).
  Placeholder/idiom precedent claims verified at CU-084:50, CU-040:153,157-158.
- Lane uncertainty "Probe table verified at working-tree src/cps/transform.ml:3565-3614;
  I could not diff the base pin" — honest caution; I ran the diff: `git log --oneline
  2c2700dcc..HEAD -- src/` → empty, so the working-tree table equals the baseline-pin
  table.
- VERIFICATION.md cabol entry reproduced exactly by me (class 6 below); exit code and
  diagnostic faithful.
- Net acceptance relation sentences present per CBL-28 and accurate per my own mapping
  (class 1 table). No overstated fidelity, no missing limitation I could identify, no
  fabricated verification data.
- Header `reviewer: queued` (:12) — correct for a round-1 artifact per CBL-30(1); the
  lane did not self-fill.

## Class 5 — License/provenance (blocking): PASS (with observations O-2, O-3)

The A1 header block carries all twelve keys (`:1-12`): unit-id, corpus-row, source-repo,
source-commit (full 40-hex), source-path, source-sha256 (verified), license MIT, purpose,
base-commit (verified `git merge-base --is-ancestor 2c2700dcc HEAD` → yes), date, lane,
reviewer. MIT is permissive — no A8 license-decision issue.

- **O-2 (observation):** header `* date: 2026-09-24` / `DATE-WRITTEN. "2026-09-24"` vs
  SOURCE.md "Translation date: 2026-09-26" and coverage.jsonl `date: "2026-09-26"`. The
  2026-09-24 token is uniform across W2 headers (CU-012:10, CU-136:10 sampled) — a
  wave-wide work-order token, not an artifact-specific misstatement.
- **O-3 (observation):** header `* lane: w2-cu-0011-cabol` (zero-padded) vs coverage.jsonl
  `lane: "w2-cu-011-cabol"`. The padded form is uniform across W2 headers (CU-012:11
  `w2-cu-0012-cabol`, CU-136:11 `w2-cu-0136-cabol`); the unpadded form is the ledger's.
  CBL-30(2) pins "matching coverage.jsonl". Same disposition as the W1 lane-id mismatch
  adjudicated non-blocking in w1-r1 CU-040-cabol (O-finding: "the token identifies the
  real lane; a per-artifact REVISE here would burn a scarce revise round on an
  already-queued controller reconciliation") — a wave-wide controller reconciliation
  item, not an artifact defect.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md cabol entry records command (`dune exec cabol -- parse <artifact>`,
executed via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the flattened first diagnostic line at `:152:36`.
My reproduction this session:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.cabol
examples/…/CU-011-cardano-foundation-template-crowdfund-ai.cabol:152:36: examples/…/CU-011-cardano-foundation-template-crowdfund-ai.cabol:152:36: Syntax error
 152 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT: 1
```

Exit 1 and the `:152:36` diagnostic match VERIFICATION.md exactly (the recorded form is
the flattened first lines of this output; the ask quotes the same truncation). The
rejection stems from `TAG 0` on line 152 — byte-identical in kind to LOCK's own rejection
(`Unknown keyword '0'` at LOCK 10:36, per sections/cabol.md A6 caveat), i.e. from the
sanctioned locked surface, not from any unsanctioned construct.

**A6 determination: a6_confirmed = true.** (a) every locked-surface form the artifact
uses is authority-sanctioned (class 2 inventory above; the one novel composition, O-1,
rests on explicit LD-C3 laws and is disclosed as pending route confirmation); (b) the
parse failure is reproduced and logged (this section + VERIFICATION.md). Per rubric §5
the controller may record **accepted-pending-route**.

---

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the corpus source → `a2a83372…` (exact match to the ask / SOURCE.md
   / header) and on the artifact → `9fca592e…` (exact match to the ask / coverage row).
2. Full read: artifact (277 lines), crowdfund.ak (129 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK
   (`test/family/locked_fc01/family_vesting_claim.cabol`, sha256 `e04afa5e…` re-verified),
   FC05 `ref.cabol`, Phase 8 LD-C3 detail text (extracted from
   PHASE8-DESIGN-ACTIONS.html, sha256 `454ed2ab…` re-verified).
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1, `:152:36 Syntax error`,
   `Unknown keyword '0'` (class 6 transcript above). Binary used as-found; no build run
   (per ask).
4. `grep -n "count-tx-inputs-at-script\|count-tx-outputs-at-script\|sum-input-value-at-script\|sum-output-value-at-script" src/cps/transform.ml` → dispatch sites
   `:1337,1397,1503,1512` (+ `:1639-1813`); `sed -n '3560,3620p' src/cps/transform.ml` →
   the "V3 ScriptContext probes" registration table including all four probes.
5. All-artifact sweeps (python3 over `examples/corpus-idiomatic/cardano-2026-08-29/*/*.cabol`):
   group-level OCCURS DYNAMIC → exactly 1 occurrence (this artifact's WALLETS:188);
   `WHEN CONSTR n ()` → 19 occurrences across 8 accepted units; `VALUE x""` → 12 files
   incl. accepted CU-040/CU-005/CU-012.
6. Hygiene: `grep -c $'\t'` → 0; trailing-whitespace grep → 0; `LC_ALL=C grep '[^ -~]'` →
   11 comment lines (em-dash), compared against LOCK (0), FC05 (3), CU-040 (0), CU-005
   (2); `tail -c 1` → `0a`; max line length 87 (line 6, the sha256 header); division
   headers at col 8 verified (lines 13/125/129/193).
7. Git (read-only): `git merge-base --is-ancestor 2c2700dcc HEAD` → yes;
   `git log --oneline 2c2700dcc..HEAD -- src/` → empty (HEAD compiler == baseline-pin
   compiler for src/; transform.ml sha256 identical to the CU-040 r2 dossier's).
8. Corpus pin reads: `aiken.lock` → sidan-lab/vodka 0.1.23 (CBL-27 strict mapping
   applies); `LICENSE` → MIT (Cardano Foundation).
9. Ledger reads (read-only): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-011
   cabol row (state mechanical-gate-passed, parse_exit 1, review "queued (W2 round 1)",
   artifact sha256 matches); W2-selection.md:69 (row 4 = CU-011, Crowdfunding, MIT);
   W2 header lane/date tokens sampled at CU-012:10-11 and CU-136:10-11 (uniformity of
   O-2/O-3).
10. Precedent reads: w1-r1 CU-040-cabol REVIEW.md (F-1 probe-table adjudication, lane-id
    O-finding disposition), w1-r2 CU-040-cabol REVIEW.md (final ACCEPT, a6 true);
    CU-040 artifact :153,157-158 (placeholder/empty-literal idiom); CU-084:50
    (CBL-30(3) DO form).

## What I did NOT check

- I did not execute or compile the artifact beyond the named parse gate (no `dune build`,
  no `make`, no UPLC execution — prohibited by the ask; the pre-lock route rejects locked
  forms anyway).
- I did not diff the group-OCCURS-DYNAMIC decoding against any post-lock route
  implementation (no such shipped route exists to test; that confirmation belongs to the
  wave integration gate — see O-1).
- I did not review the sibling artifacts (.abas/.clog/.karda/.pascard) or their reviews;
  unit-consistency reconciliation across languages is the controller's task (CBL-29).
- I did not audit the aiken stdlib's Pair encoding from the stdlib source itself; the
  Constr 0 [k, v] reading is the artifact's documented encoding claim (banner :30-32)
  consistent with Aiken's single-constructor pair type — flagged here as the one encoding
  assumption I took from documentation rather than re-derived.
- I did not run the wave drift gate (not named by the ask).
- The corpus repo's git object state (I verified the pinned file by sha256, which is the
  stronger check).

## Findings summary

- Blocking findings: **none** in any of the six classes.
- O-1 (class 2, observation): group-level OCCURS DYNAMIC (:188-191) — sole occurrence in
  the campaign; ruled sanctioned-by-composition of LD-C3 laws; disclosed by the lane;
  recommend explicit route confirmation at the wave integration gate.
- O-2 (class 5, observation): header date token 2026-09-24 vs SOURCE.md/coverage
  2026-09-26 — wave-wide W2 work-order token; controller reconciliation.
- O-3 (class 5, observation): header lane `w2-cu-0011-cabol` vs coverage
  `w2-cu-011-cabol` — wave-wide zero-padding mismatch; W1-precedented non-blocking
  controller reconciliation per CBL-30(2).

**Verdict: ACCEPT** — record accepted-pending-route (A6 confirmed; route rejection
reproduced and logged; rejection stems from LOCK-identical locked-surface forms).
