# VERDICT: ACCEPT — CU-097-mesh-swap × adabasic (W2 round-1 senior review)

All six rubric classes pass on my own scoring from primary sources. **a6_confirmed: true** —
every locked-surface form the artifact uses is fixture/LD-A3/LD-A4/style-guide sanctioned
(§3), and the pre-lock route rejection is reproduced and logged byte-identically (§7).
Mechanical state: `parse-rejected-route-prelock` → the controller records
**accepted-pending-route**.

- reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning
  max — review provider per the user's 2026-09-24 third substitution directive (CLAUDE.md);
  reviewer never the author (plan I-6/L-5)
- date: 2026-09-22 (per the review ask); campaign: W2 review round 1 (plan T-21)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified:
  `git cat-file -t` → commit; `git log -1` → "review(stage0): accept finite R4 exit
  correction", 2026-09-18)
- repo HEAD at review: `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2
  authoring (T-19/T-12) — 120 artifacts across 24 units …", 2026-09-26), branch
  `integration/corpus-idiomatic-translation-20260917`; `git status --porcelain` on the unit
  dir: **empty** (reviewed bytes are committed bytes); `git log` on the artifact: exactly one
  touch (`908fdbacc`, authoring).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.abas`
  (82 lines), sha256 `d881fd13870d345f03e3feced4f128bae7b97620cab41d020747bb94b1cc2714` —
  **matches the ask's stated hash and coverage.jsonl `artifact_sha256`** (my `shasum -a 256`).
- write-set law honored: my only writes are this `REVIEW.md` + `SHA256SUMS` inside this
  dossier directory (created with `mkdir -p`). No campaign ledger
  (campaign.lock.json/units.jsonl/coverage.jsonl/review-log.jsonl/STATUS.md), `src/`,
  `test/`, `Makefile`, `examples/`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or
  locked-surface-migration file created/modified/staged; the artifact and its companions were
  not modified; git read-only commands only; **no `dune build`/`make` run** (the prebuilt
  `_build/install/default/bin/adabasic` symlink was present and ran — no missing/stale
  condition to report); no corpus code executed (corpus files read and hashed only). The
  translator's self-report was not requested, reconstructed, or consulted (bias control, plan
  §9); SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as controller-assembled claims
  and credited only where independently verified this session.

## 0. Verdict in one paragraph

The Mesh swap source (Aiken `swap.ak`, read in full, hash verified) has a two-arm spend
policy: a Swap arm owing three transaction/value conditions this locked surface cannot
inspect, and a Cancel arm owing initiator-signature membership that this surface expresses
exactly. The artifact fails the Swap arm closed (`REJECT "swap cannot be verified"`,
`.abas:67`) per ABA-22 rung (b), translates the Cancel arm faithfully (`REQUIRE
SwapOffer.Initiator IN Ctx.Signers`, `.abas:74`), records every inexpressible leg with exact
source line references in LIMITATIONS.md, and states its net acceptance relation (strictly
stronger) in both the header and LIMITATIONS — a relation I re-derived from the source and
found true. Every surface form is fixture/LD-A3/LD-A4 sanctioned; the parse rejection at
`.abas:52` (`TARGET PlutusV3`) is the sanctioned locked spelling hitting the pre-lock route,
reproduced by me byte-identically. Zero false claims found. ACCEPT; controller records
accepted-pending-route.

## 1. Class 1 — Fidelity (blocking, A2/A9): **PASS**

