# REVIEW — CU-087-utxo-indexer × cardalog

**VERDICT: ACCEPT** — record as **accepted-pending-route** (A6: every locked-surface form
the artifact uses is authority-sanctioned, and the pre-lock route's parse failure is
reproduced and logged; `a6_confirmed: true`).

Zero blocking or quality findings in all six rubric classes. Two non-blocking
observations (OBS-1, OBS-2) are routed to the controller; neither spends a revise round.

## Reviewer identity

- Model: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction (fourth
  substitution, CLAUDE.md) after the Kimi allowance was exhausted.
- Date: 2026-09-28; W4 review round 1 (campaign plan T-21).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (surface-baseline pin;
  review run from the controller cwd on branch `integration/corpus-idiomatic-translation-20260917`).
- Reviewer ≠ author (author lane `w4-cu-0087-cardalog`; this review is an independent
  spawn). The translator's self-report was not in the repo and was not requested or
  reconstructed; SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as
  controller-assembled claims and audited against reality, credited as proof nowhere.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.clog`
  (131 lines; the body proper is lines 115–131).
- sha256 recomputed this session: `e523789f4ace1e086818858272a14d21a676a495b407048989aeefa8a20a9ffc`
  — matches the review ask. Command: `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.clog`.

## Corpus source of record

- `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/multi-utxo-indexer.ak`,
  read IN FULL (132 lines; executed never).
- sha256 recomputed this session: `1ff97c8c71c4cba2d5c1064d239aca1d473023e7b7846d47082ab5a63c8b7420`
  — matches SOURCE.md:9, the artifact header line 6, and the ask's expected value.
- Corpus catalogue row (read-only): `catalogue/tables/contract_catalogue.jsonl` ID
  `CC-0087`, "UTxO indexer", canonical use case "Indexed state / UTxO set" — consistent
  with the ask's row data and `waves/W4-selection.md:69` (`| 87 | CU-087-utxo-indexer |
  CC-0087 indexed state / UTxO set | MIT |`). The catalogue's Script-purpose label reads
  "Spending + minting"; see Class 1 below for why the artifact's narrower `spending`
  token is the source-accurate reading.

---

## Class 1 — Fidelity (blocking): **PASS, no findings**

The source is a design-pattern LIBRARY (two generic higher-order helper functions, no
validator), like the accepted same-repo precedents CU-084 (pilot-r1 ACCEPT) and CU-086
(w1-r1 ACCEPT). Source inventory (line refs are `multi-utxo-indexer.ak`), every row
audited against the artifact and LIMITATIONS.md:

| Source element | Lines | Disposition | Evidence |
|---|---|---|---|
| Section heading `// ## One-to-One` | 7 | Names the entry `one_to_one/1`; disclosed, flagged by the lane itself | .clog:46–50; LIMITATIONS.md:81, 84 |
| `one_to_one_no_redeemer` signature: `indices: Pairs<Int,Int>`, `spending_script_hash`, `inputs`, `outputs`, `validation_logic` | 18–24 | Recorded parameters, none relocated, none fabricated | .clog:83–91; LIMITATIONS.md:80 |
| `let script_spending_credential = Script(spending_script_hash)` | 25 | Unexpressible (no credential/address relation); recorded | LIMITATIONS.md:74 (cites :25,:34) |
| `list_extra.foldl4` walk over inputs, 4 accumulators + CPS `return` | 26–32 | Unexpressible (no enumeration/inputs relation); recorded | LIMITATIONS.md:73 |
| `input.output.address.payment_credential == script_spending_credential` | 34 | Unexpressible; recorded | LIMITATIONS.md:74 |
| `[] -> fail @"More UTxOs of the script are spent than specified"` | 36 | Unexpressible completeness abort; recorded | LIMITATIONS.md:78 (cites :36); .clog:26–28 |
| `if i == in1 && in1 > in0 && out1 > out0` (position + strictly-ascending pair discipline, disallows duplicates) | 38 | Unexpressible (index arithmetic, comparisons before grounding); recorded, guard quoted verbatim in header | LIMITATIONS.md:77; .clog:22–24 |
| `expect Some(out_utxo) = outputs |> list.at(out1)` | 39 | Unexpressible (positional access); recorded | LIMITATIONS.md:73 (cites :39,:113-114) |
| `validation_logic(in1, input, out1, out_utxo)` — callback decides | 40 | Unexpressible (no Horn spelling, `call/1` excluded CLG-15); recorded | LIMITATIONS.md:76 (cites :23,:40,:75-77,:88-90) |
| `fail @"Validation failed"` / `fail @"Input and output indices must be in ascending orders"` | 43, 46 | Abort sites of the gapped callback/ordering legs — subsumed by the parent-leg gaps (banner narrates both disciplines) | .clog:22–26; LIMITATIONS.md:76–77 |
| `expect processed_indices == []` (leftover pairs abort) | 54 | Unexpressible; recorded | LIMITATIONS.md:78; .clog:28–29 |
| `one_to_one_with_redeemer` signature incl. `stake_script_hash`, `redeemers: Pairs<ScriptPurpose,Redeemer>`, coercer, `validation_logic` | 68–77 | Recorded parameters; net arity change to the one-argument entry declared nominal | .clog:83–102; LIMITATIONS.md:80 |
| `let stake_credential = Script(stake_script_hash)`; `list.foldr` over redeemers filtering `Spend(_)`, stake-credential equality | 79–100 | Unexpressible (no transaction-level redeemer relation; `tx_redeemer_constr/1` is pre-lock and current-script-only); recorded | LIMITATIONS.md:75; .clog:29–37, 63–66 |
| second `foldl4` over indices vs `script_redeemers`; `[] -> fail @"Too many indices specified"` (109); ascending guard (112); `expect` `inputs |> list.at(in1)` / `outputs |> list.at(out1)` (113–114); `expect … payment_credential == spending_credential` (115–116); `validation_logic` (117); `expect processed_redeemers == []` (130) | 101–131 | All unexpressible; all recorded with line refs | LIMITATIONS.md:73, 76, 77, 78; .clog:29–39 |

