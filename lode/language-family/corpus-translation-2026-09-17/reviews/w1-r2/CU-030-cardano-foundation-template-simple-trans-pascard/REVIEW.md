# Senior review (W1 round 2, FINAL) — CU-030-cardano-foundation-template-simple-trans × pascard

**VERDICT: ACCEPT** — every round-1 blocking correction (w1-r1 dossier §8 F-1
items 1–5) is applied exactly and record-only; I re-derived the corrected
net-acceptance and exact-arity claims from the compiler source and from a fresh
compile of THIS artifact's revised bytes, and they are TRUE; all six rubric
classes pass. **a6_confirmed: true** — every surface form the artifact uses is
authority-sanctioned (A3 by sanction) and the parse gate reproduces exit 0 /
`parsed-clean` (there is no parse failure to log). Controller should record
**accepted (parse clean)**. Two non-blocking controller-reconciliation items
(lane token, date token — round-1 F-2/F-3, left unapplied per that dossier's
"controller's call") and two round-1 advisories (F-4 ledger gloss, F-5
systematic sweep) carry over unchanged; none gates this verdict.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.pascard` — 67 lines, sha256 `10d068ca37c640aa152e96c8f4fcc258072366b3bbdf9fcc5e88f950d1eb6ba4` (my `shasum -a 256` run, §8 check 1) = the hash the ask names = `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-030 pascard row `artifact_sha256` = `git show HEAD:<artifact> | shasum -a 256` (working tree clean under the unit directory, §8 check 4). Re-hashed at the end of this review: unchanged.
- **Lineage:** round-1 reviewed bytes `8659ffd0c649c6daaa1ea414e03d9e2a7dbba607f70bf98c4f0396f8ec3f530d` recovered from pre-revise commit `f7948f224` (`git show f7948f224:<artifact> | shasum -a 256` → `8659ffd0…`, §8 check 3) = the w1-r1 dossier's pinned hash (w1-r1 SHA256SUMS:1); the revised bytes landed in `fccd5ef18` ("W1 revise round 1 (L-5)"), current HEAD (`fccd5ef18` is also where `git log -1 -- <artifact>` points).
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-transfer/fullstack/scalus/SimpleTransferValidator.scala` — sha256 `69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc` (my run, §8 check 2) = SOURCE.md:9 = artifact header:40 = units.jsonl CC-0030 `source_sha256`. Read IN FULL this session (100 lines).
- **Companions audited (claims only, none credited as proof):** `SOURCE.md` (45 lines), `LIMITATIONS.md` (81 lines), `VERIFICATION.md` (42 lines), same directory, all read in full this session.
- **Round-1 dossier:** `…/reviews/w1-r1/CU-030-cardano-foundation-template-simple-trans-pascard/REVIEW.md` (verdict REVISE; one blocking finding F-1 with five exact record-only corrections; non-blocking F-2/F-3; advisories F-4/F-5) — read in full this session; its pinned bytes and quoted original sentences were the diff baseline for §1.

## 0. Dossier provenance note (replaced pre-existing files)

This dossier directory already contained `REVIEW.md` (sha256 `98d69cf714f481586c2f86aa84aea72c16dc4b6012027729475832d45467026f`) and `SHA256SUMS` (sha256 `b6ab21d66bdee743eccc266e67bd858572f848c761c2e62e47bdaca627611d1f`), dated Sep 23 23:07 and claiming reviewer identity **qwen3.8-max** (host clock 2026-09-23). Per my write law (REVIEW.md + SHA256SUMS in this directory only) I replaced both files with this review; their hashes are recorded here so nothing is silently lost. I read the replaced REVIEW.md in full before replacing it; **this verdict rests solely on my own reads and runs below** — the overlap in conclusions was confirmed, not assumed. Two controller reconciliation notes arising from the replacement:

1. The replaced file claims qwen3.8-max executed it on Sep 23 — the day the qwen quota stopped the round-2 run mid-flight. I cannot confirm or refute that provenance from inside this session. Under the user's 2026-09-23 directive, this window's reviews are GLM-5.3-Flash and "dossiers from this window name GLM-5.3-Flash, not Qwen"; this dossier now does. The controller should reconcile whether the replaced file was a genuine pre-quota qwen spawn (in which case archiving it is optional bookkeeping) or an unattributed leftover.
2. Where my own runs produced numbers, I use mine: e.g. my compile of the revised artifact emitted 164,776 bytes on stdout (`-o /dev/stdout`, bytes via `stdin.buffer`), where the replaced file reported 164,753 via a `/tmp` file — a 23-byte bookkeeping difference I could not reproduce and do not rely on either way; my guard-term counts (§4) are the evidence I stand on.

## Reviewer identity

- Model: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session model), fresh context; identity date pinned by the ask: 2026-09-22 (host clock at execution: 2026-09-24); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified ancestor of HEAD `fccd5ef18` via `git merge-base --is-ancestor` → true, §8 check 11); W1 RE-REVIEW round 2 (campaign plan T-21/L-5, FINAL revise round) after controller-applied revise-round-1 corrections. Interim reviewer per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04).
- Reviewer is not the author (plan I-6/L-5). The translator's self-report is not in the repo and was not requested or reconstructed (bias control, plan §9); SOURCE.md/LIMITATIONS.md were treated as claims and audited against the pinned source, the style authorities, the ledgers, the compiler source, and the toolchain.
- Writes: ONLY this dossier directory (`…/reviews/w1-r2/CU-030-cardano-foundation-template-simple-trans-pascard/`: `REVIEW.md`, `SHA256SUMS`, plus the replacement of pre-existing files noted in §0). No campaign ledger, `src/`, `test/`, `examples/`, `Makefile`, migration dossier, or artifact file was created, modified, or staged. Corpus read and hashed only, never executed. No `dune build`, no `make`. Compile evidence ran read-only via `-o /dev/stdout` piped to an inline python decoder; nothing was persisted.

## 1. Round-1 corrections verified against the pinned bytes

Method: `git diff f7948f224 fccd5ef18 -- <artifact>` (§8 check 5), where `f7948f224`'s blob hashes to the round-1 pin (§8 check 3). The diff contains **exactly two hunks**, both inside the `(** … *)` provenance header — no other byte changed:

1. **F-1 item 1 (header "wire ABI preserved" sentence) — APPLIED.** Artifact:10-15 now reads: "Constr 0 / Constr 1 tag order preserved (PAS-18); the Value payloads have no constructor-payload form on this surface (PAS-15(3)), and the route decodes bare constructors at exact arity 0, so source-shaped payload-bearing redeemers (Constr 0/1 with one Value field) are rejected at dispatch and never reach the signer gates." — all prescribed elements present (tag-order-vs-arity distinction, PAS-15(3), exact-arity-0 decode, dispatch rejection before the signer gates).
2. **F-1 item 2 (header net-acceptance sentence) — APPLIED.** Artifact:26-33 now reads: "Net acceptance relation: neither weaker nor stronger (PAS-19) — the acceptance sets are disjoint on the redeemer wire shape: the artifact accepts payload-less Constr 0 [] / Constr 1 [] spends of an output carrying a well-formed Parties datum, signed by owner/recipient respectively, regardless of values, own-output counts, or datum preservation (all rejected by the source, first at redeemer decode), and rejects every payload-bearing redeemer the source accepts (exact-arity dispatch)." — the prescribed "neither weaker nor stronger" vocabulary (PAS-19's own third relation term).
3. **F-1 item 3 (LIMITATIONS "operands go unchecked") — APPLIED verbatim.** Now LIMITATIONS:70: "…so the source's payload-bearing redeemers (Constr 0/1 with one Value field) are rejected by the route's exact-arity decode (canonical_v2.ml:1399, residual_sc_fragment.ml:550-577) and never reach the arms — the amount operands are undecodable, not merely unchecked."
4. **F-1 item 4 (LIMITATIONS "strictly WEAKER … superset") — APPLIED verbatim.** Now LIMITATIONS:77: the same neither-weaker-nor-stronger sentence as correction 2.
5. **F-1 item 5 (minimality) — HELD.** The artifact diff touches only the two header sentences; program name, shell, body, and every provenance key/value field are byte-identical to the round-1 reviewed bytes (63 → 67 lines, all header-comment growth). The unit-directory diff (§8 check 6) otherwise shows: the LIMITATIONS pascard corrections above, a regenerated VERIFICATION.md (gate re-run after the revise; sibling-language diagnostic line numbers refreshed), sibling-lane revisions to the adabasic/cardalog sections and `.abas`/`.clog` artifacts (their own lanes' round-1 corrections, out of this ask's scope), and a trailing blank line at LIMITATIONS EOF.
6. **F-2/F-3 (controller's call) — NOT applied to this artifact, correctly.** Header:45 still `lane: w1-cc-0030-pascard`; header:44 still `date: 2026-09-22`. Round 1 routed both to controller reconciliation, not per-artifact revise; the revise lane keeping the diff minimal was the instructed behavior. Both persist as open controller items (§5) — and the lane token is now also wave-inconsistent (my census: 18 W1 pascard headers on `w1-cc-NNNN`, 4 on `w1-cu-NNN`).

## 2. Class 1 — Fidelity (blocking): PASS

Source policy inventory from my full read of `SimpleTransferValidator.scala` (100 lines), each element traced in the artifact or recorded:

| Source element (scala line) | Disposition in artifact | Record |
|---|---|---|
| `spend` validator, spending purpose (:42-47) | `purpose spending` (:50), header `purpose: spending` (:42) — never swapped | SOURCE.md:44 cites :42-47 — verified |
| Datum present + well-formed: `datum.getOrFail` (:48), `.to[Parties]` (:49) | implicit `Datum.owner`/`Datum.recipient` reads (:59,:63); route guards Maybe-Just + Constr 0 + arity 2 (my compile evidence, §4) | header:4-7 — true |
| `Parties(owner, recipient)` = Constr 0, 2 fields (:12-16) | `type PartiesDatum record owner/recipient: PaymentKeyHash` (:51-54) | LIMITATIONS:78 ✓ |
| Redeemer `enum Action`: `Deposit(amount: Value)` (:20), `Withdraw(amount: Value)` (:21) | `type TransferAction = (Deposit, Withdraw);` (:55) — tag order preserved (PAS-18), payloads dropped (PAS-15(3)) | LIMITATIONS:70 + header:10-15 — corrected consequence now TRUE (§3-§4) |
| Deposit signer `tx.isSignedBy(owner)` (:65) | `require Context.Tx.SignedBy(Datum.owner);` (:59) ✓ | — |
| Withdraw signer `tx.isSignedBy(recipient)` (:80) | `require Context.Tx.SignedBy(Datum.recipient);` (:63) ✓ | — |
| exactly-one-own-input (:57), at-most-one-own-output (:58-61), balance (:50-54) | dropped | LIMITATIONS:71 — cites :50-61 ✓ |
| `amount.isPositive` (:66), `withdraw.isPositive` (:81) | dropped | LIMITATIONS:76 — cites :66,:81 ✓; "only `>=` evidenced, FC03:6" verified (FC03 port.pascard:6, read this session) |
| Deposit exactly-one-own-output (:68-71), value equality (:72-76), datum preservation (:77-78) | dropped | LIMITATIONS:72-73 — cites verified |
| Withdraw three-way split (:82-98), `fail("Withdraw exceeds balance")` (:98) | dropped | LIMITATIONS:74-75 — cites :82-84,:85-97,:98 ✓ |

Every dropped leg carries a LIMITATIONS entry whose line citation I verified against my own full source read; every cited PAS-15 gap id ((3)/(4)/(5)/(6)/(8)/(11)/(12)) matches `sections/pascard.md` as read this session; PAS-12's manual-output-scan ban is quoted correctly. No silent simplification. Purpose never swapped. Posture is PAS-19 rung (a) — the default — with the choice and rationale disclosed (LIMITATIONS:80). LIMITATIONS:73's "a deposit tx that changes the datum is accepted by the artifact but rejected by the source" remains true for artifact-shaped (payload-less) deposit spends and is consistent with the corrected decode-first ordering in header:26-33 and LIMITATIONS:70/77; round-1's exact corrections did not name that line and item 5 barred other changes — leaving it was per instruction and it is not false. **The round-1 defect was in the recorded net relation, not the body — and the corrected record is now true (§3-§4).**

## 3. The corrected claims re-derived from the compiler source (my reads)

- `src/pascard/canonical_v2.ml:1399` — every lowered case arm is built with `constr_arity = 0` (bare enum arm ⇒ zero-field wire contract). Read this session (`sed -n '1390,1445p'`).
- `src/pascard/canonical_v2.ml:1432-1441` — the single-record spending case wraps the dispatch in `guard_spending_datum_constr ~constr_tag:0 ~constr_arity:(List.length record.P.fields)` ⇒ the datum must be Constr 0 with exactly 2 fields for `PartiesDatum`.
- `src/backend/residual_sc_fragment.ml:551-577` — `validate_exact_list` with `expected = 0` emits `if NullList(fields) then body else (Cps_builder.error sp reject)`: any redeemer constructor carrying ≥1 field rejects (its own comment: "fails closed on short lists; its single lazy null check rejects excess fields").
- `src/backend/residual_sc_fragment.ml:1528-1536` — `build_branches` wires every arm through `validate_exact_list … ~expected:branch.constr_arity`; unmatched tags fall to `Cps_builder.error dispatch_sp reject` (`:1529`).
- Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, text-extracted this session): "The direct children of each tagged group also state its exact arity. Missing and extra fields reject."; "Missing, extra, wrong-tag, and wrong-type shapes reject." — exact-arity decode is the locked invariant the corrected record describes.

Consequence (matching the corrected text): source-acceptable redeemers are `Constr 0 [amount]` / `Constr 1 [withdraw]` (one `Value` field each, scala:19-21 + `derives ToData` declaration order) ⇒ rejected by the artifact at dispatch; artifact-acceptable redeemers are `Constr 0 []` / `Constr 1 []` ⇒ rejected by the source's `redeemer.to[Action]` decode (scala:63). The acceptance sets are disjoint ⇒ "neither weaker nor stronger" is TRUE — and this holds under any arity-1 encoding of the source constructors.

## 4. Fresh compile evidence binding the corrected record to THESE bytes (extra, read-only)

`_build/install/default/bin/pascard compile <artifact> -o /dev/stdout` → **exit 0**, 164,776 bytes on stdout (comments don't affect codegen; the same size round 1 reported). Decoded `x`-hex site names (inline python decoder over the piped stdout):

- `case.arm0.label.L55C24` / `case.arm1.label.L55C33` — line 55 is `type TransferAction = (Deposit, Withdraw);`; column 24 = `Deposit`, column 33 = `Withdraw` (verified by character count). The spans bind the compiled fragment to the revised bytes — round-1's spans were L50C24/L50C33 (pre-shift).
- `case.arm0.signer.L59C5` / `case.arm1.signer.L63C5` — the two `require … SignedBy` lines (:59, :63).
- `shape_redeemer_constr_0_is_null` / `shape_redeemer_constr_1_is_null` present (one per arm) ⇒ the exact-arity-0 NullList guard of §3 ships in this artifact's code: a payload-bearing redeemer rejects before the signer gate runs.
- Datum-guard family present (`shape_maybe_datum_is_null`, `shape_datum_is_null`, `datum_shape_maybe_tag_eq`, `datum_shape_datum_tag_eq`, `datum_bind_maybe_is_nothing`, `case.datum.constr`) ⇒ missing/Nothing/wrong-shape datum rejects — the header:4-7 datum claim is true.
- Guard-term counts identical to round 1's run: `(error)` 27, `nullList` 15, `unConstrData` 21, `equalsInteger` 13 — codegen unchanged, exactly what a record-only revision requires.

## 5. Class 4 — Honesty (blocking): PASS; Class 5 — License/provenance (blocking): PASS

Audited TRUE, each by my own run or read (none credited from any self-report or the round-1 dossier): both sha256 values; the VERIFICATION.md pascard block (reproduced byte-for-byte, §7); every scala line citation in the LIMITATIONS pascard section (:70-:78 vs my full source read); "only `>=` is evidenced, FC03:6" (FC03 port.pascard:6 read); every cited PAS rule id (15(3)/(4)/(5)/(6)/(8)/(11)/(12), 12, 18, 19, 21) against my read of `sections/pascard.md`; the corrected net-relation sentences (§3-§4); "Provenance verified by lane: yes" (SOURCE.md:45 — re-verified independently); MIT at the pin (`LICENSE` read: "MIT License / Copyright (c) 2025 Cardano Foundation", sha `8e789817…` = the round-1 pin); units.jsonl CC-0030 (license/repo/commit/path/sha) agrees with SOURCE.md and the header; coverage.jsonl CU-030 pascard row carries the revised artifact sha256, `parse_exit: 0`, `parse_state: "parsed-clean"`, `gate_verdict: "OK"`, `review: "REVISE (W1 round 1) — corrections applied; round-2 re-review queued"`, `revision: "w1-r1-revise (2026-09-23)"` — the ledger reflects reality; review-log.jsonl:110 records the round-1 review (`w1-r1-CU-030-…-pascard`, verdict REVISE, a6_confirmed true). No fabricated or unverifiable datum anywhere I probed.

Header A1 block (artifact:35-46) complete: unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer. `reviewer: queued` (:46) is **correct at this lifecycle point**: PAS-21(1) (my read) reserves the fill for the controller after ACCEPT ("never self-fill"); no ACCEPT has been conferred (round 1 ended REVISE); round-1's exact correction #5 barred touching provenance fields. The ask's "queued-plus-reviewer-id on artifacts already through an earlier review round" phrasing resolves as the post-ACCEPT controller fill — the one corpus precedent I found is the CU-041 smoke **cabol** artifact's header `reviewer: qwen3.8-max/smoke-cu041-r2-review-qwen38-2026-09-22 (ACCEPT, a6 confirmed)` (my grep over `examples/`; no pascard header anywhere carries a filled id — census in §8 check 9), i.e. the queued-plus-id state arrives at ACCEPT integration, which for this artifact is pending THIS verdict. Filling it now would imply an acceptance not yet conferred. Flagged so the controller can overrule if its convention differs.

Non-blocking controller items carried from round 1, unchanged here:

- **Lane token (round-1 F-2):** header:45 `w1-cc-0030-pascard` vs coverage.jsonl `w1-cu-030-pascard` (PAS-21(2) prescribes the unit-based form). Wave-inconsistent after the revise lanes: 18× `w1-cc-NNNN` vs 4× `w1-cu-NNN` (CU-038/061/144/207 aligned). Controller pins the canonical token; per pilot-t17 S-9 precedent this is an integration-gate item, not an artifact defect. If per-artifact alignment is chosen, the exact edit is header:45 → `lane: w1-cu-030-pascard`.
- **Date token (round-1 F-3):** header:44 `2026-09-22` vs SOURCE.md:12 / coverage.jsonl `2026-09-23`. Controller pins which is canonical.
- **Ledger gloss (round-1 F-4, advisory):** units.jsonl CC-0030 `notes`/`reason` still say "Release" for the second constructor; the pinned source spells `Withdraw` (scala:21). Artifact and LIMITATIONS are correct; ledger-side, out of my write scope.
- **Systematic sweep (round-1 F-5, advisory):** whether the controller swept sibling payload-redeemer pascard artifacts for the round-1 relation error is a controller question, not visible from this unit; this artifact's own record is now correct.

## 6. Class 2 — Surface legality (blocking): PASS; Class 3 — Idiomaticity (quality): PASS

Judged by sanction, not route acceptance (ask, class 2; the artifact parses clean anyway):

- **Shell** = PAS-17 **shell 2** exactly: `program CardanoFoundationTemplateSimpleTransfer;` (:48) / `params Context` (:49) / `purpose spending` (:50) / type decls (:51-55) / `begin … end.` (:56-67); NO era clause — no `has_plutus` hybrid risk (PAS-17 DON'T avoided). Matches the shell-2 DO citations (CU-019/CU-029 pattern). The header's own "PAS-17 shell 2" claim (artifact:3-4) is accurate.
- **Record decl** = PAS-04 / FC01 `claim.pascard:3-6` form (read this session); **enum** = PAS-04 / FC06 `HashlockAction` form (FC06 port.pascard:14, read this session).
- **Body** = FC05 `vault.pascard:15-26` idiom (read in full this session): `case Context.Redeemer of`, bare labels, `begin…end` arms, punctuation exactly per PAS-06 — non-final arm closes `end;` (:61), final arm closes bare `end` (:65), case closes bare `end` (:66), program `end.` (:67). Exhaustive over the declared 2-constructor enum; no default branch (PAS-06 DON'T avoided).
- **Guards** = `require Context.Tx.SignedBy(Datum.<field>);` (PAS-05 route-register implicit datum, PAS-07, PAS-08; FC01:8/FC05:17 precedent); bare `accept` with no semicolon (:60, :64).
- No invented syntax, no cross-language leakage, no `reject(…)`, no if/then/else, no compound conditions, no payload binding in arms (PAS-13 DON'T avoided), no pseudo-imports, no embedded UPLC (A7). Naming per PAS-14 (program name = unit slug in PascalCase, matching the parse diagnostic; `PartiesDatum`/`TransferAction` = `<X>Datum`/`<X>Action` conventions; lowercase fields keeping source names; no snake_case, no `0x`). Constructor order = source order (PAS-18).
- **Idiomaticity:** the file reads as FC05 transposed — same header-comment register (PAS-02 + campaign A1 fields), same clause order, same case/guard/accept rhythm. Zero non-idiomatic-but-legal constructs to cite.

## 7. Class 6 — Parse evidence (blocking): PASS, reproduced

Named gate, run from `/Users/angerman/Projects/zw3rk/cabol` (§8 check 7):

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.pascard
→ EXIT=0; stdout exactly:
name: CardanoFoundationTemplateSimpleTransfer
params: [Context]
body: [case]
```

