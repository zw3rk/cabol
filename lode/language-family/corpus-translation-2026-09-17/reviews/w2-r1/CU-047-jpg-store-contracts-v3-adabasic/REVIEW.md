# VERDICT: ACCEPT — CU-047-jpg-store-contracts-v3 × adabasic (W2 round 1)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-22 per the dispatch's reviewer-identity block; session executed 2026-09-26 host time
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified to
  exist this session (`git cat-file -e` OK; `git log -1` shows commit date 2026-09-18)
- repo HEAD at review time: `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2
  authoring (T-19/T-12) — 120 artifacts across 24 units, …", 2026-09-26), branch
  `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.abas`
  sha256 `2d55c4a45f8f726eef11fab3d495017b37f984a406b713f4f3d5d81c13eed56d` — verified by my own
  `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row
  (`artifact_sha256`, sha-pinned to the bytes I reviewed)
- recommended recording: **accepted-pending-route** (a6_confirmed = **true** — every locked-surface
  form the artifact uses is fixture/Phase-8/style-guide sanctioned (§2), and the parse failure is
  reproduced by me and logged in VERIFICATION.md byte-identically (§6))
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w2-r1/CU-047-jpg-store-contracts-v3-adabasic/`, created with `mkdir -p`).
  No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`), `src/`, `test/`, `Makefile`, `examples/`
  file, or locked-surface-migration file was created, modified, or staged; the artifact was not
  modified; no corpus code executed (corpus files read and hashed only); git used read-only
  (`log`, `cat-file`); no builds run (the pre-existing `_build/install/default/bin/adabasic`
  binary — symlink to `src/adabasic/adabasic_main.exe`, dated Sep 13 — was invoked for the
  prescribed parse gate only). Campaign ledgers were **read** only, to audit header↔ledger
  consistency per ABA-24(2) and the W1/W2 precedent.

## 0. Verdict in one paragraph

The artifact is a correct, honest, fully sanctioned locked-surface translation of the JPG Store
contracts-v3 ask/listing validator's spending policy: the typed datum decode is carried by the
fixture-shaped `DIM` (ABA-07), the two-arm redeemer dispatch with total `CASE ELSE` is the LD-A4
sanctioned supplemental form, the wholly inexpressible Buy arm fails closed (ABA-22 rung b) with
every owed source check enumerated in the header banner and again in LIMITATIONS.md with
line-accurate citations I re-verified against `validators/ask.ak`, `lib/jpg/utils.ak` and
`lib/jpg/constants.ak`, and the one expressible leg — WithdrawOrUpdate's owner-signature check —
is translated exactly with the fixture's own `REQUIRE … IN Ctx.Signers` form. The net acceptance
relation (identical on WithdrawOrUpdate, strictly stronger on Buy, CASE ELSE unreachable in the
source) is stated in both the banner and LIMITATIONS per ABA-22. Every testable claim in
SOURCE.md, LIMITATIONS.md and VERIFICATION.md re-derived true this session, including the parse
diagnostic (reproduced byte-identically) and both sha256 pins. The rejection is the expected
pre-lock-route rejection of the fixture's own `TARGET PlutusV3` spelling — the route rejects the
locked fixture itself with the same diagnostic class (reproduced, §6) — so A6 holds and the
artifact should be recorded accepted-pending-route.

## 1. Fidelity (blocking) — PASS

