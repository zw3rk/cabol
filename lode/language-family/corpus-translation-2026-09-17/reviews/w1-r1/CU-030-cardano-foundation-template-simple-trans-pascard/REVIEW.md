# Senior review (W1 round 1) — CU-030-cardano-foundation-template-simple-trans × pascard

**VERDICT: REVISE** — one blocking finding (F-1): the recorded net acceptance
relation ("strictly weaker … accepts a superset") and the "wire ABI preserved"
claim are false under the route's exact-arity redeemer decode, which I confirmed
both from the compiler source and from the compiled UPLC of this very artifact.
The artifact BODY is the correct expressible subset and needs no change; the
correction is record-only (exact corrections in §8). **a6_confirmed: true** —
every surface form is route-register-sanctioned (A3 by sanction) and the parse
gate is reproduced (exit 0, `parsed-clean`); there is no parse failure to log.
Two non-blocking controller reconciliation items (F-2, F-3) and two advisories
(F-4, F-5) do not gate the verdict.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.pascard` — 63 lines, sha256 `8659ffd0c649c6daaa1ea414e03d9e2a7dbba607f70bf98c4f0396f8ec3f530d` (my `shasum -a 256` run, §7 check 1) = the hash the ask names = `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-030 pascard row `artifact_sha256`. Re-hashed after the review: unchanged.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-transfer/fullstack/scalus/SimpleTransferValidator.scala` — sha256 `69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc` (my run, §7 check 2) = SOURCE.md:9 = artifact header:35 = units.jsonl `source_sha256`. Read IN FULL (100 lines).
- **Companions audited (claims only, none credited as proof):** `SOURCE.md` (46 lines), `LIMITATIONS.md` (79 lines), `VERIFICATION.md` (42 lines), same directory, all read in full this session.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context; identity date pinned by the ask: 2026-09-22 (host clock at execution: 2026-09-23); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified ancestor of HEAD `6697c680e` via `git merge-base --is-ancestor`); W1 review round 1 (campaign plan T-14/T-21).
- Reviewer is not the author (plan I-6/L-5). The translator's self-report is not in the repo and was not requested or reconstructed (bias control, plan §9); SOURCE.md/LIMITATIONS.md were treated as claims and audited against source, style authorities, ledgers, and the toolchain.
- Writes: ONLY this dossier directory (`…/reviews/w1-r1/CU-030-cardano-foundation-template-simple-trans-pascard/`: `REVIEW.md`, `SHA256SUMS`). No campaign ledger, `src/`, `test/`, `examples/`, `Makefile`, migration dossier, or artifact file was created, modified, or staged. Corpus read and hashed only, never executed. No `dune build`, no `make`. One ephemeral stderr capture went to `/tmp/cu030_compile_stderr.txt` (outside the repo) and was deleted; all other extra runs were pipe-only.

## 1. Class 1 — Fidelity (blocking): PASS on the body, one false recorded consequence → F-1

Source policy inventory (my line numbers from the full read of `SimpleTransferValidator.scala`) and where each element lands:

| Source element (scala line) | Disposition in artifact | Record |
|---|---|---|
| `spend` validator, spending purpose (:42-47) | `purpose spending` (:45), header `purpose: spending` (:37) — preserved, never swapped | SOURCE.md:44 cites :42-47 — verified |
| Datum present + well-formed: `datum.getOrFail("Datum not found")`, `.to[Parties]` (:48-49) | Preserved: implicit `Datum.owner`/`Datum.recipient` reads (:54,:58); compiled route guards Maybe-Just + Constr 0 + arity 2 (empirical, §3) | header:4-7 — verified true |
| `Parties(owner: PubKeyHash, recipient: PubKeyHash)` = Constr 0, 2 fields (:12-16) | `type PartiesDatum record owner: PaymentKeyHash; recipient: PaymentKeyHash; end;` (:46-49) | header:4-5 ✓ |
| Redeemer `enum Action: Deposit(amount: Value)=0, Withdraw(amount: Value)=1` (:19-21) | `type TransferAction = (Deposit, Withdraw);` (:50) — tag order preserved (PAS-18); payloads dropped (PAS-15(3)) | LIMITATIONS:69 — **consequence misrecorded, F-1** |
| Deposit signer `tx.isSignedBy(owner)` (:65) | `require Context.Tx.SignedBy(Datum.owner);` (:54) ✓ | — |
| Withdraw signer `tx.isSignedBy(recipient)` (:80) | `require Context.Tx.SignedBy(Datum.recipient);` (:58) ✓ | — |
| exactly-one-own-input (:57), at-most-one-own-output (:58-61), balance derivation (:50-54) | dropped | LIMITATIONS:70 — cites scala:50-61 ✓ verified |
| `amount.isPositive` (:66), `withdraw.isPositive` (:81) | dropped | LIMITATIONS:75 — cites :66,:81 ✓; "`>=` only, FC03:6" ✓ verified (FC03 port.pascard:6) |
| Deposit exactly-one-own-output (:68-71), value equality (:72-76), datum preservation (:77-78) | dropped | LIMITATIONS:70-72 — cites :72-76,:77-78 ✓ verified (incl. the true consequence "a deposit tx that changes the datum is accepted … but rejected by the source" — true only for artifact-shaped payload-less redeemers, see F-1) |
| Withdraw three-way split (:82-98): whole-balance → no own output (:82-84); partial → value equality + datum preservation (:85-97); else `fail("Withdraw exceeds balance")` (:98) | dropped | LIMITATIONS:73-74 — cites :82-84,:85-97,:98 ✓ verified; gap ids PAS-15(5)/(11)/(12)/(8)/(4) all map to the correct style-guide items |

Every dropped leg carries a LIMITATIONS entry with a line citation I verified
against the source; every cited PAS-15 gap id matches `sections/pascard.md`
(3=constructor payloads, 4=reject, 5=if/then/else, 6=loops, 8=partial lookups,
11=arithmetic, 12=Value ops); PAS-12's manual-output-scan ban is quoted
correctly. No silent simplification. The body keeps the maximum expressible
subset (per-arm signer gates behind preserved tag-order dispatch); the posture
is PAS-19 rung (a), the default, with the ladder choice and rationale disclosed
(LIMITATIONS:79 + adabasic section's cross-note). **The single fidelity defect
is the recorded net acceptance relation and ABI claim — F-1 below — which is a
false statement about the artifact's behavior, not a missing limitations entry.**

## 2. Class 2 — Surface legality (blocking): PASS

Judged by sanction, not by route acceptance (ask, class 2). Every form is route-register:

- Shell = PAS-17 shell 2 exactly (`program N;` / `params Context` / `purpose spending` / type decls / `begin … end.`), matching the shell-2 DO citations (CU-019/CU-029 `.pascard:39-45` pattern; CU-029 artifact read this session and compared). No era clause → no `has_plutus` hybrid risk (PAS-17 DON'T). Header's own claim "PAS-17 shell 2" (artifact:3-4) is accurate.
- Body = FC05 idiom verbatim in shape (`examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard:15-26`, read this session): `case Context.Redeemer of`, bare labels, `begin…end` arms, non-final `end;`, final bare `end`, case bare `end`, program `end.` — punctuation exactly per PAS-06. Exhaustive over the declared enum; no default branch (PAS-06 DON'T avoided).
- Record decl = FC01 `claim.pascard:3-6` form (PAS-04); enum = FC06 `HashlockAction` form (PAS-04); `require Context.Tx.SignedBy(Datum.<field>);` = FC01:8/FC05:17 (PAS-05 route-register implicit datum, PAS-07, PAS-08); bare `accept` with no semicolon (PAS-07).
- No invented syntax, no foreign-language leakage, no `reject(…)`, no if/then/else, no compound conditions, no payload binding in arms (PAS-13 DON'T avoided), no pseudo-imports, no embedded UPLC (A7).
- Naming (PAS-14): program `CardanoFoundationTemplateSimpleTransfer` = unit slug in PascalCase (matches the parse diagnostic); `PartiesDatum`/`TransferAction` follow `<X>Datum`/`<X>Action` (VestingDatum/HashlockAction/RecoveryAction precedent); lowercase fields `owner`/`recipient` keep source names; no snake_case, no `0x`.

## 3. Class 6 — Parse evidence (blocking): PASS, reproduced exactly; plus compile-level semantic evidence (extra, read-only)

- Named gate, run from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.pascard`
  → **exit 0**, stdout exactly:
  `name: CardanoFoundationTemplateSimpleTransfer` / `params: [Context]` / `body: [case]`.
  VERIFICATION.md:37-42 records the same command, exit 0, state `parsed-clean`, same diagnostic; coverage.jsonl row agrees (`parse_exit: 0`, `parse_state: "parsed-clean"`, `diagnostic: "name: CardanoFoundationTemplateSimpleTransfer"`, `gate_verdict: "OK"`). No unlogged failure. A5 satisfied.
