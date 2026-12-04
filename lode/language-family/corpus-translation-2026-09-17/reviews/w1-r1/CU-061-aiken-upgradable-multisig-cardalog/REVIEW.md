# Senior review (W1 round 1) — CU-061-aiken-upgradable-multisig × cardalog

**VERDICT: REVISE** — **a6_confirmed: true** (route evidence only; confers no acceptance).
One blocking finding, and it is documentation-only: **F-1** (class 2 — CLG-12's mandated
LIMITATIONS note for the LD-D3 supplemental directive forms is missing; the artifact itself
must stay **byte-identical**). Classes 1 (fidelity), 3 (idiomaticity), 4 (honesty) and
6 (parse evidence) **PASS**; class 5 passes with two controller-side advisories (F-2 lane
token, F-3 date token) and one cosmetic observation (F-4 reviewer parenthetical). No class-4
REJECT trigger fires: every testable SOURCE.md/LIMITATIONS.md claim I probed verified true,
and the recorded gate data is byte-exact against my own run. Revise round **1 of ≤2**
(rubric §4); the correction goes to a **fresh** lane with §9 attached, never back to
`w1-cc-0061-cardalog`.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.clog`
  — 130 lines / 7307 bytes (`wc -l -c`), sha256 `2c8eacaa8e4535131e573c2b601dc10edb96f783ce71eb05ca7cd5ab02c64fa0`
  (my `shasum -a 256` run, §10 check 2) = the hash the ask names = LIMITATIONS.md:59's self-check value.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-upgradable-multisig/7cfc472dd011/validators/multisig.ak`
  — 41 lines, read **in full** this session; sha256 `45810b16375f061ce00149257f167bf5de979e09363ea1ef0709d2edf4667667`
  (my run) = the ask's expected value = SOURCE.md:9 = artifact header line 6 =
  `catalogue-map.jsonl` CC-0061 `source_sha256`. The three library modules the source
  dispatches into were also read in full: `lib/upgradable-multisig/types.ak` (25 lines),
  `lib/upgradable-multisig/multisig/utils.ak` (98 lines),
  `lib/upgradable-multisig/multisig/validation.ak` (223 lines).
- **Companions audited (none credited as proof):** `SOURCE.md` (46 lines), `LIMITATIONS.md`
  (99 lines), `VERIFICATION.md` (43 lines) — all read in full; every testable claim
  re-derived from the artifact, the pinned source, the style authorities, the ledgers and my
  own gate run (§6, §10).
- **Corpus handling:** read and hashed only, **never executed**; nothing written inside the
  corpus root.

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context,
  reasoning **xhigh**; review date **2026-09-22** per the ask (dossier written 2026-09-23
  local; every command quoted ran in this same session). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:campaign_base_commit`,
  re-read this session; = artifact header line 9). Campaign plan T-14/T-21, W1 review round 1.
- Reviewer is **not** the author (plan I-6, L-5). The translator's self-report is not in the
  repo and was **not** requested or reconstructed (bias control, plan §9); SOURCE.md and
  LIMITATIONS.md were treated as controller-assembled claims and audited, not credited.
- **Writes:** only this dossier directory
  (`…/reviews/w1-r1/CU-061-aiken-upgradable-multisig-cardalog/`: `REVIEW.md`, `SHA256SUMS`).
  No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was created, modified or staged — all
  were read only. No `src/`, `test/`, `examples/`, `Makefile`, `FAMILY-CONTRACT-COVERAGE.md`,
  `LANGUAGE-READINESS.md`, Stage-0/migration dossier or `locked-surface-migration-2026-09-14/`
  file was touched. **No `dune build`, no `make`**; the gate used the pre-existing installed
  binary (`_build/install/default/bin/cardalog` → `../../../default/src/cardalog/cardalog_main.exe`,
  symlink dated Sep 13 23:07).

## 1. Authorities used (read this session)

| Authority | Role |
|---|---|
| `test/family/locked_fc01/family_vesting_claim.clog` (LOCK, 20 lines, read in full) | locked fixture: skeleton (:1-7), head schema (:10-17), body relations (:18-20) |
| `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md` (CLG-01…CLG-19, read in full) | style rule ids cited below |
| `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | Phase 8 authority: LD-D1 ("a solution accepts; no solution rejects"; named-underscore semantics), LD-D2 ("Unknown, duplicate, unused, or contradictory bounds are located errors"), LD-D3 (Prolog-shaped `:- predicate/1`, `:- argument/4`, `:- determinism/2`; "A signer test … is in and semidet"; "A contract does not repeat them"), LD-D4, FAM-2 |
| `REVIEW-RUBRIC.md` (read in full) | six classes, verdict rules, §5 surface-baseline caveat |
| `HARNESS.md` (:40-80 read) | route table (`cardalog check`, `parse` is not a subcommand), baseline 2026-09-22: fixture rejected exit 1 `CLOG-LC2-E-PARSE ... 1:33 invalid character '['` |
| Canonical examples | `FC05-vault-claim-cancel/cardalog/dispatch.clog` (read in full: tag facts :17-18, dispatch :20-21), `FC04-nft-mint-one-shot/cardalog/port.clog` (read in full), greps over all `FC0*/cardalog/*.clog` |
| Campaign records (read-only) | `WORK-ORDER-TEMPLATE.md` (A1 token block :100-113, "the lane always writes the literal `reviewer: queued`" :122-123), `waves/W1-selection.md:74` (CC-0061 promotion row), `catalogue-map.jsonl` CC-0061 row, `campaign.lock.json`, `coverage.jsonl` (no CU-061 row exists yet), pilot review dossiers `reviews/pilot-r1/CU-017-…-cardalog/REVIEW.md` (read in full) and `reviews/pilot-r1/CU-019-…-cardalog/REVIEW.md` (F-1 section read) for calibration precedent |
| Product vocabulary (read-only) | `src/cardalog/syntax.mli:23-36`: `type_name = Integer | String | Named`, `mode = In | Out`, `determinism = Det | Semidet | Multi | Nondet` — `integer`, `in`, `semidet` are published vocabulary |

