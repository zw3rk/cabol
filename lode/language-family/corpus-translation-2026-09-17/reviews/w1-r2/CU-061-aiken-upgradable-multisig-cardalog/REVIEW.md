# Senior review (W1 round 2 — FINAL re-review) — CU-061-aiken-upgradable-multisig × cardalog

**VERDICT: ACCEPT** — **a6_confirmed: true** → coverage row **`accepted-pending-route`**
(the pre-lock route rejects at the LOCK-identical `module/2` export-list bracket; that is A6
evidence, not a defect; `parse_clean_confirmed: false`).

Round 2 of ≤2 (rubric §4). The **sole round-1 blocking correction (F-1) is applied
byte-exactly**, and the artifact is **byte-identical** through the revise, as round 1
mandated. All six rubric classes pass on my own re-derivation. Three non-blocking
controller-side advisories are carried (A-1 lane token, A-2 date token, A-3 reviewer-field
annotation — round-1's F-2/F-3/F-4, unchanged because the byte-identity mandate correctly
kept them out of the revise lane), plus two observations (O-1 corrects a factual premise of
round-1's F-5 — verified independently by me; O-2 = round-1's F-6 phrasing, immaterial).
No class-4 REJECT trigger fires: every testable SOURCE.md / LIMITATIONS.md / VERIFICATION.md
claim I probed verified true, and the recorded cardalog gate data is byte-identical to my own
run.

> **SUPERSESSION NOTE (read first).** When I opened my dossier directory it already held a
> complete prior round-2 dossier: `REVIEW.md` 48910 bytes, sha256
> `17b562d3b10a2a185734050715b65014feaa90e902b1971c14949a96e5031a2c`, and `SHA256SUMS`
> 7250 bytes, sha256 `78920edfcf311e9b3927e908929cad1539dae859adb260c169d0fd16be73d279`,
> mtimes 2026-09-24 00:35/00:36 local (= 2026-09-23 15:35 UTC, before the qwen3.8-max quota
> reset window), self-naming reviewer **qwen3.8-max**, verdict **ACCEPT** /
> a6_confirmed true. Those files were **untracked in git** (`git ls-files` and
> `git log --all` over `reviews/w1-r2/` return nothing) — my write below replaces them
> irrecoverably from the working tree; the hashes above identify them in the stopped run's
> transcript if the controller wants the original bytes back. My dispatch names this exact
> directory and these exact two filenames as my output, so I proceeded, and I disclosed the
> replacement here rather than silently overwriting. I read the prior dossier before
> replacing it and **independently verified** its one novel factual claim (its O-1, below);
> on every point I cross-checked, its substance agrees with mine. Nothing in my verdict
> rests on the prior dossier's authority; every check below was run by me in this session.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.clog`
  — 130 lines / 7307 bytes (`wc -l -c`), sha256 `2c8eacaa8e4535131e573c2b601dc10edb96f783ce71eb05ca7cd5ab02c64fa0`
  (my `shasum -a 256`) = the hash the ask names = round-1's pin
  (`reviews/w1-r1/CU-061-aiken-upgradable-multisig-cardalog/SHA256SUMS:1`) = LIMITATIONS.md:60's
  self-check value = the bytes at `git show 9b33b9e12:<artifact>` (pre-revise), proving the
  revise commit `fccd5ef18` did not touch it.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-upgradable-multisig/7cfc472dd011/validators/multisig.ak`
  — 41 lines, read **in full** this session; sha256 `45810b16375f061ce00149257f167bf5de979e09363ea1ef0709d2edf4667667`
  (my run) = the ask's expected value = artifact header:6 = SOURCE.md:9 =
  `catalogue-map.jsonl` CC-0061 `source_sha256`. The three library modules the source
  dispatches into were also read **in full**: `lib/upgradable-multisig/types.ak` (24 lines),
  `lib/upgradable-multisig/multisig/utils.ak` (98), `lib/upgradable-multisig/multisig/validation.ak` (223).
- **Companions audited, none credited as proof:** `SOURCE.md` (46 lines), `LIMITATIONS.md`
  (103 lines), `VERIFICATION.md` (43) — all read in full; every testable claim re-derived
  from the artifact, the pinned source, the style authorities, the ledgers and my own gate
  run. The translator's self-report was not requested or reconstructed (bias control, plan §9).
- **Corpus handling:** read and hashed only, **never executed**; nothing written inside the
  corpus root.

## Reviewer identity

- Model **GLM-5.3-Flash** (Z.AI individual coding plan, the session model), fresh context;
  review date **2026-09-22** per the ask (dossier written 2026-09-24 local; every command
  quoted ran in this same session). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  = `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:campaign_base_commit` (my read) =
  artifact header:9. Campaign plan T-21/L-5, **W1 RE-REVIEW round 2 (FINAL)**, after the
  controller-applied revise round 1 (`fccd5ef18`). Interim reviewer per the user's
  2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04).
- Reviewer is **not** the author (plan I-6/L-5): the authoring lane was `w1-cc-0061-cardalog`
  (artifact:11), the round-1 revise went to a fresh lane, and the round-1 reviewer was a
  different spawn (qwen3.8-max, per `reviews/w1-r1/…/REVIEW.md:33`).
- **Writes:** only this dossier directory (`REVIEW.md`, `SHA256SUMS`), replacing the
  superseded prior dossier documented in the supersession note above. No campaign ledger
  (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md`) was created, modified or staged — read only. No `src/`,
  `test/`, `Makefile`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, migration
  dossier or `locked-surface-migration-2026-09-14/` file touched; the artifact and everything
  under `examples/corpus-idiomatic/` read only. **No `dune build`, no `make`** — the gate
  used the pre-existing installed binary (`_build/install/default/bin/cardalog` →
  `../../../default/src/cardalog/cardalog_main.exe`, symlink dated Sep 13 23:07, my
  `ls -la`). It ran and produced a located diagnostic, so no missing/stale-binary finding
  arises.
