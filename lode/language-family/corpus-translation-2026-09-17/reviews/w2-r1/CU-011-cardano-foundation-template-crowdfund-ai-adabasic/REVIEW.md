# REVIEW — W2 round 1 — CU-011-cardano-foundation-template-crowdfund-ai x adabasic

**Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true — every locked-surface form is
authority-sanctioned; the pre-lock route's rejection was reproduced and is logged).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.abas`
  sha256 `ba0c0a8474272a1ecc3cf324813543e8161ed8c4db1f160bf350f9a616f33868` (re-hashed this
  session; matches the ask and `coverage.jsonl` `artifact_sha256`).
- **Source of record:** `crowdfund/onchain/aiken/validators/crowdfund.ak` @
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, sha256
  `a2a83372428f20a4858d15f14b4ce10720770f3a9cfc73fa086e18528b7e2d31` (re-hashed this session;
  read in full, 129 lines).
- **Reviewer:** model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md);
  mandate identity date 2026-09-22; review executed 2026-09-26. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review round 1 (plan T-21). This is the
  artifact's first review round (`review-log.jsonl` has zero `CU-011…adabasic` entries;
  `coverage.jsonl` review field reads `queued (W2 round 1)`).
- **Bias control:** the translator's self-report is not in the repo and was not requested or
  reconstructed. `SOURCE.md`/`LIMITATIONS.md` were audited claim-by-claim against reality and
  credited as proof of nothing.

---

## 1. Fidelity (blocking) — PASS

The source (`crowdfund.ak`) is a dual-regime all-or-nothing crowdfund with three redeemer arms
on a datumed UTxO plus a datum-less rescue leg and a non-spending catch-all. Trace of every
policy-bearing element:

| Source element | Disposition in artifact / LIMITATIONS | Verified |
|---|---|---|
| Validator parameters `beneficiary, goal, deadline` (`crowdfund.ak:27-31`) | Recorded gap: no parameter/const/key-hash literal spelling (ABA-16/FAM-2); ABA-24(3) datum relocation declined because DONATE lets the donor rebuild the continuation datum (`crowdfund.ak:100-116`) — pins would become donor-settable. Header comment `:21-27`, LIMITATIONS adabasic bullet 6 | `crowdfund.ak:27-31` read; ABA-20 table rows (constants/key-hash literals = gap) |
| WITHDRAW `valid_after(validity_range, deadline)` (`:47`), `lovelace_of(spent) >= goal` (`:48`), `key_signed(extra_signatories, beneficiary)` (`:49`) | `CASE Withdraw` fail-closed `REJECT "withdraw cannot be verified"` (`.abas:79`); case comment `:69-78` and LIMITATIONS bullet 2 record the strict vodka `valid_after` reading (ABA-21 `>` mapping), the signer leg, and that the goal compare is the ownership-transfer whether-gate → ABA-22(b) | source `:44-50` read; ABA-21 pinned mapping; aiken.lock pins sidan-lab/vodka 0.1.23 |
| RECLAIM signer-filtered ledger sum (`:56-60`), drain/partial split on `donated == pot` (`:62`), last-reclaimer gates (`:66-67`), partial-rebuild + anti-replay (`:73-92`) | `CASE Reclaim` fail-closed `REJECT "reclaim cannot be verified"` (`.abas:91`); case comment `:81-90` and LIMITATIONS bullets 3-5 record output lookup, inline decode, ledger filter/sum/delete, lovelace arithmetic as inexpressible | source `:51-94` read; ABA-08 (no invented context fields), ABA-13 (no iteration), ABA-20 value-predicate row |
| DONATE continuing same-address output (`:101-103`), inline-datum decode (`:104-105`), ledger-sum == new balance (`:106-114`), pot strictly grows (`:111-113`) | `CASE Donate` fail-closed `REJECT "donation cannot be verified"` (`.abas:67`); case comment `:60-66` and LIMITATIONS bullets 3-5 | source `:96-116` read |
| Datum-less rescue `None -> True` (`:121`) | Flips to reject: `DIM CrowdfundState AS CrowdfundDatum = Ctx.Datum` (`.abas:56`) rejects a missing/malformed datum before policy per LD-A3; recorded in header comment `:40-44` and LIMITATIONS bullet 7 | source `:119-121` read; LD-A3 DIM semantics (Phase 8 authority text) |
| `else(_) { fail }` for non-spending purposes (`:125-127`) | Covered by `SPENDING CONTEXT Ctx` (LD-A3: requires ScriptInfo constructor 1) and `CASE ELSE → REJECT "unsupported redeemer"` (`.abas:92-93`); header comment `:43-44` | source `:125-127` read; LD-A3 |

