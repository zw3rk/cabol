# Senior review (W2 round 1) — CU-047-jpg-store-contracts-v3 × cardalog

**VERDICT: REVISE** — one blocking correction (F-1): the mandatory CLG-17 net-acceptance
sentence carries an **inverted direction word** — "strictly weaker" where the campaign's
pinned vocabulary and this unit's own siblings require "strictly **stronger**" (the
artifact accepts a strict subset of the source: WithdrawOrUpdate leg exact, Buy leg empty,
"no transaction is accepted here that the source would reject" — the artifact's own,
correct, gloss). Two minor corrections ride along (F-2 comment arity typo, F-3 missing
CLG-12 directive-forms note in LIMITATIONS.md). Everything else passes on my own
re-derivation: fidelity trace complete and honestly recorded, every surface form
authority-sanctioned, provenance verified byte-for-byte, parse evidence reproduced
byte-for-byte. **a6_confirmed: true** (both limbs, §6) — the correct coverage state once
F-1..F-3 land is **accepted-pending-route** (A6), not plain `accepted`; the pre-lock route
rejects the locked-surface forms exactly as it rejects the locked fixture itself.

Not REJECT: F-1 is a wrong label on a mandatory record, not fabricated or dishonest
evidence — the same sentence's operative gloss is exactly correct, the inversion
understates (not overstates) the artifact's safety, and pilot-t17 round-1 F-2/C3 set the
campaign precedent of correcting a wrong net-relation claim through a revise round
(CU-017 cardalog, accepted round 2).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.clog`
  — 129 lines; sha256 `63f434d834bb6bc0d91388b3e84c4ae37050ee26f0720d816c462c5c12ecc73c`
  (my `shasum -a 256` run, this session) = the hash the ask records = `coverage.jsonl`
  CU-047/cardalog `artifact_sha256`.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/jpg-store/contracts-v3/de7365cb3f06/validators/ask.ak`
  — read **in full** (97 lines); sha256 `e92f64c7ba6c062dde0a1bb54f01dfb3b23a766179e9ee5170f503c0155b1bc3`
  (my run) = artifact header :6 = `SOURCE.md`:9 = `units.jsonl`/`catalogue-map.jsonl`
  CC-0047 `source_sha256` = the hash the ask records. Also read in full: `lib/jpg/utils.ak`
  (698 lines), `lib/jpg/constants.ak` (27 lines), `lib/jpg/types.ak` (14 lines) of the same
  pinned snapshot.
- **Companions audited as claims, credited as none:** `SOURCE.md`, `LIMITATIONS.md`,
  `VERIFICATION.md` in the unit directory — every testable claim re-derived below; the
  translator's self-report was not requested or seen (bias control, plan §9).
