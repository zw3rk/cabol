# Senior re-review (W2 round 2, FINAL) — CU-105-opshin-example-marketplace × karda

**VERDICT: ACCEPT — coverage `accepted-pending-route`** — **a6_confirmed:
true**. The round-1 blocking finding **F-1** (KRD-17 net-relation direction
mislabel) is corrected **exactly as prescribed in all three places** (artifact
header net-relation breakdown, `LIMITATIONS.md` karda :53, and the recommended
header :44-46 tightening), the revise touched nothing else (code section
byte-identical to the round-1-reviewed bytes, diff-verified), the corrected
wording re-verifies as accurate against my own full read of the source, and
all six rubric classes re-score PASS on the revised artifact. The route
rejection is reproduced by me byte-identical on the revised artifact and on
the locked-fixture control; per the verdict law this records coverage
**accepted-pending-route** (a6_confirmed; route rejects sanctioned locked
surface at the campaign base commit). This is the final round (plan L-5,
revise round 1 of ≤2 consumed); no findings remain.

- **Revised artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.karda` — 111 lines, sha256 `ffb965fbef7368faf98460cfb857254bb60101c71ff0f96562208b91bc2c58e6` = the ask's recorded value (my `shasum -a 256`, check 1). Revised in commit `811403f23` (W2 revise round 1); unit directory `git status --porcelain` empty — unmodified by me (check 12).
- **Round-1 dossier read in full:** `reviews/w2-r1/CU-105-opshin-example-marketplace-karda/REVIEW.md` (verdict REVISE, one blocking finding F-1 + observations O-1…O-5; my copy hashed `a585d24c…`, check 11). Round-1 pinned bytes (artifact `c8f61548…`) come from its SHA256SUMS.
- **Corpus source of record (re-read in full, 76 lines, this session):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/marketplace.py` — sha256 `3ee2cbec0196bd39d613381d05b49507fcbfb67558a77b1867b7a38d9d197952` = header :6 = `SOURCE.md:9` = `units.jsonl` (check 2). Read and hashed only; **no corpus code executed**.
- **Companions audited as claims, none credited as proof:** `SOURCE.md` (46 lines, hash unchanged from round-1's pin), `LIMITATIONS.md` (karda section :44–56, one line changed by the revise), `VERIFICATION.md` (43 lines, regenerated 2026-09-26, karda section :30–35) — all read in full this session.
- **Style authorities read in full this session:** `sections/karda.md` (337 lines, KRD-01…KRD-19 + verification note — hash `5a09e1ed…` = round-1's pin); rubric `REVIEW-RUBRIC.md` (hash `cf881b7a…` = round-1's pin). Spot-verified via round-1's unchanged pins: locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (`ad279f33…` = `sections/karda.md:5`), Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (`454ed2ab…` = round-1's pin), accepted-W1 precedent `CU-021-…-karda` (`3d68e94d…` = round-1's pin).

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**. Date **2026-09-26**. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (ask; = artifact header :9; = `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json`, check 10). **W2 RE-REVIEW round 2** (campaign plan L-5; reviewer per the user's 2026-09-24 third review-provider substitution recorded in CLAUDE.md — Kimi K3). Reviewer is not the author and is not the round-1 reviewer (fresh context; round-1 dossier consumed as evidence, every load-bearing claim re-derived independently).
- **Bias control honoured:** the translator's self-report was not requested or reconstructed; `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` claims were tested against primary evidence (§4, §6).
- **Writes:** only this dossier directory (`…/reviews/w2-r2/CU-105-opshin-example-marketplace-karda/`): `REVIEW.md` and `SHA256SUMS` (created with `mkdir -p`). No campaign ledger touched (`campaign.lock.json`, `units.jsonl` read only — both hash-identical to round-1's pins, check 10). No write to `src/`, `test/`, `Makefile`, `examples/`, or `lode/language-family/locked-surface-migration-2026-09-14/`. **No `dune build`, no `make`** — the pre-existing `_build/install/default/bin/karda` was used as-is (staleness re-checked, §6). No branch switch.

---

## 1. Round-1 correction verification (procedure step 1) — ALL APPLIED

Round-1 prescribed three exact corrections for F-1 (dossier §1 "Exact
corrections" 1–3). I verified each against the revised bytes, using
`git diff 908fdbacc 811403f23 -- <unit dir>` (check 5) as the complete
revise changeset — the diff contains **exactly three hunks** (artifact two,
LIMITATIONS one, VERIFICATION date-label one) and nothing else:

**Correction 1 — artifact header net-relation breakdown (:66-70 old → :62-72 revised): APPLIED.**
Old text filed "a malformed redeemer tag goes unchecked here where the
source's dispatch rejects it" under **"Stronger:"**. Revised :62-72 reads:

> Weaker: an owner-signed transaction unlocking more than one contract UTxO is
> admitted here and source-rejected (the dropped single-UTxO guard),
> datum-integrity nuance beyond the nominal decode is unenforced, and an
> owner-signed spend whose redeemer fails the source's ListingAction integrity
> or dispatch (marketplace.py:61,70-75 -- a malformed tag, or a Buy tag with
> no vendor payment) is admitted here unchecked (the dropped redeemer view).
> Stronger: every source-valid anonymous Buy rejects here -- the payment leg
> has no render and the stated guard demands the owner's signature.

This is the round-1 replacement text in substance and near-verbatim in
wording (the em-dash became `--`, consistent with the artifact's pure-ASCII
discipline — check 7). The clause moved from "Stronger" to "Weaker" with the
source cite `marketplace.py:61,70-75` intact.

**Correction 2 — `LIMITATIONS.md` karda :53: APPLIED verbatim.**
`… neither weaker nor stronger (weaker on multi-own-UTxO owner-signed spends
and datum-integrity nuance; **stronger on anonymous buys; weaker additionally
on unchecked malformed/unmatched redeemer tags**) — stated per KRD-17.` —
exactly the prescribed replacement.

**Correction 3 — header :44-46 tightening (recommended): APPLIED.**
Revised :44-47: "apart from the dropped shared guard **and the dropped
redeemer view** (below) every admitted spend is source-admissible via the
Unlist redeemer" — the prescribed prefix.

**Nothing else changed.** The revise hunks touch only header comment lines
:42-47 and :62-72 of the artifact, one LIMITATIONS line, and the
VERIFICATION date label. The code section is **byte-identical** to the
round-1-reviewed bytes: `diff <(git show 908fdbacc:<artifact> | sed -n '86,$p')
<(sed -n '88,$p' <revised>)` → empty (`CODE-SECTION-IDENTICAL`, check 6);
`SOURCE.md` hash unchanged from round-1's pin (`8d9e67ad…`, check 2). Every
round-1 class-2/3/5 sanction and provenance verdict therefore carries over
to the revised bytes without re-adjudication risk.

**Corrected wording re-verified as accurate (independent re-derivation from
my own full read of `marketplace.py`, check 2):**

- Artifact acceptance set: purpose=Spending (combinator call site, :105-108)
  ∧ datum nominally decodes as `Listing` ∧ `owner ∈ tx`signatories`
  (require, :98).
- The re-labeled "Weaker" item: an owner-signed spend whose redeemer fails
  `check_integrity(redeemer)` (source :61 — a malformed tag) or fails the
  dispatch (source :70-75 — a well-formed `Buy` tag with no vendor payment
  runs `check_paid` and rejects) is **admitted by the artifact and rejected
  by the source** → acceptance-widening → correctly labeled **Weaker**. ✓
- The remaining "Stronger" item: a source-valid anonymous Buy (the source's
  Buy arm :70-71 never consults signatories) fails the artifact's
  owner-signature require → acceptance-narrowing → correctly labeled
  **Stronger**. ✓
- Bottom line "neither weaker nor stronger": artifact-only acceptances exist
  (multi-own-UTxO owner-signed spends; unchecked-redeemer owner-signed
  spends; datum-integrity residue), source-only acceptances exist (anonymous
  paying Buys) — neither set contains the other. ✓ Correct, and KRD-17's
  "never leave a leg's direction implicit" is now satisfied in both the
  artifact header and LIMITATIONS.
- The reworded soundness sentence (:44-47): under the exists-redeemer
  reading with redeemer := Unlist, an admitted single-own-UTxO spend with a
  well-formed Unlist redeemer is source-admissible; the two exception
  classes (dropped shared guard, dropped redeemer view) are now both named.
  ✓ Accurate. (The datum-integrity residue is a further theoretical
  exception — a datum passing the nominal decode but failing opshin's
  recursive integrity — but it is disclosed in the very next sentences and
  was not part of the prescribed correction; round-1's O-2 called it
  "arguable". No finding.)

## 2. Re-score, class 1 — Fidelity (blocking, A2/A9): **PASS**

F-1 is corrected (§1); with the direction labels fixed, the class-1 record
is complete. Traceability re-verified against my own source read: every
policy-bearing element of `marketplace.py:6-75` lands in the artifact or in
a record — `Listing` (:6-14) → `ListingDatumV1` module record (header
:74-87); `Buy`/`Unlist` dispatch (:17-29, :70-75) → inexpressible, recorded
(header :36-41, LIMITATIONS :46); `check_paid` (:32-38,71) → dropped,
recorded with its message literal (header :49-57, LIMITATIONS :47);
`check_single_utxo_spent` (:41-47,68) → dropped, recorded (header :52-54,
in-body :93-96, LIMITATIONS :48); `check_owner_signed` (:50-53,73) → kept
exactly (require :98, `owner in signatories` = source :52); purpose
assertion (:64) → combinator call site (A9 ✓, header :8 `purpose:
spending`); `own_datum_unsafe` (:58) / `check_integrity(datum)` (:59) →
combinator-owned decode, residue recorded (LIMITATIONS :50);
`check_integrity(redeemer)` (:61) + "Wrong redeemer" (:75) → dropped,
recorded with the corrected direction (LIMITATIONS :49, :53). No silent
simplification; no purpose swap.

## 3. Re-score, class 2 — Surface legality (blocking, A3/A7): **PASS — judged by sanction, not route acceptance**

The 10 code lines (:89, :92, :98, :99, :100, :105-108, :111 — my census,
check 7) are **byte-identical to the round-1-reviewed bytes** (check 6),
which round-1's §2 sanction table established line-by-line against the
fixture/authority — I re-read `sections/karda.md` in full this session and
confirm each citation (KRD-02/03/04/05/06/07/10/11/12/14; fixture
:1-16 shapes; `HtlcDatumV1`/`VestingDatumV1` module convention). The
revised header text introduces no code: all new lines are `/`-at-column-1
slash comments (KRD-02); the file remains **pure ASCII** (`LC_ALL=C grep -n
'[^ -~]'` empty, check 7) with **zero percent comments** (`grep -n '^ *%'`
empty, check 7); no pre-lock forms, no ledger-traversal views, no identity
literals, no dossier algebra, no cross-language tokens, no embedded UPLC.
Layer discipline intact (KRD-01).

## 4. Re-score, class 3 — Idiomaticity (quality, A4): **PASS** — no findings

Code section unchanged (check 6): the fixture's four-part skeleton,
lowerCamelCase bindings, guard-clause require with distinct message ending
`1b`, membership signer idiom, explicit name-blind entry registration,
qualified datum reference (KRD-01/03/05/07/10/11/14). The revised header
prose stays within the campaign's A1 + mapping-narrative comment convention.

## 5. Re-score, class 4 — Honesty (blocking, A2/A10): **PASS** — every testable claim re-derived

| # | Claim (location) | Verdict | Evidence |
|---|---|---|---|
| R2-H1 | Revised artifact sha256 `ffb965fb…` (the ask) | **TRUE** | my `shasum -a 256` (check 1) |
| R2-H2 | Source sha256 `3ee2cbec…` (header :6, SOURCE.md :9, units.jsonl) | **TRUE** | my `shasum -a 256` on the pinned file (check 2) |
| R2-H3 | Corrected net-relation wording (header :62-72, LIMITATIONS :53) | **TRUE and accurate** | my independent re-derivation from the full source read (§1; check 2) |
| R2-H4 | New line-cite `marketplace.py:61,70-75` in the moved clause | **TRUE** | source :61 = `check_integrity(redeemer)`; :70-75 = the dispatch arms incl. `check_paid` on Buy and the `else` reject (check 2) |
| R2-H5 | VERIFICATION.md karda section (:30-35): exit 1, `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character` | **TRUE** | my reproduction on the revised bytes, byte-identical (§6, check 3) |
| R2-H6 | VERIFICATION.md :3 "regenerated after W2 revise round 1" | **TRUE** | the revise commit changed the artifact; the re-recorded karda diagnostic still matches my reproduction on the new bytes (checks 3, 5) |
| R2-H7 | Ledger corroboration: units.jsonl CU-105 row (contract_id CC-0105, license MIT, source.{repo,commit,path}, source_sha256) | **TRUE** | grep of the row; every field = header :1-6 (check 10) |
| R2-H8 | `campaign.lock.json` `campaign_base_commit` = header :9 | **TRUE** | grep (check 10); both ledger files hash-identical to round-1's pins — unmodified since round 1 |

No fabricated verification data, no overstated fidelity, no missing
limitation. The revise is minimal, scoped exactly to the round-1 findings,
and honest about what changed (VERIFICATION date label).

## 6. Re-score, class 5 — License/provenance (blocking, A1/A8): **PASS**

Header :1-12 is **untouched by the revise** (the diff hunks start at :42,
check 5); round-1's field-by-field verification stands, and I re-verified
the load-bearing fields against primary evidence this session: unit-id =
directory name = `units.jsonl` `unit_id`; corpus-row CC-0105, repo, commit,
path, sha256, license MIT all = `units.jsonl` (check 10; permissive — A8,
no user decision owed); base-commit = `campaign.lock.json` = the ask;
purpose spending (§2; = the units.jsonl row's reason field "on-chain
Spending"); `reviewer: queued` at :12 remains correct per KRD-19(1) — lanes
write `queued`, only the controller fills it after ACCEPT, and this
artifact is not yet accepted. `SOURCE.md` agrees with the header on every
provenance field and is unchanged from round-1.

## 7. Re-score, class 6 — Parse evidence (blocking, A5/A6): **PASS — a6_confirmed: true**

**My own reproduction** (check 3), from `/Users/angerman/Projects/zw3rk/cabol`,
the ask's named command on the revised bytes:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit code and diagnostic **byte-identical** to the ask's recorded
mechanical state and to `VERIFICATION.md:35`.

**Control** (check 3): same binary on the sanctioned locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` → exit **1**, identical
diagnostic — matching the baseline recorded in `sections/karda.md:239-252`.
The rejection is route-level (the route speaks the pre-lock surface at the
base commit), not artifact-level.

**Binary staleness re-checked** (check 4): `_build/install/default/bin/karda`
→ `../../../default/src/karda/karda_main.exe` (symlink dated Sep 13 23:43);
`find src/karda -type f -newer <binary>` → **empty**. I did not build
(forbidden); nothing stale to report.

**A6 determination:** (a) every locked-surface form is authority-sanctioned
(§3 — byte-identical to round-1's sanctioned code, authority re-read this
session); (b) the parse failure is reproduced by me this session (artifact +
fixture control) and logged in the regenerated `VERIFICATION.md`. ⇒
**a6_confirmed: true**; A3 judged by sanction per the ask. Coverage on
acceptance: **accepted-pending-route**, re-verified at the wave integration
gate.

## 8. Checks run (this session, in order)

1. `shasum -a 256` on the revised artifact → `ffb965fbef7368faf98460cfb857254bb60101c71ff0f96562208b91bc2c58e6` = the ask's recorded value.
2. `shasum -a 256` on the pinned `marketplace.py` → `3ee2cbec…7952` = header :6 = `SOURCE.md:9` = `units.jsonl`; then **read the source in full** (76 lines). Also hashed `SOURCE.md` (`8d9e67ad…` = round-1's pin), `LIMITATIONS.md` (`1bffa1e2…`, new), `VERIFICATION.md` (`46352db7…`, new), fixture (`ad279f33…` = round-1's pin), rubric (`cf881b7a…` = pin), `sections/karda.md` (`5a09e1ed…` = pin).
3. **The ask's named parse command:** `_build/install/default/bin/karda check <revised artifact>` from the repo root → exit **1**, ``karda syntax line 1, column 1-line 1, column 1: unexpected character``; **control:** same binary on `test/family/locked_fc01/family_vesting_claim.karda` → exit **1**, identical diagnostic.
4. Binary staleness: `ls -la _build/install/default/bin/karda` + `find src/karda -type f -newer <binary>` → empty.
5. **Revise changeset:** `git diff 908fdbacc 811403f23 -- <unit dir>` (plus `--stat`) → exactly: artifact header hunks at :42-47 and :62-72 (F-1 corrections 1+3), `LIMITATIONS.md` karda :53 (correction 2), `VERIFICATION.md` date label only; `SOURCE.md` untouched.
6. **Code-section identity:** `diff <(git show 908fdbacc:<artifact> | sed -n '86,$p') <(sed -n '88,$p' <revised>)` → empty (the tail from the blank line before `imports:` to EOF is byte-identical between the round-1-reviewed bytes and the revised bytes). Line counts: old 109, new 111 (the +2 header lines).
7. Form census on the revised artifact: `LC_ALL=C grep -n '[^ -~]'` → pure ASCII; `grep -n '^ *%'` → no percent comments; code lines enumerated (:89, :92, :98, :99, :100, :105-108, :111).
8. Read in full: revised artifact (111 lines), `LIMITATIONS.md` (68 lines), `VERIFICATION.md` (43 lines), `SOURCE.md` (46 lines), `sections/karda.md` (337 lines, style authority re-read).
9. Hashed the remaining authorities for this dossier's pins: `PHASE8-DESIGN-ACTIONS.html` (`454ed2ab…` = round-1's pin), accepted-W1 `CU-021-…-karda` (`3d68e94d…` = round-1's pin).
10. Ledgers (read only): `units.jsonl` CU-105 row (all fields = header); `campaign.lock.json` `campaign_base_commit` = header :9; both files hash-identical to round-1's pins. The `catalogue/tables/contract_catalogue.jsonl` path round-1 cited does not exist at that location this session (`find` located only `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl`); the units.jsonl row corroborates every header field it was needed for (row found at `corpus-idiomatic/cardano-2026-08-29/units.jsonl`).
11. Round-1 dossier consumed: `reviews/w2-r1/CU-105-opshin-example-marketplace-karda/REVIEW.md` (hashed `a585d24c…` for this dossier's pin) + its SHA256SUMS.
12. `git status --porcelain` on the unit directory → empty (artifact and companions unmodified by me).
13. Wrote only `REVIEW.md` + `SHA256SUMS` in my dossier directory (created with `mkdir -p`).

## 9. Findings and observations

- **No findings.** F-1 (round 1, blocking) is corrected in all three
  prescribed places (§1); classes 1-6 re-score PASS (§2-§7).
- **Round-1 observations re-visited:** O-1 (require message "constant
  prefix" wording — unchanged; substance disclosed; diagnostics, not
  policy) — stands, no action. O-2 — **resolved** by correction 3. O-3
  (header `date: 2026-09-24` vs controller gate dates — wave-uniform,
  controller-side) — stands, no action. O-4 (`VERIFICATION.md` command
  carries the literal `<artifact>` placeholder; evidence complete and
  exactly reproducible) — stands in the regenerated file (:32), no action.
  O-5 (`ListingDatumV1` interface obligation, advisory, controller-side) —
  stands, no action.
- **Dossier note (not an artifact finding):** round-1's §2 said "exactly 8
  code lines"; my census of the byte-identical code section counts 10 (the
  4-line `spendingValidator` application and the export counted per line).
  Round-1's own sanction table enumerates the same 10 lines; the count
  label is imprecise in the round-1 prose, not a defect in the artifact.

## 10. Not checked / not run

- **No `dune build`, no `make`, no compilation** (forbidden). The route's
  diagnostic is at line 1 column 1 for artifact and fixture alike, so the
  route says nothing about artifact lines 2-111; surface legality rests on
  sanction (§3) exactly as A6 prescribes. Full route re-verification is
  owed at the wave integration gate.
- **No semantic execution** (no UPLC compilation/evaluation); the
  acceptance-relation analysis is read off the artifact body plus the
  adapter's documented contract (KRD-03/04, KRD-15(4)) and my own source
  read — not observed behavior.
- **Other languages of this unit** (`.abas`, `.cabol`, `.clog`, `.pascard`):
  out of scope; I read their LIMITATIONS/VERIFICATION sections only where
  they bear on the karda records, and ran none of their routes.
- **OpShin internals beyond the pinned file** not opened (not needed; the
  policy-bearing bodies are :32-53 of the source itself).
- **Ledgers read, never written.** No `escalate` needed: nothing blocked me.

## 11. Verdict

**ACCEPT — coverage `accepted-pending-route`.** All round-1 corrections are
applied exactly (§1) and the six rubric classes pass on the revised artifact
(§2-§7). **a6_confirmed: true** — every locked-surface form is
authority-sanctioned and the route rejection is reproduced (artifact +
fixture control) and logged; per the verdict law the coverage records as
**accepted-pending-route**, re-verified at the wave integration gate.
**parse_clean_confirmed: false** (the route rejects at line 1 column 1, as
it does for the locked fixture — evidence, not a defect). Final round
consumed; no REVISE items remain; nothing fabricated or dishonest — no
REJECT ground.
