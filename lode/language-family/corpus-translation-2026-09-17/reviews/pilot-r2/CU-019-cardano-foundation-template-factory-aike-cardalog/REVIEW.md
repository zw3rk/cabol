# Senior re-review (pilot round 2 — FINAL round) — CU-019-cardano-foundation-template-factory-aike × cardalog

**VERDICT: ACCEPT** — recorded as **`accepted-pending-route`** (a6_confirmed: true, the route
rejects; rubric §5). **parse_clean_confirmed: false** (exit 1, reproduced; the rejection is the
pre-lock route baseline, not an artifact defect). Round-1 correction C-1 (the sole blocking
finding, documentation-only) and the non-blocking C-2 that rode with it are **both applied
verbatim** in the cardalog section of `LIMITATIONS.md` (`:55` and `:58`), and the artifact is
**byte-identical** to the bytes the round-1 review passed on every other class: sha256
`27ba64302abdf4659ab0b4e1a5ca1dc755942ab942a961997f1e6046fac5fd6f` (my `shasum -a 256` this
session) = the round-1 pin (`pilot-r1/…/SHA256SUMS:1`) = `coverage.jsonl` CU-019/cardalog
`artifact_sha256` = the ask's recorded value. All six rubric classes re-scored on the revised
unit and all pass (§3). This was the last round for this artifact (plan L-5: revise round 1 of
≤2 consumed); no third round is needed and no escalation arises.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.clog`
  — 95 lines / 4616 bytes (my `wc -l -c`), sha256 as above. **Not touched by the revise**: the
  revise commit `2a316f449` ("pilot revise round 1 (L-5) — 23 artifacts corrected…") changes this
  unit's `.abas` (2 lines), `.cabol` (2 lines), `.pascard` (37 lines), `LIMITATIONS.md` (+13) and
  `VERIFICATION.md` — but **not** the `.clog` and not the `.karda` (`git show --stat 2a316f449`,
  my run; `git log --oneline -- …/LIMITATIONS.md` → only `2a316f449` after authoring `be17e1b92`).
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/onchain/aiken/validators/factory.ak`
  — 68 lines, **re-read in full this session**; sha256 `da24a7a4e1d048a877dfd3113ae598259b80f22b44931ff225202c312d497b9d`
  (my run) = artifact header `:6` = `SOURCE.md:9` = `units.jsonl` CC-0019 `source_sha256` = the
  round-1 pin. Corpus read and hashed only, **never executed**; nothing under the corpus root written.
- **Companions audited as claims (none credited as proof):** `SOURCE.md` (sha256 `ae50eb28…` —
  **unchanged** from the round-1 pin), `LIMITATIONS.md` (sha256 `385d53d9…`, changed from pin
  `79b31a59…` — the file C-1/C-2 corrected), `VERIFICATION.md` (sha256 `f6ffe7b5…`, changed from
  pin `8cda52ce…` — regenerated 2026-09-23 per its `:3` and per the ask).

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`), **fresh context**, reasoning
  **xhigh**; date **2026-09-23**. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  — verified (`git cat-file -t` → `commit`) and equal to `campaign.lock.json:campaign_base_commit`
  and `VERIFICATION.md:4`. HEAD `1554b07912…` (`git rev-parse HEAD`). Pilot **RE-REVIEW round 2**
  (plan L-5), the **final** round for this artifact.
- Reviewer is **not** the author (plan I-6/L-5): the authoring lane was `pilot-cc-0019-cardalog`
  (artifact:11), the round-1 revise went to a new lane per L-5, and the round-1 reviewer was a
  different spawn. The translator's self-report is not available and was **not** requested (bias
  control); SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as claims and independently
  re-derived from the artifact, the pinned source, the style authorities, the ledgers and my own
  gate runs.
- **Writes:** only this dossier directory
  (`…/reviews/pilot-r2/CU-019-cardano-foundation-template-factory-aike-cardalog/`: `REVIEW.md`,
  `SHA256SUMS`; created with `mkdir -p`). No campaign ledger touched (coverage/review-log/units/
  catalogue/campaign.lock/STATUS all **read only**); no `src/`, `test/`, `examples/`, `Makefile`,
  migration-dossier or `locked-surface-migration-2026-09-14/` write; the pre-existing working-tree
  state (`M …/migration-ledger.json`, `?? .zcode/`, `?? …/pilot-r2/`) is unchanged by me apart from
  my two dossier files (`git status --short`, my run). **No `dune build`, no `make`** — the gate used
  the pre-existing installed binary `_build/install/default/bin/cardalog` →
  `../../../default/src/cardalog/cardalog_main.exe`, symlink dated Sep 13 23:07 (my `ls -la`; same
  date the round-1 reviewer recorded). One ephemeral capture outside the repo:
  `/tmp/cu019r2-phase8-cardalog.txt` (tag-stripped Phase 8 CardaLog section).

## 1. Round-1 corrections verified (the re-review core)

Round-1 dossier: `…/reviews/pilot-r1/CU-019-cardano-foundation-template-factory-aike-cardalog/REVIEW.md`
— read in full this session (current bytes sha256 `601c8007f65a58aaba6baafa240aeabc6176d752ecfb1009a396aaacba326626`,
my `shasum`, pinned in my SHA256SUMS; its verdict: REVISE, one blocking class-2 finding F-1 +
non-blocking F-2, a6_confirmed true, "the correction must not touch the artifact").

### C-1 (round-1 F-1, BLOCKING driver) — **APPLIED, verbatim**

Round-1 F-1: the LD-D3 directive declarations (artifact:64-72) were used without the note CLG-12
conditions their use on (`sections/cardalog.md:291-293`, re-read this session: "No canonical
`.clog` uses the directive forms yet (repo grep) — they are authority-sanctioned supplemental
forms, not fixture-attested; **note that in `LIMITATIONS.md`** when used"). Round-1 correction C-1
prescribed one exact bullet in the **cardalog** section of `LIMITATIONS.md`, "after `:50` reads
naturally".

Revised `LIMITATIONS.md:55` now carries:

> "LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`,
> artifact:64-72) used for the three local relations: authority-sanctioned supplemental forms
> that no canonical `.clog` uses yet (CLG-12); the `integer` type atom is taken from the pre-lock
> FC05 vocabulary — pending-route with the whole artifact."