Source of record read IN FULL this session:
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/jpg-store/contracts-v3/de7365cb3f06/validators/ask.ak`
(97 lines), sha256 `e92f64c7ba6c062dde0a1bb54f01dfb3b23a766179e9ee5170f503c0155b1bc3` — matches
the dispatch, the artifact header (`:6`), SOURCE.md (`:9`) and units.jsonl (`source_sha256`).

Policy inventory and its disposition:

| Source element | Where | Disposition in artifact |
|---|---|---|
| Datum `payouts: List<Payout>`, `owner: VerificationKeyHash` | ask.ak:13-20; types.ak:7-13 | `DIM Listing AS AskDatum = Ctx.Datum` (artifact:59); payouts list not declarable in-file — recorded gap LIMITATIONS:18; only Owner is read |
| Redeemer `Buy { payout_outputs_offset: Int }` / `WithdrawOrUpdate` | ask.ak:24-30 | `SELECT CASE REDEEMER` arms `CASE Buy` / `CASE WithdrawOrUpdate` (artifact:62,67), source order; the Int payload unreadable — recorded gap LIMITATIONS:16 |
| `expect Spend(out_ref) = purpose` | ask.ak:43 | `SPENDING CONTEXT Ctx` (artifact:52) — LD-A3 purpose constraint; recorded LIMITATIONS:19; purpose preserved (spending), never swapped |
| `datum_tag = blake2b_256(serialise_data(out_ref)) |> InlineDatum` double-satisfaction guard | ask.ak:46-50 | inexpressible — recorded LIMITATIONS:10; banner artifact:22-25 |
| `find_payout_outputs` offset drop + skip-10 budget heuristic | ask.ak:55; utils.ak:23-44 (skip_10_items utils.ak:56-68) | inexpressible (no iteration) — recorded LIMITATIONS:11 |
| Per-payout checks in datum order: address equality, first output carries the inline datum tag, rest `NoDatum`, ada-only single-asset value, `quantity >= amount_lovelace && amount_lovelace > 0` | utils.ak:198-240 (`check_payouts`), utils.ak:242-280 (`check_payouts_aux`) — read and verified line-exact | inexpressible — recorded LIMITATIONS:12; banner artifact:26-29 |
| `can_have_discount` = any of two hardcoded authorizer key hashes in extra_signatories; discount branch skips the fee check | ask.ak:59-66; constants.ak:17-22 (`15df89fe…`, `53391eba…` verified byte-exact) | inexpressible (no key-hash literals, no boolean OR) — recorded LIMITATIONS:14 |
| Non-discount branch: first payout output at hardcoded marketplace script address, datum-tag equality, ada-only, `quantity >= marketplace_fee` | ask.ak:70-84; utils.ak:81-108 (`check_marketplace_payout`); constants.ak:4-15 (`marketplace_sh` `84cc25ea…`, `marketplace_stake_sh` `2c967f4b…` verified byte-exact) | inexpressible — recorded LIMITATIONS:13; banner artifact:30-33 |
| Fee approximation `payouts_sum * 50 / 49 / 50` | ask.ak:76 (read, verified) | inexpressible (no arithmetic spelling) — recorded LIMITATIONS:15 |
| `WithdrawOrUpdate -> list.has(extra_signatories, datum.owner)` | ask.ak:91-93 | `REQUIRE Listing.Owner IN Ctx.Signers` + `ACCEPT` (artifact:72-73) — the fixture's own sanctioned membership form (fixture:10); semantically the same check |
| Two-variant match is total; no else arm | ask.ak:41-94 | defensive `CASE ELSE REJECT "unsupported redeemer"` (artifact:74-77) — unreachable in source; recorded LIMITATIONS:17 and banner artifact:44-45 |

Every policy-bearing element of the source is either translated with a sanctioned form or recorded
in LIMITATIONS.md with a correct citation. No silent simplification found. The Buy arm fails
closed (`REJECT "buy cannot be verified"`, artifact:66) — ABA-22 rung b, the correct posture:
an unverified buy could pay no seller, so accepting would authorize unverified state transitions.
Net acceptance relation stated twice (banner artifact:41-45; LIMITATIONS:9): identical on
WithdrawOrUpdate, strictly stronger on Buy — the ABA-22-required sentence is present.

Non-policy source correctly not translated: the twelve `test` blocks in utils.ak are off-chain
scaffolding (host-language tests, no on-chain policy) — consistent with the pascard lane's
recording of the same decision (LIMITATIONS:81); `marketplace_pct = 20` / `min_payout = 1000000`
(constants.ak:24-26) are unused by ask.ak (verified: ask.ak references only
`constants.authorizers()`, ask.ak:60) — correctly no policy invented for them.

## 2. Surface legality (blocking) — PASS

Full form inventory of the artifact (read in full; 81 lines) against sanction:

| Form | Artifact line | Sanction |
|---|---|---|
| `'` apostrophe comments (metadata + prose) | 1-45, 53-58, 63-65, 68-71, 75-76 | LD-A3 ("AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected" — PHASE8-DESIGN-ACTIONS.html LD-A3 section, read this session); fixture:9 |
| `CONTRACT FamilyJpgStoreAsk` … `END CONTRACT` | 47, 80 | fixture:1,15; ABA-01 |
| `TARGET PlutusV3` | 48 | fixture:2; LD-A3 normative spelling |
| `USES AskDatumV1` (one module, one line) | 49 | fixture:3; LD-A3 one-module-per-line; schema-stub posture per accepted siblings (below) |
| `VALIDATOR Ask` / `SPENDING CONTEXT Ctx` | 51-52 | fixture:5-6; LD-A3 |
| `DIM Listing AS AskDatum = Ctx.Datum` | 59 | fixture:7; LD-A3 ("DIM … AS … = … is the general typed-local form") |
| `SELECT CASE REDEEMER` / `CASE Buy` / `CASE WithdrawOrUpdate` / `CASE ELSE` / `END SELECT` | 61-78 | LD-A4 supplemental example (verbatim shape: `CASE Claim … CASE Refund … CASE ELSE … REJECT "unsupported redeemer" END SELECT` — PHASE8 LD-A4 section, read this session); campaign precedent in accepted CU-005/CU-006/CU-007/CU-008/CU-011/CU-017 `.abas` (grep, this session) |
| `REJECT "buy cannot be verified"`, `REJECT "unsupported redeemer"` | 66, 77 | LD-A4 `REJECT "refund is unavailable"`; ABA-06 |
| `REQUIRE Listing.Owner IN Ctx.Signers` | 72 | fixture:10 shape; LD-A3 typed `IN` membership |
| `ACCEPT` | 73 | fixture:13; ABA-05 |