VERIFICATION.md:37-42 records the same command (via the same binary), exit 0, mechanical state `parsed-clean`, and the same three-line diagnostic; coverage.jsonl agrees. First diagnostic line matches the ask's expectation exactly. Binary not missing/stale (§8 check 8): `_build/install/default/bin/pascard` → symlink → `_build/default/src/pascard/pascard_main.exe` (mtime Sep 14 08:44); `find src/pascard -type f -newer <exe>` → empty; `git log -1 -- src/pascard` → `2a52e488c` (Sep 13 23:49, pre-dating the exe); `git diff --stat 2c2700dcc..HEAD -- src/pascard` → empty; `git status --porcelain src/pascard` → clean. The binary therefore reflects pascard sources identical at base commit and HEAD, and my gate run is evidence about these bytes.

## 8. Checks run (commands; all executed this session from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256 <artifact>` → `10d068ca…6ba4` (matches ask + coverage.jsonl); `wc -l` → 67; re-hashed after all checks: unchanged.
2. `shasum -a 256 <corpus .scala>` → `69b507f8…abecc`; `wc -l` → 100; read in full.
3. Lineage: `git show f7948f224:<artifact> | shasum -a 256` → `8659ffd0…f530d` (round-1 pin recovered); `git show fccd5ef18:<artifact> | shasum -a 256` → `10d068ca…6ba4`; `git log --oneline -3 -- <artifact>` → `fccd5ef18` (revise) on top.
4. `git status --porcelain <unit dir>` → empty (reviewed bytes = committed bytes).
5. `git diff f7948f224 fccd5ef18 -- <artifact>` → exactly two header hunks (§1).
6. `git diff f7948f224 fccd5ef18 -- <unit dir>` → full companion delta read (LIMITATIONS corrections 3-4, regenerated VERIFICATION, sibling-lane sections, trailing newline; no pascard-scope change beyond §1).
7. Parse gate (exact command/output in §7) → exit 0.
8. Staleness chain: `ls -la` binary + symlink; `find src/pascard -type f -newer <exe>` → empty; `git log -1 -- src/pascard`; `git diff --stat 2c2700dcc..HEAD -- src/pascard` → empty; `git status --porcelain src/pascard` → empty.
9. Census: `grep -h "    reviewer:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard | sort | uniq -c` → 23× bare `queued`, 8× the parenthetical variant, 0 filled; `grep -h "    lane:" …` → 18× `w1-cc-NNNN` + 8× `pilot-cc-NNNN` + 4× `w1-cu-NNN`. Filled-id precedent located via `grep -rl "smoke-cu041" examples/` → CU-041 cabol artifact (§5).
10. Ledgers (READ-ONLY): coverage.jsonl CU-030 pascard row and units.jsonl CC-0030 row (python json-parsed); review-log.jsonl:110 (round-1 entry: REVISE, a6 true, qwen3.8-max, dossier path).
11. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true.
12. Compile (extra, read-only): `pascard compile <artifact> -o /dev/stdout` piped to an inline python decoder — three runs: byte count + site decode (164,776 bytes); `L\d+C\d+`/signer/label/dispatch span filter; guard-term counts (§4).
13. Compiler-source reads grounding §3: `sed -n '1390,1445p' src/pascard/canonical_v2.ml`; `sed -n '545,580p'` and `sed -n '1520,1540p'` `src/backend/residual_sc_fragment.ml`.
14. Style authorities read this session: `sections/pascard.md` (full, PAS-01..PAS-21 + parse-gate note + v1.1); locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` (my sha256 `3a8ae2ce…6196` = the style guide's pinned value); FC05 `vault.pascard` and FC01 `claim.pascard` (full); `FC03-multisig-threshold/pascard/port.pascard:1-8`; `FC06-htlc-hashlock/pascard/port.pascard:12-16`.
15. License at pin: read `…/cardano-templates/cbc86fc5d5a2/LICENSE` → MIT, Copyright (c) 2025 Cardano Foundation.
16. Phase 8 authority: text-extracted `PHASE8-DESIGN-ACTIONS.html`, keyword contexts for "exact arity", "wrong-tag", "FILLER" (§3).
17. Full reads: revised artifact (67 lines); SOURCE.md; LIMITATIONS.md; VERIFICATION.md; round-1 REVIEW.md and SHA256SUMS; the replaced pre-existing round-2 REVIEW.md (read in full before replacement, §0).
18. Pre-existing round-2 dossier files hashed before replacement (§0).

## 9. A6 determination

**a6_confirmed: true.** (a) Every form the artifact uses is authority-sanctioned (PAS-17 shell 2; PAS-04/05/06/07/08 shapes evidenced in the locked fixture or FC exemplars; §6) — A3 by sanction per the ask; the artifact is route-register and parses clean, so there is no rejection to excuse; (b) the parse gate was reproduced and logged (§7): exit 0, `parsed-clean`, first diagnostic line `name: CardanoFoundationTemplateSimpleTransfer` exactly as VERIFICATION.md records — there is no parse failure to log. The round-1 REVISE driver was a fidelity-record defect, now corrected and verified true (§3-§4); A6 was and remains independent of it.

## 10. What I did NOT check

- No `pascard eval` / `cost` / `check` run; no on-chain or ledger execution. The semantic conclusion rests on compiler source + emitted UPLC structure from the read-only compile, not execution.
- The unit's four sibling-language artifacts and their round-2 re-reviews (one-artifact ask). The adabasic/cardalog sections of the unit LIMITATIONS.md and the `.abas`/`.clog` artifacts changed in the same revise commit (their own lanes' work); I audited only the pascard section and the pascard artifact. The cross-language posture story (pascard both arms accepting on signature vs adabasic post-revision fail-closed Deposit vs cardalog CLG-17(b)/(a) vs cabol/karda reject-all) remains flagged for controller reconciliation (CLG-18/KRD-18); I did not adjudicate it.
- Whether the controller acted on round-1 advisory F-5 (sweep of sibling payload-redeemer pascard artifacts) — controller-owned, not visible from this unit.
- HARNESS.md and the root STYLE-GUIDE.md were not read (`sections/pascard.md` v1.1 is the ask-named pascard authority and embeds the parse-gate law); STATUS.md and W1-selection.md were not read beyond the units.jsonl row (ledgers; what I needed was coverage.jsonl + units.jsonl + review-log.jsonl).
- The compiler's field-level byte-length guards inside the datum bind (`PaymentKeyHash` 28-byte checks) — guard existence confirmed via site names; exact checks not traced; immaterial to any finding here.
- External Scalus/Scala-3 documentation for the ToData ordinal derivation — rests on the source's own declaration order (scala:19-21), PAS-18, and the CU-022 precedent (disclosed basis, LIMITATIONS:80); the disjointness conclusion holds under any arity-1 encoding.
- Whether the replaced pre-existing dossier file's qwen3.8-max identity claim was genuine (§0 item 1) — not determinable from inside this session; controller reconciliation item.

## 11. Findings

- **F-R2-1 (resolved):** round-1 blocking F-1 corrections 1–5 applied exactly and record-only (§1). Evidence: `git diff f7948f224 fccd5ef18` hunks vs the w1-r1 dossier §8 prescribed texts; artifact:10-15, :26-33; LIMITATIONS.md:70, :77; diff contains no other pascard change.
- **F-R2-2 (verification note, no action):** the corrected claims are independently TRUE (§3-§4): `canonical_v2.ml:1399` `constr_arity = 0`; `residual_sc_fragment.ml:551-577` NullList exact-list guard + `:1529` unmatched-tag error; fresh compile of the revised bytes shows `case.arm{0,1}.label.L55C{24,33}`, `shape_redeemer_constr_{0,1}_is_null`, `case.arm{0,1}.signer.L{59,63}C5`, and the datum-guard family. Acceptance sets disjoint; "neither weaker nor stronger" true.
- **F-R2-3 (non-blocking, controller, carried from round-1 F-2):** header lane token `w1-cc-0030-pascard` (artifact:45) ≠ coverage.jsonl `w1-cu-030-pascard`; now wave-inconsistent (18 cc-form vs 4 cu-form W1 pascard headers); disclosed (LIMITATIONS:80); integration-gate item per pilot-t17 S-9.
- **F-R2-4 (non-blocking, controller, carried from round-1 F-3):** date token divergence — artifact:44 `2026-09-22` vs SOURCE.md:12 / coverage `2026-09-23`; controller pins the canonical token.
- **F-R2-5 (advisory, ledger-side, carried from round-1 F-4):** units.jsonl CC-0030 `notes`/`reason` still gloss the second constructor "Release"; the pinned source spells `Withdraw` (scala:21). Report-only; I cannot touch ledgers.
- **F-R2-6 (observation, no action):** `reviewer: queued` (artifact:46) is the correct pre-ACCEPT state per PAS-21(1); on ACCEPT integration the controller fills it (queued-plus-reviewer-id; precedent: CU-041 cabol header). The ask's "queued-plus-reviewer-id" end state is therefore still pending and correctly so.
- **F-R2-7 (non-blocking, controller, provenance):** this dossier replaced pre-existing round-2 files that claimed qwen3.8-max identity (§0); hashes recorded; controller reconciles whether they were a genuine pre-quota spawn.

## 12. Score summary and verdict

| Class | Score | Note |
|---|---|---|
| 1 Fidelity | PASS | body faithful (inventory re-derived from my full source read); corrected record re-derived TRUE (§2-§4) |
| 2 Surface legality | PASS | all forms authority-sanctioned (PAS-04/05/06/07/08/14/17/18; FC05/FC01/FC03/FC06/fixture compared, §6) |
| 3 Idiomaticity | PASS | FC05-exact idiom, zero nits (§6) |
| 4 Honesty | PASS | every testable claim verified true, including the corrected claims (§5); no fabrication |
| 5 License/provenance | PASS | MIT verified at pin; A1 block complete; `queued` correct per PAS-21(1); F-R2-3/4/5/7 controller items (§5, §11) |
| 6 Parse evidence | PASS | reproduced exit 0 / parsed-clean / identical diagnostics; binary not stale (§7) |

**VERDICT: ACCEPT** (round 2, FINAL). All round-1 corrections applied exactly and verified true; all six classes pass. **a6_confirmed: true**; the parse is clean, so the controller records **accepted** (not accepted-pending-route). No further revise round is needed or permitted for this artifact (≤2 revise rounds law, satisfied at round 1).
