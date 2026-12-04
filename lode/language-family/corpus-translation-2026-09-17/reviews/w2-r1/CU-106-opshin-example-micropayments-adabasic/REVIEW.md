# VERDICT: ACCEPT — CU-106-opshin-example-micropayments × adabasic (W2 round 1)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-22 per the dispatch's reviewer-identity block; session executed 2026-09-26 host time
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified to
  exist this session (`git cat-file -e` OK; `git log -1` shows commit date 2026-09-18)
- repo HEAD at review time: `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2
  authoring (T-19/T-12) — 120 artifacts across 24 units, …", 2026-09-26), branch
  `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.abas`
  sha256 `39c9a7eec11e5e928fb1a3e0b1e67d841f72e8178cbc42dd64ce62d66cb6ca4c` — verified by my own
  `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row
  (`artifact_sha256`, sha-pinned to the bytes I reviewed)
- recommended recording: **accepted-pending-route** (a6_confirmed = **true** — every locked-surface
  form the artifact uses is fixture/Phase-8/style-guide sanctioned (§2), and the parse failure is
  reproduced by me and logged in VERIFICATION.md byte-identically (§6))
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w2-r1/CU-106-opshin-example-micropayments-adabasic/`, created with
  `mkdir -p`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`), `src/`, `test/`, `Makefile`, `examples/`
  file, or locked-surface-migration file was created, modified, or staged; the artifact was not
  modified; no corpus code executed (corpus files read and hashed only); git used read-only
  (`log`, `cat-file`); no builds run (the pre-existing `_build/install/default/bin/adabasic`
  binary was invoked for the prescribed parse gate only). Campaign ledgers were **read** only, to
  audit header↔ledger consistency per ABA-24(2) and the W1/pilot precedent.

## 0. Verdict in one paragraph

The artifact is a correct, honest, fully sanctioned locked-surface translation of the OpShin
micropayment-channel validator's spending policy into the only posture this surface can bear:
reject-all. The source's two enforceable boundary checks — the Spending-purpose assert
(micropayments.py:73) and the typed channel-datum decode (:74-76) — are carried by the fixture's
own `SPENDING CONTEXT` + typed `DIM` pair (artifact:42,46; LD-A3 semantics); the redeemer
dispatch over the source's two `ChannelAction` constructors plus total fallback is the LD-A4
sanctioned `SELECT CASE REDEEMER` shape with verbatim constructor names (`Micropayments`,
`TearDown`, `CASE ELSE`); and both policy legs fail closed (`REJECT "… cannot be verified"`,
artifact:60,68) because no conjunct of either accept condition is expressible without a
meaning change — ABA-22 rung (b), the same reject-all ladder as the accepted CU-017 `.abas`.
Every owed source check (nonce monotonicity, amount>0, ed25519 over str(amount)+str(nonce),
balance fold, continuation output/value/inline-datum/exact-state, either-signer disjunction,
per-recipient lovelace floors) is enumerated in the arm comments and again in LIMITATIONS.md with
line-accurate claims I re-verified against the pinned source. The net acceptance relation
(reject-all, strictly stronger) is stated in the banner and LIMITATIONS per ABA-22. Every
testable claim in SOURCE.md, LIMITATIONS.md and VERIFICATION.md re-derived true this session,
including the parse diagnostic (reproduced byte-identically) and both sha256 pins. The rejection
is the expected pre-lock-route rejection of the fixture's own `TARGET PlutusV3` spelling — the
route rejects the locked fixture itself with the same diagnostic class (reproduced, §6) — so A6
holds and the artifact should be recorded accepted-pending-route.

## 1. Fidelity (blocking) — PASS

