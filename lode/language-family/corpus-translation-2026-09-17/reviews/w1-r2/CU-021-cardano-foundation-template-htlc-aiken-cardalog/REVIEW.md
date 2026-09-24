# Senior review (W1 round 2 — FINAL re-review) — CU-021-cardano-foundation-template-htlc-aiken × cardalog

**VERDICT: ACCEPT** — all four round-1 blocking corrections (C1–C4) are applied exactly
(C1 and C2 verbatim to the round-1 prescription; C3 and C4 verbatim with their two embedded
artifact line-references correctly recomputed to the revised numbering), the six rubric
classes pass on my own re-derivation, and the program text is byte-identical to the bytes
round 1 already scored (single diff hunk = the C1 header prose). **a6_confirmed: true**
(both limbs, §6): every locked-surface form the artifact uses is authority-sanctioned, and
the route rejection is reproduced byte-for-byte and logged. Because the route rejects, the
correct coverage state for the controller is **accepted-pending-route** (A6), not plain
`accepted`; `parse_clean_confirmed: false`. Findings below (A-1…A-4) are advisories only;
none blocks.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.clog`
  — 123 lines / 6244 bytes (my `python3` count; `wc -l` 123), sha256
  `5141331a120504dde15727524007935b2700d491631e33b79c3b28cc5de62b73` (my `shasum -a 256`
  run) = the hash the ask records = `coverage.jsonl` CU-021/cardalog `artifact_sha256` =
  `git show HEAD:<artifact> | shasum -a 256` (HEAD `fccd5ef18`, the W1 revise-round-1
  commit; `git status --porcelain` on the unit dir is empty).
- **Round-1 pinned bytes:** `git show 6697c680e:<artifact>` → sha256
  `a5089f8a51c23500a7ad207fb5944fe3bd60cd5f2ea05f3a0cc1e7f4301a4994` = line 1 of
  `reviews/w1-r1/CU-021-…-cardalog/SHA256SUMS` (re-read this session). I diffed the revised
  file against those bytes (§1): exactly one hunk, the C1 header replacement.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/htlc/onchain/aiken/validators/htlc.ak`
  — read **in full** this session (43 lines); sha256
  `5068f8f728037e0958c3b1fdf20f51e3a55a771f33e8a42ab46acce4ab2f74ca` (my run) = artifact
  header :6 = `SOURCE.md`:9 = `catalogue-map.jsonl` CC-0021 `source_sha256` = `units.jsonl`
  CU-021 `source_sha256` = the hash the ask records.
- **Companions audited as claims, credited as none:** `SOURCE.md` (byte-identical to its
  round-1 committed bytes — empty `diff` against `git show 6697c680e:…`), `LIMITATIONS.md`
  (diff vs round 1: exactly the cardalog C1-tail/C2/C3/C4 hunks, plus karda-cell hunks from
  the sibling karda revise lane — not this artifact's scope), `VERIFICATION.md`
  (regenerated per its :3; cardalog diagnostic updated `73:57`→`78:57`). Bias control
  (plan §9): the translator's self-report is not in the repo and was not requested or
  reconstructed.

## Reviewer identity

- Model **GLM-5.3-Flash** (Z.AI individual coding plan, the session model), fresh context;
  review date pin **2026-09-22** (given by the ask; session executed 2026-09-24); reviewer
  lane `reviewer cu-021 x cardalog`; **W1 RE-REVIEW round 2 (campaign plan T-21/L-5, FINAL
  revise round)** after controller-applied revise-round-1 corrections; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= `campaign.lock.json:campaign_base_commit`,
  re-read this session = artifact header :9 = `VERIFICATION.md`:4 = coverage row
  `baseline_pin`). Interim reviewer per the user's 2026-09-23 directive while the
  qwen3.8-max quota is exhausted (resets 2026-10-04); the corpus plan's §7 originally
  specified this pairing, so same-family review is the plan's original design, not a
  relaxation.
- Reviewer is not the author lane (`w1-cc-0021-cardalog`, artifact header :11) nor the
  revise lane (`w1-r1-revise (2026-09-23)`, coverage row `revision`) — plan I-6/L-5. The
  round-1 verdict (REVISE, reviewer qwen3.8-max, `a6_confirmed: true`) was re-confirmed at
  `review-log.jsonl:88` (my read) before I formed my own judgment; the round-1 dossier
  (`reviews/w1-r1/CU-021-…-cardalog/REVIEW.md` + `SHA256SUMS`) was read in full as the ask
  directs, to obtain the corrections and the pinned bytes.
