# REVIEW — CU-060-pyth-crosschain-cardano-components × cardalog (W5 round 2 — FINAL)

**Verdict: ACCEPT** (accepted-pending-route per A6: a6_confirmed true and the
pre-lock route rejects the locked surface)
**a6_confirmed: true** — every locked-surface form the artifact uses
(`module/2` with export list, `use_module/1`, `plutus(v3)`,
`export_validator/1` — fixture lines 1, 2, 5, 6) is authority-sanctioned, and
the parse failure was reproduced and logged in this session (evidence below).

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30 (per the ask). Campaign base commit:
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to exist:
  `git cat-file -t` → `commit`).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.clog`
  (184 lines, read in full).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
  Style authority: `sections/cardalog.md` (CLG-01..CLG-19), locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog` (sha256 recomputed this
  session: `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`,
  matches the style-guide pin), Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.
- Round-1 dossier (REVISE) read in full; its corrections verified on the
  current bytes below. L-5: this second revise round is final; ACCEPT is final.
- Corpus source of record read IN FULL (215 lines):
  `repositories/pyth-network/pyth-crosschain/465e8dcb5592/lazer/contracts/cardano/validators/pyth_price.ak`.

## Hash verification (run this session)

```
$ shasum -a 256 <corpus-root>/repositories/pyth-network/pyth-crosschain/465e8dcb5592/lazer/contracts/cardano/validators/pyth_price.ak \
             examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.clog
e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9  .../pyth_price.ak
e2380d55cb24065f80cf86e6fb38bb2dfa2c23592408c9864b829ae499286c87  .../CU-060-pyth-crosschain-cardano-components.clog
```

Both match the pinned values (the ask; artifact header line 6; SOURCE.md line 9).
The artifact hash changed from round 1 (`6a57c933…`) — consistent with the
F1 revise; the working tree is clean for this file and the revised bytes are
committed (`git log` → `b78835356` "W5 revise round 1 (L-5)").

## Round-1 corrections verified on current bytes

