# Senior review (W2 round 2 — final re-review) — CU-047-jpg-store-contracts-v3 × cardalog

**VERDICT: ACCEPT — coverage state `accepted-pending-route` (A6).** All three round-1
findings (F-1 blocking, F-2/F-3 minor) are verified applied **exactly** against the round-1
as-reviewed bytes (diffed against commit `c7aa7641c`, whose hashes match the round-1
dossier's SHA256SUMS pins byte-for-byte); nothing else in the artifact or the cardalog
companion section changed. All six rubric classes re-pass on the revised artifact; the
parse failure is reproduced byte-for-byte on sanctioned locked-surface forms only
(**a6_confirmed: true**, both limbs).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.clog`
  — 129 lines; sha256 `0748cb9a662a02268d0dc8876e4efc1abfff5260b50d8f9516bf1bfc3a6376f0`
  (my `shasum -a 256` run, this session) = the hash the ask records = `coverage.jsonl`
  CU-047/cardalog `artifact_sha256`.
- **Round-1 dossier:** `lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-047-jpg-store-contracts-v3-cardalog/REVIEW.md`
  (VERDICT REVISE; F-1..F-3 with exact corrections). Its SHA256SUMS pin the as-reviewed
  bytes: artifact `63f434d8…c73c`, LIMITATIONS.md `eabbd3fd…da0f`, SOURCE.md
  `1e2c69d0…01ed`. I recovered those exact bytes from commit `c7aa7641c` ("W2 review
  round 1 … verdicts integrated") — `git show c7aa7641c:<path> | shasum -a 256` reproduces
  all three pins — and diffed the revised files against them.
- **Reviewer:** model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md).
  W2 re-review round 2 (plan L-5: revise round 1 of ≤2; this is the final round). Campaign
  base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git cat-file -t` → `commit`,
  re-run this session). Review executed 2026-09-26. This reviewer is not the author lane,
  not the round-1 reviewer instance, and reviewed no other CU-047 artifact.

## 1. Round-1 corrections — verification against the prescribed edits

Diff basis: `git show c7aa7641c:…` (round-1 as-reviewed bytes) vs current working tree.

| Finding | Prescribed correction (round-1 dossier) | Revised state | Result |
|---|---|---|---|
| **F-1a (blocking)** — artifact net-relation sentence | artifact "strictly weaker than the source" → "strictly **stronger** than the source" (one-word edit) | Diff hunk 1/2 of the .clog: exactly that one-word change in the CLG-17 sentence, now `…clog:83` "% Net acceptance relation (CLG-17): strictly stronger than the source. The"; the operative gloss (:84-87) is untouched | **APPLIED EXACTLY** |
| **F-1b (blocking)** — LIMITATIONS.md cardalog bullet 1 | :37 "net acceptance strictly weaker than source" → "net acceptance strictly **stronger** than source" (one-word edit) | Diff hunk 1/2 of the cardalog section: exactly that one-word change (LIMITATIONS.md:37) | **APPLIED EXACTLY** |
| **F-2 (minor)** — comment arity typo | :117 "buy_tag/0" → "buy_tag/1" | Diff hunk 2/2 of the .clog: exactly that change, now `…clog:116` "Buy (tag 0) has no clause: buy_tag/1 is never"; matches the declaration (:100-102) and fact (:110) | **APPLIED EXACTLY** |
| **F-3 (minor)** — CLG-12 directive-forms note | append to the cardalog LIMITATIONS section the CU-017 model sentence: "the CLG-12 `predicate/argument/determinism` directive forms used for the new relations are authority-sanctioned supplemental forms, also not fixture-attested." | Diff hunk 2/2 of the cardalog section: that sentence, verbatim, appended to the existing pending-route bullet (LIMITATIONS.md:44). I re-read the model at CU-017 LIMITATIONS.md (cardalog bullet 1, file hash `3f6cc537…` = round-1 pin) — identical wording | **APPLIED** (sentence verbatim; integrated into the existing pending-route bullet rather than a standalone bullet — an equivalent placement, weighed and accepted) |

**Nothing else changed in scope:** the .clog diff contains exactly the two hunks above
(:83, :116); the LIMITATIONS.md cardalog section contains exactly the two hunks above
(:37, :44); SOURCE.md is byte-identical (`diff` exit 0). The same LIMITATIONS.md diff also
carries hunks in the **pascard** section (its own W2-r1 F-1 wire-ABI record and a reworded
net-relation sentence) — that is the sibling artifact's revise, outside this review's
scope; it touches no cardalog content.

