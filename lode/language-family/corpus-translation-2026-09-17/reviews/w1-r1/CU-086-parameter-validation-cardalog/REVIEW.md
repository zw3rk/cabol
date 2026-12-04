# REVIEW — CU-086-parameter-validation × cardalog

**VERDICT: ACCEPT** — record as **accepted-pending-route** (A6: every locked-surface form
the artifact uses is authority-sanctioned, and the pre-lock route's parse failure is
reproduced and logged; `a6_confirmed: true`).

Zero findings in all six rubric classes. Five non-blocking observations (OBS-1..OBS-4,
ADV-1) are routed to the controller's integration gate; none is an artifact defect and
none spends a revise round (reasoning in each observation).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22; W1 review round 1 (campaign plan T-14/T-21).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (surface-baseline pin;
  verified to exist: `git log -1 2c2700dcc` → `2c2700dcc 2026-09-18 20:58:26 +0900`).
  Review run from worktree HEAD `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b`, branch
  `integration/corpus-idiomatic-translation-20260917` (no branch switch, git read-only).
- Reviewer ≠ author (author lane token `w1-cc-0086-cardalog`; this review is an
  independent spawn). Bias control honored: the translator's self-report was not in the
  repo and was not requested or reconstructed; SOURCE.md and LIMITATIONS.md were treated
  as controller-assembled claims, audited against reality, and credited as proof nowhere.
- Writes this session: only `REVIEW.md` and `SHA256SUMS` inside this dossier directory.
  No ledger touched (coverage.jsonl / review-log.jsonl / campaign.lock.json read-only);
  no artifact, unit doc, src/, test/, Makefile, examples/, or migration-dossier file
  modified; no corpus code executed (corpus read + hashed only); no dune build / make run.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.clog`
- sha256 recomputed this session (`shasum -a 256 <artifact>`):
  `87315f3e4443753cacc46e3b1f9588bad833c2b0795cc702e56c679139f4c3bb` — matches the value
  in the review ask **and** the `coverage.jsonl` CU-086-cardalog row's `artifact_sha256`
  (read-only check), i.e. the ledger row points at the exact bytes reviewed here.
- 92 lines, trailing newline, no CR, no tabs; code lines 76–92 are pure ASCII; the only
  non-ASCII characters are three U+2014 em dashes inside `%` comment lines 40, 50, 66
  (the em dash is attested in the CLG-01 model header itself,
  `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:1`); every
  line outside 76–92 is a `%` comment (verified programmatically).

## Corpus source of record

- `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/parameter-validation.ak`
  — read IN FULL this session (300 lines: doc block :1–32, `use`s :34–36, constants
  :38–40, helpers :42–65, apply family :67–168, wrapper family :170–299).
- sha256 recomputed: `5bfa97d4b9918fdd6a916358121046cd2ee4641ed352265f6eba7e43bf591d2b`
  — matches the ask's expected value, SOURCE.md:9, and artifact header :6.
- Corpus manifest cross-check (read-only): `manifest/contract-files.jsonl` record
  `CF-0001799` binds `commit_sha: dab059406035ed30a9464211822b1e5520d21cfc` (full hash
  matching header :4), `source_path: lib/aiken-design-patterns/parameter-validation.ak`,
  `sha256: 5bfa97d4…`, `contract_ids` including `CC-0086`. The same full commit SHA also
  appears in `manifest/pins.lock.json` and `manifest/fetched-repositories.jsonl`.
- Catalogue row (read-only, `catalogue/tables/contract_catalogue.jsonl`): ID `CC-0086`,
  "Parameter validation", canonical use case "Parameterized validator", category
  "Architecture pattern", **script purpose "Mixed"**, Aiken, primary URL
  `https://github.com/Anastasia-Labs/aiken-design-patterns` — consistent with the ask's
  row data and with the artifact's `minting+spending` header expansion (see Class 1).

---

## Class 1 — Fidelity (blocking): PASS, no findings

The source is a design-pattern **library** (no `validator` declaration anywhere in the
300 lines — verified by full read). Source inventory and trace:

| Source element | Lines (.ak) | Disposition | Evidence |
|---|---|---|---|
| Doc: dependent minting script must recognize instances of a parameterized **spending** script ("e.g. parameterized by users' wallets") | 1–13, esp. 4–6 | Narrated in header; grounds the dual-purpose token and the wrapper-side subject choice | .clog:14–18, 31–33 |
| Doc restrictions 1–4 (constant-length hashed params, redeemer-carried values, CBOR prefix/postfix bytes, single-occurrence wrapping) | 15–23 | Narrated via the apply/wrapper family descriptions | .clog:18–29 |
| Doc: off-chain dummy-instance prefix generation | 29–32 | Not translated — matches the W1 row note "off-chain codegen not translated" (`waves/W1-selection.md:61`) | row note; header describes apply_* role only |
| Consts `param_header_28_bytes = #"004c011e581c"`, `postfix = #"0001"` | 38, 40 | Unrendered; recorded (apply-family gap cites the constants by name) | LIMITATIONS cardalog :42 ("source lines 38-168: constants param_header_28_bytes/postfix"); header .clog:20–22 |
| Helpers `append_first_param_to_prefix`, `append_param`, `append_first_prehashed_param_to_prefix` | 42–65 | Unrendered; subsumed in the recorded 38–168 apply-family gap | LIMITATIONS :42 |
| `apply_param`, `apply_prehashed_param`, `_2`, `_3` variants (version byte + prefix + blake2b_224 digests + 28-byte CBOR headers + postfix → blake2b_224 → ScriptHash) | 67–168 | Unrendered; recorded with exact construct gaps (bytearray.concat, integer_to_bytearray, blake2b_224, no minting_script head) | LIMITATIONS :42; header .clog:19–24, 38–42 |
| `ParameterizedRedeemer<p,r>` record type + destructuring | 171–174, 185 | No attested head pattern; recorded — `_Redeemer` named ignore | LIMITATIONS :39; header .clog:44–47; .clog:90 |
| `wrapper`: `expect blake2b_224(parameter_serialiser(param)) == hashed_parameter` then `validator_function(param, redeemer)` | 179–188 (expect :186, callback :187) | Both legs inexpressible; recorded; entry named `wrapper/1` mirrors it | LIMITATIONS :38, :40, :41; header .clog:24–29, 47–54 |
| `wrapper_2` / `wrapper_3` (expect and{…} two/three hash-equality legs) | 196–210, 219–236 (legs :206–207, :231–233) | Recorded via exact line citations for gates, serialisers, callbacks | LIMITATIONS :38, :40, :41 |
| `wrapper_no_redeemer` / `_2` / `_3` | 244–253, 260–274, 282–299 (legs :251, :270–271, :294–296) | Recorded via line citations (see OBS-3 for a one-line citation nit at :294–296) | LIMITATIONS :38, :40, :41 |
| Generic record types `ParameterizedRedeemer2/3`, `Parameter`, `Parameter2/3` | 190–194, 212–217, 239–241, 255–258, 276–280 | Covered by the recorded redeemer-payload-binding gap (no attested head pattern) and the family-range citations | LIMITATIONS :39 (cites 171–174, 185); header .clog:26, 44–47 |
| Source parameters `hashed_parameter`, `parameter_serialiser`, `validator_function`, apply-side `version` | 180–183 etc. | Recorded as unit parameters: no expressible call site (they feed only gapped checks) → not relocated to a datum, no constant fabricated | LIMITATIONS :44; header .clog:56–63 |

- **Nothing policy-bearing is silently dropped.** Every gate leg of all six wrapper
  variants is gap-recorded with line citations; the whole apply family is gap-recorded
  with its construct-level causes. I verified each cited span against my full read of
  the .ak (spans :186, :206–207, :231–233, :251, :270–271 are exact; :294–295 undercounts
  by one leg — see OBS-3, substance unaffected).
- **Zero fabricated constants:** the code lines (:76–92) contain no hex strings, no
  integers, no free atoms beyond schema functors and names; the two source byte
  constants appear only as prose quotations in the header comment (.clog:22 `#"0001"`),
  which is accurate narration, not a code literal (A7 clean).
- **Purpose never swapped:** the catalogue row says "Mixed"; the work-order rule pins
  `purpose:` to "the source contract's Plutus script purpose from the corpus row … never
  changed" (WORK-ORDER-TEMPLATE.md, Key rules). The header's `minting+spending`
  (.clog:8) is a faithful expansion of "Mixed", grounded in the source doc's own coupled
  example (minting dependent script :4–6 + parameterized spending script :5–6) with the
  rationale stated at .clog:31–36. The exported entry carries the expressible
  (spending) half; the minting half is recorded as a gap — and the gap is real: the
  locked ABI pin's `purpose_evidence` reads "the checked ScriptInfo constructor tag;
  **no second purpose value**" (`lode/language-family/locked-surface-migration-2026-09-14/plutus-v3-abi-pin.json`,
  read-only), LD-D1 lists only "Spending tag 1 and arity 2", and my repo-wide `.clog`
  sweep found `minting_script` nowhere in code (only in artifact comments describing the
  same gap). The rubric's dual-purpose clause applies: judged on the recording, and the
  recording is accurate. Precedent claim verified: CU-005 `.clog:8` carries
  `purpose: minting+spending` with the identical recorded disposition
  (CU-005 LIMITATIONS.md:40), and CU-084 `.clog:8,29–33` likewise (its pilot-r1 review
  ACCEPTED that treatment: `reviews/pilot-r1/CU-084-transaction-level-minting-cardalog/REVIEW.md`,
  Class 1). Sibling-lane token split is addressed under OBS-4.