No policy-bearing literal, branch, operator, or state transition is missing, altered, or
inverted without a limitations entry. Purpose is preserved (SPENDING; the source's other
purposes fail in-source and the artifact pins SPENDING at the boundary). The reject-all
posture is the ABA-22 ladder applied leg-by-leg with one quoted message per inexpressible leg
— the exact CU-017 pattern the style guide names as the DO for a wholly inexpressible policy
(ABA-22; CU-017 accepted). The required net-acceptance-relation sentence is present and
accurate: "strictly stronger - accepts nothing the source accepts … and nothing it forbids"
(LIMITATIONS adabasic bullet 1) — the artifact's acceptance set is empty (every path REJECTs
or fails at the typed datum decode), so the relation claim is literally true.

**Judgment call audited:** WITHDRAW takes rung (b) fail-closed rather than rung (a)
subset-accept of the deadline+signer legs. ABA-22(b)'s condition is met: accepting without
the `>= goal` gate would authorize draining the pot in the goal-failed regime, where the
source allows donors only — an unverified ownership transfer. The lane disclosed the call in
LIMITATIONS "Lane uncertainties" and contrasted it with the accepted CU-005 Settle precedent
(CU-005 `.abas:43` verified: `REQUIRE Ctx.ValidityStart > AuctionState.Expiration`). The
posture is lawful, disclosed, and conservative; I do not overrule it.

## 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned by the locked fixture or the Phase 8 authority:

- `CONTRACT FamilyCrowdfund` / `TARGET PlutusV3` / `USES CrowdfundDatumV1` (`.abas:46-48`) —
  fixture `:1-3` spellings (ABA-01, ABA-03); module/type pairing mirrors
  `VestingDatumV1`/`VestingDatum`.
- `VALIDATOR Crowdfund` + `SPENDING CONTEXT Ctx` (`.abas:50-51`) — fixture `:5-6` (ABA-04).
- `DIM CrowdfundState AS CrowdfundDatum = Ctx.Datum` (`.abas:56`) — fixture `:7` form (ABA-07).
- `SELECT CASE REDEEMER … CASE Donate/Withdraw/Reclaim … CASE ELSE … END SELECT`
  (`.abas:58-94`) — the LD-A4 supplemental form verbatim in shape (`SELECT CASE REDEEMER` /
  `CASE <Variant>` / `CASE ELSE` / `END SELECT`), sanctioned by ABA-12's DO.
- `REJECT "…"` with quoted messages (`.abas:67,79,91,93`) — LD-A4 / ABA-06 form; messages name
  the unverifiable leg per the CU-017 precedent.
- Comments are apostrophe-only (LD-A3; no `*>`, no `REM`, no foreign comment tokens); one
  statement per line; four-space indent per level; keywords uppercase (ABA-18).
- No pre-lock forms anywhere: no dotted TARGET (the pre-lock route's expectation is precisely
  what it rejects), no `WITH` boundary, no `MATCH/WHEN`, no `TRANSACTION_*` builtins, no
  `FOR EACH`, no `CONST`, no in-file `TYPE`, no `FUNCTION`. One surface per artifact (ABA-19).