**Direction correctness re-derived (not just the label):** I spot-read the source legs
this session (corpus read-only): ask.ak:40-43 `Buy { payout_outputs_offset } -> { … }`
(conditionally accepts a correctly-paying purchase) and ask.ak:90-93 `WithdrawOrUpdate ->
list.has(extra_signatories, datum.owner)` (owner-signature only). The artifact accepts a
strict subset of the source (WithdrawOrUpdate leg exact, `…clog:128-129`; Buy leg
fail-closed, no clause selects `buy_tag/0`-tag — fact kept at :110, no clause) — so
"strictly stronger" is the correct pinned-vocabulary direction word, consistent with the
gloss (:84-87 "no transaction is accepted here that the source would reject") and with the
sibling records (adabasic LIMITATIONS.md:9 "strictly stronger than source on Buy"; cabol
:25 "net acceptance relation strictly stronger than source").

## 2. Six-class re-score on the revised artifact

1. **Fidelity (blocking) — PASS.** The policy-bearing body is byte-identical to the
   round-1 as-reviewed bytes except the two corrected comment words; round-1's full
   element-by-element trace (dossier §1) stands. I re-verified the corpus snapshot is
   unchanged since round 1 (my `shasum -a 256` runs this session, each = the round-1
   SHA256SUMS pin): `ask.ak` `e92f64c7…b1bc3`, `utils.ak` `9b79d230…0d42`,
   `constants.ak` `d567616a…f8f4`, `types.ak` `a939ec48…6409`. The corrected sentence now
   labels the (correct, unchanged) record with the correct direction word.
2. **Surface legality (blocking) — PASS.** Unchanged code surface; every form sanctioned:
   module/2 + use_module ×2 + `plutus(v3)` + `export_validator/1` + `traversal_bound/2`
   (:89-95) = locked fixture skeleton (fixture `family_vesting_claim.clog:1-7`, hash
   `a806be07…` = round-1 pin, re-read this session); LD-D3 `predicate/argument/determinism`
   triples (:100-108) authority-sanctioned supplemental (CLG-12,
   `sections/cardalog.md:291-293` re-read, hash `f1a90c6b…` = pin); tag facts + dispatch
   clause (:110-113) = FC05 idiom verbatim (`dispatch.clog` re-read: `claim_tag(0).` /
   `selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).`, hash
   `192c3b9f…` = pin); nested schema head with named ignores (:121-127) = fixture:10-17
   form; `tx_signer/2` (:129) = fixture:18. Foreign/unsanctioned-syntax scans re-run on the
   revised file (this session): non-comment code lines carry no `->`, `;`, `!`, `::`,
   `call(`, `=..`, `\+` (the only `;`/`!` grep hits are prose inside `%` comments); no
   Mercury `pred …::… is …`; no cross-language spellings.
3. **Idiomaticity (quality) — PASS.** F-2 fixed; layout mirrors the accepted CU-017
   cardalog artifact (directive block → tag facts → dispatch → entry clause); naming per
   CLG-14; the corrected arity comment now agrees with the declarations it describes.
4. **Honesty (blocking) — PASS.** F-1 fixed; the mandatory CLG-17 record is now internally
   consistent (direction word = gloss = sibling records). VERIFICATION.md (regenerated
   2026-09-26) records the same diagnostic I reproduced byte-for-byte (§3); no fabricated
   gate data; judgment calls still disclosed as judgment calls (LIMITATIONS.md:50).
5. **License/provenance (blocking) — PASS.** Header (:1-12) unchanged and re-verified:
   unit-id `CU-047-jpg-store-contracts-v3`, corpus-row `CC-0047` (= units.jsonl
   `contract_id`, grepped this session), commit `de7365cb3f06421002cb692b1f86631c9e6c1a9e`,
   path `validators/ask.ak`, source-sha256 = my own run, license `Apache-2.0` (corpus
   LICENSE sha256 `adb848ac…f068` = round-1 pin, my run), purpose `spending`, base-commit
   exists. Round-1 advisories A-1 (lane token `w2-cu-0047-cardalog` vs coverage lane
   `w2-cu-047-cardalog`) and A-2 (date token 2026-09-24 vs assembly date 2026-09-26) are
   unchanged uniform cross-wave pins, controller-side reconciliations — not artifact
   defects, still advisories only.
6. **Parse evidence (blocking) — PASS; a6_confirmed TRUE.** See §3.