- **A-1 (provenance honesty, controller-relevant):** this dossier directory already
  contained a `REVIEW.md` + `SHA256SUMS` (mtime 2026-09-23 23:31/23:32; sha256 of the
  replaced files, taken before overwrite:
  `REVIEW.md` `c9e305db3448ee48314e9cb8acf09e3949ed34e2e79fd10a54920d33df82fb26`,
  `SHA256SUMS` `f12fdfe9d42a6c5df11ea5db15f3c2b326ddaee85d93a6f294b99f7a3b287d47`) naming
  **qwen3.8-max** as reviewer. I could not verify who produced them and I did not adopt
  their verdict; I re-derived every finding below from the artifact, the corpus source, the
  style authorities and the rubric, and I replaced both files with this review, whose
  provenance names GLM-5.3-Flash per the 2026-09-23 directive (never misstate reviewer
  provenance). The controller may want to sweep other pre-quota-exhaustion w1-r2 dossiers
  for the same mislabel.
- **Writes:** only this dossier directory (`REVIEW.md`, `SHA256SUMS`). No ledger touched
  (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md` read only); no `src/`, `test/`, `Makefile`, `examples/`
  write; artifact and unit docs unmodified; no corpus write; no corpus code executed;
  **no `dune build`, no `make`**. Scratch files only in `/tmp` (round-1 byte snapshots
  extracted via `git show` for diffing) — disclosed; nothing outside this dossier was
  created or modified inside the repo or the corpus.

---

## 1. Round-1 corrections — each verified against the pinned bytes

`diff -u` of the revised artifact against `git show 6697c680e:<artifact>` (pinned
`a5089f8a…4994`, verified equal to the w1-r1 dossier pin): **one hunk** (`@@ -61,11
+61,16 @@`), header lines 64–72 — the old five-line "weaker than the source" block replaced
by the nine-line round-1 C1 text, **verbatim including every witness citation**
("STRICTLY STRONGER than the source - a narrowing only, never a widening"; the datum-absent
witness `htlc.ak:19` + `pycardano/htlc.py:402,510`; the "neither weaker nor stronger"
WITHDRAW-arm sentence), with the surviving "% Tag dispatch over …" sentence re-attached.
Net header growth +5 lines (118→123), which moves the first locked form from :73 to :78.
Round 1 predicted the diagnostic would move (it estimated `:76:57` from a +3-line count;
the applied text is its own verbatim block, so the actual position is `:78` — which
`VERIFICATION.md` and the coverage row record correctly). Artifact lines 77–123 (the entire
program: skeleton, directives, tag facts, dispatch, clause) are byte-unchanged.

- **C1 (artifact side)** — applied verbatim (the diff hunk above).
- **C1 (LIMITATIONS side)** — `LIMITATIONS.md:37-42` matches the round-1 prescribed text
  verbatim ("Net acceptance relation: STRICTLY STRONGER than the source (narrowing only)…",
  witnesses `pilot-t17 REVIEW.md:93; CU-017 LIMITATIONS:24; this unit's cabol :28
  "stronger (rejects)" and karda :53 "strictly stronger"`). I re-verified the substance of
  every witness myself: `reviews/pilot-t17/REVIEW.md:93` "one tick weaker than vodka's
  F > t" (weaker = accepts-more ✓); CU-017 cabol `LIMITATIONS.md:24` "strictly weaker,
  never stronger" ✓; this unit's cabol `:28` "stronger (rejects)" ✓; the karda "strictly
  stronger" sentence present (see A-2 for its moved line number).
- **C2** — `LIMITATIONS.md:46-51` adds the datum-required entry verbatim. I re-read the
  driver lines myself: `htlc.py:402` "No datum is used — the validator's `_datum` arg is
  Option<Data> and is ignored." ✓; `htlc.py:510` `datum=None,  # no datum was attached at
  lock time` ✓; `htlc.ak:19` `_datum: Option<Data>` and the spend body never mentions it ✓.
- **C3** — `LIMITATIONS.md:52-57` appends the CLG-12 note to the pending-route tag-dispatch
  entry (the round-1 prescription's sanctioned alternative), verbatim except the embedded
  line reference reads `artifact :91-99` where the prescription said `:86-94` — **correct**,
  because the +5 header shift moved the directive block; artifact :91–:99 is exactly
  `:- predicate(guess_tag/1).` … `:- determinism(selected_withdraw/1, semidet).` (my read).
- **C4** — `LIMITATIONS.md:58-62` adds the Constr-presumption entry, same situation: says
  `artifact :101-102` (prescription: `:96-97`) — **correct**; artifact :101–:102 is exactly
  `guess_tag(0).` / `withdraw_tag(1).`. Its no-blueprint claim re-verified: my `find` over
  `htlc/onchain/aiken/` lists exactly `aiken.lock`, `aiken.toml`, `README.md`,
  `validators/htlc.ak` — no `plutus.json`; `htlc.ts:18-20` resolves
  `PLUTUS_JSON ?? ../../onchain/aiken/plutus.json` ✓.
- **C5 (round-1 controller discretion, not a lane correction)** — header :12 still reads
  `reviewer: queued (a senior review is pending; you never self-accept)`. Round 1 ruled
  this wave-wide drift the controller may normalize in one pass; it did not, which round 1
  explicitly permitted ("that is the only circumstance in which this becomes a lane
  correction"). The required datum remains correct: `queued`, no self-filled reviewer id —
  and per CLG-19.1 the controller fills it only after ACCEPT, which the revised bytes do
  not yet have (this review is their first). Not a finding.

## 2. Class 1 — Fidelity (blocking): **PASS**

I re-traced the source (read in full) against the unchanged program text; every
policy-bearing element is in the artifact or in a cardalog `LIMITATIONS.md` entry:

| Source (my read) | Content | Artifact | Verified this session |
|---|---|---|---|
| `htlc.ak:17` | validator params secret/expiration/owner | datum fields `htlc_datum(_SecretDigest, Expiration, Owner)` :117 | ✓ relocation CLG-19.3, disclosed header :52-62 + `LIMITATIONS.md:44`; order = application order `htlc.py:264-265` "secret (bytes) → expiration (int) → owner (bytes)" (re-read, verbatim) |
| `htlc.ak:12-15` | `GUESS{answer}` / `WITHDRAW` | tag facts :101-102 + presumption record (C4) | ✓ declaration order |
| `htlc.ak:18-23` | `spend(…, _datum: Option<Data>, …)` | head `spending_script(_TxOutRef, just(htlc_datum(…)))` :116-117 | ✓ purpose **spending** never swapped; datum-required tightening now recorded (C2) |
| `htlc.ak:24` | `extra_signatories, validity_range` | `tx_signer(TxInfo, Owner)` :121, `tx_validity_start(TxInfo, From)` :122 | ✓ |
| `htlc.ak:26-29` | GUESS: `sha2_256(answer) == secret` only | fail-closed: `guess_tag(0).` kept, **no clause selects it** | ✓ CLG-17(b); both inexpressible halves recorded (`LIMITATIONS.md:43`) |
| `htlc.ak:30-36` | WITHDRAW: `valid_after(…, expiration)` ∧ `key_signed(…, owner)` | one clause :112-123 with **both** conjuncts | ✓ nothing added, dropped, or inverted |
| `htlc.ak:40-42` | `else(_) { fail }` | head matches only `spending_script/2` + `just/1` | ✓ ordinary clause failure (LD-D1, my Phase 8 read: "A head mismatch is ordinary clause failure") |
| `htlc.ak:4` | `valid_before` imported, never used | nothing added | ✓ my read of both source arms: no upper-bound constraint exists; header :49-50 + `LIMITATIONS.md:65` record it |

**Time fence:** `htlc.ak:34` calls vodka `valid_after`; CLG-16 (my read,
`sections/cardalog.md:359-389`) pins sidan-lab/vodka **0.1.23** (aiken.toml :19-20 and
aiken.lock :9-12, both re-read) **STRICT** on the effective lower bound and mandates
`From > …` over `tx_validity_start/2`, with CU-041 `.clog:92-93` as its DO — I re-read
those lines: `tx_validity_start(TxInfo, From),` / `From > LockUntil.`. Artifact :123 is
`From > Expiration` ✓. Drivers re-verified verbatim: `htlc.ts:222` "invalidBefore must be
strictly past expirationSlot"; `htlc.py:503` "validity_start must be strictly after
expiration_slot for valid_after to pass"; `htlc.py:504`
`validity_start = max(expiration_slot + 1, tip_slot - 5)`; the source's own comment
`htlc.ak:30-32` states the strict intent.

**Net relation (post-C1), my own accept-set walk:** the program accepts a strict subset of
the source's accept set — every GUESS redeemer rejects (no clause selects the tag fact);
a spend whose output carries no decodable `htlc_datum` rejects (head requires `just/1`)
though the source judges such spends on the redeemer alone; and nothing this program
accepts is one the source rejects (the WITHDRAW conjunction is identical under a datum
carrying the applied instance values; non-spending purposes fail the head in both).
"STRICTLY STRONGER … a narrowing only, never a widening" is therefore correct in the
campaign's pinned vocabulary, and the sentence also carries the required
"neither weaker nor stronger" arm — CLG-17's model shape. Entry semidet per LD-D1: one
clause, no disjunction, `selected_withdraw/1` semidet, `tx_signer/2` membership with
`Owner` bound from the head, `tx_validity_start/2` semidet, one comparison after both
sides are ground. No silent simplification; purpose never swapped.

## 3. Class 2 — Surface legality (blocking): **PASS**

Form-by-form, each checked this session against the authority text (not round 1's say-so):

| Artifact | Form | Sanction (my check) |
|---|---|---|
| :1-76 | `%` comments only | CLG-01; Phase 8 §CardaLog actions "percent comments" (my read) |
| :78 | `:- module(cu021_cardano_foundation_template_htlc_aiken, [htlc_redeem/1]).` | fixture :1 verbatim shape; CLG-02 |
| :79-80 | `:- use_module(cardano_plutus_v3).` / `:- use_module(htlc_datum_v1).` | fixture :2-3 shape; `<contract>_datum_v1` convention; unresolvable imports are the CLG-15 register row, disclosed `LIMITATIONS.md:63` |
| :82-84 | `:- plutus(v3).` / `:- export_validator(htlc_redeem/1).` / `:- traversal_bound(tx_signer/2, signatories_of(1)).` | fixture :5-7 verbatim; CLG-03/CLG-13; LD-D2 (my read: "Unknown, duplicate, unused, or contradictory bounds are located errors") — the bound **is used** at :121 |
| :91-99 | `:- predicate/1`, `:- argument/4`, `:- determinism/2` | **LD-D3 verbatim** (my Phase 8 read: "Use Prolog-shaped directives. Do not import Mercury declaration syntax", with `:- predicate(…)` / `:- argument(…, n, type, in/out)` / `:- determinism(…, semidet/nondet)` exemplars); CU-017 `.clog:36-50` accepted precedent (re-read, byte-shape identical); CLG-12's required note now present (C3) |
| :101-102 | `guess_tag(0).` `withdraw_tag(1).` | CLG-08 DO; FC05 `dispatch.clog` `claim_tag(0). cancel_tag(1).` (re-read); CU-017 :52-54 |
| :104-106 | `selected_withdraw(Action) :- tx_redeemer_constr(Action), withdraw_tag(Action).` | CLG-08; FC05/FC06 dispatch selectors (re-read); CU-017 :56-57; pending-route status recorded (`LIMITATIONS.md:52`) |
| :112-118 | head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(htlc_datum(…))))` | fixture :10-17 same nesting (schema tags/arities per LD-D1, my read: context 0/3, Spending 1/2, Just 0/1); CLG-04 |
| :121 | `tx_signer(TxInfo, Owner)` | CLG-06; fixture :18 |
| :122-123 | `tx_validity_start(TxInfo, From), From > Expiration.` | CLG-07 + CLG-16 DO; fixture :19-20 shape with the helper-mandated `>` |

- **No invented syntax, no cross-language leakage.** My `python3` scan of all 123 lines:
  **zero** non-ASCII code points. My read found no `/* */`, `#`, q-style application, no
  `->`, `;`, `!`, `once/1`, `findall/3`, `forall/2`, negation, `assert/retract`, `call/1`,
  `=..`, aggregates, dossier-draft forms, inline schema declarations, no `:- import/include/
  uses/purpose`, no Mercury `pred … is …`, no embedded UPLC, no expected-answer table.
  (`->` appears only inside `%` comment prose at :54 as source-order prose.)
- **`out`+`semidet` on `selected_withdraw/1`** is not the LD-D3 enumerator shape (out +
  finite `nondet`); it is a semidet tag test that happens to produce the tag — exactly the
  accepted CU-017 declaration shape. Legal; noted so it is not re-litigated.
- **`_SecretDigest`** names data this clause does not consult (the only clause is
  WITHDRAW); CLG-05's ban is on binding data the clause *uses*; CU-041 :74/:76 precedent
  (re-read: `_LockUntil`, `_Beneficiary`, `_Owner` in non-consulting clauses).
- **Unresolvable imports disclosed, not fabricated:** `cardano_plutus_v3` /
  `htlc_datum_v1` are CLG-15 register rows ("not yet resolvable product libraries at the
  campaign base commit → A6 accepted-pending-route"); `LIMITATIONS.md:63` records exactly
  that — the fixture's own situation (`vesting_datum_v1`).

## 4. Class 3 — Idiomaticity (quality): **PASS**

Locked directive skeleton in the locked order; provenance-plus-technical `%` header on the
CU-041 model; clause-adjacent comments (:86-90, :108-111) on the fixture-:9 model; 4-space
continuation alignment in the head matching fixture :14-15; lowercase snake_case,
meaning-carrying uppercase variables, `name/arity` indicators (CLG-14); signer-then-time
body order as the fixture; entry selected only by `export_validator/1`, no name-driven
semantics (CLG-03/CLG-14). The multi-line `selected_withdraw/1` (:104-106) matches the
fixture's wrapped-clause layout (CU-017's one-liner is equally sanctioned). The C1
insertion leaves a short wrapped comment line at :73 — cosmetic only, no rule bears on it.
Entry atom `htlc_redeem/1` is free per CLG-03 and describes the policy; the lane's rename
flag (`LIMITATIONS.md:68`) stays a controller option. No rule-id finding.

## 5. Class 4 — Honesty (blocking): **PASS**; every testable claim re-audited this session

| Claim | My test | Result |
|---|---|---|
| Source sha256 (header :6, SOURCE.md:9) | `shasum -a 256` on the corpus file | ✓ `5068f8f7…f74ca`, = catalogue + units ledgers |
| Artifact sha256 (ask, coverage row) | `shasum -a 256` + `git show HEAD:\|shasum` | ✓ `5141331a…2b73` both; unit dir worktree clean |
| Round-1 pinned bytes | `git show 6697c680e:\|shasum` vs w1-r1 `SHA256SUMS:1` | ✓ `a5089f8a…4994` both |
| C1 witnesses: pilot-t17 `:93`, CU-017 cabol `LIMITATIONS:24`, this unit cabol `:28`, karda "strictly stronger" | read each | ✓ all land in substance (karda moved :53→:74 — A-2, no fact misstated) |
| C2 witnesses: `htlc.ak:19`, `htlc.py:402`, `:510` | `sed -n` ranges | ✓ verbatim |
| C3 witnesses: LD-D3 exemplar text; CU-017 `.clog:36-50`; FC05/FC06 dispatch declarations | Phase 8 + file reads | ✓ |
| C4 witnesses: `htlc/onchain/aiken/` contents (4 files, no blueprint); `htlc.ts:18-20`; `htlc.ak:12-15` | `find` + reads | ✓ |
| Header citations: `htlc.py:8-11` params, `:264-265` order, `:428` GUESS check, `:487` `validity_start > expiration_slot`, `:503-504` strict + `max(+1,…)`; `htlc.ts:23`, `:222`; `aiken.toml:19-20`; `aiken.lock:9-12`; source lines 6-10/12-15/26-29/30-36/40-42/:4/:17/:19 | `sed -n` each range; `htlc.ak` full read | ✓ every reference lands on the claimed content |
| "sha256_eq/2 is pre-lock FC06 surface only" (header :29, `LIMITATIONS.md:43`) | `grep -rl sha256_eq --include='*.clog'` repo-wide | ✓ under `examples/family/` only FC06 `dispatch.clog` (+ its `_build` copy); the W1 cardalog cells that match mention the gap in `%` prose, none is a locked/canonical attestation |
| cocktail/vodka sources absent from snapshot (`LIMITATIONS.md:68`) | my `find` over all corpus repositories for `*vodka*`/`*cocktail*` | ✓ zero hits |
| License MIT; A8 hygiene | hashed both LICENSE copies; catalogue/units rows | ✓ both `8e789817…678f`, "MIT License", "Copyright (c) 2025 Cardano Foundation"; row MIT in both ledgers; no GPL ruling needed |
| Wave membership | `waves/W1-selection.md:62` | ✓ CU-021 row 7, MIT, correct repo::path |
| Round-1 verdict record | `review-log.jsonl:88` | ✓ REVISE, a6_confirmed true, reviewer qwen3.8-max |
| Parse evidence | my own runs (§6) | ✓ byte-identical |

No overstated fidelity claim, no missing drop-record, no fabricated verification data.
`SOURCE.md`'s "Provenance verified by lane: yes" remains a private process claim I cannot
replay; every recorded **value** in it is independently correct, which is the testable
substance.

## 6. Class 5 — License/provenance and Class 6 — Parse evidence: **PASS**

**A1 header** (:1-12): all twelve template keys present in order — unit-id ✓, corpus-row
`CC-0021` ✓, source-repo ✓, source-commit `cbc86fc5…` ✓ (= catalogue), source-path ✓,
source-sha256 ✓ (recomputed), `license: MIT` ✓, `purpose: spending` ✓ (never swapped, A9),
`base-commit` ✓ (= lock pin), `date: 2026-09-22` ✓ (work-order pin, uniform wave-wide),
`lane` (A-4), `reviewer: queued` ✓ (C5 ruling in §1).

**Parse evidence — my own runs (the ask-named command, from the repo root):**

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.clog:78:57-78:57: invalid character '['
EXIT=1
```

Byte-identical to `VERIFICATION.md:28`, to the first diagnostic line the ask records, and
to the refreshed `coverage.jsonl` CU-021/cardalog `diagnostic`; `exit 1` = the recorded
`parse_exit`; mechanical state `parse-rejected-route-prelock` as recorded. Position
arithmetic (my `python3`): artifact line 78 is the 73-char
`:- module(cu021_cardano_foundation_template_htlc_aiken, [htlc_redeem/1]).`; char 57 = `[`
— the fixture's own `module/2` export-list bracket, the first locked-surface form in the
file.

Baseline, fixture integrity first: fixture sha256
`a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` =
`campaign.lock.json:locked_fixture_digests.family_vesting_claim.clog` (my re-read) =
`sections/cardalog.md:7`. Then:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
FIXTURE_EXIT=1
```

= `campaign.lock.json:route_baseline_observation.per_language_baseline.cardalog`
(exit_on_locked_fixture 1, same code and token; my re-read). The byte-locked fixture is
rejected by the same route, same error code, same token, at the same construct (fixture :1
char 33 is its `[`). The artifact's rejection is therefore the pre-lock route refusing the
locked `module/2` spelling, not an unsanctioned form in this artifact.

**Executable currency (ask law: record a missing/stale executable rather than build).** I
did not build. `_build/install/default/bin/cardalog` →
`_build/default/src/cardalog/cardalog_main.exe` (mtime Sep 14 08:45; my `python3
os.path.realpath` + `ls`). `find src -type f -newer <exe>` returns exactly three files —
`src/parser/parse.ml`, `src/parser/parser.mly`, `src/parser/syntax_helper.ml` (commit
`76ceb999c`, 2026-09-14 09:59; my `git log -1 -- src/parser src/cardalog`). `cabol.parser`
is **not** in cardalog's dependency closure: `src/cardalog/dune:8,16` list
`cabol.backend cabol.cps cabol.common cabol.kernel cabol.family_evidence` /
`cabol.cardalog cabol.backend …` (+ zarith/unix/yojson), and my grep for `cabol.parser`
over the closure dirs' dune files is 0 everywhere except one reference in `src/cps/dune`
(the separate `test_cps` executable stanza). No `src/cardalog/` file is newer than the exe
(`git log -1 -- src/cardalog` = `c2303a46e`, 2026-09-13 23:46). The binary is current with
respect to its own closure; I could not verify the gate against a from-HEAD build, and I
say so rather than claim it.

**A6 determination: `a6_confirmed = true`.**
- Limb (a) — *the rejected forms are sanctioned*: §3's table maps every construct in the
  revised file to the locked fixture, the Phase 8 LD-D1–LD-D4 text, CLG-01…CLG-19, or an
  ACCEPTed cardalog cell; the rejected token is the fixture's own `module/2` bracket. No
  unsanctioned construct exists, so this is not the forbidden "rejection stems from an
  unsanctioned construct" case (rubric §5).
- Limb (b) — *the failure is reproduced and logged*: reproduced above; logged at
  `VERIFICATION.md:23-28` with command, exit, mechanical state and diagnostic, refreshed
  by the controller for the revised bytes.

**Consequence for the controller:** verdict ACCEPT with the route rejecting ⇒ coverage
state **accepted-pending-route** (A6), `parse_clean_confirmed: false`. Never downgrade the
artifact to the pre-lock surface to satisfy today's route (rubric §5, style read-first).

## 7. Advisories (non-blocking; controller-owned unless stated)

- **A-1** — dossier provenance (see Reviewer identity): pre-existing qwen-labelled round-2
  files were present in this directory; replaced by this GLM-5.3-Flash review (original
  hashes recorded there). Controller may sweep sibling w1-r2 dossiers from the same window
  for reviewer-provenance labels.
- **A-2** — `LIMITATIONS.md:41` (cardalog C1 entry) cites "**karda :53**" for the sibling
  "strictly stronger" witness; the sibling karda revise (same commit) moved that cell's
  net-relation bullet to `LIMITATIONS.md:74` (my grep: "strictly stronger" at :74). The
  witness exists and says what the entry claims; the round-1 prescription was applied
  verbatim as required, and the drift was caused by the *other* cell's edit. Controller may
  sweep the cross-reference in a docs pass. Not a direction or witness error; no fact
  misstated.
- **A-3 (= round-1 C5)** — header :12 reviewer-token parenthetical; wave-wide template
  drift, controller normalization per round 1. `queued` itself is correct (CLG-19.1: the
  controller fills the field only after ACCEPT; the revised bytes' first review is this
  one). A lane-side edit would violate CLG-19.1.
- **A-4 (= round-1 O-1)** — header lane `w1-cc-0021-cardalog` vs coverage
  `w1-cu-021-cardalog`; CLG-19.2 prefers the unit-based id matching the ledger. Round 1
  adjudicated it systemic/wave-wide and controller-owned with pilot precedent, and it was
  not among this cell's round-1 corrections; nothing about it changed between rounds. A
  single-cell final-round REVISE on a standing controller-owned reconciliation would be
  inconsistent with that adjudication — recorded for the controller's normalization pass.

## 8. Checks run this session (all executed by me, in this ask)

1. `shasum -a 256` on: the artifact; the corpus `htlc.ak`; the locked fixture; both LICENSE
   copies; the Phase 8 HTML (= `campaign.lock.json:phase8_authority_digest`); the rubric;
   `sections/cardalog.md`; HARNESS.md; the w1-r1 dossier pair; the five ledgers; the unit
   companions; FC05/FC06 dispatch; CU-017/CU-041 artifacts; the pre-existing dossier files
   before overwrite. All recorded in `SHA256SUMS`.
2. `git log -1` (HEAD `fccd5ef18`); `git show 6697c680e:<artifact> | shasum -a 256`;
   `git show HEAD:<artifact> | shasum -a 256`; `git status --porcelain` on the unit dir
   (empty); `diff -u` of pinned-round-1 vs revised artifact (one hunk); `diff -u` of
   round-1 vs revised `SOURCE.md` (empty), `LIMITATIONS.md` (C1-tail/C2/C3/C4 + karda
   hunks), `VERIFICATION.md` (date + diagnostic hunks).
3. The ask-named gate: `_build/install/default/bin/cardalog check <artifact>` → exit 1,
   `:78:57-78:57 invalid character '['`; same binary on the locked fixture → exit 1,
   `1:33-1:33 invalid character '['`.
4. `python3`: artifact byte/line count (6244/123), non-ASCII scan (NONE), line-78/col-57
   arithmetic; Phase 8 HTML tag-stripped and the CardaLog actions LD-D1–LD-D4 + FAM-1/FAM-2
   read in full.
5. Ledger reads (read-only): `campaign.lock.json` (base commit, fixture digest, cardalog
   route baseline, phase8 digest); `coverage.jsonl` CU-021/cardalog row in full;
   `catalogue-map.jsonl` CC-0021; `units.jsonl` CU-021; `review-log.jsonl:88`.
6. Citation re-reads: `htlc.py` :8-11 / :262-266 / :400-404 / :426-429 / :486-488 /
   :502-511; `htlc.ts` :16-24 / :220-224; `aiken.toml` :4-6/:19-20; `aiken.lock` :9-12;
   `find` over `htlc/onchain/aiken` (exactly 4 files); corpus-wide `find` for
   vodka/cocktail (zero hits); `grep -rl sha256_eq --include='*.clog'` repo-wide.
7. Precedent reads: `test/family/locked_fc01/family_vesting_claim.clog` (full);
   `FC05-…/dispatch.clog` and `FC06-…/dispatch.clog` (heads); CU-017 `.clog` :30-70;
   CU-041 `.clog` :70-93; `pilot-t17/REVIEW.md:88-96`; CU-017 cabol `LIMITATIONS.md:22-26`;
   this unit's cabol `:28` and karda net-relation bullet; `waves/W1-selection.md:62`.
8. Executable-currency audit: `python3 os.path.realpath` + `ls` on the exe; `find src -type
   f -newer <exe>`; `src/cardalog/dune` and `src/cps/dune` reads; `grep cabol.parser` over
   the closure dirs' dune files; `git log -1 -- src/cardalog src/parser`.
9. `grep -c . / grep -n "CU-021"` over `review-log.jsonl`; `grep "strictly stronger"` over
   this unit's `LIMITATIONS.md` (A-2 relocation).

## 9. What I did NOT check (stated, not guessed)

- **No build, no `dune exec`, no `make`** (ask law). Gate runs used the prebuilt binary;
  staleness audited against the dune closure (§6), not rebuilt.
- **No semantic machine check.** Nothing was compiled to UPLC or executed; the WITHDRAW
  equivalence, the boundary reading and the semidet argument (§2) are hand evaluations
  against CLG-16's pinned reduction and LD-D1's text. No route exists at base for the
  locked surface.
- **Future schema products unverified.** `cardano_plutus_v3` and `htlc_datum_v1` do not
  exist at the base commit, so the signatures/modes/determinism of `tx_signer/2`,
  `tx_validity_start/2`, `tx_redeemer_constr/1`, and the `htlc_datum/3` field types/order
  are unverifiable here (CLG-15 register row; `LIMITATIONS.md:63` says the same). My §2/§3
  judgments on those rest on the style guide, LD-D1/LD-D3, the fixture and the accepted
  precedents.
- **vodka 0.1.23 helper text not read** — not vendored in the corpus (my `find`: zero
  hits); I relied on CLG-16's adjudicated pin and the in-snapshot drivers. No network
  fetch.
- **Corpus code never executed** (read + `shasum`/`find`/`grep`/`sed` only).
- **Sibling languages not reviewed.** The adabasic/cabol/karda/pascard cells of CU-021 are
  other reviewers' asks; I read their `SOURCE.md`/`LIMITATIONS.md` sections only where they
  bear on this artifact's records (C1 witnesses, A-2, consistency). No other r1/r2 dossier
  was opened beyond this cell's own round-1 dossier (ask-directed).
- **Private lane-process claims** ("Provenance verified by lane: yes") not replayable;
  audited their recorded values instead.
- **Translator self-report** never requested or reconstructed (bias control, plan §9).
- **Ledgers not written.** Recording this verdict, the `accepted-pending-route` state and
  reviewer identity in `coverage.jsonl`/`review-log.jsonl` is the controller's (A11/A12).

## 10. Six-class score summary and verdict

| Class | Score | Blocking findings |
|---|---|---|
| 1 Fidelity | **PASS** | none — full traceability re-derived (§2); C1/C2/C4 records complete and direction-correct |
| 2 Surface legality | **PASS** | none — every form sanctioned (§3) on the revised bytes; C3 note present |
| 3 Idiomaticity | **PASS** | none (§4) |
| 4 Honesty | **PASS** | none — every testable claim, including all new record text, re-verified (§5); A-2 is a stale line-ref with no fact misstated |
| 5 License/provenance | **PASS** | none blocking; advisories A-3/A-4 (§7), all controller-owned |
| 6 Parse evidence | **PASS** | none — reproduced byte-for-byte (§6) |

**Verdict: ACCEPT** (final round; rubric §2 — zero findings in all six classes; round-1
corrections C1–C4 all applied exactly). **a6_confirmed: true.** The controller records
**accepted-pending-route** (the route still rejects the locked `module/2` form at base),
`parse_clean_confirmed: false`, reviewer GLM-5.3-Flash, and post-revise sha256
`5141331a120504dde15727524007935b2700d491631e33b79c3b28cc5de62b73` in
`coverage.jsonl`/`review-log.jsonl` (A11/A12). Advisories A-1…A-4 need no further round;
this closes the revise-round budget for this artifact.