- **F1 (class 5, blocking — dependency-package attribution split): applied-exactly.**
  `git diff c0069de32 b78835356 -- <artifact>` shows the ONLY change between
  the authoring commit and the current bytes is the dependency-citation
  paragraph (now artifact lines 152-162), rewritten word-for-word to the
  round-1 prescribed split attribution (modulo comment line-wrapping and the
  em-dash rendered as the artifact's ASCII hyphen in "- cited:"). Factual
  content re-verified against reality this session: the dependency snapshot
  `…/pyth-lazer-cardano/217b5917228b/` contains `lib/pyth.ak` and
  `lib/pyth/message.ak` and NO `lib/state.ak`, NO `validators/` (full `find`);
  `lib/state.ak` and `validators/pyth_state.ak` are local modules of the pinned
  contracts package (full `find` of `…/pyth-crosschain/465e8dcb5592/lazer/contracts/cardano`);
  `aiken.toml` [[dependencies]] and `aiken.lock` both pin
  `pyth-network/pyth-lazer-cardano` version "main". The matching
  LIMITATIONS.md sentence (line 77) carries the same corrected split. The
  revision introduced no other change to the artifact — no new code, no new
  directive, no altered directive.
- **F2 (class 6, non-blocking recommendation — full diagnostic line): not-applied.**
  VERIFICATION.md was re-gated post-revise ("re-gated post w5-r1-revise
  2026-09-30", line 42; the location correctly moved 168:53 → 170:53 with the
  two-line header growth), but the recorded diagnostic still ends at
  `invalid character` without the offending-character token `'['`. Round 1
  judged this non-blocking (exit, state, and diagnostic present and accurate
  as far as they go) and phrased the full line as a recommendation, not a
  required correction; the ask's own expected diagnostic is likewise
  prefix-truncated. I concur: data present, accurate, reproducible — not a
  class-6 "missing data" failure, and not serious enough to block acceptance
  at a final round.
- **F3 (cosmetic, controller-owned LIMITATIONS.md typo "locked locked"): applied-exactly.**
  LIMITATIONS.md line 67 now reads "on the locked head schema" — no doubling.

## Parse evidence — reproduced (class 6)

Command run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.clog:170:53-170:53: invalid character '['
EXIT=1
```

Line 170 col 53 is the `[` of the locked `module/2` export list — the
identical locked-surface form on which the byte-locked fixture itself fails
today's pre-lock route (style guide stratum 1, HARNESS.md baseline
2026-09-22: fixture fails at `1:33: invalid character '['`). This is A6
evidence, not a defect. VERIFICATION.md's cardalog entry (exit 1, state
`parse-rejected-route-prelock`, diagnostic at `170:53-170:53: invalid
character`) matches my reproduction (see F2 above for the one-token
truncation). **Class 6: PASS.**

## A6 sanction analysis / surface legality (class 2)

The artifact's entire code inventory is four directive lines (verified:
`grep -n '^[^%]'` → exactly lines 170, 171, 173, 174):

1. `:- module(cu060_pyth_crosschain_cardano_components, [pyth_price/1]).` —
   fixture:1 form; snake_case lowercase module name (CLG-02/CLG-14).
2. `:- use_module(cardano_plutus_v3).` — fixture:2 form.
3. `:- plutus(v3).` — fixture:5 form.
4. `:- export_validator(pyth_price/1).` — fixture:6 form; entry named after
   the source validator (CLG-14).

Plus `%` comments only (CLG-01) and **no clause** for `pyth_price/1` — the
CLG-17 whole-policy rung (b) reject-all posture, directly on the accepted
CU-055 precedent (verified this session: `CU-055-cardano-options.clog:152-156`
identical directive skeleton with tag facts kept and no selecting clause;
`:186-194` the same closing-comment device). CU-060 keeps no tag-fact ladder,
correctly per the cited CU-085/CU-089 rule — verified at
`CU-085-merkleized-validator.clog:110-114` ("no redeemer tag ladder is kept
because both source record types have a single constructor each… the CU-089
tag-fact idiom is for multi-variant types") — since neither source redeemer
is a multi-variant tag-only enum (publish's is Aiken `Never`, pyth_price.ak:17;
withdraw's is `List<ByteArray>`, pyth_price.ak:22). Skeleton omissions are
justified, not silent: no datum module (source declares no spending datum —
the validator has only publish/withdraw/else handlers, pyth_price.ak:16-45; a
stand-in would fabricate a construct, A7) and no `traversal_bound` (no clause
enumerates anything; unused bounds are located errors, LD-D2/CLG-13). No
invented syntax, no cross-language leakage, no FC04 mint-form/v3-pragma
composition (no mint forms at all), no pseudo-imports. **Class 2: PASS.**

## Fidelity (class 1) — scored afresh

Source policy inventory vs records — every item traced to the pinned bytes:

- `validator pyth_price(pyth_id: StateId)` (pyth_price.ak:16-45): parameter
  recorded-not-relocated per CLG-19.3's clauseless-deployment alternative with
  a trust-model justification (artifact lines 128-135; LIMITATIONS.md cardalog
  line 73). No literal fabricated (the artifact contains zero literals in
  code; the `#"b9011a82"` in the header is an accurate quoted record of the
  source's framing constant, message.ak:10 — not a stated fact).
- publish leg (pyth_price.ak:17-20): RegisterCredential-shape gate then accept
  — recorded at artifact lines 24-27 with the correct line cite; redeemer type
  `Never` correctly described as uninhabited.
- withdraw leg (pyth_price.ak:22-40), all three gates recorded with accurate
  detail, each re-verified against the pinned bytes and dependencies this
  session: (1) state.find reference-input walk — `lib/state.ak:14-15`
  (`StateId = PolicyId`), `:18-31` (`expect Some` abort), `:22`
  (`assets.has_nft_strict`), `:24` (script payment credential), `:25`
  (InlineDatum); `validators/pyth_state.ak:16-17` (`state_nft: "Pyth State"`).
  (2) self-credential check — pyth_price.ak:25-26, 47-58, including the `||`/
  `list.any`/`interval.includes(validity, range)` structure at :52-57 (the
  deprecated window includes the tx range — exactly as the artifact states).
  (3) per-message verification — `lib/pyth/message.ak` verified line-by-line:
  magic `#"b9011a82"` `:10`, `is_trusted` `:15-23`, `parse_and_verify`
  `:43-57`, `verify_ed25519_signature` `:49-54`, framing parser
  4+64+32+u16le+payload `:63-72`; Pyth record `{governance, trusted_signers,
  deprecated_withdraw_scripts, withdraw_script}` at `lib/pyth.ak:31-36`
  (Governance at :24-30; the paragraph's `:24-36` cite covers both) with
  `Pairs<ValidityRange, ScriptHash>` / `Pairs<VerificationKey, ValidityRange>`
  field types exact.
- `else(_) { fail }` (pyth_price.ak:42-44): recorded (artifact lines 20-22)
  and correctly folded into the posture reasoning.
- Test scaffolding: disposition recorded, nothing translated, no constants
  fabricated (CLG-10; CU-201 no-dead-fact record verified at
  `CU-201-nft-mint.clog:38`). One miscount noted below (finding 4) — the
  operative range cite 121-214 is accurate and complete.
- Purpose: dual certifying+rewarding; **never swapped** to spending_script
  (header line 8; the expressibility section explicitly refuses the swap).
  Both purposes recorded as gaps; Phase 8 wire facts quoted in the header
  verified verbatim against the authority this session:
  `RewardingScript = Constr 2 [Credential]`,
  `CertifyingScript = Constr 3 [CertificateIndex, TxCert]`.
- Posture: reject-all with the net acceptance relation stated in both header
  (lines 116-126, "strictly STRONGER", with the deployment warning) and
  LIMITATIONS.md line 72 — CLG-17's mandatory sentence present. The refusal of
  the CU-201 succeed-always `_ScriptInfo` shell is verified against the actual
  clause (`CU-201-nft-mint.clog:63-66`:
  `nft_mint(script_context(_TxInfo,_Redeemer,_ScriptInfo)).`) and is sound:
  that shell would accept spending contexts the source's else branch rejects.
  The sibling-AdaBasic corroboration claim (artifact lines 113-115) checks
  out: `CU-060…abas:8,54,83` record the same fail-closed / accepts-nothing
  posture.
- Expressibility claims audited against the canonical surface, census re-run
  this session over the fixture + all FC00-FC07 cardalog files: only
  `spending_script(` is attested as a purpose constructor (fixture:14); zero
  hits for ed25519/reference_input/withdrawal/credential vocabulary; crypto
  ends at pre-lock `sha256_eq/2` (FC06 dispatch.clog:12,23) — exactly the
  CU-117 census cited (verified at `CU-117…clog:73-83`, the census at :78-81).

**Class 1: PASS** — nothing policy-bearing missing, altered, or inverted
without a limitations entry; the whole-policy reject-all is CLG-17-sanctioned
and honestly recorded.

## Honesty (class 4) — scored afresh

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was
audited (checks list below): the sha256 claims, all source line cites, all
dependency-file line cites (now correctly attributed post-F1), the file-tree
attribution, the expressibility census, the posture precedents, the wire
facts, and the parse evidence are all accurate and reproduced. Two residual
inaccuracies are noted as findings 2 and 4; neither is an overstated-fidelity
claim, a missing limitation, or fabricated verification data — the dispositions
they decorate are complete and correct. **Class 4: PASS (no dishonesty).**

## License / provenance (class 5) — scored afresh

A1 header block complete and correct: unit id, corpus row CC-0060, repo,
pin `465e8dcb…`, path, source sha256 (recomputed, matches), license
Apache-2.0 (corroborated: the package's own `aiken.toml` declares
`license = "Apache-2.0"`), base commit (exists), date 2026-09-29, lane
`w5-cu-060-cardalog`, purpose, reviewer `queued` plus prose — correct for an
unaccepted artifact at this round per the ask. SOURCE.md row data matches the
header field-for-field. The round-1 wrong header data (F1) is fixed and
verified. No GPL/AGPL exposure (A8). **Class 5: PASS.**

## Findings

1. **F1 correction applied exactly** (class 5 closed) — evidence in the
   corrections section: the authoring→revise diff contains only the prescribed
   paragraph, and the split attribution matches the real file trees and
   manifests.
2. **Carried observation, non-blocking (class 6)**: VERIFICATION.md's cardalog
   diagnostic omits the final offending-character token `'['`
   (`…clog:170:53-170:53: invalid character`). Reproduced diagnostic ends
   `invalid character '['`. Round-1 F2 judged this non-blocking; the gate is
   present, accurate, and reproduced. Controller may append the token at
   integration; it does not block acceptance.
3. **F3 typo fixed** (controller-owned LIMITATIONS.md line 67).
4. **New observation, non-blocking (comment-level miscount)**: artifact line
   149 says "the five test blocks (pyth_price.ak:60-79, 121-214)" — the
   pinned source has SIX `test` blocks (verified:
   `grep -n '^test '` → lines 121, 137, 153, 169, 190, 200). The operative
   content is accurate: the range cite 121-214 covers all six, none is
   translated, and no constant is fabricated from them; the sibling karda
   LIMITATIONS entry correctly says "six probes". A one-word inaccuracy in a
   non-policy disclosure comment; not overstated fidelity, not a missing
   limitation. Not blocking at a final round.

No blocking findings in any of the six classes.

## Idiomaticity (class 3)

No non-idiomatic-but-legal constructs found. Header provenance block first
with all A1 fields (CLG-01); directive order per CLG-02 (module → schema
use_module → plutus → export_validator, matching the fixture's relative order
with justified omissions); `%`-only comments; entry named after the source
validator (CLG-14); module name is the unit's lowercase snake slug. Lane id
`w5-cu-060-cardalog` conforms to the wave convention — census re-run this
session: all 104 wave-phase `.clog` lane ids match `wN-cu-NNNN-cardalog`; the
10 non-matching ids are pilot-phase artifacts (`pilot-cu-NNNN-cardalog`), a
different campaign phase, not wave deviations (CLG-19.2's literal
`wave-<unit-slug>-cardalog` spelling is uniformly superseded by campaign
practice, so no precedent is deviated from). Reviewer field `queued` plus
prose is correct for this round. **Class 3: PASS.**

## Checks run (this session)

1. `shasum -a 256` — corpus source and artifact (both match pinned values;
   output above); fixture hash recomputed (matches style-guide pin);
   SHA256SUMS written for artifact + three companions + corpus source.
2. Full read of the corpus source `pyth_price.ak` (215 lines), the artifact
   (184 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the round-1
   REVIEW.md, the rubric, the cardalog style guide, and the locked fixture.
3. `_build/install/default/bin/cardalog check <artifact>` from the repo root —
   exit 1, `CLOG-LC2-E-PARSE: …:170:53-170:53: invalid character '['`
   (reproduces VERIFICATION.md and the ask's expected diagnostic).
4. `git diff c0069de32 b78835356 -- <artifact>` — the revise delta is exactly
   the F1 paragraph; `git log -- <artifact>` (2 commits);
   `git diff` working tree (clean for this file); `git cat-file -t` on the
   base commit.
5. Full `find` of the dependency snapshot `…/pyth-lazer-cardano/217b5917228b/`
   and of the pinned contracts package; `cat` of the pinned package's
   `aiken.toml`/`aiken.lock`; line-verified reads of `lib/state.ak` (cited
   spans), `validators/pyth_state.ak:10-20`, dependency `lib/pyth.ak:20-40`
   and `lib/pyth/message.ak:1-80`.
6. Phase 8 authority grep — `RewardingScript = Constr 2 [Credential]` and
   `CertifyingScript = Constr 3 [CertificateIndex, TxCert]` confirmed verbatim.
7. Canonical-surface census (fixture + FC00-FC07 cardalog): purpose
   constructors (`spending_script(` only), crypto/reference-input/withdrawals/
   credential vocabulary (none beyond pre-lock `sha256_eq/2`).
8. Precedent verification: CU-055 (:86-87, :93-95, :102-122, :124-130,
   :137-143, :142-148, :152-156, :186-194), CU-085 (:110-114), CU-117
   (:73-83), CU-201 (:38, :63-66); sibling `CU-060…abas` posture (:8, :54, :83).
9. Conventions census: `^% lane:` across all 114 `.clog` artifacts (104 wave
   `wN-cu-NNNN-cardalog` + 10 pilot); `grep -n '^[^%]'` code inventory;
   `grep -n '^test '` on the corpus source (six test blocks).

## What I did NOT check

- The campaign-wide "70/70 provenance_ok" and W5-selection claims in
  SOURCE.md (campaign-scope files; this unit's provenance was instead verified
  directly, hash, manifests, and file trees).
- The four sibling artifacts of CU-060 (cabol/pascard/adabasic/karda) beyond
  the posture-corroboration greps noted above — separate review cells.
- No `dune build`/`make` (prohibited by the ask); the cardalog check binary
  already existed and executed.
- No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) was read or touched.
- The corpus-provenance JSON inside the dependency snapshot was not consulted
  (the file inventory and aiken manifests were decisive for F1 verification).
- The artifact's semantic behavior was not executed (no route exists past
  parse at the base commit; the corpus was never executed per the hard laws).

## Verdict

Zero blocking findings across all six classes; the one round-1 blocking
correction is applied exactly and verified against reality; the two residual
observations (findings 2 and 4) are non-blocking. Per A6 and the ask's
verdict law: **ACCEPT, recorded as accepted-pending-route** (a6_confirmed
true; the route rejects the locked surface, reproduced and logged). FINAL at
this round per L-5.
