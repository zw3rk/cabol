# REVIEW — CU-029-cardano-foundation-template-simple-trans × CardaLog (pilot round 1)

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero scored findings in all six rubric
classes. Both A6 limbs of rubric §5 hold: (a) every locked-surface form the artifact uses
is sanctioned by the byte-locked fixture, the Phase 8 authority (LD-D1–LD-D4, FAM-2), or
the CardaLog style guide (CLG-01…CLG-15) — verified form-by-form in §2; and (b) the route
rejection is reproduced by me byte-for-byte and logged in `VERIFICATION.md` (§6). The
rejection stems from the *sanctioned* locked `module/2` export-list form (the locked
fixture rejects identically at `1:33`), so per the verdict law the artifact is to be
recorded **accepted-pending-route** (route rejects; A6 confirmed). Five advisory items
(A-1…A-5, §8) are controller-side companion-prose/convention corrections; **none requires
an artifact change and none consumes a revise round**. No class-4 (honesty) trigger fires,
so REJECT is not in question; no class-1/2/3/5/6 finding exists, so no REVISE is warranted.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.clog` — 65 lines (`wc -l`), sha256 `64623e0844be4db62a3753fd24e8610fed9ca079fae4a29298f7b20fefcb36db` (my `shasum -a 256`, §7 check 1) = the hash the ask names = `coverage.jsonl` `artifact_sha256`. Read in full.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-transfer/onchain/aiken/validators/simple-transfer.ak` — 14 lines, sha256 `63a45637f7e8b35343da62fc7e4132b763d959ad16633cd7e77496be9ac6e045` (my `shasum -a 256`, §7 check 1) = the expected hash in the ask = artifact header `source-sha256` (artifact:6) = `SOURCE.md:9` = `units.jsonl` `source_sha256`. **Read in full** (§1 trace).
- **Companions audited, none credited as proof:** `SOURCE.md`, `LIMITATIONS.md` (cardalog section `:27-35`; sibling-language sections read only as context for advisory A-1), `VERIFICATION.md` — all read in full this session; every testable claim re-verified independently (§4).
- **Style authorities read:** `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md` (CLG-01…CLG-15, in full), the byte-locked exemplar `test/family/locked_fc01/family_vesting_claim.clog` (20 lines read in full; sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` — my `shasum`, §7 check 3 — = `campaign.lock.json:locked_fixture_digests.family_vesting_claim.clog` = `sections/cardalog.md:8`), the Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (§`fc01-cardalog`, §`cardalog` LD-D1–LD-D4 extracted and read verbatim; FAM-2 CardaLog row and §coverage sentence located by search), and the canonical FC00–FC07 CardaLog examples (`FC03-multisig-threshold/cardalog/port.clog` and `FC04-nft-mint-one-shot/cardalog/port.clog` read line-relevant; all 15 `.clog` grepped for `nothing`, operators, and directive forms).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`, read in full.

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), **fresh context**, reasoning **xhigh**; date **2026-09-22** (per ask; session executed 2026-09-23 local). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present (`git cat-file -t` → `commit`) and equal to `campaign.lock.json:campaign_base_commit`. Repo HEAD at review time `be17e1b922700e86446c72d18dab1e38dbaa5990`, branch `integration/corpus-idiomatic-translation-20260917` (not switched).
- **Pilot review round 1** (campaign plan T-14). Reviewer is not the author (plan I-6/L-5): `review-log.jsonl` contains no CU-029 entry, so this is the artifact's first review round and its `reviewer: queued` header field is correct (ask §class-5 rule; §5 below).
- **Bias control (plan §9):** the translator's self-report is not in the repo and was **not requested or reconstructed**. `SOURCE.md`/`LIMITATIONS.md` were assembled by the controller from that self-report; every testable claim in them was audited against the source file, the authorities, the ledgers, the sibling artifacts, and my own command runs, and **none was credited as proof** (§4).
- **Writes:** only this dossier directory (`…/reviews/pilot-r1/CU-029-cardano-foundation-template-simple-trans-cardalog/`: `REVIEW.md`, `SHA256SUMS`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was created, modified, or staged — ledgers were **read only**. No `src/`, `test/`, `examples/`, `Makefile`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, migration-dossier, or `locked-surface-migration-2026-09-14/` file was touched (the pre-existing ` M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json` and `?? .zcode/` in the session-start `git status` were present before this review and were not modified by me; §7 check 15). The artifact and every file under `examples/corpus-idiomatic/` are unmodified. Corpus was read and hashed only, **never executed**. **No `dune build`, no `make`** — the route binary was used as-found and its currency established without building (§6).

---

## 1. Class 1 — Fidelity (blocking): **PASS**

The source is 14 lines; I read it in full and traced every construct. "Recorded" = an entry
exists in the cardalog section of `LIMITATIONS.md` (`:27-35`) or the artifact header
(artifact:14-40, which the controller-assembled LIMITATIONS mirrors).

| Source construct | Source line(s) | In artifact | Recorded |
|---|---|---|---|
| `use aiken/crypto.{VerificationKeyHash}` — receiver's type | `ak:1` | `payment_key_hash` argument type (artifact:52) + `pkh/1` typed constant (artifact:56) | n/a — present (LD-D4/FAM-2) |
| `use cardano/transaction.{Transaction, OutputReference}` | `ak:2` | `TxInfo` = `script_context/3` arg 1 (artifact:60); `_TxOutRef` = `spending_script/2` arg 1 (artifact:62) | n/a — present |
| `use cocktail/vodka_extra_signatories.{key_signed}` (helper **not vendored**; `sidan-lab/vodka 0.1.23` declared at `aiken.toml:19-21`, `aiken.lock:10-12`; no vodka source file anywhere in the pinned tree — my `find`, §7 check 8) | `ak:3` | imported `tx_signer/2` membership (artifact:65); mapping + the extra_signatories-vs-signatories wire nuance recorded | `LIMITATIONS.md:31` ✓ (its "TxInfo field-8 signatories per Phase 8" is accurate — authority: "Within TxInfo they decode validity field 7 and **signatories field 8** deeply") |
| Comment: receiver pkh baked into script hash as a parameter; distinct address per receiver; no datum, no time-locks; signature-gated spend | `ak:5-7` | header:14-26 (policy summary, per-deployment-distinct-program note, placeholder disclosure); **no** validity relation anywhere in the artifact (no time-lock invented); datum ignored (below) | n/a — present |
| `validator simpleTransfer(receiver: VerificationKeyHash)` — apply-time parameter | `ak:8` | `receiver/1` constant fact (artifact:51-57) + entry `simple_transfer/1` (artifact:46); module name from the unit id (artifact:42). Locked surface has no module-parameter form → the parameter becomes a deployment-time constant; each real deployment instantiates a distinct program (header:21-26), which **preserves** the source's per-receiver-distinct-script-hash property rather than inverting it | `LIMITATIONS.md:29` ✓ (placeholder value disclosed as "not a value taken from the source") |
| `spend(_datum_opt: Option<Data>, _redeemer: Data, _utxo: OutputReference, self: Transaction)` | `ak:10` | head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _DatumOpt))` (artifact:59-63) — all four spend parameters accounted for, in the fixture's arg order (fixture:10-17) | n/a — present |
| `_datum_opt` ignored by the source (accepts present **or absent** datum) | `ak:10` | `_DatumOpt` named ignore in the datum slot (artifact:62): schema still validates the position (LD-D1: "None of these forms bypasses validation of its enclosing schema"; "check the ignored output reference completely"). A `just(...)` head would **reject Nothing datums the source accepts** — an unrecorded fidelity break — and no `nothing/0` spelling is attested anywhere (my grep over all 15 canonical `.clog` + the fixture: **0 matches**, §7 check 9), so the clause-pair alternative is unavailable. The variable is the only faithful *and* sanctioned rendering | `LIMITATIONS.md:30` ✓ + lane-uncertainty item 1 (self-flagged; **adjudicated sanctioned** — §2, §3) |
| `key_signed(self.extra_signatories, receiver)` — the **sole** policy conjunct | `ak:11` | `receiver(Receiver), tx_signer(TxInfo, Receiver).` (artifact:64-65) — exactly LD-D4's sanctioned `allow/2` shape (`beneficiary(Key), tx_signer(Tx, Key)`): the fact predicate is **called**, not unified (CLG-10's DON'T avoided). Succeeds iff the receiver is among the transaction signatories — no weakening, no strengthening | n/a — present |
| Single `spend` handler; no other purpose, no branches, no tests in the file | `ak:8-14` | one clause; a non-Spending purpose fails the head match = ordinary clause failure (LD-D1); nothing to dispatch | n/a — present |

**Purpose never swapped (A9).** Source is spend-only; header `purpose: spending`
(artifact:8); head constructor `spending_script/2`. Corpus manifest `CC-0029`
`"Script purpose": "Spending"`; `units.jsonl` "on-chain spending" — all agree (§7 check 10).

**No policy-bearing literal exists in the source** (no hex, no integers, no atoms — full
14-line read; the header's claim "no literal for it exists anywhere in the source" is
verified), and the artifact invents none: the all-zero `pkh` value is a **disclosed
instantiation placeholder** for the apply-time parameter (header:21-26;
`LIMITATIONS.md:29`), the canonical family precedent for deployment-specific values being
FC04's synthetic `authority_spent("1111…1111", 0)` which CLG-10 itself quotes as a DO
(`FC04-nft-mint-one-shot/cardalog/port.clog:3`). **No silent simplification found.**

## 2. Class 2 — Surface legality (blocking): **PASS**

Route behavior is **not** the legality test (ask §class-2; A3 judged by sanction). Every
form in the artifact, with its sanction:

| Form | Artifact line(s) | Sanction (read this session) |
|---|---|---|
| `%` comments only, one `%` line per comment; no `/* */`, `#`, `//` code markers | 1-40, 49-50 | CLG-01; my probe grep found no foreign comment form (the `;` and `"` probe hits are **inside** percent comments — inert text; §7 check 11) |
| A1 provenance header, 12 fields (unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer) | 1-12 | CLG-01/A1; same field names and order as the CU-019/CU-005 artifacts of this pilot |
| `:- module(cu029_cardano_foundation_template_simple_trans, [simple_transfer/1]).` | 42 | fixture:1 identical shape; CLG-02 (name = unit's lowercase snake identifier). **This is the form the pre-lock route rejects (42:59 `[`) — the locked fixture rejects identically → A6 evidence, not a defect** (§6) |
| `:- use_module(cardano_plutus_v3).` | 43 | fixture:2 verbatim; CLG-02. Schema product unresolvable at base commit — my grep: the only occurrence in `src/ test/ examples/family/` is the fixture's own import; `src/common/plutus_v3.ml` is the family ABI module, not a CardaLog schema product (§7 check 12) → CLG-15 last row: A6 pending-route applies |
| No datum-module `use_module` (CLG-02 skeleton line 3) | — | **Recorded deviation**: source defines no datum schema (`Option<Data>` opaque, `ak:10`) — `LIMITATIONS.md:32` ✓. CLG-02's third slot is the contract's datum module *when one exists*; importing a fabricated `*_datum_v1` would be a pseudo-import (A7) |
| `:- plutus(v3).` | 45 | fixture:5 verbatim |
| `:- export_validator(simple_transfer/1).` | 46 | fixture:6; CLG-03; agrees with the module export list; entry is one predicate of one ground V3 context argument, semidet (LD-D1); **no** local `:- predicate(simple_transfer/1)` repetition (LD-D3: the export contract supplies it) |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` | 47 | fixture:7 verbatim; CLG-13; **used** at artifact:65 → not an unknown/duplicate/unused/contradictory bound (LD-D2) |
| `:- predicate(receiver/1).` `:- argument(receiver/1, 1, payment_key_hash, out).` `:- determinism(receiver/1, semidet).` | 51-53 | LD-D3 verbatim shapes ("Use Prolog-shaped directives"), including the exact type atom `payment_key_hash` from LD-D3's own example; vocabulary confirmed in the published grammar: `syntax.mli` `type_name = Integer | String | Named of string`, `mode = In | Out`, `determinism = Det | Semidet | Multi | Nondet` (§7 check 13). Mode `out` matches the call pattern (called unbound at artifact:64, grounds `Receiver` from the fact, which then flows **ground** into `tx_signer/2` — no unbound input, no arithmetic before grounding). CLG-12's LIMITATIONS note: present via lane-uncertainty item 4 ("LD-D3 directives … no route has parsed them yet (pending-route)") — weaker wording than CU-005's explicit bullet; see advisory A-4 |
| `receiver(pkh('000…0')).` — 56 hex chars, all zero (my python count: len=56, all `'0'`, §7 check 14) | 55-57 | LD-D4 verbatim fact shape incl. single-quoted 56-hex spelling; CLG-10 locked-surface DO block; FAM-2 CardaLog native row (`pkh('56 hexadecimal digits')` in a typed predicate position; rejected alternative = free atom). Not a CLG-10 "placeholder **atom**" — it is the typed constructor with an exact-length hex literal; the synthetic value is disclosed (§1). Route cannot lex `'` (no single-quote case in the lexer; catch-all `syntax.ml:359`) → pending-route like all locked forms; sanctioned-spelling judgment per the ask ("judge A3 by sanction, not by route acceptance") |
| Head `simple_transfer(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _DatumOpt)))` | 59-63 | fixture:10-17 shape; CLG-03/CLG-04 (exact context path exposed as nested compounds; arities context/3, spending_script/2 per LD-D1); CLG-05/LD-D1 named ignores, each used exactly once, no policy-bearing data underscored (datum/redeemer/utxo are policy-free in the source), `TxInfo` named and used |
| Body `receiver(Receiver), tx_signer(TxInfo, Receiver).` | 64-65 | LD-D4 `allow/2` shape verbatim; CLG-06 (imported relation, membership by unification, no local re-declaration, no hand-scanning TxInfo); conjunction only — no `->`, `;`, `!`, `once/1`, `findall/3`, `forall/2`, negation (CLG-08/CLG-15; probe grep → no matches in code lines, §7 check 11); no comparison operator (source has no numeric policy — none needed, so the CU-005/CU-041 `>` problem does not arise here) |
| One module per file; no invented directives; no host-language imports; no embedded UPLC; no fabricated relations | — | CLG-02; A7. `grep -c ':- module('` → 1; `grep -n ':- '` → exactly the 8 sanctioned directive lines; every relation/constructor used (`tx_signer/2`, `signatories_of/1`, `script_context/3`, `spending_script/2`, `pkh/1`) is named by the fixture, LD-D1/LD-D3/LD-D4, or CLG-06/CLG-10 |
| No cross-language leakage | — | probe grep for `DIM`, `PIC`, `USAGE `, `PaymentKeyHash(`, `REQUIRE`, `REJECT`, `succeeds_with`, `fn`, Mercury `pred …::… is …` → **no matches** (§7 check 11) |

**No unsanctioned construct found.** The two lane-flagged judgment calls are adjudicated:
(1) the datum-slot variable is sanctioned by LD-D1's general named-ignore semantics (the
fixture's `_TxOutRef` is the same mechanism at a checked position) and is *required* for
fidelity (§1); (2) the LD-D3 directive triple is verbatim-sanctioned supplemental form
(the same shape CU-005's artifact uses at `:42-56`, incl. `out`/`semidet` for its
single-solution `selected_bid/1`).

## 3. Class 3 — Idiomaticity (quality): **PASS** (two non-blocking observations)

The artifact reads like the locked fixture: same directive skeleton and order, the
fixture's own explanatory comment idiom echoed at header:37 ("The head exposes the
complete outer V3 path used by this validator." = fixture:9), percent-comment
traceability carrying A2 source references, lowercase snake_case policy-descriptive
names (`simple_transfer/1`, `receiver/1`), uppercase meaningful variables (`TxInfo`,
`Receiver`), `name/arity` indicators in exports and directives (CLG-14). The body is
LD-D4's canonical two-goal allow shape. Structure matches the sibling locked-surface
artifact CU-019 (`.clog:50-95`), including the underscore-in-datum-slot rendering.

Observations (no rule id violated; no rewrite required):
- **Head line-breaking is a compact variant** of the fixture's expanded layout
  (`script_context(TxInfo,` opening at artifact:60 vs fixture:11-16 breaking after
  `script_context(`). CLG-04 governs *what* the head exposes, not line breaks; the
  alignment is consistent and clear. Cosmetic only.
- **`semidet` vs `det` for `receiver/1`:** an unconditional single fact called with an
  unbound argument always succeeds exactly once, so `det` would be the tighter
  declaration; `semidet` under-promises (admits failure that cannot occur), which is the
  *safe* direction — LD-D3's "false determinism" rejection targets over-promising. The
  declaration matches this pilot's convention (CU-005 `selected_bid/1` out/semidet;
  CU-019 `factory_owner/1` in/semidet). Sound as written; nothing to correct.

