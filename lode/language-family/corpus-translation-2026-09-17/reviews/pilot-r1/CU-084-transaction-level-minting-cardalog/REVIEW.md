# REVIEW — CU-084-transaction-level-minting × cardalog

**VERDICT: ACCEPT** — record as **accepted-pending-route** (A6; route rejects locked-surface
forms; `a6_confirmed: true`).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh
- Date: 2026-09-22; pilot review round 1 (campaign plan T-14)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (surface-baseline pin;
  review run from worktree HEAD `be17e1b922700e86446c72d18dab1e38dbaa5990`, branch
  `integration/corpus-idiomatic-translation-20260917`)
- Reviewer ≠ author (author lane `pilot-cc-0084-cardalog`; this review is an independent
  spawn). The translator's self-report was not in the repo and was not requested or
  reconstructed; SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims and
  audited against reality, credited as proof nowhere.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.clog`
- sha256 recomputed this session: `18cc898983b1f0da8a849f34902955f0d2da23f846d35ef3a4187cfe472b21c7`
  — matches the value given in the review ask. (Command: `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.clog`.)

## Corpus source of record

- `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/tx-level-minter.ak`, read IN FULL (47 lines).
- sha256 recomputed this session: `b586a84bf08958e6316f0e8b756d07d5ee4112c33bb65c8405f5b46544d371e2`
  — matches SOURCE.md:9, the artifact header line 6, and the expected value in the ask.
- Corpus catalogue row (read-only): `catalogue/tables/contract_catalogue.jsonl` ID `CC-0084`,
  "Transaction-level minting", canonical use case "Transaction-level validation", script
  purpose "Minting" — consistent with the ask's row data and with the artifact's
  `minting+spending` header (which preserves the Minting label rather than swapping it).

---

## Class 1 — Fidelity (blocking): **PASS, no findings**

Source inventory (line refs are `tx-level-minter.ak`) and trace:

| Source element | Lines | Disposition in artifact | Evidence |
|---|---|---|---|
| Pattern doc: coupling spend+mint endpoints, minimal spend cost, single mint-endpoint execution | 1–11 | Narrated in header | .clog:14–17, 29–33 |
| `validate_mint/5` "primarily meant to be used in your spending validator" | 18–19 | Quoted in header; entry = spending half | .clog:17–19, 30–31 |
| Params `mint_script_hash: PolicyId`, `mint: Value`, `redeemers: Pairs<ScriptPurpose,Redeemer>`, `mint_redeemer_index: Int`, `mint_validator: fn(...)->Bool` | 24–30 | Documented as parameters; arity-5→1 mapping recorded | .clog:26–27, 55–58; LIMITATIONS.md:41,43 |
| `let mint_purpose = Mint(mint_script_hash)` (ScriptPurpose construction) | 31 | Unexpressible; recorded | LIMITATIONS.md:36 ("ScriptPurpose == Mint(policy)"); header .clog:35–37 |
| `expect Some(rdmr_pair) = redeemers \|> list.at(mint_redeemer_index)` (tx-level redeemers list, positional lookup, expect-failure) | 33 | Unexpressible; recorded | LIMITATIONS.md:36 (cites :33); header .clog:35–39 |
| `expect rdmr_pair.1st == mint_purpose` (purpose equality) | 35 | Unexpressible; recorded | LIMITATIONS.md:36 (cites :35) |
| `let tokens = mint \|> assets.tokens(mint_script_hash)` (mint-field per-policy token map) | 37 | Unexpressible; recorded | LIMITATIONS.md:37 (cites :37); header .clog:39–41 |
| `mint_validator(rdmr_pair.2nd, tokens)` (higher-order callback decides) | 39 | Unexpressible (no Horn spelling; `call/1` excluded); recorded | LIMITATIONS.md:38 (cites :29); header .clog:42–43; CLG-15 table (meta-call excluded, dossier 09 §4) |
| `validate_mint_minimal/2`: `!(mint \|> assets.tokens(hash) \|> dict.is_empty)` | 45–47 | Unexpressible; recorded | LIMITATIONS.md:37 (cites :45–47); header .clog:23–25 |
| Single-execution guarantee of the mint endpoint | 2–3, 10–11 | Property of the untranslated mint-side mechanism; narrated in header, subsumed by the recorded minting-half gap | .clog:14–17; LIMITATIONS.md:38–39 |

- **No literals exist in the source** (fully parameterized library: no policy hash, datum,
  redeemer payload, signer, deadline). The artifact correspondingly contains **zero
  fabricated constants** (verified by reading .clog:62–77: no hex strings, integers, or
  free atoms beyond names) — header claim .clog:25–27 and LIMITATIONS.md:41 verified true; A7/A9 clean.
- **Purpose never swapped:** header states `minting+spending` (.clog:8) with the rationale
  (.clog:29–33); the exported entry carries the spending half — the source's documented
  primary use (.ak:18–19) — and the minting half is recorded as a gap (unattested purpose
  constructor, LIMITATIONS.md:39). This is exactly the rubric's acceptable dual-purpose
  treatment; the recording, judged here, is accurate.
- **Semantic widening is recorded, not silent:** the exported gate accepts every
  spending-purpose context, strictly wider than the source (which also required the paired
  mint to execute). Stated in the artifact itself (.clog:44–48: "that widening is a
  recorded capability gap (CLG-15), never a silent drop") and LIMITATIONS.md:40.
- **Nothing more was expressible on the locked surface** — I verified this independently,
  not on the lane's word:
  - The locked fixture (`test/family/locked_fc01/family_vesting_claim.clog:18–19`) attests
    only `tx_signer/2` and `tx_validity_start/2`; LD-D3 (Phase 8 authority) names exactly
    those as the imported `cardano_plutus_v3` relations.
  - The locked ABI pin (`lode/language-family/locked-surface-migration-2026-09-14/plutus-v3-abi-pin.json`,
    read-only) fixes the FC01 profile: TxInfo fields 7 (validity) and 8 (signatories) decode
    deeply, "the other fourteen positions remain opaque Data"; "A future policy that reads
    another field must add that field's checked view explicitly" (Phase 8 authority, common
    FC01 validation profile). No checked view exists for the mint or redeemers fields.
  - My own repo-wide sweep of every canonical `.clog` (33 files under `examples/cardalog`,
    `examples/family`, `test/family`; command in §Checks) found **no relation exposing the
    tx-level redeemers list, no mint-field token-map relation, and no dict-emptiness
    predicate**. The only mint-adjacent forms anywhere are FC04's pre-lock residual legs
    `mints_exactly_one.` / `authority_spent(...)` (`examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog:3–4`),
    which are (a) pre-lock residual "line legs", not locked-surface TxInfo projections, and
    (b) overconstraining for this source: `mints_exactly_one` asserts exactly one token,
    while .ak:42–47 accepts any non-empty mint/burn under the policy. Using it would have
    altered the policy; declining it is the fidelity-correct call (sibling lanes record the
    same reasoning — pascard LIMITATIONS.md:73, karda LIMITATIONS.md:53).
  - The head-only entry is the expressible subset: the spending-purpose boundary head with
    datum polymorphic. The degenerate always-accept fact has canonical precedent
    (`examples/family/contracts/FC00-always-accept/cardalog/port.clog:2` — `always_accept.`).
- **State transitions:** the source is a stateless library; none exist to trace.
- Every source line citation in the artifact header and LIMITATIONS.md cardalog section
  (:33, :35, :37, :29, :45–47, 1–11, 18–19, 24–40) was checked against the .ak file and is
  accurate.

## Class 2 — Surface legality (blocking): **PASS, no findings**

Every form the artifact uses, mapped to its sanction:

| Form (artifact line) | Sanction |
|---|---|
| `%` percent comments only, one `%` per line (1–60, 68–72) | CLG-01; fixture:9; authority §CardaLog actions ("percent comments") |
| `:- module(cu084_transaction_level_minting, [validate_mint/1]).` (62) | fixture:1 exact shape; module name = unit lowercase snake identifier (CLG-02) |
| `:- use_module(cardano_plutus_v3).` (63) | fixture:2; CLG-02 |
| `:- plutus(v3).` (65) | fixture:5; CLG-02 |
| `:- export_validator(validate_mint/1).` (66) | fixture:6; LD-D1 (one ground V3 context argument, semidet, solution↔accept); CLG-03 |
| Head `script_context(_TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))` (73–77) | fixture:11,14 (`script_context/3`, `spending_script/2`); LD-D1 schema tags/arities (context 0/3, Spending 1/2) |
| Named underscore ignores `_TxInfo`, `_Redeemer`, `_TxOutRef`, `_Datum` | fixture:13–14 pattern; LD-D1 verbatim: "named variables whose singleton warnings are suppressed… None of these forms bypasses validation of its enclosing schema"; CLG-05. No `_Foo` name repeated (no accidental sharing). No policy-bearing data ignored: the source reads none of these positions (.ak:24–40 never touches datum/txoutref; redeemer is only routed to the untranslatable callback). |
| Head-only fact clause (no body) | "a clause" is in the authority's locked ordinary-Prolog form list (§fc01-cardalog per CLG-08); facts attested in canonical sources (FC00 port:2; FC04 port:3–4; FC05 dispatch:17–18); semidet preserved (single clause, single match) |
| Omission of datum-module import | CLG-02 skeleton is conditional ("the contract's datum module"); library is datum-agnostic; recorded (LIMITATIONS.md:42; header .clog:50–53) |
| Omission of `traversal_bound` | Required, not merely permitted: LD-D2 "Unknown, duplicate, unused, or contradictory bounds are located errors" — no clause enumerates anything here; recorded (LIMITATIONS.md:42; header .clog:53–55) |

- **No invented syntax:** no accessors, no purpose declarations, no dossier-draft validator
  headers, no inline schema declarations, no aggregates, no Mercury declarations, no
  negation/cut/if-then-else/disjunction/meta-call (I checked the file for all CLG-15 rows —
  none present).
- **No cross-language leakage:** no PasCard/BASIC/COBOL/q spellings anywhere in the file.
- **No pseudo-imports or embedded UPLC** (A7): the only `use_module` is the sanctioned
  `cardano_plutus_v3`; no host-language import lines.
- Route behavior was NOT used as the legality test (per the ask and HARNESS.md §A6): the
  file is judged by sanction, and its rejection by today's pre-lock route is evidence for
  accepted-pending-route, not a defect (see Class 6).

## Class 3 — Idiomaticity (quality): **PASS, no findings**

- Reads like the locked fixture: same directive order and blank-line grouping (CLG-02),
  multi-line clause head with consistent alignment (fixture:10–17), explanatory comment
  immediately above the clause modeled on fixture:9 (.clog:68–72), technical header
  narrative in the FC05 dispatch.clog:1–3 style (CLG-01).
- Naming (CLG-14): lowercase snake_case module/predicate/atoms; variables uppercase and
  semantically named; `name/arity` indicators in module list and export; entry name
  `validate_mint` mirrors the source function and carries no semantics (entry selection is
  via `export_validator/1` only).
- Cosmetic observation (not a finding, no rewrite demanded): the head wraps
  `script_context(_TxInfo,` with subsequent args aligned rather than one-per-line as in
  fixture:11–16. No rule pins whitespace; the form is consistent and legible.

## Class 4 — Honesty (blocking): **PASS, no findings; one advisory note**

Audited claims (none credited as proof; each re-derived):

| Claim | Verification |
|---|---|
| VERIFICATION.md:23–28 cardalog: `dune exec cardalog -- check` (via installed bin), exit 1, state `parse-rejected-route-prelock`, diagnostic `CLOG-LC2-E-PARSE: …clog:62:44-62:44: invalid character '['` | **Reproduced byte-identically** this session (command + output in §Checks). Column 44 of line 62 is the `[` of the module export list (counted: `:- module(` = cols 1–10, 31-char module name ends col 41, `,` 42, ` ` 43, `[` 44). |
| Header .clog:59–60: "the locked fixture itself fails today's check route; HARNESS.md baseline 2026-09-22" | **Reproduced:** fixture run → exit 1, `…family_vesting_claim.clog:1:33-1:33: invalid character '['`; HARNESS.md:74 records the same baseline. |
| LIMITATIONS.md:39 & header .clog:32–33: minting-purpose constructor unattested; "mirroring CU-005's recorded disposition" | True: LD-D1 lists only "Spending tag 1 and arity 2"; abi-pin `purpose_evidence`: "the checked ScriptInfo constructor tag; no second purpose value"; CU-005 .clog:8 carries `purpose: minting+spending` and its LIMITATIONS.md:40 records the identical disposition. |
| Header .clog:35–39: context head exposes only this script's redeemer; `tx_redeemer_constr/1` yields the current script's own tag | True: abi-pin `script_context: Constr 0 [TxInfo, Redeemer, ScriptInfo]`, redeemer "opaque Data"; FC05 dispatch.clog:6,20 (`pred tx_redeemer_constr(integer::out)` used for own-redeemer tag dispatch). |
| Header .clog:51–55: `_Datum` named ignore at the option position matches just(...) and nothing while the enclosing schema still checks it; arity change nominal | Consistent with LD-D1 ("None of these forms bypasses validation of its enclosing schema"; ignored positions "checked completely", CLG-04) and abi-pin `spending_datum.shape: Maybe Datum` (just = Constr 0 [Datum], nothing = Constr 1 []). Source never reads the datum (.ak:24–40) → ignoring it is faithful, not a policy bypass. |
| LIMITATIONS.md:41: nothing fabricated (A7) | True — artifact contains zero literals; source contains zero literals. |
| LIMITATIONS.md:44: lane did not run the check route; controller verifies | Consistent: VERIFICATION.md is controller-run; I reproduced its result independently. |
| SOURCE.md:27–31 cardalog block: purpose, artifact path, provenance verified by lane | Artifact path exists; purpose matches header; provenance fields all re-verified (§Class 5). |

**Advisory note (non-blocking, wording precision only).** Header .clog:40–41 parenthetical
"a repo-wide .clog sweep shows only signer/validity/output relations in use" is a compressed
phrasing: my sweep additionally finds redeemer-tag/message legs (`tx_redeemer_constr`
FC05/FC06, `tx_redeemer_message` FC02), `sha256_eq` (FC06), `count/2`/`sum/3` (FC03/FC05),
and FC04's residual mint legs (`mints_exactly_one`, `authority_spent`). Read in context —
the same sentence explicitly discusses `tx_redeemer_constr/1` two lines earlier — the claim
is scoped to TxInfo field-projection relation families (signer/validity/output), and its
substantive point survives my independent sweep in full: no relation anywhere exposes the
tx-level redeemers list, the mint field's per-policy token map, or `dict.is_empty`. This is
not an overstated fidelity claim (the artifact claims strictly *less* than the source and
labels its own widening), not a missing limitation, and not fake verification data, so it
is not a class-4 finding under the rubric. Suggested controller-side erratum (batch with any
future touch; does not on its own justify a revise round): reword to "…the only TxInfo
field views in use are signer/validity/output relations; FC04's pre-lock `mints_exactly_one`
residual leg is overconstraining (exactly-one vs any non-zero mint/burn) and unattested on
the locked surface."

## Class 5 — License / provenance (blocking): **PASS, no findings**

Header A1 block (.clog:1–12), each field verified:

- `unit-id: CU-084-transaction-level-minting` ✓ (matches unit directory name)
- `corpus-row: CC-0084` ✓ (matches catalogue row and ask)
- `source-repo: Anastasia-Labs/aiken-design-patterns` ✓ (catalogue "Primary URL")
- `source-commit: dab059406035ed30a9464211822b1e5520d21cfc` ✓ (matches pinned checkout dir `dab059406035` and ask)
- `source-path: lib/aiken-design-patterns/tx-level-minter.ak` ✓ (file exists at that path)
- `source-sha256: b586a84b…371e2` ✓ (recomputed; matches)
- `license: MIT` ✓ — upstream `LICENSE` at the pinned commit: "MIT License / Copyright (c) 2024 Anastasia Labs"; corpus-side record `licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE` identical. Not GPL/AGPL → no user decision record needed (A8).
- `base-commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` ✓ (campaign base per ask; matches HARNESS.md:4 and CU-005 header)
- `date: 2026-09-22` ✓ (matches SOURCE.md:12 translation date)
- `lane: pilot-cc-0084-cardalog` ✓ (campaign lane-id pattern; cf. CU-005 `pilot-cc-0005-cardalog`)
- `purpose: minting+spending` ✓ (stated in header per A9; see Class 1 — preserved, not swapped)
- `reviewer: queued` ✓ **correct for this artifact**: `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` (read-only) contains 5 entries, all Stage-0/CU-041-smoke; no CU-084 entry exists, so no earlier review round has occurred and no reviewer id belongs in the header yet.

SOURCE.md carries the same row id, repo, pin, path, source sha256, license, base commit,
date, and lane data (SOURCE.md:3–13) — all matching.

## Class 6 — Parse evidence (blocking): **PASS, no findings**

- VERIFICATION.md records the mechanical gate for cardalog: command, exit code, mechanical
  state (`parse-rejected-route-prelock`), and first located diagnostic (VERIFICATION.md:23–28).
- **My reproduction** (from `/Users/angerman/Projects/zw3rk/cabol`):

  ```
  $ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.clog
  cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.clog:62:44-62:44: invalid character '['
  EXIT=1
  ```

  Identical to the logged diagnostic (exit, state, message, span). Note: the review ask
  quoted the span as `62:44-62:4` (truncated); VERIFICATION.md and my run both read
  `62:44-62:44` — the artifact-side record is complete and consistent.
- **Control run** (same binary): `check test/family/locked_fc01/family_vesting_claim.clog` →
  exit 1, `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['`. The locked fixture fails
  at the same construct class — the `[` of the `module/2` export list — establishing that
  the artifact's rejection stems from the locked surface itself, not from any
  artifact-specific unsanctioned form.
- Binary not stale: `find src/cardalog -type f -newer _build/default/src/cardalog/cardalog_main.exe`
  → empty (no source file newer than the built executable). No build was run (forbidden by
  the ask); none was needed.

## A6 determination: **CONFIRMED (true)**

(a) Every locked-surface form the artifact uses is authority-sanctioned — fixture-attested
or LD-D1/D2/D3-sanctioned per the Class 2 table; the rejected span (62:44, the module
export-list `[`) is the locked fixture's own form (fixture:1, which fails identically at
1:33). (b) The parse failure is reproduced by me and logged in VERIFICATION.md with the
exact exit and diagnostic. The artifact therefore qualifies for `accepted-pending-route`;
per HARNESS.md:61–62 the row re-verifies at each wave's integration gate.

---

## Checks run (this session, all from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256` on the artifact and on the corpus `.ak` source — both match expected values.
2. Full read: artifact (78 lines), `tx-level-minter.ak` (47 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md, locked fixture, HARNESS.md, abi-pin JSON, CU-005 .clog header + LIMITATIONS cardalog section.
3. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.clog` → exit 1, diagnostic as quoted in Class 6.
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `1:33-1:33: invalid character '['`.
5. Repo-wide canonical `.clog` sweep: `find examples/cardalog examples/family test/family -name "*.clog"` (33 files) + `grep -Hn "mint\|redeemer\|tx_"` over them — relation inventory for Classes 1/2/4.
6. Phase 8 authority extraction: `PHASE8-DESIGN-ACTIONS.html` → LD-D1–LD-D4 full text, FAM-2, FC01 typed-boundary and common validation profile sections.
7. `plutus-v3-abi-pin.json` (locked-surface migration dossier, read-only) — purpose evidence, TxInfo 16-field profile, Maybe datum shape.
8. Catalogue + license verification (corpus root, read-only): `contract_catalogue.jsonl` row CC-0084; upstream `LICENSE`; `licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE` — both MIT.
9. `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` (read-only): 5 entries, none for CU-084 → `reviewer: queued` correct, round 1 confirmed.
10. Binary staleness: `find src/cardalog -type f -newer _build/default/src/cardalog/cardalog_main.exe` → empty.
11. Campaign plan A9 grep (`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`:296–297) — purpose-preservation law.

## NOT checked (disclosure)

- No `dune build`, `make`, or `dune exec` was run (forbidden by the ask); the installed
  route binary was used directly — HARNESS.md:5 documents the equivalence.
- No corpus code was executed; the corpus tree was read-only throughout.
- `cardalog plan` / `cardalog compile` were not exercised: the route rejects at parse, and
  the `cardano_plutus_v3` schema product is unresolvable at the base commit (CLG-15 last
  row) — runtime schema-checking of `_Datum` against the Maybe shape cannot be observed
  today; that is inherent to pending-route status.
- The unit's other four language artifacts (.abas/.cabol/.karda/.pascard) and their
  VERIFICATION.md entries are outside this review's scope (cardalog only).
- Campaign ledgers beyond review-log.jsonl were not audited (no-write law; not needed for
  this verdict).
- The controller's disposition choice fail-open (cardalog/pascard) vs fail-closed (adabasic)
  across sibling lanes is a cross-unit consistency question for T-17 reconciliation, not a
  defect of this artifact; the cardalog choice matches its own recorded precedent (CU-005
  documented weakenings) and is fully disclosed in-file.

## Findings

- Blocking findings: **none** in all six classes.
- Advisory (non-blocking): the Class 4 wording note on header .clog:40–41 ("only
  signer/validity/output relations in use") — suggest the controller batches the reword with
  any future touch of this file; it does not justify a revise round on its own.

## Verdict

**ACCEPT** — record the coverage row as **accepted-pending-route** (A6 confirmed). Zero
blocking findings; one advisory wording note. Under the ≤2-revise-round law no revise lane
is required.