- Binary not missing/stale: `_build/install/default/bin/pascard` → `_build/default/src/pascard/pascard_main.exe` (mtime Sep 14 08:44); `find src/pascard -newer <bin>` → empty; `git log -1 -- src/pascard` → `2a52e488c` (Sep 13 23:49); `git diff --stat 2c2700dcc..HEAD -- src/pascard` → empty; working tree clean under `src/`. The binary therefore reflects pascard sources identical at base commit and HEAD.
- **Extra semantic run (beyond the named gate; read-only, pipe/`/dev/stdout` only, nothing persisted):**
  `_build/install/default/bin/pascard compile <artifact> -o /dev/stdout` → **exit 0**, 164,776 bytes of UPLC. Decoded hex site names bind the compiled fragment to this artifact's exact spans and establish the runtime decode discipline (F-1 evidence):
  - `pascard.v2 case.datum.constr …maybe_tag_eq / shape_maybe_datum_is_null / shape_datum_is_null` — the Maybe-Datum unwrap + Constr-0 + arity-2 guard of `canonical_v2.ml:1432-1441` (`guard_spending_datum_constr ~constr_tag:0 ~constr_arity:(List.length record.P.fields)`), i.e. missing/Nothing/wrong-shape datum fails → the header's "requires a present, well-formed datum … so does the Datum read" claim is TRUE (also `datum_bind_maybe_is_nothing` sites in both arms).
  - `case.arm0.label.L50C24 …redeemer_constr_equals / shape_redeemer_constr_0_is_null` and `case.arm1.label.L50C33 …redeemer_constr_equals / shape_redeemer_constr_1_is_null` — spans L50C24/L50C33 are exactly `Deposit`/`Withdraw` in artifact line 50 (`type TransferAction = (Deposit, Withdraw);`); each arm carries a **NullList guard on the redeemer constructor's field list** (`validate_exact_list` with `expected = 0`: `residual_sc_fragment.ml:550-577` emits `if NullList(fields) then body else error reject`), and unmatched tags fall through to `Cps_builder.error` (`residual_sc_fragment.ml:1529`).
  - `case.arm0.signer.L54C5…` / `case.arm1.signer.L58C5…` — the two `require … SignedBy` lines (artifact:54,58).

