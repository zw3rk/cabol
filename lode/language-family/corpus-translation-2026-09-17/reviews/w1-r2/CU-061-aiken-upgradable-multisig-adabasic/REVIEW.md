# VERDICT: ACCEPT — CU-061-aiken-upgradable-multisig × adabasic (W1 round-2 re-review, FINAL)

- reviewer: GLM-5.3-Flash (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session model), fresh context — interim review provider per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04); dispatch lineage dated 2026-09-22, session executed 2026-09-24 host time
- round-1 dossier under re-review: `reviews/w1-r1/CU-061-aiken-upgradable-multisig-adabasic/REVIEW.md` (verdict REVISE; findings F-1 lane id, F-2 date — both class 5; recorded in review-log.jsonl, reviewer `qwen-alibaba-model-studio-intl/qwen3.8-max`, a6_confirmed true)
- artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.abas` sha256 `4a5da6190316bf8f8bddbc18f055a310bd14c691e5f43eda48b70e9820448f50` — **verified by my own `shasum -a 256` this session; matches the dispatch value and the re-stamped coverage.jsonl row**
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — artifact header :9, SOURCE.md:11, and coverage.jsonl `baseline_pin` all agree
- **a6_confirmed: true** — (a) every locked-surface form in the artifact is fixture/Phase-8/style-guide sanctioned (§3), and (b) the route parse failure is reproduced by me byte-for-byte and logged in VERIFICATION.md (§7). Controller records **accepted-pending-route**.
- write-set law honored: my only writes are this `REVIEW.md` + `SHA256SUMS` inside this dossier directory (created with `mkdir -p`). No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md), `src/`, `test/`, `Makefile`, `examples/` file, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or locked-surface-migration file created, modified, or staged; the artifact and everything under `examples/corpus-idiomatic/` untouched; no corpus code executed (corpus files read and hashed only); git used read-only (`show`, `diff` on temp files outside the repo); no `dune build`/`make` run (the pre-existing `_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only).

## P. Dossier provenance note — this dossier supersedes a misattributed prior file in this directory

Before I wrote anything, this dossier directory already held a `REVIEW.md` + `SHA256SUMS` (both created 2026-09-24 00:21 host time, my `stat`/`ls` run) whose header claims reviewer **qwen3.8-max** ("session executed 2026-09-24 00:14 +0900"). That provenance is inconsistent with the campaign's current law (AGENTS.md, 2026-09-23 directive): the qwen3.8-max quota was exhausted 2026-09-23 and reviews in this window are dispatched to GLM-5.3-Flash — "dossiers from this window name GLM-5.3-Flash, not Qwen — never misstate reviewer provenance." The file belongs to the overnight round-2 batch (22 dossiers, 00:14–01:26, my mtime census) that the 16:13–16:53 GLM batch — including my sibling cells CU-030/031/038-adabasic — is re-doing. `review-log.jsonl` contains **no** `w1-r2` entry for CU-061-adabasic (my python filter over the CU-061 rows), so no round-2 verdict for this cell was ever integrated. For the controller's audit, the superseded files hashed (my `shasum -a 256`, before overwrite): REVIEW.md `6302fdde6e101ee3d8f2b961f8052ea735fe26454073aec3c9c2b11df8e35c54`, SHA256SUMS `2e9244899359c8c816f60d8570e035a87fac388158a0c35f63217751f55369c7`. I did not use that file as evidence for any finding below; every check here is my own run. Its substantive verdict (ACCEPT, a6_confirmed true) matches mine on independent re-derivation.

## 0. Round-1 correction verification — both applied EXACTLY

The round-1 dossier pinned the then-artifact at sha256 `275641e72775e2c5751fffd9c71423a1bb746628ad5f4d350e3fba27e3e18247` (its SHA256SUMS line 8). I recovered those bytes read-only from the round-1 review HEAD and diffed:

- `git show 6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b:examples/…/CU-061-aiken-upgradable-multisig.abas | shasum -a 256` → `275641e72775e2c5751fffd9c71423a1bb746628ad5f4d350e3fba27e3e18247` — byte-identical to the round-1 pin, so the recovered bytes are provably what round 1 reviewed.
- `diff` (round-1 bytes vs revised artifact) → the **only** changed lines are 10–11:
  ```
  10,11c10,11
  < ' date: 2026-09-22
  < ' lane: w1-cc-0061-adabasic
  ---
  > ' date: 2026-09-23
  > ' lane: w1-cu-061-adabasic
  ```
  - **F-1 applied exactly**: `.abas:11` now `' lane: w1-cu-061-adabasic`, matching the coverage.jsonl row (`"lane": "w1-cu-061-adabasic"`, my read) and ABA-24(2) (`sections/adabasic.md:402-404`: lane ids unit-based, matching coverage.jsonl; the CC-row pattern retired).
  - **F-2 applied exactly**: `.abas:10` now `' date: 2026-09-23`, matching SOURCE.md:12 and coverage.jsonl `"date": "2026-09-23"`.
  - **No over-correction**: the file stays 107 lines; line 77 is still `TARGET PlutusV3` (my python line check), so the logged diagnostic remains representative — exactly the round-1 condition ("comment-line-only; the body is correct as written"). Policy body lines 76–107 are byte-identical to what round 1 cleared.