No pre-lock forms anywhere: no `WITH`/`MATCH`/`WHEN`, no `TRANSACTION_*` builtins, no
`FOR EACH`/`SUM`/`WHILE`, no `CONST` identity literals, no `AND`/`OR`, no arithmetic operators,
no `*>` comments, no in-file `TYPE` declarations — ABA-19 single-surface discipline holds.
No cross-language leakage.

The one form the pre-lock route rejects — `TARGET PlutusV3` (artifact:48) — is the locked
fixture's own normative spelling (fixture:2; LD-A3 "The locked AdaBasic fixture is the normative
spelling"); the route rejects the fixture itself with the same diagnostic class (§6). Per the
ask and rubric §5, A3 is judged by sanction, not by route acceptance.

`USES AskDatumV1` stub posture: no schema module resolves at the base commit — but neither does
the fixture's own `VestingDatumV1` (grep this session: `VestingDatumV1` occurs only in the locked
fixtures themselves across `src/` and `test/`; no resolver product exists). The stub is the
accepted campaign pattern (`USES AuctionDatumV1` in accepted CU-005 `.abas:3`; `USES
EscrowDatumV1` in accepted CU-017 `.abas:29`), and the gap is recorded (LIMITATIONS:18,21).
The artifact imports nothing fabricated and declares no schema in-file (in-file type declarations
are an ABA-20 gap, correctly not attempted).

## 3. Idiomaticity (quality) — PASS

- ABA-17 naming: `FamilyJpgStoreAsk` (Family<Unit><Phrase> PascalCase), `VALIDATOR Ask`
  (PascalCase role), `Ctx`, `Listing`, field `Owner` PascalCase, keywords UPPERCASE — fixture
  shapes throughout.
- ABA-18 layout: four-space indent per level, one statement per line, apostrophe comments, no
  tabs (read in full).
- ABA-10 rationale comments on every arm, including why Buy rejects (artifact:63-65) and why
  CASE ELSE exists (artifact:75-76).
- ABA-06 message-carrying `REJECT`s; plain `REQUIRE`.
- Header layout (12 metadata keys, blank, prose policy banner, blank, CONTRACT) matches the
  accepted CU-017 `.abas:1-29` layout byte-pattern exactly (read this session).
- CASE arms kept in source order (Buy first), mirroring the Aiken match — disclosed in
  LIMITATIONS:21.
- LD-A4 explicit totality: `CASE ELSE` kept even though unreachable — the authority's own
  guidance ("keep it explicit when totality requires it"); here kept defensively and disclosed.

No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every claim I could test, tested:

- SOURCE.md row metadata (CC-0047, jpg-store/contracts-v3 @ de7365cb…, validators/ask.ak,
  sha256 e92f64c7…, Apache-2.0, Marketplace/NFT, W2) — matches units.jsonl row (read this
  session) and W2-selection.md:75; source sha256 re-derived by me (§7 check 2).
- SOURCE.md "Translation date: 2026-09-26" vs header `' date: 2026-09-24`: the header date is
  the W2 work-order pin — uniform across W2 sibling headers (CU-018/CU-094/CU-149/CU-212 all
  read `2026-09-24`, checked this session); VERIFICATION.md dates the gate 2026-09-26. The two
  dates record different events (ask pin vs execution); the cabol sibling's LIMITATIONS:33
  documents the pin explicitly ("date token uses the ask's 2026-09-24"). No discrepancy.