Source of record read IN FULL this session (176 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/micropayments.py`,
sha256 `907fc4eaa2c6dddf2410822436b8d069106fa9253521dd06b191fe59a39983e3` — matches the dispatch,
the artifact header (`:6`), SOURCE.md (`:9`) and units.jsonl (`source_sha256`).

Policy inventory and its disposition:

| Source element | Where | Disposition in artifact |
|---|---|---|
| Datum `PaymentChannel{balance_alice, pubkeyhash_alice, balance_bob, pubkeyhash_bob, nonce}`, CONSTR_ID 0 | micropayments.py:14-21 | `DIM ChannelDatum AS PaymentChannel = Ctx.Datum` (artifact:46) via `USES PaymentChannelV1` (artifact:39) — source type name kept verbatim; field-level policy inexpressible, no field referenced (recorded LIMITATIONS adabasic bullet 7; mirrors accepted CU-017 shape) |
| Redeemer `ChannelAction = Union[Micropayments, TearDown]` (CONSTR_ID 0/1); `Micropayments.payments: List[Micropayment]`; `MicropaymentAlice/Bob{amount,nonce,sig}` | :24-54, :65 | `SELECT CASE REDEEMER` arms `CASE Micropayments` / `CASE TearDown` (artifact:49,61) — verbatim source constructor names (CU-017 precedent); payload binding beyond LD-A4's bare `REDEEMER` unattested (ABA-20 table), payload loss inside the fail-closed leg, recorded LIMITATIONS bullet 1 |
| `assert isinstance(purpose, Spending)` | :73 | `SPENDING CONTEXT Ctx` (artifact:42) + banner artifact:23-27 — LD-A3 purpose constraint; purpose preserved (spending), never swapped |
| `own_spent_utxo` + `resolve_datum_unsafe` + `check_integrity(datum)` | :74-76 | typed `DIM` (artifact:46) with comment artifact:43-45 — LD-A3: missing/malformed datum rejects at the DIM |
| TearDown: `pkh_alice in signatories or pkh_bob in signatories` | :85-90 | inexpressible (no boolean OR — ABA-20; not approximated by two REQUIREs, which would change either→both — LIMITATIONS bullet 3); arm fails closed `REJECT "teardown cannot be verified"` (artifact:68), owed policy stated in arm comment artifact:62-67 |
| TearDown: per-output scan summing lovelace (`o.value.get(b"",{b"":0}).get(b"",0)`) by payment-credential hash; `amount_alice >= balance_alice_datum`, `amount_bob >= balance_bob_datum` | :91-106 | inexpressible (no output/address/value projections — ABA-08/ABA-20); inside the same fail-closed arm; owed policy in comment artifact:62-67; recorded LIMITATIONS bullets 2,5. Source's stake-key remark (:95) is commentary, not policy — correctly not translated |
| Micropayments fold: `payment.nonce > nonce` (replay), `payment.amount > 0`, nonce update | :114-121 | inexpressible (no iteration — ABA-13/ABA-20); arm fails closed `REJECT "micropayments cannot be verified"` (artifact:60), owed policy in comment artifact:50-59 |
| Per-payment `verify_ed25519_signature(pubkeyhash_{alice,bob}, (str(amount)+str(nonce)).encode(), sig)`; balance updates | :122-137 | inexpressible (no crypto predicate on locked surface — only pre-lock SHA2_256_EQ, ABA-20); same arm/comment; recorded LIMITATIONS bullets 1,4. Comment's "over str(amount) + str(nonce)" matches :125/:133 (nonce is the just-updated payment nonce — comment does not overclaim) |
| `assert False, "Invalid type of micropayment!"` (non-Alice/Bob payment) | :138-139 | unreachable payload-discrimination inside the reject-all arm; no separate translation needed |
| Continuation: first output at own address (:143-151), per-token value non-decrease (:152-157), `SomeOutputDatum` inline-datum requirement (:158-161), `check_integrity` (:165), exact `PaymentChannel` state equality (:167-173) | :141-173 | inexpressible (no continuation output/value/datum views — ABA-20); same arm; comment artifact:54-57 states the owed policy accurately ("keeps every locked token" = non-decrease; "inline datum equals the accumulated state"); recorded LIMITATIONS bullets 1,5 |
| `assert False, "Wrong redeemer passed!"` | :174-176 | `CASE ELSE REJECT "unsupported redeemer"` (artifact:69-72) — semantically equivalent (both reject every other redeemer); comment cites the source message verbatim |
| Implicit setup comment | :64 | no validator leg — nothing to translate; recorded LIMITATIONS bullet 8 (line-accurate: source :64 is exactly that comment) |

Policy-bearing literals: the source hard-codes **no** amounts, key hashes, or signers — every
party and balance is datum-carried (verified by full read). LIMITATIONS bullet 9's claim "no
amounts, hashes, or signers are altered (none are hard-coded in the source)" is true; there is
nothing to alter and nothing was invented (no CONST spelling picked — ABA-16/FAM-2 respected).

Fail-closed rung check (ABA-22): rung (b) is correct for both legs. No conjunct of either accept
condition is expressible without a meaning change: the TearDown signer condition needs OR
(unattested); a both-sign `REQUIRE` pair would tighten either→both AND still leave the payout
floors unenforced, accepting source-rejected transactions (both-signed, pay-nothing teardowns) —
a silent weakening, honestly refused in LIMITATIONS bullet 3. The Micropayments leg authorizes
balance rewrites against locked value; documented fail-open (rung c) would be a security hole.
Reject-all is the permitted whole-policy posture (ABA-22 DO, CU-017 `.abas:48,57,63,65`).

Net acceptance relation: stated twice — banner artifact:33-35 ("Net relation to the source:
reject-all … the source accepts well-signed teardowns and payment sequences") and LIMITATIONS
bullet 6 ("reject-all — strictly stronger"). Accurate: the artifact accepts nothing; its
acceptance set (empty) is a strict subset of the source's. The ABA-22-required sentence is
present. No silent simplification found.

## 2. Surface legality (blocking) — PASS

Full form inventory of the artifact (read in full; 76 lines) against sanction:

| Form | Artifact line | Sanction |
|---|---|---|
| `'` apostrophe comments (metadata + prose) | 1-35, 43-45, 50-59, 62-67, 70-71 | LD-A3 ("AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected" — PHASE8-DESIGN-ACTIONS.html LD-A3 section, read this session); fixture:9 |
| `CONTRACT FamilyMicropaymentChannel` … `END CONTRACT` | 37, 75 | fixture:1,15; ABA-01 |
| `TARGET PlutusV3` | 38 | fixture:2; LD-A3 normative spelling |
| `USES PaymentChannelV1` (one module, one line) | 39 | fixture:3; LD-A3 one-module-per-line; campaign schema convention `<SourceDatumName>V1` — accepted CU-017 `.abas:29` `USES EscrowDatumV1`, CU-112 `.abas:15` `USES VestingDatumV1` (both read this session) |
| `VALIDATOR Channel` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` | 41-42, 74 | fixture:5-6,14; LD-A3 |
| `DIM ChannelDatum AS PaymentChannel = Ctx.Datum` | 46 | fixture:7; LD-A3 ("DIM … AS … = … is the general typed-local form") |
| `SELECT CASE REDEEMER` / `CASE Micropayments` / `CASE TearDown` / `CASE ELSE` / `END SELECT` | 48-73 | LD-A4 supplemental example (verbatim shape: `SELECT CASE REDEEMER … CASE Claim … CASE Refund … CASE ELSE … REJECT "unsupported redeemer" END SELECT` — PHASE8 LD-A4 section, read this session); ABA-12 DO; accepted CU-017 `.abas:37-66` |
| `REJECT "micropayments cannot be verified"` / `REJECT "teardown cannot be verified"` / `REJECT "unsupported redeemer"` | 60, 68, 72 | LD-A4 `REJECT "refund is unavailable"` / `"unsupported redeemer"`; ABA-06 (FC05 `port.abas:25`, verified this session); CU-017 message idiom ("… cannot be verified") |

No pre-lock forms anywhere: no dotted `TARGET`, no `WITH`/`MATCH`/`WHEN`, no `TRANSACTION_*`
builtins, no `FOR EACH`/`SUM`/`WHILE`, no `CONST` identity literals, no `AND`/`OR`, no in-file
`TYPE` declarations, no `*>` comments — ABA-19 single-surface discipline holds. No invented
syntax, no pseudo-imports, no embedded UPLC, no cross-language leakage.

The one form the pre-lock route rejects — `TARGET PlutusV3` (artifact:38) — is the locked
fixture's own normative spelling (fixture:2; LD-A3 "The locked AdaBasic fixture is the normative
spelling"); the route rejects the fixture itself with the same diagnostic class (§6). Per the
ask and rubric §5, A3 is judged by sanction, not by route acceptance.

## 3. Idiomaticity (quality) — PASS

- ABA-17 naming: `FamilyMicropaymentChannel` (Family<Unit><Phrase> PascalCase), `VALIDATOR
  Channel` (PascalCase role), `Ctx`, `ChannelDatum` PascalCase, keywords UPPERCASE — fixture
  shapes throughout; source datum name `PaymentChannel` and constructor names kept verbatim.
- ABA-18 layout: four-space indent per level (validator body 4, CASE labels 8, arm bodies 12),
  one statement per line, apostrophe comments, no tabs (read in full) — the exact CU-017
  `.abas` indent pattern.
- ABA-10/ABA-22 rationale comments on every arm, each stating the owed source policy and the
  missing capabilities; banner states the net relation — the accepted fail-closed idiom.
- ABA-06 message-carrying `REJECT`s; message text follows CU-017's "… cannot be verified" and
  LD-A4's "unsupported redeemer" spellings.
- LD-A4 explicit totality: `CASE ELSE` kept — the source's own else arm (:174-176) rejects too,
  so here CASE ELSE is not merely defensive but policy-faithful.
- Header layout (12 metadata keys, blank, prose policy banner, blank, CONTRACT) matches the
  accepted CU-017 `.abas:1-29` layout pattern (read this session).

No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every claim I could test, tested (bias control honored: no translator self-report was requested
or reconstructed; SOURCE.md/LIMITATIONS.md were audited against reality, credited as nothing):

- SOURCE.md row metadata (CC-0106, OpShin/opshin @ 87081774…, examples/smart_contracts/micropayments.py,
  sha256 907fc4ea…, MIT, "Micropayment channel / repeated payment", W2) — matches units.jsonl
  CU-106 row (read this session: `contract_id CC-0106`, `license MIT`, `wave W2`,
  `source_sha256 907fc4ea…`) and W2-selection.md:13,79; source sha256 re-derived by me (§7
  check 2).
- LIMITATIONS adabasic section — all nine bullets verified against the source and authorities
  this session: bullet 1 (iteration/signature/fold/continuation inexpressible — source :114-173
  vs ABA-20 table) true; bullet 2 (TearDown disjunction + payout floors inexpressible — :87-106)
  true; bullet 3 (OR unattested, ABA-20; either→both refusal) true and line-faithful; bullet 4
  (only pre-lock SHA2_256_EQ; `verify_ed25519_signature` :123/:131 a gap) true; bullet 5 (no
  output/address/value/datum projections — ABA-08/ABA-20) true; bullet 6 (net relation
  reject-all, strictly stronger) true per §1; bullet 7 (no datum field referenced; CU-017
  shape) true — CU-017 `.abas:35` declares `EscrowState` and references no field; bullet 8
  (source :64 implicit-setup comment, nothing to translate) line-accurate; bullet 9 (no
  hard-coded amounts/hashes/signers in source) verified by full read.
- Lane uncertainties (LIMITATIONS:19): "the campaign-base route rejects even the locked fixture"
  — reproduced by me (§6 cross-check). "USES PaymentChannelV1 follows the campaign
  schema-convention (… accepted CU-112 VestingDatumV1 / CU-017 EscrowDatumV1)" — both verified
  (CU-112 `.abas:15`, CU-017 `.abas:29`, read this session). "CASE labels … mirror the source
  constructor names, following the CU-017 precedent" — true (source :50/:58 class names;
  CU-017 `.abas:38,49,58`). "Reject-all posture is ABA-22 rung (b)" — true per §1.
- VERIFICATION.md adabasic entry (exit 1, parse-rejected-route-prelock, diagnostic at 38:1) —
  reproduced byte-identically by me (§6). No fake verification data.
- SOURCE.md "Translation date: 2026-09-26" vs header `' date: 2026-09-24`: the header date is
  the W2 work-order pin — uniform across W2 sibling headers (my own census: all 24 W2 `.abas`
  artifacts read `2026-09-24`); VERIFICATION.md dates the gate 2026-09-26 and the cardalog
  sibling's LIMITATIONS documents the pin explicitly. The two dates record different events
  (ask pin vs execution). No discrepancy.
- No overstated fidelity: the artifact claims reject-all and delivers reject-all; nothing is
  claimed verified that was not; no missing limitation detected (every inexpressible source
  check I inventoried appears in an arm comment and a LIMITATIONS bullet).

## 5. License/provenance (blocking) — PASS

Header block (artifact:1-12) carries all checklist-A1 fields: `unit-id:
CU-106-opshin-example-micropayments`, `corpus-row: CC-0106`, `source-repo: OpShin/opshin`,
`source-commit: 870817746fecf13ac7d0bdea99ff3f35702c38ae`, `source-path:
examples/smart_contracts/micropayments.py`, `source-sha256: 907fc4ea…` (verified == actual file
bytes), `license: MIT`, `purpose: spending`, `base-commit: 2c2700dcc…` (verified to exist),
`date: 2026-09-24` (W2 pin), `lane: w2-cu-0106-adabasic`, `reviewer: queued`. SOURCE.md carries
the same data plus the per-language artifact list.

- License hygiene: corpus license file at `repositories/OpShin/opshin/870817746fec/LICENSE.txt`
  reads the MIT text ("Permission is hereby granted, free of charge…", head -5 this session);
  SPDX id matches the catalogue row (units.jsonl `license: MIT`). No GPL/AGPL issue.
- `reviewer: queued` is correct — this artifact has not been through any earlier review round
  (this is W2 round 1; ABA-24(1): lanes write `queued`, controller fills after ACCEPT; the
  campaign census shows 57/58 `.abas` artifacts carry the bare token).
- Observation (non-blocking, no action): header lane token `w2-cu-0106-adabasic` (4-digit pad)
  vs coverage.jsonl `"lane": "w2-cu-106-adabasic"` (unpadded). My own census this session: the
  padded header form is uniform across the campaign — accepted pilot headers
  `pilot-cu-0017-adabasic` (CU-017 `.abas:11`) vs ledger `pilot-cu-017-adabasic`, accepted W1
  headers `w1-cu-0001-adabasic` vs ledger `w1-cu-001-adabasic`, and all 24 W2 `.abas` headers
  padded. Cosmetic, precedented on accepted artifacts, owned by integration normalization — not
  an artifact defect.

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

VERIFICATION.md adabasic entry records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`…/CU-106-opshin-example-micropayments.abas:38:1: [ABAS-E2101] TARGET requires a dotted target name`.

Reproduced by me this session, exactly the ask's prescribed command, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.abas:38:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT: 1
```

Byte-identical to VERIFICATION.md (same path, same 38:1, same diagnostic text, same exit 1).

Cross-check (same route against the locked fixture itself):

```
$ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT: 1
```

The route rejects the normative fixture with the identical diagnostic class — confirming the
artifact's rejection stems from the fixture-sanctioned `TARGET PlutusV3` spelling, exactly the
A6/rubric-§5 situation (style guide §Parse route: "this route rejects the locked fixture").

A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned (§2
inventory: fixture + LD-A3 + LD-A4 + style guide + accepted CU-017/CU-112 precedent); (b) the
parse failure is reproduced and logged. Note the parser halts at the first diagnostic (line
38), so forms after `TARGET` were not exercised by the route; their sanction is established by
the §2 authority audit, per the ask's "judge A3 by sanction, not by route acceptance" law.
**a6_confirmed = true.**

## 7. Checks run (every command, this session)

1. `shasum -a 256 <artifact>` → `39c9a7eec11e5e928fb1a3e0b1e67d841f72e8178cbc42dd64ce62d66cb6ca4c`
   — matches dispatch value and coverage.jsonl `artifact_sha256`. PASS.
2. `shasum -a 256 <corpus …/examples/smart_contracts/micropayments.py>` →
   `907fc4eaa2c6dddf2410822436b8d069106fa9253521dd06b191fe59a39983e3` — matches dispatch,
   header:6, SOURCE.md:9, units.jsonl. PASS.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches the style
   guide's pinned fixture sha. PASS.
4. `_build/install/default/bin/adabasic parse <artifact>` (from repo root) → exit 1,
   diagnostic `…:38:1: [ABAS-E2101] TARGET requires a dotted target name` — byte-identical to
   VERIFICATION.md. PASS (the ask's named check, run at the named scale).
5. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit 1, `…:2:1: [ABAS-E2101] TARGET requires a dotted target name` — fixture rejected
   identically. PASS (A6 cross-check).
6. `git cat-file -e 2c2700dcc…` OK; `git log -1` on base (2026-09-18) and HEAD
   (`908fdbacc…`, 2026-09-26). PASS.
7. Read in full: artifact (76 lines); corpus source `micropayments.py` (176 lines); unit
   companions SOURCE.md / LIMITATIONS.md / VERIFICATION.md; style authority
   `sections/adabasic.md`; the locked fixture; Phase 8 authority LD-A3/LD-A4 sections;
   REVIEW-RUBRIC.md.
8. Read/spot-checked for convention audits (all read-only): W2-selection.md:13,79 (CU-106 row);
   units.jsonl CU-106 row; coverage.jsonl CU-106 rows (all five languages) — adabasic lane
   `w2-cu-106-adabasic`, state `mechanical-gate-passed`, artifact_sha256 matches; precedent
   artifacts CU-017 `.abas` (read in full) and CU-112 `.abas:15,19` (USES/DIM convention);
   sibling unit headers `.cabol`/`.pascard` (date/lane uniformity); lane-token and date census
   across all campaign `.abas` headers (`' lane:` / `' date:` / `' reviewer:` greps);
   corpus `LICENSE.txt` head (MIT text); FC05 `port.abas:25` (REJECT idiom).

## 8. What I did NOT check

- No builds: `dune build`/`make` forbidden by the ask and not run; the parse binary was
  pre-existing (`_build/install/default/bin/adabasic`). If that binary were stale relative to
  the base commit, the reproduced diagnostic could in principle differ from a fresh base-commit
  build — I did not test that; the diagnostic matches VERIFICATION.md and the fixture
  cross-check, and the style guide records the same behavior at the base pin.
- Corpus code never executed (read + hashed only), per law.
- The sibling artifacts of this unit (`.cabol`/`.clog`/`.karda`/`.pascard`) were not reviewed —
  one artifact per ask (their headers/LIMITATIONS were read only for cross-lane convention
  audits, never credited).
- The route's behavior past the first diagnostic is untested (parser halts at line 38); later
  forms stand on the §2 authority audit, not on route acceptance.
- The drift gate `scripts/test/family/check_locked_fc01_sources.py` was not re-run (the style
  guide records its 2026-09-22 pass; I re-verified the fixture sha256 directly instead —
  check 3).
- The `PaymentChannelV1` schema module does not resolve at the base commit (no schema product
  exists — same posture as the fixture's own `VestingDatumV1` and accepted CU-017/CU-112); I
  did not verify any datum-library product because none is claimed to exist.
- Reviewer-model pinning is asserted by my dispatch identity (moonshot-kimi/k3); I cannot
  independently verify the host's routing from inside the review.

## 9. Findings summary

No blocking findings in any of the six classes. One non-blocking observation (§5): header lane
token `w2-cu-0106-adabasic` vs coverage.jsonl `w2-cu-106-adabasic` zero-padding difference —
precedented by accepted pilot/W1 artifacts and uniform across all 24 W2 headers, cosmetic,
owned by integration normalization.

Verdict: **ACCEPT** — record **accepted-pending-route** (a6_confirmed = true).