- The controller also satisfied round-1's post-correction requirement: coverage.jsonl is re-stamped on the corrected bytes — `artifact_sha256: 4a5da619…`, `gate_verdict: OK`, `parse_exit: 1`, `parse_state: parse-rejected-route-prelock`, `state: mechanical-gate-passed`, `review: "REVISE (W1 round 1) — corrections applied; round-2 re-review queued"`, `revision: "w1-r1-revise (2026-09-23)"`, and a `diagnostic` string-identical to my own gate output (§7); VERIFICATION.md:3 reads "date: 2026-09-23 (regenerated after W1 revise round 1)".
- Companion drift since round 1 (expected, confined to other languages' own revise lanes): SOURCE.md unchanged (hash `a6eea794…` = round-1 pin); LIMITATIONS.md changed only in its cardalog and pascard sections — the **adabasic section is byte-identical to round 1** (my diff against the git-recovered round-1 bytes), consistent with round-1's prescription that no adabasic LIMITATIONS change was needed; VERIFICATION.md regenerated post-revise.

## 1. Fidelity (blocking) — PASS, zero findings (re-scored on my own full source reads)

Sources read **in full this session** (hashes my own `shasum -a 256`; all match the round-1 pins — sources unchanged between rounds):

- `validators/multisig.ak` (41 lines), sha256 `45810b16375f061ce00149257f167bf5de979e09363ea1ef0709d2edf4667667` — matches the dispatch, header :6, SOURCE.md:9, ledger rows.
- `lib/upgradable-multisig/multisig/validation.ak` (223 lines, `9b3b1379…`), `…/multisig/utils.ak` (98 lines, `d6fcc86f…`), `lib/upgradable-multisig/types.ak` (24 lines, `9b6a99de…`).

Every policy-bearing element traces to the artifact or to a LIMITATIONS adabasic entry — verified line-by-line against my own reads, independently of round 1:

- **Dual purpose never swapped** (A9): source validator is mint (`multisig.ak:12-19`, InitMultiSig/EndMultiSig) + spend (`:21-36`, Sign/Update/Remove) + `else(_) { fail }` (`:38-40`). Header :8 `purpose: spending/minting`; the only sanctioned purpose (SPENDING — ABA-20 row 1, `sections/adabasic.md:288`) is rendered; the mint half is recorded as an unwritable purpose gap, "not a posture choice" (LIMITATIONS adabasic bullet 1, `LIMITATIONS.md:9`; header :48-52). Judging the recording as the dispatch directs: it is complete and exact.
- **Expressible subset expressed**: `expect Some(d) = datum_option` (`multisig.ak:27`) → `DIM MultisigState AS MultisigDatum = Ctx.Datum` (`.abas:82`; ABA-07: missing/malformed datum rejects at the DIM); redeemer dispatch Sign/Update/Remove (`multisig.ak:28-35`) → `SELECT CASE REDEEMER` (`.abas:84-105`; ABA-12/LD-A4; payloads unbound per ABA-20 row 2 — bare selection is the only sanctioned shape, and both payloads feed only gapped index lookups).
- **Every inexpressible leg recorded** — each citation re-checked against the source: seed-input/output indexing + `Script(own_policy)` credential + inline datum (`validation.ak:22-32`), token name `blake2b_256(cbor(...))` (`validation.ak:34`, `utils.ak:90-98`), mint exactness `[Pair(tkn, 1)]` (`validation.ak:36-37`), output token qty 1 (`:38-39`), `validate_multisig_datum` threshold>0 ∧ signers_nr ≥ threshold ∧ all signers signed (`validation.ak:41-42`, `utils.ak:23-54` — my read of the `foldl2` + `signers_nr >= datum.threshold` + `datum.threshold > 0` conjunction confirms it), End burn-all at −1 (`validation.ak:52-57`), Sign threshold/credential/datum-equality/token/limit legs (`validation.ak:86-100`), Update fund freeze + re-validation + value legs (`validation.ak:146-170`), Remove own-ref/in-token/burn legs (`validation.ak:197-215`). All inexpressible for the stated reasons: no loop (ABA-13, `:208-215`), no list count/element access, no AND/OR (ABA-20 rows, `:290,295`), context exposes only `Ctx.Signers`/`Ctx.ValidityStart` (ABA-08, `:145-153`), no value/mint/output introspection (ABA-20 value-predicate row, `:293`), no own-policy-id spelling.
- **Posture rung (b) is correct and the ladder matches the ABA-22 DO exemplar**: every spend arm's expressible subset is empty, so rung (a) would degenerate to an unconditional ACCEPT authorizing unverified spends — exactly what header :60-61 names; ABA-22 (`sections/adabasic.md:368-384`) permits reject-all "when the whole policy is inexpressible," with CU-017 as the DO. My spot-read of CU-017 `.abas:48,57,63,65` confirms the artifact reproduces that house ladder (`REJECT "<leg> cannot be verified"` ×3 + `CASE ELSE → REJECT "unsupported redeemer"`).
- **Net acceptance relation stated and correct** (ABA-22 hard requirement): LIMITATIONS bullet 8 (`LIMITATIONS.md:16`) and header :61-64 — the artifact accepts nothing; the source accepts qualifying init/end mints and sign/update/remove spends. ∅ ⊊ source-accepts ⇒ strictly stronger. ✓
- **No silent simplification**: every dropped leg has a LIMITATIONS entry; the three self-flagged fidelity nuances (`LIMITATIONS.md:20`) are accurate against my reads — (1) Sign's in/out token asymmetry (`validation.ak:91-95`: output exactly one own-policy token at qty 1, input qty 1 of that name); (2) Update's first-bucket-is-ada assumption (`validation.ak:162-170` destructures the first dict pair with no ada proof — header :41 says "first (assumed ada)"); (3) `CASE ELSE` unreachable in the source (`multisig.ak:28-35` `when` is exhaustive over the three constructors) — the arm comment `.abas:101-103` says exactly that.

## 2. Surface legality (blocking) — PASS, zero findings

Every form, with its sanction (fixture = `test/family/locked_fc01/family_vesting_claim.abas`, sha256 `964b9604…f649d9` — re-verified by my own `shasum -a 256`, matching the round-1 pin and the style-guide tier-1 reference; fixture skeleton re-read this session):

| Artifact form (lines) | Sanction |
|---|---|
| `'`-comment provenance + rationale block (1-74) | fixture :9 comment form; ABA-02 ("keys are campaign metadata convention … not language syntax", `sections/adabasic.md:86-87`; the lowercase key spellings are established accepted pilot/W1 practice — round-1 §0 examined and cleared, body untouched since) |
| `CONTRACT FamilyUpgradableMultisig` / `END CONTRACT` (76, 107) | fixture :1,:15; ABA-01 |
| `TARGET PlutusV3` (77) | fixture :2; ABA-03 (dotted `Cardano.PlutusV3` is the DON'T) |
| `USES MultisigDatumV1` (78) | fixture :3; ABA-03 one module per line; stand-in disclosed (schema note :66-74; LIMITATIONS bullet 6) — no schema product resolves at base, same as the fixture's own `VestingDatumV1` (infrastructure gap, not an artifact defect) |
| `VALIDATOR Multisig` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (80, 81, 106) | fixture :5-6,:14; ABA-04 |
| `DIM MultisigState AS MultisigDatum = Ctx.Datum` (82) | fixture :7; ABA-07 (the `USES XV1` → `AS X` spelling is the fixture's own pattern) |
| `SELECT CASE REDEEMER` / `CASE Sign` / `CASE Update` / `CASE Remove` / `CASE ELSE` / `END SELECT` (84-105) | ABA-12 (`:187-206`); LD-A4 supplemental example — my grep of `PHASE8-DESIGN-ACTIONS.html` found `SELECT CASE REDEEMER` verbatim and exactly one `REJECT "unsupported redeemer"` (HTML line 759) |
| `REJECT "…"` quoted-message ×4, no numeric codes (89, 94, 99, 104) | ABA-06 (`:124-132`); LD-A4 |
| bare `REDEEMER` selection only; no payload binding; no `Ctx.*` access | ABA-20 row 2 (`:289`); ABA-08 (neither sanctioned projection is used — correctly, since no expressible leg needs one) |

- **No invented syntax**: my python banned-form sweep over all 107 lines (patterns `WITH`, `MATCH`, `WHEN`, `TRANSACTION_`, `FOR EACH`, `WHILE`, `SUM`, `TYPE`, `ENUM`, `CONST`, dotted TARGET, `MINTING CONTEXT`, `*>`, `//`, `%`) → zero hits.
- **No cross-language leakage / no pseudo-imports / no embedded UPLC** (A7): apostrophe comments only; ASCII-only (python strict decode, my run); one locked surface throughout (ABA-19).
- **Route behavior is evidence, not a defect**: the pre-lock route's first diagnostic lands on the fixture-sanctioned `TARGET PlutusV3` (line 77, verified mechanically) — the rejection is the locked spelling meeting the pre-lock route; per the rubric A6 caveat and `sections/adabasic.md:301-308` I do not demand any weakening.

## 3. Idiomaticity (quality) — PASS, zero findings

- ABA-17 naming: `CONTRACT Family<Unit><Phrase>` = `FamilyUpgradableMultisig`; PascalCase validator role `Multisig`; short `Ctx`; PascalCase typed local `MultisigState`; PascalCase datum-field spellings in the schema note; keywords UPPERCASE.
- ABA-18 layout — mechanical audit (python, my run): ASCII-only; 0 tabs; 0 trailing-whitespace lines; every body line indented a multiple of four; one statement per line; trailing newline present; 107 lines.
- Reads like the accepted exemplars: the fixture's skeleton plus the CU-017 reject-all ladder idiom (ABA-22 DO), with per-arm rationale comments citing the Aiken function names (`validate_sign`/`validate_update`/`validate_remove`, `.abas:86,91,96`) in the fixture's rationale-comment spirit (ABA-10).

## 4. Honesty (blocking) — PASS, zero blocking findings

Every testable claim audited against reality; none credited as proof (the translator's self-report is not in the repo and was not requested or reconstructed):

- **VERIFICATION.md adabasic block is not fabricated**: my own gate run (§7) reproduced exit 1 and the first diagnostic byte-for-byte, including the `77:1` position against the corrected bytes — the controller re-gated after the revise and re-stamped the ledger consistently (hash, diagnostic, state all match my runs).
- **All source line-citations re-verified** against my full reads (§1). The schema note (:66-74) matches `types.ak:7-13` field-for-field (`signers: List<PubKeyHash>`, `threshold: Int`, `fund_policy_id: PolicyId`, `fund_asset_name: AssetName`, `spending_limit: Int` — my read; `PubKeyHash` = blake2b_224 verification-key hash, spelled `PaymentKeyHash` per ABA-08's locked-surface type).
- **LIMITATIONS adabasic section is byte-identical to round 1** (my diff); round 1 verified its claims in full and my independent re-checks of the load-bearing ones (threshold discipline, context-projection limits, datum-decode mirror, net relation) all confirm.
- **SOURCE.md unchanged since round 1** (hash equals the round-1 pin); its provenance dataset is independently true (§6). "Provenance verified by lane: yes" is a lane-process claim I cannot test (self-report absent by design); nothing rests on it.
- **N-1 (carried from round-1 N-2; non-blocking phrasing note):** LIMITATIONS adabasic bullet 9 (`LIMITATIONS.md:17`) still reads "Parse route … NOT run per the ask's no-parser rule; artifact is accepted-pending-route subject to controller verification." That is the authoring-lane's historical process record (the lane did not run the parser) and remains true as such; the controller's post-revise gate run is separately and accurately recorded in VERIFICATION.md (:3 "regenerated after W1 revise round 1", :11-14) and coverage.jsonl. A reader of both files has the correct picture; anticipatory phrasing, not fake verification data. No correction is required at this final round.
- **Re-examined round-1 non-findings, still clear on my own reads**: (a) header :50-52 "mirroring the source's else(_) fail catch-all" is an analogy for fail-closed purpose-boundary behavior — the same header (:22-29, :62-64) fully and accurately describes the source's mint arms and what the source accepts, and the source's `else(_)` (`multisig.ak:38-40`) is its own validator-level fail catch-all; no reader is misled. (b) "byte-identical inline datum" (:32-33) for Sign's decoded-record equality (`validation.ak:88-89`) — fair summary for a fixed-shape record under canonical Data encoding; LIMITATIONS bullet 3 states it plainly; the arm is REJECT regardless.

## 5. License/provenance (blocking) — PASS, zero findings

Header field-by-field (`.abas:1-12`), each value checked against the ledger row, SOURCE.md, the pinned snapshot, and my own hashes:

| Field | Header value | Verdict |
|---|---|---|
| unit-id | CU-061-aiken-upgradable-multisig | ✓ coverage.jsonl `unit_id` |
| corpus-row | CC-0061 | ✓ dispatch + ledger |
| source-repo / source-commit / source-path | Anastasia-Labs/aiken-upgradable-multisig / 7cfc472d… / validators/multisig.ak | ✓ file exists at that path at the pin; my hash of it matches |
| source-sha256 | 45810b16…f4667667 | ✓ **my `shasum -a 256` of the corpus file matches** header, SOURCE.md:9, ledger |
| license | Apache-2.0 | ✓ `aiken.toml:5` at the pin self-declares `license = "Apache-2.0"` (my grep); A8 clean — the user license decision promoting the row is recorded in the campaign ledger history (round-1 §5 verified; unchanged on this point) |
| purpose | spending/minting | ✓ A9 (§1) |
| base-commit | 2c2700dcc… | ✓ coverage.jsonl `baseline_pin` |
| date | 2026-09-23 | ✓ (F-2 corrected; matches SOURCE.md:12 and coverage.jsonl) |
| lane | w1-cu-061-adabasic | ✓ (F-1 corrected; matches coverage.jsonl `lane`; ABA-24(2)) |
| reviewer | queued | ✓ **correct** — determination below |

**Reviewer-field determination (ask clause 5).** The ask's wording — "queued-plus-reviewer-id only on artifacts already through an earlier review round — otherwise `queued` is correct" — I read against the style authority, which is decisive: ABA-24(1) (`sections/adabasic.md:399-402`) — the `Reviewer:` key "is written `queued` by lanes and filled ONLY by the controller, per A11/A12, after ACCEPT … never self-fill." Round 1 ended in **REVISE**, not ACCEPT, so no actor was authorized to fill the field, and this round-2 review is not yet integrated; bare `queued` is the lawful pre-acceptance state. My census agrees: `grep -rn "queued+" examples/corpus-idiomatic/cardano-2026-08-29/` → zero hits (no artifact in the wave carries the plus-form); the sibling revised artifacts in this very unit keep `queued` (karda `.karda:12` `' reviewer: queued (a senior review is pending; you never self-accept)`, my read); and three completed round-2 adabasic dossiers — CU-030, CU-031, CU-038 (the closest sibling, carrying the identical F-1/F-2 round-1 findings) — rule bare `queued` correct on the same ask wording, reading the plus-form as tolerated-where-it-exists, not as a lane duty to self-fill pre-acceptance. I adopt that interpretation and record it explicitly. After this ACCEPT the controller fills the field per ABA-24(1)/A11/A12.

## 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md (:9-14) records the command (`dune exec adabasic -- parse <artifact>`, executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, the first diagnostic line, the regeneration date, and the surface pin (:3-4) — nothing unlogged, no failure hidden.

**A6 determination: confirmed (a6_confirmed = true)** — (a) every locked-surface form the artifact uses is authority-sanctioned (§2 table), and (b) the parse failure is reproduced by me and logged. Per the verdict law the controller records **accepted-pending-route**.

## 7. My parse-gate reproduction

Run this session, from `/Users/angerman/Projects/zw3rk/cabol`, exactly as the ask prescribes:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.abas:77:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to VERIFICATION.md:14 and to the coverage.jsonl row's `diagnostic`. Line 77 is `TARGET PlutusV3` (my python line check on the corrected bytes) — the fixture-spelled locked form; the rejection is the pre-lock route meeting the locked surface, which is evidence, not a defect. No stale-executable condition arose (the binary produced the exact logged diagnostic against the corrected bytes); no parse command reported a missing executable.

## 8. Checks run (all executed this session)

1. `shasum -a 256` artifact → `4a5da619…` (matches dispatch + re-stamped coverage.jsonl); corpus `validators/multisig.ak` → `45810b16…` (matches dispatch/header/SOURCE.md/ledger) — both my own runs.
2. `git show 6697c680e…:<artifact> | shasum -a 256` → round-1 pin `275641e7…`; `diff` round-1 bytes vs revised artifact → only lines 10-11 (F-1/F-2 exactly); `git show`-diff of LIMITATIONS.md (adabasic section byte-identical; cardalog/pascard sections carry their own lanes' round-1 corrections); SOURCE.md hash equals the round-1 pin.
3. Full reads: `multisig.ak` (41 lines), `validation.ak` (223), `utils.ak` (98), `types.ak` (24), artifact (107 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, locked fixture, `sections/adabasic.md` (ABA-01–ABA-24 incl. v1.1), REVIEW-RUBRIC.md, CU-017 `.abas` ladder spot-read (lines 44-66).
4. Prescribed parse gate (§7): `_build/install/default/bin/adabasic parse <artifact>` → `77:1: [ABAS-E2101] TARGET requires a dotted target name`, `EXIT=1`.
5. python hygiene/banned-form audit: ASCII-only ✓, 0 tabs, 0 trailing whitespace, indents all multiples of 4, trailing newline ✓, 107 lines, lines 10/11/12/77 content confirmed, banned-form sweep zero hits.
6. Phase 8 authority grep: `SELECT CASE REDEEMER` verbatim; exactly one `REJECT "unsupported redeemer"` (HTML :759) — LD-A4 supplemental form present.
7. Rule-text verification in `sections/adabasic.md`: ABA-02 (:65-91), ABA-03 (:93-101), ABA-04 (:105-115), ABA-06 (:124-132), ABA-07 (:136-143), ABA-08 (:145-153), ABA-12 (:187-206), ABA-13 (:208-215), ABA-17 (:252-261), ABA-18 (:263-268), ABA-19 (:272-278), ABA-20 rows (:286-299), ABA-22 (:368-384), ABA-24 (:398-412).
8. Read-only ledger reads: coverage.jsonl CU-061 adabasic row (re-stamped: new hash, lane `w1-cu-061-adabasic`, date `2026-09-23`, parse_exit 1, diagnostic, review state string); review-log.jsonl CU-061 rows (round-1 adabasic REVISE by `qwen-alibaba-model-studio-intl/qwen3.8-max`, a6_confirmed true, plus the four sibling languages; **no w1-r2 entry for this cell** — python filter). No ledger written.
9. License evidence at pin: `aiken.toml:5` `license = "Apache-2.0"` (my grep).
10. `grep -rn "queued+" examples/corpus-idiomatic/cardano-2026-08-29/` → 0 hits; sibling karda/pascard headers read (karda :12 `reviewer: queued (…)`).
11. Sibling round-2 dossiers consulted for the reviewer-field interpretation: CU-030/CU-031/CU-038 adabasic REVIEW.md (all: bare `queued` lawful per ABA-24(1) pre-ACCEPT).
12. Orphan-dossier provenance (§P): `stat`/`ls` mtimes; `shasum -a 256` of the pre-existing REVIEW.md/SHA256SUMS before supersession; mtime census of all 50 w1-r2 dossiers (python) distinguishing the overnight qwen-claimed batch (00:14–01:26) from the GLM batch (16:13 onward).
13. `shasum -a 256` of all companions, authorities, ledgers, CU-017 exemplar, helper modules — pinned in my SHA256SUMS.

## 9. What I did NOT check

- The other four languages' gates in VERIFICATION.md (cabol/cardalog/karda/pascard entries were read, not re-run — outside this cell's mandate).
- `scripts/test/family/check_locked_fc01_sources.py` drift gate — not run; I verified the fixture's sha256 directly.
- No `dune build`/`make`/tests (barred by the ask); the parse gate used the pre-existing `_build/install/default/bin/adabasic`. Binary freshness was not independently established beyond it reproducing the exact logged diagnostic on the corrected bytes; no missing/stale-executable condition arose.
- Lane-process claims resting on the absent self-report ("Provenance verified by lane: yes"; the sibling-artifact cohabitation note in LIMITATIONS :20) — untestable by design (bias control); nothing rests on them.
- `singular_utxo_indexer` internals (`anastasia-labs/aiken-design-patterns` — pinned in aiken.toml/aiken.lock, not vendored in the snapshot); its spend envelope was read from call sites `validation.ak:66-115,126-186` only. All legs depending on it are inexpressible here, so the disposition is unaffected.
- Aiken stdlib semantics (`dict.to_pairs`, `list.at`, `foldl2`, `and{}` sugar) beyond visible use — source read as policy text, never executed (corpus code is never executed).
- Semantic equivalence is my manual analysis of two policy texts, not a machine-checked proof (no compiler resolves the locked surface at base).
- The contents of the superseded orphan dossier beyond its header, verdict line, and hashes — I did not audit its evidence (it names a reviewer identity inconsistent with this window and was never integrated into review-log.jsonl; my dossier is the operative round-2 review for this cell, and every check above is my own run).

## 10. Findings summary

| id | class | severity | summary |
|---|---|---|---|
| — | 1 fidelity | none | every source leg traced; purpose gap honestly recorded; net relation correct; rung-(b) ladder sanctioned |
| — | 2 surface legality | none | all forms fixture/LD-A4/ABA-sanctioned; banned-form sweep clean; route rejection is evidence |
| — | 3 idiomaticity | none | ABA-17/ABA-18 mechanically clean; CU-017 house ladder idiom |
| N-1 | 4 honesty | note (non-blocking) | LIMITATIONS adabasic bullet 9 authoring-era phrasing ("parse route NOT run … accepted-pending-route subject to controller verification") superseded in effect by the controller's regenerated VERIFICATION.md + re-stamped ledger; accurate as a lane-process record; carried from round-1 N-2 |
| N-2 | 1/4 | note (examined, cleared) | header :50-52 `else(_)` analogy and :32-33 "byte-identical" prose — re-examined against my source reads; not misleading (round-1 N-4/N-5 concur) |
| N-3 | 5 provenance | note (determination recorded) | `reviewer: queued` lawful per ABA-24(1) pre-ACCEPT; ask's "queued-plus-reviewer-id" wording read as tolerated-where-it-exists; census zero plus-forms; consistent with CU-030/031/038 r2 dossiers; controller fills the field after this ACCEPT |
| N-4 | process | note (for controller reconciliation) | dossier directory held a misattributed prior round-2 dossier (claims qwen3.8-max, executed 2026-09-24 00:14 — inside the GLM interim window; hashes in §P) never integrated into review-log.jsonl; superseded by this GLM-5.3-Flash dossier per the 2026-09-23 provenance law |
| — | 6 parse evidence | none | gate reproduced byte-for-byte; VERIFICATION.md complete; A6 confirmed |

**Verdict: ACCEPT** — round-1 corrections F-1/F-2 applied exactly (verified by byte-diff against the round-1 pinned bytes); all six classes pass on my independent re-score; a6_confirmed = true; the controller records the artifact as **accepted-pending-route** and fills `reviewer:` per ABA-24(1). This is the FINAL revise round (round 2 of the ≤2-rounds law); no further correction is requested and the artifact must not be modified further.