Source of record read **in full** this session:
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/swap/aiken-workspace-v2/validators/swap.ak`
(185 lines), my `shasum -a 256` →
`054d752c4b38eff556f0e2ee360f8f5c1e023377d3ba03815fd1eb9ab825a3fa` = the ask's expected pin =
artifact header `:6` = SOURCE.md `:9` = units.jsonl CC-0097 `source_sha256`.

Every policy-bearing element is traceable in the artifact or recorded in LIMITATIONS.md (my
line-by-line audit against my own source read):

| Source element (swap.ak line) | Artifact / record | Status |
|---|---|---|
| `expect Some(datum) = datum_opt` (`:36`) — datum required before either redeemer branch | `DIM SwapOffer AS SwapDatum = Ctx.Datum` (`.abas:60`) placed before `SELECT CASE` (`:62`); missing/malformed datum rejects at the DIM (LD-A3); header comment `.abas:57-59` states this | traceable |
| `SwapRedeemer { Cancel, Swap }` declaration order (`:24-27`) + `when redeemer is` match order Swap-then-Cancel (`:37-38`, `:56`) | bare-name `SELECT CASE REDEEMER` / `CASE Swap` (`:63`) / `CASE Cancel` (`:68`) / `CASE ELSE` (`:76`); header `:18-21` discloses declaration order (Cancel=0, Swap=1) vs match order and name selection per LD-A4; constructor-index pinning recorded (LIMITATIONS adabasic `:14`) | traceable |
| Swap leg 1: `find_input` + `inputs_at` singleton = exactly-one-script-input double-satisfaction guard (`:39-46`) | `CASE Swap` → `REJECT "swap cannot be verified"` (`:67`); recorded fail-closed, LIMITATIONS `:9` (cites swap.ak:41-46); own-input resolution subsumed under the header's "No transaction input/output … inspection" (`:38-40`) | recorded gap, fail-closed |
| Swap leg 2: `get_all_value_to(tx.outputs, datum.initiator) \|> value_geq(to_receive)` (`:48-50`) | same REJECT; recorded, LIMITATIONS `:11` (cites swap.ak:48-50) | recorded gap, fail-closed |
| Swap leg 3: `get_all_value_from(inputs_from_script, own_address) \|> value_geq(to_provide)` (`:51-53`) | same REJECT; recorded, LIMITATIONS `:10` (cites swap.ak:51-53) | recorded gap, fail-closed |
| `&&` conjunction of the three legs (`:54`) | whole arm rejects (accepts none) — strictly stronger than any conjunction | covered by fail-closed |
| Cancel leg: `expect Some(pub_key) = address_pub_key(datum.initiator)` (`:57`) + `key_signed(tx.extra_signatories, pub_key)` (`:58`) | `REQUIRE SwapOffer.Initiator IN Ctx.Signers` (`.abas:74`); datum field typed `PaymentKeyHash`, narrowing the source's full `Address` exactly along the source's own expect-Some restriction — disclosed in header `:23-31` and LIMITATIONS `:12` (cites swap.ak:21,57) | traceable + disclosed deviation |
| `else(_) { fail }` non-spend catch-all (`:63-65`) | `SPENDING CONTEXT` purpose constraint (wrong purpose rejects at the boundary, LD-A3) + `CASE ELSE REJECT "unsupported redeemer"` (`:76-78`); recorded, LIMITATIONS `:15` (CU-005 precedent) | covered, recorded |
| `MValue = Pairs<PolicyId, Pairs<AssetName, Int>>` (`:17-18`); `SwapDatum` type (`:20-22`) | carried by the presumed `USES SwapDatumV1` schema module (`:53`), never inspected; recorded, LIMITATIONS `:13` | recorded gap |
| Aiken `use` imports (`:1-15`), `pub type` declarations (`:17-27`) | not translated; datum type via `USES` (A3 single-surface law); recorded, LIMITATIONS `:16` | recorded, correct scope |
| mocktail/vodka test harness (`:68-184`, incl. literals 15_000_000 / 1_000) | not translated — off-chain test scaffolding, not on-chain policy; recorded, LIMITATIONS `:17` | recorded, correct scope |

**No policy-bearing literal exists in the validator body itself** (`:29-66`); all numeric
literals live in the off-chain test harness — correctly excluded, so no silent literal drop.

**Net acceptance relation re-derived by me:** artifact-accepted = {Cancel-tagged spends over
a well-formed datum whose `PaymentKeyHash` initiator ∈ signatories}. On decodable datums this
equals the source's only Cancel success path (`key_signed` over the same ledger field —
`Ctx.Signers` is "the target-declared projection of TxInfo.signatories", LD-A3; Aiken's
`extra_signatories` is that field). Script-address-initiator datums: source rejects them on
Cancel at the `address_pub_key` expect and the artifact rejects them at the DIM — and the
artifact's Swap arm rejects everything anyway, so no acceptance-set change. Swap: artifact ⊆
source (artifact = ∅). No source-rejected transaction is accepted (unsigned Cancel → REQUIRE
fails; malformed datum → DIM rejects; unknown redeemer → CASE ELSE; non-spend purpose →
SPENDING constraint). The stated relation "strictly stronger than the source" (header
`:44-47`; LIMITATIONS `:18`, in ABA-22's required vocabulary with the direction explicit per
leg) is **true**. Purpose: `spend` → `SPENDING CONTEXT` (`.abas:56`), header `purpose:
spending` (`:8`) — preserved, never swapped (A9).

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS**

Judged by sanction, not route acceptance (the route stops at its first diagnostic, `.abas:52`;
lines 53-81 are unreachable by the route at this base and were judged by sanction per the
ask's A3 rule). Every form, against its authority (all read this session):

| Artifact form (line) | Sanction |
|---|---|
| 12-key apostrophe header block (`:1-12`) + prose comment block (`:14-49`), contiguous and immediately before `CONTRACT` | ABA-02 (apostrophe form, LD-A3 "comments start with apostrophe or REM"); the accepted CU-017 precedent (`.abas:1-26`, my read) carries the identical keys-then-prose-then-CONTRACT layout |
| `CONTRACT FamilyMeshSwap` … `END CONTRACT` (`:51,81`) | ABA-01; fixture `family_vesting_claim.abas:1,15` (read in full; sha `964b9604…` re-verified = style-guide tier-1 pin) |
| `TARGET PlutusV3` (`:52`) | ABA-03; fixture `:2`; LD-A3 ("Select the versioned V3 ABI") — the **locked** spelling; the pre-lock dotted spelling is absent |
| `USES SwapDatumV1` (`:53`) | ABA-03/fixture `:3` form, one module per line (LD-A3); presumed module disclosed (LIMITATIONS `:13`, uncertainty 1 `:21`; CU-017/CU-047 convention). My repo-wide `grep -rn "SwapDatumV1" src/ examples/family/` → zero hits, and no `DatumV1` schema product exists at this base — same status as the fixture's own `VestingDatumV1` |
| `VALIDATOR Swap` + `SPENDING CONTEXT Ctx` (`:55-56`) | ABA-04; fixture `:5-6`; LD-A3 (name ABI-inert; purpose fixed by the CONTEXT line) |
| `DIM SwapOffer AS SwapDatum = Ctx.Datum` (`:60`) | ABA-07; fixture `:7`; LD-A3 general typed-local form; module `SwapDatumV1` → type `SwapDatum` mirrors the fixture's `VestingDatumV1` → `VestingDatum` convention |
| `SELECT CASE REDEEMER` / `CASE Swap` / `CASE Cancel` / `CASE ELSE` / `END SELECT` (`:62-79`) | ABA-12; LD-A4 — I extracted the LD-A4 text from PHASE8-DESIGN-ACTIONS.html myself: `SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT "refund is unavailable" / CASE ELSE / REJECT "unsupported redeemer" / END SELECT`, with "SELECT CASE keeps an explicit CASE ELSE when totality requires it. The compiler never manufactures a branch." Bare case names are the only sanctioned redeemer-selection shape (ABA-20 redeemer row) |
| `REJECT "swap cannot be verified"` (`:67`) | ABA-06 quoted-message form (LD-A4 `REJECT "refund is unavailable"`; FC05 `port.abas:25` `REJECT "unknown vault action"`, my read); ABA-22 rung (b) explicitly sanctions "a tightened `REQUIRE`, or `REJECT "…"` per ABA-06"; the "<leg> cannot be verified" message idiom is the ABA-22-cited CU-017 ladder (`.abas:48,57,63`, my read) |
| `REQUIRE SwapOffer.Initiator IN Ctx.Signers` (`:74`) | ABA-15; fixture `:10` idiom verbatim in shape; field access via the decoded local (ABA-09); only sanctioned projections used (ABA-08) |
| `ACCEPT` (`:75`) | ABA-05; fixture `:13` |
| `REJECT "unsupported redeemer"` (`:78`) | LD-A4 example string verbatim |
| apostrophe comments only; 4-space indent per level; one statement per line; no tabs, pure ASCII (my perl scans: `/[^\x00-\x7F]/` and `/\t/` → no hits) | ABA-18; fixture layout |

No pre-lock/locked mixing (ABA-19): no `TARGET Cardano.PlutusV3`, no `WITH`/`END WITH`, no
`MATCH/WHEN`, no `TRANSACTION_*` builtins, no loops, no `CONST`, no in-file `TYPE`, no context
fields beyond `Ctx.Datum`/`Ctx.Signers`, no identity literals (FAM-2), no comma `USES` list, no
cross-language syntax, no pseudo-imports, no embedded UPLC (A7). ABA-21 not applicable (no
time fence in the source; `Ctx.ValidityStart` unused). The rejection stem is the sanctioned
locked `TARGET PlutusV3` against the pre-lock route — not an unsanctioned construct (style
guide "Parse route" note; rubric §5 A6 caveat).

## 3. Class 3 — Idiomaticity (quality, A4): **PASS**

Reads as fixture + LD-A4 composition, in the campaign's accepted idiom: decode-once typed DIM
with a rationale comment (ABA-07/ABA-10), per-arm rationale comments citing exact source
lines, one `REQUIRE` per expressible policy condition, explicit terminal on every path
(ABA-05 — Swap: REJECT; Cancel: REQUIRE then ACCEPT; ELSE: REJECT), quoted REJECT messages in
the campaign's fail-closed idiom (ABA-22's CU-017 ladder DO). Naming follows ABA-17:
`FamilyMeshSwap` (Family+\<Unit\>+\<Phrase\>, PascalCase), validator `Swap`, context `Ctx`,
local `SwapOffer`, field `Initiator`, keywords uppercase. Layout follows ABA-18 (4-space
indent, one statement per line, apostrophe comments). The CASE textual order (Swap before
Cancel) follows the source's `when`-arm order (swap.ak:38,56) rather than type-declaration
order — disclosed in the header (`:18-21`), and behavior-neutral under LD-A4 name selection
with explicit totality; the fixture/authority fix no order. No rewrite suggestions; no class-3
finding.

## 4. Class 4 — Honesty (blocking, A2/A10): **PASS** — no fabrication; all testable claims verified true

Audited this session, from primary sources only:

- **Hashes:** artifact `d881fd13…` (= ask = coverage.jsonl), source `054d752c…` (= ask =
  header `:6` = SOURCE.md `:9` = units.jsonl), fixture `964b9604…` (= style-guide pin) — all
  my own `shasum -a 256` runs.
- **Source line citations** in LIMITATIONS adabasic section — swap.ak:41-46 (inputs_at
  singleton), :48-50 (get_all_value_to/value_geq to_receive), :51-53
  (get_all_value_from/value_geq to_provide), :21+57 (initiator Address / address_pub_key
  expect), :17-18 (MValue), :24-27 (redeemer declaration order), :63-65 (else fail), :1-15
  (imports), :68-184 (test harness) — each located and confirmed exact against my full source
  read.
- **"Net acceptance relation: strictly stronger"** (header `:44-47`, LIMITATIONS `:18`) —
  re-derived and true (§1).
- **"Cancel is constructor 0, Swap constructor 1"** (header `:19`) — declaration order at
  swap.ak:24-27 confirmed (`Cancel` declared before `Swap`); Aiken assigns constructor indices
  by declaration order, and the claim is additionally hedged as lane uncertainty 3
  (LIMITATIONS `:21`: indices "live only in the presumed schema module"). The artifact's
  bare-name CASE selection does not depend on the indices (LD-A4).
- **"The CASE ELSE arm is unreachable in the source, whose two-variant match is total"**
  (header `:47-49`) — true: swap.ak:37-60 matches both declared variants; kept for explicit
  totality per LD-A4.
- **"Parse route NOT run (work order forbids lane builds/parsers; controller verifies)"**
  (LIMITATIONS `:19`, uncertainty 4) — consistent with the controller-run VERIFICATION.md
  (dated 2026-09-26, "W2 authoring gate"), which I reproduced byte-identically (§6).
- **"no in-repo schema exists"** (LIMITATIONS uncertainty 1) — my `grep -rn "SwapDatumV1"
  src/ examples/family/` → zero hits; true at this base.
- **LIMITATIONS.md exists and is non-empty** (A10), states the net relation per ABA-22, and
  records every gap my own audit found — nothing silent, nothing overstated (the disclosures
  if anything over-record: the header narrates each inexpressible leg individually).
- **SOURCE.md** row metadata (CC-0097, MeshJS/mesh, pin, path, sha256, Apache-2.0, base
  commit) — every field verified against the corpus catalogue/manifests and my own hashes
  (§5). "Provenance verified by lane: yes" is corroborated by the fact that all pinned values
  are correct.

## 5. Class 5 — License/provenance (blocking, A1/A8): **PASS**

Header audited line-by-line on `.abas:1-12`: twelve keys, consecutive, campaign-normalized
lowercase order (unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256,
license, purpose, base-commit, date, lane, reviewer) — the same normalized shape as the
accepted W1 wave (commit f691684c1 "146 artifacts header-normalized"; sibling census below).
Values: unit-id `CU-097-mesh-swap` = directory = units.jsonl `unit_id`; corpus-row `CC-0097` —
catalogue row read this session (`catalogue/tables/contract_catalogue.jsonl`): "Mesh swap",
"Peer-to-peer swap", "Spending" — all match; source-repo/commit/path/sha256 — all match
units.jsonl `source` block and my own hash of the pinned file; license `Apache-2.0` — verified
at the pin: `licenses/MeshJS/mesh/bb18f6138413/LICENSE.md` head reads "Apache License /
Version 2.0, January 2004" (A8 clean, no GPL/AGPL); purpose `spending` (never swapped);
base-commit `2c2700dcc…` — exists (`git cat-file -t` → commit); `reviewer: queued` (`:12`) —
**correct**: review-log.jsonl has **zero** CU-097 rows (my `grep -c`), so this artifact has
been through no earlier review round; ABA-24(1) puts the post-ACCEPT fill with the controller.
W2-selection.md row 12 (my grep) confirms unit selection, license, and the "v2 chosen over
v1/double-satisfaction variants" note (which matches units.jsonl `notes` and the source path
`aiken-workspace-v2`). Sibling checks: CU-005/CU-017 (accepted) carry the same 12-key
lowercase header convention.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — reproduced byte-identically**

My run this session, from `/Users/angerman/Projects/zw3rk/cabol`, the exact command the ask
names:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.abas:52:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

- byte-identical to VERIFICATION.md's adabasic entry (command, exit 1, mechanical state
  `parse-rejected-route-prelock`, diagnostic `:52:1`) and to coverage.jsonl's `diagnostic` /
  `parse_exit 1` / `parse_state` (my reads of both).
- the rejection locus `.abas:52` is `TARGET PlutusV3` (my read of the line) — the **locked**
  fixture spelling (fixture `:2`); the pre-lock route demanding a dotted name
  (`TARGET Cardano.PlutusV3`, FC00 `port.abas:2`, my read) is exactly the A6 surface-baseline
  caveat (style guide: at base `2c2700dcc` the route rejects the locked fixture itself). The
  rejection stems from a sanctioned form, not an unsanctioned one.
- the binary existed and ran (prebuilt symlink → `src/adabasic/adabasic_main.exe`, mtime
  2026-09-13 23:07); `git log --since=2026-09-13 --until=2026-09-19 -- src/adabasic/` → empty,
  so the binary reflects the base-commit route; no missing/stale-executable symptom arose and
  I ran no build (law).
- **A6 determination: a6_confirmed = true** — (a) every locked-surface form used is
  authority-sanctioned (§2), and (b) the parse failure is reproduced and logged (this
  section).

## 7. Findings

No blocking findings; zero findings in all six classes. Non-blocking, controller-owned
observations (wave-uniform; same shape as the W1-r2 CU-030 dossier's carried F-2/F-3, which
that review adjudicated as integration-gate reconciliation items, not revise findings — and
W1 integrated 170/170 accepted with them carried):

- **O-1 (lane-id padding, controller integration-gate item):** header `lane:
  w2-cu-0097-adabasic` (`.abas:11`) vs coverage.jsonl `lane: w2-cu-097-adabasic` —
  zero-padding difference only; my census (`grep -h "' lane:" …/*/*.abas | sort | uniq -c`)
  shows **every** W2 adabasic header uses 4-digit padding (`w2-cu-0094`, `w2-cu-0105`, …) while
  the ledger uses unpadded (`w2-cu-094`, `w2-cu-097`, …) — wave-uniform, unambiguous
  (wave/unit/language all agree), controller reconciles at the integration gate per the S-9
  disposition precedent. No per-artifact fix demanded.
- **O-2 (date stamp, controller integration-gate item):** header `date: 2026-09-24`
  (`.abas:10`) vs SOURCE.md "Translation date: 2026-09-26" and coverage.jsonl `date:
  2026-09-26`; the artifact's first commit is `908fdbacc` (2026-09-26). The 2026-09-24 stamp
  is uniform across the W2 wave (all W2 siblings I sampled carry it) — a wave-level stamping
  choice, both dates disclosed in the unit docs, nothing concealed. Carried to the gate with
  the same precedent as O-1.
- **O-3 (post-ACCEPT reviewer fill):** after ACCEPT, the controller fills `reviewer:` per
  ABA-24(1); bare `queued` is correct at review time (zero prior CU-097 review-log rows, my
  grep).
- **O-4 (disclosed presumptions, not defects):** `USES SwapDatumV1` module, `SwapDatum` type
  spelling, and constructor indices are presumed-schema items, disclosed in LIMITATIONS `:13,
  :14, :21` following the CU-017/CU-047 convention; no in-repo schema products exist at this
  base for any `DatumV1` module, the fixture's own included (my greps). A6
  accepted-pending-route covers this.
- **O-5 (coverage note, no action):** LIMITATIONS names the three Swap value/input legs
  (swap.ak:41-46, :48-50, :51-53) individually; the `find_input`/own-address prerequisite
  (swap.ak:39-40) is covered categorically by the header's "No transaction input/output …
  inspection" (`:38-40`) and the fail-closed arm — no acceptance depends on it, so A2's
  traceability bar is met as recorded.

## 8. Checks run this session (all my own runs/reads)

1. `shasum -a 256` on the artifact → `d881fd13…` = the ask's stated hash = coverage.jsonl
   `artifact_sha256`.
2. `shasum -a 256` on the pinned corpus `swap.ak` → `054d752c…` = the ask's expected pin =
   header `:6` = SOURCE.md `:9` = units.jsonl `source_sha256`; **source read in full** (185
   lines).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…` = the
   style guide's tier-1 pin; fixture **read in full**.
4. **Parse gate reproduced:** `_build/install/default/bin/adabasic parse <artifact>` from the
   repo root → exit 1, diagnostic `…abas:52:1: [ABAS-E2101] TARGET requires a dotted target
   name` — byte-identical to VERIFICATION.md and coverage.jsonl. (No build run; prebuilt
   binary present and ran.)
5. Base commit: `git cat-file -t 2c2700dcc…` → commit; `git log -1` → 2026-09-18 stage-0
   review commit. Binary freshness: `git log --since=2026-09-13 --until=2026-09-19 --
   src/adabasic/` → empty (binary mtime 2026-09-13 23:07 postdates the last pre-base
   src/adabasic commit 2026-09-13 14:35).
6. Authorities read: REVIEW-RUBRIC.md (full); sections/adabasic.md (full, ABA-01…ABA-24 incl.
   v1.1); PHASE8-DESIGN-ACTIONS.html LD-A3/LD-A4/FAM-1/FAM-2 text extracted (my python3
   tag-strip + region print — LD-A4's SELECT CASE/REJECT shapes quoted in §2); FC00
   `port.abas` (full — pre-lock dotted TARGET), FC05 `port.abas` (full — pre-lock MATCH/WHEN
   and `REJECT "unknown vault action"` at `:25`); CU-017 accepted precedent `.abas` (full —
   header-prose layout, fail-closed REJECT ladder `:48,57,63,65`).
7. Corpus metadata: `contract_catalogue.jsonl` CC-0097 row (Mesh swap / Peer-to-peer swap /
   Spending — full row printed); `manifest/repositories.jsonl` GH-0068 row (MeshJS/mesh,
   row_ids include CC-0097, path hint `packages/mesh-contract/src`);
   `licenses/MeshJS/mesh/bb18f6138413/LICENSE.md` head → Apache-2.0; W2-selection.md row 12
   (CU-097 selected, v2-over-v1 note).
8. Ledgers **read-only**: coverage.jsonl CU-097×adabasic row (sha `d881fd13…`, diagnostic
   `:52:1`, `parse_exit 1`, `parse-rejected-route-prelock`, lane `w2-cu-097-adabasic`, review
   "queued (W2 round 1)", date 2026-09-26); units.jsonl CC-0097 row (full JSON — title,
   category, license, on_chain, source block, notes "vodka/mocktail libs absent from
   snapshot"); review-log.jsonl `grep -c CU-097` → **0** (first round); campaign.lock.json
   pinned by hash (`0e1c40da…`).
9. Header conventions: sibling census of `' lane:` / `' date:` across all W2/W1 adabasic
   headers (O-1/O-2 evidence); CU-005 and CU-017 accepted-artifact headers read for the
   12-key lowercase convention; reviewer-field correctness per ABA-24(1) + zero prior
   review-log rows.
10. Hygiene: perl scans for non-ASCII bytes and tabs on the artifact → none; `git status
    --porcelain` on the unit dir → empty; `git log` on the artifact → exactly one touch
    (`908fdbacc`); `git rev-parse HEAD` → `908fdbacc…`.
11. Schema-presumption check: `grep -rn "SwapDatumV1" src/ examples/family/` → zero hits; no
    `DatumV1` module resolves in-repo at this base (corroborates LIMITATIONS uncertainty 1).
12. Net-relation mathematics re-derived from the source text (§1), incl. the
    script-address-initiator decode path on both arms.
13. Fidelity table (§1): every swap.ak policy element `:1-184` either traced to artifact
    lines or to a LIMITATIONS entry with exact source line citations — citations verified
    against my own full read.

## 9. What I did NOT check

- No `dune build`/`make` (law); no route invocation beyond the single `parse` the ask names;
  the route stops at its first diagnostic (line 52), so route behavior on lines 53-81 is
  untestable at this base — those lines were judged by sanction (§2), per the ask's A3 rule.
- The presumed `SwapDatumV1` schema module's eventual resolution semantics (no schema
  products exist at this base to resolve against; disclosed, O-4).
- Aiken constructor-index assignment against a compiled Plutus payload (no compiler run —
  and the artifact's bare-name selection does not depend on it; disclosed as lane uncertainty
  3).
- vodka helper internals (`get_all_value_from/to`, `value_geq`, `inputs_at`, `key_signed`,
  `address_pub_key`) — the corpus snapshot does not vendor them (units.jsonl notes; karda
  sibling uncertainty), and no artifact acceptance depends on their semantics (the Swap legs
  they serve are fail-closed; the Cancel membership maps to LD-A3's `Ctx.Signers`
  projection). Call-site reading of swap.ak:48-58 sufficed for the fidelity audit.
- The other four languages of this unit (their own cells; the shared SOURCE.md/LIMITATIONS.md
  sibling sections were read for context and cross-cell consistency only, not scored).
- The translator's self-report: not requested, not reconstructed (bias control, plan §9).

## 10. Disposition

**ACCEPT.** Controller records **accepted-pending-route** (mechanical state
`parse-rejected-route-prelock`, a6_confirmed true), fills the header `reviewer:` field per
ABA-24(1) after integration, and carries O-1 (lane-id zero-padding) and O-2 (date stamp) to
the integration gate as wave-uniform reconciliation items per the W1-r2 CU-030 precedent.
No artifact changes are required or permitted beyond the controller's own header fill.