- **Net acceptance relation recorded and direction-correct (CLG-17):** "the exported
  entry accepts every well-formed spending-purpose context — strictly WEAKER than the
  source wrapper gate" (LIMITATIONS :43; header .clog:48–54). Verified: the entry is a
  bare fact over the spending-purpose head, so its accept set is a strict superset of
  any host instantiation of the source gate (which additionally required hash equality
  and the callback verdict); it never rejects what the source accepted. Neither
  CLG-17 DON'T applies (direction is explicit; no fail-closed claim is made).
- **State transitions:** the source is a stateless library; none exist to trace.

## Class 2 — Surface legality (blocking): PASS, no findings

Every form, mapped to its sanction (route behavior was NOT used as the legality test —
per the ask and HARNESS.md §A6; see Class 6):

| Form (artifact line) | Sanction |
|---|---|
| `%` percent comments only, one `%` per line (:1–74, :82–87) | CLG-01; fixture:9; Phase 8 authority §fc01-cardalog ("percent comments") |
| `:- module(cu086_parameter_validation, [wrapper/1]).` (:76) | fixture:1 exact shape; module name = unit lowercase snake identifier (CLG-02) |
| `:- use_module(cardano_plutus_v3).` (:77) | fixture:2; CLG-02; CLG-15 table names it the locked-surface schema import |
| `:- plutus(v3).` (:79) | fixture:5; CLG-02 |
| `:- export_validator(wrapper/1).` (:80) | fixture:6; LD-D1 (one ground V3 context argument, semidet, solution↔accept, name carries no role); CLG-03 |
| Head `wrapper(script_context(_TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))).` (:88–92) | `script_context/3` + `spending_script/2` = fixture:11,14; LD-D1 schema tags/arities (context 0/3, Spending 1/2); abi-pin `script_context: Constr 0 [TxInfo, Redeemer, ScriptInfo]`, `spending_script_info: Constr 1 [TxOutRef, Maybe Datum]` |
| Head-only fact clause (no body) | "a clause" is in the authority's locked ordinary-Prolog form list (§fc01-cardalog); degenerate accept fact has canonical precedent (`examples/family/contracts/FC00-always-accept/cardalog/port.clog:2` — `always_accept.`, read this session); semidet preserved (single clause) |
| Named ignores `_TxInfo`, `_Redeemer`, `_TxOutRef`, `_Datum`, each once (no accidental sharing) | fixture:13–14 pattern; LD-D1 verbatim: "named variables whose singleton warnings are suppressed … None of these forms bypasses validation of its enclosing schema"; CLG-05. No policy-bearing data ignored: the source never reads TxInfo fields, and the redeemer/datum feed only recorded-gap checks (.ak:179–188) |
| `_Datum` bare variable at the Maybe-Datum option position | abi-pin `spending_datum.shape: Maybe Datum` (just = Constr 0 [Datum], nothing = Constr 1 []): the position's envelope is schema-known, the payload is opaque Data by pin; LD-D1 (ignores don't bypass enclosing-schema validation); faithful because the library is datum-agnostic (source never touches the datum). Identical form ACCEPTED in pilot-r1 CU-084-cardalog (REVIEW.md, Class 2 table) |
| Omission of the datum-module import | CLG-02 skeleton is conditional ("the contract's datum module"); no datum schema exists to import (library datum-agnostic); disclosed .clog:65–68; same omission sanctioned in CU-084-cardalog pilot-r1 |
| Omission of `traversal_bound` | Required, not merely permitted: LD-D2 "Unknown, duplicate, unused, or contradictory bounds are located errors" — no clause enumerates anything; disclosed .clog:68–70 |

- **No invented syntax:** I checked the file against every CLG-15 gap row — no cut,
  `->`, `;`, `once/1`, `findall/3`, `forall/2`, no `not/1`/`\+`, no assert/retract/
  dynamic/`call(`/`=..`, no recursion or closure forms, no inline schema declarations,
  no dossier-draft validator headers, no aggregates, no Mercury declarations, no
  `sha256_eq/2`, no redeemer-pattern head. Repo-wide sweep (this session):
  `grep -rn 'call(' --include='*.clog' examples/ test/` → zero hits; redeemer access in
  canonical `.clog` exists only as pre-lock tag/message/sha256 relations
  (FC02 port.clog:3,9; FC05 dispatch.clog:6,20–21; FC06 dispatch.clog:6,21–22,
  port.clog:2) — confirming the header's CLG-09/CLG-15 claims (.clog:44–47).
