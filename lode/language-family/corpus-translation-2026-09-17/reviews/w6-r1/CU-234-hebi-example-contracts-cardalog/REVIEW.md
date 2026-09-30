# Senior review — CU-234-hebi-example-contracts × cardalog (W6 round 1)

- **Verdict: ACCEPT** (accepted-pending-route per A6 — route rejects the locked surface)
- **a6_confirmed: true**
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
  Date 2026-09-30. Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
  (verified present: `git log --oneline -1 2c2700dcc…` → `2c2700dcc review(stage0):
  accept finite R4 exit correction`). Reviewer is not the author lane; the
  translator self-report was not available to me (bias control honored — the
  SOURCE.md/LIMITATIONS.md controller assemblies were audited, credited as proof
  for nothing).

## Artifact

`examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.clog`
— sha256 `1a52e229e1c03facafb774fa07bd91b87e00a694cdd862aa3c907fd830152317`
(reproduced this session, matches the ask).

Corpus source of record: `repositories/OpShin/hebi/c598196f2d20/examples/smart_contracts/marketplace.py`
— sha256 `ebaae625d64a05462eab193a6cfc6c2dac5156aa6e67779dc6625b4c300b4ebe`
(reproduced this session, matches the row pin). Read in full; never executed.

## Six rubric classes

### 1. Fidelity (blocking) — no findings

Every policy-bearing element of the source traced (source line numbers verified
against my full read of marketplace.py):

| Source | Artifact | Status |
|---|---|---|
| Listing datum fields price int :7, vendor Address :9, owner PubKeyHash :11 | head pattern `just(listing_datum(_Price, _Vendor, _Owner)))` (.clog:135), positional order preserved | traced |
| Listing Constr 0 — dataclass pins no CONSTR_ID → compiler default | banner .clog:19-21 cites `hebi/type_inference.py:637,645`; verified: line 637 is `self.constructor = 0`, line 645 `return Record(f.name, f.constructor, …)` | traced, citation accurate |
| Buy = CONSTR_ID 0 (:17), Unlist = CONSTR_ID 1 (:23) | `buy_tag(0).` / `unlist_tag(1).` (.clog:120-121), exact literals, source tag order | traced |
| `isinstance(purpose, Spending)` :58 + `"Wrong script purpose"` else :68-69 | `spending_script(_TxOutRef, …)` head; non-Spending purpose = head mismatch = ordinary clause failure (banner .clog:26-29, 72) | traced |
| `resolve_spent_utxo` :59 (prelude.py:60-62) | `_TxOutRef` named ignore, schema-checked (banner .clog:37-40); prelude.py:60-62 read — it is exactly the `[txi.resolved for txi in txins if txi.out_ref == p.tx_out_ref][0]` selector | traced |
| `check_single_utxo_spent` :39-48, applied :61 | no clause encodes it; recorded gap in LIMITATIONS (cardalog §, CLG-15) and banner .clog:42-47 | recorded, not silent |
| `check_paid` :29-36, applied :63 | no clause encodes it; recorded gap (CLG-15) and banner .clog:49-56 | recorded, not silent |
| `check_owner_signed` :51-52, applied :65 | `tx_signer(TxInfo, Owner)` (.clog:148) — the expressible leg, faithfully stated | traced |
| `"Wrong redeemer"` else :66-67 | only tags 0/1 exist as facts; any other redeemer selects no clause and both clauses fail (banner .clog:68-72) | traced |
| assert message strings | dropped with their checks; recorded in LIMITATIONS cardalog § | recorded |
| Net acceptance relation | "weaker than the source — strict superset on both legs" (LIMITATIONS + banner .clog:74-79); independently re-derived by me: Buy = source − payment − single-UTxO; Unlist = source − single-UTxO ⇒ strict superset on both legs. Accurate (CLG-17 sentence present). | verified accurate |

Purpose preserved: spending; header `purpose: spending` and the
`spending_script/2` head agree with the source's Spending test.

Hebi-vs-opshin deltas correctly re-grounded: I diffed the pinned hebi source
against the opshin twin at
`repositories/OpShin/opshin/870817746fec/examples/smart_contracts/marketplace.py`.
The diff shows exactly the deltas the banner claims: hebi has no
`check_integrity` import or calls; hebi's validator takes typed
`datum: Listing, redeemer: ListingAction` parameters (opshin uses
`own_datum_unsafe` + `check_integrity`); hebi reads `context.tx_info`
(opshin `context.transaction`); hebi's purpose test is an if/else whose else is
`"Wrong script purpose"` (opshin asserts isinstance upfront). Each maps to the
same artifact shape, and the banner re-grounds each mapping to the hebi facts
(typed-parameter datum decode as the structural gate; prelude/type_inference
cites).

### 2. Surface legality (blocking) — no findings