## 3. Parse evidence — my own reproduction (this session)

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.clog   (cwd /Users/angerman/Projects/zw3rk/cabol)
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.clog:89:41-89:41: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md:28 (cardalog section: exit 1,
`parse-rejected-route-prelock`) and to the ask's recorded state. `sed -n '89p' … |
cut -c41` → `[` (verified with `od -c`): the failure lands on the `module/2` export-list
bracket — the same sanctioned locked form on which the pre-lock route rejects the locked
fixture itself (HARNESS.md:74 baseline: exit 1, `CLOG-LC2-E-PARSE … 1:33 invalid character
'['`; hash `2bed4901…` = round-1 pin). **A6 both limbs hold:** (a) every locked-surface
form used is authority-sanctioned (§2); (b) the parse failure is reproduced and logged
(VERIFICATION.md + this dossier). Per the verdict law for this final round: coverage state
**`accepted-pending-route`** — not plain `accepted`, because the route rejects.

## Checks run (all this session, cwd /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` artifact → `0748cb9a…76f0` (matches ask + coverage.jsonl cardalog row).
2. `git show c7aa7641c:<path> | shasum -a 256` for the .clog, LIMITATIONS.md, SOURCE.md →
   `63f434d8…c73c`, `eabbd3fd…da0f`, `1e2c69d0…01ed` — byte-equal to the round-1 dossier's
   SHA256SUMS pins (as-reviewed bytes recovered).
3. `diff -u` round-1 bytes vs revised: .clog → exactly 2 hunks (:83 weaker→stronger; :116
   buy_tag/0→/1); LIMITATIONS.md cardalog section → exactly 2 hunks (:37 weaker→stronger;
   :44 CLG-12 sentence appended); pascard-section hunks noted as out-of-scope sibling
   revise; SOURCE.md → identical (exit 0).
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic above
   (byte-identical to VERIFICATION.md:28).
5. `sed -n '89p' <artifact> | cut -c41 | od -c` → `[`.
6. `shasum -a 256` over the style authorities and exemplars → all nine match the round-1
   pins (fixture `a806be07…`, PHASE8 `454ed2ab…`, REVIEW-RUBRIC `cf881b7a…`,
   sections/cardalog.md `f1a90c6b…`, HARNESS.md `2bed4901…`, FC05 `192c3b9f…`, FC06
   `be6e0bd4…`, CU-017 .clog `8ee06469…`, CU-017 LIMITATIONS.md `3f6cc537…`).
7. Re-reads: revised artifact in full (129 lines); round-1 dossier in full; REVIEW-RUBRIC;
   locked fixture `family_vesting_claim.clog` in full; FC05 `dispatch.clog` in full;
   CU-017 LIMITATIONS.md cardalog section (model sentence); sections/cardalog.md:285-300
   (CLG-12); HARNESS.md baseline (:39-77); revised LIMITATIONS.md and VERIFICATION.md in
   full; SOURCE.md in full.
8. Foreign-syntax greps on the revised artifact (full file and non-comment code lines
   89-129): no cut/conditional/disjunction/negation/metacall, no Mercury `pred …::…`,
   no cross-language spellings — clean (only prose `;`/`!` inside `%` comments).
9. `shasum -a 256` corpus snapshot: `ask.ak` `e92f64c7…b1bc3`, `utils.ak` `9b79d230…`,
   `constants.ak` `d567616a…`, `types.ak` `a939ec48…`, `LICENSE` `adb848ac…f068` — all =
   round-1 pins; spot-read ask.ak:35-50,:86-97 (Buy conditional leg; WithdrawOrUpdate
   owner-signer leg) re-grounding the F-1 direction correction.
10. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`.
11. Ledger greps (read-only): units.jsonl CU-047 row (`contract_id` CC-0047,
    `source_sha256` e92f64c7…, `license` Apache-2.0 — match header); coverage.jsonl
    CU-047/cardalog row (`artifact_sha256` 0748cb9a… = revised artifact; review "REVISE
    (W2 round 1) — corrections applied; round-2 re-review queued"; date 2026-09-26).

## What I did NOT check

- No corpus code executed (read-only law); no `dune build`/`make` run (ask law); no git
  writes; no ledger touched; no writes outside this dossier directory.
- The other four CU-047 sibling artifacts are not under review here; the pascard-section
  LIMITATIONS hunks in the same file belong to the pascard artifact's own re-review.
- I did not re-run the other languages' gates recorded in VERIFICATION.md (the ask names
  the cardalog gate only).
- `cardano_plutus_v1`/`cardano_plutus_v3` and `ask_datum_v1` module resolution remains
  structural pending-route at the base commit (round-1 dossier §"What I did NOT check");
  not re-derivable by me, not attempted.
- The translator's self-report: not seen, not requested (bias control, plan §9).
- Full re-reads of utils.ak/constants.ak/types.ak from round 1 were not repeated (their
  hashes are unchanged and the artifact body they ground is unchanged); I re-derived the
  F-1 semantics from direct ask.ak leg reads instead.