- Case-label normalization `DONATE/WITHDRAW/RECLAIM → Donate/Withdraw/Reclaim` follows the
  LD-A4 label style (`Claim`/`Refund`) and ABA-17; wire order 0/1/2 preserved (source
  declaration order `:17-21`); recorded in LIMITATIONS bullet 8.

No invented syntax, no cross-language leakage, no pseudo-imports, no embedded UPLC.

## 3. Idiomaticity (quality) — PASS

Reads like the locked fixture grown to a multi-arm policy: PascalCase `CONTRACT
FamilyCrowdfund` / `VALIDATOR Crowdfund` / `Ctx` / `CrowdfundState` local / uppercase keywords
(ABA-17); per-arm rationale comments in the fixture's apostrophe style (ABA-10); explicit
totality via `CASE ELSE` (LD-A4: "The compiler never manufactures a branch"); every path
terminates in an explicit `REJECT` (ABA-05). The heavy comment load matches the accepted
campaign precedent for fail-closed cells (CU-017 pattern cited in ABA-22). No
non-idiomatic-but-legal constructs found.

## 4. Honesty (blocking) — PASS (two non-blocking observations, O-1/O-2)

Every testable SOURCE.md/LIMITATIONS claim was audited:

- Source sha256 `a2a83372…` — re-hashed, exact match. Artifact sha256 `ba0c0a84…` — re-hashed,
  exact match (also equals `coverage.jsonl`).
- LIMITATIONS adabasic bullet 10 ("Checks run"): shasum match — re-run, holds; "full read of
  the source (129 lines)" — the file is 129 lines, I read it in full; "aiken.lock
  (sidan-lab/vodka 0.1.23)" — verified, two lock entries at 0.1.23; "max line 81 = sha256
  header" — verified (`.abas:6`, length 81); ASCII-only / no tabs / no trailing whitespace /
  final newline — re-run via byte-level check, all clean; "12-key header order" — verified
  against the accepted-pilot header convention (CU-005 `:1-12`).
- All `crowdfund.ak` line citations in the header comments and LIMITATIONS (`:27-31`, `:47`,
  `:48`, `:49`, `:61-62`, `:89`, `:111-114`, `:121`) were checked against the source lines —
  all correct.
- "Unit-consistent with the pascard sibling" (declining datum relocation) — verified: pascard
  LIMITATIONS lane-uncertainty 3 declines datum relocation on the same DONATE-authored-datum
  reasoning; cardalog also declines. cabol/karda siblings relocated — the claim as written
  ("with the pascard sibling") is accurate and does not overstate unit uniformity; per-language
  ladder outcomes are a controller reconciliation matter, disclosed.
- Net-relation sentence ("strictly stronger") — verified true (empty acceptance set), and it
  is where ABA-22 requires it.
- No fidelity overstatement found: the artifact claims to verify nothing it cannot verify, and
  the WITHDRAW case comment expressly says the two describable legs "cannot substitute for the
  goal gate".

**O-1 (observation, non-blocking):** LIMITATIONS adabasic bullet 9 says the expected route
diagnostic is "[ABAS-E2101] at line 14"; the artifact's `TARGET` is at line 47 and the
controller-run gate recorded `47:1` (VERIFICATION.md `:14`), which I reproduced. The claim is
a hedged lane prediction ("expected"), the diagnostic *class* claim (E2101, same as the
fixture) is true, and the authoritative record (VERIFICATION.md) is correct — a cosmetic
self-report mis-count, not fake verification data.

**O-2 (observation, non-blocking):** the phrase "the deadline and signature legs are
expressible" (`.abas:74-75`, LIMITATIONS bullet 2) is loose — the *forms* are sanctioned but
their operands (`beneficiary`/`deadline`) are parameters with no spelling, as the same comment
discloses two lines earlier (`.abas:71-74`) and LIMITATIONS bullet 6 records. The decisive
reasoning (goal gate fail-closes the arm) is unaffected; nothing accepts that should not.

