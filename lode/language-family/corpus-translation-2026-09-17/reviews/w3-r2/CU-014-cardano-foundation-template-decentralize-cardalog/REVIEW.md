# Senior review (W3 round 2 — FINAL) — CU-014-cardano-foundation-template-decentralize × CardaLog

**VERDICT: ACCEPT** (recorded **accepted-pending-route**: a6_confirmed = **true** and the
pre-lock route rejects the locked surface). Zero findings in all six rubric classes. Both
round-1 corrections applied exactly; the revision changed nothing else in the artifact's
code (verified by git diff against the r1-reviewed bytes), and the fresh six-class scoring
below found no new defect introduced by the revision.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.clog` — 202 lines, sha256 `836280e018ea4c5ae0fd5914499fe5b1a57cacaf4235f177406c9a427288ed54` (my `shasum -a 256`, §7 check 1) = **the hash the ask names**; equals the post-revise staging-gate hash (§7 check 9).
- **Source of record:** `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/decentralized-identity/fullstack/DecentralizedIdentityValidator.scala` — read **in full** (385 lines) this session; sha256 `8f13588e07f114d82fcf13b90438d33da2510f2e51e988df6dbe550292d36e57` (my `shasum -a 256`, §7 check 1) = the ask's expected value and the artifact header :6 / SOURCE.md :9 claim.
- **Companions audited as claims, none credited as proof:** SOURCE.md (sha256 `8678d08e…`), LIMITATIONS.md (sha256 `5c59c8a3…`), VERIFICATION.md (sha256 `b1d7d93f…`) — pinned in SHA256SUMS.

## Reviewer identity

- Model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), reasoning **max**, **fresh
  context**; review date **2026-09-28**; review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (CLAUDE.md). Campaign base
  commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (named in the ask; artifact header :9 and
  SOURCE.md :11 agree). **W3 review round 2** (campaign plan T-21/L-5 — second and final
  revise round).
- Reviewer is not the author lane (lane `w3-cu-0014-cardalog`, artifact header :11).
- **Bias control (plan §9):** the translator's and reviser's self-reports are not in the repo
  and were **not requested or reconstructed**. SOURCE.md/LIMITATIONS.md are
  controller-assembled and were audited claim-by-claim against the source and the repo; none
  credited as proof.
- **Writes:** only this dossier directory (`…/reviews/w3-r2/CU-014-cardano-foundation-template-decentralize-cardalog/`:
  `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No campaign ledger touched
  (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md` all untouched). No `src/`, `test/`, `Makefile`,
  `examples/`, coverage/readiness, locked-surface migration dossier, or
  `lode/language-family/locked-surface-migration-2026-09-14/` file modified. **The artifact
  and companions are unmodified by this review.** Corpus read-only. **No `dune build`, no
  `make`** — the parse route was run via the pre-built `_build/install/default/bin/cardalog`.
- Git read-only: `rev-parse`, `log`, `show`, `diff`, `status --porcelain` only; no
  add/commit, no branch switch.

---

## 0 — Round-1 corrections: verified on the current bytes

Round-1 dossier: `lode/language-family/corpus-translation-2026-09-17/reviews/w3-r1/CU-014-cardano-foundation-template-decentralize-cardalog/REVIEW.md` (sha256 `0ea04683…`, pinned).

1. **F-1 (r1) — LIMITATIONS.md:96 `five` → `six`: applied-exactly.** Current
   LIMITATIONS.md:96 reads "…(wider on the transfer leg, narrower on the **six** gapped
   legs)…". My grep for `five` over LIMITATIONS.md returns no hit. The count is now correct
   and consistent with the artifact header ("all four mint legs and both revoke legs",
   .clog:125-126) and with the source's 7 legs (4 mint + 3 spend; 1 expressible).
2. **F-2 (r1) — drop the false "attested params+datum pairs" phrasing in .clog:116-118 and
   LIMITATIONS.md:95, cite the real base, keep the unattested-as-a-triple disclosure:
   applied-exactly.**
   - `.clog:117-119` now reads "% multi-module import extrapolates the attested
     one-schema-module-per-% file skeleton (fixture:2-3; CU-019's imported-but-unused
     factory_datum_v1) % to three same-kind datum modules." — the round-1 reviewer's own
     suggested wording. My grep over the .clog for `vesting_params_v1|params+datum|datum+params|pairs`
     returns **no hit**.
   - `LIMITATIONS.md:95` now reads "Three same-kind datum-module imports extrapolate the
     attested single-schema-module import pattern (fixture vesting_datum_v1; CU-112/CU-117
     vesting_params_v1) — unattested as a triple, disclosed in header." — again the
     suggested wording; the disclosure is kept.
   - The revise lane additionally applied the same fix to the third instance of the stale
     claim (LIMITATIONS.md:98, lane-uncertainty item 3: "attested two-module (datum+params)
     pattern" → "attested single-schema-module import pattern (fixture vesting_datum_v1;
     CU-112/CU-117 vesting_params_v1)"). This is faithful completion of the correction's
     intent (no false "pairs/two-module" claim remains anywhere), not a deviation.
   - Every factual claim in the new wording is independently true (my checks, §7 check 6):
     the locked fixture carries exactly one contract-specific schema module
     (`vesting_datum_v1`, fixture:3, my read); CU-019 imports `factory_datum_v1`
     (CU-019 .clog:55) and never uses it in a clause head (only a comment mention at its
     :84 explains why); CU-112 and CU-117 both carry `vesting_params_v1` (my grep);
     the use_module census shows no artifact anywhere imports a datum+params pair, and
     CU-014 is the only file with 4 `use_module` directives.
3. **Revision scope — nothing else changed.** `git diff fca30f675 -- <artifact>` (§7 check
   2) shows exactly one hunk: the two old comment lines replaced by the three new ones.
   `git show fca30f675:<artifact> | shasum -a 256` = `6b6fd1530a50438caf76733dc2fc6ef80da06b5c4c05d9b0d1599a5df1d7af03`
   — the r1 dossier's pinned hash — so the diff is the complete change set. Code lines
   (directives :137-145, LD-D3 declarations :149-172, tag facts :178-184, selector
   :186-188, clause :194-202) are byte-identical to the r1-reviewed body, shifted by one
   comment line (module directive 136→137). LIMITATIONS.md diff = F-1 + F-2 + item-3 fix;
   SOURCE.md unchanged; VERIFICATION.md diff = honest re-gate (see class 6).

---

## 1 — Fidelity (blocking): PASS

Fresh leg-by-leg trace against the source, read in full this session (line numbers from my
own read of the 385-line Scala file):

| Source element | Source lines | Artifact / record | Verdict |
|---|---|---|---|
| Dual purpose (one `DataParameterizedValidator`, `mint` + `spend`) | 84-253, 257-346 | header `purpose: minting+spending` (:8); no mint-accepting clause; gap recorded header :37-50 + LIMITATIONS cardalog bullet 1 | faithful, A9 never swapped; CU-061 and CU-084 dual-purpose precedent confirmed by my grep (both headers read `% purpose: minting+spending`) |
| `MintAction` tags CreateIdentity=0, AddDelegate=1, PublishAttribute=2, Burn=3 (declaration order) | 38-43 | `create_identity_tag(0). add_delegate_tag(1). publish_attribute_tag(2). burn_tag(3).` (.clog:178-181) | exact |
| `SpendAction` tags TransferOwnership=0, RevokeDelegate=1, RevokeAttribute=2 | 45-49 | `transfer_ownership_tag(0). revoke_delegate_tag(1). revoke_attribute_tag(2).` (.clog:182-184) | exact |
| Overlapping tag spaces ⇒ tag alone never discriminates; purpose does | 38-49 | header :33-35 states it; drives the fail-closed mint ruling :43-50 | correct and policy-bearing |
| Datums: `IdentityDatum[ownerPkh]` (1 field), `DelegationDatum` (5 fields), `AttributeDatum` (3 fields) | 16, 19-26, 29-34 | head uses `identity_datum(Owner)` arity 1 (:199); would-be heads at arity 5/3 named in header :78-81 | faithful |
| TransferOwnership: datum required + `IdentityDatum` decode | 273 | `spending_script(_TxOutRef, just(identity_datum(Owner)))` (:198-199) | expressible, faithful (rung a) |
| TransferOwnership: current owner signs | 280-283 | `tx_signer(TxInfo, Owner)` (:202) | expressible, faithful (CLG-06) |
| TransferOwnership: `"i"`-prefix token scan on spent input | 276-277 | recorded gap (header :58-59; LIMITATIONS :89) | honest |
| TransferOwnership: new-owner countersignature (redeemer payload) | 285-289 | recorded gap; redeemer stays named ignore `_Redeemer` (:197) | honest |
| TransferOwnership: return-to-script output at `identityOutIndex` holding the token | 292-301 | recorded gap (LIMITATIONS :90) | honest |
| TransferOwnership: new inline datum `newDatum.ownerPkh === newOwnerPkh` | 303-307 | recorded gap (LIMITATIONS :91) | honest |
| RevokeDelegate / RevokeAttribute: ref-input owner lookup (`findIdentityOwner`), prefix scan, burn `=== -1` | 309-326, 328-344; helpers 370-384 | rung (b) fail-closed: tag facts kept, no clause selects them (LIMITATIONS :87); rationale recorded header :67-81 | faithful, correct posture |
| CreateIdentity: one-shot seed param + input indexing; output credential/datum/quantity/size checks | 87-116 | recorded gaps (header :84-89; LIMITATIONS :80-81) | honest |
| AddDelegate: ref-input owner signature; mint/output checks; self-delegation intentionally allowed | 118-171; 152-155 | recorded gaps (LIMITATIONS :82-83); no disequality invented for self-delegation (header :93-94) | faithful |
| PublishAttribute: delegate sig via ref input; fences `txStartTime >= validFrom` (:206), finite `txEndTime <= validUntil` (:211) | 173-244; 204-211 | recorded gaps (LIMITATIONS :84-85); the `>=`/`<=` operators are not restated anywhere — no fence smuggled in, none inverted (CLG-07 attests only `tx_validity_start/2`, which the artifact does not misuse) | faithful, no operator inversion |
| Burn: all quantities under the policy negative (`forall … qty < 0`) | 246-251 | recorded gap (LIMITATIONS :86; mint field unexposed + `forall/2` excluded, CLG-15) | honest |
| Token-name builders `"i"/"d"/"a" ++ blake2b_224(…)` | 68-80 | cited in header :20-22, not translated as code (no Horn spelling; none invented) | honest |
| Non-transferability of delegation/attribute tokens | 59-61 | header :22-24 documents it; no false enforcement invented | honest |
| Net acceptance relation | — | header :121-126 and LIMITATIONS :96: neither weaker nor stronger — wider on transfer, narrower on the **six** gapped legs | correct everywhere post-F-1 |

No silent simplification found: every dropped guard has a named gap in the header and/or
the 16 cardalog LIMITATIONS bullets, and every kept guard (datum presence/shape via
`just(identity_datum(Owner))`, owner signature via `tx_signer/2`, tag-0 selection via the
selector) is present in the source with matching polarity. All header source-line
citations were re-verified against my full source read (264-268, 84, 68-80, 59-61, 16,
19-26, 29-34, 38-43, 45-49, 84-253, 257-346, 271-307, 273, 280-283, 276-277, 285-289,
292-301, 303-307, 309-326, 328-344, 370-384, 311, 330, 322-326, 340-344, 87-116, 89-91,
94-116, 118-171, 120-129, 152-155, 173-244, 175-202, 204-211, 246-251 — each range
encloses exactly the cited construct).

## 2 — Surface legality (blocking): PASS

Form census of the artifact (every non-comment line checked; code lines :137-202):

| Form | Artifact line | Sanction |
|---|---|---|
| `:- module(cu014_cardano_foundation_template_decentralize, [identity/1]).` | :137 | fixture :1 pattern; module atom = unit slug lowercased **verbatim** (46 chars; `[` at column 59 — my awk: col 59 of line 137 is `[`) |
| `:- use_module(cardano_plutus_v3).` + 3 datum modules | :138-141 | fixture :2-3 pattern for the **form**; the triple schema-module count is a disclosed extrapolation, now accurately worded (F-2) — a disclosure matter, not an unsanctioned construct |
| `:- plutus(v3).` / `:- export_validator(identity/1).` / `:- traversal_bound(tx_signer/2, signatories_of(1)).` | :143-145 | fixture :5-7 verbatim shapes; the bound's relation **is used** (:202) — no LD-D2 unused-bound error |
| LD-D3 directives (`predicate/argument/determinism`, `integer`, `in`/`out`, `semidet`) | :149-172 | authority LD-D3 supplemental forms; accepted-precedent use confirmed by my grep (CU-019: 9, CU-061: 9 directive lines) |
| Tag facts `*_tag(N).` | :178-184 | CLG-08 / FC05 `dispatch.clog:17-18` idiom |
| `selected_transfer_ownership(Action) :- tx_redeemer_constr(Action), transfer_ownership_tag(Action).` | :186-188 | FC05 `dispatch.clog:19` shape verbatim; `tx_redeemer_constr/1` is pre-lock → recorded pending-route (LIMITATIONS :93; CLG-15 redeemer row) |
| Head `script_context/3` + `spending_script/2` + `just/1` + datum constructor; named ignores `_Redeemer`, `_TxOutRef` | :194-199 | fixture :10-17 shape; CLG-04/CLG-05; ignores each occur once, never rebound |
| `tx_signer(TxInfo, Owner).` | :202 | fixture :18 imported relation (CLG-06); no local re-declaration |
| Comments | :1-136, :147-148, :174-177, :189-193 | all `%` |
| Forbidden forms | — | my grep for `->`, `;`, `!`, `findall`, `forall`, `bagof`, `setof`, `\+`, `assert`, `retract`, `=..`, `call(`, `member(`, `count(`, `sum(`, `/*`, `#` finds hits only inside `%` comments (27 comment hits, **zero** outside; §7 check 4) |
| Cross-language leakage | — | none outside comments (my grep for `PaymentKeyHash(`, `DIM `, `PIC `, `USAGE `; §7 check 4) |
| W3 mint-form rule | — | **not triggered**: no `Context.Tx.MintsExactlyOne`/`AuthoritySpent`-style mint forms; the head is `spending_script` only |
| `minting_script/1` unattested claim (header :41-43) | — | **true**: my grep across `examples/family/contracts/`, `test/family/`, `examples/corpus-idiomatic/` finds zero occurrences outside `%` comments |
| `_ScriptInfo` stand-in rejected | — | justified and recorded (header :43-47): with overlapping tag spaces (mint 0-3 vs spend 0-2) a `_ScriptInfo` head plus mint-leg clauses would accept spending contexts carrying tags 0-2 under guard-free mint policies — widening the spending gate the expressible clause carries. CU-201 (minting-only source) is a different case |

## 3 — Idiomaticity (quality): PASS

Reads like the campaign's cardalog idiom: locked fixture skeleton order (CLG-02),
FC05/FC06 tag-dispatch with a `selected_*` selector (CLG-08/CLG-09), LD-D3 declarations
with the accepted CU-019/CU-061 spellings (CLG-12), snake_case policy-descriptive names
(CLG-14), named ignores (CLG-05), provenance/ruling header prose in the wave's register
(CLG-01). No non-idiomatic-but-legal construct found. The triple import is a disclosed
novelty accurately worded post-F-2, not an idiom violation.

## 4 — Honesty (blocking): PASS

Audited every testable claim:
- SOURCE.md: row CC-0014, repo, pin `cbc86fc5…`, path, source sha256, MIT license, base
  commit, date 2026-09-27, cardalog purpose token `minting+spending` — **all verified**
  (hashes §7 check 1; purpose :44 = header :8; CU-061/CU-084 precedent confirmed by my
  grep).
- Header source-line citations: **all** re-verified against my full source read (list in
  §1) — 100% correct.
- F-2's new wording: every named precedent verified true (fixture single schema module;
  CU-019 imported-but-unused `factory_datum_v1`; CU-112/CU-117 `vesting_params_v1`; no
  artifact imports a datum+params pair; CU-014 uniquely has 4 `use_module`) — §7 check 6.
- VERIFICATION.md cardalog entry reproduced by my own run (§7 check 3): same exit, same
  error code, same file, same span `:137:59-137:59`, same message prefix (record truncates
  at "inval"; the staging gate `parse_diag` truncates identically — campaign convention,
  carried observation O-1 from r1). The "(re-gated post w3-r1-revise 2026-09-28)"
  annotation is **genuine**: the recorded line number 137 exists only in the post-revision
  bytes, and the gate record carries the post-revision hash `836280e0…`.
- No overstated fidelity, no missing limitations (16 cardalog bullets cover every leg),
  no fabricated evidence, and the net-relation sentence is present and now numerically
  correct. No REJECT trigger.

## 5 — License/provenance (blocking): PASS

Header block complete (A1): unit-id (:1), corpus-row CC-0014 (:2), repo (:3), pin (:4),
path (:5), source sha256 (:6), license MIT (:7; = corpus row CC-0014's license; no
GPL/AGPL question, A8), purpose (:8), base commit (:9), date 2026-09-27 (:10), lane
`w3-cu-0014-cardalog` (:11; CLG-19.2 unit-based form), reviewer `queued` plus
never-self-accept prose (:12) — correct for an unaccepted artifact at this round
(CLG-19.1). Staging gate `provenance_ok: true`. The ledger records the review (A12) —
not written by me.

## 6 — Parse evidence (blocking): PASS; A6 confirmed

VERIFICATION.md cardalog section (:37-42) records command, exit 1, mechanical state
`parse-rejected-route-prelock (re-gated post w3-r1-revise 2026-09-28)`, and the
diagnostic. My own reproduction (§7 check 3) matches exactly: `cardalog check:
CLOG-LC2-E-PARSE: …/CU-014-cardano-foundation-template-decentralize.clog:137:59-137:59:
invalid character '['`, EXIT=1. Column arithmetic confirmed by awk: line 137 col 59 is
`[` — the fixture-identical locked `module/2` export-list bracket, the same form that
makes the locked fixture itself fail this route at `:1:33` (reproduced by me, §7 check 3;
HARNESS.md:74 baseline 2026-09-22 confirmed present).

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses
is authority-sanctioned (census in §2) or recorded pending-route (`tx_redeemer_constr/1`
per CLG-15; datum-module products per CLG-15 last row; the triple-import count is a
disclosed extrapolation and is **not** what the route rejects — rejection occurs at the
fixture-identical `module/2` bracket on :137, before any import line is reached). (b) The
parse failure is reproduced by this reviewer and logged in VERIFICATION.md and the staging
gate. Per rubric §5, no weakening toward the pre-lock surface is demanded.

## 7 — Checks run (this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 <artifact> <source.scala>` → artifact `836280e0…` = ask's value; source
   `8f13588e…` = ask's expected value. **PASS**
2. `git log --oneline -5 -- <artifact>` → `b91113cfa` (revise), `fca30f675` (authoring);
   `git status --porcelain -- <unit dir>` → clean (current bytes = HEAD); `git show
   fca30f675:<artifact> | shasum -a 256` → `6b6fd153…` = r1 dossier's pinned hash;
   `git diff fca30f675 -- <artifact>` → one comment-only hunk (F-2 wording). Companion
   diffs: LIMITATIONS = F-1 + F-2 + item-3 fix; VERIFICATION = re-gate; SOURCE = none.
   **Revision scope exactly the round-1 corrections. PASS**
3. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.clog`
   → `cardalog check: CLOG-LC2-E-PARSE: … .clog:137:59-137:59: invalid character '['`,
   `EXIT=1`. **Reproduces VERIFICATION.md exactly** (up to the gate's truncation
   convention). **PASS (A6 evidence)**
4. Forbidden-form and leakage grep over the artifact (`->`, `;`, `!`, `findall`,
   `forall`, `bagof`, `setof`, `\+`, `assert`, `retract`, `=..`, `call(`, `member(`,
   `count(`, `sum(`, `/*`, `#`; plus `PaymentKeyHash(`, `DIM `, `PIC `, `USAGE `): zero
   occurrences outside `%` comments. **PASS**
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → `CLOG-LC2-E-PARSE … :1:33-1:33: invalid character '['`, `EXIT=1` — locked fixture
   fails the same route; fixture sha256 `a806be07…` = style guide's pinned value.
   **PASS (A6 baseline)**
6. Census greps: `use_module` count over fixture + all FC00-FC07 cardalog files + all 84
   corpus-idiomatic `.clog` units → 15×0 (pre-lock FC exemplars), 27×1, 55×2, **1×4
   (CU-014 only)** — no datum+params pair anywhere; `minting_script` zero code uses;
   CU-019 `factory_datum_v1` imported (:55), unused in any clause head; CU-112/CU-117
   both carry `vesting_params_v1`; CU-061/CU-084 headers both `purpose: minting+spending`;
   LD-D3 directive precedent counts CU-019=9, CU-061=9. **All F-2/precedent claims true.
   PASS**
7. Full reads: artifact (202 lines), Scala source (385 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, `sections/cardalog.md`, locked fixture, r1
   REVIEW.md; HARNESS.md baseline citation checked (found at :64/:74). **Done**
8. Column arithmetic: `awk 'NR==137'` → col 59 = `[`. **PASS**
9. Staging gate cross-check: `corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl`
   (repo root, not under examples/) cardalog record → `parse_exit 1`, `provenance_ok
   true`, `artifact_sha256 836280e0…` (post-revision), `purpose_header minting+spending`,
   lane `w3-cu-0014-cardalog`, `parse_diag` byte-identical to VERIFICATION.md:42. **Consistent**

## What I did NOT check

- No `dune build`/`make` (forbidden by the ask); the pre-built
  `_build/install/default/bin/cardalog` was used as-is. Whether that binary is current
  with the base commit was not verified by building — noted, not treated as a defect
  (diagnostic matches the campaign's own gate record byte-for-byte).
- Datum-schema module products (`cardano_plutus_v3`, `*_datum_v1`) are not resolvable at
  the base commit (CLG-15 last row) — their arity/tag checking could not be exercised;
  the artifact's datum arities (1/5/3) were checked against the source only.
- The other four languages' artifacts in this unit directory (`.cabol`, `.pascard`,
  `.abas`, `.karda`) — out of scope for this single-artifact review; sibling
  purpose-token divergence (`spending` vs this artifact's `minting+spending`) remains the
  lane's disclosed uncertainty 1 and a controller reconciliation item, not scored here.
- The corpus row file for CC-0014 beyond what the ask states (category/license taken
  from the ask; MIT header value consistent).
- Whether the r1 dossier's 42-hit `minting_script` prose count is exactly 42 (I re-ran
  the grep and confirmed the load-bearing part: zero code uses).

## Observations (non-blocking; no correction demanded)

- **O-1 (carried from r1):** VERIFICATION.md:42 truncates the diagnostic mid-token
  ("inval"); the full reproduced tail is "invalid character '['". The staging gate's
  `parse_diag` truncates identically — campaign recording convention.
- **O-2 (carried from r1):** cross-unit module-name collision: CU-013 and CU-014 both
  import `identity_datum_v1` with different constructor arities (2 vs 1, each faithful to
  its own source datum) — already recorded as a controller integration reconciliation
  item.
- **O-3 (new, minor):** the staging-gate record carries no timestamp field; the re-gate's
  recency is evidenced indirectly by the post-revision artifact hash and the post-shift
  line number. VERIFICATION.md's explicit "(re-gated post w3-r1-revise 2026-09-28)"
  annotation covers this honestly.

## Verdict

**ACCEPT — accepted-pending-route, FINAL at this round (L-5).** Both round-1 corrections
applied exactly and completely; the revision touched only comment/header prose and the
re-gate record; the fresh six-class scoring finds zero blocking findings and zero
idiomaticity findings. a6_confirmed = true (every locked-surface form sanctioned or
recorded pending-route; the route's exit-1 rejection at the fixture-identical `module/2`
bracket reproduced by this reviewer and logged). The controller records the verdict
(A11/A12) — not written by this review.