- Directive skeleton (.clog:97-103) is the locked fixture's skeleton
  (`test/family/locked_fc01/family_vesting_claim.clog:1-7`) modulo names:
  `module/2` first with the unit's lowercase snake identifier
  `cu234_hebi_example_contracts` (CLG-02), `use_module(cardano_plutus_v3)`,
  `use_module(listing_datum_v1)`, `plutus(v3)`, `export_validator(marketplace/1)`,
  `traversal_bound(tx_signer/2, signatories_of(1))` — byte-identical to the
  fixture's bound spelling. No invented directives.
- Entry + head form (.clog:130-148) is the fixture's CLG-03/CLG-04 shape:
  `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(…)))`.
- Tag facts/selectors (.clog:107-124) are the FC05 dispatch idiom
  (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`,
  read this session) with the LD-D3 authority-sanctioned Prolog-shaped
  directives — the CLG-12 DO forms verbatim (`:- predicate/1`,
  `:- argument/4` with `in`/`out` modes, `:- determinism/2` with `semidet`),
  not Mercury `pred … is …` syntax. Imported relations (tx_signer/2,
  tx_redeemer_constr/1) are not re-declared locally, per CLG-12.
- Forbidden/foreign-construct scan (command below): zero hits in code; the only
  matches were `%` comment lines. No `->`, `;`, cut, `once`, `findall`,
  `forall`, negation, `assert/call/=/..`, no `#` or `/*` markers, no cross-language
  leakage (no `PaymentKeyHash(`, `PIC`, `PERFORM`).
- `listing_datum_v1` not a resolvable product at the base commit: exactly the
  CLG-15 table's A6 `accepted-pending-route` row; recorded in LIMITATIONS
  cardalog §.

### 3. Idiomaticity (quality) — no findings; two non-blocking observations

The artifact reads like the locked fixture plus the FC05 idiom; naming per
CLG-14 (`cu234_hebi_example_contracts`, `selected_buy/selected_unlist`
markers, meaningful uppercase variables). I diffed the code against the
accepted same-contract twin CU-105
(`CU-105-opshin-example-marketplace.clog`): **byte-identical except the module
name line** — maximal precedent consistency for a same-shape source.

Observations (no rubric class violated; recorded for the controller):

1. **Lane id form.** `wave-cu-234-hebi-example-contracts-cardalog` follows
   CLG-19(2) (`wave-<unit-slug>-cardalog`) to the letter. W6 siblings CU-231
   and CU-232 use the short `w6-cu-NNN-cardalog` form instead (repo grep
   below); CU-233 matches CU-234's form. The wave is internally split — on the
   siblings' side of the written authority, not this artifact's. The cabol
   sibling's LIMITATIONS already notes "controller may normalize".
2. **No V2/V3 boundary note.** The source is authored against
   `hebi.ledger.api_v2` (verified: `hebi/prelude.py:2`
   `from hebi.ledger.api_v2 import *`), while the locked surface spells only
   `plutus(v3)`. The cardalog banner/LIMITATIONS does not record this
   boundary adaptation — but accepted CU-105 (whose opshin source is the same
   V2-era shape) made the identical omission, the locked surface offers no V2
   spelling to choose, and the policy reads used (Spending TxOutRef,
   signatories) coincide across both shapes. Precedent-consistent; the cabol
   sibling's LIMITATIONS does disclose it, so the controller may wish to mirror
   that sentence here for unit-internal symmetry. Not a deviation from any
   accepted precedent, hence not an idiomaticity finding.

### 4. Honesty (blocking) — no findings

Every testable claim in the cardalog sections of SOURCE.md/LIMITATIONS.md was
audited; none credited as proof, all re-derived:

- "shasum -a 256 output equals the ask's value" — reproduced (see checks).
- `hebi/prelude.py:60-62` for resolve_spent_utxo — read; accurate.
- `hebi/type_inference.py:637,645,673` — read; 637 `self.constructor = 0`,
  645 the Record build, 673 `self.constructor = node.value.value` — accurate.
- "no check_integrity exists in the pinned hebi tree (grep)" — reproduced,
  zero matches.
- "corpus manifest maps this path/sha256 to CC-0234 alone (CF-0013323)" —
  verified in `manifest/contract-files.jsonl:13323`: file CF-0013323, repo
  OpShin/hebi, commit c598196f2d20…, path examples/smart_contracts/marketplace.py,
  sha256 ebaae625…, `contract_ids: ["CC-0234"]`.
- Gap recordings match the artifact's actual omissions (checked clause by
  clause); the net-relation sentence is accurate (re-derived above); the lane
  honestly states it ran no parse route and left the reviewer token `queued`.
- SOURCE.md cardalog: "Purpose (header): spending" — matches the artifact
  header and the source. No overstated fidelity, no fabricated verification
  data.

### 5. License/provenance (blocking) — no findings