- LIMITATIONS adabasic section — every entry verified against source text this session:
  constants.ak:17-22 authorizer hashes byte-exact; constants.ak:4-15 marketplace script hashes
  byte-exact; utils.ak:23-44 offset-drop with skip-10 heuristic line-exact; utils.ak:81-108
  marketplace-payout checks line-exact; utils.ak:198-280 per-payout checks line-exact (including
  `expect datum == datum_tag` first-output tag, `expect datum == NoDatum` on the rest,
  `quantity >= amount_lovelace && amount_lovelace > 0`); ask.ak:76 fee formula exact.
- "Source's two-variant match is total" (banner artifact:44-45, LIMITATIONS:17) — verified:
  ask.ak:41-94 matches `Buy`/`WithdrawOrUpdate` with no fallback arm.
- "purpose preserved: spending, never swapped" (LIMITATIONS:19) — verified: the source is an
  old-style single-handler Aiken `validator { fn spend … }` (ask.ak:32-35), i.e. a
  spending-purpose validator only; the artifact declares `' purpose: spending` and
  `SPENDING CONTEXT`.
- VERIFICATION.md adabasic entry (exit 1, parse-rejected-route-prelock, diagnostic at 48:1) —
  reproduced byte-identically by me (§6). No fake verification data.
- Lane uncertainty disclosures (LIMITATIONS:21) are honest and accurate: parse route not run by
  the lane (consistent with the controller-run gate recorded in VERIFICATION.md); schema-stub
  limitation stated; naming precedent cited (CU-007/CU-017/CU-041 — all real accepted units,
  verified to exist).
- No overstated fidelity: the artifact claims strictly-stronger-than-source on Buy and identical
  on WithdrawOrUpdate — both accurate; nothing is claimed verified that was not.

## 5. License/provenance (blocking) — PASS

Header block (artifact:1-12) carries all checklist-A1 fields: `unit-id`, `corpus-row: CC-0047`,
`source-repo: jpg-store/contracts-v3`, `source-commit: de7365cb3f06421002cb692b1f86631c9e6c1a9e`,
`source-path: validators/ask.ak`, `source-sha256: e92f64c7…` (verified == actual file bytes),
`license: Apache-2.0`, `purpose: spending`, `base-commit: 2c2700dcc…` (verified to exist),
`date: 2026-09-24` (W2 pin), `lane: w2-cu-0047-adabasic`, `reviewer: queued`.

- License hygiene: corpus LICENSE file at
  `repositories/jpg-store/contracts-v3/de7365cb3f06/LICENSE` reads "Apache License / Version 2.0"
  (head -3, this session); SPDX id matches the catalogue row. No GPL/AGPL issue.
- `reviewer: queued` is correct — this artifact has not been through any earlier review round
  (this is W2 round 1; ABA-24(1): lanes write `queued`, controller fills after ACCEPT).
- Observation (non-blocking, no action): header lane token `w2-cu-0047-adabasic` (4-digit pad)
  vs coverage.jsonl `"lane": "w2-cu-047-adabasic"` (3-digit). The same padding difference exists
  on accepted artifacts (CU-041 header `pilot-cu-0041-adabasic` vs ledger `pilot-cu-041-adabasic`;
  W1 headers `w1-cu-0001-adabasic` vs ledger `w1-cu-001-adabasic` — all read this session), and
  all W2 sibling headers use the 4-digit form uniformly. Cosmetic, precedented, owned by
  integration normalization — not an artifact defect.

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

VERIFICATION.md adabasic entry records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`…/CU-047-jpg-store-contracts-v3.abas:48:1: [ABAS-E2101] TARGET requires a dotted target name`.

Reproduced by me this session, exactly the ask's prescribed command, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.abas:48:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to VERIFICATION.md (same path, same 48:1, same diagnostic text, same exit 1).

Cross-check (same route against the locked fixture itself):

