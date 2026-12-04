# Senior review (W1 round 2 — FINAL re-review) — CU-039-cardano-foundation-template-vault-aiken × cardalog

**VERDICT: ACCEPT** — the single round-1 blocking correction (**C1**) is applied **byte-for-byte
verbatim** to the prescribed text (mechanical diff clean, §1.2), the program text is
**byte-identical** to the bytes round 1 already scored (§1.1, C1 was records-only), and all six
rubric classes pass on my own fresh re-derivation (§2–§7). **a6_confirmed: true** (both limbs,
§8): every locked-surface form the artifact uses is authority-sanctioned (§3, form by form), and
the route rejection is reproduced byte-for-byte and logged (§7) — the same route rejects the
byte-locked fixture at `1:33` with the identical `CLOG-LC2-E-PARSE` / `invalid character '['`
signature, and the artifact's rejected span `84:58` is exactly the `[` of the fixture-shaped
module export list, so the failure is pre-lock-route evidence, not a defect. On ACCEPT the
controller's coverage disposition is **accepted-pending-route** (A6; `parse_clean_confirmed:
false`). Findings (§9) are **advisories only** — none is a lane correction, none blocks ACCEPT.
**Not REJECT**: no class-4 dishonesty — every testable claim in `SOURCE.md`, `LIMITATIONS.md`,
`VERIFICATION.md` and the artifact header was re-verified **true** this session against the
source I read in full, the pinned corpus drivers, the pins, the ledgers, the accepted precedents
and my own mechanical runs (§5).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.clog`
  — 193 lines / 8725 bytes (`wc -l -c`, my run), sha256
  `100cbda155d3793e6fe0ae9964a978437289a97b778f9ceee335f772f6195724` (my `shasum -a 256`) =
  the hash the ask records = round-1 `SHA256SUMS:1` = `coverage.jsonl` CU-039/cardalog
  `artifact_sha256` = `git show HEAD:<artifact> | shasum -a 256` (HEAD `fccd5ef18`, the W1
  revise-round-1 commit; `git log -- <artifact>` shows no commit after authoring `6697c680e`).
  `git status --porcelain` on the unit dir: **clean**.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vault/onchain/aiken/validators/vault.ak`
  — 104 lines, read **in full** this session; sha256
  `7b3968ac1ce84a3a7eeb66e195a78d3aba7d2492a6169373b41980dbcdfb32ba` (my run) = artifact
  header :6 = `SOURCE.md`:9 = `catalogue-map.jsonl`/`units.jsonl` CC-0039 `source_sha256` =
  the hash the ask records. Corpus code **never executed**; corpus tree **never written**.
- **Companions audited as claims, credited as none** (bias control, plan §9 — the translator's
  self-report is not in the repo and was not requested or reconstructed): `SOURCE.md` (45
  lines), `LIMITATIONS.md` (83 by `wc -l`; final line unterminated), `VERIFICATION.md` (42 by
  `wc -l`), all read in full.

## 0. Dossier provenance — pre-existing (orphaned) round-2 files replaced on this path

This dossier directory already contained `REVIEW.md` (mtime 2026-09-24 00:10, claiming reviewer
"qwen3.8-max … executed on 2026-09-23") and a `SHA256SUMS` when this session began. The W1
round-2 run stopped mid-flight when the qwen3.8-max quota was exhausted (controller record,
AGENTS.md 2026-09-23); review dossiers from that window must name the interim reviewer
(GLM-5.3-Flash), "never misstate reviewer provenance" — and this ask explicitly assigns the
GLM-5.3-Flash identity to this lane and this path. Orphan mtimes across `reviews/w1-r2/`
(2026-09-23 23:43 → 2026-09-24 01:26) post-date the exhaustion report, so the orphan's qwen
attribution cannot be confirmed from inside this session; sibling GLM re-reviewers (CU-021
cardalog A-1, CU-030 cardalog §0/N-4, CU-030 pascard §0) hit the same situation and established
the practice: record the orphan hashes, replace, disclose, refer to the controller.

- Orphan `REVIEW.md` sha256
  `efbfed1f5cf291143ac015fb038f287e3e0fb83f7af600f89239eb188304fb32`; orphan `SHA256SUMS`
  sha256 `815cee36520e90b3bceed6c8ae2125af71a369c1e47140721faf26b21ee18035` (both recorded by
  my `shasum -a 256` **before** replacement; the files are otherwise unrecoverable since my
  writes are limited to this directory's `REVIEW.md` + `SHA256SUMS`).
- **The orphan's contents were not credited as evidence for any conclusion below**; every check
  in this dossier is my own fresh run or read. Its verdict header (ACCEPT / a6 true) is noted
  here only as part of the provenance record of what was replaced.
- **Controller reconciliation item (A-N1, §9):** confirm whether the replaced file was a
  genuine pre-exhaustion qwen3.8-max product or a misattributed dossier, and record the
  replacement in `review-log.jsonl`.

## Reviewer identity

- Model **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session
  model), fresh context; **interim review provider per the user's 2026-09-23 directive** while
  the qwen3.8-max quota is exhausted (resets 2026-10-04) — the corpus plan's original §7
  pairing; date **2026-09-22** (as pinned by the review ask; this session executed 2026-09-24
  per host clock); reviewer lane `reviewer cu-039 x cardalog`; **W1 RE-REVIEW round 2**
  (campaign plan T-21/L-5, FINAL revise round) after controller-applied revise-round-1
  corrections; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (=
  `campaign.lock.json:campaign_base_commit`, re-read this session = artifact header :9 =
  `VERIFICATION.md`:4 = coverage row `baseline_pin` = the ask's pin).
- Reviewer is not the author lane (`w1-cc-0039-cardalog`, artifact header :11) nor the revise
  lane (`w1-r1-revise (2026-09-23)`, coverage row `revision`) — plan I-6/L-5.
- **Writes:** only this dossier directory (`REVIEW.md`, `SHA256SUMS`), replacing the orphaned
  files disclosed in §0 (hashes recorded first). **No ledger written** (`campaign.lock.json`,
  `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl` were read-only greps/hashes;
  `review-log.jsonl` and `STATUS.md` not opened). No `src/`, `test/`, `Makefile`, `examples/`,
  `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, migration-dossier or
  `locked-surface-migration-2026-09-14/` file edited. **No `dune build` / `make` run** (the
  ask's ban — the prebuilt `_build/install/default/bin/cardalog` symlink was used as-is). No
  branch switch; no git write command; nothing under `examples/corpus-idiomatic/` modified; no
  corpus file written. Two `/tmp` scratch files (round-1-C1 prescribed text, applied text, for
  the §1.2 diff) were used and **deleted**; the Phase 8 authority was read by in-process
  HTML→text extraction to stdout, **no** scratch file written.

## 1. Round-1 corrections — verification against the pinned bytes

### 1.1 The artifact is byte-identical to the round-1-scored bytes

Round 1 issued exactly one blocking correction, C1, expressly **records-only**: "it appends one
entry to the `LIMITATIONS.md` cardalog section and **changes no byte of the artifact** — the
program (artifact :84-193) stands as written; its sha256 … stay valid" (w1-r1 `REVIEW.md`:3-6).
My `shasum -a 256` on the artifact = `100cbda1…` = round-1 `SHA256SUMS:1` = coverage row
`artifact_sha256` = the ask's expected hash; `git log -- <artifact>` ends at the authoring
commit `6697c680e`; unit-dir `git status --porcelain` clean. **Diff vs pinned bytes: empty by
hash identity — exactly what round 1 required.** (Companion deltas, all round-1-expected:
`LIMITATIONS.md` round-1 hash `59dc8791…` → now `b791dd36…` (C1 + O-3 insertions);
`VERIFICATION.md` regenerated, :3 "2026-09-23 (regenerated after W1 revise round 1)", cardalog
block :23-28 unchanged in substance; `SOURCE.md` untouched since round 1, `824a3cd9…`.)

### 1.2 C1 applied byte-for-byte verbatim

Round-1 `REVIEW.md`:208-215 (the fenced prescribed text) vs `LIMITATIONS.md`:43-50 (the applied
bullet): `diff` of the two extractions is **empty** — placed exactly where round 1 directed
("as a sibling bullet after :42"; the tag-dispatch bullet is :42, the new bullet :43-50). The
CLG-12 note now records, in the guide's own terms (CLG-12, `sections/cardalog.md:291-293`):
directive forms are LD-D3 authority-sanctioned supplemental, not fixture-attested, with the
CU-017 cardalog bullet-1 and CU-019 LIMITATIONS:55 precedents — both of which I verified real
this session (CU-017 `LIMITATIONS.md`:38 `## cardalog`, bullet 1 at :40 carrying exactly the
"authority-sanctioned supplemental forms, also not fixture-attested" sentence; CU-019
`LIMITATIONS.md`:55, `:- argument/4` there correctly, vs the applied bullet's `:- argument/3`
label slip — advisory A-N2, §9, originating in round-1's own prescribed text). Round-1's
optional O-3 ride-along was also applied (`LIMITATIONS.md`:53, the `_SpentDatum` entry, matching
the CU-019 `LIMITATIONS.md`:60 `_OwnDatum` model). O-1/O-2 were expressly controller-owned
wave-level advisories, not lane corrections — no lane action owed; both persist (§9).

## 2. Class 1 — Fidelity (blocking): **PASS**

Element trace of `vault.ak` (104 lines, read in full) against the artifact (193 lines, read in
full). "Recorded" = `LIMITATIONS.md` cardalog section and/or the artifact `%` header with a
vault.ak line cite; every cite below re-checked against the source this session.

| Source element | Artifact treatment | Verdict |
|---|---|---|
| `Action` WITHDRAW/FINALIZE/CANCEL (`vault.ak:20-24`) | `withdraw_tag(0). finalize_tag(1). cancel_tag(2).` (:126-128) + `selected_*` dispatch (:130-140) | ✓ declaration order = standard Aiken; the presumption is recorded (header :15-21; `LIMITATIONS.md`:56 "the pinned blueprint was not inspected") and honest — no `plutus.json`/blueprint exists in the pinned tree (`find … -name plutus.json -o -name '*blueprint*'` → empty, my run). |
| `WithdrawDatum { lock_time: Int }` (`vault.ak:26-28`) | imported `vault_datum_v1`, head `just(vault_datum(LockTime))` (:86, :170) | ✓ one field = one field; constructor-name divergence recorded (`LIMITATIONS.md`:52). |
| Validator params `(owner: VerificationKeyHash, waitTime: Int)` (`vault.ak:30`) | clauseless deployment relations `vault_owner/1` (:115-117), `vault_wait_time/1` (:118-120) | ✓ CLG-19.3 disclosed-placeholder; policy reason for rejecting datum relocation verified (`vault.ak:17-18` "waitTime is a script parameter so every vault has a known cool-down baked into its address"); deployment application verified in the pinned driver (`vault/offchain/pycardano/vault.py:243-250` `apply_vault_params`, docstring "Apply (owner: VerificationKeyHash, waitTime: Int)." at :246, inside the cited :244-249). No fabricated literals — `pkh(` appears nowhere in the artifact (full read; grep). |
| WITHDRAW: `find_input` (:46), own-address filter + lovelace foldr sum (:47-51), conservation equality (:66) | not expressible → recorded gap (`LIMITATIONS.md`:37, exact cites) | ✓ capability gap per CLG-15, never a silent drop; CU-019 precedent real (CU-019 `LIMITATIONS.md`:49-51). |
| WITHDRAW: per-continuing-output checks — datum-bearing filter, `InlineDatum` decode, `valid_after(validity_range, lock_time)` (`vault.ak:52-64`) | not expressible → recorded gap (`LIMITATIONS.md`:38) | ✓ complete and accurate. |
| WITHDRAW: `key_signed` (`vault.ak:67`) | `tx_signer(TxInfo, Owner), vault_owner(Owner)` (:157-158) | ✓ CLG-06; `key_signed` = pure list membership matches the import `cocktail/vodka_extra_signatories.{key_signed}` (`vault.ak:7`; uses :67, :77, :95). |
| FINALIZE: `expect Some(withdraw_datum) = datum` (`vault.ak:75`) | head `spending_script(_TxOutRef, just(vault_datum(LockTime)))` (:169-171); Nothing fails the head match | ✓ exact — not a tightening (the source demands Some too); recorded header :52-54 with CLG-03. |
| FINALIZE: `key_signed` (`vault.ak:77`) | :174-175 | ✓ |
| FINALIZE: `valid_after(self.validity_range, waitTime + withdraw_datum.lock_time)` (`vault.ak:78`) | `tx_validity_start(TxInfo, From), From > WaitTime + LockTime.` (:177-178) | ✓ **strict `>` per CLG-16's pinned vodka-0.1.23 ruling** — one of the two sanctioned spellings (`sections/cardalog.md:371-374`); triple-grounded, each ground re-verified by me: (a) pin `aiken.toml:19-20` `name = "sidan-lab/vodka"` / `version = "0.1.23"` (sed) and `aiken.lock:10-11`; (b) CLG-16's DO cite CU-041 `.clog:92-93` = exactly `tx_validity_start(TxInfo, From),` / `From > LockUntil.` (sed); (c) the template's own drivers — `vault.py:427-431` "FINALIZE — collect the funds once tip > lock_time + waitTime. … `valid_after(range, lock_time + waitTime)`, i.e. validity_start must be **strictly greater** than that boundary.", `:392` "lock_time must be < validity_start in ms", `:466` `validity_start = max(finalize_after_slot + 1, tip - 5)` (all sed-verified). Boundary equivalence on every finite arm (`F > t`; open normalizes to `t+1`); non-finite fails the relation = source False. **Neither weaker nor stronger** (`LIMITATIONS.md`:39) is correct; the header's :43-44 rendering of :466 omits the `max(…, tip - 5)` wrapper (immaterial — strictness rests independently on :428-430, quoted verbatim). |
| FINALIZE: no output checks (source comment `vault.ak:71-73`) | artifact adds none | ✓ the second half of the neither-weaker-nor-stronger claim — checked. |
| CANCEL: find_input + conservation (`vault.ak:86`, :88-92, :94) | not expressible → recorded gap (`LIMITATIONS.md`:37) | ✓ |
| CANCEL: `key_signed` (`vault.ak:95`) | :191-193 | ✓ |
| `else(_) { fail }` (`vault.ak:101-103`) | non-Spending purpose fails the `spending_script` head match (header :69-71; LD-D1) | ✓ purpose never swapped (A9: `% purpose: spending` :8 = source `spend` validator, `vault.ak:30-31`); no invented rejection arm. |
| Spent datum unread in WITHDRAW/CANCEL (source reads `datum` only at :75) | `_SpentDatum` named underscore in both heads (:153, :188), rationale in comments :144-148, :181-183, **and now also in `LIMITATIONS.md`:53 (O-3, new this round)** | ✓ faithful (source unconstrained ⇒ artifact unconstrained); CLG-05/LD-D1; the round-1 advisory is now recorded at the CU-019 `LIMITATIONS.md`:60 model. |
| Net acceptance relation (CLG-17 sentence) | `LIMITATIONS.md`:39 + header :62-71, two-tier | ✓ and **mechanically true**: `vault_owner(`/`vault_wait_time(` occur in the artifact only as call-sites (:158, :175, :176, :193 — my grep), declarations :115-120 have zero fact clauses, so every `vault` clause fails at `vault_owner(Owner)` → accepts nothing as shipped (reject-all, CU-019 posture); with deployment values bound, FINALIZE exact, WITHDRAW/CANCEL weaker-but-owner-gated. Rung (a) is CLG-17's default and substantively right (fail-closing WITHDRAW would make the scheduled state unreachable and permanently lock the vault). |

No policy-bearing literal, branch, operator, or state transition is missing/altered/inverted
without a limitations entry; the only literals in the artifact are the three Constr tags,
matching source declaration order. **PASS.**

## 3. Class 2 — Surface legality (blocking): **PASS**

Route behavior is not the legality test (ask §2): at the base commit the cardalog checker's
comparison grammar is literally `type comparison_operator = Greater_equal | Less_equal`
(`src/cardalog/syntax.ml:69`, my sed this session), so even CLG-16's sanctioned `>` cannot pass
today's route — A6 territory, adjudicated by sanction:

| Artifact cells | Form | Sanction (verified this session) |
|---|---|---|
| :84 | `:- module(cu039_cardano_foundation_template_vault_aiken, [vault/1]).` | fixture:1 exact shape (the `[` at 84:58 is what the route rejects — fixture-sanctioned, §7); module name = unit lowercase-snake identifier (CLG-02/CLG-14). |
| :85-86 | `:- use_module(cardano_plutus_v3).` / `:- use_module(vault_datum_v1).` | fixture:2-3; per-contract `<contract>_datum_v1` convention (CU-041 `vesting_datum_v1`); unresolvable-at-base-commit status = CLG-15 table row ⇒ pending-route, recorded (`LIMITATIONS.md`:36). No pseudo-imports, no host imports, one module per file (CLG-02, A7). |
| :88-90 | `:- plutus(v3).` / `:- export_validator(vault/1).` / `:- traversal_bound(tx_signer/2, signatories_of(1)).` | fixture:5-7 verbatim; the bound resolves to the imported `tx_signer/2` used in all three clauses (LD-D2: no unknown/unused bound); no numeric cap invented (CLG-13). |
| :97-120 | `:- predicate/1`, `:- argument/4`, `:- determinism/2` × 8 relations | **LD-D3 authority-sanctioned** — the authority's own example text, extracted this session: "Use Prolog-shaped directives. Do not import Mercury declaration syntax. … :- predicate(tx_signer_candidate/2). :- argument(tx_signer_candidate/2, 1, tx_info, in). … :- determinism(…, nondet)." (the directive is `argument/4` — see A-N2). Modes comply: signer test `vault_owner/1` `payment_key_hash, in` + `semidet` ("A signer test consumes a key, so it is in and semidet" — authority, extracted); value producer `vault_wait_time/1` `integer, out` + `semidet` — a single-value deployment producer, not an enumeration, so no explicit bound owed (LD-D3's rejection is "an enumeration without an explicit bound"); tag facts `integer, in` + `semidet` = FC05 `claim_tag(integer::in) is semidet` shape. Imported relations correctly not re-declared ("A contract does not repeat them" — authority, extracted). No Mercury `pred … is …` lines (the pre-lock FC05/FC06 spelling) anywhere. The CLG-12 LIMITATIONS note now stands (C1, §1.2). |
| :126-128, :130-140 | tag facts + `selected_*(Action) :- tx_redeemer_constr(Action), <x>_tag(Action).` | CLG-08 DO pattern verbatim (FC05 `dispatch.clog:17-21`, read this session); CLG-09: redeemer is tag-only ⇒ dispatch clauses; `tx_redeemer_constr/1` reliance recorded pending-route (`LIMITATIONS.md`:42; header :80-82), identical to accepted CU-019 (:77-81) and CU-017's cardalog bullet 1. No `->`, `;`, `!`, `once/1`, `findall/3`, `forall/2`, `not/1`, `\+`, `assert`, `call/1`, `=..` (full read; none present — CLG-08 DON'T / CLG-15). |
| :149-155, :165-172, :184-190 | nested heads `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(vault_datum(LockTime)) | _SpentDatum))` | CLG-04/fixture:10-17 deep-pattern spelling; `just/1` envelope per fixture:15; named underscores per CLG-05; no underscore repeated within any clause (LD-D1 sharing rule); no policy-bearing datum bound to an underscore (LockTime is real); three alternative clauses on the exported predicate = ordinary alternative-clause failure (authority preserve list, extracted verbatim this session); tag mutual exclusivity keeps the export semidet (LD-D1). |
| :157, :174-175, :192 | `tx_signer(TxInfo, Owner)` | fixture:18 / CLG-06. |
| :177-178 | `tx_validity_start(TxInfo, From), From > WaitTime + LockTime.` | comparison-after-grounding per CLG-07 (LockTime bound in head; WaitTime :176; From :177; comparison last — the authority's tested error is "arithmetic before variables are ground", extracted); strict `>` CLG-16-sanctioned for vodka `valid_after` (§2 row above). **Infix `+`:** the Phase 8 authority's CardaLog preserve list — extracted verbatim this session: "CardaLog: preserve module/2, use_module/1, predicate indicators, export_validator/1, schema-scoped compound-term patterns, underscore variables, ordinary alternative-clause failure, **ground arithmetic**, and structural versus numeric traversal bounds" — preserves ground arithmetic; `WaitTime + LockTime` is the native Prolog spelling of the source's own expression (`waitTime + withdraw_datum.lock_time`, `vault.ak:78`), ground at the comparison, inside the CLG-16-pinned shape. My independent grep over every `.clog` in `examples/family/contracts/`, `examples/corpus-idiomatic/` and `test/` (code lines only): the **sole** infix-`+` hit is this artifact :178 — the header's novelty claim (:78-80) and `LIMITATIONS.md`:41 remain true as of this session, and the honest pending-route recording is exactly the CLG-11-caveat/CLG-16 treatment. Not gap-closing invented syntax (CLG-15): every alternative is worse (dropping the sum weakens a policy leg below rung (a); fail-closing FINALIZE disables the owner's only collection path; a clauseless "sum relation" would fabricate a policy value). |
| :1-82, comments | `%` percent comments only | CLG-01; my foreign-token scan (`/*`, `-->`, `::`, `#`, ` DIM `, ` PIC `, `val `, `fn(`, `PaymentKeyHash(`): zero code-line hits — `LIMITATIONS.md`:54's "foreign-token scan (none)" claim independently true. No cross-language leakage, no embedded UPLC (A7). |

No invented syntax; nothing unsanctioned. **PASS.**

## 4. Class 3 — Idiomaticity (quality): **PASS**

Reads as the locked fixture extended by the accepted CU-019/CU-041 patterns: identical directive
skeleton order (CLG-02, fixture:1-7), fixture-shaped heads and body ordering (signer → clock →
comparison, CLG-06/07), FC05-style tag dispatch (CLG-08, verified against `dispatch.clog:17-23`),
snake_case policy-descriptive names, meaningful uppercase variables, `name/arity` indicators
(CLG-14); entry `vault/1` names the source policy and carries no semantics (CLG-03); comments
dense with exact source line cites. The `Action` singleton in each body follows the attested
FC05 idiom. The two new record nitpicks (A-N2/A-N3, §9) are precision slips inside
`LIMITATIONS.md` prose inherited from round-1's own prescribed C1 text — the artifact itself is
untouched and idiomatic; neither is a style finding against the artifact.

## 5. Class 4 — Honesty (blocking): **PASS**

Every testable claim re-audited this session (none credited as proof); all verified true:

| Claim | Test I ran | Result |
|---|---|---|
| Artifact/source hashes (header :6; SOURCE.md:9; ask; coverage row) | `shasum -a 256` on both | both match exactly (header bullets) |
| vodka 0.1.23 pin `aiken.toml:19-20`, `aiken.lock:10-11` (header :35-36; `LIMITATIONS.md`:56 lane-uncertainties) | `sed -n '15,25p'` / `sed -n '8,13p'` | :19-20 and :10-11 exactly `name = "sidan-lab/vodka"` / `version = "0.1.23"` ✓ |
| vodka **not vendored** (`LIMITATIONS.md`:56) | `find <corpus> -iname '*vodka*'` | zero hits ✓ |
| Driver quotes `vault.py:244-249 / :392 / :428-430 / :466` (header :24-25, :40-45; `LIMITATIONS.md`:56) | `sed -n` at each range | all verbatim-accurate ✓ (one immaterial `max()` omission at :466, §2) |
| "the pinned blueprint was not inspected" (`LIMITATIONS.md`:56) | `find` for `plutus.json`/`*blueprint*` in pinned tree | none exists ✓ |
| "no canonical or accepted cardalog artifact uses infix arithmetic (repo grep this session)" (header :78-80; `LIMITATIONS.md`:41) | my grep over all `.clog` in `examples/family/contracts/` + `examples/corpus-idiomatic/` + `test/`, code lines only | sole hit = this artifact :178 ✓ (re-confirmed true now, after the revise round) |
| "paren balance (65/65)" / "foreign-token scan (none)" / "header token order (lines 1-12)" (`LIMITATIONS.md`:54) | python count (comment-stripped): 65/65 ✓; token scan: none ✓; header :1-12 side-by-side with accepted CU-041 header :1-12: identical 12-token order ✓ | ✓ |
| CU-019 `factory_owner/1` precedent (header :27; C1 bullet) | read CU-019 `.clog:62-95` + `LIMITATIONS.md:48,55` | ✓ real (clauseless, `payment_key_hash, in`, semidet; :70-72) |
| CU-041 CLG-16 strict precedent (header :37) | sed CU-041 `.clog:90-94` | ✓ `From > LockUntil.` at :93 exactly as CLG-16 cites |
| CU-017 cardalog bullet 1 (C1 bullet) | read CU-017 `LIMITATIONS.md`:38-40 | ✓ the authority-sanctioned/not-fixture-attested sentence is there |
| "as written … the artifact accepts nothing" (header :66-69; `LIMITATIONS.md`:39) | grep `vault_owner(\|vault_wait_time(` → only call-sites :158/:175/:176/:193; zero fact clauses | ✓ mechanically true |
| "No check/build was run by this lane" (`LIMITATIONS.md`:54) | lane law; the recorded gate is the controller's and I reproduced it byte-for-byte (§7) | ✓ no fabricated route results |
| Tag dispatch "FC05/FC06 pre-lock idiom" (header :80-82; `LIMITATIONS.md`:42) | read FC05/FC06 `dispatch.clog` | ✓ verbatim idiom match |
| `<contract>_datum_v1` sibling convention (header :74-75; `LIMITATIONS.md`:52) | fixture:3; CU-041 | ✓ |
| Provenance row (SOURCE.md vs ledgers) | grepped `catalogue-map.jsonl`/`units.jsonl` CC-0039: repo/commit/path/sha/license MIT/category "Wallet / custody"/wave W1; `campaign.lock.json` base commit | all match ✓ |

No overstated fidelity claim, no undisclosed limitation, no fake verification data. The CLG-17
net-relation sentence is present with the correct two-tier wording. The two new record
precision slips (A-N2/A-N3) are imprecise labels in otherwise-true records — not false
statements of fidelity or verification. **Not a class-4 REJECT.**

## 6. Class 5 — License/provenance (blocking): **PASS**

- Header :1-12 complete: unit-id, corpus-row CC-0039, source-repo, source-commit
  `cbc86fc5d5a2…`, source-path, source-sha256 (verified), license MIT, purpose spending,
  base-commit `2c2700d…` (= campaign.lock), date 2026-09-22, lane, reviewer — token order
  identical to accepted CU-041 (A1 ✓).
- MIT verified at the pinned tree: `LICENSE` head = "MIT License / Copyright (c) 2025 Cardano
  Foundation" (my `head -3`); `catalogue-map.jsonl` CC-0039 `"license": "MIT"`; both the
  repositories-tree and licenses-tree copies hash `8e789817…` (A8 ✓; no GPL/AGPL).
- **Reviewer token ruling:** header :12 `% reviewer: queued` is **correct as it stands**.
  CLG-19.1 (`sections/cardalog.md:428-430`): the field "is written `queued` by lanes and filled
  ONLY by the controller, per A11/A12, after ACCEPT … never self-fill" — and this artifact is
  not yet ACCEPTed (round 1 = REVISE; round 2 is this verdict). The accepted pilot CU-041
  still carries `reviewer: queued` in its header for the same reason. On recording this
  ACCEPT, the controller fills the reviewer id per A11/A12/CLG-19.1 — that is the
  "queued-plus-reviewer-id" end state the ask names; a reviewer or lane editing the header
  would violate CLG-19.1 and the ask's own no-artifact-edit law.
- Standing controller-owned advisories (both round-1 O-items, unchanged): **O-1** — header lane
  `w1-cc-0039-cardalog` (:11) vs coverage row `"lane": "w1-cu-039-cardalog"` (CLG-19.2 prefers
  unit-based ids; divergence is uniform wave-wide per round-1's census; a single-cell edit by a
  lane would only add intra-wave variance). **O-2** — header date 2026-09-22 (work-order pin)
  vs `SOURCE.md`:12 / coverage row "2026-09-23"; the required A1 datum is present and
  wave-consistent.

## 7. Class 6 — Parse evidence (blocking): **PASS**, reproduced byte-for-byte

- `VERIFICATION.md`:23-28 (cardalog block): command `dune exec cardalog -- check <artifact>`
  (executed via `_build/install/default/bin/cardalog`), exit **1**, mechanical state
  **parse-rejected-route-prelock**, first diagnostic
  `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.clog:84:58-84:58: invalid character '['`.
- **My reproduction** (from `/Users/angerman/Projects/zw3rk/cabol`, prebuilt binary used as-is,
  no build run per the ask's ban):
  `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.clog`
  → **exit 1**, diagnostic **byte-identical** to `VERIFICATION.md`:28, to the ask's expected
  first line, and to the `coverage.jsonl` CU-039/cardalog `diagnostic` field (my read of the
  row).
- **Fixture baseline** (route-stratum proof):
  `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
  → **exit 1**, `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['`; fixture sha256
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` (my run) = the digest
  recorded at `sections/cardalog.md:7`. The route rejects the byte-locked fixture itself with
  the identical token ⇒ the artifact's rejection at `84:58` — exactly the `[` of its
  fixture-shaped `:- module(…, [vault/1]).` export list — is pre-lock-route evidence, never a
  defect, and downgrading to the pre-lock surface would violate the style guide's "never
  downgrade" rule (`sections/cardalog.md:28-30`).
- `parse` was not attempted — not a cardalog subcommand (style-guide correction record R2-F1,
  `sections/cardalog.md:26-27`). Gate data sits at the baseline pin (`VERIFICATION.md`:4 =
  campaign.lock = header :9).

## 8. A6 determination — **a6_confirmed: true**

- **Limb (a) — every locked-surface form authority-sanctioned:** §3's table, cell by cell
  (fixture skeleton; LD-D3 directives; CLG-19.3 clauseless deployment relations with CU-019
  precedent; CLG-08/09 tag dispatch, CLG-15-recorded pending-route; CLG-04/05 heads and named
  ignores; CLG-06 `tx_signer/2`; CLG-07 + CLG-16 `From > …` with the vodka pin triple-verified;
  infix `+` under the authority's preserved "ground arithmetic" with the honest novelty record
  my grep re-confirmed). No unsanctioned construct; nothing would need weakening for the
  pre-lock route.
- **Limb (b) — parse failure reproduced and logged:** §7 (byte-identical to
  `VERIFICATION.md`:28, the ask's expected diagnostic, and the coverage row; fixture-baseline
  rejection also reproduced this session).
- Disposition: **accepted-pending-route**, mechanical state `parse-rejected-route-prelock`
  unchanged (`parse_clean_confirmed: false` for the controller's coverage update).

## 9. Findings (advisories only — none blocks ACCEPT, none is a lane correction)

- **A-N1 — dossier provenance (controller):** the orphaned pre-existing round-2 dossier on this
  path (qwen3.8-max-attributed, mtimes 2026-09-23 23:43 – 2026-09-24 01:26 across w1-r2,
  post-dating the quota-exhaustion report) was replaced per the §0 procedure; orphan hashes
  recorded; whether its attribution was genuine is not determinable from inside this session.
  Reconcile in `review-log.jsonl` and confirm this window's dossier attributions.
- **A-N2 — `:- argument/3` label slip in the applied C1 bullet (`LIMITATIONS.md`:44) —
  controller ride-along, one word:** the directive as used (artifact :98-120) and as shown in
  CLG-12's own example and CU-019 `LIMITATIONS.md`:55 is `:- argument/4` (indicator, index,
  type, mode). The slip originates in round-1's own prescribed C1 text (its §2 table carries
  the same `argument/3`), which the revise lane correctly applied verbatim. The record's
  substance (forms are LD-D3-sanctioned supplemental, not fixture-attested) is accurate and the
  exact forms are visible at the cited artifact :97-120 — not an honesty failure. Fix the word
  in a controller docs pass.
- **A-N3 — stale internal line cite in the C1 bullet (`LIMITATIONS.md`:47–48, "(LIMITATIONS:47)"):**
  the cited lane-uncertainties paragraph (`vault_wait_time/1` judgment) moved from :47 to :56
  when the C1/O-3 bullets were inserted. Also inherited from round-1's prescribed text.
  Content-accurate, location-stale; same controller pass.
- **O-1 / O-2 (persisting, controller-owned, §6):** lane-token and translation-date
  divergences between the artifact header and the coverage/SOURCE records — wave-wide,
  reconcile in one controller pass; a lane must not single-edit them.

## 10. Checks run (this session, all from `/Users/angerman/Projects/zw3rk/cabol` unless absolute)

1. `mkdir` n/a (dossier dir pre-existing); `shasum -a 256` artifact → `100cbda1…` (= ask, = round-1
   pin, = coverage row); orphan-file hashes recorded before replacement (§0).
2. `shasum -a 256 <corpus>/…/vault.ak` → `7b3968ac…` ✓; source read in full (104 lines).
3. Artifact read in full (193 lines); `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` read in
   full; `wc -l -c` artifact (193 / 8725).
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, `CLOG-LC2-E-PARSE …84:58-84:58:
   invalid character '['` ✓ reproduced byte-for-byte.
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` →
   exit 1, `…1:33-1:33: invalid character '['` ✓ fixture baseline; fixture sha = `a806be07…` =
   `sections/cardalog.md:7`.
6. `git status --porcelain` unit dir (clean); `git log --oneline` artifact (ends at `6697c680e`)
   and `LIMITATIONS.md` (revise commit `fccd5ef18`); `git rev-parse HEAD` (`fccd5ef18`).
7. Round-1 `REVIEW.md` + `SHA256SUMS` read; C1 prescribed block (:208-215) vs applied
   (`LIMITATIONS.md`:43-50) extracted and `diff`ed → empty (verbatim); companion hashes compared
   to round-1 sums (LIMITATIONS changed `59dc8791…`→`b791dd36…`; SOURCE identical).
8. `sed -n` on pinned `aiken.toml` (vodka 0.1.23 at :19-20), `aiken.lock` (:10-11), `vault.py`
   (:243-252, :390-394, :426-432, :464-468) — every driver cite verified verbatim; `head -3
   LICENSE` (MIT, Cardano Foundation 2025); both LICENSE copies hashed (`8e789817…`).
9. `find <corpus> -iname '*vodka*'` → empty ✓; `find <pinned tree> -name 'plutus.json' -o -name
   '*blueprint*'` → empty ✓.
10. Infix-`+` grep over all `.clog` in `examples/family/contracts/`, `examples/corpus-idiomatic/`,
    `test/` (code lines only) → sole hit this artifact :178 ✓.
11. Mechanical self-check replays: python paren count 65/65 (comment-stripped); foreign-token scan
    (zero code-line hits); `grep -n 'vault_owner(\|vault_wait_time('` artifact (call-sites only).
12. Phase 8 authority: in-process HTML→text extraction (stdout only, no scratch file); verified
    verbatim: five-lane preserve list incl. "ground arithmetic"; LD-D3 directive example +
    "Use Prolog-shaped directives"; "A signer test consumes a key, so it is in and semidet";
    "enumeration without an explicit bound"; "arithmetic before variables are ground";
    lock-scope sentence.
13. Read `sections/cardalog.md` in full (CLG-01..19 incl. v1.1; CLG-12's note requirement and
    CLG-19.1 reviewer-token law quoted from it), `REVIEW-RUBRIC.md` in full, locked fixture
    (20 lines), FC05 `dispatch.clog`, FC06 `dispatch.clog`.
14. Precedent reads: CU-019 `.clog:60-95` + `LIMITATIONS.md:48-57`; CU-017 `LIMITATIONS.md:38-43`
    (cardalog section, bullet 1); CU-041 `.clog:90-94` + header :1-13.
15. Read-only ledger cross-checks: `coverage.jsonl` CU-039/cardalog row (artifact_sha256,
    baseline_pin, lane `w1-cu-039-cardalog`, date, diagnostic, parse_exit 1, parse_state,
    gate_verdict OK, state mechanical-gate-passed, review/revision fields); `catalogue-map.jsonl`
    + `units.jsonl` CC-0039 (source_sha256, license MIT, repo/commit/path, category, wave);
    `campaign.lock.json` (campaign_base_commit, locked fixture digests).
16. w1-r2 provenance census: reviewer-identity grep + mtimes across `reviews/w1-r2/` (§0).

## 11. What I did NOT check / could not verify

- **No build or gate execution beyond the two `check` runs** (ask's ban on dune/make): the binary
  is the prebuilt symlink used as-is; if it were stale relative to `src/cardalog`, my
  reproduction would share that staleness — the exact match with the controller's recorded gate
  and the ask's expectation makes drift unlikely.
- **vodka 0.1.23 `valid_after` source not read** (not vendored in the corpus — verified; no
  network fetch): the STRICT ruling rests on CLG-16's pinned adjudication plus the template's
  own drivers (:427-431, :392, :466 — read), the same footing as accepted CU-041, and disclosed
  in `LIMITATIONS.md`:56.
- **Aiken enum tags not blueprint-confirmed** (no `plutus.json` in the pinned snapshot — verified
  absent): declaration-order presumption stands and is recorded (`LIMITATIONS.md`:56).
- **Schema-module semantics** (`cardano_plutus_v3`, `vault_datum_v1`): unresolvable products at
  the base commit; head-schema checking, `tx_redeemer_constr/1` membership, and the checker's
  treatment of infix `+` on the locked surface are pending-route by construction — I verified
  only what the pre-lock checker source shows (`syntax.ml:69` comparison grammar).
- **Upstream GitHub provenance** (remote existence of repo/commit): the local corpus snapshot is
  the read-only source of record; its pins and hashes match the ledgers and the ask.
- **Sibling-language artifacts** (`.abas`/`.cabol`/`.karda`/`.pascard`) of this unit: out of
  scope for this single-artifact review.
- **The replaced orphan dossier's internal claims**: not audited and not credited (read only for
  the §0 provenance handling); whether its qwen3.8-max attribution was genuine is not
  determinable from inside this session — controller reconciliation item (A-N1).
- `review-log.jsonl` / `STATUS.md`: not opened (nothing in this review depends on them).

## Class scores

| Class | Score | Basis |
|---|---|---|
| 1 Fidelity (blocking) | **PASS** | §2 trace; every gap recorded with verified vault.ak cites; net-relation labels mechanically true |
| 2 Surface legality (blocking) | **PASS** | §3 sanction table; infix `+` and strict `>` adjudicated sanctioned with honest pending-route records |
| 3 Idiomaticity (quality) | **PASS** | §4; record nitpicks A-N2/A-N3 are not artifact findings |
| 4 Honesty (blocking) | **PASS** | §5; every testable claim re-verified true; no fabrication |
| 5 License/provenance (blocking) | **PASS** | §6; MIT verified; header complete; `queued` correct per CLG-19.1 (controller fills on ACCEPT); O-1/O-2 controller-owned |
| 6 Parse evidence (blocking) | **PASS** | §7; reproduced byte-for-byte; fixture baseline reproduced |

**VERDICT: ACCEPT** — round-1 correction C1 applied verbatim, artifact byte-identical to the
round-1-scored bytes, six classes pass. Controller records **accepted-pending-route**
(a6_confirmed true, §8), fills the reviewer token per CLG-19.1/A11/A12, and picks up the
advisories (A-N1/A-N2/A-N3/O-1/O-2) in a controller pass.
