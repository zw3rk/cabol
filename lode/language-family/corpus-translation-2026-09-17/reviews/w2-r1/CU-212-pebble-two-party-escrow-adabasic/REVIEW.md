# REVIEW — CU-212-pebble-two-party-escrow x adabasic (W2 round 1)

**Verdict: ACCEPT** (recordable as `accepted-pending-route`: a6_confirmed = true, route rejects locked forms — reproduced in §6).

- Reviewer identity: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max; review date 2026-09-22 (ask-specified identity date; session date 2026-09-26); review provider per the user's 2026-09-24 third substitution (CLAUDE.md); W2 review round 1 (campaign plan T-21).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present (`git cat-file -t` → `commit`; `git log -1` → `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f 2026-09-18T20:58:26+09:00 review(stage0): accept finite R4 exit correction`).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.abas`
  sha256 `5f2973c8e9fad5e42142ca00ea898521e7ee971932b0c1751fff264f56ccc9bf` — verified with `shasum -a 256`, equals the ask's value.
- Corpus source of record: `HarmonicLabs/pebble @ 9f1ee2edb7d8a9e12093146bf0757118ac957ae1`, `examples/two-party-escrow/src/index.pebble`, local snapshot
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/two-party-escrow/src/index.pebble`
  sha256 `01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff` — verified with `shasum -a 256`, equals the ask's value, the artifact header (`:6`), and SOURCE.md (`:9`). Read in full (96 lines).
- Bias control: the translator's self-report was not requested or reconstructed; SOURCE.md/LIMITATIONS.md were treated as claims under audit, credited nowhere as proof. Every testable claim was checked against artifact bytes, source bytes, the style authorities, the Phase 8 authority, the pinned repo's own files, or the work-order generator.

---

## 1. Fidelity (blocking) — PASS

The source is a single-purpose **spending** contract (`contract TwoPartyEscrow`, index.pebble:31) with one state `Escrow { deadline: int }` (:37-39), three state spend endpoints (`accept` :41-70, `refund` :73-82, `settle` :85-89), and a contract-level fallback (`spend recover() {}` :95). Purpose preserved: header `' purpose: spending` (`.abas:8`), `SPENDING CONTEXT Ctx` (`.abas:108`). No purpose swap (the source has no second purpose; nothing to record).

Every policy-bearing literal, branch, operator, and state transition is rendered or recorded; each line citation in the artifact and LIMITATIONS was checked against the source bytes:

| Source leg (index.pebble) | Where traceable |
|---|---|
| params `buyer`/`seller`/`price` (:33-35) | datum relocation, disclosed `.abas:67-79`, LIMITATIONS adabasic bullet 4 (ABA-24(3) default; trust-model change stated) |
| state datum carries only `deadline` (:37-39) | `.abas:19` header note; `Deadline` field of the stand-in schema (schema note `.abas:90-101`) |
| accept: seller signs `requiredSigners.includes(sellerPkh)` (:45) | expressible leg (ABA-15) subsumed by fail-closed REJECT `.abas:126`; obligation listed `.abas:114-115` |
| accept: Finite UPPER bound `txLatest <= deadline` (:49-50) | `.abas:115-117`, header `.abas:30-31`; recorded inexpressible (no upper-bound spelling, ABA-08/ABA-20) — LIMITATIONS bullet 2 |
| accept: exactly one escrow input by payment credential (:54-56) | `.abas:117-119`; LIMITATIONS bullet 3 (no input inspection) |
| accept: seller output `lovelaces() >= price` (:61-64) | `.abas:119-121`; LIMITATIONS bullet 3 (no value/output predicate) |
| accept: inline-datum TxOutRef tag == spent ref (:66-69) | `.abas:121-123`; LIMITATIONS bullet 3 (no output-datum decode) |
| refund: buyer signs (:76) | rendered `.abas:133` `REQUIRE EscrowState.Buyer IN Ctx.Signers` |
| refund: Finite LOWER bound, strict `txEarliest > deadline` (:80-81) | rendered `.abas:134` `REQUIRE Ctx.ValidityStart > EscrowState.Deadline` — the source's own strict `>` preserved (ABA-21: the source's operator decides); open-bound deviation recorded LIMITATIONS bullet 6 |
| settle: both sign (:87-88) | rendered `.abas:140-141` — exactly the source's policy, nothing else |
| recover: check-free unconditional accept (:92-95) | rendered `.abas:152` `ACCEPT`; DIM divergence recorded LIMITATIONS bullet 8 |
| "wide interval satisfies both branches" rationale (:28-29) | header `.abas:36` — cited accurately |
| exactly four spend endpoints (:41,:73,:85,:95) | CASE ELSE comment `.abas:154-157` — line numbers verified |