- **Algorithm-swap refusal correct:** `sha256_eq/2` is attested only in pre-lock FC06
  (`examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog:12,23` — verified)
  and computes SHA-256; using it for the source's blake2b_224 gate would swap the hash
  algorithm — a policy alteration. The artifact's refusal (.clog:39–41) is the
  fidelity-correct call.
- **No cross-language leakage:** no PasCard/BASIC/COBOL/q spellings anywhere (full read;
  code lines pure ASCII, forms as tabled).
- **No pseudo-imports / embedded UPLC (A7):** the only `use_module` is the sanctioned
  `cardano_plutus_v3`; no host-language import lines; no UPLC text.

## Class 3 — Idiomaticity (quality): PASS, no findings

- Reads like the locked fixture: directive order and blank-line grouping exactly per
  CLG-02 (module → use_module → blank → plutus(v3) → export_validator; traversal_bound
  correctly absent), explanatory comment immediately above the clause modeled on
  fixture:9 (.clog:82–87), FC05-dispatch-style technical header narrative (CLG-01).
- Naming (CLG-14): lowercase snake_case module `cu086_parameter_validation`; entry
  `wrapper/1` mirrors the source function name (CU-084 did the same with
  `validate_mint/1`); `name/arity` indicators in module list and export; uppercase
  semantically named variables; no name carries semantics (entry selection is via
  `export_validator/1` only, per LD-D1).
- Clause-head layout wraps `script_context(_TxInfo,` with subsequent args aligned at
  column 20 rather than the fixture's one-arg-per-line; same cosmetic variance the
  CU-084 pilot-r1 review judged "not a finding, no rewrite demanded" — no rule pins
  whitespace; the form is consistent and legible.
- Header prose follows the accepted CU-084 cardalog structure (source description →
  purpose rationale → expressibility → parameters → skeleton notes → A6 status), which
  is the campaign's emerging house style for library-pattern rows.

## Class 4 — Honesty (blocking): PASS, no findings

Every testable claim in the header, LIMITATIONS cardalog section, SOURCE.md cardalog
section, and VERIFICATION.md cardalog block was re-derived independently (none credited
as proof):