## 2. License / provenance (class 5) — **PASS**, three advisories (F-2/F-3/F-4)

**A1 header block: complete and correctly ordered.** Artifact lines 1-12 carry exactly the
twelve template tokens in order (`WORK-ORDER-TEMPLATE.md:100-113`): `unit-id` (1),
`corpus-row` (2), `source-repo` (3), `source-commit` (4), `source-path` (5), `source-sha256` (6),
`license` (7), `purpose` (8), `base-commit` (9), `date` (10), `lane` (11), `reviewer` (12).

| Field | Artifact | Verified against | Result |
|---|---|---|---|
| unit-id | `CU-061-aiken-upgradable-multisig` | `catalogue-map.jsonl` CC-0061 `unit_id`; directory name | ✓ |
| corpus-row | `CC-0061` | `catalogue-map.jsonl` `contract_id` / `row_number: 61`; ask | ✓ |
| source-repo / -commit / -path | `Anastasia-Labs/aiken-upgradable-multisig` / `7cfc472dd01116ad36526ba92ad5d40ff1474458` / `validators/multisig.ak` | catalogue row `source{repo,commit,path}`; `.corpus-provenance.json` `commit_sha`; the file exists at that path under the pinned directory | ✓ |
| source-sha256 | `45810b16…67667` | my `shasum -a 256`; catalogue row `source_sha256` | ✓ |
| license | `Apache-2.0` | catalogue row `license`; `aiken.toml:5` `license = "Apache-2.0"`; catalogue `reason` records the gate history: no root LICENSE at the pin, "PROMOTED 2026-09-23: explicit user license decision (directive 'all' on the reported ruling list)"; `W1-selection.md:74` row 19. LIMITATIONS:61 discloses the LICENSE-file absence honestly — I verified `.corpus-provenance.json` `"license_files": []` and no LICENSE file in the snapshot | ✓ (A8 not triggered: permissive license **with a recorded user decision**) |
| purpose | `minting+spending` | `multisig.ak:11-41`: `mint(r, own_policy, tx)` (:12-19) **and** `spend(datum_option, redeemer, output_reference, tx)` (:21-36) — genuinely dual-purpose; **A9 preserved, never swapped**; header:42-49 records the dual purpose and the mint-side disposition | ✓ |
| base-commit | `2c2700dcc…c36f` | `campaign.lock.json:campaign_base_commit`; ask | ✓ |
| date | `2026-09-22` | see **F-3** (systemic W1 divergence from SOURCE.md's 2026-09-23) | advisory |
| lane | `w1-cc-0061-cardalog` | see **F-2** (CC-row-based; CLG-19(2) prefers unit-based `wave-<unit-slug>-cardalog`; systemic across all 24 W1 cardalog headers) | advisory |
| reviewer | `queued (a senior review is pending; you never self-accept)` | round 1 → `queued` is the correct value per the ask; no reviewer id self-filled (CLG-19(1) intent honored). The parenthetical deviates from the template's "literal `reviewer: queued`" (:122-123); 10/34 `.clog` carry an annotated form (my grep census: 24 bare, 9 identical annotation incl. this one, 1 shorter) | ✓ substance / **F-4** cosmetic |

**A7:** pure `.clog`; no host-language code, no embedded UPLC, no pseudo-imports — the two
`use_module/1` names follow LOCK:2-3's pattern exactly (`cardano_plutus_v3` + per-contract
`*_datum_v1`, sanctioned by CLG-15 last row; LIMITATIONS:58 and artifact:90-92 disclose that
schema modules are not yet resolvable products at the base commit).

## 3. Fidelity (class 1) — **PASS**

