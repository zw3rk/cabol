# Senior re-review (pilot round 2, L-5 final round) — CU-032-cardano-foundation-template-simple-walle × pascard

**VERDICT: ACCEPT** — **a6_confirmed: false** (A6 is inapplicable: the route *accepts* the
revised artifact, exit 0, so there is no rejection to confer `accepted-pending-route` on),
**parse_clean_confirmed: true**. Coverage state to record: plain **`accepted`** (ask's verdict
law: "plain 'accepted' if the parse is clean"), not `accepted-pending-route`.

Both round-1 blocking/quality corrections are applied **byte-for-byte exactly as prescribed**,
nothing else in the artifact changed, and all six rubric classes now pass on the revised bytes.
No finding survives at blocking severity; two non-blocking observations are recorded in §6.

- **Artifact (revised):** `examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.pascard` — 49 lines, sha256 `ba23eeee00c50abbcc58f7e15311bf1ac0cd564ab674cee7ab7f684c089037fe` (my `shasum -a 256` run = the ask's pinned hash = the coverage ledger's `artifact_sha256`, which I read at `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, CU-032 pascard row). Worktree bytes are identical to `HEAD` (`git diff --stat HEAD -- <artifact>` → empty).
- **As-then-reviewed round-1 bytes:** reconstructed with `git show be17e1b92:<artifact>` → sha256 `ba711e86dedaed0da9c4462eb6840225f7e272c086922d0ba26add33b98e1b4c` = the round-1 dossier's `SHA256SUMS:5` pin ✓ (so my diff is against exactly the bytes my predecessor scored). The revise landed in commit `2a316f449`.
- **Corpus source of record:** `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/fullstack/scalus/SimpleWalletTransactions.scala` — re-read in full this session (89 lines), sha256 `689b3c2f93c969dc9a0f3bcb22247c55b529adfa6fb2a1a5482a708837f5e359` (my run = SOURCE.md:9 = artifact header:32 = round-1 dossier pin). Corpus opened read-only; no corpus code executed.
- **Companions audited as claims, none credited as proof:** `SOURCE.md` (sha256 `5ee8b6e0…`, **unchanged** since round 1), `LIMITATIONS.md` (sha256 `46ef8c7f…`, **unchanged** since round 1), `VERIFICATION.md` (sha256 `de7e44a2…`, regenerated 2026-09-23, changed from round-1's `e1846fc0…`).
- **Authorities read this session:** `REVIEW-RUBRIC.md` (full), `sections/pascard.md` (full, 384 lines), locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard` (full; sha256 `3a8ae2ce…` = plan §5 pin at `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:180`), FC07 `examples/family/contracts/FC07-gift-simple/pascard/port.pascard` (full), FC00/FC01-claim (read; all 12 canonical examples parsed), Phase 8 `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab…` = plan §5 pin at plan:46,178; FAM-1 / LD-P2 / PasCard locked-boundary / PasCard-boundary / definition-of-done passages extracted and read this session), `WORK-ORDER-TEMPLATE.md` §7 (header key law), `HARNESS.md` (pascard baseline rows :54, :71), plan §8 A1–A11 and §9 rubric text, round-1 dossier `REVIEW.md` (full).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; date 2026-09-23; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; pilot **RE-REVIEW round 2** (plan L-5: revise round 1 of ≤2 already spent — this is the final round for this artifact). Reviewer is not the author and not the round-1 reviewer instance (plan I-6/L-5: fresh spawn per artifact per round).
- Bias control: the translator's self-report is not in the repo and was not requested or reconstructed. The revise lane's output was audited only through the bytes it produced and the controller-owned companions; SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims and checked against the corpus source, the corpus manifests, the authorities, and my own command runs.
- Writes: only this dossier directory (`…/reviews/pilot-r2/CU-032-cardano-foundation-template-simple-walle-pascard/`: `REVIEW.md`, `SHA256SUMS`). No campaign ledger, `src/`, `test/`, `examples/`, `Makefile`, or `lode/language-family/locked-surface-migration-2026-09-14/` file was created, modified, or staged by me — `git status --porcelain` at the end of my session shows only the pre-existing dirty `locked-surface-migration-2026-09-14/migration-ledger.json` (dirty before I started, per the session's opening git snapshot), the harness's `.zcode/`, and my new `reviews/pilot-r2/` directory. No `dune build`, no `make`, no branch switch, no artifact modification. Scratch writes were confined to `/tmp/cu032-r1.pascard` and `/tmp/cu032-r2-parse.err` (outside the repo).

## 1. Round-1 correction verification (each blocking finding, against the prescribed text)

The complete byte-level delta between the round-1-reviewed artifact and the revised artifact is
two hunks (`diff -u` of `git show be17e1b92:<artifact>` against the worktree file, run this
session; exit 1 = differences present, as expected):

```
@@ -1,6 +1,7 @@
 (** Family CU-032 simple wallet: owner-signature spending authorization
     (Cardano Foundation Scalus template, wallet/authorization). One
-    artifact over the locked PasCard surface. The source defines no
+    artifact under the locked PasCard surface, route-register forms
+    (FC07 shell). The source defines no
@@ -39,11 +40,10 @@
 program CardanoFoundationTemplateSimpleWallet;
 plutus v3
 purpose spending
-params Context
-type SimpleWalletDatum record
-  owner: PaymentKeyHash;
-end;
+type SimpleWalletDatum record owner:PaymentKeyHash
+params Context: ScriptContext of SimpleWalletDatum
+redeemer _
 begin
-  require Context.Tx.SignedBy(Datum.owner);
+  require Context.Tx.SignedBy(Context.Datum.owner);
   accept
 end.
```

| Round-1 finding | Prescription | Applied? | Evidence |
|---|---|---|---|
| **F-1 (blocking, class 2)** — unsanctioned shell composition (`plutus v3` + untyped `params Context` + FC01-style multi-line record), attested in no sanctioned source; the 43:1 `[PC-PARSE]` rejection stemmed from it, so A6 credit was unavailable | Correction **(a) preferred** — replace artifact :39-49 with the FC07-exact clause set (10 lines, quoted verbatim in round-1 REVIEW.md:91-102) | **Yes — byte-for-byte identical to the prescribed block.** `diff <(sed -n '92,101p' <r1 REVIEW.md> \| sed 's/^  //') <(sed -n '40,49p' <artifact>)` → **exit 0** (no output). Not "differently-but-equivalently": exactly as written, including the preferred option (a) over alternative (b), the single-line record spelling `owner:PaymentKeyHash`, the typed params, `redeemer _`, and the qualified `Context.Datum.owner` access. | artifact:40-49; round-1 dossier:91-104; my diff run (§7 check 6) |
| **F-2 (quality, class 3)** — the file read as FC01-claim with FC07's header lines grafted on; discharge by the same rewrite | Same rewrite as F-1 | **Yes — discharged.** The code section is now clause-shape-identical to FC07 port.pascard:1-10: normalizing only the four names (program `FamilyGiftSimple`→`CardanoFoundationTemplateSimpleWallet`, datum type `GiftDatum`→`SimpleWalletDatum`, field `beneficiary`→`owner`, field type `PubKeyHash`→`PaymentKeyHash`) makes `diff` of FC07:1-10 against artifact:40-49 **exit 0** — zero structural difference. The file now reads exactly like a canonical example, which is what A4 asks. | my shape-diff run (§7 check 7); FC07:1-10; artifact:40-49 |
| **F-3 (precision, class 4)** — header :2-3 "One artifact **over** the locked PasCard surface." imprecise for a route-register file; amend to name the register, prescribed wording "…under the locked PasCard surface, route-register forms (FC07 shell)." | Header comment amendment, no code change | **Yes — the prescribed sentence appears verbatim**, wrapped across artifact:2-4 in the file's existing 4-space continuation style: "One / artifact under the locked PasCard surface, route-register forms / (FC07 shell)." Register is now named, and it names the right one (FC07), matching the sibling CU-041 pascard convention round-1 cited. | artifact:2-4; round-1 dossier:148 |
| **F-1 side-conditions** — "change nothing in the provenance header fields (:26-37) or the policy semantics"; "`plutus v3` must not be re-added" to option (b) (option (a) taken, so N/A) | Preserve A1 key block and policy | **Yes.** The twelve A1 keys are untouched and still consecutive at artifact:27-38 in the exact `WORK-ORDER-TEMPLATE.md` §7 order (`unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer`) — verified by extracting :27-38 and key-name-matching against the template list (§7 check 8). Policy semantics unchanged: still exactly one `require` (the owner-signature gate) + bare `accept`; the only code deltas are the datum-access qualification and the two FC07 declaration clauses. `git diff` shows no other hunk. | artifact:27-38, :46-49; WORK-ORDER-TEMPLATE.md:90-123 |
| **F-4 (advisory, controller-owned)** — (i) VERIFICATION.md diagnostic truncated mid-word; (ii) mechanical state `parse-rejected-route-prelock` mis-attributed the cause; (iii) systematic same-shell scope across pilot pascard artifacts | Controller re-runs the gate; expected exit 0 → plain `accepted` | **pascard parts resolved.** VERIFICATION.md:37-42 now records `exit: 0`, `mechanical state: parsed-clean`, and the **full-length** diagnostic `name: CardanoFoundationTemplateSimpleWallet | params: [Context] | body: [require-cardano; accept]` — which equals my reproduction exactly (§3). The file's new law header (:5-7) also states the A5/A6 rule correctly ("accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded parsed-clean and their A3 sanction is the reviewer's call"). Item (i) persists for the *other four* languages in this unit (adabasic `[ABAS-E2`, cabol `exampl`, cardalog `…foundation-templat` cutoffs at VERIFICATION.md:14,21,28) and item (iii) is a campaign-wide convention question — both are outside this artifact's per-artifact scope and are carried forward as controller advisories, not findings against this pascard artifact. | VERIFICATION.md:3-7, :14, :21, :28, :37-42; my parse run |

No round-1 correction was skipped, weakened, or applied in a way I had to weigh as
"different-but-equivalent". LIMITATIONS.md being byte-unchanged (hash identical to round 1) is
**compliant**, not an omission: round-1's instruction was "update LIMITATIONS.md only as F-3
below requires", and F-3 required a header-comment amendment only. I re-audited every pascard
LIMITATIONS entry against the *revised* artifact anyway (§4, class 4) — none went stale.

## 2. Class 2 re-score: surface legality — PASS (was blocking)

Every clause of the revised file, judged by sanction (A3), not by route behavior:

| Artifact line | Form | Sanction (read this session) |
|---|---|---|
| :1-38 | `(** … *)` provenance header, prose + twelve A1 keys | PAS-02 (`sections/pascard.md:62-81`, FC05/FC06 form); keys per `WORK-ORDER-TEMPLATE.md:90-118` (plan A1) |
| :40 | `program CardanoFoundationTemplateSimpleWallet;` | PAS-01 (:31-60); one `program` per file — `grep -c "^program "` = **1**; name per PAS-14 (:329-345, PascalCase from the unit slug) |
| :41 | `plutus v3` (no semicolon) | PAS-03 (:83-96); sole attestation of this spelling is FC07:2 (my grep: `plutus` occurs only at FC07:2 and fixture:3 `plutus v3;`) — the fixture's semicolon spelling is *not* mixed in |
| :42 | `purpose spending` | PAS-03, FC07:3; purpose matches corpus row (A9, §5) |
| :43 | `type SimpleWalletDatum record owner:PaymentKeyHash` (single-line) | PAS-04 (:98-120); FC07:4 is the single-line attestation; field type `PaymentKeyHash` is one of the two evidenced field types (PAS-04:120) — and is PAS-04's *preferred* spelling over FC07's `PubKeyHash` |
| :44 | `params Context: ScriptContext of SimpleWalletDatum` | PAS-05 route-register "typed-context datum" (:138-143), FC07:5 — the only typed-`params` attestation in the route register (my grep of `^params` across all 12 examples + fixture: FC07:5 is the sole `ScriptContext of …` form) |
| :45 | `redeemer _` | FC07:6 — sole attestation in fixture + all 12 examples (my grep for `redeemer`: FC05:1/FC06:1 are header prose, FC07:6 is the only clause) |
| :47 | `require Context.Tx.SignedBy(Context.Datum.owner);` | PAS-07 (:182-202) unparenthesized route-register guard; PAS-08 signer check against a datum field (:204-228); PAS-05 qualified access, FC07:8 |
| :48-49 | bare `accept` (no semicolon) + `end.` | PAS-07, PAS-01; FC07:9-10 |

**Register purity (the round-1 defect was a register hybrid):** the file now mixes nothing. My
greps over the code section find no `uses`, no `var`, no `as` cast, no parenthesized
`require(`, no `const`, no `case`, no `reject`, no `if`/`for` — i.e. no locked-register form
and no PAS-15 gap item; semicolons occur only where FC07 has them (:40 program line, :47
require line). The whole shell has a **single attested source** (FC07:1-10), so the round-1
objection — "a clause composition attested in no sanctioned source" — no longer applies: the
composition *is* FC07's, and FC07 parses exit 0 on today's route (I ran it, §3).

**A7 (no fabrication):** no host-language code, no embedded UPLC, no pseudo-import (no `uses`
at all), no expected-answer table. No string literal of any kind appears in the code section
(`sed -n '39,49p' | grep -n '"'` → no match), so no owner key hash was invented — the
round-1-verified property survives the rewrite.

**Phase 8 consistency:** FAM-1 ("One parser and one forward surface per language; no
token-based routing"), LD-P2 ("One Pascal type section; declarations never select a route") and
the definition-of-done line ("No public compile path performs token-based route selection") are
the actions round-1 cited to explain why the *old* hybrid's rejection was a pre-lock pathology
rather than A6 evidence. The revised file does not depend on that pathology either way: it is
the FC07 shell, a route-register artifact that the style guide's parse-gate note (:375-384)
says "are expected to parse", and it does parse. The locked register remains unreachable for
this unit for the reason round-1 gave and which I re-confirmed against PAS-05:147-150 (the only
sanctioned `uses` modules are the fixture's `PlutusV3, VestingDatumV1`; this unit's datum is
declared in-file as `SimpleWalletDatum`, and inventing a `uses` name for it is forbidden), so
route register is still the correct register choice — not a weakening toward the pre-lock route
(rubric §5's second prohibition is not engaged: nothing was removed to please the parser; the
era clause `plutus v3` and the purpose clause were both **kept**, and the datum field, its type
and the policy are unchanged).

## 3. Parse evidence — my own reproduction (class 6, A5) — PASS

The check this ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.pascard
name: CardanoFoundationTemplateSimpleWallet
params: [Context]
body: [require-cardano; accept]
exit=0        (stderr: 0 bytes)
```

- **exit 0**, first output line `name: CardanoFoundationTemplateSimpleWallet` — identical to the ask's recorded mechanical state and to VERIFICATION.md:40-42 (whose pipe-joined diagnostic string equals my three stdout lines exactly). Reproduced twice this session (once bare with `echo EXIT=$?`, once capturing stdout+stderr with the exit code), same result both times. **parse_clean_confirmed = true.**
- Context runs, same binary, same session: **all 12** canonical pascard examples → **exit 0** (FC00 port; FC01 port/claim/refund; FC02 port; FC03 port; FC04 port; FC05 cancel/claim/vault; FC06 port; FC07 port), and the locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` → **exit 1**, `2:5: error: [PASC-E2001] syntax error near unexpected token or incomplete construct; …` = the HARNESS.md baseline (`HARNESS.md:54, :71`). So the binary discriminates exactly as documented at base: the artifact's exit 0 is the route-register behavior the style guide predicts, not a blanket-accepting or stale parser.
- Binary freshness (I did not build — prohibited): `_build/install/default/bin/pascard` → `_build/default/src/pascard/pascard_main.exe`, mtime Sep 14 08:44; last commits touching `src/pascard/` are `2a52e488c` / `9bb88a1ce` / `ef6acafff`, all dated 2026-09-13 (i.e. older than the binary); `git status --porcelain -- src/pascard/ test/ examples/family/` → empty. No stale-executable finding.
- VERIFICATION.md's pascard block carries the baseline pin (`surface-baseline pin: 2c2700dcc…`, :4) with the command and exit code → A5 satisfied. A6 is **not** invoked: it confers `accepted-pending-route` only "if the route rejects a locked-surface form" (plan:288-292; rubric §5). Nothing was rejected, so there is no A6 limb to satisfy and no pending-route row to justify. **a6_confirmed = false**, and that is the passing value here.

## 4. All six classes re-scored on the revised bytes

**Class 1 — Fidelity (blocking): PASS.** I re-read the 89-line Scala source in full and re-traced
every policy-bearing element against the *revised* artifact, because the code section changed:

| Source | Revised artifact / record | Verdict |
|---|---|---|
| :7-13 docstring — pubkey wallet; "the owner's signature authorizes every spend"; "No Plutus contract is required" | :47 `require Context.Tx.SignedBy(Context.Datum.owner);` + :48 `accept` — the whole policy is still the owner-signature gate; the rewrite changed only the datum-access spelling (`Datum.owner` → `Context.Datum.owner`), which is the same field of the same in-file datum type under FC07's typed-context idiom (PAS-05 documents both spellings as sanctioned readings of the single datum) | ✓ no policy altered or inverted |
| :21-32 `transfer`, :37-46 `withdrawAll` — off-chain `TxBuilder.payTo/complete/sign`, UTx fold | LIMITATIONS.md pascard :64 records them as off-chain/unrepresentable; header :8-10 states the same | ✓ recorded, not silent |
| owner is a *parameter* of the source wallet (:21-30), never a literal | still datum field `SimpleWalletDatum.owner` (:43, sole field); deviation recorded at LIMITATIONS:63 + header :14-18; **no key-hash literal invented** (no string literal in :39-49) | ✓ recorded deviation, unchanged by the revise |
| :49-88 `MultiSigWallet` — `Timelock.MOf(required, owners)` (:58-59) native script, `owners: IndexedSeq[AddrKeyHash], required: Int` constructor params (:55), no literals anywhere | not translated; recorded LIMITATIONS:61-62 + header :18-24. I re-verified the two stated blockers still hold on the revised shell: FC03's const-set form (PAS-09:230-247) requires literal 56-hex owner hashes the source does not contain, and a *set-typed record field* is unattested (PAS-04:120 — evidenced field types are `PaymentKeyHash`/`Integer` only; the LD-P2 supplemental type section in Phase 8 is locked-register `type … = record` syntax, not this surface's `type X record` clause) | ✓ honest gap; judge-the-recording standard met |
| no validity-interval / value / output / mint constraint anywhere in the source | none added: :46-49 contain exactly one `require` and `accept` (verified by reading the code section, and by the FC07 shape-diff which leaves no room for an extra clause) | ✓ |
| no redeemer in either source policy | :45 `redeemer _` — unconstrained, no case dispatch (LIMITATIONS:66) | ✓ |
| purpose: source declares none; catalogue row records `"Script purpose": "Spending"` (`manifest/contracts.jsonl:32`, my grep this session) | :42 `purpose spending` + header :34 `purpose: spending` | ✓ A9, no purpose swap |

The namesake-simple-wallet subject choice (over the "going beyond the spec" multisig half,
source:49) remains defensible and its alternative remains disclosed (LIMITATIONS:69).

**Class 2 — Surface legality (blocking): PASS** (§2 in full). The round-1 blocking finding is
discharged by a byte-exact application of the prescribed correction.

**Class 3 — Idiomaticity (quality): PASS, no finding.** The file is FC07 clause-for-clause
(shape-diff exit 0, §1 F-2 row) under a PAS-02 campaign header — i.e. it reads like a canonical
example *and* carries the campaign provenance the canonical examples predate (PAS-02:80-81
explicitly requires the header despite FC00-FC04/FC07 having none). Naming per PAS-14:
PascalCase program/type, lowercase field `owner`, lowercase keywords, no snake/kebab case, no
`0x`/bech32 literals (no literals at all). Layout matches FC07's two-space body indent. Program
name derivation from the truncated slug follows the CU-029 precedent round-1 verified
(`CardanoFoundationTemplateSimpleTransfer`), and LIMITATIONS:69 discloses that CU-019's
convention differs — a flagged judgment, not an assertion.

**Class 4 — Honesty (blocking): PASS.** No overstated fidelity claim, no missing limitation, no
fake verification data; REJECT is not triggered.
- Every pascard LIMITATIONS entry (:60-67) re-audited against the revised artifact and still true: no Plutus validator in source ✓; multisig untranslated ✓; m-of-n blockers ✓ (re-verified above); owner→datum deviation ✓ (`SimpleWalletDatum.owner` still the sole field); off-chain builders ✓; no added constraints ✓; "Redeemer left unconstrained (no case dispatch)" ✓ — `redeemer _` is precisely that; "Parse gate not run [by the lane]" ✓ — the lane is barred from parsers (WORK-ORDER-TEMPLATE §9 / plan L-4), and the controller-owned VERIFICATION.md now carries the real run.
- LIMITATIONS:69 "Hash check ran: `shasum -a 256` output equals 689b3c2f…f5e359 exactly" — my independent run matches ✓. Its purpose / program-name / subject-choice items are still framed as uncertainties for the reviewer, not as facts ✓.
- VERIFICATION.md pascard block (:37-42) is truthful and now **complete** (full diagnostic, correct `parsed-clean` state) — the round-1 F-4(i)/(ii) precision complaints are gone for this language.
- Header :3-4 now names the register ("route-register forms (FC07 shell)"), so the file no longer risks being read as a locked-register pending-route artifact — F-3 discharged.
- SOURCE.md is unchanged and its pascard block (:39-43) still names the right artifact path (exists — my `ls`), purpose `spending` (= corpus row), and "Provenance verified by lane: yes" (consistent with the hash claim I re-verified).

**Class 5 — License/provenance (blocking): PASS.** Twelve A1 keys, consecutive at :27-38, exact
template order, nothing between (blank separator at :26 is the house layout — identical to
sibling CU-029 pascard :25-26). Values verified independently this session: `unit-id` = ask/directory
name ✓; `corpus-row: CC-0032` = `manifest/contracts.jsonl:32` `"ID": "CC-0032"` ✓;
`source-repo: cardano-foundation/cardano-templates` = `manifest/contract-source-map.jsonl:32`
(`repository_url …/cardano-foundation/cardano-templates`) ✓; `source-commit: cbc86fc5d5a2…` =
the corpus pin directory name ✓; `source-path` exists under that pin (I read the file at it) ✓;
`source-sha256` = my run ✓; `license: MIT` — corpus
`licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` opens "MIT License /
Copyright (c) 2025 Cardano Foundation / Permission is hereby granted…" ✓ (A8: permissive, no
GPL/AGPL, no user decision needed); `purpose: spending` = corpus row ✓ (A9); `base-commit` =
ask/SOURCE.md/plan §5 pin ✓; `date: 2026-09-22` = original translation date (the revise is
recorded separately in the coverage row's `revision: pilot-r1-revise (2026-09-23)`; leaving the
authoring date is the conservative reading and matches every sibling artifact) ✓;
`lane: pilot-cc-0032-pascard` = the campaign-wide authoring convention (all ten pilot pascard
artifacts carry `pilot-cc-0NNN-pascard` — my grep) ✓; `reviewer: queued` ✓ — correct and
*required*: `WORK-ORDER-TEMPLATE.md:122-123` "`reviewer:` is filled by the controller after
senior review. **The lane always writes the literal `reviewer: queued`.**", so the revise lane
was right not to touch it (and round-1 rightly told it not to).