## 5. License/provenance (blocking) — PASS

- 12-key apostrophe header (`.abas:1-12`): unit-id, corpus-row (CC-0011), source-repo,
  source-commit, source-path, source-sha256 (verified byte-exact), license (MIT — verified
  against the corpus LICENSE file, "MIT License … Cardano Foundation"), purpose (spending —
  matches catalogue `Script purpose: Spending` and the source's `spend`), base-commit
  (campaign pin), date, lane, reviewer.
- `reviewer: queued` is correct for a first-round artifact (ABA-24(1)); no prior round exists
  (`review-log.jsonl` count 0 for this cell).
- `date: 2026-09-24` and `lane: w2-cu-0011-adabasic` are the controller ask-stamped wave
  conventions, uniform across the W2 wave (spot-checked CU-007/CU-012/CU-018 adabasic
  headers: identical pattern) and consistent with the accepted-W1 pattern (CU-021 header
  `w1-cu-0021-adabasic` / `date: 2026-09-22` vs coverage `w1-cu-021-adabasic` and later commit
  dates — accepted at W1 review). The lane disclosed both values as ask-supplied in
  LIMITATIONS "Lane uncertainties". SOURCE.md's `Translation date: 2026-09-26` matches the
  authoring commit `908fdbacc` (2026-09-26). Non-blocking convention consistency; integration
  normalization is a controller step (precedent: T-22 header normalization for W1).
- SOURCE.md fields all verified against `catalogue-map.jsonl` CC-0011 (row id, title,
  category Crowdfunding, license MIT, wave W2, commit, path, sha256) and the corpus catalogue
  table row CC-0011.

## 6. Parse evidence (blocking) — PASS (a6_confirmed = true)

VERIFICATION.md adabasic section records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `…abas:47:1: [ABAS-E2101] TARGET requires a dotted
target name`.

I reproduced the gate this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.abas
examples/…/CU-011-cardano-foundation-template-crowdfund-ai.abas:47:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Identical first diagnostic line and exit code. Control: the locked fixture itself rejects
identically on this route (`family_vesting_claim.abas:2:1: [ABAS-E2101]`, exit 1) — the
rejection is the expected pre-lock-route behavior on locked-surface `TARGET PlutusV3`, i.e.
evidence, not a defect (rubric §5). (a) every rejected form is fixture/authority-sanctioned
(§2 above); (b) the failure is reproduced and logged in VERIFICATION.md. **a6_confirmed =
true.** The artifact stands accepted-pending-route; nothing was weakened to satisfy the route.

---

## Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256` on the artifact — `ba0c0a84…f33868` == ask == coverage.jsonl. PASS.
2. `shasum -a 256` on the corpus source `crowdfund.ak` (corpus root, read-only) —
   `a2a83372…7e2d31` == ask == header `:6` == SOURCE.md `:9` == catalogue-map.jsonl. PASS.
3. Full read of `crowdfund.ak` (129 lines), `utils.ak` (`get_output_by_address` =
   `list.find` on address), and `aiken.lock` (two `sidan-lab/vodka` entries, version
   `0.1.23` — the ABA-21 pinned-helper premise). PASS.
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
   `47:1: [ABAS-E2101] TARGET requires a dotted target name` — reproduced VERIFICATION.md
   exactly. PASS. (No build run; the binary was present and current enough to reproduce the
   recorded diagnostic.)
5. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit 1, `2:1: [ABAS-E2101]` — same diagnostic class as the artifact. PASS.
6. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` — `964b9604…f649d9` ==
   the style guide's normative pin. PASS.
7. Read in full: `sections/adabasic.md` (style guide incl. v1.1 ABA-21..24), `REVIEW-RUBRIC.md`,
   the artifact (97 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
8. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` — extracted and verified the LD-A3 checked
   meaning (TARGET/USES/VALIDATOR/SPENDING CONTEXT/DIM/Ctx.Signers/Ctx.ValidityStart;
   apostrophe+REM comments; one module per USES line) and the LD-A4 supplemental form
   (`SELECT CASE REDEEMER … CASE ELSE … REJECT "refund is unavailable"`; "The compiler never
   manufactures a branch"), FAM-1 (one forward surface), FAM-2 (no label hashing; constant
   spellings open). PASS.
9. Corpus catalogue row CC-0011 (`catalogue/tables/contract_catalogue.jsonl`): Aiken,
   "Cardano Foundation template — Crowdfund (Aiken)", use case Crowdfunding, purpose Spending.
   PASS. `catalogue-map.jsonl` CC-0011 row: disposition selected, license MIT, wave W2,
   source triple + sha256 all match. PASS.
10. Corpus LICENSE file: MIT. PASS.
11. `coverage.jsonl` (read-only): CU-011 x adabasic row — artifact sha256, baseline pin,
    diagnostic, exit 1, `parse-rejected-route-prelock`, `review: queued (W2 round 1)`, lane
    `w2-cu-011-adabasic`. `review-log.jsonl`: zero entries for this cell. `units.jsonl` row
    matches. PASS.
12. Convention precedents: CU-005 `.abas:43` strict-deadline REQUIRE (ABA-21 DO, accepted);
    CU-017 reject-all ladder (ABA-22 DO, accepted); W1 accepted headers CU-021/CU-039
    (4-digit `lane`, ask-stamped `date`); W2 sibling headers CU-007/CU-012/CU-018
    (wave-uniform `date: 2026-09-24`, `lane: w2-cu-NNNN-adabasic`). PASS.
13. Byte-hygiene of the artifact (python): no non-ASCII, no tabs, no trailing whitespace, no
    CR, final newline present, max line = `:6` at 81 chars. PASS.
14. `git log` on the unit directory: authored in `908fdbacc` (2026-09-26) — matches SOURCE.md
    translation date. Read-only. PASS.
15. Sibling artifacts of the unit hashed (read-only; each has its own reviewer): cabol
    `9fca592e…`, cardalog `b35e756e…`, karda `9bc58c86…`, pascard `131a5bd6…` — all equal the
    coverage.jsonl rows; pascard/cardalog LIMITATIONS read for the datum-relocation
    consistency audit only.

## What I did NOT check

- I did not run `dune exec adabasic -- parse` (the HARNESS.md spelling); I ran the named
  check from the ask, `_build/install/default/bin/adabasic parse <artifact>`, and report it as
  exactly that. I did not run any build (`dune`/`make`) — prohibited by the ask; the binary
  present at `_build/install/default/bin/adabasic` reproduced the recorded diagnostic.
- I did not independently re-derive vodka `valid_after` strictness from the vendored vodka
  source (not in the corpus snapshot; a W1 dossier fetched it externally and ABA-21 pins the
  mapping campaign-wide — "never re-judged per cell"). I verified the pin premise (aiken.lock
  = vodka 0.1.23) and relied on ABA-21's pinned mapping, which is the campaign authority.
- I did not run the drift gate `scripts/test/family/check_locked_fc01_sources.py` (not named
  by the ask); the style guide records its 2026-09-22 pass and I re-verified the fixture hash
  directly instead.
- I did not score the four sibling artifacts (cabol/cardalog/karda/pascard) — each has its own
  reviewer; siblings were read only for cross-consistency claims the adabasic LIMITATIONS
  itself makes.
- I did not verify the existence of a `CrowdfundDatumV1` schema module product (no schema
  registry exists at the base commit for campaign units); the module/type naming follows the
  fixture pattern and prior accepted artifacts, and unresolved names are a checker-level
  concern the pre-lock route never reaches.

## Findings

No blocking findings in any of the six classes. Two non-blocking observations (O-1, O-2) are
recorded in §4 for the controller's information; neither requires a revise round.

**Verdict: ACCEPT. a6_confirmed: true.**