The artifact is a **reject-all** translation: tag facts kept, no dispatch clause, no clause
for the exported entry `multisig_spend/1` (artifact:98-131). Under LD-D1 ("a solution
accepts; no solution rejects") it accepts **no** context. Every policy-bearing element of the
source is therefore either structurally rejected or recorded as a gap; I traced each one:

| Source (read in full) | Artifact / LIMITATIONS record | Status |
|---|---|---|
| `multisig.ak:12-19` mint arm: `InitMultiSig`/`EndMultiSig` | header:17-28 narrative + :42-49 purpose-coverage ruling; LIMITATIONS:48-49,51 | ✓ recorded (no attested minting-purpose constructor — I verified: repo-wide grep `minting_script` over all non-campaign `.clog` → **zero hits**; the only campaign hits are `%` comments, incl. this artifact's :47) |
| `multisig.ak:21-36` spend arm + `:27 expect Some(d)` | header:28-29; would-be head documented comment-only at artifact:126-129 | ✓ recorded |
| `multisig.ak:38-40 else(_) { fail }` | artifact:124-125 ("matching the source only in its else(_) -> fail arm") | ✓ realized (clauseless entry rejects everything, incl. the else arm) |
| `validation.ak:14-50` validate_init (index lookups, `Script(own_policy)` credential :32, blake2b_256(cbor(out_ref)) token name :34 + `utils.ak:90-98`, exact `[Pair(tkn,1)]` mint :36-37, output qty 1 :38-39, inline-datum decode :41, `validate_multisig_datum` :42) | header:18-26; LIMITATIONS:49 | ✓ every leg cited with correct line spans (I re-checked each citation against the source) |
| `validation.ak:52-57` validate_end (all minted pairs `amount == -1`) | header:26-28; LIMITATIONS:51 | ✓ |
| `utils.ak:23-54` validate_multisig_datum (`signers_nr >= threshold`, `threshold > 0`, all-signers-signed) | header:23-26; LIMITATIONS:50 | ✓ |
| `validation.ak:59-116` validate_sign (singular-utxo indexer :66-84, threshold sigs :86 via `utils.ak:76-81`/`56-74`, credential equality :87, datum equality :88-89, token qty 1 both sides :91-95, `in_funds - out_funds <= spending_limit` :96-100) | header:29-34; LIMITATIONS:52 | ✓ |
| `validation.ak:118-187` validate_update (threshold :146, credential :147, fund policy/asset frozen + new datum re-validated :149-154, token :156-160, non-ada assets unchanged :162-166, ada non-decreasing :168-170) | header:34-37; LIMITATIONS:53 | ✓ |
| `validation.ak:189-223` validate_remove (own-ref identity :197-206, threshold :207, in-token qty 1 :209-211, burn `-1` :213-215) | header:38-40; LIMITATIONS:54 | ✓ |
| `types.ak:20-24` MultisigRedeemer (Sign/Update/Remove, Int payloads) | tags 0/1/2 = declaration order → `sign_tag(0). update_tag(1). remove_tag(2).` (artifact:118-120) ✓; payload unbound, LIMITATIONS:56 | ✓ |
| `types.ak:7-13` MultisigDatum (signers, threshold, fund_policy_id, fund_asset_name, spending_limit) | header:86-92 (field order correct); datum module imported (:100), no head uses it — LIMITATIONS:58 + the CU-019/CU-025 treatment (I verified both siblings do the same: CU-019 `.clog:51-55`, CU-025 `.clog:80-85`) | ✓ |
| validity interval | header:84 "The source states no validity-interval constraint; none is added" — my grep for `validity|interval|valid_from|valid_to` over all four source files → **no matches** | ✓ true |

**Posture ruling (the lane's queued judgment call, LIMITATIONS:61).** The lane chose CLG-17
rung **(b) fail-closed** for all five legs over a rung-(a) clause layer with `member/2`+count.
I uphold the choice: the load-bearing gate of every spend leg is `signed_within_threshold`
(`utils.ak:76-81`), membership over a **datum-carried** list; `member/2` is pre-lock-only
(FC01 `claim.clog:8`, FC07 `port.clog:8` — verified; CLG-06 replaces it with `tx_signer/2`
for the tx-signatory case, which is a different relation), self-defined recursive membership
is excluded (CLG-15), `count/2` is pre-lock-attested only (CLG-11 caveat), and the published
LD-D3 vocabulary attests no list type (`src/cardalog/syntax.mli:23-26`). A rung-(a) clause
carrying only the datum shape and redeemer tag would accept unsigned spends and datum
rotations — exactly the widenings CLG-17(b) exists to prevent, and exactly the defect the
pilot round sent CU-017-cardalog to revise for (its r1 F-1 was acceptance-widening). The
whole-policy reject-all shape ("tag fact kept, no clause selects it", clauseless exported
entry) is CLG-17's own sanctioned posture with the CU-017 model, and matches sibling CU-025
(`.clog:45-52,88-94`).

**Net acceptance relation (CLG-17 requirement):** stated at LIMITATIONS:57 and header:73-76 —
"strictly STRONGER than the source". Correct: the artifact's acceptance set is empty (no
clause exists), a strict subset of the source's non-empty one; nothing the source rejects is
accepted. No overstatement anywhere — the artifact never claims to enforce any source leg.

## 4. Surface legality (class 2) — forms **PASS**; the CLG-12 documentation condition **FAILS** (F-1)

Complete form inventory (130-line file; code lines 98-120 only, everything else is `%`
comment):

| Form (artifact line) | Sanction |
|---|---|
| `%` percent comments only; twelve-token provenance block first (1-12); technical narrative modelled on FC05 `dispatch.clog:1-4` (14-96) | CLG-01 ✓ |
| `:- module(cu061_aiken_upgradable_multisig, [multisig_spend/1]).` (98) — module name = unit id lowercase-snake, first directive, one module | LOCK:1, CLG-02 ✓ |
| `:- use_module(cardano_plutus_v3).` (99) then `:- use_module(multisig_datum_v1).` (100) — LOCK's order; per-contract `*_datum_v1` | LOCK:2-3, CLG-02, CLG-15 last row ✓ |
| `:- plutus(v3).` (102), `:- export_validator(multisig_spend/1).` (103) — export list and export indicator agree | LOCK:5-6, CLG-03 ✓ |
| **No** `:- traversal_bound/2` — justified at artifact:82-83: no clause calls `tx_signer/2`, and an unused bound is a located error | LD-D2 (authority text verified: "Unknown, duplicate, unused, or contradictory bounds are located errors"), CLG-13 ✓ — declaring one would have been the error |
| `:- predicate(sign_tag/1). :- argument(sign_tag/1, 1, integer, in). :- determinism(sign_tag/1, semidet).` and the same triple for `update_tag/1`, `remove_tag/1` (108-116) | LD-D3/CLG-12 directive forms ✓; `integer`/`in`/`semidet` are published vocabulary (`src/cardalog/syntax.mli:23-36`) and the FC05 pre-lock spelling (`dispatch.clog:7` `pred claim_tag(integer::in) is semidet.`); tag-test = `in`/`semidet` per LD-D3's signer-test rule and the CU-017-accepted revise spelling (CU-017 `.clog:36-44`). **But the CLG-12-mandated LIMITATIONS note is missing → F-1** |
| `sign_tag(0). update_tag(1). remove_tag(2).` (118-120) — unit facts, integer literals, tags = `types.ak:20-24` declaration order | CLG-08 tag-fact idiom (FC05 `dispatch.clog:17-18`), CLG-17 reject-all ladder ("tag fact kept, no clause selects it", CU-017 model — verified: CU-017 `.clog:52` keeps `deposit_tag(0)` with no selector) ✓ |
| No clause for `multisig_spend/1`; the would-be head exists **only inside `%` comments** (122-131) | CLG-17 sanctioned reject-all; LD-D1 "no solution rejects"; comment-only documentation of the expressible shape follows CLG-01's technical-header idiom ✓ |
| Negatives checked and absent on code lines: `!` `->` `;` `not/1` `\+` `once/1` `findall/3` `forall/2` `bagof/3` `setof/3` `assert/1` `retract/1` `call/1` `=..`, Mercury `pred …::… is …`, dossier validator headers, inline schema declarations, comprehensions/aggregates, and every foreign spelling (`PIC`, `DIM … AS`, `PaymentKeyHash('…')`, q `[…]`, `program/params/purpose` register) — my sweep greps returned no matches (§10 check 9). `->` appears only as prose inside `%` comments (artifact:40,74 quoting the source's `else(_) -> fail`) | CLG-08/11/12/15, authority ordinary-Prolog form list ✓ |

**Cross-language leakage:** none. **Naming (CLG-14):** lowercase snake_case module and
predicates, `name/arity` indicators in `module/2`/`export_validator/1`/directives; the entry
atom `multisig_spend` describes the policy and carries no semantics.

## 5. Idiomaticity (class 3) — **PASS**

The file reads like the campaign's accepted reject-all exemplars: FC05-style narrative header
(CLG-01's model), the locked skeleton in LOCK order, the FC05/CU-017 tag-fact ladder, the
CU-037 tag-predicate spelling (verified: CU-037 `.clog:104-115` is the identical directive
triple shape), and the CU-025 clauseless-entry structure with the would-be head documented in
comment. Byte hygiene matches the canonical files: ASCII-only (0 non-ASCII bytes), 0 tabs,
0 CR, no trailing whitespace, final newline present. No rewrite suggestions.

## 6. Honesty (class 4) — **PASS**; why no REJECT trigger fires

I audited every testable claim in the companions; all verified:

| Claim | Test | Result |
|---|---|---|
| LIMITATIONS:58 "the locked surface is rejected by today's check route (HARNESS.md baseline 2026-09-22, exit 1 CLOG-LC2-E-PARSE)" | `HARNESS.md:64-78` baseline section; my own runs (§7): artifact **and** locked fixture both exit 1 with `invalid character '['` | ✓ |
| LIMITATIONS:59 "artifact bytes self-checked only (sha256 2c8eacaa…; header token order; banned-form sweep clean; ASCII-only, no tabs, trailing newline)" | my `shasum` (match), template token order (match), my sweep + byte checks (§4, §5) | ✓ all four sub-claims true |
| LIMITATIONS:59/:61 "Not run: cardalog check/parse route — controller-owned" + VERIFICATION.md cardalog block is controller-produced | VERIFICATION.md:23-28 vs my run (§7): command form, exit 1, state, and the diagnostic string are **byte-identical** (no truncation — unlike the pilot's F-9 case) | ✓ no fabricated or altered gate data |
| LIMITATIONS:61 "no LICENSE file at the pin (.corpus-provenance.json license_files is empty); Apache-2.0 taken from the ask and the W1-selection.md:74 promotion record" | `.corpus-provenance.json` `"license_files": []`; no LICENSE in the snapshot (`ls | grep -i licen` → empty); `W1-selection.md:74` is exactly the CC-0061 row, Apache-2.0, "Promoted 2026-09-23"; catalogue `reason` records the explicit user license decision | ✓ honest, including against itself |
| Artifact:44-49 "the locked head schema attests only spending_script (fixture family_vesting_claim.clog:14) … a would-be minting_script/1, unattested in every canonical .clog" | LOCK:14 is `spending_script(_TxOutRef,`; repo-wide grep `minting_script` over canonical `.clog` → zero hits (only campaign `%` comments) | ✓ |
| Artifact:55-58 "member/2 is the pre-lock FC01/FC07 spelling that CLG-06 replaces with tx_signer/2 … the LD-D3 argument vocabulary attests no list type" | FC01 `claim.clog:8` and FC07 `port.clog:8` both `signatories(Tx, Signers), member(Beneficiary, Signers)`; CLG-06 text; `syntax.mli:23-26` type vocabulary has no list constructor | ✓ |
| Artifact:47-48,67 "CU-005/CU-037 precedent", "CU-025 structure", artifact:81 "CU-019 precedent", CLG-17's CU-017 model | CU-005 `.clog:8,24-25` (dual purpose, unattested mint constructor); CU-037 `.clog:74,104-115` (CLG-17(b) tag kept/no selector + directive spelling); CU-025 `.clog:45-52,88-94` (clauseless reject-all + net-relation sentence); CU-019 `.clog:43-44` (payload feeds only gapped checks, no head binds it); CU-017 `.clog:52,56-57` (deposit_tag kept, unselected) | ✓ every precedent citation real and accurately characterized |
| Artifact:82-83 "no clause calls tx_signer/2 and an unused bound is a located error (LD-D2, CLG-13)" | artifact code lines contain no `tx_signer` call; LD-D2 authority text verified | ✓ |
| SOURCE.md:32 cardalog purpose statement (dual-purpose, spend entry exported, mint legs fail-closed, never swapped) | `multisig.ak:12-36`; artifact structure | ✓ |
| Header:78 "MultisigRedeemer is tag-only (types.ak:20-24)" | `types.ak:20-24` — the redeemer variants **carry Int payloads**; the same sentence then correctly describes the payload and why no head binds it, and LIMITATIONS:56 records it as unbound | ⚠ loose phrasing, substance disclosed in the same breath — **F-6**, cosmetic, no verdict impact |

Nothing is overstated: the artifact claims **no** enforcement anywhere, the net relation is
stated in CLG-17's required form, and the one posture judgment is explicitly queued for the
reviewer instead of being smuggled in. No missing limitation of substance: every dropped
source leg has a specific, line-cited entry. No fake verification data.

## 7. Parse evidence (class 6) — **PASS**, reproduced byte-identically

VERIFICATION.md:23-28 records command, exit, mechanical state and first diagnostic at the
baseline pin; the state law is stated at :5-7. My own run (§10 check 4, transcript below)
reproduces **exit 1** and the **identical** diagnostic — same path, same span `98:44-98:44`,
same message, complete (ends `invalid character '['`, nothing truncated):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.clog; echo "EXIT=$?"
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.clog:98:44-98:44: invalid character '['
EXIT=1

$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog; echo "FIXTURE-EXIT=$?"
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
FIXTURE-EXIT=1
```

The fixture run is identical to `HARNESS.md:74`'s baseline. I attributed the failing span
mechanically: artifact line 98 is `:- module(cu061_aiken_upgradable_multisig, [multisig_spend/1]).`
and column 44 is the `[` of the `module/2` export list (python index check, §10 check 8) —
**the same locked token that sinks the fixture itself at 1:33**. The rejection is therefore
pre-lock-route evidence about LOCK's own `module/2` form, not about anything artifact-specific;
the route never reaches lines 99-131. Binary provenance: pre-existing installed symlink dated
Sep 13 23:07 — **I did not build** (ask law); the executable ran, so no stale/missing-binary
finding arises.

## 8. A6 determination — **a6_confirmed: true** (route evidence only; verdict is REVISE)

- **Limb (a) — every locked-surface form is authority-sanctioned:** PASS, form by form (§4).
  The rejected token is LOCK:1's own `module/2` export-list bracket; no unsanctioned
  construct exists anywhere in the file (rubric §5: "Never credit an artifact whose rejection
  stems from an unsanctioned construct" — not the case here). F-1 concerns a missing
  LIMITATIONS note, not a form.
- **Limb (b) — the parse failure is reproduced and logged:** PASS. Logged at
  VERIFICATION.md:23-28 with exit, state and complete diagnostic at the baseline pin;
  reproduced by me byte-identically (§7), and the fixture baseline reproduces too.

So the artifact is an `accepted-pending-route` **candidate** on route grounds. It is **not
accepted**, because rubric class 2 fails on F-1: under a REVISE verdict no `accepted` /
`accepted-pending-route` row may be written (A11/A12 are the controller's, after the revise
round). As in the pilot's CU-019-cardalog r1 (same finding, same grading), `a6_confirmed:
true` here certifies only that the revise round must **not** touch the locked spelling to
satisfy today's route ("never demand an artifact be weakened to satisfy a pre-lock route").

## 9. Findings and exact corrections (the revise mandate)

- **F-1 — class 2, BLOCKING, the REVISE driver; documentation-only correction, artifact
  stays byte-identical.** The artifact uses the LD-D3 directive declarations
  `:- predicate/1`, `:- argument/4`, `:- determinism/2` (artifact:108-116) for
  `sign_tag/1`, `update_tag/1`, `remove_tag/1`. CLG-12 (`sections/cardalog.md:290-293`)
  conditions exactly these forms: "No canonical `.clog` uses the directive forms yet (repo
  grep) — they are authority-sanctioned supplemental forms, not fixture-attested; **note that
  in `LIMITATIONS.md`** when used." The note exists nowhere in the unit:
  `grep -n "directive\|supplemental\|CLG-12\|not fixture\|fixture-attested" <artifact> <LIMITATIONS.md>`
  → **no matches** (§10 check 10). The cardalog LIMITATIONS section (:48-61) never mentions
  the directive block; artifact:105-107 cites LD-D3 for the *mode choice* only, which the
  pilot's CU-019-cardalog r1 review already ruled does not discharge the note. The unit
  discloses its **other** non-fixture-attested choices (LIMITATIONS:58 datum module
  unresolvable; :55 pre-lock `member/2` status), so the omission is an internal inconsistency
  in the unit's own disclosure practice, not a stylistic quibble.
  **Precedent, binding for consistency:** CU-019-cardalog pilot-r1 graded this exact omission
  as the **sole blocking finding → REVISE** ("class 2 — CLG-12's documentation condition on
  supplemental directive forms; documentation-only correction, artifact byte-identical",
  `reviews/pilot-r1/CU-019-…-cardalog/REVIEW.md:127-136`), while CU-005-cardalog carries the
  note (its LIMITATIONS:50) and CU-017-cardalog's revised LIMITATIONS:40 carries it.
  Accepting CU-061 without it would hold W1 to a looser documentation standard than the pilot
  round enforced.
  **Correction (fresh revise lane), the only mandated edit:** add one bullet to the
  `## cardalog` section of
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/LIMITATIONS.md`,
  modelled on CU-019 LIMITATIONS:55 / CU-005 LIMITATIONS:50, e.g.:
  > LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`,
  > artifact:108-116) used for the three tag relations: authority-sanctioned supplemental
  > forms that no canonical `.clog` uses yet (CLG-12); the `integer` type atom is taken from
  > the pre-lock FC05 vocabulary (`dispatch.clog:7`) — pending-route with the whole artifact.
  **The artifact must stay byte-identical** (sha256
  `2c8eacaa8e4535131e573c2b601dc10edb96f783ce71eb05ca7cd5ab02c64fa0` re-verified after the
  round). Do **not** convert any directive to Mercury spelling (CLG-12 DON'T), do **not**
  delete the directive block (LD-D3 requires declarations for user-defined relations), do
  **not** add a `traversal_bound/2` (LD-D2 unused-bound error, artifact:82-83 is right), and
  do **not** rewrite anything into pre-lock spelling to please the route (HARNESS surface
  caveat; CLG-01's never-downgrade law). Do **not** add clauses for the tag ladder — the
  CLG-17(b) reject-all posture is upheld (§3).
- **F-2 — class 5, advisory for the controller (not an artifact defect, do not spend a revise
  round on it).** Artifact:11 `% lane: w1-cc-0061-cardalog` is CC-row-based, while CLG-19(2)
  (`sections/cardalog.md:431-434`) prescribes unit-based `wave-<unit-slug>-cardalog` and
  retires CC-row-based header ids (S-9). The divergence is **systemic**: all 24 W1 `.clog`
  headers use `w1-cc-NNNN-cardalog` (my census grep, §10 check 11), the tokens follow the
  W1 dispatch verbatim (this unit's cabol section flags the same at LIMITATIONS:44), and no
  W1 `coverage.jsonl` rows exist yet (`grep "CU-061" coverage.jsonl` → no match) so the
  "matching coverage.jsonl" limb cannot even be audited. Same grading as pilot CU-017-cardalog
  r1 F-5: the controller picks one convention and reconciles headers ↔ ledger wave-wide before
  writing W1 coverage rows.
- **F-3 — class 5, advisory for the controller.** Artifact:10 `% date: 2026-09-22` vs
  SOURCE.md:12 "**Translation date:** 2026-09-23". Git timeline (my `git log`, §10 check 12):
  the CU-061 row was promoted 2026-09-23 09:12 +0900 (`e7d9a30f7`; catalogue "PROMOTED
  2026-09-23"), W1 selection committed 09:36 +0900 (`d22c4a3d6`), W1 authoring committed
  13:03 +0900 (`6697c680e`) — so the W1 translation cannot predate 2026-09-23 on this
  machine's clock, while **all 34** `.clog` headers (pilot + W1) uniformly carry `2026-09-22`
  (census: 34/34) and the pilot SOURCE.md files carry the truthful 09-22. The controller's
  own W1-r1 review dispatch also dates the round 2026-09-22, so this reads as a
  controller-set campaign date token inherited by the W1 work orders, not a lane fabrication.
  Systemic → controller reconciliation (align the header token with SOURCE.md's translation
  date wave-wide, or record the token's meaning); not a per-artifact revise trigger.
- **F-4 — class 5, cosmetic observation.** Artifact:12 reviewer field carries the annotation
  `queued (a senior review is pending; you never self-accept)` where the template
  (:122-123) says "the lane always writes the literal `reviewer: queued`". The substance is
  correct (round 1 → `queued`; no self-fill; CLG-19(1) honored) and 9 sibling W1 `.clog`
  share the identical annotation (census §10 check 11). Controller may accept the annotated
  form as the W1 convention or normalize it when filling reviewer ids after ACCEPT; no revise
  round warranted.
- **F-5 — observation, disclosed residual (pilot F-7 analogue), no verdict impact.**
  `aiken_design_patterns` (provider of `singular_utxo_indexer`, imported at
  `validation.ak:3`, called at :66-115 and :126-186) is pinned only in
  `aiken.toml:19` / `aiken.lock:10-12` (`anastasia-labs/aiken-design-patterns v1.2.0`,
  github) and is **not vendored** in the snapshot (only `licenses/Anastasia-Labs/*design-patterns*`
  records exist; no source under `repositories/`). My trace of the indexer's contract
  (input at `input_index` resolves `own_ref`, output at `output_index` is the continuation)
  therefore rests on the call sites, as the karda lane's uncertainty paragraph discloses.
  Zero effect on this artifact: whatever the indexer enforces, the clauseless entry rejects
  every context, and LIMITATIONS:52-53 gap the whole indexer envelope ("own-input/own-output
  lookup by redeemer indices").
- **F-6 — cosmetic, no verdict impact, do not mandate an edit.** Header:78 "MultisigRedeemer
  is tag-only (types.ak:20-24)" is loose — the source redeemer variants carry Int payloads
  (`types.ak:21-23`). The same sentence immediately states the payload's role and why no head
  binds it, and LIMITATIONS:56 records it correctly ("Redeemer payload (input_index,
  output_index) unbound"). Read as "tag-only [for this translation's dispatch]", it is
  accurate; substance fully disclosed, so this is phrasing only. If the revise lane touches
  nothing but the F-1 bullet, that is correct.
- **Controller actions after the revise round (A11/A12):** re-verify the artifact sha256 is
  unchanged, confirm the LIMITATIONS bullet landed, fill artifact:12 `% reviewer:` with this
  review's identity, set the coverage row (`accepted-pending-route` is then available:
  a6_confirmed true, route rejection logged and reproduced), and append the verdict to
  `review-log.jsonl`. Under this REVISE none of that may record acceptance yet. This artifact
  has now used **0 of its 2** revise rounds (rubric §4); the revise goes to a **new** lane
  with §9 attached, never back to `w1-cc-0061-cardalog`.

## 10. Checks I ran (this session, in order)

1. `ls` of the unit dir (8 files: 5 artifacts + 3 companions) and the campaign dir; `ls -la
   _build/install/default/bin/cardalog` (symlink → `cardalog_main.exe`, dated Sep 13 23:07 —
   pre-existing; **no build run**).
2. `shasum -a 256 <artifact> <corpus multisig.ak>` → `2c8eacaa…4fa0` and `45810b16…7667` —
   both match the ask, the header, SOURCE.md:9, LIMITATIONS:59 and `catalogue-map.jsonl`.
3. Read **in full**: `REVIEW-RUBRIC.md`; `multisig.ak` (41 lines); `types.ak` (25);
   `utils.ak` (98); `validation.ak` (223); the artifact (130 lines); `SOURCE.md`;
   `LIMITATIONS.md`; `VERIFICATION.md`; `sections/cardalog.md` (CLG-01…CLG-19);
   `test/family/locked_fc01/family_vesting_claim.clog` (20); `HARNESS.md:40-80`;
   `WORK-ORDER-TEMPLATE.md:95-126`; FC05 `dispatch.clog` (24); FC04 `port.clog` (5);
   pilot-r1 CU-017-cardalog `REVIEW.md` (233 lines) and CU-019-cardalog `REVIEW.md` F-1
   section (calibration precedent only — no W1 sibling review dossier was read; the
   translator's self-report was never requested or reconstructed).
4. **The gate the ask names:** `_build/install/default/bin/cardalog check
   examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.clog`
   from `/Users/angerman/Projects/zw3rk/cabol` → **exit 1**, diagnostic byte-identical to
   VERIFICATION.md:28 (§7 transcript).
5. Baseline comparison: `… cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `1:33-1:33: invalid character '['` (= HARNESS.md:74 baseline).
6. Authority text: python tag-strip of `PHASE8-DESIGN-ACTIONS.html`; extracted and read the
   LD-D1 CardaLog LOCKED block ("a solution accepts; no solution rejects"), LD-D2 ("Unknown,
   duplicate, unused, or contradictory bounds are located errors"), LD-D3 (directive forms;
   "A signer test … in and semidet"; "A contract does not repeat them"), LD-D4/FAM-2
   (CardaLog `pkh/1` row).
7. Published vocabulary: `sed -n '18,40p' src/cardalog/syntax.mli` → `type_name = Integer |
   String | Named`, `mode = In | Out`, `determinism = Det | Semidet | Multi | Nondet`.
8. Mechanical attribution: python on the artifact — line 98 = `:- module(…` and character at
   column 44 = `[`; `awk 'NR==98' … | cut -c44` → `[`.
9. Banned-form sweep (code lines, `%` lines stripped): `! -> ; findall forall once( bagof
   setof \+ not( assert retract call( =.. /* #` → no matches; foreign-spelling sweep (`PIC`,
   `DIM`, `PaymentKeyHash(`, `USAGE`, `program(`/`params(`/`:- import|include|uses|purpose`)
   → no matches; comment-form sweep on non-`%` lines (`/*`, `#`, `//`) → no matches.
10. Byte hygiene: `LC_ALL=C grep -c '[^ -~]'` → 0; tab count → 0; CR count → 0; `grep -n " $"`
    → none; `tail -c 1 | xxd` → `0a`; `wc -l -c` → 130 / 7307. LIMITATIONS:59's four
    self-check claims all re-verified true.
11. Header-token censuses over all 34 `.clog`: `% date:` → 34× `2026-09-22`; `% lane:` → 10×
    `pilot-cc-NNNN-cardalog` + 24× `w1-cc-NNNN-cardalog`; `% reviewer:` → 24 bare `queued`,
    9 `queued (a senior review is pending; you never self-accept)` (incl. this artifact), 1
    `queued (a senior review is pending)`; annotated-reviewer file list captured.
12. Git timeline (read-only): `git log --format='%h %ad %s' --date=iso` for `e7d9a30f7`
    (2026-09-23 09:12 +0900, license rulings/promotions), `d22c4a3d6` (09:36, W1 selection),
    `6697c680e` (13:03, W1 authoring); `git log --diff-filter=A` first-commit dates: pilot
    CU-005 `.clog` → `be17e1b92` 2026-09-22 23:17 +0900; CU-061 `.clog` → `6697c680e`
    2026-09-23 13:03 +0900.
13. Ledgers, read-only: `catalogue-map.jsonl` CC-0061 row (full JSON: repo/commit/path,
    sha256, license Apache-2.0, `reason` with the license-gate history and "PROMOTED
    2026-09-23: explicit user license decision"); `campaign.lock.json` (base commit,
    `recorded: 2026-09-22`); `coverage.jsonl` (170 rows; `grep CU-061` → no match — W1 rows
    not yet written; schema inspected via the CU-041/CU-005 rows); `W1-selection.md:70-78`
    (row 19 = CC-0061, Apache-2.0, promoted).
14. Source-side verification: `grep -in "validity|interval|valid_from|valid_to"` over all
    four source files → no matches (artifact:84 claim true); `.corpus-provenance.json` read
    (commit_sha match, `license_files: []`); `aiken.toml:5` `license = "Apache-2.0"`,
    `aiken.toml:19` + `aiken.lock:10-12` design-patterns v1.2.0 pin; `find <corpus root>
    -iname "*design*patterns*"` → only `licenses/` records (not vendored); snapshot `ls |
    grep -i licen` → empty.
15. Canonical/precedent greps: `minting_script` over all `.clog` repo-wide (zero non-campaign
    hits; campaign hits all `%` comments — CU-084:33, CU-001:47, CU-086:34, CU-201:27, this
    artifact:47); `member(` in FC01 `claim.clog:8` / FC07 `port.clog:8`; precedent structure
    reads of CU-037 `.clog` (:26,74,92-119), CU-025 `.clog` (:45-52,69,80-94), CU-019
    `.clog` (:27,43-44,51-55,70-95), CU-017 `.clog` (:34-57), CU-005 `.clog` (:8,21-25,66);
    `grep "directive|supplemental|CLG-12|not fixture|fixture-attested"` over CU-061 artifact
    + LIMITATIONS.md → **no matches** (F-1 evidence); CU-005 LIMITATIONS:50 and CU-017
    LIMITATIONS:40 / CU-019 LIMITATIONS:55 model notes located.
16. `mkdir -p` this dossier; wrote `REVIEW.md` and `SHA256SUMS` (the only two files I created).

## 11. What I did NOT check

- **No build, no freshness proof of the binary.** The ask forbids `dune build`/`make`; I used
  the installed symlink as-is and did not verify `_build/default/src/cardalog/cardalog_main.exe`
  is byte-current with `src/cardalog/` at HEAD. The executable ran and produced the located
  diagnostic, so no stale-binary finding arises; a fresh build could in principle diagnose
  differently (recorded as a caveat, same as pilot practice).
- **No semantic evaluation.** `cardalog plan/compile/eval` were not run (they cannot get past
  the same parse error, §7); the reject-all behaviour (∅ acceptance) is derived from the
  absence of clauses + LD-D1, not from execution.
- **`singular_utxo_indexer` implementation not read** — not vendored (F-5). Its contract was
  taken from call sites only; immaterial to a clauseless artifact.
- **Constr tag order not verified against a compiled blueprint.** Sign 0 / Update 1 / Remove 2
  follows Aiken declaration order (`types.ak:20-24`); no `aiken build` output exists in the
  snapshot. Corpus code was never executed.
- **`multisig_datum_v1`'s real shape is unknowable at base** (CLG-15 last row): the would-be
  head at artifact:126-129 (comment-only) presumes constructor name/arity/field order from
  `types.ak:7-13`; no checker validated it, and nothing in the executable file depends on it.
- **The other four CU-061 artifacts** (`.abas`, `.cabol`, `.karda`, `.pascard`) were **not
  reviewed** — out of scope; I read their LIMITATIONS sections only where they bear on this
  artifact's claims (lane-token flag, design-patterns disclosure). They have their own
  reviewers; nothing here is a verdict on them.
- **W1 sibling review dossiers** under `reviews/w1-r1/` were not read (listing only, to fix
  my dossier's naming convention) — to keep this verdict independent.
- **No ledger audit beyond the read-only glances in §10** (no `units.jsonl` /
  `review-log.jsonl` / `STATUS.md` reads were needed for this unit's claims); the T-13
  mechanical gate script was not run (none is committed for the header check; pilot reviews
  record the same absence).
- **Not audited:** `lode/language-family/locked-surface-migration-2026-09-14/` (including the
  pre-existing working-tree modification to its `migration-ledger.json`),
  `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md` — untouched and unread.
- **The translator's self-report** was not requested, reconstructed or read (bias control,
  plan §9).

## 12. Verdict

**REVISE**, `a6_confirmed: true` (route evidence only — no acceptance). Blocking: **F-1**
(CLG-12's mandated LIMITATIONS note for the LD-D3 directive forms is missing; exact one-bullet
correction in §9; the artifact must stay byte-identical). Controller-side, not lane
corrections: **F-2** (lane-token convention vs CLG-19(2)), **F-3** (header date token vs
SOURCE.md translation date, systemic across W1), **F-4** (reviewer-field annotation).
Observations with no verdict impact: **F-5** (design-patterns dependency not vendored),
**F-6** ("tag-only" phrasing). Classes 1, 3, 4 and 6 pass; class 2 passes on every form and
fails only on the documentation condition; class 5 passes on every substantive value.
Fidelity posture upheld: CLG-17(b) reject-all with the strictly-stronger net relation is the
correct ladder rung for this source on this surface. Revise round 1 of a maximum 2 (rubric §4).