No policy-bearing literals exist in the source (parties/price are parameters; deadline is datum); none embedded — consistent with ABA-16/FAM-2. No silent simplification found.

**Posture (ABA-22):** rung (b) fail-closed on accept. Four of accept's five legs are wholly inexpressible on the locked surface (upper bound, input census, payment value, output datum — all confirmed unsanctioned per §2); the artifact's justification (`.abas:43-52`) is correct: accepting on the signer leg alone would let a datum-configured seller take the escrow after the deadline — an unverified state transition. `REJECT "accept cannot be verified"` (`.abas:126`) matches the ABA-22 DO exemplar CU-017 (accepted pilot round 2; verified at `CU-017-...-escrow-aiken.abas:48,57,63,65` — the same one-message-per-arm REJECT ladder, no dead REQUIREs).

**Net acceptance relation** (ABA-22): stated in the artifact header (`.abas:80-88`): "neither weaker nor stronger overall" — stronger on accept (fail-closed), recover's malformed-datum class (DIM rejects), and the four-field decode; weaker on refund's open-lower-bound class; configuration-dependent on the relocated parameters. Checked against the bytes: refund's `>` on the effective lower bound is exact for finite closed bounds (LD-A3: closed `t`→`t`) and accepts finite open bounds the source's `Finite` destructure rejects (LIMITATIONS bullet 6 — true per the Phase 8 authority's "+1 normalization / forbidden infinite lower bounds" text); malformed/missing datums reject at the DIM before any policy statement (LD-A3), so recover's source class is unreachable — as recorded.

## 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned by the locked fixture / Phase 8 authority / style guide (evidence tiers, `sections/adabasic.md`):

| Form (artifact line) | Sanction |
|---|---|
| apostrophe comment block and rationale comments (:1-101, :113-125, …) | LD-A3 (Phase 8: "Apostrophe and REM introduce comments"); ABA-02/ABA-18; fixture :9. No `*>`, no `{…}`, no `//`, no `%` — scanned |
| `CONTRACT FamilyPebbleTwoPartyEscrow` … `END CONTRACT` (:103, :161) | fixture :1,:15; ABA-01; name fits `Family<Unit><Phrase>` (ABA-17) |
| `TARGET PlutusV3` (:104) | fixture :2; LD-A3; ABA-03 (the dotted `Cardano.PlutusV3` is the retired pre-lock spelling the route still demands — see §6) |
| `USES TwoPartyEscrowDatumV1` (:105) | fixture :3 shape; LD-A3 one-module-per-line; disclosed campaign stand-in (`.abas:90-92`, LIMITATIONS lane uncertainties) — `grep -rn "TwoPartyEscrowDatumV1" src/` → no product, claim true; identical disclosed-stand-in pattern accepted in CU-211 (`USES VestingDatumV1`) and CU-017 (`USES EscrowDatumV1`) |
| `VALIDATOR TwoPartyEscrow` … `END VALIDATOR` (:107, :160) | fixture :5,:14; LD-A3 ("The name has no effect on its purpose or ABI"); ABA-04 |
| `SPENDING CONTEXT Ctx` (:108) | fixture :6; LD-A3; ABA-04 |
| `DIM EscrowState AS TwoPartyEscrowDatum = Ctx.Datum` (:109) | fixture :7; LD-A3 ("general typed-local form"); ABA-07 — exported type name used, not the module name (the CU-017 pilot-r1 F-1 pitfall avoided) |
| `SELECT CASE REDEEMER` / `CASE Accept|Refund|Settle|Recover` / `CASE ELSE` / `END SELECT` (:111-159) | LD-A4 supplemental example, verbatim shape ("SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT … / CASE ELSE / REJECT \"unsupported redeemer\" / END SELECT"); ABA-12 |
| `REQUIRE EscrowState.Buyer IN Ctx.Signers` (:133, :140) | fixture :10; LD-A3 (`IN` typed membership); ABA-15 |
| `REQUIRE Ctx.ValidityStart > EscrowState.Deadline` (:134) | fixture :11 shape; LD-A3 ValidityStart semantics ("finite effective lower bound", open `t`→`t+1` ms, infinite/malformed reject); ABA-14; strict operator per ABA-21 (source decides — index.pebble:81 is strict) |
| `REJECT "accept cannot be verified"` / `REJECT "unsupported redeemer"` (:126, :158) | ABA-06 quoted-message form; "unsupported redeemer" is the authority's own string (LD-A4) |
| `ACCEPT` (:135, :142, :152) | fixture :13; ABA-05 — every path terminates explicitly; no manufactured success |

No pre-lock forms (no `WITH`, no `MATCH`/`WHEN`, no `TRANSACTION_*` builtins, no dotted TARGET, no in-file `TYPE`, no `FOR EACH`, no `CONST`), no sibling-language leakage, no invented syntax, no pseudo-imports, no embedded UPLC (A3/A7). One surface throughout (ABA-19). No tabs (`grep -c $'\t'` → 0); only line >80 chars is `:6` (81) — the indivisible source-sha256 token, identical to the accepted CU-017/CU-211 headers; `_` continuation is unsanctioned (ABA-20), so no shorter legal spelling exists. Not a finding.

Route behavior was treated as evidence, not as the legality test (ask §2; rubric §5): the rejection in §6 stems from the sanctioned locked `TARGET PlutusV3` spelling, not from any unsanctioned construct.

## 3. Idiomaticity (quality) — PASS

- Structure mirrors the accepted CU-017/CU-211 exemplars byte-for-byte in shape: provenance header → substantive banner (source obligations per arm, deviations, net relation, schema note) → skeleton → DIM → SELECT CASE ladder with per-arm comments → CASE ELSE → closers. CASE at 8 spaces, statements at 12, `END SELECT` at 4 — same indentation register as CU-017.
- Naming follows ABA-17: PascalCase contract/local/fields (`FamilyPebbleTwoPartyEscrow`, `EscrowState`, `Buyer`/`Seller`/`Price`/`Deadline`); endpoint names PascalCased from the source's lowercase constructors (`accept`→`Accept` etc.), disclosed in LIMITATIONS bullet 9 and the header schema note — the CU-211 accepted precedent did the same for `claim`→`Claim`.
- One `REQUIRE` per policy condition in policy order with rationale comments (ABA-10); plain `REQUIRE` + separate `REJECT "…"` (ABA-06); apostrophe comments, one statement per line, four-space indent (ABA-18).
- Type mapping in the schema note (PubKeyHash→PaymentKeyHash, POSIX-ms int→PosixTime, lovelace int→Int) matches the accepted CU-211 mapping.
- FC00-FC07 cross-check: the FC examples are pre-lock and authoritative for naming/layout/idiom only (style-guide tier 3); nothing in the artifact borrows a pre-lock FC form. No rewrite suggestions; nothing non-idiomatic found.

## 4. Honesty (blocking) — PASS

Every testable SOURCE.md/LIMITATIONS claim audited; none credited as proof:

- SOURCE.md: row id CC-0212 ✓ (catalogue `contract_catalogue.jsonl:212` — "Pebble two-party escrow", Escrow, Spending); repo/commit/path/sha256 ✓ (bytes-verified, §0); license Apache-2.0 ✓ (pinned repo `LICENSE` reads "Apache License Version 2.0"; W2-selection.md:89 agrees); base commit ✓ (git-verified); all five per-language artifact paths exist (unit dir listing ✓).
- "Provenance verified by lane: yes" — lane process unobservable; the underlying facts independently verified here.
- LIMITATIONS adabasic bullets 1-9: each checked — accept fail-closed with the four inexpressible legs ✓ (artifact bytes + ABA-20 table); datum relocation trust-model change ✓; DIM rejects source-shaped one-field datums ✓ (schema note declares four fields); "Price is decoded but read by no leg" ✓ (only `Buyer`, `Seller`, `Deadline` appear in any `REQUIRE` — verified by reading all three REQUIRE lines); refund open-bound deviation ✓ (LD-A3 semantics); recover unreachable-intent claim ✓ (DIM rejects first); PascalCase disclosure ✓.
- LIMITATIONS bullet 10 / lane uncertainties: "parse route not run (ask forbids parsers/builds) … controller verifies per A5/A6" — true when the lane wrote it; the controller's 2026-09-26 wave gate subsequently ran the route and VERIFICATION.md carries the record (reproduced in §6). Superseded phrasing, not a false claim. Observation O-4.
- The lane uncertainty "Endpoint-to-CASE mapping assumes Pebble dispatches spend endpoints by redeemer constructor …; only index.pebble was read, not the repo's dispatcher" — honestly disclosed and testable; see Observation O-1. The disclosure itself is accurate: the assumption is named as an assumption, not asserted as fact.
- No fake verification data: VERIFICATION.md's diagnostic is byte-identical to my own reproduction (§6).
- No overstated fidelity: the header's "neither weaker nor stronger overall" with itemized directions is accurate at the bytes (§1).

## 5. License/provenance (blocking) — PASS

Header block (`.abas:1-12`) carries all twelve A1 fields: unit-id, corpus-row (CC-0212 ✓), source-repo, source-commit (full 40-hex pin ✓), source-path, source-sha256 (bytes-verified ✓), license (Apache-2.0 ✓), purpose (spending ✓ — source's actual purpose, never swapped), base-commit ✓ (git-verified), date (2026-09-24 — work-order-mandated: `.zcode/workflow-drafts/w2-authoring.dwf.ts:10` `const DATE = "2026-09-24"`), lane (`w2-cu-0212-adabasic` — unit-based per ABA-24(2)), reviewer: `queued` — correct: no earlier review round exists for this artifact (`reviews/w2-r1/` has no CU-212-adabasic dossier other than this one; the only repo mentions of CU-212 in reviews are cross-references inside three sibling-language dossiers of other units), and ABA-24(1) mandates lanes write `queued`.

License hygiene (A8): Apache-2.0 — no GPL/AGPL decision needed.

Observation O-2: SOURCE.md `:12` "Translation date: 2026-09-26" vs artifact header `date: 2026-09-24` — the header value is work-order-mandated (generator DATE constant); 2026-09-26 is the controller's wave-gate assembly date (VERIFICATION.md `:3` "date: 2026-09-26 (W2 authoring gate)"; authoring commit 908fdbacc landed 2026-09-26). The identical skew exists in the accepted W1 CU-211 artifact (header 2026-09-22 vs SOURCE.md 2026-09-23). Precedented, controller-side, immaterial.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md (`:11-14`) records: command `dune exec adabasic -- parse <artifact>` (executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic `…abas:104:1: [ABAS-E2101] TARGET requires a dotted target name`.

Reproduced by me this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.abas:104:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical diagnostic, identical exit. Artifact line 104 is `TARGET PlutusV3` — the locked spelling (fixture :2); the route demands the retired dotted pre-lock form (ABA-03 DON'T), exactly the surface-baseline caveat. Same rejection shape as the accepted W1 CU-211 artifact (its VERIFICATION.md records the identical diagnostic at its own TARGET line).

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned (§2 table — fixture, Phase 8 LD-A3/LD-A4, style-guide rule ids); the rejection stems solely from the sanctioned `TARGET PlutusV3` spelling, not from any unsanctioned construct. (b) The parse failure is reproduced by me and logged in VERIFICATION.md. The artifact qualifies for `accepted-pending-route`, re-verifiable at the wave integration gate.

---

## Checks run (all executed during this review session)

1. `shasum -a 256` on the artifact → `5f2973c8…c9bf` = the ask's value. PASS.
2. `shasum -a 256` on the local corpus source → `01a193df…9dff` = the ask's / header's / SOURCE.md's value. PASS.
3. `shasum -a 256` on `test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…49d9` = the style guide's digest; fixture read in full. PASS.
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic byte-identical to VERIFICATION.md (full output in §6). PASS (as A5/A6 evidence). No build run — the pre-existing binary was used as-is; no missing/stale executable occurred.
5. `python3 scripts/test/family/check_locked_fc01_sources.py` → "locked FC01 sources match the Phase 8 authority", exit 0. PASS.
6. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1` → base commit exists (2026-09-18). PASS.
7. Full reads: artifact (161 lines), index.pebble (96 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, `sections/adabasic.md` incl. v1.1 (ABA-01..ABA-24), REVIEW-RUBRIC.md, locked fixture, offchain driver `escrow.ts` (175 lines, pinned repo, read-only), CU-017 `.abas` (header + full validator), CU-211 `.abas` header + LIMITATIONS/VERIFICATION/SOURCE sections, W1-r1 CU-211×adabasic accepted dossier (calibration), W2-selection.md.
8. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, text-extracted): LD-A3 body (TARGET/USES/VALIDATOR/SPENDING CONTEXT/DIM table, DIM rejection law, `Ctx.Signers`/`IN`, ValidityStart "finite effective lower bound" semantics, "+1 normalization", "forbidden infinite lower bounds"), LD-A4 supplemental (`SELECT CASE REDEEMER` example with the authority's own `"unsupported redeemer"` string; "The compiler never manufactures a branch"), FAM-1/FAM-2 summaries. PASS.
9. `grep -rn "TwoPartyEscrowDatumV1" src/` → no matches: the disclosed stand-in-module claim is true (no schema product resolves at this base). PASS.
10. Tab scan (`grep -c $'\t'` → 0) and >80-char scan (`awk 'length>80'` → only `:6`, 81 chars, indivisible sha256 token). PASS.
11. Work-order generator `.zcode/workflow-drafts/w2-authoring.dwf.ts:10,25,126` — DATE constant `2026-09-24`, verbatim lowercase header-key mandate, `reviewer: queued` mandate. PASS (explains header date/keys/reviewer).
12. Corpus catalogue `contract_catalogue.jsonl:212` (CC-0212: Escrow, Spending) and pinned repo `LICENSE` (Apache-2.0). PASS.
13. Every source line citation in the artifact header and per-arm comments (index.pebble :17-19 context, :28-29, :33-35, :37-39, :41-70, :45, :49-50, :54-56, :61-64, :66-69, :73-82, :76, :80-81, :85-89, :87-88, :92-95, :41/:73/:85/:95) checked against the source bytes. All accurate in substance.
14. `e2e.ts` grep for recover/redeemer usage → none (driver comment block `escrow.ts:12-17` is the ABI evidence). Recorded under O-1.
15. Prior-review check: no CU-212-adabasic dossier under `reviews/` before this one (round 1); reviewer field `queued` correct.

## Not checked / out of scope

- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, wave `STATUS.md`): not present anywhere under `lode/` at this ref (`find lode -name` for each → no hits); controller-owned and never touched. Cross-checks against them could not be run; header/artifact facts were verified against bytes, git, and the work-order generator instead.
- Sibling-language artifacts of CU-212 (.cabol/.clog/.karda/.pascard): other reviewers' scope; consulted only where the unit's shared LIMITATIONS.md cross-references bore on adabasic claims (pascard's driver-based ABI reading, O-1).
- The lane's internal process claims ("Provenance verified by lane: yes") — unobservable; underlying facts independently verified instead.
- The translator's self-report — not in the repo; not requested or reconstructed (bias control, rubric §3).
- Pebble compiler internals beyond the pinned repo's own files — corpus code was never executed anywhere in this review.
- No `dune build`/`make` run (forbidden by the ask); ledgers, `src/`, `test/`, `examples/` never written.

## Findings

- Blocking findings: **none** in all six classes.
- Observations (non-blocking; no artifact edit, no revise round):
  - **O-1 (fidelity-adjacent, disclosed):** the artifact renders `recover` as a fourth `SELECT CASE` constructor (`.abas:143-152`). The pinned repo's own offchain driver — which the lane disclosed not reading (LIMITATIONS lane uncertainties) — numbers the state endpoints `accept`/`refund`/`settle` as `Constr(0/1/2, [])` and describes `recover` as a `Constr(0, [])` fallback "reached only when the datum does not parse as a state" (`escrow.ts:12-17`, same pinned commit `9f1ee2edb7d8`). Under that ABI the artifact's `CASE Recover` is unreachable by any source-constructed transaction, and the CASE ELSE comment's phrase "unreachable for the source's own redeemer type" (`.abas:157`) reads loosely (on the driver ABI it is the Recover label, not ELSE, that falls outside Constr 0-2). Behavioral audit of every source-reachable and schema-aligned class shows no misrecorded direction: malformed/missing-datum spends — the source's only recover class — reject at the DIM (recorded, stronger, LIMITATIONS bullet 8 and header `.abas:82-84`); accept/refund/settle relations are exact or recorded; the artifact's unconditional Recover ACCEPT on its own well-formed four-field datums in fact mirrors the source's behavior on such deposits (a four-field datum fails the source's one-field state decode → source recover accepts unconditionally). The header's net acceptance relation ("neither weaker nor stronger overall") stands. The sibling pascard artifact modeled recover with no fourth constructor per the same driver — a per-language modeling divergence for the controller's unit reconciliation, not a defect in this artifact's own records (the assumption is disclosed, and the disclosure is accurate).
  - **O-2 (provenance, precedented):** SOURCE.md "Translation date: 2026-09-26" vs header `date: 2026-09-24` — header value is work-order-mandated (generator DATE constant); 2026-09-26 is the controller assembly date. Identical skew in accepted W1 CU-211. Controller-side; no artifact change.
  - **O-3 (style-letter, substance compliant):** ABA-22 asks every LIMITATIONS language section to state the net acceptance relation; the adabasic section carries per-class directions (stronger on accept/recover/decode, weaker on refund open-bound) while the overall sentence "neither weaker nor stronger overall" lives in the artifact header (`.abas:80-88`). The joint record is complete and truthful — the W1 CU-211 accepted dossier read header+LIMITATIONS jointly for the same requirement. No false or missing direction anywhere.
  - **O-4 (stale-then-fulfilled):** LIMITATIONS adabasic bullet 10 "parse route not run … controller verifies per A5/A6" was true when written; VERIFICATION.md is the controller's fulfilled record, reproduced byte-identical here. Superseded, not contradicted.

## Disposition

ACCEPT → the controller may record CU-212×adabasic as **accepted-pending-route** (a6_confirmed = true; route rejection reproduced and logged per A5/A6), fill the header `reviewer` field per A11/A12, and carry O-1..O-4 into the W2 integration-gate reconciliation.