Header (.clog:1-13) carries every A1 field: unit-id, corpus-row CC-0234,
source-repo OpShin/hebi, pinned commit, source-path, source-sha256 (verified
byte-exact), license MIT (matches the row; no GPL/AGPL hygiene issue),
purpose, base-commit, date 2026-09-30, lane id, reviewer `queued` — correct
for a first-round artifact per CLG-19(1) and the ask (queued-plus-reviewer-id
is only for artifacts already through an earlier round). SOURCE.md mirrors the
block. Lane claims "provenance verified by lane: yes" — consistent with my
independent reproduction.

### 6. Parse evidence (blocking) — no findings; A6 confirmed

VERIFICATION.md (cardalog §) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`cardalog check: CLOG-LC2-E-PARSE: …clog:97:41-97:41: invali` (truncated).

I reproduced it myself (command below): exit 1,
`cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.clog:97:41-97:41: invalid character '['`.

Line 97 col 41 is the `[` of the `module/2` export list — the identical
rejection class the style guide records for the locked fixture itself
(CLG read-first item 1, HARNESS.md baseline 2026-09-22: fixture rejected at
`1:33` with `invalid character '['`). The rejection therefore stems from a
locked-surface sanctioned form, not an unsanctioned construct.

**A6 determination:** every locked-surface form the artifact uses is
authority-sanctioned (fixture skeleton/head/ignore/traversal-bound forms;
LD-D3 directive supplemental forms; FC05/FC06 tag-dispatch idiom; CLG-15's
named pending-route conditions all recorded), AND the parse failure is
reproduced and logged (by me this session, and recorded in VERIFICATION.md).
→ `a6_confirmed: true`; the artifact is `accepted-pending-route`.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact.clog> <corpus marketplace.py>` — artifact
   `1a52e229…52317` (matches ask), source `ebaae625…4ebe` (matches row pin).
2. `_build/install/default/bin/cardalog check <artifact.clog>` — exit 1,
   diagnostic `…clog:97:41-97:41: invalid character '['` (full text above;
   identical to VERIFICATION.md's recorded diagnostic).
3. `grep -rn "check_integrity" repositories/OpShin/hebi/c598196f2d20/` — zero matches.
4. Read `hebi/prelude.py:55-70` (resolve_spent_utxo at 60-62) and
   `hebi/type_inference.py:630-650,668-678` (constructor default 0 at 637;
   Record build at 645; CONSTR_ID assignment at 673); `hebi/prelude.py:2`
   (api_v2 import).
5. `diff <opshin 870817746fec marketplace.py> <hebi c598196f2d20 marketplace.py>`
   — confirms every hebi-specific banner claim (no check_integrity; typed
   validator parameters; context.tx_info; if/else purpose shape).
6. `diff <CU-105 .clog> <CU-234 .clog>` — code identical except the module
   name line; deltas are banner-only and hebi-specific.
7. `grep -h "^% lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog`
   — lane-id census (W6 split: CU-231/232 short form, CU-233/234 CLG-19(2)
   `wave-<unit-slug>-cardalog` form).
8. Forbidden/foreign-construct grep on the artifact (`->`, `;`, `!`, `once(`,
   `findall`, `forall`, `not(`, `\+`, `assert(`, `retract(`, `call(`, `=..`,
   `PaymentKeyHash(`, `PIC `, `PERFORM`, `#`, `/*`) — code clean; only `%`
   comment lines matched.
9. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` —
   `a806be07…22ff5`, matches the style guide pin.
10. `git log --oneline -1 2c2700dcc…` — base commit present.
11. Read `manifest/contract-files.jsonl:13323` (CF-0013323 → CC-0234 mapping).
12. Read in full: the corpus source, the artifact, REVIEW-RUBRIC.md,
    sections/cardalog.md (all rules CLG-01..CLG-19), the locked fixture,
    FC05 dispatch.clog, CU-105 cardalog (precedent), and the unit's
    SOURCE.md / LIMITATIONS.md / VERIFICATION.md.

## What I did NOT check

- No `dune build` / `make` (forbidden by the ask); not needed — the cardalog
  binary at `_build/install/default/bin/cardalog` existed and ran.
- The other four language artifacts of the unit (out of scope: one artifact
  per review; each gets its own reviewer).
- The campaign ledgers (campaign.lock.json, coverage.jsonl, review-log.jsonl,
  units.jsonl, STATUS.md) — neither read nor written; controller-owned. My
  only writes are this REVIEW.md and SHA256SUMS in this dossier.
- No locked-surface-speaking route exists at the base commit, so the
  artifact's forms cannot be exercised beyond the pre-lock rejection — that
  is the A6 pending-route condition itself, not an unrun check.
- Author/reviewer instance separation is a controller process fact I cannot
  verify from the repo.
- `hebi/type_inference.py` was read at the cited spans only, not in full.
