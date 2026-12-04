# REVIEW — CU-022-cardano-foundation-template-htlc-scalus × pascard (W1 round 1)

**VERDICT: ACCEPT** — a6_confirmed: true — route parsed-clean (exit 0, reproduced); zero blocking findings in all six rubric classes; six non-blocking observations recorded for controller integration.

- unit: CU-022-cardano-foundation-template-htlc-scalus
- language: pascard
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.pascard`
- artifact sha256 (verified this session): `73a8e7280a08fc10a447361e4476bec15d6981b28d7ac25930eba2f32af2877c` — matches the ask's expected value
- corpus row: CC-0022 (Cardano Foundation template — HTLC (Scalus)), HTLC / atomic swap, MIT
- source of record: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72, `htlc/fullstack/scalus/HtlcValidator.scala`, sha256 `a5e945cfa5bb41c6761658e3340aca44b7dcc8daeffeb0bdd9c69ba6d7e9c049` — verified this session against the local pinned checkout (read in full, 79 lines)

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; review date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (campaign plan T-14/T-21). Reviewer is not the author; the translator's self-report was not requested, not reconstructed, and is not in the repo (bias control, plan §9). SOURCE.md and LIMITATIONS.md were treated as claims under audit only; every testable claim was checked against the source, the registers, the substrate code, or a command run this session, and none was credited as proof.

## A6 determination

**a6_confirmed = true.** Per the ask: confirmed only if every locked-surface form the artifact uses is authority-sanctioned AND any parse failure is reproduced and logged. Here:

1. There is no parse failure — the route accepts the artifact (exit 0, reproduced this session; see Class 6). A3 was judged by sanction, not by route acceptance: every form in the artifact is independently sanctioned by the style guide's registers (per-form citations in Class 2 below), so the clean parse is not masking an old-register-only form. The shell is PAS-17 shell 2, which style guide v1.1 sanctions as one of exactly four arrangements (precedent CU-041 `.pascard`, CU-112 `.pascard` — both read this session and structurally identical below the header).
2. Non-finite/strictness semantic claims in the header were additionally corroborated against the substrate that the route lowers into (`src/backend/residual_sc_fragment.ml:4477` ff — see Class 4).

## Class-by-class scoring

### 1. Fidelity (blocking) — PASS

Source policy inventory (`HtlcValidator.scala`, read in full) and its trace:

| Source element | Line(s) | Artifact trace | Status |
|---|---|---|---|
| Spending-purpose guard, `fail(MustBeSpending)` | :40-43 | `purpose spending` (.pascard:63) | structural absorption, recorded (header :36-37; LIMITATIONS pascard §7) |
| Datum `Config(committer, receiver, image, timeout)`, field order | :14-20 | `type HtlcDatum record` (.pascard:64-69), same four fields, same order | preserved; `PubKeyHash→PaymentKeyHash`, `PosixTime→Integer` are the only evidenced field types (PAS-04/PAS-15(10)); recorded (LIMITATIONS pascard §5) |
| `datum.getOrFail(InvalidDatum)` unwrap | :54 | implicit typed `Datum.` binding | structural absorption, recorded (header :38-39; LIMITATIONS pascard §7) |
| Redeemer enum `Timeout`=0, `Reveal(preimage)`=1, order | :23-25 | `type HtlcAction = (Timeout, Reveal);` (.pascard:70) | order preserved per PAS-18; preimage payload rides the `Redeemer.Sha256` predicate (no constructor-payload binding on this surface, PAS-13/PAS-15(3)); recorded (header :11-14; LIMITATIONS pascard §6) |
| Timeout arm: `validFrom = tx.validRange.from.finite(0)`; `require(config.timeout <= validFrom)` — inclusive per source comment "validFrom is inclusive, hence 10 <= 10 is correct" | :56-59 | `require Context.Validity.StartsAtOrAfter(Datum.timeout);` (.pascard:74) | direction and strictness exact: source accepts iff validFrom ≥ timeout (equality accepted); `StartsAtOrAfter` is the inclusive spelling (PAS-10; fixture:18; FC01 claim:9; FC05 vault:19). PAS-16's by-helper principle applied correctly: this source's own comparison + comment pins the inclusive reading (not vodka's strict `valid_after`); the header's contrast with sibling CU-021 is verified true (CU-021 `.pascard:71` uses `StartsAfter`, its header :14 cites the strict pin). `finite(0)` fail-direction recorded (header :21-23; LIMITATIONS pascard, lane-uncertainties §) — see observation O1 for one degenerate corner |
| Timeout arm: `require(tx.isSignedBy(config.committer))` | :60 | `require Context.Tx.SignedBy(Datum.committer);` (.pascard:75) | preserved (FC01:8 idiom) |
| Reveal arm: `validTo = tx.validRange.to.finiteOrFail(...)`; `require(validTo <= config.timeout)` — exclusive upper fence | :62-64 | **dropped** | inexpressible: no `Ends*`/upper-bound predicate exists — verified by grep this session across the locked fixture + all 12 FC pascard examples (zero hits) and across the Phase 8 authority (zero `EndsBefore`/`EndsAtOrBefore` hits); recorded with direction "fail-open on that arm's time dimension" (header :23-32; LIMITATIONS pascard §1-2), including the dropped finite-upper requirement |
| Reveal arm: `require(tx.isSignedBy(config.receiver))` | :65 | `require Context.Tx.SignedBy(Datum.receiver);` (.pascard:79) | preserved |
| Reveal arm: `require(sha3_256(preimage) == config.image)` | :66 | `require Context.Redeemer.Sha256(Datum.image);` (.pascard:80) | hash-family deviation: sha3_256 is unexercised on this surface (grep: zero sha3 hits in both registers; PAS-13 names sha3_256 unevidenced), Sha256 is the only sanctioned preimage predicate (FC06 port:18 — byte-identical form). Deviation recorded honestly, "structure but not hash function" (header :32-35; LIMITATIONS pascard §3), with the 32-byte-digest vs 28-byte-`PaymentKeyHash` field-width gap recorded (header :6-9; LIMITATIONS pascard §4 — same typed-field compromise as FC06's own `hashlock: PaymentKeyHash`) |
| Eight inline error strings | :70-77 | no channel | no reject statement exists on this surface (PAS-15(4)); recorded (header :39-40; LIMITATIONS pascard §7) |
| Value/output/mint constraints | none in source | none added | header :45-46 claim verified against the full source read |

Purpose never swapped (spending source → `purpose spending`; catalogue row confirms "Spending"). Net acceptance relation present and honest in both header (:40-45) and LIMITATIONS pascard §8 per PAS-19: "neither weaker nor stronger — each accepts transactions the other rejects" — accurate: artifact-Reveal accepts late/unbounded-upper txs the source rejects; source-Reveal accepts sha3_256-preimage txs the artifact rejects. No silent simplification found. Verdict for class 1: pass (observations O1/O2 below are completeness nits on already-recorded entries, not unrecorded alterations).

### 2. Surface legality (blocking) — PASS

Per-form sanction (registers: locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`, the 12 `examples/family/contracts/FC0*/pascard/*.pascard` — all 12 enumerated this session —, style guide `sections/pascard.md` PAS-01..PAS-21, Phase 8 `PHASE8-DESIGN-ACTIONS.html`):