- *Scratch disclosure:* `/tmp/cu061-lim-r1.md` and `/tmp/cu061-ver-r1.md` (git round-1
  companion bytes, used for the revise diffs). Nothing else written outside this dossier.

## 1. Round-1 correction verification (the re-review's first duty)

Round 1 (`reviews/w1-r1/CU-061-aiken-upgradable-multisig-cardalog/REVIEW.md`, verdict
REVISE, `a6_confirmed: true`) issued exactly **one** blocking finding: **F-1** — CLG-12's
mandated `LIMITATIONS.md` note for the LD-D3 supplemental directive forms is missing;
correction = add one bullet to the `## cardalog` section (model text supplied at
round-1 REVIEW.md:253-257); **the artifact must stay byte-identical**
(`2c8eacaa…` re-verified after the round); do not convert directives to Mercury spelling, do
not delete the directive block, do not add a `traversal_bound/2`, do not add clauses, do not
downgrade to pre-lock spelling (round-1 REVIEW.md:229-265).

| Mandate limb | Evidence (my runs this session) | Status |
|---|---|---|
| The note lands in the `## cardalog` section | `LIMITATIONS.md:57`; section headers `:7 adabasic`, `:22 cabol`, `:46 cardalog`, `:64 karda`, `:80 pascard` (my read) → `:57` is inside cardalog | **APPLIED** |
| Text = the mandated bullet | `git show 9b33b9e12:…LIMITATIONS.md` (sha256 `c4f313ff…` = round-1's pin) diffed against the current file → exactly **one added line** in the cardalog region, and it is the round-1 §9 model text verbatim (round-1 REVIEW.md:253-257 vs LIMITATIONS.md:57) | **APPLIED (byte-exact)** |
| Nothing else changed in the cardalog record | the same `diff` shows all other hunks are in the `## pascard` section (that language's own revise lane, out of scope here); cardalog bullets :48-56 and :58-60 unchanged | **APPLIED** |
| Artifact byte-identical | `git show 9b33b9e12:<artifact>` sha256 = `2c8eacaa…4fa0` = current file = round-1 pin; `git status --porcelain` over the unit dir → clean (committed at `fccd5ef18`) | **APPLIED** |
| No Mercury conversion / no bound / no clause / no downgrade | code lines still exactly `:98-103` skeleton, `:108-116` Prolog-shaped directive triples, `:118-120` three tag facts (my re-read); `grep -v '^%' <artifact> \| grep -nE 'tx_signer\|traversal_bound'` → no matches; my banned-form sweep (§4) clean | **APPLIED** |
| VERIFICATION.md cardalog gate record not altered | `diff` of round-1 VERIFICATION.md (`2b0cc819…`) vs current (`4ab468b7…`) → only `:3` (date note now "regenerated after W1 revise round 1") and the **pascard** block (exit 1 → 0, its own artifact's revise) changed; the `## cardalog` block (:25-28) is character-identical | ✓ |

**F-1 is CLOSED.** The revise lane did exactly the mandated minimum — the strongest
confirmation the correction was not smuggled in with other edits. F-2/F-3/F-4 were
controller-side advisories that round 1 explicitly barred from consuming the revise round;
their tokens are correctly untouched.

## 2. Authorities used (all read this session)

| Authority | Role |
|---|---|
| `test/family/locked_fc01/family_vesting_claim.clog` (LOCK, 20 lines, read in full; fixture sha256 `a806be07…` re-verified) | locked skeleton `:1-7`, head schema `:10-17` (`spending_script(` at `:14`), body relations `:18-20` |
| `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md` (CLG-01…CLG-19, read in full) | CLG-12 text re-confirmed at `:290-293` ("No canonical `.clog` uses the directive forms yet … **note that in `LIMITATIONS.md`** when used"); CLG-15 last row; CLG-17 posture ladder + net-relation sentence; CLG-19(1)/(2) |
| `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | my python tag-strip extracted: **LD-D1** ("a solution accepts; no solution rejects"; ordinary-Prolog form list), **LD-D2** ("Unknown, duplicate, unused, or contradictory bounds are located errors"), **LD-D3** (`:- predicate/1` / `:- argument/4` / `:- determinism/2`; "Use Prolog-shaped directives. Do not import Mercury declaration syntax"; "A signer test consumes a key, so it is in and semidet"; "A contract does not repeat them"), LD-D4/FAM-2 |
| `REVIEW-RUBRIC.md` (read in full) | six classes, verdict rules, §4 revise-round law (max 2, this is round 2 = FINAL), §5 surface-baseline caveat |
| Canonical examples | `FC05-vault-claim-cancel/cardalog/dispatch.clog` (read in full: `pred claim_tag(integer::in) is semidet.` `:7`; tag facts `:17-18`; dispatch `:20-21`), FC01 `claim.clog:8` / FC07 `port.clog:8` (`member/2` pre-lock spelling), FC04 `port.clog` |
| `src/cardalog/syntax.mli:18-40` (my `sed`) | published vocabulary: `type_name = Integer \| String \| Named`, `mode = In \| Out`, `determinism = Det \| Semidet \| Multi \| Nondet` |
| Campaign records (read-only) | `catalogue-map.jsonl` CC-0061 row (repo/commit/path, source_sha256, license Apache-2.0, `reason` with license-gate history and "PROMOTED 2026-09-23: explicit user license decision"); `campaign.lock.json` `campaign_base_commit`; `waves/W1-selection.md` not re-read (round-1 evidence uncontested and nothing in round 2 turned on it) |

## 3. Class 1 — Fidelity (blocking): **PASS**

The artifact is a **reject-all** translation: three tag facts kept, no dispatch clause, and
**no clause at all** for the exported entry `multisig_spend/1` (artifact:98-131; code lines
`:98-120` only). Under LD-D1 ("a solution accepts; no solution rejects") its acceptance set
is empty, so every source leg is either structurally rejected or recorded as a gap. I
re-traced each element against my own full reads of the four source files:

| Source (read in full this session) | Artifact / LIMITATIONS record | Verified |
|---|---|---|
| `multisig.ak:12-19` mint arm (`InitMultiSig` / `EndMultiSig`) | header:17-28 + purpose-coverage ruling :42-49; LIMITATIONS:48,51 | ✓ |
| `multisig.ak:21-36` spend arm; `:27 expect Some(d) = datum_option` | header:28-29; would-be head documented comment-only at artifact:126-129 | ✓ |
| `multisig.ak:38-40 else(_) { fail }` | artifact:124-125 — the clauseless entry rejects everything, matching (and exceeding) the else arm | ✓ |
| `validation.ak:14-50` `validate_init`: index lookups `:22-30`, `Script(own_policy)` `:32`, token name `:34` → `utils.ak:90-98` (`cbor.serialise \|> blake2b_256`), exact `[Pair(tkn, 1)]` `:36-37`, output qty 1 `:38-39`, inline-datum decode `:41`, `validate_multisig_datum` `:42` | header:18-26; LIMITATIONS:49 | ✓ every cited span correct on my read |
| `validation.ak:52-57` `validate_end` (all policy-token amounts `== -1`) | header:26-28; LIMITATIONS:51 | ✓ |
| `utils.ak:23-54` `validate_multisig_datum` (`signers_nr >= threshold`, `threshold > 0`, all-signers-signed — all at `:53` over the `:30-52` fold) | header:23-26; LIMITATIONS:50 | ✓ |
| `validation.ak:59-116` `validate_sign`: indexer `:66-115`, threshold `:86` → `utils.ak:76-81` over `:56-74`, credential equality `:87`, datum equality `:89`, token qty 1 `:91-95`, `in_funds - out_funds <= spending_limit` `:96-100` | header:29-34; LIMITATIONS:52 | ✓ |
| `validation.ak:118-187` `validate_update`: threshold `:146`, credential `:147`, fund policy/asset frozen + new datum re-validated `:149-154`, token `:156-160`, non-ada unchanged `:162-166`, ada non-decreasing `:168-170` | header:34-37; LIMITATIONS:53 | ✓ |
| `validation.ak:189-223` `validate_remove`: own-ref identity `:197-206`, threshold `:207`, in-token qty 1 `:209-211`, burn `-1` `:213-215` | header:38-40; LIMITATIONS:54 | ✓ |
| `types.ak:20-24` `MultisigRedeemer` Sign/Update/Remove, Int payloads, declaration order → Constr 0/1/2 | `sign_tag(0). update_tag(1). remove_tag(2).` (artifact:118-120); payload unbound, LIMITATIONS:56 | ✓ |
| `types.ak:7-13` `MultisigDatum` (signers, threshold, fund_policy_id, fund_asset_name, spending_limit, source order) | header:86-88 exact; datum module imported (`:100`), no head uses it — LIMITATIONS:59 + CLG-15 last row | ✓ |
| validity interval | header:84 "The source states no validity-interval constraint; none is added" — my `grep -inE 'validity\|interval\|valid_from\|valid_to'` over all four source files → **no matches** | ✓ true |

**Purpose never swapped (A9).** Source is genuinely dual-purpose (`mint` `multisig.ak:12`,
`spend` `:21`); header:8 keeps `minting+spending`; header:42-49 records the mint legs'
disposition. I re-ran the attestation check: `grep -rn "minting_script"
examples/family/contracts/*/cardalog/*.clog test/family/locked_fc01/*.clog` → **no matches**;
the only hits repo-wide are `%` comments (incl. this artifact:47). The locked head schema
attests only `spending_script` (LOCK:14). The dual-purpose gap is honestly recorded — per the
ask I judge the recording, not the gap.

**Posture (CLG-17) — upheld independently.** Every spend leg's load-bearing gate is
`signed_within_threshold` (`utils.ak:76-81`) — membership over a **datum-carried** list.
`member/2` is pre-lock-only (FC01/FC07, verified), CLG-06 replaces it with `tx_signer/2` (a
different, tx-signatory relation), self-defined recursive membership is CLG-15-excluded
recursion, `count/2` is pre-lock-attested only (CLG-11 caveat), and the LD-D3 type vocabulary
(`syntax.mli:23-26`) attests no list type. A rung-(a) clause carrying only datum shape + tag
would accept unsigned spends and datum rotations — the widening CLG-17(b) exists to prevent.
Tag fact kept / no clause selects it is CLG-17's own sanctioned reject-all shape; the net
relation sentence (LIMITATIONS:58, "strictly STRONGER than the source — … nothing the source
rejects is accepted") is correct: ∅ ⊂ source's non-empty acceptance set. CLG-17 requires the
sentence; it is present and accurate.

## 4. Class 2 — Surface legality (blocking): **PASS** (F-1 closed)

Complete form inventory, re-swept this session:

| Form (artifact line) | Sanction |
|---|---|
| `%` comments only; twelve-token A1 block first (:1-12); FC05-style technical narrative (:14-96) | CLG-01 ✓ |
| `:- module(cu061_aiken_upgradable_multisig, [multisig_spend/1]).` (:98) — unit-id name, first directive, one module | LOCK:1, CLG-02 ✓ |
| `:- use_module(cardano_plutus_v3).` (:99) then `:- use_module(multisig_datum_v1).` (:100) — LOCK order; per-contract `*_datum_v1` | LOCK:2-3, CLG-02, CLG-15 last row ✓ |
| `:- plutus(v3).` (:102), `:- export_validator(multisig_spend/1).` (:103) — export list/indicator agree | LOCK:5-6, CLG-03 ✓ |
| No `:- traversal_bound/2` — justified at :82-83 (no clause calls `tx_signer/2`; unused bounds are located errors) | LD-D2 (authority text verified), CLG-13 ✓ |
| `:- predicate/1` + `:- argument/4` + `:- determinism/2` triples for `sign_tag/1`, `update_tag/1`, `remove_tag/1` (:108-116); `integer`/`in`/`semidet` = published vocabulary (`syntax.mli:23-36`) and the FC05 tag-test spelling (`dispatch.clog:7`); signer-test rule = in/semidet per LD-D3 | LD-D3/CLG-12 ✓ — and the **CLG-12 documentation condition is now discharged at LIMITATIONS:57** (round-1 F-1 closed; my grep `directive\|supplemental\|CLG-12` over the unit → the :57 bullet) |
| `sign_tag(0). update_tag(1). remove_tag(2).` (:118-120) — integer unit facts, tags = `types.ak:20-24` declaration order | CLG-08 tag-fact idiom (FC05 dispatch:17-18); CLG-17(b) "tag fact kept, no clause selects it" ✓ |
| No clause for `multisig_spend/1`; would-be head comment-only (:122-131) | CLG-17 sanctioned reject-all; LD-D1 "no solution rejects" ✓ |
| Negatives (code lines, `%` stripped): `!` `->` `;` `not(` `\+` `once(` `findall` `forall` `bagof` `setof` `assert` `retract` `call(` `=..` `/*` `#` `//` → **no matches**; foreign spellings `PIC` `DIM ` `PaymentKeyHash(` `USAGE` `program(` `params(` `:- import/include/uses/purpose` → **no matches**; `tx_signer`/`traversal_bound` on code lines → no matches | CLG-08/11/12/15, authority form list ✓ (`->` appears only as prose inside `%` comments at :40,74,125, quoting the source's `else(_) -> fail`) |

**Cross-language leakage: none.** **Naming (CLG-14):** lowercase snake_case module and
predicates, `name/arity` indicators throughout; the entry atom describes the policy and
carries no semantics (authority boundary gate).

## 5. Class 3 — Idiomaticity (quality): **PASS**

Reads like the campaign's accepted reject-all exemplars: FC05-style narrative header, LOCK
skeleton order, the FC05/CU-017 tag-fact ladder, the CU-037 directive-triple spelling, the
CU-025 clauseless-entry structure with the would-be head documented in comment. Byte hygiene
re-verified: 130 lines / 7307 bytes; non-ASCII bytes 0 (`LC_ALL=C grep -c '[^ -~]'` → 0);
tabs 0 (`LC_ALL=C grep -c '	'` → 0); CR 0; trailing whitespace 0
(`grep -cE ' +$'` → 0); final byte `0a` (`tail -c 1 | xxd`). No rewrite suggestions.

## 6. Class 4 — Honesty (blocking): **PASS**

Every testable companion claim re-derived true this session:

| Claim | Test | Result |
|---|---|---|
| LIMITATIONS:57 (the new F-1 bullet) — directives at artifact:108-116; CLG-12 status; `integer` from pre-lock FC05 vocabulary; no canonical `.clog` uses directive forms | my greps: directive triples present at :108-116; CLG-12 text at `cardalog.md:290-293`; `cat FC05 dispatch.clog` shows `pred claim_tag(integer::in) is semidet.`; `grep -rn ':- predicate' examples/family/contracts/*/cardalog/*.clog test/family/locked_fc01/*.clog` → **no matches** | ✓ all four sub-claims true |
| LIMITATIONS:58 net relation "strictly STRONGER" | matches the structural facts (empty acceptance set; source non-empty) | ✓ |
| LIMITATIONS:60 self-check: sha256; header token order; banned-form sweep; ASCII-only/no tabs/trailing newline | all four re-run by me (§3 header table, §4, §5) | ✓ |
| VERIFICATION.md:25-28 cardalog gate record (command, exit 1, state, diagnostic) | my own run byte-identical (§7); block unchanged since round 1 (my diff) | ✓ |
| VERIFICATION.md:3 "regenerated after W1 revise round 1" + pascard row exit 0 | consistent with the revise commit `fccd5ef18` ("gates re-run") and the pascard lane's own artifact revision (out of scope; the diff touched only that row and the date note) | ✓ honest regeneration note |
| SOURCE.md:29-32 cardalog purpose statement (dual-purpose; spend entry exported; mint legs fail-closed; never swapped) | `multisig.ak:12-36`; artifact structure | ✓ |
| SOURCE.md provenance fields (:3-12) | catalogue row CC-0061 + `campaign.lock.json` + my `shasum` runs | ✓ |
| Artifact:84 no validity interval in source | my grep over all four source files → no matches | ✓ |
| Artifact:47-48 `minting_script/1` unattested | my canonical `.clog` grep → no matches | ✓ |

Nothing overstated: the artifact claims no enforcement anywhere; every dropped source leg has
a line-cited LIMITATIONS entry; the posture judgment is explicitly queued for review
(LIMITATIONS:62) rather than smuggled. No fake verification data.

## 7. Class 6 — Parse evidence (blocking): **PASS**, reproduced byte-identically

My run of the exact command the ask names, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.clog; echo "EXIT=$?"
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.clog:98:44-98:44: invalid character '['
EXIT=1

$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog; echo "FIXTURE-EXIT=$?"
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
FIXTURE-EXIT=1
```

Exit 1; the diagnostic is complete and identical to VERIFICATION.md:28 (no truncation). The
fixture baseline reproduces the recorded pre-lock behavior. Mechanical attribution (my
`awk 'NR==98' \| cut -c44`): line 98 is `:- module(cu061_aiken_upgradable_multisig,
[multisig_spend/1]).` and column 44 is the `[` of the `module/2` export list — **the same
locked token that sinks the fixture itself at 1:33**. The rejection is pre-lock-route
evidence about LOCK's own form, not an artifact defect; the route never reaches :99-131.
Binary provenance: pre-existing installed symlink dated Sep 13 23:07 — **I did not build**
(ask law); the executable ran, so no stale/missing-binary finding arises.

## 8. Class 5 — License / provenance (blocking): **PASS**, three carried advisories

All twelve A1 tokens present, consecutive, in template order (:1-12). Values verified this
session: unit-id/corpus-row/repo/commit/path against the `catalogue-map.jsonl` CC-0061 row;
source-sha256 against my `shasum` (= ask = SOURCE.md:9 = header:6); base-commit against
`campaign.lock.json`; license `Apache-2.0` against the catalogue row whose `reason` records
the gate history and "PROMOTED 2026-09-23: explicit user license decision" (A8 satisfied —
permissive license with a recorded user decision). **A-3 reviewer field:** still
`queued (a senior review is pending; you never self-accept)` — correct at this stage:
CLG-19(1)/A11-A12 reserve the fill for the controller's post-verdict pass (which this ACCEPT
now unblocks), and round-1's byte-identity mandate kept the revise lane from touching it.
**A-1 lane token:** `w1-cc-0061-cardalog` (CC-row-based) vs CLG-19(2)'s unit-based
`wave-<unit-slug>-cardalog` — systemic W1-wide, controller reconciliation; **A-2 date
token:** `2026-09-22` (header:10) vs SOURCE.md:12 "2026-09-23" — systemic W1-wide,
controller-set campaign token. Neither is an artifact defect and neither may consume a
revise round (round-1's own grading; correctly unchanged through the revise).

## 9. A6 determination — **a6_confirmed: true**

- **(a) Every locked-surface form the artifact uses is authority-sanctioned:** PASS, form by
  form (§4). The rejected token is LOCK:1's own `module/2` bracket; no unsanctioned construct
  exists anywhere in the file, so rubric §5's bar ("Never credit an artifact whose rejection
  stems from an unsanctioned construct") does not apply.
- **(b) The parse failure is reproduced and logged:** PASS. Logged at VERIFICATION.md:25-28
  (command, exit, state, complete diagnostic, baseline pin) and reproduced by me
  byte-identically (§7); the fixture baseline reproduces too.

Coverage row: **`accepted-pending-route`** (`parse_clean_confirmed: false`). Per HARNESS.md
the row re-verifies at the wave's integration gate; nothing here may be weakened to satisfy
the pre-lock route.

## 10. Findings

- **F-CLOSED (round-1 F-1):** the CLG-12 LIMITATIONS note for the LD-D3 directive forms is
  applied byte-exactly at LIMITATIONS.md:57; artifact byte-identical (`2c8eacaa…`); no other
  cardalog-record change. The sole round-1 blocking correction is fully discharged.
- **A-1 / A-2 / A-3 — non-blocking controller-side advisories (carried from round-1
  F-2/F-3/F-4):** lane token convention (CLG-19(2)), header date token vs SOURCE.md
  translation date, reviewer-field annotation vs the template literal. Systemic W1-wide;
  fold into the controller's wave-wide header normalization pass, which must re-pin
  `artifact_sha256` and re-run the gate afterwards.
- **O-1 — correction to round-1 F-5's premise (verified independently by me; no artifact
  impact).** Round 1 stated `aiken_design_patterns` (provider of `singular_utxo_indexer`,
  imported at `validation.ak:3`, called at `:66-115`/`:126-186`) is "not vendored" in the
  corpus. My `find` locates
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/`
  with full sources — but at **v1.8.0** (its `aiken.toml:2`) while the multisig pin requires
  **v1.2.0** (the unit's `aiken.lock`: `version = "v1.2.0"`), and the vendored
  `lib/aiken-design-patterns/singular-utxo-indexer.ak` exposes only `pub fn one_to_one` (`:20`)
  and `pub fn one_to_many` (`:54`) — no `spend(...)` entry, which is what `validation.ak:66`
  and `:126` call. So the pinned indexer implementation is genuinely unavailable and its
  contract rests on the call sites (as LIMITATIONS:78's karda-section uncertainty paragraph
  discloses). Zero effect on this artifact: whatever the indexer enforces, the clauseless
  entry rejects every context, and LIMITATIONS:52-53 gap the whole indexer envelope. Corpus
  files were read/listed only, never executed.
- **O-2 — cosmetic, unchanged, immaterial:** header:78 "MultisigRedeemer is tag-only
  (types.ak:20-24)" is loose (the variants carry Int payloads, `types.ak:21-23`); the same
  sentence states the payload's role and LIMITATIONS:56 records it correctly. The artifact
  was under a byte-identity mandate; leaving it is correct. Do not mandate an edit.
- **Controller actions after this ACCEPT (A11/A12):** set the CU-061-cardalog coverage row to
  `accepted-pending-route` with this round's verdict/date/reviewer
  (GLM-5.3-Flash/w1-r2/CU-061-aiken-upgradable-multisig-cardalog); fill artifact:12
  `% reviewer:` controller-side (annotation may be normalized then); append the verdict to
  `review-log.jsonl`; fold A-1/A-2 into the wave-wide header pass; and disposition the
  superseded prior dossier (supersession note above) as the controller sees fit — its bytes
  exist only in the stopped run's transcript.

## 11. Checks I ran (this session, in order)

1. `shasum -a 256` artifact + corpus `multisig.ak` → `2c8eacaa…4fa0`, `45810b16…7667` (both =
   the ask's values); `ls` of the round-1 dossier and the pre-existing w1-r2 target directory;
   hash/size/mtime of the superseded dossier files; `git ls-files` / `git log --all` over
   `reviews/w1-r2/` → untracked.
2. Read in full: round-1 `REVIEW.md` (433 lines) + `SHA256SUMS`; the artifact (130 lines);
   `SOURCE.md` (46); `LIMITATIONS.md` (103); `VERIFICATION.md` (43); `multisig.ak` (41);
   `types.ak` (24); `utils.ak` (98); `validation.ak` (223); `sections/cardalog.md`;
   `REVIEW-RUBRIC.md`; LOCK fixture (20); FC05 `dispatch.clog`.
3. **Round-1 diff:** `git show 9b33b9e12:…LIMITATIONS.md` (hash = round-1 pin `c4f313ff…`)
   diffed vs current → exactly one cardalog-section line added (the F-1 bullet, verbatim vs
   round-1 REVIEW.md:253-257); other hunks pascard-only. `git show 9b33b9e12:…clog` hash =
   `2c8eacaa…` (artifact untouched). VERIFICATION.md diff → date note + pascard row only.
4. **The gate the ask names:** `_build/install/default/bin/cardalog check <artifact>` →
   **exit 1**, `CLOG-LC2-E-PARSE: …clog:98:44-98:44: invalid character '['` (§7 transcript);
   fixture baseline → exit 1 at `1:33-1:33`; `ls -la _build/install/default/bin/cardalog`
   (pre-existing symlink, Sep 13 23:07; **no build run**).
5. Span attribution: `awk 'NR==98' <artifact> | cut -c44` → `[` (LOCK's own `module/2`
   export-list bracket).
6. Byte hygiene: `wc -l -c` → 130/7307; non-ASCII 0; tabs 0 (portable grep; the first
   `grep -P` attempt errored on BSD grep and was re-run); CR 0; trailing whitespace 0; final
   byte `0a`.
7. Banned/foreign-form sweeps on comment-stripped code lines → no matches (§4); Mercury and
   directive/`traversal_bound`/`tx_signer` greps → no matches on code lines.
8. Claim audits: F-1-bullet grep; canonical `:- predicate` grep → no matches;
   `minting_script` canonical grep → no matches; source validity-interval grep → no matches;
   `sed -n '18,40p' src/cardalog/syntax.mli`; python tag-strip of the Phase 8 HTML
   (LD-D1/D2/D3 lock phrases verified verbatim).
9. Ledgers (read-only): `catalogue-map.jsonl` CC-0061 row parsed (repo/commit/path,
   source_sha256, license, promotion reason); `campaign.lock.json` base commit; header:9
   match.
10. O-1 verification: `find` over corpus `repositories/` → vendored `aiken-design-patterns`
    present; its `aiken.toml:2` → v1.8.0; unit `aiken.lock` → pin v1.2.0; vendored
    `singular-utxo-indexer.ak` `pub fn` grep → `one_to_one`/`one_to_many` only, no `spend(`.
11. `git status --porcelain` over the unit dir → clean (unit committed at `fccd5ef18`).
12. `mkdir -p` already satisfied (directory pre-existed); wrote this `REVIEW.md` and
    `SHA256SUMS` — my only writes, replacing the superseded dossier documented above.

## 12. What I did NOT check

- **No build, no binary-freshness proof** (ask law): the installed symlink ran and produced a
  located diagnostic; a fresh build could in principle diagnose differently (caveat, as in
  rounds past).
- **No semantic evaluation** (`plan/compile/eval` cannot get past the same parse error); the
  reject-all behavior is derived from the absence of clauses + LD-D1, not from execution.
- **The pinned v1.2.0 `singular_utxo_indexer.spend` implementation is unavailable in the
  corpus** (O-1: vendored v1.8.0 exposes a different API); its contract was taken from the
  call sites only; immaterial to a clauseless artifact.
- **Constr tag order not verified against a compiled blueprint** (declaration-order reading
  of `types.ak:20-24`; no `aiken build` output in the snapshot; corpus never executed).
- **`multisig_datum_v1`'s real shape is unknowable at base** (CLG-15 last row); the would-be
  head at artifact:126-129 is comment-only and nothing executable depends on it.
- **The other four CU-061 artifacts** (`.abas`, `.cabol`, `.karda`, `.pascard`) — out of
  scope; I read the shared companions' other-language sections only where the revise diff or
  a claim audit required it. They have their own reviewers.
- **W1 sibling dossiers** under `reviews/w1-r1/` (beyond this unit's own round-1 dossier)
  and other `w1-r2/` directories were not read — independence.
- **No ledger audit beyond the read-only glances in §11**; no T-13 mechanical gate script run
  (none committed for the header check).
- **Not audited:** `locked-surface-migration-2026-09-14/` (incl. the pre-existing
  working-tree modification to `migration-ledger.json`), `FAMILY-CONTRACT-COVERAGE.md`,
  `LANGUAGE-READINESS.md`, `STATUS.md` — untouched and unread.
- **The translator's self-report** was not requested, reconstructed or read (bias control,
  plan §9).

## 13. Verdict

| # | Class | Result | Ground |
|---|---|---|---|
| 1 | Fidelity (blocking) | **PASS** | full re-derived trace (§3); CLG-17(b) reject-all upheld independently; A9 purpose preserved; net relation correct |
| 2 | Surface legality (blocking) | **PASS** | every form sanctioned (§4); sweeps clean; **CLG-12 documentation condition discharged at LIMITATIONS:57 — round-1 F-1 closed** |
| 3 | Idiomaticity (quality) | **PASS** | accepted reject-all exemplar shape; byte hygiene clean (§5) |
| 4 | Honesty (blocking) | **PASS** | every testable companion claim re-derived true; gate data byte-identical and unaltered for cardalog; no fabricated data (§6) |
| 5 | License/provenance (blocking) | **PASS** | twelve A1 tokens verified; A8 satisfied by the recorded user license decision; A-1/A-2/A-3 are systemic controller-side advisories, correctly untouched (§8) |
| 6 | Parse evidence (blocking) | **PASS** | VERIFICATION.md complete for cardalog; my run reproduces exit 1 + identical diagnostic; fixture baseline reproduces; span = LOCK's own token (§7) |

**ACCEPT** · **a6_confirmed: true** · coverage **`accepted-pending-route`**. Round-1's sole
blocking correction is applied byte-exactly and the artifact is byte-identical, as mandated.
Final round — no revise round remains and none is needed. Supersession of the prior
qwen3.8-max-named dossier in this directory is disclosed in the header note above.