— **word-for-word the round-1 C-1 text** (compared side by side), in the prescribed place
(immediately after the redeemer-payload bullet `:54`, i.e. after the pre-revise `:50`), and every
factual element checks out against my own reads: the directive block **is** artifact:64-72 (my
code-line scan); the three relations are `create_product_tag/1`, `selected_create_product/1`,
`factory_owner/1`; FC05's pre-lock vocabulary does use `integer` (`FC05 …/dispatch.clog:6-7`
`pred tx_redeemer_constr(integer::out)…`, `pred claim_tag(integer::in)…` — read this session);
`src/cardalog/syntax.mli:23-26` publishes `type_name = Integer | String | Named` (my read). The
`git diff be17e1b92 2a316f449` of this file shows exactly this bullet added to the cardalog
section. The CU-005-cardalog precedent note (its `LIMITATIONS.md:50`, my grep) is now matched —
the two directive-using cardalog pilot artifacts are held to the same documentation standard,
which was the round-1 consistency argument. **F-1 is closed.**

### C-2 (round-1 F-2, non-blocking, rode with C-1) — **APPLIED**

Round-1 correction C-2: "one LIMITATIONS bullet: non-Spending ScriptInfo ↔ head-match failure of
`spending_script/2` (artifact:86-92; factory.ak:65-67)". Revised `LIMITATIONS.md:58`:

> "Non-Spending ScriptInfo (source else(_) { fail }, factory.ak:65-67) maps to ordinary head-match
> failure of spending_script/2 (artifact:86-92) — no separate rejection arm; behaviour documented
> in the artifact (:45-46)."