**Class 6 — Parse evidence (blocking): PASS** (§3): A5 data present, correct, complete, and
reproduced by me; A6 inapplicable.

## 5. A6 / A3 determination

- **a6_confirmed = false.** A6 (plan:288-292; rubric §5) is a caveat for artifacts the current
  route *rejects* despite sanctioned locked-surface forms. This artifact's gate is **exit 0** —
  reproduced twice by me, recorded in VERIFICATION.md:40 — so neither A6 limb is reached, and
  conferring `accepted-pending-route` would be wrong (it would falsely imply a pending route
  dependency and trigger needless integration-gate re-verification).
- **A3 judged by sanction, not by route behavior** (ask, procedure step 3): the clean exit 0 is
  acceptable because every form is independently sanctioned — each clause maps to a named
  FC07 line and a PAS-nn rule (§2 table), the header to PAS-02 + WORK-ORDER-TEMPLATE §7, and
  the field type to PAS-04's evidenced list. The route agreeing is corroboration, not the
  ground of the judgment.
- **Coverage state to record: plain `accepted`** (ask's verdict law; plan A11). The ledger row
  I read currently says `state: "mechanical-gate-passed"`, `review: "REVISE (pilot round 1) —
  corrections applied; round-2 re-review queued"` — i.e. the controller has correctly not
  pre-empted this verdict; it should now become `accepted` with this review's id.

## 6. Non-blocking observations (no verdict effect; recorded for the controller)

1. **Header prose names the FC01 spelling of the gate it describes.** Artifact:11-12 says the
   policy "is rendered as the spending gate `Context.Tx.SignedBy(Datum.owner)`", while the code
   at :47 (per the prescribed FC07 correction) reads `Context.Tx.SignedBy(Context.Datum.owner)`.
   Both spellings are sanctioned readings of the same single datum field (PAS-05:138-143 cites
   FC01-claim:8 for the unqualified form and FC07:5,8 for the qualified one), so the sentence is
   imprecise rather than false, and it is *not* a class-4 or class-5 finding: the A1 key fields
   are all correct and no fidelity or verification claim is overstated. I deliberately do **not**
   make this a last-round REVISE — round-1 instructed the lane to "change nothing in the
   provenance header fields … or the policy semantics" and prescribed only the :2-3 register
   wording, so leaving :11-12 alone was obedience, not negligence, and a further revise round is
   spent (plan L-5). Controller's option at integration (T-16/T-22) or in the next wave's work
   order: allow a one-word prose touch-up (`Datum.owner` → `Context.Datum.owner`) when a
   correction changes the access spelling.
2. **Ledger `lane` field vs artifact `lane:` key.** The coverage rows for all five CU-032
   artifacts say `"lane": "pilot-cu-032-<lang>"` while every artifact header says
   `lane: pilot-cc-0032-<lang>` (uniform across all ten pilot pascard artifacts — my grep). Both
   are internally consistent; the header follows the authoring convention the work orders pinned,
   so A1 is satisfied. Not an artifact defect — flagged only so the controller can decide
   whether the two id schemes should be reconciled before the wave exit.
3. **Carry-over from round-1 F-4(i), other languages of this unit:** the adabasic/cabol/cardalog
   diagnostics in VERIFICATION.md:14, :21, :28 are still truncated mid-token. Out of my
   per-artifact scope (pascard), restated because round-1 called it systematic and it will
   matter for those artifacts' own round-2 dossiers.

## 7. Checks I ran (this session, in order)

1. `mkdir -p` this dossier; `ls -la` the round-1 dossier and the unit artifact directory (5 language artifacts + 3 companions; pascard mtime Sep 23 05:54, VERIFICATION.md Sep 23 06:07, SOURCE.md/LIMITATIONS.md Sep 22 23:16).
2. Read in full: round-1 `REVIEW.md` (223 lines) and its `SHA256SUMS`; the revised artifact (49 lines); `VERIFICATION.md`; `LIMITATIONS.md`; `SOURCE.md`; the corpus `SimpleWalletTransactions.scala` (89 lines); `REVIEW-RUBRIC.md`; `sections/pascard.md` (384 lines); locked fixture pascard (20 lines); FC07 `port.pascard` (10 lines); `WORK-ORDER-TEMPLATE.md` §7 (lines 90-130); plan A1-A11 block (lines 275-300).
3. `shasum -a 256` over artifact + 3 companions + corpus Scala source + locked fixture + PHASE8 html + `sections/pascard.md` + `REVIEW-RUBRIC.md` → artifact `ba23eeee…` (= ask pin), source `689b3c2f…` (= header/SOURCE.md/round-1 pin), fixture `3a8ae2ce…` and PHASE8 `454ed2ab…` (= plan §5 pins at plan:180 / plan:46,178), SOURCE.md `5ee8b6e0…` and LIMITATIONS.md `46ef8c7f…` (= round-1 dossier pins → unchanged), VERIFICATION.md `de7e44a2…` (≠ round-1's `e1846fc0…` → regenerated).
4. **Parse gate on the revised artifact — the ask's named command:** `_build/install/default/bin/pascard parse examples/corpus-idiomatic/…/CU-032-….pascard` → **exit 0**, stdout `name: CardanoFoundationTemplateSimpleWallet` / `params: [Context]` / `body: [require-cardano; accept]`, stderr 0 bytes. Run twice (bare + captured), identical.
5. Parse comparison batch (same binary): all 12 `examples/family/contracts/FC0*/pascard/*.pascard` → **exit 0 each**; `test/family/locked_fc01/family_vesting_claim.pascard` → **exit 1**, `2:5: error: [PASC-E2001] …` (= `HARNESS.md:54, :71` baseline).
6. Round-1-bytes reconstruction and diff: `git log --oneline -- <artifact>` (authoring `be17e1b92`, revise `2a316f449`); `git show be17e1b92:<artifact> | shasum -a 256` → `ba711e86…` = round-1 `SHA256SUMS:5` pin; `git show be17e1b92:<artifact> > /tmp/cu032-r1.pascard`; `diff -u /tmp/cu032-r1.pascard <artifact>` → the two hunks exhibited in §1; `git diff --stat HEAD -- <artifact>` → empty (worktree = HEAD).
7. Exactness checks: `diff <(sed -n '92,101p' <r1 REVIEW.md> | sed 's/^  //') <(sed -n '40,49p' <artifact>)` → **exit 0** (correction (a) byte-identical); `diff` of FC07:1-10 vs artifact:40-49 after normalizing the four names → **exit 0** (clause-shape identical); `grep -o` of the F-3 sentence in r1 REVIEW.md:148 vs artifact:2-4 → verbatim match.
8. Header/A1 checks: `sed -n '27,38p'` + key-name extraction → `unit-id corpus-row source-repo source-commit source-path source-sha256 license purpose base-commit date lane reviewer` (= template order); `sed -n '25,27p' | cat -A` → blank separator then first key; sibling CU-029 pascard layout compared (same convention).
9. A7 / register-purity greps on the code section: `"` → no match (no literals); `uses|uplc|const|var|case|reject|if |for ` → no match; `require(| as |uses |;$` → only the program line and the require line end in `;`; `grep -c "^program "` → 1.
10. Attestation greps across the 12 canonical examples + fixture: `redeemer` (FC07:6 only clause), `plutus` (FC07:2, fixture:3), `^params` (FC07:5 sole typed form; all others `params Context`).
11. Corpus manifest checks (read-only): `manifest/contracts.jsonl:32` (`"ID": "CC-0032"`, `"Script purpose": "Spending"`, `"Canonical use case": "Wallet / authorization"`); `manifest/contract-source-map.jsonl:32` (repo `cardano-foundation/cardano-templates`); `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` head (MIT grant text) + its sha256.
12. Phase 8 text extraction (python, read-only, regex strip of tags): FAM-1 ("no token-based routing"; "The caller selects the language. The compiler does not selec…"), LD-P2 ("One Pascal type section; declarations never select a route" + its supplemental `type … = record` fragment), PasCard locked-boundary row ("params plus two ordered checked as expressions"), PasCard boundary paragraph ("The exact uses, plutus v3, params, two checked as assignments, require calls, accept, and final end."), definition-of-done ("No public compile path performs token-based route selection").
13. Binary freshness / no-build evidence: `ls -la` symlink + exe (Sep 14 08:44); `git log -3 -- src/pascard/` (all 2026-09-13); `git status --porcelain -- src/pascard/ test/ examples/family/` → empty; `git log -1` HEAD `1554b0791`.
14. Coverage ledger read (read-only, advisory context only — not used as evidence for any class): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-032 pascard row → `artifact_sha256 ba23eeee…` (= my run), `parse_exit 0`, `parse_state "parsed-clean"`, `diagnostic "name: CardanoFoundationTemplateSimpleWallet"`, `state "mechanical-gate-passed"`, `review "REVISE (pilot round 1) — corrections applied; round-2 re-review queued"`, `revision "pilot-r1-revise (2026-09-23)"`; plus the four sibling-language rows for the lane-id observation (§6.2).
15. Lane-convention grep: `grep -rh "lane: " examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard | sort | uniq -c` → all ten `pilot-cc-0NNN-pascard`; `grep -rn "lane: " <unit dir>` → all five CU-032 artifacts `pilot-cc-0032-<lang>`; `grep -rn "reviewer" WORK-ORDER-TEMPLATE.md` → the controller-fills / lane-writes-`queued` law (:122-123).
16. File hygiene: `file <artifact>` → UTF-8 text; `grep -c $'\r'` → 0; `grep -n '[ \t]$'` → no match (exit 1); `tail -c 20 | xxd` → ends `end.\n`; `wc -l` → 49.
17. Wrote this `REVIEW.md` and `SHA256SUMS` (my only repo writes); final `git status --porcelain` → only the pre-existing `migration-ledger.json` modification, `.zcode/`, and `reviews/pilot-r2/`.

## 8. What I did NOT check

- No `dune build`, no `make` (prohibited by the ask); all runs used the pre-existing Sep-14 installed binary after verifying it is not stale versus `src/pascard` (check 13). No compile-to-UPLC, no execution of any artifact, no execution of corpus code (corpus read and hashed only).
- No probe files were needed this round (round-1's bisect is superseded: the prescribed correction is now the artifact's real content and I parsed the artifact itself). No writes anywhere in the repo except my dossier; `/tmp/cu032-r1.pascard` and `/tmp/cu032-r2-parse.err` are the only scratch files.
- No network fetch of the upstream repo at the pin; the local hash-verified snapshot is the evidence.
- Campaign ledgers were **read** once (check 14) for advisory context on the state label and lane-id naming; they were not used as evidence for any of the six classes, and none was modified. `campaign.lock.json` was located but not read.
- Sibling pilot-r1/r2 review dossiers for this unit's other four languages were not read (review independence); the round-1 dossier for *this* artifact was read in full because the ask makes it the correction baseline.
- `lode/language-family/locked-surface-migration-2026-09-14/` untouched and unaudited (interlock I-3); its pre-existing dirty `migration-ledger.json` is not mine.
- The translator's and the revise lane's self-reports: not in the repo, not requested, not reconstructed (bias control).
- Semantic equivalence / UPLC behavior / datum-ABI round-trip: out of scope — the campaign is style-and-coverage and the artifact makes no equivalence claim (LIMITATIONS:60).
- The other four language artifacts in the unit directory (per-artifact review scope); their VERIFICATION.md truncation is noted only as a carry-over advisory (§6.3).
- Whether the *other* nine pilot pascard artifacts have had the same F-1 correction applied: outside this ask. I record only that the systematic-scope advisory (round-1 F-4(iii)) is unchanged in status from my vantage point, since I parsed no other corpus artifact this round.

## 9. Verdict

**ACCEPT** (pilot round 2, final round for this artifact). **a6_confirmed: false** (A6
inapplicable — the route accepts). **parse_clean_confirmed: true** (exit 0, reproduced twice;
first line `name: CardanoFoundationTemplateSimpleWallet`). Coverage row: plain **`accepted`**.

Both round-1 corrections (F-1(a) FC07-exact shell; F-3 register wording) are applied
byte-for-byte as prescribed, nothing else changed, F-2 is discharged by the same rewrite, and
the pascard parts of the F-4 controller advisory are resolved in the regenerated
VERIFICATION.md. All six rubric classes pass on the revised bytes with the evidence above; the
two remaining observations (§6.1 header prose spelling, §6.2 ledger lane-id scheme) are
non-blocking and are handed to the controller, not to a revise lane — no third round is
requested or needed, and no escalation arises.