- **Reviewer:** model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh
  context, reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md). W2 review round 1 (plan T-21). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git cat-file -t` → `commit`). Review
  executed 2026-09-26; the ask pins the identity block date as 2026-09-22. This reviewer
  is not the author lane and reviewed no other CU-047 artifact.

---

## 1. Fidelity (blocking) — PASS in substance; F-1 labels the record wrongly

Element-by-element trace, every citation verified against the corpus files I read in full:

| Source element | Artifact / record | Verified |
|---|---|---|
| `Datum{payouts: List<Payout>, owner: VerificationKeyHash}` (ask.ak:13-20) | `ask_datum(_Payouts, Owner)` in the schema-checked head (.clog:126), field order preserved; payouts an opaque list position, recorded (.clog:72-76; LIMITATIONS.md:45) | ✓ ask.ak:13-20 |
| `Redeemer`: `Buy{payout_outputs_offset}` then `WithdrawOrUpdate` (ask.ak:24-30) | `buy_tag(0).` / `withdraw_tag(1).` (.clog:110-111), Aiken declaration-order tagging disclosed as an assumption (LIMITATIONS.md:50) | ✓ ask.ak:24-30 |
| `WithdrawOrUpdate -> list.has(extra_signatories, datum.owner)` (ask.ak:91-93) | `selected_withdraw(Action), tx_signer(TxInfo, Owner)` (.clog:128-129) — exact; the `list.has(extra_signatories, …)` → `tx_signer/2` reading is the CU-041-pinned one (CU-041 .clog:34-35,78) | ✓ ask.ak:91-93 |
| `expect Spend(out_ref) = purpose` (ask.ak:43, Buy leg only) | `spending_script(_TxOutRef, just(...))` head (.clog:124-126) — non-spending purposes and missing/wrong-shape datum are ordinary clause failure (LD-D1), matching Aiken spend-handler semantics | ✓ ask.ak:43 |
| datum tag `blake2b_256(serialise_data(out_ref)) |> InlineDatum` (ask.ak:45-50) | recorded gap — no hash/serialise relation on the locked surface (.clog:33-36; LIMITATIONS.md:38, CLG-15) | ✓ ask.ak:45-50 |
| `find_payout_outputs` offset walk, skip-10 recursion (utils.ak:23-44) | recorded gap — no list drop/tail, no recursion (.clog:37-39; LIMITATIONS.md:39) | ✓ utils.ak:23-44 |
| discount branch: authorizer membership → `check_payouts(...) > 0` (ask.ak:59-66); authorizers `15df89fe62968415bac4de9d8576da39c34db4717f46332572aca3eb`, `53391ebae9fa352a1108e2769df9baf0d3efcab0f49404bd6ac56bd4` (constants.ak:17-22) | deviation recorded: membership alone expressible but no expressible conjunction suffices for Buy, so constants recorded in comments, no clause written (.clog:49-57; LIMITATIONS.md:41) — both PKH literals verbatim | ✓ ask.ak:59-66, constants.ak:17-22 |
| non-discount branch: marketplace output first, `check_payouts(rest, payouts, NoDatum)`, fee `payouts_sum * 50 / 49 / 50` (ask.ak:70-84, :76) | recorded gaps — arithmetic unattested, first-output selection inexpressible (.clog:58-61; LIMITATIONS.md:42) | ✓ ask.ak:70-84 |
| `check_payouts` pairwise in-order: output addr == payout addr, first output datum == tag, rest `NoDatum`, single ADA-only asset, `quantity >= amount_lovelace && amount_lovelace > 0` (utils.ak:198-280) | recorded gap (.clog:42-48; LIMITATIONS.md:40) | ✓ utils.ak:207,215-227,247,255-267 |
| `check_marketplace_payout`: hardcoded marketplace script-credential address (payment `84cc25ea4c29951d40b443b95bbc5676bc425470f96376d1984af9ab`, inline stake `2c967f4bd28944b06462e13c5e3f5d5fa6e03f8567569438cd833e6d`), datum-tag equality, ADA-only `quantity >= fee` (utils.ak:81-108; constants.ak:4-15) | recorded gap — both hash literals verbatim (.clog:61-66; LIMITATIONS.md:43) | ✓ utils.ak:81-108, constants.ak:4-15 |
| no validity-interval constraint in source (ask.ak:38 destructures only `outputs, extra_signatories`) | none added (.clog:69-70; LIMITATIONS.md:47) | ✓ ask.ak full read |
| utils.ak test blocks (12 `test` blocks, utils.ak:46-696) off-chain | not translated, recorded (.clog:79-81; LIMITATIONS.md:46) | ✓ utils.ak full read |

Posture judgment (CLG-17): the Buy leg is wholly inexpressible, and any weaker Buy clause
(e.g. authorizer-membership alone — the one expressible fragment) would accept buys without
payout verification, authorizing unverified payout state transitions. Rung (b) fail-closed —
tag fact kept, no clause selects it — is the sanctioned rung and follows the accepted CU-017
cardalog precedent verbatim (CU-017 .clog:59-64: "it has its tag fact but no clause selects
it"). CLG-17's required net-relation sentence is present — but see F-1.

**F-1 (blocking).** Artifact :83-87 and LIMITATIONS.md:37 (cardalog bullet 1) state the net
acceptance relation as "strictly **weaker** than the source" while their own gloss states the
opposite content: "the Buy leg always rejects where the source conditionally accepts … no
transaction is accepted here that the source would reject" — a strict **subset** of the
source's acceptance. In the campaign's pinned vocabulary "weaker" means *accepts-more*:
CU-022 cardalog LIMITATIONS.md:36 pins it verbatim for exactly this posture ("in the
campaign's pinned vocabulary 'weaker' means accepts-more …; never 'weaker than the source'",
concluding "STRICTLY STRONGER"); CU-018 cardalog LIMITATIONS.md:38 ("Deposit leg fail-closed
(CLG-17b) … leg strictly stronger"); CU-024 cardalog LIMITATIONS.md:41 ("Whole policy
fail-closed … net acceptance strictly stronger"). This unit's own siblings agree:
adabasic LIMITATIONS.md:9 ("net relation strictly stronger than source on Buy (source accepts
correctly-paying buys, artifact rejects all)"), cabol LIMITATIONS.md:25 ("net acceptance
relation strictly stronger than source (every source-accepted Buy rejected, WithdrawOrUpdate
identical)"). **Exact correction (two one-word edits):** artifact :84 "strictly weaker than
the source" → "strictly **stronger** than the source"; LIMITATIONS.md:37 "net acceptance
strictly weaker than source" → "net acceptance strictly **stronger** than source". Pilot
precedent for handling a wrong net-relation claim as a repairable blocking finding:
pilot-t17 r1 F-2/C3 → CU-017 cardalog LIMITATIONS.md:48 model sentence, accepted round 2.

## 2. Surface legality (blocking) — PASS

Every form the artifact uses is sanctioned:

- `:- module(cu047_jpg_store_contracts_v3, [ask_spend/1]).` / `:- use_module(...).` ×2 /
  `:- plutus(v3).` / `:- export_validator(ask_spend/1).` / `:- traversal_bound(tx_signer/2,
  signatories_of(1)).` (.clog:89-95) — the locked fixture's skeleton verbatim in form
  (`test/family/locked_fc01/family_vesting_claim.clog:1-7`; CLG-02).
- `:- predicate/argument/determinism` directive triples (.clog:100-108) — LD-D3-sanctioned
  supplemental forms (Phase 8 authority LD-D3 text verified: "Use Prolog-shaped directives.
  Do not import Mercury declaration syntax"; CLG-12). Types/modes/determinism (`integer`,
  `in`/`out`, `semidet`) match the FC05 tag-relation contract modernized per LD-D3.
- Tag facts + `selected_withdraw(Action) :- tx_redeemer_constr(Action), withdraw_tag(Action).`
  (.clog:110-113) — the FC05/FC06 dispatch idiom (FC05 dispatch.clog:17-21, quoted by
  CLG-08 as the DO form); pending-route status recorded (.clog:78; LIMITATIONS.md:44).
- Nested schema head with named ignores `_Redeemer`, `_TxOutRef`, `_Payouts`
  (.clog:121-127) — fixture:10-17 form, LD-D1, CLG-04/CLG-05. Singleton `Action` in the
  entry body matches the FC05 pattern (dispatch.clog:22).
- `tx_signer(TxInfo, Owner)` (.clog:129) — fixture:18, CLG-06.
- Percent comments only; provenance block first (CLG-01).
- Foreign/unsanctioned syntax scans (my greps, this session): no cut `!`, if-then-else `->`,
  disjunction `;`, `\+`/`not(`, `assert`/`retract`, `findall`/`forall`/`bagof`/`setof`,
  `once(`, `call(`, `=..`; no Mercury `pred …::… is …` declarations; no cross-language
  spellings (`PaymentKeyHash(`, `DIM`, `PIC`, `USAGE`, q-brackets). Clean.
- The route rejection lands at :89:41 on `[` — the `module/2` export list — the same
  sanctioned locked form on which the pre-lock route rejects the locked fixture itself
  (HARNESS.md baseline: exit 1, `CLOG-LC2-E-PARSE … 1:33 invalid character '['`). Rejection
  is evidence, not a defect (rubric §5).

## 3. Idiomaticity (quality) — PASS, one nit (F-2)

Layout mirrors the accepted CU-017 cardalog artifact exactly (directive block :36-50 → tag
facts :52-54 → dispatch clauses :56-57 → policy clauses; here .clog:100-108 → 110-111 → 113
→ 121-129). Naming per CLG-14 (module `cu047_jpg_store_contracts_v3`; entry `ask_spend/1`
descriptive; snake_case predicates; uppercase variables). Datum module name `ask_datum_v1`
follows the sibling convention (`escrow_datum_v1`, `vesting_datum_v1`), pending-route status
recorded (LIMITATIONS.md:45). Header provenance block carries the full A1 field set.

**F-2 (minor).** Artifact :117 comment says "`buy_tag/0` is never selected" — the predicate
is `buy_tag/1` (declared :100-102, fact :110). **Exact correction:** :117 "buy_tag/0" →
"buy_tag/1".

## 4. Honesty (blocking) — one finding (F-1, §1); all other testable claims true

Audited and verified: every source line citation in the artifact header and the cardalog
LIMITATIONS section (table in §1); both authorizer PKHs and both marketplace credential
hashes verbatim; the sha256 claims (artifact :6, SOURCE.md:9 — my own runs match);
VERIFICATION.md's gate data (reproduced byte-for-byte, §6). Disclosed judgment calls are
disclosed as judgment calls, not asserted as fact (LIMITATIONS.md:50: declaration-order tags
"assumed"; the `just(...)` head reading; the fail-closed-vs-authorizer-clause reasoning).
The fail-closed choice is honestly recorded as deliberately weaker liveness ("Buy always
rejects where the source conditionally accepts"), not smoothed over. SOURCE.md's
"Provenance verified by lane: yes" — the testable content (the hash) is true; what the lane
ran is not observable to me. F-1 mislabels the mandatory net-relation record but does not
overstate fidelity and fabricates nothing; per the pilot-t17 precedent it is REVISE-grade.

**F-3 (minor, record completeness).** CLG-12 (sections/cardalog.md:291-293): the
`predicate/argument/determinism` directive forms "are authority-sanctioned supplemental
forms, not fixture-attested; **note that in LIMITATIONS.md when used**." The artifact uses
them (.clog:100-108) and discloses them in-artifact (:97 "LD-D3 directives"), but the
cardalog section of LIMITATIONS.md carries no such note. **Exact correction:** append to the
cardalog section the model sentence from accepted CU-017 LIMITATIONS.md:40 — "the CLG-12
`predicate/argument/determinism` directive forms used for the new relations are
authority-sanctioned supplemental forms, also not fixture-attested."

## 5. License/provenance (blocking) — PASS

Header block (.clog:1-12) complete and every field verified against the ledgers (read-only)
and my own runs: unit-id `CU-047-jpg-store-contracts-v3`; corpus-row `CC-0047` (=
units.jsonl/catalogue-map.jsonl `contract_id`); repo `jpg-store/contracts-v3` (manifest
GH-0060); commit `de7365cb3f06421002cb692b1f86631c9e6c1a9e`; path `validators/ask.ak`;
source-sha256 (my run, above); license `Apache-2.0` (repo `LICENSE` and corpus
`licenses/jpg-store/contracts-v3/de7365cb3f06/LICENSE`, identical bytes, sha256
`adb848ac66b8…`; = units.jsonl `license`); purpose `spending` (matches units.jsonl on-chain
spending note and ask.ak:35 `fn spend`); base-commit verified to exist; `reviewer: queued`
correct for a first-round review (CLG-19.1; coverage.jsonl review field "queued (W2 round
1)"). Category "Marketplace / NFT" = units.jsonl.

Two advisories, not artifact-blocking:

- **A-1 (lane token):** header :11 `w2-cu-0047-cardalog` vs coverage.jsonl lane
  `w2-cu-047-cardalog` (zero-padding). All five sibling artifact headers carry the two-zero
  form (`.abas`/`.cabol`/`.karda`/`.pascard`, verified this session), and the cabol sibling's
  LIMITATIONS.md:33 documents the two-zero token as pinned by the work order ("exactly as the
  ask specifies … the ask wins"). CLG-19.2 wants lane ids matching coverage.jsonl — a
  controller-side reconciliation between the work-order pin and the ledger, uniform across
  the wave, not a defect of this artifact.
- **A-2 (date token):** header :10 `2026-09-24` is the pinned token (uniform across the five
  siblings; cabol LIMITATIONS.md:33 "date token uses the ask's 2026-09-24, not today"), while
  SOURCE.md:12 ("Translation date: 2026-09-26") and VERIFICATION.md:3 / coverage.jsonl
  (`"date": "2026-09-26"`) carry the assembly/gate date. Cosmetic cross-record inconsistency;
  the header follows the pin.

## 6. Parse evidence (blocking) — PASS; a6_confirmed: TRUE

VERIFICATION.md:25-28 records: command `dune exec cardalog -- check <artifact>` (executed via
`_build/install/default/bin/cardalog`), exit 1, state `parse-rejected-route-prelock`,
diagnostic `cardalog check: CLOG-LC2-E-PARSE: …/CU-047-jpg-store-contracts-v3.clog:89:41-89:41:
invalid character '['`.

My reproduction (this session, cwd `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.clog:89:41-89:41: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md:28 and to coverage.jsonl's recorded diagnostic.
`sed -n '89p' … | cut -c41` → `[`: the failure is on the `module/2` export-list bracket, the
same sanctioned locked form on which the route rejects the locked fixture (HARNESS.md
baseline). **A6 both limbs hold:** (a) every locked-surface form used is authority-sanctioned
(§2); (b) the parse failure is reproduced and logged (VERIFICATION.md + this dossier).
Correct end state after F-1..F-3: **accepted-pending-route**.

## Checks run (all this session, cwd /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` artifact → `63f434d8…c73c` (matches ask + coverage.jsonl).
2. `shasum -a 256` corpus `validators/ask.ak` → `e92f64c7…b1bc3` (matches ask + ledgers).
3. Full reads: artifact (129 lines); `ask.ak` (97); `lib/jpg/utils.ak` (698);
   `lib/jpg/constants.ak` (27); `lib/jpg/types.ak` (14); SOURCE.md; LIMITATIONS.md;
   VERIFICATION.md; REVIEW-RUBRIC.md; sections/cardalog.md; locked fixture
   `family_vesting_claim.clog`; FC05 + FC06 `cardalog/dispatch.clog`; CU-017 .clog in full;
   CU-041 .clog (header + body greps); CU-018/CU-022/CU-024 LIMITATIONS sections (net-relation
   vocabulary); pilot-t17 REVIEW.md (F-2/C3 precedent); Phase 8 authority LD-D1–LD-D4 +
   coverage sections (HTML flattened via python3).
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic above
   (byte-identical to VERIFICATION.md).
5. `sed -n '89p' <artifact> | cut -c41` → `[`.
6. Foreign-syntax greps on the artifact (cut/conditional/disjunction/negation/metacall;
   Mercury `pred`/`::`; cross-language spellings) → clean.
7. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`.
8. Corpus manifest greps: CC-0047 rows in `contract-files.jsonl` / `repositories.jsonl`
   (repo GH-0060, commit, category Marketplace) and campaign ledgers
   `units.jsonl` / `catalogue-map.jsonl` / `coverage.jsonl` (read-only) — all fields
   cross-checked; `LICENSE` heads + sha256 (repo and licenses/ copies identical).
9. Sibling artifact header greps (lane/date token uniformity across `.abas/.cabol/.karda/
   .pascard`) + sibling artifact sha256 (match coverage.jsonl).
10. `shasum -a 256` over every evidence file listed in SHA256SUMS (this dossier).

## What I did NOT check

- No corpus code executed (read-only law); no `dune build`/`make` run (ask law).
- The other four CU-047 sibling artifacts are not under review here; I read their headers and
  their LIMITATIONS sections only as unit-consistency evidence.
- I did not re-run the adabasic/cabol/karda/pascard gates recorded in VERIFICATION.md
  (out of scope; the ask names the cardalog gate only).
- `cardano_plutus_v3` and `ask_datum_v1` are not resolvable products at the base commit
  (plan §2.2; CLG-15 table) — their pending-route status is structural, recorded, and not
  re-derivable by me; I did not attempt module resolution.
- The translator's self-report: not seen, not requested, not reconstructed (bias control).
- The W2 work-order text itself is not in the repo material given to me; the lane-id/date
  pins are inferred from the five uniform sibling headers plus the cabol lane's documented
  note (advisories A-1/A-2).
- No writes outside this dossier directory; no ledger touched.