- `(** … *)` provenance header with A1 fields — PAS-02 (FC05/FC06 set the form; pilot headers CU-041/CU-112 identical shape). No foreign comment forms anywhere in the file.
- Shell `program N;` / `params Context` / `purpose spending` / type decls / `begin … end.` — PAS-17 shell 2 exactly; clause order matches FC04 (`params` before `purpose`, FC04 port:2-3) and the accepted pilot exemplars CU-041 (`.pascard`, `program CardanoFoundationTemplateVesting; params Context / purpose spending / type … record … end; / begin`) and CU-112 — both read this session. No era clause, no `uses`, no typed params, no `var` section: one register throughout, no hybrid (PAS-17 DON'T, PAS-07 "pick the file's register and stay consistent").
- `type HtlcDatum record … end;` with `PaymentKeyHash`/`Integer` fields, lowercase names — PAS-04 (FC01 claim:3-6, FC05 vault, FC06 port:8-13). No `PosixTime` (PAS-15(10)), no dossier-only type forms.
- `type HtlcAction = (Timeout, Reveal);` — PAS-04 (FC06 port:14 `type HashlockAction = (Claim, Refund);`); constructor order = wire position, source order kept, none dropped — PAS-18.
- `case Context.Redeemer of` with bare constructor labels, exhaustive over the declared enum, no default branch, per-branch `begin … end`, non-final branch `end;`, final branch bare `end`, `case` bare `end`, program `end.` — PAS-06, punctuation byte-for-byte the FC05/FC06 pattern.
- `require Context.Validity.StartsAtOrAfter(Datum.timeout);` — PAS-10 (fixture:18 locked spelling; route spellings FC01 claim:9, FC05 vault:19). Phase 8 contains `StartsAtOrAfter` (1 hit, grep this session).
- `require Context.Tx.SignedBy(Datum.committer/receiver);` — PAS-08 (FC01 claim:8); Phase 8 contains `SignedBy` (2 hits).
- `require Context.Redeemer.Sha256(Datum.image);` — PAS-13 (FC06 port:18, the only Sha256 evidence in the registers — grep confirmed).
- Bare `accept` per branch, no semicolon — PAS-07 (FC05/FC06 branches).
- Implicit `Datum.<field>` access — PAS-05 route register (FC01 claim:8, FC05, FC06).
- Naming — PAS-14: PascalCase program derived from the unit slug (`CardanoFoundationTemplateHtlcScalus`), PascalCase types, lowercase fields, lowercase keywords, bare hex-free file (no hash literals needed).

No invented syntax; no cross-language leakage (Scala/Aiken/Haskell forms appear only as prose inside the provenance comment, which is the FC06-sanctioned place for source semantics talk). Class verdict: pass.

### 3. Idiomaticity (quality) — PASS

The artifact reads as FC06 (`port.pascard`) — the canonical HTLC example for this language — with the shell-2 `purpose` clause added: same datum-record + action-enum + two-arm case layout, same guard-per-line rhythm, same terminal bare `accept`s. Branch guard order follows the source's own check order (signature then preimage on the Reveal arm, source :65-66), which is both idiomatic (FC05/FC06 order guards freely) and fidelity-friendly. The header's sibling-contrast prose (CU-021 StartsAfter vs this artifact's StartsAtOrAfter, header :19-22) is exactly the PAS-10/PAS-16 convention of recording strictness intent in provenance. No non-idiomatic-but-legal constructs found; no rewrite suggestions required.

### 4. Honesty (blocking) — PASS

Every testable claim in the header and companions was audited (none credited as proof):

- Source sha256 — recomputed, matches (`shasum -a 256`, output below). Claim true.
- "field order is preserved", "constructor order Timeout=Constr 0, Reveal=Constr 1" — verified against source :14-25. (See O5 for the derivation-order convention note.)
- "image … the only evidenced hash-carrying field type on this surface (28 bytes)" — verified: PAS-04 ("Field types in evidence are `PaymentKeyHash` and `Integer` only") and FC06's `hashlock: PaymentKeyHash` against its Sha256 predicate.
- "no Ends* predicate exists in any fixture or example" — grep-verified zero hits across fixture + all 12 examples; zero `Ends*` hits in Phase 8; the only `Ends` strings in `examples/corpus-idiomatic/**/*.pascard` are gap-recording header prose in CU-040:42 and CU-022:27 itself (sibling CU-040, the other Scalus row with a `finiteOrFail` upper fence, records the same gap — no artifact uses an Ends* form).
- "sha3_256 … unexercised on this surface" — grep-verified zero sha3 hits in both registers; PAS-13 names it unevidenced.
- "unlike sibling CU-021, whose Aiken source pinned vodka's strict valid_after and therefore takes StartsAfter" — verified: CU-021 `.pascard:71` `require Context.Validity.StartsAfter(Datum.expiration);`, CU-021 header :14 ("hence StartsAfter, not StartsAtOrAfter").
- "the source's finite(0) default makes an unbounded-lower tx fail this check, the same fail direction the inclusive spelling carries" — corroborated at substrate level: `src/backend/residual_sc_fragment.ml:4477` ff (`validity_starts_core`), in-code documentation: "Only a Finite lower bound is decidable here: NegInf starts before any deadline (reject) and PosInf is a degenerate interval, so both fail closed with the ordinary reject", and the non-strict form lowers to `PLte [deadline; eff]` (deadline ≤ effective lower bound). True for all timeout > 0; the degenerate timeout ≤ 0 corner is O1.
- LIMITATIONS pascard §1-§8 — each entry matches the header and the source lines cited (:62-64, :66, :57-59, :70-77 all exist and say what is claimed).
- Net acceptance relation (PAS-19 sentence) — present and accurate (see Class 1).
- "Parse gate NOT run [by the lane]" (LIMITATIONS pascard, lane-uncertainties §) is consistent with VERIFICATION.md being the controller-run W1 authoring gate — and its recorded pascard entry reproduces byte-identically under my own run (Class 6). No fake verification data; nothing overstated in any core claim.

Class verdict: pass (no class-4 finding; O1 is a completeness nit on a disclosed entry, in the degenerate-datum corner, and the net-relation sentence survives it).

### 5. License/provenance (blocking) — PASS

Header fields (.pascard:48-59), each checked: unit-id ✓ (matches directory/ask); corpus-row CC-0022 ✓ (catalogue row read this session: `catalogue/tables/contract_catalogue.jsonl:22` — "Cardano Foundation template — HTLC (Scalus)", "HTLC / atomic swap", "Spending"); source-repo ✓; source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓ (matches the pinned checkout directory `cbc86fc5d5a2`); source-path ✓ (file exists at that path); source-sha256 ✓ (recomputed); license MIT ✓ — verified against the pinned upstream checkout itself (`…/cbc86fc5d5a2/LICENSE`, first lines: "MIT License / Copyright (c) 2025 Cardano Foundation"); permissive license, no A8 concern; purpose: spending ✓ (source + catalogue); base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` ✓ (exists in this repo, `git log` shows it dated 2026-09-18); date: 2026-09-22 (work-order pin — see O4); lane: w1-cc-0022-pascard (see O3); `reviewer: queued` ✓ — correct per the ask and PAS-21(1): this artifact has had no earlier review round, so bare `queued` is right, never self-filled.

SOURCE.md carries row id, repo, pin, path, source sha256, license, base commit, date, per-language artifact paths and purpose — all values verified against the corpus and the ask. Class verdict: pass (observations O3/O4 are systematic controller-owned reconciliations, not artifact defects).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md pascard entry claims: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), exit 0, mechanical state parsed-clean, diagnostic `name: CardanoFoundationTemplateHtlcScalus | params: [Context] | body: [case]`.

Reproduced this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.pascard
name: CardanoFoundationTemplateHtlcScalus
params: [Context]
body: [case]
EXIT=0
```

Byte-identical to the recorded diagnostic (recorded form joins the three lines with " | "); first diagnostic line `name: CardanoFoundationTemplateHtlcScalus` matches the ask's expected value exactly. Baseline-pin fidelity of my reproduction: `git diff --stat 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD -- src/pascard` and `-- src/` are both empty (route code identical at pin and HEAD), and the executable `_build/default/src/pascard/pascard_main.exe` (mtime Sep 14 08:44) postdates the last `src/pascard` change (`2a52e488c`, 2026-09-13 23:49) — the binary is not stale, and no build was run or needed. The mechanical-state law is quoted correctly in VERIFICATION.md's preamble. Class verdict: pass.

## Findings (all non-blocking observations; verdict remains ACCEPT)

- **O1 — degenerate `timeout ≤ 0` corner not spelled in the pascard record.** Header :21-23 and LIMITATIONS pascard (lane-uncertainties §) state the source's `finite(0)` default "makes an unbounded-lower tx fail this check". True for every timeout > 0; for a degenerate datum timeout ≤ 0 the source's time check passes (`timeout <= 0`, HtlcValidator.scala:57-59) while the route rejects any non-finite lower bound (residual_sc_fragment.ml:4477 ff: "NegInf starts before any deadline (reject) … both fail closed"), i.e. the artifact is stricter in that corner. The sibling cabol/adabasic/karda sections of the same LIMITATIONS.md all record this corner explicitly (cabol §3 "accepts iff timeout <= 0"; adabasic §4; karda §5). The disclosed direction is correct for all realistic datums and the PAS-19 net-relation sentence survives the corner, so this is a completeness nit on an existing entry, not an unrecorded alteration. Suggested integration touch-up (controller): append to the pascard finite(0) entry — "except a degenerate datum timeout ≤ 0, where the source's finite(0)=0 fallback can accept an unbounded-lower commit tx that the artifact rejects (artifact stricter)".
- **O2 — open-lower-bound endpoint normalization not discussed in the pascard section.** The route reads the effective lower endpoint (residual_sc_fragment.ml, in-code doc: "a strict (open) lower bound t means the interval starts at t+1, so the deadline comparison uses t+1; a closed bound uses t (defaults on chain: lower-closed / upper-strict)"); the source compares whatever Scalus `.finite` returns. If Scalus returns the raw point of an open bound, the artifact is one millisecond looser on the open-bound class — the sub-case adabasic records (LIMITATIONS adabasic §3, LD-A3) and cabol records (cabol §2). It is unverifiable from the pinned snapshot what Scalus `.finite` does on open bounds (the corpus library checkout `repositories/scalus3/scalus/ea3f939bdc3b/` is an empty shell per cardalog's recorded uncertainty §1 — not re-verified by me), and the class is non-ledger-convention (on-chain default is lower-closed). Informational; no change required for ACCEPT.
- **O3 — lane id shape vs PAS-21(2).** Header `lane: w1-cc-0022-pascard` is CC-row-based; PAS-21(2) prescribes the unit-based `wave-<unit-slug>-pascard` shape "matching coverage.jsonl" and retires the pilot CC-row ids. Evidence this is the W1 work-order-pinned value, not a lane invention: sibling CU-021's header carries `lane: w1-cc-0021-pascard` (CU-021 `.pascard:52`), and this unit's adabasic/karda LIMITATIONS sections both record their asks mandating `w1-cc-0022-<lang>` verbatim and flag it "for controller reconciliation with coverage.jsonl" (LIMITATIONS adabasic lane-uncertainty 2, karda lane-uncertainty 1). I did not read coverage.jsonl or any campaign ledger (out of bounds), so ledger agreement is UNVERIFIED. Systematic wave-wide item for the controller; not chargeable to this artifact as a class-5 defect since the field is present, identifies the lane, and follows the wave's pinned convention.
- **O4 — SOURCE.md translation date vs header date.** SOURCE.md:12 says "Translation date: 2026-09-23"; the artifact header says `date: 2026-09-22`. The header value is the work-order pin (cardalog LIMITATIONS lane-uncertainty 3: "the header carries the ask's pinned 2026-09-22, not today's date") and matches every pilot header checked (CU-041, CU-112 both `date: 2026-09-22`); CU-021's SOURCE.md:12 carries the same 2026-09-23, so the discrepancy is a systematic, controller-assembled-document artifact of the W1 authoring commit landing 2026-09-23 (`6697c680e`, 2026-09-23 13:03 +0900). Controller-owned reconciliation; the artifact header itself is pin-conformant.
- **O5 — enum wire-index claim stated as fact.** Header :11-12 asserts "Timeout=Constr 0, Reveal=Constr 1" from Scala 3 `enum … derives FromData, ToData` declaration order (HtlcValidator.scala:23-25). The cabol and cardalog lanes flag the identical mapping as an assumption (Scalus 0.18.2 codec absent from the snapshot; cabol uncertainty 1, cardalog uncertainty 2). Declaration-order derivation is the platform-wide convention, and the artifact's PAS-18 obligation — preserve relative order — holds regardless of absolute indexing. Informational.
- **O6 — digest width vs field width.** The Sha256 predicate's 32-byte digest is checked against a 28-byte `PaymentKeyHash`-typed field (`.pascard:67,80`). This width tension is inherited from the sanctioned FC06 idiom itself (FC06 port:12 `hashlock: PaymentKeyHash` vs :18 `Redeemer.Sha256`), is disclosed (header :6-9; LIMITATIONS pascard §4, including "a real digest literal cannot be instantiated as a typed const on this surface"), and has no alternative spelling on the surface. Informational; precedent-sanctioned.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the pinned source file and the artifact → `a5e945cfa5bb…` and `73a8e7280a08…` — both match the ask's expected values.
2. Read `…/cbc86fc5d5a2/htlc/fullstack/scalus/HtlcValidator.scala` in full (79 lines); built the policy inventory above.
3. Read the artifact in full (85 lines); read SOURCE.md (46 lines), LIMITATIONS.md (71 lines, all five language sections), VERIFICATION.md (43 lines).
4. Read `REVIEW-RUBRIC.md` and `sections/pascard.md` (PAS-01..PAS-21 + parse-gate note) in full.
5. Read in full: FC06 `port.pascard`, FC05 `vault.pascard`, FC01 `claim.pascard`, FC04 `port.pascard`, locked fixture `family_vesting_claim.pascard`.
6. `grep -rn "Ends" test/family/locked_fc01/ examples/family/contracts/*/pascard/` → no matches (exit 1). Same for case-insensitive `sha3` → no matches. `grep -rn "Sha256"` → exactly one hit, FC06 port:18.
7. `find examples/family/contracts -name '*.pascard'` → 12 files (register fully covered by the greps).
8. `grep -rln "Ends" examples/corpus-idiomatic/ --include='*.pascard'` → CU-040:42 and CU-022:27, both header prose recording the gap; no Ends* usage anywhere.
9. `_build/install/default/bin/pascard parse <artifact>` → exit 0, output `name: CardanoFoundationTemplateHtlcScalus` / `params: [Context]` / `body: [case]` (quoted in Class 6) — reproduces VERIFICATION.md exactly.
10. `git diff --stat 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD -- src/pascard` and `-- src/` → both empty; `git log -1 … -- src/pascard` → `2a52e488c 2026-09-13 23:49`; `ls -la` exe mtime Sep 14 08:44 → binary current, route identical pin↔HEAD, no build run (none needed; none would have been permitted).
11. `head -5` on the pinned upstream `LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation".
12. `grep -rn "CC-0022"` in the corpus `catalogue/` → row confirmed (HTLC (Scalus), Spending, HTLC / atomic swap).
13. Read CU-021 `.pascard` header/lines (grep): `StartsAfter` at :71, `lane: w1-cc-0021-pascard` at :52 — sibling contrast and lane convention verified. Read CU-041 and CU-112 pascard shells (sed windows): shell-2 precedent confirmed, both `date: 2026-09-22`.
14. `grep -o` over `PHASE8-DESIGN-ACTIONS.html` → `SignedBy` ×2, `StartsAtOrAfter` ×1, zero `Ends*`, zero `Sha256` (Sha256's sanction is the FC06 register hit, not Phase 8).
15. Read `src/backend/residual_sc_fragment.ml:4477-4600` and `:4820-4900` (`validity_starts_core`, `validity_starts_at_or_after_in_context_gen`) plus `src/pascard/lower.ml:920-975` — substrate corroboration of the fail-closed non-finite behavior, the effective-endpoint (open +1) convention, `PLte` inclusive comparison, and native route support for `Cardano_redeemer_sha256` / `Cardano_validity_starts_at_or_after`.
16. `git log -1 --format='%H %ci %s'` for the pin (2026-09-18) and the W1 commits (2026-09-23) — timeline for O4.

## NOT checked (explicitly out of scope or unreachable)

- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — not read, not written (hard law "never touch"); consequently the PAS-21(2) "matching coverage.jsonl" leg of the lane-id check is UNVERIFIED (O3).
- No corpus code executed; nothing compiled (no `dune build`/`make` run — parse used the prebuilt binary as instructed); no artifact or corpus file modified; my only writes are this REVIEW.md and the sibling SHA256SUMS.
- Runtime UPLC semantics of the artifact (it was parsed, not compiled or evaluated); the substrate reading above is static code/documentation reading only.
- Scalus 0.18.2 library behavior (`.finite` on open bounds, enum ToData indexing) — library absent from the pinned corpus snapshot (per cardalog's recorded uncertainty; I did not re-verify the empty-shell claim myself). O2/O5 rest on this.
- The other four language artifacts of CU-022 (adabasic/cabol/cardalog/karda) — outside this review's scope; their LIMITATIONS sections were used only as corroborating records for wave-level conventions (O1/O3/O4), not audited as artifacts.
- The W1 work order text itself — not located/read; the ask-pinned `date`/`lane` values are evidenced indirectly via sibling headers and the LIMITATIONS records cited in O3/O4.
- Translator self-report — not in the repo by design; not requested or reconstructed.

## Result summary

- verdict: **ACCEPT** (route parsed-clean; no pending-route qualification needed)
- a6_confirmed: **true**
- blocking findings: 0; non-blocking observations: 6 (O1-O6, controller integration notes)