```
$ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

The route rejects the normative fixture with the identical diagnostic class — confirming the
artifact's rejection stems from the fixture-sanctioned `TARGET PlutusV3` spelling, exactly the
A6/§2.2 situation (style guide §Parse route: "this route rejects the locked fixture").

A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned (§2
inventory: fixture + LD-A3 + LD-A4 + style guide); (b) the parse failure is reproduced and logged.
Note the parser halts at the first diagnostic (line 48), so forms after `TARGET` were not
exercised by the route; their sanction is established by the §2 authority audit, per the ask's
"judge A3 by sanction, not by route acceptance" law. **a6_confirmed = true.**

## 7. Checks run (every command, this session)

1. `shasum -a 256 <artifact>` → `2d55c4a45f8f726eef11fab3d495017b37f984a406b713f4f3d5d81c13eed56d`
   — matches dispatch value and coverage.jsonl `artifact_sha256`. PASS.
2. `shasum -a 256 <corpus …/validators/ask.ak>` →
   `e92f64c7ba6c062dde0a1bb54f01dfb3b23a766179e9ee5170f503c0155b1bc3` — matches dispatch,
   header:6, SOURCE.md:9, units.jsonl. PASS.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches the style
   guide's pinned fixture sha. PASS.
4. `_build/install/default/bin/adabasic parse <artifact>` (from repo root) → exit 1,
   diagnostic `…:48:1: [ABAS-E2101] TARGET requires a dotted target name` — byte-identical to
   VERIFICATION.md. PASS (the ask's named check, run at the named scale).
5. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit 1, `…:2:1: [ABAS-E2101] TARGET requires a dotted target name` — fixture rejected
   identically. PASS (A6 cross-check).
6. `git cat-file -e 2c2700dcc…` OK; `git log -1` on base (2026-09-18) and HEAD
   (`908fdbacc…`, 2026-09-26). PASS.
7. Read in full: artifact (81 lines); corpus `validators/ask.ak` (97 lines); `lib/jpg/constants.ak`
   (26 lines); `lib/jpg/types.ak` (13 lines); `lib/jpg/utils.ak` lines 1-120 and 190-300 plus
   `grep -n` locating `find_payout_outputs` :23, `check_marketplace_payout` :81,
   `check_payouts` :198, `check_payouts_aux` :242; unit companions SOURCE.md / LIMITATIONS.md /
   VERIFICATION.md; style authority `sections/adabasic.md`; the locked fixture; Phase 8 authority
   LD-A3/LD-A4 sections (html stripped).
8. Read/spot-checked for convention audits (all read-only): W2-selection.md:75 (CU-047 row);
   coverage.jsonl CU-047 rows (all five languages) and lane-token census; units.jsonl CU-047 row;
   sibling headers CU-005/CU-017/CU-041 (accepted precedent) and W2 CU-018/CU-094/CU-149/CU-212
   plus W1 CU-001/CU-021/CU-144 (lane-token and date conventions); corpus LICENSE head;
   `grep -l "SELECT CASE REDEEMER"` across campaign `.abas` (precedent list);
   `grep -rn VestingDatumV1/AskDatumV1` across `src/`,`test/`,`examples/` (schema-stub posture).

## 8. What I did NOT check

- No builds: `dune build`/`make` forbidden by the ask and not run; the parse binary was
  pre-existing (`_build/install/default/bin/adabasic` → `src/adabasic/adabasic_main.exe`,
  symlink dated Sep 13). If that binary were stale relative to the base commit, the reproduced
  diagnostic could in principle differ from a fresh base-commit build — I did not test that;
  the diagnostic matches VERIFICATION.md and the fixture cross-check, and the style guide records
  the same behavior at the base pin.
- Corpus code never executed (read + hashed only), per law.
- The sibling artifacts of this unit (`.cabol`/`.clog`/`.karda`/`.pascard`) were not reviewed —
  one artifact per ask.
- The route's behavior past the first diagnostic is untested (parser halts at line 48); later
  forms stand on the §2 authority audit, not on route acceptance.
- The drift gate `scripts/test/family/check_locked_fc01_sources.py` was not re-run (the style
  guide records its 2026-09-22 pass; I re-verified the fixture sha256 directly instead — check 3).
- The corpus repo's `e2e/` off-chain harness and utils.ak test blocks were not reviewed (not
  policy-bearing; correctly untranslated).
- Reviewer-model pinning is asserted by my dispatch identity (moonshot-kimi/k3); I cannot
  independently verify the host's routing from inside the review.

## 9. Findings summary

No blocking findings in any of the six classes. One non-blocking observation (§5): header lane
token `w2-cu-0047-adabasic` vs ledger `w2-cu-047-adabasic` zero-padding difference — precedented
by accepted artifacts (CU-041, all W1), cosmetic, owned by integration normalization.

Verdict: **ACCEPT** — record **accepted-pending-route** (a6_confirmed = true).