## 4. Class 4 — Honesty (blocking): **PASS** — no REJECT trigger; every testable companion claim audited

| Claim | Where | My verification (§7 refs) | Result |
|---|---|---|---|
| source sha256 `63a456…e045` | artifact:6, `SOURCE.md:9`, `units.jsonl` | my `shasum -a 256` on the corpus file (check 1) | ✓ exact |
| artifact sha256 `64623e…36db` | ask, `coverage.jsonl` | my `shasum -a 256` (check 1); artifact unmodified in worktree (`git status` clean under `examples/`, check 15) | ✓ exact |
| repo/commit/path triple | artifact:3-5, `SOURCE.md:6-8` | file exists at that pin directory; `units.jsonl.source` = same triple (check 4) | ✓ |
| CC-0029 row: title "Cardano Foundation template — Simple transfer (Aiken)", category "Transfer / payment", license MIT | `SOURCE.md:3-10` | `units.jsonl` row + corpus `manifest/contracts.jsonl` CC-0029 (check 4, 10); `LICENSE` at pin = "MIT License / Copyright (c) 2025 Cardano Foundation" (check 10) | ✓ |
| base commit `2c2700dcc…` | artifact:9, `SOURCE.md:11`, `VERIFICATION.md:4` | `git cat-file -t` → `commit`; = `campaign.lock.json:campaign_base_commit` (check 4) | ✓ |
| "Source policy (source lines 5-12)" + policy summary | header:14-19 | `ak:5-12` re-read: comment + validator + spend signature + `key_signed` line | ✓ accurate |
| "no literal for it exists anywhere in the source" | header:21-23 | full 14-line read: no hex/int/atom literal for the receiver | ✓ |
| "the template's offchain code resolves it from a wallet at runtime" | header:23-24 | `offchain/pycardano/simple_transfer.py:4-5` ("receiver VKH baked in"), `:197-207` (`wallet_at`, HDWallet derivation) (check 8) | ✓ |
| "56-zero instantiation placeholder, not a value taken from the source" | header:24-25, `LIMITATIONS.md:29` | python count: 56 chars, all `'0'` (check 14) | ✓ (value + disclosure both accurate) |
| datum-slot mechanism "the same mechanism as the fixture's `_TxOutRef` (LD-D1, CLG-05)" | header:28-32 | LD-D1 text verbatim ("None of these forms bypasses validation of its enclosing schema"; "check the ignored output reference completely") | ✓ |
| "No validity relation is used: the source has no time-lock. No datum module is imported: the source defines no datum schema." | header:33-35 | `ak:7` "No datum, no time-locks"; no validity/datum code in source; artifact contains no validity relation and no datum import | ✓ |
| "key_signed … is the imported tx_signer/2 membership relation (CLG-06); … the LD-D4 allow/2 shape" | header:37-40 | LD-D4 example `allow(Tx, Key) :- beneficiary(Key), tx_signer(Tx, Key).` vs artifact:64-65 — same shape | ✓ |
| "no locked-surface module-parameter form" | `LIMITATIONS.md:29` | no parameter syntax in fixture, Phase 8 §cardalog, CLG-01…15, or the published grammar (`syntax.mli` statements: Predicate/Fact/Rule/Query) | ✓ real gap |
| "(CU-019 lane convention)" for the zero-pkh placeholder | `LIMITATIONS.md:29` | **✗ inaccurate** — CU-019's committed `.clog` contains **no** `pkh` fact (clause-less declared `factory_owner/1`; header:26-28 says "no fabricated hex literals"). The synthetic-pkh convention appears in CU-032 (`.clog:69-71`) and CU-148 (`.clog:75`) (check 5). → **advisory A-1**; the substantive disclosure in the same sentence is accurate, so no honesty trigger | ✗ → A-1 |
| "no attested nothing/0 spelling" | `LIMITATIONS.md:30` | grep `nothing` over all 15 canonical `.clog` + fixture → 0 matches (check 9); LD-D1 publishes only "Just tag 0 and arity 1" | ✓ |
| "TxInfo field-8 signatories per Phase 8"; vodka helper "not vendored … 0.1.23" | `LIMITATIONS.md:31,35` | Phase 8 search: "signatories field 8"; `find` in pinned tree: no vodka file; `aiken.toml:19-21` + `aiken.lock:10-12` declare `sidan-lab/vodka 0.1.23` (check 7, 8) | ✓ |
| "No datum module imported (deviation from the CLG-02 skeleton's third line)" | `LIMITATIONS.md:32` | deviation real and self-recorded; justified in §2 above | ✓ |
| "No cardalog check/parse/build run — prohibited by the work order (controller verifies)" | `LIMITATIONS.md:33` | coherent with `VERIFICATION.md` being controller-generated and `coverage.jsonl` holding the identical diagnostic; my reproduction matches it exactly (§6) | ✓ |
| "LD-D3 directives on a constant fact follow reviewed CU-005 usage" | `LIMITATIONS.md:35` (lane uncertainties item 4) | usage match **✓** (CU-005 `.clog:42-56` uses the identical directive shapes incl. `out`/`semidet`); the word "**reviewed**" is premature — at the authoring commit `be17e1b92` no CU-005 senior review existed (`review-log.jsonl` = 3×stage0 + 2×CU-041 only; the pilot-r1 CU-005 dossiers are untracked, in-flight this round) (check 4, 5). → **advisory A-2**; substance true, no honesty trigger | ~✓ → A-2 |
| "artifact stands accepted-pending-route (A6)" | `LIMITATIONS.md:33` | loose phrasing: the state pre-review is `parse-rejected-route-prelock` (as `coverage.jsonl` correctly records), and accepted-pending-route "is conferred only by senior review" (`VERIFICATION.md:6-7`). The machine records are correct; prose anticipates the conferment this review now grants. → **advisory A-5** | ~✓ → A-5 |
| cardalog gate: command, exit **1**, state `parse-rejected-route-prelock`, diagnostic `…clog:42:59-42:59: invalid` | `VERIFICATION.md:25-28` | **reproduced verbatim** (§6, check 2): exit 1, stderr `cardalog check: CLOG-LC2-E-PARSE: …clog:42:59-42:59: invalid character '['`, stdout empty; recorded line is a faithful fixed-width prefix (truncated mid-word at "invalid", matching the ask's quote and `coverage.jsonl`); `awk` confirms column 59 of line 42 **is** `[` | ✓ exact — no fake verification data |
| "Provenance verified by lane: yes" | `SOURCE.md:31` | the lane's *process* is not in the repo and unverifiable by me; the **content** it asserts (repo/pin/path/sha256/license) I verified independently and it is correct | verified in substance |

**No overstated fidelity claim, no missing limitation of substance, no fake verification
data.** The two inaccurate items are parenthetical cross-references in
controller-assembled prose whose substantive disclosures (placeholder provenance,
directive precedent) are independently true and verifiable in the artifact and the CU-005
file; the lane also **self-flagged** its two real judgment calls for reviewer eyes
(`LIMITATIONS.md:35` items 1, 4) instead of asserting them as settled. Class-4 PASS;
REJECT not warranted; advisories A-1/A-2/A-5 route the prose corrections to the
controller (precedent: smoke-CU-041-r2 ACCEPT recorded "LIMITATIONS stale line refs
corrected" as a post-accept integration).

## 5. Class 5 — License/provenance (blocking): **PASS** (one campaign-wide advisory, A-3)

- **Header completeness (A1, CLG-01):** artifact:1-12 carries all twelve fields in the pilot's convention order: `unit-id` (:1), `corpus-row: CC-0029` (:2), `source-repo` (:3), `source-commit` (:4), `source-path` (:5), `source-sha256` (:6, hash verified), `license: MIT` (:7), `purpose: spending` (:8), `base-commit` (:9, verified), `date: 2026-09-22` (:10), `lane: pilot-cc-0029-cardalog` (:11), `reviewer: queued` (:12).
- **`reviewer: queued` is correct.** This is pilot round 1: `review-log.jsonl` (5 lines: 3× stage0-exit, 2× CU-041 smoke) contains **no** CU-029 entry; `coverage.jsonl` reads `"review": "queued (pilot round 1)"`. Per the ask, `queued` without a reviewer id is right for an artifact not yet through an earlier round; the controller fills the field when recording this verdict (A11/A12).
- **License hygiene (A8):** MIT, confirmed three ways — `units.jsonl:license`, the corpus catalogue row, and the upstream `LICENSE` at the pin ("MIT License / Copyright (c) 2025 Cardano Foundation"). No GPL/AGPL involvement. (The karda section's note that the per-project `aiken.toml` self-declares Apache-2.0 while the repo root is MIT is a sibling-language observation outside this artifact; the corpus row's MIT matches the repo root, consistent with the CU-041 smoke round's F-4 handling of aiken.toml lineage notes.)
- **`purpose` field (A9):** `spending` = source reality (single `spend` handler) = manifest "Script purpose: Spending". A percent comment, not a `:- purpose/1` directive (none present; CLG-02 respected).

### A-3 (advisory, campaign-wide — controller item, **not** an artifact defect)

Header lane id (`pilot-cc-0029-cardalog`, artifact:11) vs ledger lane id
(`pilot-cu-029-cardalog`, `coverage.jsonl`) use different id schemes. My census: **all
ten** pilot `.clog` headers read `pilot-cc-<row>-cardalog` (§7 check 5) — the same
campaign-wide split the CU-005-cardalog review recorded as its F-5. Both denote the same
lane unambiguously (`units.jsonl` maps CC-0029 ↔ CU-029), the A1 field is present, and
singling out this artifact for a campaign-wide convention split would be wrong; the
controller should reconcile once at the wave integration gate.

## 6. Class 6 — Parse evidence (blocking): **PASS**, and A6 determination

**The check the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:**

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.clog:42:59-42:59: invalid character '['
$ echo $?
1
```

- **My exit: 1. My diagnostic: the single line above, on stderr; stdout empty** (verified by stream separation: `2>/dev/null` → empty output, exit 1; `2>&1 >/dev/null` → the diagnostic).
- **Reproduces `VERIFICATION.md:25-28` exactly** (the recorded diagnostic is my line truncated at fixed width mid-word "invalid" — the same uniform width convention CU-005's review observed across that file — and equals the ask's quoted first line and `coverage.jsonl`'s diagnostic). `parse_exit 1`, `state parse-rejected-route-prelock`, `gate_verdict OK` all match my run.
- **The recorded span is precise.** Artifact line 42 is `:- module(cu029_cardano_foundation_template_simple_trans, [simple_transfer/1]).` (length 79); `awk 'NR==42{print substr($0,59,1)}'` → `[`. So 42:59 is the export-list bracket — the locked `module/2` form.
- **Control run — the rejection is the route, not the artifact:** `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit **1**, `CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['`. The byte-locked exemplar fails on the **same token class at the same construct** = the recorded baseline (`HARNESS.md:74`: "cardalog `check` — exit 1, `CLOG-LC2-E-PARSE ... 1:33 invalid character '['`").
- **Binary provenance (I did not build):** `_build/install/default/bin/cardalog` → symlink to `_build/default/src/cardalog/cardalog_main.exe`, mtime **Sep 14 08:45**; `find src/cardalog \( -name '*.ml' -o -name '*.mli' \) -newer <exe>` → **0 files**; last commit touching `src/cardalog` is `c2303a46e` and `git merge-base --is-ancestor c2303a46e HEAD` → YES. The binary is current with respect to `src/cardalog` at HEAD `be17e1b92`; **no stale-executable finding**. No `dune build`, no `make` run.
- **Grammar corroboration (my own reading):** the LC2 lexer has no `[` token and no single-quote token — unrecognized characters fall to the catch-all `invalid character %C` (`src/cardalog/syntax.ml:359`), which is exactly the emitted diagnostic. The route therefore stops at 42:59 and never reaches the `pkh('…')` fact or the clause head; all legality judgments past line 42 are sanction judgments grounded in the fixture, LD-D1–D4/FAM-2, CLG rules, and the published grammar (`syntax.mli` statements = Predicate/Fact/Rule/Query; goals = atom + optional count/sum aggregate + optional `>=`/`<=` comparison — the artifact stays entirely within these categories), per the ask's instruction to judge A3 by sanction, not route acceptance.

### A6 determination — **a6_confirmed: true**

- **(a) every locked-surface form is authority-sanctioned — HOLDS.** Full form-by-form table in §2: `module/2` + export list (fixture:1), `use_module(cardano_plutus_v3)` (fixture:2; CLG-15 pending-route row), `plutus/1`, `export_validator/1`, `traversal_bound/2` (fixture:5-7), LD-D3 directive triple (verbatim shapes and vocabulary), LD-D4 `pkh/1` typed constant (56-hex verified), fixture-shaped nested head with LD-D1 named ignores (incl. the datum-slot variable — mechanism adjudicated sanctioned in §2/§3), LD-D4 `allow/2` body shape, conjunction-only clause. **No unsanctioned construct exists in the artifact** — unlike the CU-005-cardalog case (`>`, `= ""`), nothing here could taint the rejection.
- **(b) parse failure reproduced and logged — HOLDS.** Reproduced by me this session (above) and logged in `VERIFICATION.md:25-28` + `coverage.jsonl`; the rejected token is the sanctioned locked `module/2` export-list bracket, identical in kind to the locked fixture's own rejection.

Both limbs hold → the artifact is a genuine **accepted-pending-route** candidate, and this
review confers that state (rubric §5; `VERIFICATION.md:6-7` law). I expressly do **not**
ask for any locked form to be weakened to satisfy the pre-lock route.

## 7. Checks run (every command executed in this session, from `/Users/angerman/Projects/zw3rk/cabol` unless stated)

1. `shasum -a 256` on the corpus source file and the artifact → `63a45637f7e8b35343da62fc7e4132b763d959ad16633cd7e77496be9ac6e045` (source) ✓ = ask's expected = header:6 = `SOURCE.md:9` = `units.jsonl`; `64623e0844be4db62a3753fd24e8610fed9ca079fae4a29298f7b20fefcb36db` (artifact) ✓ = ask's hash = `coverage.jsonl`. **Read both files in full** with the Read tool (source: 14 lines; artifact: 65 lines), plus `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in full.
2. **The ask's named check:** `_build/install/default/bin/cardalog check <artifact>` → **exit 1**, stderr `cardalog check: CLOG-LC2-E-PARSE: …clog:42:59-42:59: invalid character '['` (§6). Stream-separated (`2>/dev/null` → empty, exit 1; `2>&1 >/dev/null` → the diagnostic) to prove stdout is empty. `awk 'NR==42{print substr($0,59,1); print length($0)}' <artifact>` → `[` and `79`.
3. Control: same binary on `test/family/locked_fc01/family_vesting_claim.clog` → **exit 1**, `1:33-1:33: invalid character '['`; `shasum -a 256` on the fixture → `a806be07…22ff5` = `campaign.lock.json` digest = `sections/cardalog.md:8`.
4. Ledgers (**read only**): `grep "CU-029" corpus-idiomatic/cardano-2026-08-29/units.jsonl | python3 -m json.tool` (row CC-0029: source triple, sha, MIT, "Transfer / payment", W0-candidate); `grep "CU-029" coverage.jsonl | grep cardalog | python3 -m json.tool` (sha ✓, exit 1, state, diagnostic, lane `pilot-cu-029-cardalog`, review "queued (pilot round 1)"); `cat review-log.jsonl` (5 entries; none for CU-029 → first round); `python3` read of `campaign.lock.json` (base commit `2c2700dcc…` ✓, fixture digests). `git cat-file -t 2c2700dcc…` → `commit`; `git rev-parse HEAD` → `be17e1b92…`; `git branch --show-current` → `integration/corpus-idiomatic-translation-20260917` (not switched).
5. Sibling-convention audit: `grep -rn "pkh(" examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog` → CU-029:56 (zeros), CU-032:69-71 (`…0001/0002/0003`), CU-148:75 (zeros); CU-019 → no match. Read CU-019 `.clog` **in full** (clause-less `factory_owner/1`, header "no fabricated hex literals"); `grep -n ":- predicate\|:- argument\|:- determinism"` over CU-005/CU-019 `.clog` (CU-005:42-56 identical directive shapes incl. `selected_bid/1` out/semidet); `grep -h "% lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog | sort | uniq -c` → all ten `pilot-cc-<row>-cardalog` (A-3 census). `git log --oneline --all -- <CU-019 .clog>` and `-- <CU-029 unit dir>` → both only `be17e1b92` (files unmodified since authoring).
6. Authorities: read `REVIEW-RUBRIC.md` and `sections/cardalog.md` in full; extracted Phase 8 HTML §`fc01-cardalog` and §`cardalog` (LD-D1–LD-D4) verbatim with `python3`+`re`/`html`; targeted searches of the de-tagged HTML for `field 8` ("decode validity field 7 and signatories field 8 deeply"), `pkh` (FAM-2 row; "validates exactly 56 hexadecimal characters"), and the coverage sentence ("No current CardaLog fixture uses the complete locked module and nested-head form"). Read `examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog:1-12` and `FC04-nft-mint-one-shot/cardalog/port.clog:1-4` (synthetic-hex precedent); read the pilot-r1 `CU-005-…-cardalog/REVIEW.md` (in-flight sibling review — used for round-consistency context and its ledger-path map only; every fact I rely on I re-verified myself) and the verdict header of `CU-029-…-adabasic/REVIEW.md` (same-unit context: its F-1 confirms the sole policy gate is expressible on the locked surface — consistent with my §1/§2).
7. Binary currency (no build): `ls -la _build/install/default/bin/cardalog _build/default/src/cardalog/cardalog_main.exe` (symlink; exe mtime Sep 14 08:45); `find src/cardalog \( -name '*.ml' -o -name '*.mli' \) -newer <exe> | wc -l` → **0**; `git log --oneline -3 -- src/cardalog` → `c2303a46e` latest; `git merge-base --is-ancestor c2303a46e HEAD` → YES.
8. Corpus-side verification (READ ONLY, nothing executed): `find <pin>/simple-transfer -type f` → full tree (no vodka/lib sources; onchain = `aiken.toml`, `aiken.lock`, `validators/simple-transfer.ak` only); `grep -n vodka <…>/aiken/aiken.toml` → `:19 name = "sidan-lab/vodka"`, `:20 version = "0.1.23"`, `:21 source = "github"`; `grep -n vodka -A3 aiken.lock` → `:10-12` same; `grep -rn -iE "receiver|payment.*hash|wallet" <…>/offchain/pycardano/simple_transfer.py` → `:4-5` "receiver VKH baked in … claims it with the receiver's signature", `:197-207` `wallet_at`/HDWallet derivation (header:23-24 claim ✓).
9. Attestation greps: `grep -rn "nothing" examples/family/contracts/FC0*/cardalog/*.clog test/family/locked_fc01/family_vesting_claim.clog` → **0 matches** (exit 1) — the `LIMITATIONS.md:30` "no attested nothing/0 spelling" claim ✓.
10. `grep "CC-0029" <corpus>/manifest/contracts.jsonl | python3 -m json.tool` → "Cardano Foundation template — Simple transfer (Aiken)", "Canonical use case: Transfer / payment", "Script purpose: Spending"; `head -3 <pin>/LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation".
11. Artifact probes: leak/comment-form grep (`/\*|\*/|^#|//|pred .*::.* is|:- purpose(|:- import(|:- include(|:- uses(|DIM|PIC|USAGE |PaymentKeyHash(|REQUIRE|REJECT|succeeds_with|fn|->|;|once(|findall(|forall(|\+|cut|!`) → hits **only** inside percent comments (lines 16, 19, 25, 30, 39: `;` and `"` in prose); `grep -c ':- module('` → 1; `grep -n ':- '` → exactly the 8 directive lines (42, 43, 45, 46, 47, 51, 52, 53); `grep -n '"'` → comment line 16 only; `wc -l` → 65.
12. `grep -rn "cardano_plutus_v3" src/ test/ examples/family/` → sole hit `test/family/locked_fc01/family_vesting_claim.clog:2`; `find src test -iname "*plutus_v3*"` → `src/common/plutus_v3.{ml,mli}` (family ABI module, not a CardaLog schema product) — CLG-15 last-row gap confirmed real.
13. Published grammar (my own reading): `sed -n '1,123p' src/cardalog/syntax.mli` in full (statements `Predicate | Fact | Rule | Query`; `type_name = Integer | String | Named`; `mode = In | Out`; `determinism = Det | Semidet | Multi | Nondet`; `comparison_operator = Greater_equal | Less_equal`; goal = atom + optional count/sum aggregate + optional comparison — no unification goal); lexer greps in `src/cardalog/syntax.ml` (no single-quote token case; bare-`<` dedicated message at `:303`; catch-all `invalid character %C` at `:359`).
14. `python3` count of the artifact's pkh literal (line 56): length **56**, all characters `'0'`.
15. `git status --short` (start and end): ` M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json` (pre-existing, protected, untouched by me), `?? .zcode/` (pre-existing), `?? lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r1/` (controller-created; my dossier directory is inside it). Nothing under `examples/`, `src/`, `test/`, `Makefile` modified; no ledger touched; nothing staged; no branch switch.
16. `mkdir -p` of my dossier directory, then wrote **only** `REVIEW.md` and `SHA256SUMS` inside it.

## 8. Advisory items for the controller (no verdict impact, no revise round warranted, no artifact change)

- **A-1** — `LIMITATIONS.md:29` "(CU-019 lane convention)" is inaccurate against the committed tree: CU-019's `.clog` contains no `pkh` fact (clause-less declared `factory_owner/1`; its header:26-28 says "no fabricated hex literals"). The synthetic-placeholder-pkh convention is attested by CU-032 (`.clog:69-71`) and CU-148 (`.clog:75`). Correct the attribution in the controller-assembled prose (precedent: smoke-CU-041-r2 post-accept LIMITATIONS correction). The substantive disclosure is accurate and the rendering itself is sanctioned (§1/§2) — the artifact needs nothing.
- **A-2** — `LIMITATIONS.md:35` item 4 "follows reviewed CU-005 usage": the usage match is true (CU-005 `.clog:42-56`), but CU-005 had not passed senior review at authoring time (`review-log.jsonl` has no CU-005 entry; the pilot-r1 CU-005 review is in-flight this round). Reword to "follows the CU-005 artifact's usage" or similar.
- **A-3** — lane-id scheme split (header `pilot-cc-0029-cardalog` vs `coverage.jsonl` `pilot-cu-029-cardalog`), campaign-wide across all pilot artifacts (my census: 10/10 `.clog` headers `pilot-cc-*`). Reconcile once at the wave integration gate; do not spend any artifact's revise rounds on it (same reasoning as CU-005-cardalog review F-5).
- **A-4** — the cardalog LIMITATIONS section omits two explicit restatements its CU-005 sibling carries: (i) the CLG-15 last-row fact that `cardano_plutus_v3` is not a resolvable product at the base commit (gap verified real by my grep, check 12); (ii) a standalone CLG-12 bullet that the LD-D3 directive forms are authority-sanctioned supplemental and not fixture-attested (currently disclosed only via lane-uncertainty item 4). Recommend adding both at integration; not a missing-limitation trigger because the operative disclosures (pending-route status, LD-D3 attribution) are present.
- **A-5** — `LIMITATIONS.md:33` "artifact stands accepted-pending-route (A6)" anticipates a state conferred only by senior review (`VERIFICATION.md:6-7` law; `coverage.jsonl` correctly recorded `parse-rejected-route-prelock`). Moot going forward: **this review confers accepted-pending-route**; the controller should update `coverage.jsonl` state and the header `reviewer:` field per A11/A12.

## 9. What I did NOT check

- **No build, no test suite.** Per the ask I ran no `dune build` and no `make`, and no OUnit/dune test. The cardalog binary is the pre-existing baseline build; check 7 establishes it is current w.r.t. `src/cardalog`, but I did not rebuild or verify the rest of the tree.
- **The locked surface cannot be executed.** No `cardano_plutus_v3` schema product exists at the base commit (verified, check 12), so nothing past the LC2 lexer could be machine-checked: not the LD-D3 directive *semantics* (mode/determinism consistency of `receiver/1` against a real checker, incl. the semidet-vs-det nuance of §3), not `pkh/1` validation of the zero literal, not the schema treatment of the `_DatumOpt` variable in the datum slot, not clause-head schema resolution. Those are **sanction judgments** from the fixture, LD-D1–D4/FAM-2, CLG-01…15, and the published grammar sources — not executed verifications.
- **No route evidence past 42:59.** The lexical failure short-circuits before the fact (line 55-57) and the clause (59-65); the single-quote lexing behavior was established by reading the lexer, not by running it on the artifact's tail. I created no probe files (write scope is this dossier only).
- **The vodka helper body was not read** — it is not vendored in the pinned snapshot (verified). `key_signed` semantics rest on the call site, the source's own comment, and the Phase 8 field-8 statement, exactly as `LIMITATIONS.md:31` discloses; the extra_signatories↔signatories wire equivalence belongs to the future schema-module contract and is unverifiable in this snapshot (wave-gate item, per the CU-041 smoke round's carried vodka note).
- **Upstream GitHub state not fetched.** No network use; provenance verified against the local pinned snapshot, the corpus manifest, and the campaign ledgers. I did not confirm that `cbc86fc5d5a2…` is the upstream commit of that path — only that the local file at that pin directory hashes to the recorded value.
- **Sibling languages not reviewed.** One-artifact review: the `.abas`/`.cabol`/`.karda`/`.pascard` files of CU-029 were not scored; their LIMITATIONS sections were read only as context (A-1). I read the in-flight `CU-029-…-adabasic` pilot-r1 REVIEW.md verdict header for unit-level consistency only, and the completed `CU-005-…-cardalog` REVIEW.md for round-consistency context; every fact relied on in this verdict I re-verified myself this session.
- **Translator self-report not consulted.** Not in the repo; not requested; not reconstructed (bias control, plan §9).
- **Ledger writes are the controller's.** I did not update `review-log.jsonl`, `coverage.jsonl`, `STATUS.md`, or the artifact's `reviewer:` field (A11/A12 are controller actions); ledgers were read only.
- **Out of scope:** the corpus `compiled-artifacts/`, `extracted-contracts/`, and `config/` trees; the W0 selection rationale beyond the `units.jsonl` row; the other nine pilot units except where named in §7 checks 5-6.

## 10. Verdict

**ACCEPT** — **a6_confirmed: true** → the controller may record the artifact
**accepted-pending-route** (route rejects at the sanctioned locked `module/2` form;
rejection reproduced and logged). Class scores: **1 Fidelity PASS** (complete 14-line
source trace; sole policy conjunct rendered in LD-D4's verbatim sanctioned shape;
parameter placeholder disclosed, not fabricated; purpose never swapped), **2 Surface
legality PASS** (every form fixture/LD-D3/LD-D4/CLG-sanctioned; no unsanctioned operator,
goal form, directive, or foreign spelling; datum-slot variable adjudicated sanctioned and
fidelity-required), **3 Idiomaticity PASS** (reads like the locked fixture; two cosmetic
observations, no rule-id violation), **4 Honesty PASS** (every testable companion claim
audited; two inaccurate parenthetical cross-references and one loose state phrase routed
to the controller as advisories A-1/A-2/A-5 — no overstatement, no fabricated data, no
missing limitation of substance), **5 License/provenance PASS** (complete 12-field header,
hashes verified, MIT three ways, `reviewer: queued` correct for round 1; campaign-wide
lane-id split advisory A-3), **6 Parse evidence PASS** (exit 1 + diagnostic reproduced
byte-for-byte; span precise; control fixture run matches the HARNESS baseline; binary
current without building). No revise round consumed. Advisories A-1…A-5 in §8.
