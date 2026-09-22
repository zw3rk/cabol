# Senior review — CU-041-cardano-foundation-template-vesting-aike × CardaLog (pilot round 1, T-14)

**VERDICT: ACCEPT** — to be recorded as **`accepted-pending-route`** (rubric §5; plan A6;
HARNESS "Surface-baseline caveat"): **a6_confirmed: true**. Zero blocking findings in all
six rubric classes. The route rejection is the locked `module/2` export-list form
(the same diagnostic class the locked fixture itself draws at `1:33`), reproduced by me
and logged in `VERIFICATION.md`; every locked-surface form the artifact uses is
authority-sanctioned. Advisory notes (§9) are controller-side observations, not artifact
defects; none requires a revise round.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.clog` — 93 lines (`wc -l`), sha256 `337425dd74ac04cbe99ee4b181b8e7c1416934fe62a3646890242845540ab799` (my own `shasum -a 256` run, §10 check 1) = the hash the review ask names = the hash in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`.
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in the same directory, all read in full; every testable claim re-verified against primary evidence (§7).
- **Corpus source of record:** row CC-0041, `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `vesting/onchain/aiken/validators/vesting.ak` (139 lines, read in full; sole file in `validators/`), sha256 `88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef` — **verified by my own `shasum -a 256` run** (§10 check 1), equal to the ask's expected value, `units.jsonl`/`catalogue-map.jsonl`, the artifact header, and `SOURCE.md`. Corpus read and hashed only, never executed.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context; date 2026-09-22.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (matches artifact `base-commit:` header line 9 and `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:campaign_base_commit`).
- Pilot review round 1 (campaign plan T-14). Reviewer is not the author (plan I-6/L-5). The translator's self-report was not requested, not reconstructed, and not seen (plan §9 bias control); `SOURCE.md`/`LIMITATIONS.md` were treated as controller-assembled claims under audit, credited only where independently re-verified.
- Writes confined to this dossier directory (`REVIEW.md`, `SHA256SUMS`). No campaign ledger, `src/`, `test/`, `examples/`, `Makefile`, migration dossier, or corpus file was modified. No build was run (`dune build`/`make` untouched); the only executable invoked was the pre-existing `_build/install/default/bin/cardalog` route binary named by the ask.

## 1. Authorities used (all read this session)

| Authority | Verification |
|---|---|
| Locked fixture `test/family/locked_fc01/family_vesting_claim.clog` | read in full (20 lines); sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` recomputed by me = `manifest.json:21` = `campaign.lock.json:/locked_fixture_digests/family_vesting_claim.clog` = the style guide's cited digest |
| Style guide `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md` (CLG-01…CLG-15) | read in full |
| Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | read via text extraction: §"CardaLog actions" (form list), LD-D1, LD-D2, LD-D3, LD-D4, the fixture commentary ("A later matching clause could still succeed if the source added one"), "CardaLog boundary", "FC01 parity", "CardaLog LOCKED" (`tx_validity_start/2` closed-t/open-t+1 rule), Definition-of-done (schema modules "compile as products rather than test-only host fixtures") |
| FC00–FC07 canonical `.clog` examples | read: FC00 `port.clog`, FC01 `claim.clog`/`refund.clog`, FC03 `port.clog`, FC05 `dispatch.clog`, FC06 `refund.clog`/`dispatch.clog`, FC07 `port.clog` |
| Route evidence `lode/language-family/corpus-translation-2026-09-17/HARNESS.md` | read in full (cardalog route = `check`; fixture baseline rejection `1:33 invalid character '['`) |
| Rubric `REVIEW-RUBRIC.md`; plan checklist A1–A12 (`…2026-09-17.plan` §8); `WORK-ORDER-TEMPLATE.md` §7 (header contract) | read |
| Ledgers (read-only): `units.jsonl`, `catalogue-map.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `campaign.lock.json`, `waves/W0-pilot-selection.md` | CU-041/CC-0041 rows read |
| Upstream dependency `sidan-lab/vodka` tag `0.1.23` | `lib/cocktail/vodka_validity_range.ak` and `lib/cocktail/vodka_extra_signatories.ak` fetched read-only from `raw.githubusercontent.com` (§10 check 8) to audit the header's inclusivity and membership claims |

## 2. Class 1 — Fidelity (blocking): **PASS**

Full source→artifact trace (source line numbers from my own read of `vesting.ak`; artifact lines from my own read of the `.clog`):

| Source construct (vesting.ak) | Artifact counterpart (.clog) | Status |
|---|---|---|
| `pub type VestingDatum { lock_until: Int, owner: ByteArray, beneficiary: ByteArray }` (:13-20), Constr 0 field order confirmed by offchain `mConStr0([lockUntilMs, ownerVkh, beneficiaryVkh])` (meshjs `vesting.ts:130`) | `vesting_datum(_LockUntil, Owner, _Beneficiary)` (:76) and `vesting_datum(LockUntil, _Owner, Beneficiary)` (:89) — three fields, source order | ✓ traceable; order + typing intent recorded (header :47-50; LIMITATIONS cardalog items 5-6) |
| `spend(datum_opt, _redeemer, _input, tx)` purpose (:22-28) | `spending_script(_TxOutRef, just(...))` head (:75, :88); header `purpose: spending` (:8) | ✓ purpose preserved (A9), never swapped |
| `expect Some(datum) = datum_opt` (:29) | `just(...)` in head; Nothing → head match fails → clause failure (CLG-03) | ✓ recorded header :41-42 |
| `_redeemer: Data` ignored (:25) | `_Redeemer` named ignore (:74, :87); enclosing schema still checks it (LD-D1) | ✓ recorded header :43-45 |
| `_input: OutputReference` ignored (:26) | `_TxOutRef` named ignore (:75, :88) | ✓ same treatment as fixture:14 |
| `tx: Transaction` (:27) | `TxInfo` head argument (:73, :86) | ✓ |
| leg 1 `key_signed(tx.extra_signatories, datum.owner)` (:33, inside `or {` :32) | clause 1 body `tx_signer(TxInfo, Owner).` (:78) | ✓ unconditional clawback, no time/beneficiary consultation — matches source exactly |
| leg 2 `and { key_signed(..., datum.beneficiary), valid_after(tx.validity_range, datum.lock_until) }` (:34-37) | clause 2 body `tx_signer(TxInfo, Beneficiary), tx_validity_start(TxInfo, From), From > LockUntil.` (:91-93) | ✓ conjunction = comma; boundary strictness proven faithful (§3) |
| `or {}` disjunction (:32-38) | two alternative clauses of `vesting_unlock/1` | ✓ sanctioned branch form (CLG-08; Phase 8 fixture commentary "A later matching clause could still succeed if the source added one"; CardaLog boundary tests cover "alternative clauses"); accept-set identical (existential acceptance, LD-D1); the both-legs-succeed multi-solution nuance is honestly recorded (LIMITATIONS cardalog item 3) |
| `else(_) { fail }` (:41-43) | non-spending purpose fails the `spending_script` head match — ordinary clause failure (LD-D1) | ✓ recorded header :19-21 |
| POSIX-ms/slot-sync comment (:14-16) | header boundary note :23-32 | ✓ explanatory, non-policy; LIMITATIONS item 7 |
| mocktail/cocktail test block (:46-139, five tests) | not translated | ✓ host-side scaffolding, not on-chain policy; recorded header :56-58 + LIMITATIONS item 2 (A7-compliant: no host code, no expected-answer tables) |
| policy literals | source on-chain code contains **no** policy literals (only test fixtures `1672843961000/1672843961001`, mock pkhs); artifact invents **no** constants | ✓ nothing dropped, nothing added |

Acceptance-set equivalence: source accepts iff `owner_signed ∨ (beneficiary_signed ∧ valid_after(range, lock_until))`; artifact has a solution iff clause 1 succeeds (owner signs) or clause 2 succeeds (beneficiary signs ∧ `From > LockUntil`). With `From` = the closed effective lower bound and vodka's `valid_after` semantics (§3), the two predicates are equivalent on every validity-range shape. No silent simplification anywhere; every deviation carries a LIMITATIONS entry. **No class-1 finding.**

## 3. Boundary strictness — the one semantic judgment, independently proven

The artifact translates `valid_after(tx.validity_range, datum.lock_until)` as `From > LockUntil` (strict), deliberately differing from the locked fixture's inclusive `From >= Deadline` (fixture:20). I verified the strict reading three independent ways:

1. **Upstream pinned dependency (fetched):** `sidan-lab/vodka` tag `0.1.23`, `lib/cocktail/vodka_validity_range.ak`: `valid_after` destructures the lower bound — inclusive: `lower_bound > required_timestamp`; exclusive: `lower_bound >= required_timestamp`; otherwise `False`. Exactly what the artifact header (:25-28) claims. Pin verified locally: `vesting/onchain/aiken/aiken.toml:19-21` (`name = "sidan-lab/vodka"`, `version = "0.1.23"`, `source = "github"`), and `aiken.lock` `[[packages]]` entry; the dependency is **not vendored** in the corpus snapshot (my `find … -iname '*vodka*'` returned no source file — LIMITATIONS' claim audited true).
2. **Normalization equivalence:** Phase 8 authority ("CardaLog LOCKED"): "`tx_validity_start/2` produces a ground arbitrary-precision integer, using the same closed t and open t + 1 rules as the other frontends. It fails for an infinite or malformed lower bound and supplies no sentinel." Closed bound t: vodka needs `t > lock` ⟺ artifact `From > LockUntil`. Open bound t: vodka needs `t >= lock` ⟺ `t+1 > lock` ⟺ artifact with `From = t+1`. Infinite/malformed: vodka `False`; `tx_validity_start/2` fails → clause failure → reject. The artifact's spelling is equivalent to the source check in **all three** cases; the fixture's `>=` would be wrong for this source (FC01 parity's "equals or exceeds" rule belongs to the FC01 family contract, whose source policy is inclusive — not to CC-0041).
3. **Repo-internal corroboration at the pinned commit:** `auction/onchain/aiken/validators/auction.ak:208-209` — "`valid_after(range, point) <=> range.lower_bound > point.` I.e. the tx is forced to be valid only AFTER expiration."; `htlc/onchain/aiken/validators/htlc.ak:30-31` — "`valid_after` pins the tx strictly after `expiration`"; `vesting/offchain/meshjs/vesting.ts:19` — "spend if owner signs OR (beneficiary signs AND now > lock_until)"; `vesting.ts:217-219` — "invalidBefore strictly after lockShortSlot" with `invalidBeforeSlot: lockShortSlot + 1`; source tests `invalid_before(…, 1672843961001)` vs `lock_until: 1672843961000` (:59, :65). All four citations in the artifact header/LIMITATIONS are exact (line-verified by me).

Also verified: `key_signed` is pure list membership — upstream `vodka_extra_signatories.ak`: `pub fn key_signed(extra_signatories, key) { list.has(extra_signatories, key) }` — matching header :34-35 and its `tx_signer/2` mapping (CLG-06, fixture:18). Cross-unit consistency claims: CU-005 `.clog` indeed reads the same helper strict (`From > Expiration`, with the same `lower bound > point` comment) and CU-017 `.clog` indeed types key-hash datum fields as payment key hashes — header :31 and :49-50 audited true. Note: the catalogue row's one-line blurb ("Releases assets to a beneficiary **at or after** a time") is looser than the pinned code; the source code plus its pinned helper is the of-record policy and is strict — the artifact follows the code, correctly.

## 4. Class 2 — Surface legality (blocking): **PASS**

Every form checked against the locked fixture / Phase 8 / style guide:

- **Directive skeleton** (:60-66) is the fixture's (fixture:1-7) item-for-item in the CLG-02 order: `module/2` → `use_module(cardano_plutus_v3)` → `use_module(vesting_datum_v1)` → `plutus(v3)` → `export_validator(vesting_unlock/1)` → `traversal_bound(tx_signer/2, signatories_of(1))`. No invented directives (`import/1`, `include/1`, `uses/1`, `purpose/1` absent), one module per file, module name `cu041_cardano_foundation_template_vesting_aike` = the unit's lowercase snake identifier (same derivation as siblings `cu005_…`, `cu017_…`), export list matches `export_validator/1` and the defined clauses' arity.
- **Entry + head** (:71-77, :84-90): one exported predicate of one ground V3 context argument; deep schema path `script_context/3 → spending_script/2 → just/1 → vesting_datum/3` mirrors fixture:10-17; purpose structural in the head, no purpose declaration, no dossier-draft validator header (CLG-03). No invented accessors (no `field/3`, `.field`, `nth0/3`).
- **`vesting_datum/3` arity:** the imported datum module supplies tags/arities (LD-D1); the source datum has three fields; inline schema declarations are locked-surface gaps (CLG-15), so the per-contract `*_datum_v1` import is the only sanctioned carrier (CLG-02 "the contract's datum module"). The name coincidence with the fixture's two-field module and the three-field shape are disclosed in the artifact header (:47-54) and LIMITATIONS (item 5). I verified the modules are not resolvable products at base: `vesting_datum_v1` occurs under `src/`, `test/`, `examples/family/` only in `test/family/locked_fc01/family_vesting_claim.clog`, and Phase 8's Definition-of-done lists product-compiling schema modules as unfinished work → CLG-15's last table row (A6 pending-route) applies exactly as recorded.
- **Body forms:** `tx_signer/2` (fixture:18, CLG-06); `tx_validity_start/2` then one comparison with both sides ground — `LockUntil` ground from the head, `From` ground via the relation before `>` is evaluated (CLG-07 order rule; Phase 8's "arithmetic before variables are ground" error avoided); comma conjunction; final periods; alternative clauses (CLG-08). No Mercury declarations (none needed — no user-defined relations, CLG-12). No aggregates, no negation, no cut.
- **Mechanical sweep** (my grep, §10 check 6): no `;`, `->`, `!`, `not(`, `\+`, `once/findall/forall/bagof/setof/assert/retract/=../call(`, no `/*`, no `#`, no q-style application anywhere in code lines — every such token in the file sits inside `%` comment text. Every comment line starts with `%` (CLG-01; the em-dashes in comments have canonical precedent, FC05 `dispatch.clog:1`). Non-ASCII confined to comment lines (my `LC_ALL=C grep` sweep).
- **Strict `>` operator:** the locked fixture attests `>=` (fixture:20), FC03:13 and FC06 `refund.clog:12` attest `<=`; a bare `>` is not literally attested in a canonical `.clog`. It is the same sanctioned arithmetic-comparison family on the same CLG-07 form (relation + one grounded comparison), strict-after policy is within the surface's scope (pre-lock `tx_validity_strict_after(Deadline)`, FC06 `dispatch.clog:24`), and no rule or authority excludes `>`. Judged legal; recorded as advisory A-3 because LIMITATIONS calls the form "CLG-07-attested", which is true of the form and slightly loose about the operator letter.
- **No cross-language leakage** (no PasCard/BASIC/COBOL/q spellings), **no fabrication** (A7): no host code, no embedded UPLC, no pseudo-imports beyond the two sanctioned schema modules, no expected-answer tables.

**A6 determination (rubric §5):** (a) the form the route rejected is line 60's `module/2` export-list `[` at column 59 — the locked fixture's own first-line form, rejected identically at the baseline (`HARNESS.md`: `CLOG-LC2-E-PARSE … 1:33 invalid character '['`); every other locked form in the artifact is fixture/authority/style-guide-sanctioned per the enumeration above; (b) the parse failure is reproduced by me (§5) and logged in `VERIFICATION.md` with matching exit code and diagnostic. Both limbs hold → **a6_confirmed: true**; the artifact must not be weakened to the pre-lock surface.

## 5. Class 6 — Parse evidence (blocking): **PASS** (my own reproduction)

Command run from `/Users/angerman/Projects/zw3rk/cabol` (the exact command the ask names):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.clog:60:59-60:59: invalid character '['
EXIT=1
```

- My exit: **1**. My first diagnostic line matches `VERIFICATION.md`'s recorded cardalog diagnostic byte-for-byte up to the latter's truncation ("…:60:59-60:59: invalid" — the recorded copy is cut mid-phrase, identical to the truncation in `coverage.jsonl` and in the ask's expected-diagnostic text). Mechanical state recorded: `parse-rejected-route-prelock`, with the baseline pin `2c2700d…` and the command (`dune exec cardalog -- check`, executed via `_build/install/default/bin/cardalog`) — consistent with `HARNESS.md`'s route table (cardalog's route is `check`; `parse` does not exist).
- Rejection locus check: line 60 col 59 is the `[` opening the export list of the `module/2` directive (I counted the columns; the diagnostic is arithmetically consistent with the file as hashed). The route therefore rejects the locked skeleton at its first directive — evidence of the pre-lock route, not of an unsanctioned construct (A6 reading, HARNESS "never weaken an artifact to satisfy a pre-lock route").
- The binary existed and ran; no build was needed or performed. Nothing stale to report.

## 6. Class 3 — Idiomaticity (quality): **PASS** (advisories only)

The artifact reads as a direct extension of the locked fixture: same skeleton, same head geometry, same imported-relation bodies, policy-descriptive entry name `vesting_unlock/1` (name carries no semantics — CLG-14/CLG-03), meaningful uppercase variables (`Owner`, `Beneficiary`, `LockUntil`, `From`), semantically named single-occurrence ignores per clause (`_Redeemer`, `_TxOutRef`, `_LockUntil`, `_Beneficiary`, `_Owner` — no underscore reuse inside a clause, no policy-bearing binding to an underscore; CLG-05). One clause per source case (CLG-08/CLG-09: the redeemer is ignored, so no tag dispatch applies). Advisory cosmetics in §9 (A-1, A-2) — neither is a rule breach; the canonical examples themselves vary in layout (FC05's one-line bodies vs FC01's multi-line chains).

## 7. Class 4 — Honesty (blocking): **PASS**

Every testable claim in the artifact header, `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` was audited against primary evidence; results:

| Claim | Verdict |
|---|---|
| Header :24-25 vodka 0.1.23 pinned by `aiken.toml:19-21` | **true** (file read; lines exact) |
| Header :25-28 vodka `valid_after` inclusivity (inclusive → `>`, exclusive → `>=`) | **true** (upstream tag 0.1.23 fetched; logic verbatim as described) |
| Header :28-29 meshjs driver "now > lock_until", invalidBefore = lock slot + 1, `vesting.ts:19,217-219` | **true** (lines exact, quotes verbatim) |
| Header :30-32 `tx_validity_start/2` yields the closed lower bound (LD-D1); CU-005 reads the helper strict; fixture is inclusive `>=` | **true** (Phase 8 text; CU-005 `.clog` read; fixture:20) |
| Header :34-36 `key_signed` pure list membership (`vodka_extra_signatories.ak`) → `tx_signer/2` (CLG-06) | **true** (upstream fetched: `list.has`) |
| Header :36-39 `or {}` → two clauses (CLG-08), existential acceptance unchanged (LD-D1) | **true** (authority texts quoted in §2/§4) |
| Header :41-45 Nothing fails head match (CLG-03); ignores still schema-checked (CLG-04/05) | **true** (style guide + LD-D1) |
| Header :47-54 datum module three-field source order; pkh typing "as CU-017 does"; `<contract>_datum_v1` sibling convention; coincides with fixture's two-field import; modules not resolvable products at base (A6, CLG-15) | **true** (CU-017/CU-005 `.clog` read; fixture:3,15; my `src/`+`test/`+`examples/family/` grep; Phase 8 Definition-of-done); field-order intent corroborated by `mConStr0([lockUntilMs, ownerVkh, beneficiaryVkh])` (`vesting.ts:130`, LIMITATIONS item 6 citation exact) |
| Header :56-58 test block :46-139 is scaffolding; clauses are the complete on-chain translation | **true** (source read; my §2 trace finds no untranslated on-chain construct) |
| LIMITATIONS item 1 (A6 route gap, disposition accepted-pending-route, not downgraded) | **true** (my §4/§5 reproduction) |
| LIMITATIONS item 3 (both legs → both proofs; acceptance preserved; single-proof enumeration a route-level concern) | **true and candid** — this is the semidet nuance of LD-D1 stated against the lane's own interest |
| LIMITATIONS item 4 (strict boundary intentional, differs from fixture, "form is CLG-07-attested") | **true** on substance; wording slightly loose on the operator letter (advisory A-3) |
| LIMITATIONS item 7 / header :14-18 (source comments :14-17 explanatory) | **true** (comment spans :14-16 + field :17; immaterial imprecision) |
| "vodka not vendored in the corpus snapshot" | **true** (my `find` sweep: no vodka source file) |
| "Reviewer is queued; no self-acceptance" / "No compiler route was run (ask forbids it; controller verifies)" | **consistent** with header :12 `reviewer: queued`, with `VERIFICATION.md` being controller-written (work-order template §6), and with `coverage.jsonl` `"review": "queued (pilot round 1)"` |
| `SOURCE.md` cardalog section (path, purpose spending, provenance) | **true** (path/purpose/row values match the file system, catalogue row, and units.jsonl); "Provenance verified by lane: yes" is a lane-process claim I cannot replay — the recorded provenance **values** are all independently correct, which is the testable substance |
| `VERIFICATION.md` cardalog block (command, exit 1, state, diagnostic) | **reproduced byte-prefix-exact** by my own run (§5) |

No overstated fidelity claim, no missing limitation I could find (§2 trace closes over the whole on-chain source), no fake verification data. Nothing rises to a class-4 finding; **no REJECT ground**.

## 8. Class 5 — License/provenance (blocking): **PASS**

- **Header A1 block** (:1-12): the twelve template keys (work-order §7), consecutive, exact order, no extra keys, none omitted, `%` prefix throughout: `unit-id` ✓, `corpus-row: CC-0041` ✓ (catalogue row id), `source-repo` ✓, `source-commit: cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓, `source-path` ✓, `source-sha256` ✓ (recomputed), `license: MIT` ✓, `purpose: spending` ✓ (catalogue "Script purpose: Spending"), `base-commit: 2c2700d…` ✓ (campaign.lock.json), `date: 2026-09-22` ✓, `lane: pilot-cc-0041-cardalog` ✓ (cohort pattern: CU-005 `pilot-cc-0005-cardalog`, CU-017 `pilot-cc-0017-cardalog`), `reviewer: queued` ✓.
- **Reviewer field:** correct as bare `queued`. This artifact has had **no earlier review round**: `git log --follow` shows exactly one commit for the `.clog` (`be17e1b92`, pilot authoring), and the two prior CU-041 review rounds in `review-log.jsonl` (`smoke-cu041-qwen38-2026-09-22` REVISE, `smoke-cu041-r2-qwen38-2026-09-22` ACCEPT) target the **CABOL** artifact (their `target` fields name the `.cabol` and its shas `4d70be0c…`/`c213b047…`). Per the ask's rule, queued-plus-reviewer-id would be due only on an artifact already through a round; `queued` is right here.
- **License (A8):** MIT, verified against the corpus license text `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` ("MIT License / Copyright (c) 2025 Cardano Foundation") and `units.jsonl:"license": "MIT"`. No GPL/AGPL. Known lineage quirk: `vesting/onchain/aiken/aiken.toml:5` self-declares `license = "Apache-2.0"` for the Aiken sub-project (meshjs lineage) — already carried campaign-wide as a license-hygiene note (smoke round-1 F-4, "carried: aiken.toml lineage note"); the header records the corpus row's license of record, which is the contract. Advisory A-4.
- **SOURCE.md** carries the full §2 provenance set (row id, repo, pin, path, source sha256, license, base commit, date) and matches the ledgers; category/wave "Time-locked payment / W0-candidate" matches `units.jsonl`. **No class-5 finding.**

## 9. Advisory notes (controller-side; not artifact defects, no revise round implied)

- **A-1 (cosmetic):** the clause heads close `script_context(` packed on the datum line (`…_Beneficiary))))`, artifact :76, :89) where the fixture puts the closing `)` on its own line (fixture:15-16); sibling CU-017 follows the fixture, CU-005 packs. No rule pins whitespace; note only for cohort layout convergence at the wave gate.
- **A-2 (cosmetic):** the explanatory header (:14-58, ~45 lines) is far longer than CLG-01's FC05 model (3-4 lines). Every claim in it audited accurate, and the `%`-comment channel is the only documentation surface, so this is compliant; flagging the cohort-wide pattern in case the controller wants a length norm.
- **A-3 (wording):** LIMITATIONS cardalog item 4's "form is CLG-07-attested" is true of the relation-plus-grounded-comparison form; the strict `>` letter itself is family-consistent but not literally attested in the fixture/FC files (which show `>=`/`<=`). Consider "form is CLG-07-shaped; `>` is the strict variant of the attested comparison family" at the next controller touch. No semantic risk: the strictness itself is proven (§3).
- **A-4 (ledger hygiene):** `coverage.jsonl` records `"lane": "pilot-cu-041-cardalog"` while the artifact header and the sibling cohort use `pilot-cc-0041-cardalog` — reconcile the lane-id spelling in the ledger (controller-owned; I did not touch it). Also carried from smoke F-4: the `aiken.toml` Apache-2.0 self-declaration vs repo MIT lineage note applies to every CC-0041 artifact.
- **A-5 (schema-module future):** when `*_datum_v1` modules become resolvable products (Phase 8 Definition-of-done), the fixture's two-field `vesting_datum_v1` and CU-041's three-field module of the same name must be disambiguated (per-unit packaging or renaming). The collision is disclosed in header :50-54 and LIMITATIONS item 5; resolution is a product-side task, not an artifact fix.
- **A-6 (cross-lane observation, outside this artifact's scope):** my §3 verification establishes vodka's `valid_after` as **strict** at the pin. The previously accepted CABOL CU-041 artifact used inclusive "AT OR AFTER" (per its own review record; smoke F-5 carried "vodka >= mapping … re-verify at wave gate"). The cardalog strict reading is the upstream-verified one; the controller may want the carried CABOL re-verification to use this evidence. I make no verdict claim about the CABOL artifact here.

## 10. Checks run (all executed by me this session, in order)

1. `shasum -a 256 <artifact .clog>` → `337425dd74ac04cbe99ee4b181b8e7c1416934fe62a3646890242845540ab799` (= ask's expected value); `shasum -a 256 <corpus vesting.ak>` → `88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef` (= expected).
2. Full reads: artifact (93 lines), `vesting.ak` (139 lines), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, `REVIEW-RUBRIC.md`, `sections/cardalog.md`, locked fixture (20 lines), `HARNESS.md`, `WORK-ORDER-TEMPLATE.md`, plan §8 checklist (A1-A12 extract), FC00/FC01/FC03/FC05/FC06/FC07 `.clog` files, Phase 8 HTML (text-extracted; CardaLog sections read in full).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…22ff5`; equal to `manifest.json` (path/sha block for `.clog`) and to `campaign.lock.json:/locked_fixture_digests/family_vesting_claim.clog`.
4. Corpus evidence reads: `vesting/onchain/aiken/aiken.toml` (pin :19-21, license :5), `aiken.lock` (vodka 0.1.23 package), `vesting/offchain/meshjs/vesting.ts` (:19, :130, :217-219), `auction/onchain/aiken/validators/auction.ak` (:200-235), `htlc/onchain/aiken/validators/htlc.ak` (:25-40), `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` (MIT), catalogue `manifest/contracts.jsonl` + `manifest/contract-source-map.jsonl` CC-0041 rows; `find` sweep proving vodka is not vendored; `ls` proving `vesting.ak` is the sole validator file; `wc -l` = 139.
5. **Parse gate reproduction (the ask's exact command):** `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.clog; echo "EXIT=$?"` → exit **1**, diagnostic `cardalog check: CLOG-LC2-E-PARSE: …clog:60:59-60:59: invalid character '['` (full text in §5).
6. Mechanical surface sweep of the artifact: greps for `;`, `->`, `!`, `not(`, `\+`, `/*`, `#`, `once(/findall/forall/bagof/setof/assert/retract/=../call(`; non-`%` comment-line check; `LC_ALL=C` non-ASCII scan (hits only inside `%` comments); `wc -l` = 93; `file` = UTF-8 text.
7. Ledger reads (read-only): `units.jsonl` + `catalogue-map.jsonl` CU-041 rows (sha/license/category/wave/unit_id), `coverage.jsonl` CU-041-cardalog row (sha, exit 1, state `parse-rejected-route-prelock`, review "queued (pilot round 1)"), `review-log.jsonl` (all 5 entries; the two CU-041 entries target the `.cabol`), `campaign.lock.json` (base commit, fixture digest), `waves/W0-pilot-selection.md` (CU-041 = SMOKE pilot unit); `git log --oneline --follow` on the `.clog` (single commit `be17e1b92`); sibling artifacts CU-005/CU-017 `.clog` read for the header's cross-reference claims; `grep -rln vesting_datum_v1 src/ test/ examples/family/` → only the locked fixture.
8. Upstream fetches (read-only WebFetch, `raw.githubusercontent.com/sidan-lab/vodka/0.1.23/…`): `lib/cocktail/vodka_validity_range.ak` (valid_after/valid_before case logic) and `lib/cocktail/vodka_extra_signatories.ak` (`key_signed` = `list.has`).

## 11. Not checked / out of scope

- **No build** was run (`dune build`/`make` forbidden by the ask; the named route binary already existed and ran — no stale-executable condition arose).
- **No corpus code executed** (read + hash only); no Aiken toolchain run against the source; vodka semantics established from upstream text + repo-internal citations, not by execution.
- `cardalog plan`/`compile` were not exercised (not part of the ask's gate; head-schema checking is pending-route by definition since the schema modules are not products at base).
- The lane's private process claims ("Provenance verified by lane: yes", "no compiler route was run") cannot be replayed; I audited their recorded outputs, not the lane's actions. The translator's self-report was never requested or reconstructed (bias control).
- The unit's other four artifacts (`.cabol`, `.abas`, `.karda`, `.pascard`) and all other units/dossiers are outside this review; I read CU-005/CU-017 `.clog` files only as evidence for this artifact's cross-reference claims, and formed no verdicts on them.
- `coverage.jsonl`/`review-log.jsonl`/`STATUS.md` updates after this verdict are controller actions (A11/A12); I wrote nothing to any ledger.
- The WebFetch results depend on GitHub serving tag `0.1.23` faithfully; should that channel be distrusted, the repo-internal evidence (§3 item 3) independently supports the same strict semantics.

## 12. Verdict

**ACCEPT** as `accepted-pending-route` (a6_confirmed **true**; rubric §5 limbs (a)+(b) both hold). Six classes: fidelity **PASS**, surface legality **PASS**, idiomaticity **PASS** (advisories A-1/A-2), honesty **PASS** (advisory A-3 wording), license/provenance **PASS** (advisories A-4), parse evidence **PASS** (reproduced). No correction is required; the artifact stands as-is. Controller follow-ups: A-4 lane-id reconciliation, A-5 schema-module disambiguation at productization, A-6 use this review's vodka evidence for the carried CABOL wave-gate re-verification.
