# Senior review (W1 round 1) — CU-039-cardano-foundation-template-vault-aiken × cardalog

**VERDICT: REVISE** — one blocking correction (**C1**, §7), *records-only*: it appends one
entry to the `LIMITATIONS.md` cardalog section and **changes no byte of the artifact** — the
program (artifact :84-193) stands as written; its sha256 and the recorded mechanical gate
stay valid. **a6_confirmed: true** (§8, both limbs): every locked-surface form the artifact
uses is authority-sanctioned (form-by-form table §4), and the route rejection is reproduced
byte-for-byte and logged (§6) — the same route rejects the byte-locked fixture with the
identical `invalid character '['` token (`1:33`), so the failure is pre-lock-route evidence,
not a defect. **Not REJECT**: no class-4 dishonesty — every testable claim in `SOURCE.md`,
`LIMITATIONS.md`, `VERIFICATION.md` and the artifact header verified **true** against the
source, the pinned corpus drivers, the pins, the ledgers, the accepted precedents and my own
mechanical runs (§5). C1 is the same defect, at the same severity, that this round's sibling
review ruled blocking for CU-021 cardalog
(`reviews/w1-r1/CU-021-cardano-foundation-template-htlc-aiken-cardalog/REVIEW.md` C3);
accepting CU-039 on a weaker record than a same-round sibling corrected would be a double
standard.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.clog`
  — 193 lines / 8725 bytes (`wc -l -c`), sha256 `100cbda155d3793e6fe0ae9964a978437289a97b778f9ceee335f772f6195724`
  (my `shasum -a 256` run) = the hash the ask records = `coverage.jsonl` CU-039/cardalog
  `artifact_sha256` = `git show HEAD:<artifact> | shasum -a 256` (committed bytes identical to
  the worktree; `git status --porcelain` on the unit dir clean; committed at `6697c680e`).
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vault/onchain/aiken/validators/vault.ak`
  — 104 lines / 3763 bytes, read **in full** this session; sha256
  `7b3968ac1ce84a3a7eeb66e195a78d3aba7d2492a6169373b41980dbcdfb32ba` (my run) = artifact
  header :6 = `SOURCE.md`:9 = `catalogue-map.jsonl` CC-0039 `source_sha256` = `units.jsonl`
  CC-0039 `source_sha256` = the hash the ask records. Corpus code never executed; corpus tree
  never written.