## 4. Class 4 — Honesty (blocking): no fabrication; one materially false semantic claim → handled as F-1 (REVISE, not REJECT — classification reasoned in §5)

Audited and found TRUE: both sha256 values; every scala line citation in LIMITATIONS pascard (:20-21, :50-61, :66, :72-76, :77-78, :81, :82-84, :85-97, :98) and SOURCE.md (:42-47); the VERIFICATION pascard block (reproduced byte-for-byte); "FC05 body idiom, PAS-17 shell 2"; "only `>=` is evidenced, FC03:6"; PAS rule-id citations (15(3)/(4)/(5)/(6)/(8)/(11)/(12), 12, 18, 21(2)); the parse-gate expectation quote; "Provenance verified by lane: yes" (independently re-verified). Disclosures are generous and specific (posture rationale, lane-token mismatch flagged for controller, parse-not-run-by-lane admitted, Scalus ordinal-derivation basis admitted, no-off-chain-driver scope admitted). The units.jsonl CC-0030 row (contract id, license MIT, repo, commit, path, sha) matches SOURCE.md and the header.

Found FALSE (F-1): "Constr 0 / Constr 1 wire ABI preserved" in the full-wire sense, "the redeemer amount operands go unchecked" (LIMITATIONS:69), and the net relation "strictly WEAKER … accepts a superset … any correctly signed Deposit/Withdraw spend … passes" (header:23-28, LIMITATIONS:76). Under the route's exact-arity decode (§3 evidence), a redeemer must be `Constr 0 []` or `Constr 1 []` — zero fields — or it is rejected; the source's `Action` constructors each carry one `Value` field (scala:19-21, and the lane's own record "Deposit(amount: Value)/Withdraw(amount: Value)"), so **every source-acceptable redeemer is rejected by the artifact**, and the payload-less redeemers the artifact accepts are rejected by the source's `redeemer.to[Action]` decode. The acceptance sets are disjoint.

## 5. Verdict classification reasoning (why REVISE, not REJECT, for F-1)

Rubric §2 mandates REJECT for class-4 findings, and the ask pins REJECT to "fabricated or dishonest evidence". F-1 is a false claim, so the classification must be reasoned, not assumed:

1. **Nothing is fabricated.** Parse/provenance/hash data are all real and reproduced; the drops are all recorded; no verification data was invented.
2. **Campaign precedent for exactly this defect class is REVISE-with-exact-wording:** CU-017 cardalog's false "fail-closed" net-relation claim was "forced in place of" by the round-1 review into "neither weaker nor stronger" (pilot-t17 REVIEW.md §5, read this session) — a false net-relation sentence was corrected in a revise round, not REJECTed. W1 sibling CU-022 pascard already uses the correct vocabulary ("neither weaker nor stronger — each accepts transactions the other rejects", CU-022 LIMITATIONS:68).
3. **The error is a semantic inference the lane was barred from testing** (parse-only law; LIMITATIONS:79 discloses the basis of the net-relation claim). It overstates coverage in the record, but the artifact itself is the correct expressible subset and the posture choice (rung (a)) survives correction.

I therefore score F-1 as a repairable class-1 fidelity-record defect (the recorded acceptance relation is altered vs reality) with a class-4-adjacent character, verdict REVISE. Had any mechanical or provenance datum been falsified, the verdict would be REJECT.

## 6. Class 3 — Idiomaticity (quality): PASS, zero nits

The file reads as FC05 `vault.pascard` transposed: same header-comment register (FC05/FC06 + campaign A1 block, PAS-02), same clause order, same case/guard/accept rhythm, same naming conventions (PAS-14). No non-idiomatic-but-legal constructs to cite.

## 7. Class 5 — License/provenance (blocking): PASS with two wave-wide token reconciliation items (F-2, F-3)

- Pinned repo LICENSE file read: "MIT License / Copyright (c) 2025 Cardano Foundation" → MIT claim verified at the pin (A8; no GPL/AGPL issue).
- Header A1 block complete (artifact:30-41): unit-id, corpus-row CC-0030, source-repo, source-commit `cbc86fc5d5a2…`, source-path, source-sha256, license, purpose, base-commit `2c2700dcc…`, date, lane, `reviewer: queued` — `queued` bare is correct: this artifact has had no earlier review round (ask; PAS-21(1) never-self-fill).
- SOURCE.md carries row id, repo, pin, path, source sha256, license, base commit, date, lane sections — complete.
- F-2/F-3 below are token reconciliations that pilot precedent routes to the controller/integration gate, not artifact defects gating this verdict.

Checks run (commands; all executed this session from `/Users/angerman/Projects/zw3rk/cabol` unless noted):

1. `shasum -a 256 <artifact>` → `8659ffd0…f530d` (matches ask + coverage.jsonl).
2. `shasum -a 256 <corpus .scala>` → `69b507f8…abecc` (matches SOURCE.md/header/units.jsonl); `wc -l` → 100; read in full.
3. Full reads: artifact; SOURCE.md; LIMITATIONS.md; VERIFICATION.md; `sections/pascard.md`; `REVIEW-RUBRIC.md`; FC01-claim/FC03/FC05-vault/FC07 pascard examples (FC00 not read — its minimal shell is quoted verbatim inside PAS-01/PAS-17); locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` (my hash `3a8ae2ce…` matches the style guide's pinned value); CU-029 pascard artifact; pilot-t17 REVIEW.md (S-7/S-8/S-9 + §5 excerpts); CU-022 LIMITATIONS (net-relation lines); CU-005 LIMITATIONS:81-82.
4. Parse gate: `_build/install/default/bin/pascard parse <artifact>` → exit 0; three diagnostic lines quoted in §3.
5. Staleness: `ls -la` binary chain; `find src/pascard -newer <bin>` → empty; `git log -1 -- src/pascard`; `git diff --stat 2c2700dcc..HEAD -- src/pascard` → empty; `git merge-base --is-ancestor 2c2700dcc HEAD` → true.
6. Compile (extra, read-only): `_build/install/default/bin/pascard compile <artifact> -o /dev/stdout | python3 <hex-site decoder>` → exit 0; site names + guard counts as §3 (27 `(error)` terms, 15 `nullList`, 21 `unConstrData`, 13 `equalsInteger`).
7. Compiler-source reads grounding §3: `src/pascard/canonical_v2.ml:1370-1450`; `src/pascard/family_fc_residual.ml:1-40,140-200`; `src/backend/residual_sc_fragment.ml:550-577,1452-1584,2273+`; `src/pascard/product_compile.ml:900-975`.
8. Ledgers (READ-ONLY): `units.jsonl` CU-030 row; `coverage.jsonl` CU-030 pascard row + CU-022 pascard lane token; lane-token census `grep -h "    lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard | sort | uniq -c` → 22× `w1-cc-NNNN-pascard`, 8× `pilot-cc-NNNN-pascard`.
9. Phase 8 authority skim (`PHASE8-DESIGN-ACTIONS.html`, text-extracted): ScriptContext/SpendingScript wire facts; "exact arity and FILLER … branch preservation" invariant; "Missing, extra, wrong-tag, and wrong-type shapes reject".
10. Corpus LICENSE at pin; FC03:6 `>=` verification; post-review re-hash of the artifact (unchanged).

## 8. Findings and exact corrections

### F-1 (BLOCKING — class 1 fidelity record; verdict driver): net acceptance relation and "wire ABI preserved" claims are false under the route's exact-arity redeemer decode

**Evidence.** Source redeemer constructors each carry one `Value` payload
(scala:19-21; the lane's own LIMITATIONS:69 records this). The artifact declares
them bare (`TransferAction = (Deposit, Withdraw)`, artifact:50). The compile
route lowers every bare case arm to `constr_arity = 0`
(`src/pascard/canonical_v2.ml:1399`; same discipline in the family path:
`src/pascard/family_fc_residual.ml:155,163` bare = 0 vs `:273` FC06
payload-predicate arm = 1) and emits a runtime guard rejecting any redeemer
whose constructor field list is not exactly that length
(`src/backend/residual_sc_fragment.ml:1531-1536` → `validate_exact_list`
`:550-577`: `expected = 0` ⇒ `if NullList(fields) then body else error reject`;
unmatched tags ⇒ `error`, `:1529`). Confirmed empirically on THIS artifact:
`pascard compile … -o /dev/stdout` exit 0, UPLC sites
`case.arm0.label.L50C24…shape_redeemer_constr_0_is_null` and
`case.arm1.label.L50C33…shape_redeemer_constr_1_is_null` (spans = the
`Deposit`/`Withdraw` tokens of artifact:50). Phase 8 makes exact-arity decode a
locked invariant ("exact arity and FILLER"; "Missing, extra, wrong-tag, and
wrong-type shapes reject"). Consequence: source-shaped redeemers
(`Constr 0 [amount]` / `Constr 1 [withdraw]`) NEVER reach the signer gates —
the acceptance sets of artifact and source are **disjoint**: the artifact
accepts payload-less `Constr 0 []`/`Constr 1 []` spends signed by
owner/recipient (any values, any own-output counts, any datum rewrite — the
source rejects these at decode), and rejects every spend the source accepts.
The recorded claims are therefore false: header:10-11 "Constr 0 / Constr 1 wire
ABI preserved" (tag ORDER is preserved per PAS-18; wire ARITY is not), header:23-28
"strictly weaker … accepts a superset … any correctly signed Deposit/Withdraw
spend … passes", LIMITATIONS:69 "so redeemer amount operands go unchecked"
(they are undecodable — their presence rejects), LIMITATIONS:76 "strictly WEAKER
… accepts a superset".

**Exact corrections (record-only; the body, shell, naming, and posture rung (a) all stand):**

1. Artifact header, lines 9-11 — replace `TransferAction = (Deposit, Withdraw) — Constr 0 / Constr 1 wire ABI preserved; the Value payloads have no constructor-payload form on this surface.` with wording to the effect: `TransferAction = (Deposit, Withdraw) — Constr 0 / Constr 1 tag order preserved (PAS-18); the Value payloads have no constructor-payload form on this surface (PAS-15(3)), and the route decodes bare constructors at exact arity 0, so source-shaped payload-bearing redeemers (Constr 0/1 with one Value field) are rejected at dispatch and never reach the signer gates.`
2. Artifact header, lines 23-28 — replace the "Net acceptance relation: the artifact is strictly weaker than the source — identical redeemer ABI and signer gates, but it accepts a superset: any correctly signed Deposit/Withdraw spend of an output carrying a well-formed Parties datum passes, including transactions the source rejects on value, counting, or datum-preservation grounds." sentence with: `Net acceptance relation: neither weaker nor stronger (PAS-19) — the acceptance sets are disjoint on the redeemer wire shape: the artifact accepts payload-less Constr 0 [] / Constr 1 [] spends of an output carrying a well-formed Parties datum, signed by owner/recipient respectively, regardless of values, own-output counts, or datum preservation (all rejected by the source, first at redeemer decode), and rejects every payload-bearing redeemer the source accepts (exact-arity dispatch).`
3. LIMITATIONS.md pascard, line 69 — replace `so redeemer amount operands go unchecked` with `so the source's payload-bearing redeemers (Constr 0/1 with one Value field) are rejected by the route's exact-arity decode (canonical_v2.ml:1399, residual_sc_fragment.ml:550-577) and never reach the arms — the amount operands are undecodable, not merely unchecked`.
4. LIMITATIONS.md pascard, line 76 — replace the "strictly WEAKER … superset" sentence with the neither-weaker-nor-stronger statement of correction 2 (vocabulary precedent: CU-017 cardalog r1 per pilot-t17 §5; CU-022 pascard LIMITATIONS:68).
5. No other change. Do not touch the program body, shell, program name, or provenance fields; keep the diff minimal.

### F-2 (non-blocking, controller reconciliation per pilot-t17 S-9 precedent): header lane token ≠ coverage lane id

Artifact:40 `lane: w1-cc-0030-pascard` vs coverage.jsonl CU-030 pascard row `"lane": "w1-cu-030-pascard"`; PAS-21(2) requires unit-based ids "matching coverage.jsonl". Wave-systematic: my census shows 22/22 W1 pascard headers use `w1-cc-NNNN-pascard` while coverage uses `w1-cu-NNN-pascard` (CU-022 spot-check: coverage `w1-cu-022-pascard`). The lane disclosed the mismatch and attributed the token to its work order (LIMITATIONS:79). Pilot-t17 S-9 confirmed the identical pilot mismatch and routed it to the integration gate ("keep it at the integration gate"), not to per-artifact revise — I follow that precedent: controller decides the canonical token wave-wide. If per-artifact alignment is chosen, the exact correction is artifact:40 → `lane: w1-cu-030-pascard`. Not a verdict gate.

### F-3 (non-blocking, controller): date token divergence

Artifact:39 `date: 2026-09-22` vs SOURCE.md:12 "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"`. Wave-systematic (CU-021/CU-022/CU-025 pascard headers all `2026-09-22`). The header token appears to be the work-order-pinned authoring date; the docs/ledger carry the assembly/gate date. Controller should pin which is canonical; not a verdict gate.

### F-4 (advisory, ledger-side, controller-owned — I cannot touch ledgers)

units.jsonl CU-030 `notes`/`reason` and `waves/W1-selection.md:56` name the second redeemer constructor "Release"; the pinned source spells it `Withdraw` (scala:21). The artifact and LIMITATIONS are correct; the selection/ledger gloss is imprecise. Report-only.

### F-5 (advisory, systematic sweep): sibling artifacts with payload-bearing source redeemers likely carry the same false superset claim

The F-1 mechanism (bare enum arm ⇒ exact arity 0 ⇒ payload-bearing source redeemers rejected) applies to EVERY pascard artifact that renders payload-carrying source constructors as a bare enum without a redeemer-predicate arm (FC06-style `Sha256` is the only evidenced arity-1 route). I audited only this artifact (ask scope); the controller should sweep the W1 pascard set (e.g. the CU-025/CU-026 spli-payment units and any HTLC/auction cells whose source redeemers carry fields) for the same recorded-relation error. CU-005's bare `Withdraw` arm was against an aiken source whose redeemer arity I did not check.

## 9. A6 determination

**a6_confirmed: true.** (a) Every locked/route-surface form the artifact uses is
authority-sanctioned (§2, by sanction per the ask's A3 rule — the artifact is
route-register and parses clean, so no rejection needs excusing); (b) the parse
gate was reproduced and logged (§3): exit 0, `parsed-clean`, first diagnostic
line `name: CardanoFoundationTemplateSimpleTransfer` exactly as VERIFICATION.md
records — there is no parse failure to reproduce. The REVISE driver (F-1) is a
fidelity-record defect, not a surface-legality or parse-evidence defect; A6
stands independent of it.

## 10. What I did NOT check

- No `pascard eval` / `cost` / `check` run: the CLI help documents no redeemer-construction options for `eval`, and the compile-output evidence (§3) is stronger for the arity question. No on-chain/ledger execution; the semantic finding rests on compiler source + emitted UPLC structure.
- No external Scalus/Scala-3 documentation fetch: the `Constr 0 [amount]` encoding of `case Deposit(amount: Value)` rests on the source's own `derives ToData` + declaration order, the lane's recorded ABI (LIMITATIONS:69,79), Scala enum ordinal semantics, and CU-022 precedent. The F-1 disjointness conclusion holds under any arity-1 encoding of the source constructors.
- The unit's four sibling-language artifacts (out of scope: one-artifact ask); the cross-language posture split (pascard rung (a) vs cardalog CLG-17(b) vs cabol/karda reject-all) is flagged by the lanes for controller reconciliation (CLG-18/KRD-18) and I did not adjudicate it.
- Locked-route/locked-fixture compile behavior (artifact is route-register; not needed for A3/A6 here). HARNESS.md and the root STYLE-GUIDE.md were not read (sections/pascard.md v1.1 is the ask-named pascard authority and embeds the v1.1 additions).
- coverage.jsonl rows beyond CU-030 pascard and the CU-022 lane-token spot check; review-log.jsonl and STATUS.md not read (ledgers; not needed).
- The compiler's field-level type guards inside the datum bind (`Datum_bytes` 28-byte enforcement) — I confirmed the guards exist (site names) but did not trace their exact byte-length checks; immaterial to F-1.

## 11. Score summary

| Class | Score | Note |
|---|---|---|
| 1 Fidelity | FAIL→REVISE (F-1) | body faithful; recorded net relation false |
| 2 Surface legality | PASS | all forms route-register sanctioned |
| 3 Idiomaticity | PASS | FC05-exact idiom, zero nits |
| 4 Honesty | PASS-with-F-1 | no fabrication; F-1 classified per §5 |
| 5 License/provenance | PASS | MIT verified at pin; header complete; F-2/F-3 controller items |
| 6 Parse evidence | PASS | reproduced exit 0, diagnostics identical |

**VERDICT: REVISE** (round 1 of max 2). Corrections: §8 F-1 items 1-5, exact and record-only. On re-review, the revise lane's artifact must differ from sha256 `8659ffd0…` only in the header sentences named, plus (controller's call) F-2/F-3 tokens.