All prescribed elements present; each reference verified by me: `factory.ak:65-67` is `else(_) {
fail }` (my full read); artifact:86-92 is the `factory_create_product(script_context(…
spending_script(…)))` head; artifact:45-46 says "Any other script purpose fails (source else(_) ->
fail); here that is ordinary clause failure of the spending_script head (LD-D1)"; LD-D1's text
("A head mismatch is ordinary clause failure") re-read this session in the Phase 8 CardaLog block.
**F-2 is closed.** (The cabol section also gained its own else-fail bullet `:37-40` in the same
commit — the CABOL lane's separate revise, out of scope here.)

### Round-1 "do NOT" guards — **all honored**

The revise did not touch the artifact at all (hash + git stat above), so every round-1 guard holds
mechanically: no `just(factory_datum(…))` datum binding added, no fabricated `pkh('…')` owner
constant, no gap-closing syntax, no body reordering, **no weakening toward the pre-lock route**.
The artifact's byte-identity through the revise is itself the strongest possible confirmation.

### Round-1 controller-side advisories (O-1…O-5) — status observed, none blocking

- **O-5 RESOLVED**: the regenerated `VERIFICATION.md:28` records the **complete** 214-char
  diagnostic (byte-identical to my capture, python compare) where round 1 saw a 200-char
  truncation; `coverage.jsonl`'s diagnostic is likewise complete and identical to mine.
- **O-1 OPEN (controller-side, systemic)**: artifact:11 `% lane: pilot-cc-0019-cardalog` vs
  `coverage.jsonl` `"lane": "pilot-cu-019-cardalog"` — unchanged; round 1 explicitly graded this
  campaign-wide and not lane work. Non-blocking.
- **O-2 OPEN (carried)**: `aiken.toml` Apache-2.0 vs row-of-record MIT; `STATUS.md:32` still
  carries the license-hygiene note (my grep). Both licenses permissive; A8 not triggered.
- **O-3/O-4 OPEN (unresolvable at base)**: vodka/stdlib not vendored; `factory_owner/1`
  deployment-fact convention (semidet adjudication) awaits the future checker. Both were
  controller-side in round 1 and remain so.

## 2. What changed in the unit since round 1 (and what did not)

| File | Round-1 pin | Now | Assessment |
|---|---|---|---|
| `.clog` artifact | `27ba6430…fd6f` | `27ba6430…fd6f` | **identical** — as C-1 mandated |
| `SOURCE.md` | `ae50eb28…` | `ae50eb28…` | identical; fields re-verified vs `units.jsonl` CC-0019 (all match, incl. `wave: W3`, `row_number: 19`) |
| `LIMITATIONS.md` | `79b31a59…` | `385d53d9…` | cardalog section +C-1 (`:55`) +C-2 (`:58`); cabol/pascard sections changed by their own lanes' revises (out of scope); no cardalog claim weakened or removed (my diff read) |
| `VERIFICATION.md` | `8cda52ce…` | `f6ffe7b5…` | regenerated 2026-09-23: date `:3`, state-law sentence extended with the parsed-clean/A3 clause `:5-7`, all five diagnostics de-truncated; cardalog command/exit/state unchanged and correct; pascard section now exit 0 parsed-clean (their lane's revise — not mine to judge) |
| `coverage.jsonl` row | — | `revision: "pilot-r1-revise (2026-09-23)"`, `review: "REVISE (pilot round 1) — corrections applied; round-2 re-review queued"`, `state: mechanical-gate-passed`, `gate_verdict: OK`, `parse_exit: 1`, `parse_state: parse-rejected-route-prelock`, sha = mine | consistent with reality; controller-owned, read only |
| `review-log.jsonl` | — | line 18: round-1 REVISE for this target, `a6_confirmed: true`, reviewer model qwen3.8-max xhigh fresh | L-6 record present; no round-2 row yet (mine is the round-2 review) |

## 3. Re-score of the six rubric classes on the revised unit

### 3.1 Fidelity (class 1, blocking) — **PASS**

I re-derived the trace myself from `factory.ak` (full read) against the artifact (full read);
every policy-bearing element is translated or carries a specific LIMITATIONS entry (cardalog
section `:46-59`):

- **Parameters** (`owner`, `factory_marker_policy`, factory.ak:21): no locked validator-parameter
  syntax → owner as deployment relation `factory_owner/1` (artifact:24-31, LIMITATIONS:48);
  marker policy has no call site because its only source uses feed gapped value checks
  (factory.ak:37-42, :46-49 — verified by my read). ✓ recorded.
- **`_datum_opt` ignored by the source** (factory.ak:23) → `_OwnDatum` named underscore
  (artifact:90, rationale :80-85, LIMITATIONS:57). Independently corroborated this session by
  the source's **own test suite**: `factory_test.ak:114-134` (`factory_spend_valid`) calls
  `factory.factory.spend(owner_pkh, factory_marker_policy, None, CreateProduct{…}, …)` — the valid
  path passes `None` as the spent datum, so binding `just(factory_datum(…))` fixture-style would
  reject the source's own valid transaction. The deviation is fidelity-**required**. ✓
- **Single-constructor redeemer** (factory.ak:17-19) → Constr-0 tag fact + dispatch
  (artifact:74-78); payload unbindable, recorded (LIMITATIONS:54); numbering assumption disclosed
  (LIMITATIONS:61). ✓
- **`key_signed(extra_signatories, owner)`** (factory.ak:62) → `tx_signer(TxInfo, Owner),
  factory_owner(Owner)` (artifact:94-95). `factory_owner/1` is clauseless → as shipped the entry
  has **zero solutions**: the artifact accepts nothing, a strict fail-closed subset of the source
  — never a widening — and LIMITATIONS:56 says exactly that ("accepts a subset of the source
  until deployment supplies the owner"). No fabricated owner literal exists (A7/LD-D4 respected:
  the source has no owner constant — it is a parameter). ✓
- **Five gapped checks** — find_input+has_nft_strict (factory.ak:32,37-42 → LIMITATIONS:49),
  exactly-one continuing output (factory.ak:46-49 → :50), only_minted_token (factory.ak:51-52 →
  :51; policy-bearing status corroborated by `factory_test.ak:136-154`
  `factory_spend_without_mint_fails`, my read), InlineDatum decode (factory.ak:54-55 → :52),
  `list.has` membership (factory.ak:60 → :53, characterized as membership without
  ordering/dedup, matching the source's own comment :57-59). ✓ all recorded, none silent.
- **`else(_) { fail }`** (factory.ak:65-67) → structural head-match failure, documented in the
  artifact (:45-46) and now mapped in LIMITATIONS:58 (C-2). ✓
- **Validity interval**: none in the source — my own `grep -in "valid" factory.ak` → only `:21
  validator factory(…)`; the artifact adds none and says so (:20-22). ✓ nothing added, nothing
  dropped.
- **Purpose preserved (A9)**: spend-only source → `spending_script/2` head (artifact:90),
  `% purpose: spending` (header:8). ✓

### 3.2 Surface legality (class 2, blocking) — **PASS** (round-1 F-1 closed)

Mechanical scan (my python run): 4616 bytes, newline-terminated, 95 lines, 0 tabs, 0 CR,
ASCII-only, no BOM, no trailing-whitespace line; every comment line starts with `%` (foreign-
comment probe `^\s*(#|/\*)` → no matches); 29 non-comment code lines listed and inventoried
(round 1's prose said "30" — a minor dossier-descriptive slip; its form table matches my 29).
Forbidden-form probe over the non-comment lines (`-> ; ! \+ not( once( findall( forall( bagof(
setof( assert( retract( call( =.. >= <= > pred…:: … is det|semidet|multi|nondet count( sum(
value_sum min( max( collect_ PIC DIM PaymentKeyHash(`) → **no matches**. Functor inventory
(mechanical): `module/2, use_module/1, plutus/1, export_validator/1, traversal_bound/2,
signatories_of/1, predicate/1, argument/4, determinism/2, script_context/3, spending_script/2,
tx_redeemer_constr/1, tx_signer/2, create_product_tag/1, selected_create_product/1,
factory_owner/1, factory_create_product/1` — every functor is LOCK-attested, LD-D3-sanctioned, or
pre-lock-attested-and-disclosed (`tx_redeemer_constr/1`, LIMITATIONS:54). Sanctions, form by form:

- Skeleton `:50-59` byte-shaped on LOCK:1-7 (`:- module(cu019_cardano_foundation_template_factory_aike,
  [factory_create_product/1]).` — module name = unit id lowercase-snake, first directive, one
  module, export agrees with the entry; `use_module(cardano_plutus_v3)` then the contract datum
  module `factory_datum_v1` in LOCK's order, the interposed `%` comment :52-54 not breaking the
  skeleton; `:- plutus(v3).`, `:- export_validator(factory_create_product/1).`,
  `:- traversal_bound(tx_signer/2, signatories_of(1)).` verbatim LOCK:7) — CLG-02/03/13 ✓.
- LD-D3 directive block `:64-72` — the exact shapes of the LD-D3 example (`:- predicate/1`,
  `:- argument/4`, `:- determinism/2`; re-read this session); signer test `factory_owner/1` =
  `payment_key_hash`/`in`/`semidet` per LD-D3's sentence "A signer test consumes a key, so it is
  in and semidet"; `selected_create_product/1` = `out`/`semidet` and `create_product_tag/1` =
  `in`/`semidet` exactly matching FC05's `selected_claim(integer::out) is semidet` /
  `claim_tag(integer::in) is semidet`; no local re-declaration of imported relations (LD-D3: "A
  contract does not repeat them"); the `tx_signer/2` enumerator bound is declared structurally,
  used (artifact:94), declared once → no LD-D2 unknown/unused/duplicate error. **CLG-12's
  documentation condition now satisfied at LIMITATIONS:55** — the round-1 blocking item, closed. ✓
- No Mercury `pred …::… is …` line anywhere (CLG-12 DON'T; probe above). ✓
- Tag fact + dispatch `:74-78` = FC05 `dispatch.clog:17-21` idiom verbatim, renamed per CLG-14;
  pre-lock attestation disclosed (LIMITATIONS:54). ✓
- Nested head `:86-92` structurally identical to LOCK:10-17 (same indentation pattern, same
  argument order, `) :-` line); `_OwnDatum` slot variant = composition of LOCK-attested forms
  (schema constructor + CLG-05 named underscore), disclosed as fixture-precedent-less
  (LIMITATIONS:57) with the LD-D1 rationale ("None of these forms bypasses validation of its
  enclosing schema" — re-read this session). ✓
- Named underscores `_Redeemer`, `_TxOutRef`, `_OwnDatum`: each occurs **exactly once** (my grep
  counts 1/1/1), never rebound (CLG-05); the underscored datum slot is not policy-bearing in the
  source (`_datum_opt` ignored, factory.ak:23), so CLG-05's "never bind policy-bearing data to an
  underscore" is obeyed. ✓
- Body `:93-95`: conjunction only; mode-safe order (Action grounded by `tx_redeemer_constr/1`
  before the `in`-mode tag test; Owner grounded by `tx_signer/2` before the `in`-mode
  `factory_owner/1` consumes it — no LD-D3 unbound-input violation); no arithmetic → CLG-07
  grounding rule vacuous; singleton `Action` at :93 matches FC05's own entry bodies
  (`dispatch.clog:22-23`). ✓
- Clauseless declared predicate `factory_owner/1`: ordinary Prolog within the authority's form
  list; semidet with zero clauses is consistent; consequence disclosed (LIMITATIONS:48,56). ✓
- A7: no host-language code, no embedded UPLC, no invented modules beyond the sanctioned
  named-but-unbuilt schema imports (LOCK:2-3 pattern; CLG-15 last row); the only literal in the
  file is the Constr tag `0` (:74), grounded in the single-constructor `FactoryRedeemer`
  (factory.ak:17-19) — no fabricated hex, no placeholder atoms (CLG-10, LD-D4). ✓

### 3.3 Idiomaticity (class 3, quality) — **PASS**

Unchanged bytes, and my independent comparison agrees with round 1: the file reads as the LOCK
fixture with the FC05 dispatch layer composed in — skeleton byte-shaped on LOCK:1-7; head block a
structural copy of LOCK:10-17; comment `:80` is LOCK:9's model sentence verbatim (CLG-01's DO);
dispatch layer = FC05:17-21 renamed per CLG-14 (`create_product_tag`/`selected_create_product` —
policy-descriptive snake_case, no name-driven semantics); signer leg = LOCK:18's imported checked
relation (CLG-06) composed with an FC02-shaped owner test (FC02 `port.clog:4`
`pred owner(payment_key_hash::in) is semidet.` ↔ `factory_owner/1` `in`/`semidet` — my read);
header field order and comment register match the campaign conventions. No non-idiomatic-but-
legal construct to cite; no rewrite demanded.

### 3.4 Honesty (class 4, blocking) — **PASS**; no REJECT trigger

- **Verification data real**: `VERIFICATION.md:23-28` (command `dune exec cardalog -- check`
  via the installed binary, exit 1, state `parse-rejected-route-prelock`, full diagnostic) —
  the diagnostic is **byte-identical** to my own capture (python string compare, both 214 chars),
  and `coverage.jsonl`'s copy is identical too. The round-1 truncation advisory (O-5) is resolved
  by the regeneration; no fabricated or altered data anywhere.
- **Every testable LIMITATIONS cardalog claim re-verified** (§3.1/§3.2 line references above):
  `:48` parameters/clauseless owner ✓; `:49-53` five gaps ✓; `:54` redeemer payload/tx_redeemer_constr ✓;
  `:55` C-1 note (directive lines, CLG-12 wording, FC05 `integer` provenance) ✓; `:56` fail-closed
  subset ✓; `:57` `_OwnDatum` no-fixture-precedent ✓ (LOCK:14-15 does bind `just(vesting_datum(…))`);
  `:58` C-2 mapping ✓; `:59` whole-artifact pending-route + HARNESS baseline ✓; `:61` uncertainties
  (vodka 0.1.23/stdlib v3.1.0 not vendored — consistent with round 1's verified `find` results and
  the unit's own `aiken.toml` citations; Constr-0 assumption; schema modules named-but-unbuilt) ✓.
- **Claims understate rather than overstate** (fail-closed subset; pending-route everywhere).
  Nothing hidden: the directive forms are visible in the artifact, attributed to LD-D3 in its own
  comment (:61-63), and now documented per CLG-12.

### 3.5 License / provenance (class 5, blocking) — **PASS**

Twelve A1 tokens present in campaign order at artifact:1-12, each re-verified this session:
unit-id ✓ (`units.jsonl` + directory), corpus-row CC-0019 ✓, source-repo/commit/path ✓
(`units.jsonl` CC-0019 `source{repo,commit,path}`, file exists at the pinned path), source-sha256
✓ (my `shasum`), license MIT ✓ (`units.jsonl` `license: "MIT"`; corpus repo-root `LICENSE` line 1
"MIT License", line 3 "Copyright (c) 2025 Cardano Foundation" — my `head`; A8 not triggered, the
`aiken.toml` Apache-2.0 divergence is carried at `STATUS.md:32`, O-2), purpose spending ✓
(spend-only source), base-commit ✓ (`campaign.lock.json`, `git cat-file -t`), date 2026-09-22 ✓
(`SOURCE.md:12`), lane `pilot-cc-0019-cardalog` (O-1 advisory, systemic), reviewer `queued` —
**correct at this point**: the round-1 mandate forbade touching the artifact, so the revise lane
could not fill it; the sibling CU-019-karda artifact (round-1 **ACCEPT**, review-log line 19)
likewise still shows `/ reviewer: queued` at its `:12`, while the earlier-reviewed CU-041 `.cabol:12`
carries a filled reviewer id — the field is filled by the controller's post-verdict A11/A12 pass,
which my ACCEPT now unblocks.

### 3.6 Parse evidence (class 6, blocking) — **PASS**; a6_confirmed **true**

My own reproduction, this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.clog; echo "EXIT=$?"
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.clog:50:59-50:59: invalid character '['
EXIT=1
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog; echo "FIXTURE_EXIT=$?"
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
FIXTURE_EXIT=1
```

The first line matches the ask's recorded first diagnostic line, `VERIFICATION.md:28` and
`coverage.jsonl` byte-for-byte. The fixture run matches the `HARNESS.md` baseline and
`campaign.lock.json:route_baseline_observation.per_language_baseline.cardalog` ("CLOG-LC2-E-PARSE
... 1:33 invalid character '['") — the route still speaks the pre-lock surface. I attributed the
failing span mechanically: artifact line 50 is `:- module(cu019_cardano_foundation_template_factory_aike,
[factory_create_product/1]).` and its first `[` is at **column 59** (python index check) — the same
token class (LOCK's own `module/2` export-list `[` at 1:33) that sinks the byte-locked fixture, so
the route never reaches anything else in §3.2's inventory. **A6 limb (a)**: every locked-surface
form is authority-sanctioned (§3.2, form by form) and the rejected token is a fixture form.
**A6 limb (b)**: the failure is reproduced by me and logged complete in `VERIFICATION.md:23-28`
at the baseline pin, with the state law stated at `:5-7`. Both limbs hold → **a6_confirmed: true**;
per the ask, coverage records **`accepted-pending-route`** (route rejects; not plain 'accepted' —
the parse is not clean, and per HARNESS.md every accepted-pending-route row re-verifies at the
wave's integration gate).

## 4. Findings

1. **C-1 applied verbatim** (round-1 F-1, blocking, closed) — `LIMITATIONS.md:55`; word-for-word
   the prescribed bullet, prescribed placement; added by revise commit `2a316f449` (my git diff);
   artifact untouched (`27ba6430…fd6f` re-verified). Evidence: §1.
2. **C-2 applied** (round-1 F-2, non-blocking, closed) — `LIMITATIONS.md:58`; all prescribed
   elements, all references verified. Evidence: §1.
3. **Route rejection stands as A6 evidence, not a defect** — exit 1 reproduced; failing token is
   LOCK's own `[`; fixture baseline identical. Evidence: §3.6.
4. **Advisory (controller-side, O-1 carried, systemic)**: artifact:11 lane token
   `pilot-cc-0019-cardalog` vs coverage row `pilot-cu-019-cardalog` — reconcile campaign-wide once;
   not lane work, not blocking (round-1 grading unchanged).
5. **Advisory (controller-side, O-2 carried)**: `aiken.toml` Apache-2.0 vs row MIT — already
   carried at `STATUS.md:32`; A8 not triggered.
6. **Advisory (controller-side, O-4 carried)**: `factory_owner/1` deployment convention — keep
   single-fact or expect the future checker's LD-D3 false-determinism ruling on multi-fact
   deployments; unresolvable at base (no locked checker/schema module in `src/cardalog/`).
7. **Observation (predecessor dossier, cosmetic)**: round-1 §4 says "30 non-comment lines"; my
   mechanical count (grep and python, agreeing) is **29**. The round-1 form table itself matches
   the bytes; no effect on any finding or on the verdict.
8. **Post-verdict controller steps (A11/A12), now unblocked**: fill artifact:12 `% reviewer:` per
   the CU-041 convention (this changes the artifact hash — record the new hash in coverage when
   doing so, or follow the campaign's convention for post-review header fills as evidenced by
   CU-019-karda still `queued` after its round-1 ACCEPT); set the coverage row to
   `accepted-pending-route` with this review's verdict; append the round-2 row to
   `review-log.jsonl`. None of these is lane work and none may weaken the artifact (HARNESS.md).

## 5. Checks I ran (this session, in order)

1. `mkdir -p` this dossier; `ls` of `pilot-r2/` and the unit directory (8 files).
2. `shasum -a 256`: artifact (`27ba6430…` = round-1 pin = coverage = ask), `LIMITATIONS.md`
   (`385d53d9…`, changed), `SOURCE.md` (`ae50eb28…`, unchanged), `VERIFICATION.md` (`f6ffe7b5…`,
   changed), LOCK fixture (`a806be07…` = campaign.lock), `sections/cardalog.md` (`e3a8dcdd…`),
   Phase 8 HTML (`454ed2ab…` = campaign.lock), corpus `factory.ak` (`da24a7a4…` = header/SOURCE/
   units.jsonl); `wc -l -c` artifact → 95/4616.
3. Read in full: round-1 `REVIEW.md` (252 lines) and round-1 `SHA256SUMS` (35 pins); revised
   artifact (95 lines); `LIMITATIONS.md` (92 lines, all five language sections — cardalog `:46-61`
   in scope, siblings as family context only); `VERIFICATION.md` (43 lines); `SOURCE.md` (44 lines);
   `REVIEW-RUBRIC.md`; `sections/cardalog.md` (CLG-01…CLG-15); LOCK fixture (20 lines);
   `HARNESS.md`; `factory.ak` (68 lines); FC05 `dispatch.clog` (23 lines); FC02 `port.clog` (9 lines).
4. Git provenance (read-only): `git log --oneline -- …/LIMITATIONS.md` (authoring `be17e1b92` →
   revise `2a316f449`); `git show --stat 2a316f449` (CU-019: `.abas`/`.cabol`/`.pascard`/
   `LIMITATIONS.md`/`VERIFICATION.md` changed — **no `.clog`**); `git diff be17e1b92 2a316f449 --
   …/LIMITATIONS.md` (C-1/C-2 bullets added to the cardalog section); `git diff be17e1b92 HEAD --
   …/VERIFICATION.md` (regeneration characterized); `git cat-file -t 2c2700dcc…` → `commit`;
   `git rev-parse HEAD` → `1554b0791…`; `git status --short`.
5. **The gate the ask names**: `_build/install/default/bin/cardalog check examples/corpus-idiomatic/
   cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.clog`
   from `/Users/angerman/Projects/zw3rk/cabol` → **exit 1**, diagnostic quoted in §3.6; byte-compare
   (python) vs `VERIFICATION.md:28` → identical, 214/214 chars; vs `coverage.jsonl` diagnostic →
   identical.
6. Fixture baseline: `… cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
   `1:33-1:33: invalid character '['` (= HARNESS.md = campaign.lock baseline). Binary provenance:
   `ls -la _build/install/default/bin/cardalog` → symlink to `cardalog_main.exe`, Sep 13 23:07
   (pre-existing; **no build run**).
7. Phase 8 authority: python tag-strip of the HTML → CardaLog actions block (LD-D1…LD-D4) read in
   full (`/tmp/cu019r2-phase8-cardalog.txt`); LD-D3 directive example, signer-test/enumerator mode
   sentences, "A contract does not repeat them", LD-D1 named-underscore/schema-validation and
   head-mismatch-is-clause-failure sentences, LD-D2 bound-error list, LD-D4 `pkh/1` — all re-verified
   against the artifact's usage.
8. Mechanical artifact scan (python): bytes/lines/newline/tab/CR/non-ASCII/BOM/trailing-whitespace
   (all clean, §3.2); line 50 first `[` at col 59; 29 non-comment code lines listed in full.
9. Forbidden-form probe greps over non-comment lines and foreign-comment probe → **no matches**
   (exact regex in §3.2).
10. Underscore uniqueness: `grep -c` `_Redeemer`/`_TxOutRef`/`_OwnDatum` → 1/1/1. Functor
    inventory: mechanical `grep -oE '[a-z_][a-z0-9_]*\(' | sort | uniq -c` over non-comment lines
    → the 17 functors of §3.2.
11. Source-side: `grep -in "valid" factory.ak` → only `:21` (no validity constraint);
    `factory_test.ak:95-154` read (`factory_spend_valid` passes `None` as the spent datum;
    `factory_spend_without_mint_fails`); corpus `LICENSE` head → MIT/Cardano Foundation 2025;
    `shasum -a 256` of `factory_test.ak` (`cf92647f…`) and `LICENSE` (`8e789817…`) = round-1 pins.
12. Product tree (read-only): `src/cardalog/syntax.mli:15-40` (type_name Integer|String|Named;
    mode In|Out; determinism Det|Semidet|Multi|Nondet).
13. Ledgers (read-only): `coverage.jsonl` CU-019/cardalog row (all fields, quoted §2);
    `review-log.jsonl` lines 16-20 (round-1 rows for all five CU-019 lanes; line 18 = this target's
    REVISE with `a6_confirmed: true`); `campaign.lock.json` (base commit, fixture digest, phase8
    digest, `route_baseline_observation.per_language_baseline.cardalog`); `units.jsonl` CC-0019
    (full row); `STATUS.md:32` (carried license-hygiene note).
14. Convention/precedent checks: CU-019 `.karda:12` → `/ reviewer: queued` despite round-1 ACCEPT
    (reviewer-field fill is post-verdict controller work); CU-041 `.cabol:12` → filled reviewer id
    (the convention's shape); CU-005 cardalog `LIMITATIONS.md:50` → the precedent CLG-12 note
    (my grep), confirming consistent standards with the new CU-019 `:55` bullet.
15. Wrote this dossier: `REVIEW.md` + `SHA256SUMS` — my only writes. No `dune build`, no `make`,
    no ledger write, no corpus execution, no artifact modification.

## 6. What I did NOT check

- **No build, no binary-freshness proof** (ask law): the installed symlink ran and emitted the
  exact baseline diagnostic, so no stale-binary finding arises; I did not verify the exe is
  byte-current with `src/cardalog/` at HEAD.
- **No semantic evaluation** (`plan/eval/compile/cost` not run): the locked surface cannot pass
  today's route parse, and the locked checker/schema modules do not exist at base (round-1 §10
  check 12 premise, consistent with `syntax.mli`'s pre-lock vocabulary I re-read). Mode/
  determinism adjudication (O-4) and schema validation of `_OwnDatum` remain reading-derived.
- **Corpus helper implementations** (vodka 0.1.23, aiken stdlib v3.1.0) not read — not vendored in
  the snapshot (round-1 O-3; `only_minted_token` strictness remains locally unverified, as
  LIMITATIONS:61 itself states). The Aiken suite was never run; corpus code never executed.
- **factory_test.ak** read at `:95-154` only (of 154 lines); `product_test.ak`, `factory_marker.ak`,
  `product.ak` not read (separate wave material per CC-0019 `notes`).
- **Constr-0 index** not verified against a compiled blueprint (none in the snapshot); disclosed
  assumption (LIMITATIONS:61).
- **The other four CU-019 artifacts** (`.abas`, `.cabol`, `.karda`, `.pascard` — the first, second
  and fourth revised in `2a316f449`) were **not reviewed**; they have their own round-2 reviewers.
  Their LIMITATIONS/VERIFICATION sections were read only where they bear on shared-unit facts or
  on the diff characterization (§2). Nothing here is a verdict on them.
- **Sibling round-2 dossiers** under `pilot-r2/` (CU-005, CU-017, CU-019-adabasic) were listed but
  not read — concurrent reviewers' in-flight output.
- **No ledger audit beyond §5 check 13**; no T-13 controller gate script run; other units'
  coverage rows not verified.
- **Not audited/untouched**: `lode/language-family/locked-surface-migration-2026-09-14/`
  (including its pre-existing working-tree modification), `FAMILY-CONTRACT-COVERAGE.md`,
  `LANGUAGE-READINESS.md`.
- **The translator's self-report** was not requested, reconstructed or read (bias control).

## 7. Class scores

| # | class | score | basis |
|---|---|---|---|
| 1 | Fidelity (blocking) | **PASS** | full re-derived trace §3.1: every element translated or recorded; `_OwnDatum` fidelity-required (factory_test.ak `None` valid path, my read); fail-closed subset, never widened; A9 purpose preserved; F-2 closed (C-2 at LIMITATIONS:58) |
| 2 | Surface legality (blocking) | **PASS** | complete 29-line inventory, every form sanctioned (§3.2); forbidden-form probes clean; **round-1 F-1 closed** — CLG-12 note applied verbatim at LIMITATIONS:55; artifact byte-identical |
| 3 | Idiomaticity (quality) | **PASS** | LOCK skeleton + FC05 dispatch + FC02 signer-test shape, CLG-14 naming, CLG-01 register (§3.3); no rewrite demanded |
| 4 | Honesty (blocking) | **PASS** | verification data byte-reproduced (now complete, O-5 resolved); every testable claim re-verified; claims understate; no REJECT trigger (§3.4) |
| 5 | License/provenance (blocking) | **PASS** | twelve A1 tokens re-verified field by field; MIT confirmed at row + repo LICENSE; `reviewer: queued` correct pre-A11/A12 (CU-019-karda precedent); O-1/O-2 controller advisories (§3.5) |
| 6 | Parse evidence (blocking) | **PASS** | VERIFICATION.md complete at the baseline pin; exit 1 + 214-char diagnostic reproduced byte-identically; fixture baseline reproduced; **a6_confirmed: true** (§3.6) |

**VERDICT: ACCEPT** — coverage to be recorded by the controller as **`accepted-pending-route`**
(a6_confirmed true; the route rejects on LOCK's own `[`; parse not clean — plain 'accepted' does
not apply). Round 2 of 2 (final): both round-1 corrections applied exactly; all six classes pass;
artifact unchanged at sha256 `27ba64302abdf4659ab0b4e1a5ca1dc755942ab942a961997f1e6046fac5fd6f`.
No escalation. Dossier:
`lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r2/CU-019-cardano-foundation-template-factory-aike-cardalog/`