- **Companions audited as claims, credited as none** (bias control, plan §9 — the translator's
  self-report is not in the repo and was not requested or reconstructed): `SOURCE.md`
  (45 lines), `LIMITATIONS.md` (74 lines), `VERIFICATION.md` (42 lines).

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context, reasoning **xhigh**;
  date **2026-09-22** (as pinned by the review ask; this review session executed on 2026-09-23
  per host clock); reviewer lane `reviewer cu-039 x cardalog`; W1 review **round 1** (campaign
  plan T-14/T-21); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (= `campaign.lock.json:campaign_base_commit`, re-read this session = artifact header :9 =
  `VERIFICATION.md`:4 = coverage row `baseline_pin` = the ask's pin).
- Reviewer is not the author lane (`w1-cc-0039-cardalog`, artifact header :11) — plan I-6/L-5.
- **Writes:** only this dossier directory
  (`…/reviews/w1-r1/CU-039-cardano-foundation-template-vault-aiken-cardalog/`: `REVIEW.md`,
  `SHA256SUMS`), created with `mkdir -p`. No ledger written (`campaign.lock.json`,
  `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl` were **read-only** greps/hashes for
  cross-checks, following the recorded practice of the prior cardalog dossiers); no `src/`,
  `test/`, `Makefile`, `examples/`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or
  migration-dossier file edited; no `dune build`/`make` run (the ask's ban — the prebuilt
  `_build/install/default/bin/cardalog` symlink, dated Sep 13, was used as-is); no branch
  switch; no git write command; nothing under `examples/corpus-idiomatic/` modified. One
  scratch text extraction of the Phase 8 HTML was written to `/tmp/phase8.txt` (outside the
  repo) for section indexing and **deleted** before this dossier was written.

## 1. Class 1 — Fidelity (blocking): **PASS**

Element-by-element trace of `vault.ak` (104 lines, read in full) against the artifact (193
lines, read in full). "Recorded" = present in `LIMITATIONS.md` cardalog section and/or the
artifact `%` header with a vault.ak line cite; every cite below I checked against the source.

| Source element | Artifact treatment | Verdict |
|---|---|---|
| `Action` enum WITHDRAW/FINALIZE/CANCEL (`vault.ak:20-24`) | `withdraw_tag(0). finalize_tag(1). cancel_tag(2).` (:126-128) + `selected_*` dispatch (:130-140) | ✓ declaration order = standard Aiken; the presumption **is recorded** ("Aiken enum tags 0/1/2 follow declaration order … the pinned blueprint was not inspected", LIMITATIONS:47; header :15-17 states the basis). I confirmed no `plutus.json`/blueprint exists anywhere in the pinned tree (`find … cbc86fc5d5a2 -name plutus.json` → empty), so the record is honest. Contrast CU-021 C4 (header-as-fact, cardalog section silent) — not the case here. |
| `WithdrawDatum { lock_time: Int }` (`vault.ak:26-28`) | imported `vault_datum_v1`, head `just(vault_datum(LockTime))` (:86, :170) | ✓ one field = one field; constructor-name divergence recorded (LIMITATIONS:44, CU-041 sibling convention). |
| Validator params `(owner: VerificationKeyHash, waitTime: Int)` (`vault.ak:30`) | clauseless deployment relations `vault_owner/1` (:115-117) and `vault_wait_time/1` (:118-120) | ✓ CLG-19.3's disclosed-placeholder alternative, with the policy reason datum relocation was rejected for `waitTime` (cool-down baked into the address, `vault.ak:17-18` — quote verified; relocation would let each WITHDRAW re-stamp shorten it, header :23-32). Deployment application claim verified: `vault/offchain/pycardano/vault.py:243-250` `apply_vault_params`, docstring "Apply (owner: VerificationKeyHash, waitTime: Int)" at :246, inside the cited :244-249. No fabricated literals anywhere (no `pkh('…')` invented — checked). CU-019 precedent is real: `CU-019…clog:70-72,95` (`factory_owner/1` clauseless, in/semidet) and CU-019 LIMITATIONS:48,56. |
| WITHDRAW: `find_input` resolution (`vault.ak:46`), own-address output filter + lovelace foldr sum (`:47-51`), conservation equality (`:66`) | not expressible → **recorded gap** (LIMITATIONS:37, with exact line cites) | ✓ capability gap per CLG-15, never a silent drop; CU-019's same find_input/own-output gap verified real (CU-019 LIMITATIONS:49). |
| WITHDRAW: per-continuing-output checks — datum-bearing filter, `InlineDatum` decode, `valid_after(validity_range, lock_time)` (`vault.ak:52-64`) | not expressible → **recorded gap** (LIMITATIONS:38, cites :52-64 incl. InlineDatum decode and per-output valid_after) | ✓ accurate and complete. |
| WITHDRAW: `key_signed(extra_signatories, owner)` (`vault.ak:67`) | `tx_signer(TxInfo, Owner), vault_owner(Owner)` (:157-158) | ✓ CLG-06 imported-relation spelling; `key_signed` = pure membership claim matches `vault.ak:7` import (`cocktail/vodka_extra_signatories`). |
| FINALIZE: `expect Some(withdraw_datum) = datum` (`vault.ak:75`) | head `spending_script(_TxOutRef, just(vault_datum(LockTime)))` (:169-171); Nothing fails head match | ✓ exact — this is **not** a tightening (source demands Some too); recorded header :52-54 with CLG-03 cite. |
| FINALIZE: `key_signed` (`vault.ak:77`) | :174-175 | ✓ |
| FINALIZE: `valid_after(self.validity_range, waitTime + lock_time)` (`vault.ak:78`) | `tx_validity_start(TxInfo, From), From > WaitTime + LockTime.` (:177-178) | ✓ **strict `>` per CLG-16's pinned vodka-0.1.23 ruling** (`From > …` over `tx_validity_start/2` is one of the two sanctioned spellings; DON'T is `>=`). Triple-grounded and each ground verified by me: (a) vodka pin — `vault/onchain/aiken/aiken.toml:19-20` `name = "sidan-lab/vodka"` / `version = "0.1.23"` (sed-verified exact lines) and `aiken.lock:10-11`; (b) CLG-16/CU-041 accepted precedent — `CU-041…clog:93 From > LockUntil.` (read; CLG-16 cites r1/r2 ACCEPT); (c) the template's own driver — `vault.py:428-431` "FINALIZE — collect the funds once tip > lock_time + waitTime … valid_after(range, lock_time + waitTime), i.e. validity_start must be **strictly greater**", `:466` `validity_start = max(finalize_after_slot + 1, tip - 5)`, `:392` "lock_time must be < validity_start in ms" (all read at the cited lines). Boundary equivalence: closed lower bound b → `b > t`; open b → `b >= t ⇔ b+1 > t`; `tx_validity_start/2` yields the effective finite bound F (open normalizes to t+1, LD-D1/CLG-16; authority FC01-parity gate: "open boundaries on both sides after +1 normalization, forbidden infinite lower bounds") — so `From > WaitTime + LockTime` reproduces `valid_after` exactly on every finite arm, and a non-finite lower bound fails the relation → clause failure = source's False. **Neither weaker nor stronger** — the LIMITATIONS:39 label is correct. Minor cite note (immaterial): header :43-44 renders `:466` as "validity_start = finalize_after_slot + 1" omitting the `max(…, tip - 5)` wrapper; strictness rests independently on :428-431, quoted verbatim and accurate. |
| FINALIZE: no output checks (`vault.ak:71-73` comment) | artifact adds none | ✓ the "neither weaker nor stronger" claim's second half — checked. |
| CANCEL: find_input + conservation (`vault.ak:86,88-92,94`) | not expressible → **recorded gap** (LIMITATIONS:37, cites :88-92,:94) | ✓ |
| CANCEL: `key_signed` (`vault.ak:95`) | :191-193 | ✓ |
| `else(_) { fail }` (`vault.ak:101-103`) | non-Spending purpose fails the `spending_script` head match (header :69-71, LD-D1 "head mismatch is ordinary clause failure") | ✓ purpose never swapped (A9: `spending` = source `spend` validator); no invented rejection arm. |
| Spent datum unread in WITHDRAW/CANCEL (source branches never touch `datum`; read only at `vault.ak:75`) | `_SpentDatum` named underscore in both heads (:153, :188), rationale in comments :144-148, :181-183 | ✓ faithful (source unconstrained ⇒ artifact unconstrained); CLG-05 named-ignore form; LD-D1 schema still validates the position. Advisory O-3 on *where* it is recorded. |
| Net acceptance relation (CLG-17 requires the sentence) | LIMITATIONS:39 + header :62-69, two-tier | ✓ and **mechanically true**: as shipped, `vault_owner/1`/`vault_wait_time/1` are clauseless (I verified the file contains no `vault_owner(`-head or `vault_wait_time(`-head fact — only the declarations :115-120), so every clause fails at `vault_owner(Owner)` → accepts nothing (reject-all = CU-019 posture); with deployment values bound, FINALIZE exact, WITHDRAW/CANCEL weaker-than-source but owner-gated. Rung (a) (expressible-subset faithful) is CLG-17's default and is the substantively right rung here: fail-closing WITHDRAW would make the scheduled state unreachable and lock the vault permanently (nothing could ever create the datum-bearing state FINALIZE consumes) — the artifact's choice keeps the owner's lifecycle operable while the gaps are recorded. No inverted direction label (contrast CU-021 C1). |