| Claim | Verification |
|---|---|
| VERIFICATION.md:23–28: command via `_build/install/default/bin/cardalog`, exit 1, state `parse-rejected-route-prelock`, diagnostic `CLOG-LC2-E-PARSE: …clog:76:39-76:39: invalid character '['` | **Reproduced byte-identically** this session (§Class 6). Column math independently verified: line 76 is `:- module(cu086_parameter_validation, [wrapper/1]).` and the first `[` is at column 39 (python `index`+1). The `coverage.jsonl` row carries the same exit/diagnostic/state and `gate_verdict: OK` |
| Header .clog:73–74 & LIMITATIONS :47: "the locked fixture itself fails today's check route; HARNESS.md baseline 2026-09-22" | **Reproduced:** `cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `…:1:33-1:33: invalid character '['`; HARNESS.md "Baseline route evidence" records exactly that |
| LIMITATIONS :47: "the cardalog check route was not run [by the lane]; controller verification pending" | Consistent: VERIFICATION.md is the controller-run gate (dated 2026-09-23), and I reproduced its result — no fake verification data |
| Header .clog:35–36: "No minting_script head constructor is attested on the locked surface, mirroring CU-005's and CU-084's recorded disposition" | True: abi-pin `purpose_evidence` "no second purpose value"; LD-D1 lists only Spending; my `.clog` sweep finds no `minting_script` in code; CU-005 .clog:8 + LIMITATIONS.md:40 and CU-084 .clog:29–33 carry the identical recorded disposition (all read this session) |
| Header .clog:39–41: "sha256_eq/2 is pre-lock FC06 surface, sha256, and would be an algorithm swap — never taken" | True: FC06 dispatch.clog:12,23 (verified); sha256 ≠ blake2b_224 (source :186 etc.) |
| Header .clog:42–44: bytearray construction has no surface; callbacks have no Horn spelling, `call/1` excluded (CLG-15) | True: sweep found no bytearray/concat/integer-to-byte form in any `.clog` code; CLG-15 table excludes meta-call `call/1` (dossier 09 §4); zero `call(` hits repo-wide |
| Header .clog:44–47: "redeemer-pattern heads unattested, CLG-15; only tag dispatch over pre-lock relations exists, CLG-09" | True: fixture:13 `_Redeemer`; canonical sweep shows only `tx_redeemer_constr`/`tx_redeemer_message`/`tx_redeemer_sha256` pre-lock relations; CLG-15 table row "redeemer-pattern clause heads … not attested" |
| Header .clog:60–63 & LIMITATIONS :44: parameters not relocated to a datum because they have "no expressible call site at all"; CLG-19.3 default applies only where a call site exists; no constant fabricated (CLG-10) | Sound and disclosed: relocating `hashed_parameter` would require inventing a datum schema for a datum-agnostic library and would constrain the head to `just(...)` — tightening the boundary and fabricating structure; CLG-19.3's DON'Ts (invented `pkh/1` literal, unbound free atom) are both absent from the artifact. CU-084's accepted treatment of `mint_script_hash`/`mint_validator` is identical (its pilot-r1 review, Class 1) |
| Header .clog:65–70: `_Datum` named-ignore rationale; no traversal_bound because unused bounds are located errors (LD-D2, CLG-13) | True against LD-D1/LD-D2 verbatim text (extracted from the Phase 8 HTML this session) |
| Header .clog:70–72: arity change "nominal, not semantic" (LD-D1) | True: LD-D1 gives the exported predicate "one ground V3 context argument"; the source's multi-arg functions ride in the context/redeemer, all recorded |
| LIMITATIONS :49 lane uncertainty (purpose token follows CU-084; one-token change if controller prefers spending; lane token flagged vs CLG-19.2) | Matches reality: CU-084 .clog:8 is `minting+spending` (accepted); coverage.jsonl keys `w1-cu-086-cardalog` vs header `w1-cc-0086-cardalog` (OBS-1/OBS-4) — the lane disclosed both tensions rather than hiding them |
| SOURCE.md:29–33 cardalog block: artifact path, purpose `minting+spending`, "Provenance verified by lane: yes" | Path exists; purpose matches header; provenance independently re-verified by me (hashes, manifest CF-0001799, pins.lock.json) — the claim is true whether or not the lane verified it |

No overstated fidelity claim anywhere: the artifact calls itself what it is — strictly
weaker than the source gate, apply half unrendered, both as recorded capability gaps.
LIMITATIONS.md exists with a substantive language section (A10). Nothing fabricated.

## Class 5 — License / provenance (blocking): PASS, no findings (OBS-1/OBS-2/OBS-4 routed to the integration gate)

Header A1 block (.clog:1–12), field order exactly per WORK-ORDER-TEMPLATE.md, each verified:

| Field | Value | Verification |
|---|---|---|
| unit-id | CU-086-parameter-validation | ✓ matches unit directory name and coverage row `unit_id` |
| corpus-row | CC-0086 | ✓ matches catalogue row ID and the ask |
| source-repo | Anastasia-Labs/aiken-design-patterns | ✓ matches catalogue "Primary URL" and manifest `repository_url` |
| source-commit | dab059406035ed30a9464211822b1e5520d21cfc | ✓ matches manifest `commit_sha` (CF-0001799), pins.lock.json, and the ask; checkout dir `dab059406035` is its 12-char prefix |
| source-path | lib/aiken-design-patterns/parameter-validation.ak | ✓ file exists at that path under the pinned checkout |
| source-sha256 | 5bfa97d4…591d2b | ✓ recomputed; matches manifest `sha256` |
| license | MIT | ✓ `licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE` → "MIT License / Copyright (c) 2024 Anastasia Labs". Not GPL/AGPL → no user-decision record needed (A8) |
| purpose | minting+spending | ✓ faithful expansion of the catalogue row's "Mixed" per the work-order purpose rule; rationale in-header (.clog:31–36); see Class 1 and OBS-4 |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | ✓ campaign base per the ask and HARNESS.md:4; commit exists (2026-09-18) |
| date | 2026-09-22 | present; wave-pinned token — see OBS-2 |
| lane | w1-cc-0086-cardalog | present; work-order-pinned token — see OBS-1 |
| reviewer | queued | ✓ **correct for this artifact**: `review-log.jsonl` (read-only) has zero CU-086 entries (`grep -c 'CU-086'` → 0), so no earlier review round exists; CLG-19.1 — lanes write `queued`, controller fills after ACCEPT; never self-filled |

SOURCE.md carries the same row id, repo, pin, path, source sha256, license, and base
commit (SOURCE.md:3–11) — all verified true.

**OBS-1 (observation, controller-owned, wave-wide; not an artifact defect, no revise
round spent).** The header lane token `w1-cc-0086-cardalog` (.clog:11) uses the CC-row
scheme that CLG-19.2 retires in favor of unit-based ids "matching coverage.jsonl"; the
coverage.jsonl CU-086-cardalog row keys `"lane": "w1-cu-086-cardalog"`. Evidence that
this is a work-order/controller-template defect, not a lane defect: (i) my own census —
all 24 W1 `.clog` headers carry `w1-cc-NNNN-cardalog` (`grep -h '% lane:'
examples/corpus-idiomatic/cardano-2026-08-29/CU-*/CU-*.clog`), while coverage keys
`w1-cu-NNN-*`; (ii) the accepted pilots carry the identical mismatch
(`pilot-cc-0084-cardalog` vs coverage `pilot-cu-084-cardalog`) and pilot-t17 §8 S-9
(reviews/pilot-t17/REVIEW.md, "Systemic findings") ruled it "verified as real, keep it
at the integration gate" without overturning any ACCEPT; (iii) the lane disclosed the
deviation itself (LIMITATIONS :49). Disposition: routed to the controller's
integration-gate reconciliation per the S-9 precedent; a per-artifact REVISE would
spend one of the two allowed revise rounds (plan L-5) on a controller-owned, wave-wide
token defect whose correct fix is a batch header edit + rehash + coverage reconciliation
across the wave. If the controller instead rules CLG-19.2 literally per-artifact, this
verdict should be re-scored wave-wide, not cell-by-cell. (The same-round independent
CU-001-cardalog review, `reviews/w1-r1/CU-001-…-cardalog/REVIEW.md` OBS-1, reached the
same disposition on its own census; I verified the underlying facts myself.)

**OBS-2 (observation, same reconciliation path).** Header `date: 2026-09-22` (.clog:10)
is the wave-pinned token: all 34 `.clog` headers carry `2026-09-22` (census command as
OBS-1), while W1 authoring actually committed 2026-09-23 (`git log -1 6697c680e` →
`2026-09-23 13:03:14 +0900`) and SOURCE.md:12 / VERIFICATION.md:3 record 2026-09-23.
Disclosed by the lane (LIMITATIONS :49 ties the header tokens to the ask's pinned
values). Not fabricated provenance — the token is traceable to the controller's
mandate — but the integration gate should fix the date scheme together with OBS-1.

**OBS-4 (observation, unit-level reconciliation — controller's per CLG-18).** Within
CU-086, four sibling headers record `purpose: spending` (verified: cabol/karda/adabasic
header blocks read this session; pascard records spending in its banner prose) while
this artifact records `minting+spending`. The **subject choice is consistent across the
unit** (all five render the wrapper/spending half; apply family dropped everywhere), so
CLG-18's consistency requirement is met at the policy-story level; only the header token
differs. Both tokens are defensible against the pinned rules (catalogue row says
"Mixed"; the work-order rule says the header states the source's purpose and is never
changed — which favors `minting+spending`; T-17's S-3 alternative — header records the
entry's own purpose — was proposed but is NOT pinned in STYLE-GUIDE v1.1 or the plan:
grep found no purpose-token rule), and T-17 §7 judged CU-084's identical
"4×spending vs clog minting+spending" split part of a consistent, recorded unit story
("no cell fix" under S-3). The lane flagged the tension and offered the one-token change
(LIMITATIONS :49). Routed to the controller's per-unit reconciliation; no artifact
defect.

## Class 6 — Parse evidence (blocking): PASS, no findings; A6 CONFIRMED

- VERIFICATION.md records the mechanical gate for cardalog: command, exit code 1,
  mechanical state `parse-rejected-route-prelock`, and the first located diagnostic
  (VERIFICATION.md:23–28).
- **My reproduction** (from `/Users/angerman/Projects/zw3rk/cabol`):

  ```
  $ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.clog
  cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.clog:76:39-76:39: invalid character '['
  EXIT=1
  ```

  Byte-identical to the logged diagnostic (exit, state, message, span), and identical to
  the diagnostic string in the coverage.jsonl row. The rejected character is the `[` of
  the `module/2` export list — column 39 of line 76, independently counted — i.e. the
  rejection stems from the same locked form that makes the locked fixture itself fail at
  1:33 (reproduced this session; HARNESS.md baseline 2026-09-22). This is route evidence,
  not a defect (ask §2; HARNESS.md §A6).
- **Executable sanity (no build run — forbidden):** `_build/install/default/bin/cardalog`
  → `_build/default/src/cardalog/cardalog_main.exe`, mtime `Sep 14 08:45`; no
  `src/cardalog/*.ml` is newer than the exe (`find src/cardalog -name '*.ml' -newer
  <exe>` → 0 files), and the last commit touching `src/cardalog` is `c2303a46e`
  (2026-09-13 23:46). The exe therefore post-dates all cardalog source changes and is
  **not stale**; the parse command reported no missing/stale-executable condition. The
  base-commit pin (2026-09-18) post-dates the last src/cardalog change (2026-09-13), so
  this binary's route behavior is the base-commit route behavior.
- **A6 determination: `a6_confirmed = true`.** Both A6 conditions (rubric §5) hold:
  (a) every locked-surface form the artifact uses is sanctioned — full form→sanction
  table in Class 2, each row grounded in the locked fixture, the Phase 8 authority
  (LD-D1/LD-D2, §fc01-cardalog), the ABI pin, or the style guide (CLG-01..05, CLG-08,
  CLG-13, CLG-15); and (b) the parse failure is reproduced (above) and logged
  (VERIFICATION.md:23–28, coverage.jsonl row). The artifact is therefore properly
  recorded **accepted-pending-route**, re-verified at the wave integration gate per
  HARNESS.md.

## Posture adjudication (the one judgment call in this review)

The whole source policy is inexpressible on the locked surface (hash gate, redeemer
record binding, both callback families — all recorded). The lane exported a boundary-only
accept fact rather than a reject-all or no-export posture. I adjudicate this **sanctioned**,
on the recorded rules and the campaign's own controlling precedent:

1. CLG-17 makes rung (a) "expressible-subset faithful translation" the **default** and
   lists reject-all/no-export as "**permitted** postures" for whole-policy-inexpressible
   rows — permissive, not exclusive. The lane took rung (a): the expressible subset is
   the spending-purpose boundary the source's own doc places the wrapper in (.ak:4–6,
   176–178), rendered as the fixture-shaped head; the net-relation sentence CLG-17
   mandates is present and direction-correct ("strictly WEAKER", LIMITATIONS :43); and
   neither CLG-17 DON'T is triggered.
2. Controlling precedent, twice accepted and never overturned: CU-084-cardalog (same
   repo, same commit, same library shape — ACCEPT at pilot-r1 with the identical
   accept-all boundary fact) and CU-201-cardalog (ACCEPT at pilot-r1, "accept-all fact,
   recorded purpose-widening" per T-17 §7). T-17 — the whole-pilot review that proposed
   the ladder — described both as recorded and consistent and explicitly "ruled none"
   (S-2); v1.1 then codified CLG-17 with knowledge of those cells (it cites CU-084's
   pascard bare-accept for rung (c) and CU-017's cardalog reject-all for the model
   sentence) and did **not** forbid boundary-only rung-(a) facts.
3. The degenerate fact form itself is canonical: FC00 `always_accept.`
   (`examples/family/contracts/FC00-always-accept/cardalog/port.clog:2`).
4. Rung (c) is correctly **not** invoked: the header/LIMITATIONS never claim the source
   leg is a no-op accept; the widening is labeled as a capability-gap widening with its
   direction stated — which is exactly what CLG-15+CLG-17 require.

**ADV-1 (advisory to the controller, no artifact impact).** T-17 S-2's *default-direction*
sentence ("fail-closed where none [no conjunct] survives") could be read to prefer
reject-all for boundary-only cells like this one, while codified CLG-17 reads permissively
and the accepted clog precedents stand. Recommend the next style revision pin one
reading explicitly (boundary-only accept-all fact = rung (a), or whole-policy gap ⇒
reject-all/no-export in cardalog), since the choice changes the deployed trust posture;
until then the precedent-consistent reading applied here governs, identically for the
CU-084/CU-201/CU-086 cardalog cells.

**OBS-3 (observation, cosmetic, controller-side doc).** LIMITATIONS cardalog :38 cites
the hash-equality gate lines as "186, 206-207, 231-233, 251, 270-271, 294-295"; the
last span undercounts by one leg — `wrapper_no_redeemer_3`'s third equality is at
.ak:296 (the `expect and{…}` block spans :293–297). Substance unaffected: the gap
covers the whole wrapper family ("source lines 170-299" in the header) and every gate is
recorded; batch with any future LIMITATIONS touch.

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `mkdir -p lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-086-parameter-validation-cardalog` (only write action besides REVIEW.md/SHA256SUMS)
2. `git rev-parse HEAD` → `6697c680e…`; `git status --short`; `git log -1 2c2700dcc…` → base commit exists, 2026-09-18
3. `shasum -a 256` artifact + corpus .ak → both match expected values (ask, SOURCE.md, manifest)
4. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.clog` → exit 1, diagnostic byte-identical to VERIFICATION.md:28
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `1:33-1:33: invalid character '['` (HARNESS baseline reproduced)
6. Staleness: `ls -la _build/install/default/bin/cardalog` + `_build/default/src/cardalog/cardalog_main.exe` (Sep 14 08:45); `find src/cardalog -name '*.ml' -newer <exe>` → none; `git log -3 -- src/cardalog` → last change c2303a46e Sep 13 23:46
7. Full reads: artifact (92 lines), corpus .ak (300 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md (CLG-01..19 incl. v1.1), locked fixture, CU-084 .clog, FC00 cardalog port.clog
8. Phase 8 authority extraction (python html-strip): §fc01-cardalog, LD-D1..LD-D4, FAM-2, FC01 validation profile — read in full
9. abi pin read (read-only): `plutus-v3-abi-pin.json` — purpose_evidence, spending_datum Maybe-shape, redeemer opaque, tx_info unused-fields-checked
10. Sweeps: `grep -rn 'blake2b|bytearray|minting_script|integer_to_byte' --include='*.clog' examples/ test/` (comments only, no code use); `sha256_eq` (FC06 :12,:23 only in canonical code); `call(` (zero hits); redeemer relations (pre-lock tag/message/sha256 only)
11. Column math + file hygiene (python): line 76 `[` at col 39; 92 lines; trailing newline; no CR/tabs; code lines 76–92 pure ASCII; non-ASCII = 3× U+2014 in comment lines 40/50/66; every line outside 76–92 starts with `%`
12. Precedents: CU-005 .clog:8 + LIMITATIONS.md:40; CU-084 .clog + `reviews/pilot-r1/CU-084-transaction-level-minting-cardalog/REVIEW.md` (ACCEPT, accepted-pending-route, a6 true); `reviews/pilot-r1/CU-201-nft-mint-cardalog/REVIEW.md` head (ACCEPT); `reviews/pilot-t17/REVIEW.md` §7 (CU-084/CU-201 story lines) and §8 (S-2, S-3, S-9); `reviews/w1-r1/CU-001-…-cardalog/REVIEW.md` OBS-1/OBS-2 (same-round independent disposition, facts re-verified by me)
13. Corpus read-only: catalogue row CC-0086 ("Script purpose": "Mixed"); `manifest/contract-files.jsonl` CF-0001799 (commit/path/sha/contract_ids); `manifest/repositories.jsonl` + `repositories-expanded.jsonl` (repo URL, pinning policy); `licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE` (MIT, © 2024 Anastasia Labs); full commit SHA present in `manifest/pins.lock.json` / `fetched-repositories.jsonl`
14. Campaign records read-only: `coverage.jsonl` CU-086 rows (all five; cardalog row: sha = artifact bytes, exit 1, same diagnostic, `w1-cu-086-cardalog`, state mechanical-gate-passed, review "queued (W1 round 1)"); `review-log.jsonl` (80 lines; `grep -c CU-086` → 0)
15. Census: `grep -h '% lane:' … CU-*/CU-*.clog` (24× `w1-cc-NNNN-cardalog` + pilots `pilot-cc-NNNN-cardalog`); `grep -h '% date:'` (34× 2026-09-22); sibling CU-086 headers (cabol/karda/adabasic read: purpose spending, date 2026-09-22, lane w1-cc-0086-<lang>, reviewer queued)
16. `waves/W1-selection.md:61` (CC-0086 row note: "off-chain codegen not translated"); `WORK-ORDER-TEMPLATE.md` header spec + Key rules (purpose-from-row rule; reviewer always `queued`); plan A9 line (`grep -n 'A9' …plan` → :296–297)

## What I did NOT check

- No `dune build` / `make` was run (forbidden); executable non-staleness rests on the
  mtime/git evidence in check 6, not on a rebuild. No `cardalog plan`/`compile` route
  was exercised — the mechanical gate for this campaign is `check`, and locked forms are
  route-rejected pre-lock in any case.
- The other four CU-086 artifacts were reviewed only insofar as header tokens were read
  for unit-consistency observations (OBS-4); their contents are other reviewers' asks.
- VERIFICATION.md's adabasic/cabol/karda/pascard blocks were not reproduced (out of
  scope for this artifact's review).
- The translator's self-report was not requested, reconstructed, or read (bias control);
  SOURCE.md/LIMITATIONS.md were audited as controller-assembled claims only.
- Upstream GitHub state (live LICENSE/commit) was not fetched; the corpus snapshot is
  the source of record and its license/pin records were verified as listed.
- Ledger files were read read-only only; no ledger, artifact, unit doc, or source file
  was modified. I did not verify coverage.jsonl rows for other units, and did not audit
  the migration-ledger.json working-tree modification noted in git status (outside this
  review's scope and write-forbidden).

## Verdict

**ACCEPT** — record `CU-086-parameter-validation × cardalog` as **accepted-pending-route**
(a6_confirmed: true). Zero blocking findings in fidelity, surface legality, idiomaticity,
honesty, license/provenance, and parse evidence. OBS-1 (lane token), OBS-2 (date token),
OBS-3 (LIMITATIONS citation nit :294–296), OBS-4 (unit purpose-token split) and ADV-1
(CLG-17 wording pin) are routed to the controller's integration-gate reconciliation;
none requires a revise lane for this artifact.