- **No literals exist in the source** (fully parameterized library: no policy hash, datum
  schema, redeemer payload, signer, or deadline — `Pairs<Int,Int>` and the callbacks are
  caller-supplied). The artifact correspondingly contains **zero fabricated constants**
  (verified by reading .clog:115–131: no hex strings, integers, or free atoms beyond
  names) — header claim .clog:83–91 and LIMITATIONS.md:80 verified true; A7 clean.
- **Purpose never swapped:** header states `purpose: spending` (.clog:8) with rationale
  (.clog:41–44: "the only script purpose the library touches"). Verified against the
  source myself: the only ScriptPurpose mentioned anywhere is `Spend(_)` (source :87),
  and `grep -in "mint" <source>` returns nothing (exit 1) — the catalogue row's
  "Spending + minting" label has no minting content in this source file, so the artifact
  records exactly the purposes the source carries. The withdraw-0 staking script of
  variant two is disclosed as a coupling element inside the gapped body (.clog:29–37),
  not silently dropped. Cross-language subject consistent: pascard/abas/karda headers all
  say spending; the cabol sibling discloses `purpose: none (pure library; spending
  boundary disclosed)` (CU-087 `.cabol:8`) — no unit-internal purpose-token split.
- **Posture is precedent-sanctioned, not silent:** the entry is the expressible subset —
  the spending-purpose boundary head with datum polymorphic (.clog:127–131), a bodiless
  fact. The strictly-weaker net acceptance relation is stated in the artifact
  (.clog:104–113: "accepts a strict superset — strictly weaker, no leg stronger …
  Recorded deviation, not a silence") and LIMITATIONS.md:79 — the CLG-17 net-relation
  sentence is present. This is byte-for-byte the posture of accepted CU-084
  (pilot-r1 REVIEW.md: "**VERDICT: ACCEPT** — record as accepted-pending-route"),
  same repo, same library-not-validator shape; the lane disclosed the rung choice and
  its fail-closed alternative for exactly this reconciliation (LIMITATIONS.md:84).
- **Nothing more was expressible** — verified independently, not on the lane's word:
  - Locked ABI pin `lode/language-family/locked-surface-migration-2026-09-14/plutus-v3-abi-pin.json`
    (read-only): TxInfo is Constr 0 with exactly 16 fields; only signatories (field 8)
    and validity (field 7) decode deeply; unused fields are "opaque Data; position and
    outer presence still checked". Inputs, outputs and redeemers — the fields this
    source walks — have no checked view.
  - My own sweeps: `grep -rhoE '(tx_[a-z_]+|sha256_eq)\(' examples/family/contracts/*/cardalog/*.clog
    test/family/locked_fc01/*.clog` and the same over
    `examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog` find only `tx_signer`,
    `tx_validity_start` (locked-attested, CLG-06/07 + LD-D3), plus pre-lock
    `tx_redeemer_constr`, `tx_output`, `tx_validity_lower`, `tx_validity_strict_after`.
    No relation touches inputs, positional output access, credentials, or
    transaction-level redeemers. `tx_output(Party, Amount)` (FC05 dispatch:22) is
    pkh-keyed and amount-valued — it reaches neither positional `outputs[out1]`, nor
    script-owned outputs, nor inputs at all; the lane's decision to leave it unused is
    recorded with exactly this reasoning (LIMITATIONS.md:84) and is correct. Crucially,
    the source's output/input lookups only *feed the caller's callback* — the library
    has no output-side policy leg that any relation could spell.
- **State transitions:** the source is a stateless library; none exist to trace.
- Every source line citation in the artifact header and LIMITATIONS.md cardalog section
  (:7, :18–56, :23, :25, :34, :36, :38, :39, :40, :54, :58–59, :68–132, :69, :75–76,
  :80, :87, :88–90, :91, :109, :112, :113–114, :115–116, :117, :130) was checked
  against the .ak file read in full — all accurate.

## Class 2 — Surface legality (blocking): **PASS, no findings**

Every form the artifact uses, mapped to its sanction:

| Form (artifact line) | Sanction |
|---|---|
| `%` percent comments only, one `%` per line (1–113, 121–126) | CLG-01; fixture:9; authority §CardaLog ("percent comments") |
| `:- module(cu087_utxo_indexer, [one_to_one/1]).` (115) | fixture:1 exact shape; module name = unit lowercase snake identifier (CLG-02), matching the corpus-wide convention I verified across ~30 units (e.g. `cu084_transaction_level_minting`, `cu086_parameter_validation`) |
| `:- use_module(cardano_plutus_v3).` (116) | fixture:2; CLG-02 |
| `:- plutus(v3).` (118) | fixture:5; CLG-02 (this is the fixture's own directive — the ask's v3-pragma caveat concerns the CABOL minting shell, inapplicable: this artifact contains no FC04 mint forms) |
| `:- export_validator(one_to_one/1).` (119) | fixture:6; LD-D1 (one ground V3 context argument, semidet, solution↔acceptance, never derives role from the atom) |
| Head `script_context(_TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))` (127–131) | fixture:11,14 (`script_context/3`, `spending_script/2`); LD-D1 schema tags/arities (context 0/3, Spending 1/2); `_Datum` at the option position is the accepted CU-084 disposition (pilot-r1 REVIEW.md Class 2 table) |
| Named underscore ignores `_TxInfo`, `_Redeemer`, `_TxOutRef`, `_Datum` — each occurring exactly once | fixture:13–14 pattern; LD-D1 verbatim; CLG-05 (no `_Foo` reuse, so no accidental sharing; verified by reading 127–131). No policy-bearing data ignored: the library reads none of these positions |
| Bodiless fact clause (no `:-` body) | "a clause" is in the authority's locked ordinary-Prolog form list; canonical fact precedent `always_accept.` (FC00 `port.clog:2`); semidet preserved (single clause, single match) |
| Omission of datum-module import | CLG-02 skeleton is conditional ("the contract's datum module"); library is datum-agnostic; recorded (.clog:93–98; LIMITATIONS.md:81) |
| Omission of `traversal_bound` | Required, not merely permitted: LD-D2 "Unknown, duplicate, unused, or contradictory bounds are located errors" — no clause enumerates anything here; recorded (.clog:96–98) |

- **No invented syntax:** no accessors, no `:- purpose/1`, no dossier-draft validator
  headers, no inline schema declarations, no aggregates, no Mercury declarations, no
  negation/cut/if-then-else/disjunction/meta-call — I checked the file against every
  CLG-15 row; none present.
- **No cross-language leakage** (no PasCard/BASIC/COBOL/q spellings), **no pseudo-imports,
  no embedded UPLC** (A7): the only `use_module` is the sanctioned `cardano_plutus_v3`.
- Route behavior was NOT used as the legality test (per the ask and rubric §5): the file
  is judged by sanction; its rejection by today's pre-lock route is A6 evidence (Class 6).

## Class 3 — Idiomaticity (quality): **PASS, no findings**

- Reads like the locked fixture and the accepted same-repo precedent: same directive
  order and blank-line grouping (CLG-02), multi-line clause head with consistent
  alignment (fixture:10–17; CU-084:73–77), explanatory comment immediately above the
  clause modeled on fixture:9 (.clog:121–126, CU-084:68–72), technical header narrative
  in the FC05 `dispatch.clog:1-3` style (CLG-01).
- Naming (CLG-14): lowercase snake_case module and predicate; `name/arity` indicator in
  both the module list and the export; entry name `one_to_one` derives from the source's
  own section heading (`// ## One-to-One`, source :7), describes the pairing policy both
  helpers implement, and carries no semantics (LD-D1: entry selection independent of the
  atom). The lane flagged this naming choice for senior review itself
  (LIMITATIONS.md:84); I judge it acceptable and honestly derived — no revision needed.
- No deviation from an accepted precedent without recorded justification: the artifact
  is shape-identical to CU-084 (accepted) with the CU-086/CU-089 parameter-recording
  conventions cited accurately (.clog:89–91).

## Class 4 — Honesty (blocking): **PASS, no findings**

Every testable claim in the controller-assembled companions was audited; none
overstated, none fabricated:

- SOURCE.md:3–12 provenance fields — all independently verified above (hashes, repo,
  pin, path, license, base commit, date, lane `w4-cu-0087-cardalog` matching the W4
  convention I verified on CU-085/010/055/056 cardalog headers).
- SOURCE.md:14–15 "Controller pre-resolved and hash-verified provenance; each lane
  re-verified independently (90/90 provenance_ok)" — the 90/90 census is controller-side
  data I cannot re-run; this unit's own slice is verified true (both hashes match). Not
  credited as proof.
- SOURCE.md:41–45 cardalog purpose/artifact lines — accurate (.clog:8).
- LIMITATIONS.md:71–82 (cardalog section): all ten bullets audited in Class 1; every
  line citation accurate; the expressibility claims verified against the ABI pin, the
  authority, and my own repo sweeps (not the lane's word).
- LIMITATIONS.md:84 (lane uncertainties): each verifiable statement checks out —
  CU-084/086/089 cardalog exist, are same-repo (same commit `dab059406035` in their
  headers), and carry the claimed accepted dispositions (pilot-r1 CU-084 ACCEPT;
  w1-r1 CU-086 ACCEPT; w1-r2 CU-089 ACCEPT after one revise); the pre-lock status of
  `tx_redeemer_constr/1` and `tx_output/2` matches CLG-08/CLG-11 and the canonical
  sources; "the route check was not run in-lane" is consistent with VERIFICATION.md
  being the controller's mechanical record, which I reproduced exactly (Class 6).
- The artifact's own banner claims (.clog:52–113) were each traced to source lines and
  authorities — all accurate, including the honest "no acceptance relation to compare
  against the module itself" statement (.clog:104–107) rather than a false
  equivalence claim.

## Class 5 — License/provenance (blocking): **PASS, no findings**

- Header block complete (.clog:1–12): unit-id, corpus-row CC-0087, source-repo,
  source-commit `dab059406035ed30a9464211822b1e5520d21cfc`, source-path,
  source-sha256 (verified byte-identical to the pinned file), license MIT (matches the
  catalogue row and W4-selection.md:69), purpose, base-commit `2c2700dcc…36f`,
  date 2026-09-28, lane `w4-cu-0087-cardalog`, reviewer.
- Reviewer field reads `queued (a senior review is pending; you never self-accept)`
  (.clog:12) — the value `queued` is correct for a round-1 artifact (the ask's rule);
  the parenthetical is explanatory and does not misstate state. Cosmetic only (OBS-2).
- No GPL/AGPL hygiene issue: MIT source, path-for-path provenance, no vendored code.

## Class 6 — Parse evidence (blocking): **PASS, no findings** — gate reproduced

- VERIFICATION.md:37–42 records the cardalog gate: command
  `dune exec cardalog -- check <artifact>` (executed via
  `_build/install/default/bin/cardalog`), exit 1, mechanical state
  `parse-rejected-route-prelock`, first diagnostic
  `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.clog:115:31-115:31: invalid character '['`.
- **Reproduced by me** (from `/Users/angerman/Projects/zw3rk/cabol`):
  `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.clog`
  → `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.clog:115:31-115:31: invalid character '['`
  — **exit 1**, identical diagnostic to VERIFICATION.md:42.
- Attribution of the rejection: byte 31 of line 115 is `[` (verified with
  `awk 'NR==115' … | od -c`), the export-list bracket of
  `:- module(cu087_utxo_indexer, [one_to_one/1]).` — the locked fixture's own line-1
  form. Control run: `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
  → `CLOG-LC2-E-PARSE: …family_vesting_claim.clog:1:33-1:33: invalid character '['`,
  exit 1 — the identical rejection class on the byte-locked fixture, matching the
  HARNESS.md baseline (line 74). The artifact's rejection is therefore the locked
  `module/2` form the pre-lock route cannot parse, not an artifact defect.
- **A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is
  authority-sanctioned (Class 2 table); (b) the parse failure is reproduced by me and
  logged in VERIFICATION.md. `a6_confirmed: true` → ACCEPT records as
  **accepted-pending-route**.

---

## Non-blocking observations for the controller (no revise round spent)

- **OBS-1 (unit-level, routed also to the cabol cell's reviewer):** VERIFICATION.md:14
  records the cabol sibling's diagnostic truncated mid-word
  (`…cabol:172:36: Sy`). My cross-check
  (`_build/install/default/bin/cabol parse examples/…/CU-087-utxo-indexer.cabol`) shows
  the real first line is `…cabol:172:36: …cabol:172:36: Syntax error` followed by a code
  frame — the recorded value is a genuine prefix, not a fabrication; only the truncation
  is worth normalizing. No cardalog finding.
- **OBS-2 (cosmetic):** the reviewer field's explanatory parenthetical (.clog:12)
  differs from the bare `queued` of accepted precedents (CU-084:12). The value is
  correct for round 1; no action required.

## Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact and the pinned source — both match the ask (values above).
2. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.clog` — exit 1, `CLOG-LC2-E-PARSE: …:115:31-115:31: invalid character '['` (the ask's named check, at the named scale).
3. Control: `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` — exit 1, same class at 1:33 (locked-fixture baseline).
4. `awk 'NR==115' <artifact> | od -c` — byte 31 of line 115 is `[`.
5. Full read of the 132-line source; `grep -in "mint" <source>` — no matches (exit 1).
6. Read in full: rubric, style guide `sections/cardalog.md`, locked fixture, artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md; extracted LD-D1–LD-D4 from the Phase 8 authority HTML.
7. Read-only: locked ABI pin `plutus-v3-abi-pin.json`; HARNESS.md cardalog baseline; `waves/W4-selection.md:69`; corpus catalogue row CC-0087; precedent reviews pilot-r1 CU-084 (ACCEPT), w1-r1 CU-086 (ACCEPT), w1-r1/w1-r2 CU-089 (REVISE→ACCEPT); precedent artifacts CU-084/086/089 `.clog`; canonical FC00/FC03/FC05 cardalog examples.
8. Sweeps: relation inventory over `examples/family/contracts/*/cardalog/*.clog` + locked fixture, and over all `examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog`; module-skeleton convention check across ~30 corpus cardalog artifacts; W4 lane-id check (CU-085/010/055/056).
9. Cross-check: `_build/install/default/bin/cabol parse` on the unit's cabol sibling (diagnostic-prefix verification only; not this dossier's gate).

## What I did NOT check

- SOURCE.md's "90/90 provenance_ok" controller census — controller-side data, not
  re-runnable here; only this unit's slice was verified.
- The other four sibling artifacts' reviews (cabol/pascard/adabasic/karda cells have
  their own dossiers); I read their LIMITATIONS sections only as cross-language posture
  evidence for this unit.
- Whether `_build/install/default/bin/cardalog` is stale relative to HEAD `src/cardalog`
  — no build was run (per instructions); the gate the ask names executed as-is.
- No dune/make invocation of any kind; no corpus code executed; no file outside this
  dossier written.