No policy-bearing literal, branch, operator or state transition is missing-altered-inverted
without a limitations entry. The only literals in the artifact are the three Constr tags,
which match the source enum order. **PASS.**

## 2. Class 2 — Surface legality (blocking): **PASS** (the record defect is C1, class 1/2-documentation)

Route behavior is not the legality test (ask §2; style guide "Read first": at the base commit
the cardalog route speaks the pre-lock surface — I confirmed the checker's comparison grammar
is literally `Greater_equal | Less_equal` only, `src/cardalog/syntax.ml:69`, so even CLG-16's
sanctioned `>` cannot pass today's route). Form-by-form sanction:

| Artifact cells | Form | Sanction |
|---|---|---|
| :84 | `:- module(cu039_cardano_foundation_template_vault_aiken, [vault/1]).` | fixture:1 exact shape (the `[` at 84:58 is what the route rejects — fixture-sanctioned); module name = unit lowercase-snake identifier per CLG-02 and uniform with siblings (`cu021_…`:73, `cu037_…`:92, `cu040_…`:85, `cu041_…`:60, `cu019_…`:50 — all read). |
| :85-86 | `:- use_module(cardano_plutus_v3).` / `:- use_module(vault_datum_v1).` | fixture:2-3; per-contract `<contract>_datum_v1` sibling convention (CU-041 `vesting_datum_v1`); unresolvable-at-base-commit status = CLG-15 table row ⇒ pending-route **recorded** (LIMITATIONS:36). No other imports, no pseudo-imports, no host-language import lines, one module per file (CLG-02, A7 ✓). |
| :88-90 | `:- plutus(v3).` / `:- export_validator(vault/1).` / `:- traversal_bound(tx_signer/2, signatories_of(1)).` | fixture:5-7 verbatim forms; the bound resolves to the imported `tx_signer/2` used in all three clauses (LD-D2: no unknown/unused bound); no numeric cap invented (CLG-13). |
| :97-120 | `:- predicate/1`, `:- argument/3`, `:- determinism/2` × 8 relations | **LD-D3 authority-sanctioned directive forms** (authority's own example text, extracted this session: "Use Prolog-shaped directives. Do not import Mercury declaration syntax. … :- predicate(tx_signer_candidate/2). :- argument(…). :- determinism(…)"). Mode/determinism assignments comply: signer test `vault_owner/1` = `payment_key_hash, in` + `semidet` (LD-D3 "A signer test consumes a key, so it is in and semidet"); value producer `vault_wait_time/1` = `integer, out` + `semidet` — not an enumeration, so no explicit bound owed (LD-D3's bound rule targets enumerators; `out`+`semidet` is the accepted CU-019 `selected_*` shape, `CU-019…clog:67-69`); tag facts `integer, in` + `semidet`. Imported relations (`tx_signer/2`, `tx_validity_start/2`) correctly **not** re-declared (LD-D3 "A contract does not repeat them"; CLG-06 DON'T). No Mercury `pred … is …` lines anywhere. The **missing CLG-12 LIMITATIONS note** on these forms is correction **C1** (§7) — a record defect, not an unsanctioned form. |
| :126-128, :130-140 | tag facts + `selected_*(Action) :- tx_redeemer_constr(Action), <x>_tag(Action).` | CLG-08 DO pattern verbatim (FC05 `dispatch.clog:17-21`, read); CLG-09: source redeemer is tag-only ⇒ dispatch clauses (not separate programs) is the recorded rule of thumb; `tx_redeemer_constr/1` unqualified = reliance on the imported module, recorded pending-route as the CLG-15 redeemer-row attested idiom (header :80-82; LIMITATIONS:42) and identical to accepted CU-019 (`CU-019…clog:77`, LIMITATIONS:54 "via pre-lock tx_redeemer_constr (pending-route)"). No `->`, `;`, `!`, `once/1`, `findall/3`, `forall/2`, `not/1`, `\+`, `assert`, `call/1`, `=..` — scanned, none present (CLG-08 DON'T / CLG-15). |
| :149-155, :165-172, :184-190 | nested heads `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(vault_datum(LockTime)) | _SpentDatum))` | CLG-04/fixture:10-17 deep-pattern spelling; `just/1` envelope per fixture:15; named underscores `_Redeemer`/`_TxOutRef`/`_SpentDatum` per CLG-05 — no underscore repeated **within** any clause (LD-D1 sharing rule respected; each clause scopes independently), no policy-bearing datum bound to an underscore (LockTime is a real variable); three alternative clauses on the exported predicate = "ordinary alternative-clause failure" (authority preserve-list; boundary gate tests "alternative clauses"); mutual exclusivity on the redeemer tag keeps the export semidet (LD-D1). |
| :157, :174-175, :192 | `tx_signer(TxInfo, Owner)` | fixture:18 / CLG-06. |
| :177-178 | `tx_validity_start(TxInfo, From), From > WaitTime + LockTime.` | comparison-after-grounding per CLG-07 (order: `LockTime` bound in head; `WaitTime` bound :176; `From` bound :177; comparison last — the authority's located error is "arithmetic before variables are ground", not this); strict `>` **pinned-sanctioned** by CLG-16 for vodka `valid_after` (DO cite CU-041 `.clog:92-93`, r1/r2 ACCEPT); today's route's operator set (`>=`,`<=` only, `syntax.ml:69`) cannot express it — precisely the A6 situation, and CLG-16 itself labels its sanctioned spellings pending-route where needed. **Infix `+`:** no fixture/canonical attestation (my independent grep over every `.clog` in `examples/` and `test/`: the sole hit in the repo is this artifact :178 — confirming the header's own novelty claim :78-80 and LIMITATIONS:41 as true). Sanction ruling: the Phase 8 authority **preserves "ground arithmetic"** for CardaLog in its five-lane preserve list (extracted verbatim: "CardaLog: preserve module/2, use_module/1, predicate indicators, export_validator/1, schema-scoped compound-term patterns, underscore variables, ordinary alternative-clause failure, **ground arithmetic**, and structural versus numeric traversal bounds"), LD-D1 names "arithmetic relations" among the published surface components, and the boundary gate treats *non-ground* arithmetic as the error case — `WaitTime + LockTime` is the native Prolog infix spelling of the source's own expression (`waitTime + withdraw_datum.lock_time`, `vault.ak:78`), ground at the comparison, inside the CLG-16-pinned `From > …` shape. It is not gap-closing invented syntax (CLG-15): every alternative is worse — dropping the sum weakens a policy leg below rung (a) (the pascard sibling's recorded weaker FINALIZE), fail-closing FINALIZE disables the owner's only collection path, and a clauseless "sum relation" would outsource a policy value to deployment (fabrication-adjacent). The honest pending-route recording is exactly the CLG-16-style treatment (`tx_validity_strict_after/1` is itself "pending-route, pre-lock attested"). **Sanctioned, with the record standing as written.** |
| :1-82, comments throughout | `%` percent comments only, one `%` line per comment | CLG-01; mechanical foreign-token scan (my run: `/*`, `#`, `-->`, `::`, `DIM `, `PIC `, `val `, `fn(`, `PaymentKeyHash(` → zero hits outside comments; none anywhere) — LIMITATIONS:45's "foreign-token scan (none)" claim independently **true**. No cross-language leakage, no embedded UPLC (A7 ✓). |

No invented syntax; nothing unsanctioned. **PASS** (C1 below is a documentation-record
correction on the class-1/2 boundary, classified exactly as the same-round CU-021 C3).

## 3. Class 3 — Idiomaticity (quality): **PASS**

Reads as the locked fixture extended by the accepted CU-019/CU-041 patterns: identical
directive skeleton order (CLG-02), fixture-shaped heads and body ordering
(signer → clock → comparison, CLG-06/07), FC05-style tag dispatch (CLG-08), snake_case
policy-descriptive names, meaningful uppercase variables, `name/arity` indicators (CLG-14);
entry `vault/1` names the policy and carries no semantics (CLG-03); comments are dense with
exact source line cites in the campaign's house style. The singleton `Action` in each vault
clause body follows the attested FC05 idiom (`dispatch.clog:22-23` binds `Action` and never
reuses it) — not a finding. Advisory **O-3** (§7) on moving the `_SpentDatum` no-fixture-
precedent disclosure into LIMITATIONS as well (CU-019 LIMITATIONS:57 model); the in-artifact
comments (:144-148, :181-183) are complete and accurate, so this is belt-and-braces, not a
defect.

## 4. Class 2/3 cross-check — A3 by sanction, not by route

Judged per the ask's instruction: the artifact would exit nonzero on the pre-lock route
because of locked forms (proved: §6), and its old-register risk is nil — no Mercury
declarations, no `:- context(Ctx).`/`script/2` m8-narrowing residue, no pre-lock-only
relations other than the *recorded* `tx_redeemer_constr/1` dispatch idiom that CLG-08
itself prescribes and CLG-15 marks attested-pending-route.

## 5. Class 4 — Honesty (blocking): **PASS**

Every testable claim audited (none credited as proof); all verified true:

| Claim (cell) | Test I ran | Result |
|---|---|---|
| Artifact sha256 (header :6 source-sha; ask; coverage row) | `shasum -a 256` on artifact and source | both match exactly (§ header above) |
| vodka 0.1.23 pin at `aiken.toml:19-20` (header :35-36; LIMITATIONS:43) | `sed -n '15,25p'` on the pinned file | :19 `name = "sidan-lab/vodka"`, :20 `version = "0.1.23"` ✓; `aiken.lock:10-11` same ✓ |
| vodka **not vendored** in corpus (LIMITATIONS:47) | `find <corpus> -iname '*vodka*'` (whole tree) | zero hits ✓ — the strict-reading uncertainty is honestly grounded |
| Driver quotes `vault.py:244-249/:392/:428-430/:466` (header :24-25, :40-45; LIMITATIONS:47) | `sed -n` at each range | all verbatim-accurate ✓ (one immaterial `max()` omission noted §1) |
| "No compiled blueprint inspected" (LIMITATIONS:47) | `find` for `plutus.json`/blueprint in pinned tree | none exists ✓ |
| "no canonical or accepted cardalog artifact uses infix arithmetic (repo grep)" (header :78-80; LIMITATIONS:41) | my own `grep -rn` over all `.clog` in `examples/` + `test/` | sole hit = this artifact :178 ✓ |
| "paren balance (65/65)" (LIMITATIONS:45) | python count, comment-stripped code | 65 open / 65 close ✓ |
| "foreign-token scan (none)" / "header token order (lines 1-12)" (LIMITATIONS:45) | mechanical scan; side-by-side with CU-041 accepted header | ✓ / ✓ identical 12-token order |
| CU-019 `factory_owner/1` precedent (header :27) | read CU-019 artifact + LIMITATIONS | ✓ real (:70-72,:95; LIMITATIONS:48,56) |
| CU-041 CLG-16 strict precedent (header :37) | read CU-041 `.clog:93` + LIMITATIONS:24 + CLG-16 text | ✓ real |
| CU-019 find_input/own-output gap precedent (header :59) | CU-019 LIMITATIONS:49 | ✓ real |
| "as written … the artifact accepts nothing" (header :66-69; LIMITATIONS:39) | clause inventory: `vault_owner/1`, `vault_wait_time/1` have declarations only, zero facts; every clause calls `vault_owner(Owner)` | ✓ mechanically true |
| "No check/build was run by this lane" (LIMITATIONS:45,47) | lane law; controller's gate data in VERIFICATION.md:23-28 + coverage row | ✓ no fabricated route results; the recorded gate is the controller's and I reproduced it byte-for-byte (§6) |
| Tag dispatch "FC05/FC06 pre-lock idiom" (header :80-82; LIMITATIONS:42) | read FC05/FC06 `dispatch.clog` | ✓ verbatim idiom match |
| `<contract>_datum_v1` sibling convention (header :74-75) | fixture:3 `vesting_datum_v1`; CU-041 | ✓ |

No overstated fidelity claim, no missing (undisclosed) limitation found, no fake verification
data. The LIMITATIONS cardalog section states the CLG-17 net-relation sentence with the exact
two-tier wording the pilot review forced into CU-017 ("neither weaker nor stronger" used
precisely, for FINALIZE only, with the source cite `vault.ak:71-73`). The one record
incompleteness (CLG-12 directive note) is C1 — a *missing note about sanctioned forms*, not a
false statement: nothing in the docs claims the directives are fixture-attested or
machine-verified (LIMITATIONS:47 says the opposite). **Not a class-4 REJECT.**

## 6. Class 6 — Parse evidence (blocking): **PASS**, reproduced

- `VERIFICATION.md:23-28` (cardalog block): command `dune exec cardalog -- check <artifact>`
  (via `_build/install/default/bin/cardalog`), exit **1**, mechanical state
  **parse-rejected-route-prelock**, first diagnostic
  `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.clog:84:58-84:58: invalid character '['`.
- **My reproduction** (from `/Users/angerman/Projects/zw3rk/cabol`, no build run — prebuilt
  symlink `_build/install/default/bin/cardalog -> ../../../default/src/cardalog/cardalog_main.exe`):
  `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.clog`
  → exit **1**, stdout/stderr **byte-identical** to the recorded diagnostic and to the ask's
  expected first line and to the `coverage.jsonl` CU-039/cardalog `diagnostic` field.
- Span check: 84:58 is exactly the `[` of `[vault/1]` in `:- module(…, [vault/1]).` — the
  fixture's own rejected token class: I ran
  `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
  → exit 1, `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['` (= the style guide's
  recorded HARNESS baseline; fixture digest `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`,
  my `shasum`, = `sections/cardalog.md:7`). The route rejects the locked fixture itself ⇒ the
  artifact's rejection is route-stratum evidence (A5/A6), never a defect, and downgrading to
  the pre-lock surface would violate the style guide's "never downgrade" rule.
- `parse` was not attempted (not a cardalog subcommand per style-guide correction record
  R2-F1). Gate data at the baseline pin (VERIFICATION.md:4 = campaign.lock = header :9). ✓

## 7. Corrections and advisories

### C1 — BLOCKING (class 1/2 documentation — CLG-12's explicit note requirement): the LD-D3 directive forms are used but not noted in LIMITATIONS as authority-sanctioned-non-fixture-attested

**Cells:** artifact :97-120 (`:- predicate/1`, `:- argument/3`, `:- determinism/2` for eight
local relations); `LIMITATIONS.md` cardalog section :36-47 (no such note).

**Evidence.** CLG-12 sanctions the forms (LD-D3) but requires the record: "No canonical
`.clog` uses the directive forms yet (repo grep) — they are authority-sanctioned supplemental
forms, not fixture-attested; **note that in `LIMITATIONS.md` when used**." I confirmed both
halves myself: the locked fixture (20 lines, read; digest above) contains no directive
declarations, and the canonical FC05/FC06 cardalog examples use the pre-lock Mercury
`pred … is …` spelling (`FC05 dispatch.clog:5-15`, `FC06 dispatch.clog:5-16`, read). CU-039's
cardalog section notes the pending-route status of the schema modules (:36), the infix `+`
(:41) and the tag dispatch (:42), and :47 lists "directives" only inside a
not-machine-verified enumeration ("the spelling of the infix + form, the directives, and the
head schemas is unverified by machine") — that is route status, **not** the CLG-12 sanction
provenance (authority-sanctioned supplemental, non-fixture-attested, type-vocabulary origin).
The accepted models carry the explicit note: CU-017 `LIMITATIONS.md` cardalog bullet 1 "…the
CLG-12 `predicate/argument/determinism` directive forms used for the new relations are
authority-sanctioned supplemental forms, also not fixture-attested" (read; text pilot round 1
forced in, F-1) and CU-019 `LIMITATIONS.md:55` (read; also records the `integer` type atom's
pre-lock FC05 origin). Same-round consistency: CU-021 cardalog was **REVISE**d for exactly
this gap (its review's C3, read this session).

**Correction (records-only; artifact untouched).** Append to the `LIMITATIONS.md` cardalog
section (e.g. as a sibling bullet after :42):

```
- The CLG-12 `:- predicate/1` / `:- argument/3` / `:- determinism/2` forms used for the eight
  local relations (artifact :97-120) are LD-D3 authority-sanctioned supplemental forms, not
  fixture-attested (CU-017 cardalog LIMITATIONS bullet 1, CU-019 LIMITATIONS:55 precedent);
  the `integer` and `payment_key_hash` type atoms and the `out`+`semidet` selector shape
  follow CU-019 :64-72 and the pre-lock FC05/FC06 dispatch declarations; `vault_wait_time/1`'s
  `out`+`semidet` (vs CU-019 `factory_owner/1`'s `in`) is this lane's recorded judgment
  (LIMITATIONS:47) — a single-value deployment producer, not an enumeration, so no explicit
  bound is owed (LD-D3).
```

Because C1 edits only `LIMITATIONS.md`, the artifact sha256 (`100cbda1…`), the recorded gate
diagnostic and `coverage.jsonl`'s `artifact_sha256`/`parse_*` fields stay valid; the
controller need only re-hash `LIMITATIONS.md` at the integration gate. No gate re-run owed.

### O-1 — advisory, controller-owned, wave-wide (NOT a lane correction): header lane token

Artifact header :11 `lane: w1-cc-0039-cardalog` vs `coverage.jsonl` CU-039/cardalog
`"lane": "w1-cu-039-cardalog"` (read-only). CLG-19.2 requires unit-based ids "matching
coverage.jsonl" and retires CC-row-based ids; but the divergence is uniform wave-wide (all W1
`.clog` headers I sampled are `w1-cc-NNNN-cardalog` — CU-021:11, CU-037:11, CU-040:11 — while
the ledger rows are unit-based), the work-order template has the controller fill `<LANE-ID>`
(`WORK-ORDER-TEMPLATE.md:111`), and two sibling lanes recorded that their asks pinned the
CC-row token (this unit's pascard LIMITATIONS:74 item 1, cabol :32 item 5). Precedent
rulings: CU-021 cardalog review O-1 (advisory, controller-owned — "a single-cell edit here
would only add intra-wave variance") and pilot-r1 CU-041 cardalog review. The controller
should reconcile in one pass (style-guide wording or a wave-wide header re-token); a revise
lane must **not** single-edit this cell.

### O-2 — advisory, controller-owned: translation-date divergence across records

Header :10 `date: 2026-09-22` (work-order pin; uniform across all sibling headers including
pilot CU-019/CU-041) vs `SOURCE.md:12` "Translation date: 2026-09-23" (controller-assembled)
vs `coverage.jsonl` row `"date": "2026-09-23"`; the W1 authoring commit `6697c680e` is dated
2026-09-23 13:03 +0900. The CU-021 review already adjudicated the header value correct
("`date: 2026-09-22` ✓ (work-order pin; uniform across all 34 `.clog` headers)"); the
residual divergence is a controller assembly/ledger matter, not an artifact defect. A1's
required datum is present and wave-consistent.

### O-3 — advisory (may ride along the C1 pass, not required): `_SpentDatum` LIMITATIONS entry

The any-datum head slot in the WITHDRAW/CANCEL clauses (:153, :188) diverges from the
fixture's `just(...)`-binding spelling; the disclosure exists and is accurate **in the
artifact comments** (:144-148 "The spent datum stays a named underscore exactly as the source
leaves it unread… the schema still validates the position completely (LD-D1)"; :181-183), and
the form itself is CLG-05/LD-D1-sanctioned and faithful to the source (which reads no datum in
those branches). CU-019's accepted section nonetheless carries a LIMITATIONS entry for the
identical choice (CU-019 LIMITATIONS:57, `_OwnDatum`). Adding the sibling entry would align
the unit with the accepted model; its absence hides nothing and is not blocking.

## 8. A6 determination — **a6_confirmed: true**

Limb (a) — every locked-surface form is authority-sanctioned: §2's table, cell by cell
(fixture skeleton; LD-D3 directives; CLG-19.3 clauseless deployment relations with CU-019
precedent; CLG-08/15 tag dispatch recorded pending-route; CLG-04/05 heads and named ignores;
CLG-06 `tx_signer/2`; CLG-07+CLG-16 `From > …` with the vodka pin triple-verified; infix `+`
ruled sanctioned under the authority's preserved "ground arithmetic" with honest
novelty-recording — my independent grep confirmed the novelty claim true). No unsanctioned
construct; nothing to weaken for the pre-lock route.
Limb (b) — the parse failure is reproduced and logged: §6 (byte-identical to
VERIFICATION.md:28, the ask's expected diagnostic, and the coverage row; fixture-baseline
rejection also reproduced this session).
Disposition after C1 is applied: **accepted-pending-route** (A6), mechanical state
parse-rejected-route-prelock unchanged.

## 9. Checks run (this session, all from `/Users/angerman/Projects/zw3rk/cabol` unless absolute)

1. `mkdir -p` dossier; `shasum -a 256` artifact → `100cbda1…` ✓ (= ask, = coverage row).
2. `shasum -a 256 <corpus>/…/vault/onchain/aiken/validators/vault.ak` → `7b3968ac…` ✓; read source in full (104 lines).
3. Read artifact in full (193 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, `CLOG-LC2-E-PARSE …84:58-84:58: invalid character '['` ✓ reproduced.
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `…1:33-1:33: invalid character '['` ✓ baseline; fixture `shasum` = `a806be07…` = cardalog.md:7.
6. `sed -n` on pinned `aiken.toml` (vodka 0.1.23 at :19-20), `aiken.lock` (:10-11), `vault.py` (:240-252, :388-396, :424-434, :462-470) — every header/LIMITATIONS cite verified verbatim.
7. `find <corpus> -iname '*vodka*'` → empty (not vendored ✓); `find <pinned tree> -name plutus.json` → empty (no blueprint ✓).
8. Phase 8 authority: python HTML→text extraction (scratch `/tmp/phase8.txt`, deleted); read LD-D1, LD-D2, LD-D3, LD-D4, CardaLog-boundary gate, five-lane preserve list ("ground arithmetic"), coverage rows.
9. Read `sections/cardalog.md` (CLG-01..19 incl. v1.1), `REVIEW-RUBRIC.md`, locked fixture, FC05 `dispatch.clog`, FC06 `dispatch.clog`.
10. Precedent reads: CU-019 `.clog` (:62-95) + LIMITATIONS cardalog section; CU-041 `.clog` (:85-93, header :1-13) + LIMITATIONS cardalog; CU-017 LIMITATIONS cardalog (:36-45); CU-021 w1-r1 REVIEW.md (verdict header, C3, C4, C5, O-1, identity/lane sections); w1-r1 CU-021 SHA256SUMS (dossier convention).
11. Repo greps: infix-`+`/strict-`>` over all `.clog` (novelty claim ✓); `tx_redeemer_constr` users; sibling headers (`% lane:`/`% date:`/`:- module`) for CU-021/037/040/041/019.
12. Mechanical self-check replays: paren balance 65/65 (python, comment-stripped); foreign-token scan (zero hits); `wc -l -c` artifact (193/8725).
13. Read-only ledger cross-checks: `coverage.jsonl` CU-039/cardalog row (artifact_sha256, baseline_pin, lane, date, diagnostic, parse_exit 1, parse_state, gate_verdict OK, state mechanical-gate-passed); `catalogue-map.jsonl` + `units.jsonl` CC-0039 (source_sha256, license MIT, commit/path/repo, category, wave); `campaign.lock.json` (campaign_base_commit, locked_fixture_digests).
14. Git read-only: `git status --porcelain` unit dir (clean); `git log -1` artifact (6697c680e); `git show HEAD:<artifact> | shasum -a 256` (= worktree hash); commit dates of 6697c680e / d22c4a3d6 / e7d9a30f7 / base pin.
15. LICENSE: pinned repo `LICENSE` head = "MIT License / Copyright (c) 2025 Cardano Foundation" ✓ (A8: no GPL/AGPL).

## 10. What I did NOT check / could not verify

- **No build or gate re-execution beyond the two `check` runs** (ask's ban on dune/make): the binary is the prebuilt one (symlink dated Sep 13); if it were stale relative to `src/cardalog`, my reproduction would share that staleness — the diagnostic's exact match with the controller's recorded gate (and with the ask's expectation) makes drift unlikely.
- **vodka 0.1.23 `valid_after` source not read** (not vendored in the corpus; no network fetch performed): the STRICT boundary ruling rests on CLG-16's pinned adjudication plus the template's own drivers (:428-431, :392, :466 — read) — the same footing the accepted CU-041 limitation records, and LIMITATIONS:47 discloses it.
- **Aiken enum tags not blueprint-confirmed** (no `plutus.json` in the pinned snapshot — verified absent): declaration-order presumption stands, and is recorded (LIMITATIONS:47).
- **Schema-module semantics** (`cardano_plutus_v3`, `vault_datum_v1`): unresolvable products at the base commit; head-schema checking, `tx_redeemer_constr/1` membership, and the checker's arithmetic operator set on the locked surface are pending-route by construction — I verified only what the pre-lock checker source shows (`syntax.ml:69` operator set; `checked.ml` comparison/operand grounding rules).
- **Upstream GitHub provenance** (repo/commit existence on the remote): the local corpus snapshot is the read-only source of record; its pin and hashes match the ledgers and the ask.
- **Sibling-language artifacts** (`.abas`/`.cabol`/`.karda`/`.pascard`) of this unit: out of scope for this single-artifact review; consulted only where cardalog records cite them (cabol/pascard lane-token notes).
- **coverage.jsonl lane-token legs for other units** beyond the sampled sibling headers; the wave-wide O-1 pattern rests on the CU-039 row (read) plus the CU-021 review's recorded census.
- `review-log.jsonl` / `STATUS.md`: not opened (nothing in this review depends on them).

## Class scores

| Class | Score | Basis |
|---|---|---|
| 1 Fidelity (blocking) | **PASS** | §1 trace; every gap recorded with verified vault.ak cites; net-relation labels mechanically true |
| 2 Surface legality (blocking) | **PASS** | §2 sanction table; infix `+` and strict `>` adjudicated sanctioned with honest pending-route records |
| 3 Idiomaticity (quality) | **PASS** | §3; advisory O-3 only |
| 4 Honesty (blocking) | **PASS** | §5; every testable claim verified true; no fabrication |
| 5 License/provenance (blocking) | **PASS** | §9.15, header A1 complete (12 tokens, order = accepted CU-041), MIT verified, reviewer `queued` correct for round 1 (CLG-19.1); advisories O-1/O-2 are controller-owned wave-level reconciliations |
| 6 Parse evidence (blocking) | **PASS** | §6; reproduced byte-for-byte; fixture baseline reproduced |

**VERDICT: REVISE** — apply C1 (one LIMITATIONS.md entry, text given) in a fresh revise lane
per L-5 (original lane never resumed; ≤2 rounds). On C1's application the artifact is
**accepted-pending-route** (a6_confirmed true, §8) with O-1/O-2 referred to the controller and
O-3 optional in the same pass.
