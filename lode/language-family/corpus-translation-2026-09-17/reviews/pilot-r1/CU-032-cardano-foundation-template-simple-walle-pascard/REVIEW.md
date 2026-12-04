# Senior review (pilot round 1, T-14) — CU-032-cardano-foundation-template-simple-walle × pascard

**VERDICT: REVISE** — **a6_confirmed: false**. Fidelity, honesty, license/provenance and
parse-evidence classes pass with notes; the blocking finding is class 2 (surface legality):
the artifact's file shell pairs `plutus v3` with untyped `params Context` and an FC01-style
multi-line record — a clause composition attested in **no** sanctioned source — and the
route rejection at 43:1 stems from that unsanctioned composition, not from a locked-surface
form (rubric §5: "Never credit an artifact whose rejection stems from an unsanctioned
construct"). Two exact corrections are prescribed below, **both verified to parse exit 0
today** with the artifact's provenance header intact, so the fix is mechanical and is not a
weakening toward the pre-lock route. This is revise round 1 of ≤2 (plan L-5).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.pascard` — 49 lines, sha256 `ba711e86dedaed0da9c4462eb6840225f7e272c086922d0ba26add33b98e1b4c` (my `shasum -a 256` run = the ask's pinned hash).
- **Corpus source of record:** `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/fullstack/scalus/SimpleWalletTransactions.scala` — read in full (89 lines), sha256 `689b3c2f93c969dc9a0f3bcb22247c55b529adfa6fb2a1a5482a708837f5e359` (my run = SOURCE.md = artifact header:31 = the ask's expected hash).
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in the same directory, all read in full this session.
- **Authorities read in full this session:** `REVIEW-RUBRIC.md`; `sections/pascard.md` (diff-verified byte-identical to the `## pascard` section of assembled `STYLE-GUIDE.md`); locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard` (sha256 `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` = plan §5 pin); all 12 canonical pascard examples under `examples/family/contracts/FC00…FC07`; Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = plan §5 pin; FAM-1, FAM-2, LD-P2 and the PasCard locked-boundary row re-verified in its text); campaign plan `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` (§2.2, §8 A1–A12, §9); `HARNESS.md`; `WORK-ORDER-TEMPLATE.md`.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; pilot review round 1 (campaign plan T-14). Reviewer is not the author (plan I-6/L-5).
- Bias control: the translator's self-report is not in the repo and was not requested or reconstructed. SOURCE.md/LIMITATIONS.md were treated as claims and audited against the source file, the corpus manifests, the authorities, and my own command runs; none was credited as proof.
- Writes: only this dossier directory (`…/reviews/pilot-r1/CU-032-cardano-foundation-template-simple-walle-pascard/`: `REVIEW.md`, `SHA256SUMS`). No campaign ledger, `src/`, `test/`, `examples/`, `Makefile`, coverage/readiness file, or locked-surface-migration dossier was created, modified, or staged. Corpus read and hashed only, never executed. No `dune build`, no `make`, no branch switch. Parse-probe files were written only under `/tmp/pc-parse-probe/` (outside the repo).

## 1. Fidelity (class 1) — PASS

Source read in full this session; every policy-bearing element traced:

| Source (SimpleWalletTransactions.scala) | Artifact / record | Verdict |
|---|---|---|
| :7-13 docstring — pubkey wallet; "the owner's signature authorizes every spend… No Plutus contract is required" | artifact:47 `require Context.Tx.SignedBy(Datum.owner);` + :48 `accept` — the whole policy is the owner-signature gate | ✓ |
| :21-32 `transfer` (payTo recipient, change to owner, sign) and :37-46 `withdrawAll` (spend every UTxO, sign) — off-chain TxBuilder mechanics | LIMITATIONS.md pascard :64 records them as off-chain/unrepresentable; header :6-9 states the same | ✓ recorded, not silent |
| owner is a *parameter* of the source wallet (:21-30, wallet configuration), never a literal | artifact moves it to datum field `SimpleWalletDatum.owner` (:43-45); recorded as intentional deviation LIMITATIONS:63 + header :13-17; **no key-hash literal invented** (artifact code :39-49 contains no string literal at all) | ✓ recorded deviation |
| :49-88 `MultiSigWallet` — `Timelock.MOf(required, owners)` m-of-n native script, owners/required constructor parameters (:55) with no literals | not translated; recorded LIMITATIONS:61-62 + header :17-24. Justification verified: one program per file is PAS-01 law ("Never put two `program` blocks in one file"); the FC03 const-set form (PAS-09, FC03:3-4) needs literal owner hashes the source does not contain; a set-typed *datum field* is unattested (PAS-04: evidenced field types are `PaymentKeyHash`/`Integer` only) | ✓ honest gap, judge-the-recording standard met |
| no validity-interval / value / output / mint constraint anywhere in the source | none added in the artifact (single `require`, verified by reading :39-49) | ✓ |
| no redeemer in either source policy | redeemer unconstrained, no case dispatch (LIMITATIONS:66) | ✓ |
| purpose: source declares none (builder code); catalogue row CC-0032 records `"Script purpose": "Spending"` (`manifest/contracts.jsonl`, my grep this session) | artifact `purpose spending` (:41) + header `purpose: spending` (:33); the lane flagged the reading in LIMITATIONS:69 uncertainties | ✓ no purpose swap (A9) |

The one-policy choice (namesake simple wallet over the "going beyond the spec" multisig
half, source:49) is defensible and its alternative was disclosed by the lane
(LIMITATIONS:69) — no fidelity finding.

## 2. Surface legality (class 2) — **BLOCKING FINDING F-1**

**F-1 (blocking, class 2): unsanctioned shell composition; the route rejection stems from
it, so A6 `accepted-pending-route` is unavailable.**

The artifact's code (:39-49) is:

```pascard
program CardanoFoundationTemplateSimpleWallet;
plutus v3
purpose spending
params Context
type SimpleWalletDatum record
  owner: PaymentKeyHash;
end;
begin
  require Context.Tx.SignedBy(Datum.owner);
  accept
end.
```

Every clause **individually** is sanctioned: header comment (PAS-02, FC05/FC06 form),
`program …;` (PAS-01), `plutus v3` (PAS-03; FC07:2 spelling), `purpose spending` (PAS-03;
FC07:3), `params Context` (PAS-01; FC00:2/FC01:2), multi-line `type … record … end;`
(PAS-04; FC01-claim:3-6), `require Context.Tx.SignedBy(Datum.owner);` (PAS-05/07/08;
FC01-claim:8), bare `accept` + `end.` (PAS-07/01). The **composition** is not:

1. **Attestation grep (run this session):** `grep -rn "plutus" examples/family/contracts/FC0*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard` → exactly two hits: `FC07-gift-simple/pascard/port.pascard:2` and `family_vesting_claim.pascard:3`. In **both** sanctioned sources the plutus clause co-occurs with a **typed** params clause (FC07:5 `params Context: ScriptContext of GiftDatum`; fixture:4 `params ctx: PlutusV3.ScriptContext;`), and PAS-01's own register note bundles "`uses` / `plutus v3` / typed-`params`" together. No fixture, example, or authority text pairs a plutus clause with untyped `params Context`, and none pairs it with an FC01-style multi-line record.
2. **Mechanical consequence (reproduced this session):** the base-commit route selects the parser owner by token scan — `Product_compile.select_current_route` / `looks_like_script_argument_surface` (`src/pascard/product_compile.ml:499-541,617-624`): any `PLUTUS IDENT v1|v2|v3` token sends the file to the Menhir script-record owner. That owner's record grammar (`src/pascard/parser.mly:2089-2096, 2136-2141, 2273-2294`) accepts only same-line fields (`type X record f:T` — the FC07:4 form; a newlined record body reduces to zero fields and raises `[PC-PARSE] type expects 'type <Name> record field:Type …'`), and its datum access requires typed params (probe p11 below: `[PASC-E2203] Datum.owner needs a typed datum parameter`). Files **without** a plutus clause go to the canonical owner, which parses the FC01-style multi-line record. The artifact sits between the two owners: its `plutus v3` line switches it to the one parser that cannot read its record. Token-based route selection is precisely what Phase 8 FAM-1 forbids ("One parser and one forward surface per language; no token-based routing… Declarations… never select another parser") and LD-P2 corrects ("declarations never select a route") — the rejection is a pre-lock pathology triggered by an unattested clause pairing, not a locked-form rejection.
3. **Probe bisect (all run this session, `/tmp/pc-parse-probe/`, command `_build/install/default/bin/pascard parse <probe>`):**
   - probeA = artifact shell **minus** `plutus v3`/`purpose spending` → **exit 0**
   - probeB = artifact shell verbatim → **exit 1**, `5:1 [PC-PARSE] type expects 'type <Name> record field:Type …'`
   - p1 = `plutus v3` alone + params + multi-line record → **exit 1** (same diagnostic) — the plutus clause alone causes it
   - p2 = `purpose spending` first (no plutus) → **exit 1** `[PASC-P5-E010] expected params`; p5 = `params Context / purpose spending / multi-line record` (FC01+FC04 order) → **exit 0**; p6/p7 confirm canonical-owner order laws (params first; purpose not after type)
   - p3 = plutus+purpose+params+**enum** type → **exit 0** (record-specific interaction)
   - p4 = plutus+purpose+params+**single-line** record with `end;` → **exit 1** `5:36 [PASC-E2001]`; p11 = single-line record without `end;` + untyped params + `Datum.owner` → **exit 1** `45:31 [PASC-E2203] Datum.owner needs a typed datum parameter` — no minimal-diff hybrid survives either
   - FC01-claim, FC07, FC00 and **all 12** canonical pascard examples → **exit 0** (the style guide's "route-register artifacts… are expected to parse" holds for every attested shell); locked fixture → **exit 1** `2:5 [PASC-E2001]` (= HARNESS.md baseline evidence)
4. **Register classification:** the artifact is not locked-register (no `uses`, no typed params, no `var`/`as` casts, unparenthesized `require` — none of the fixture's forms; its failure is not the fixture's `2:5 [PASC-E2001]` failure), and it is not a route-register artifact in the guide's operational sense ("PAS-01 minimal shell + FC00–FC07 forms… expected to parse") because it does not parse. The style-guide parse-gate note ties `accepted-pending-route` to **locked-register** rejections; rubric §5 extends credit only when "the rejected form is sanctioned" and forbids crediting rejections "stemm[ing] from an unsanctioned construct". The rejected construct here — the FC07-header + FC01-body hybrid — has no sanction in fixture, Phase 8, or style guide. → **a6_confirmed = false**; the recorded exit-1 is a defect signal, not A6 evidence.

Note for context, not as sanction: a locked-register artifact is *not reachable* for this
unit anyway — the locked register would need `uses <datum module>` and PAS-05 forbids
inventing `uses` names (only `PlutusV3, VestingDatumV1` are sanctioned), so route-register
is the correct register choice; only the shell composition is wrong.

**Exact corrections (either one; both verified by me to parse exit 0 with the artifact's
full `(** … *)` provenance header retained):**

- **(a) preferred — FC07-exact shell (lossless: keeps era + purpose + record + policy).** Replace artifact :39-49 with the FC07 (`examples/family/contracts/FC07-gift-simple/pascard/port.pascard:1-10`) clause set:

  ```pascard
  program CardanoFoundationTemplateSimpleWallet;
  plutus v3
  purpose spending
  type SimpleWalletDatum record owner:PaymentKeyHash
  params Context: ScriptContext of SimpleWalletDatum
  redeemer _
  begin
    require Context.Tx.SignedBy(Context.Datum.owner);
    accept
  end.
  ```

  Sanction: FC07:1-10 line-for-line (single-line record per FC07:4 / PAS-04 evidence; typed params per FC07:5 / PAS-05 "typed-context datum"; `redeemer _` per FC07:6, consistent with LIMITATIONS:66 "redeemer left unconstrained"; `Context.Datum.owner` access per FC07:8 / PAS-05). Field type keeps the artifact's PAS-04-sanctioned `PaymentKeyHash` (FC07's own spelling is `PubKeyHash`; both are IDENT-legal in that slot — my probe p9 used `PaymentKeyHash`). Verified: probe p9 = artifact header :1-37 + this shell → `name: CardanoFoundationTemplateSimpleWallet / params: [Context] / body: [require-cardano; accept]`, **exit 0**.
- **(b) alternative — FC01/FC04-order shell (drops the era clause, as FC00–FC06 all do).** Replace artifact :39-49 with:

  ```pascard
  program CardanoFoundationTemplateSimpleWallet;
  params Context
  purpose spending
  type SimpleWalletDatum record
    owner: PaymentKeyHash;
  end;
  begin
    require Context.Tx.SignedBy(Datum.owner);
    accept
  end.
  ```

  Sanction: FC01-claim:1-11 (params + multi-line record + `Datum.owner` require) with `purpose spending` in FC04:2-3's after-params position. Verified: probe p12 = artifact header :1-37 + this shell → **exit 0** (and p5 without the header). `plutus v3` must not be re-added to this shell in any clause position (p1/probeB; the token scan is file-wide).

Whichever option the revise lane takes: change nothing in the provenance header fields
(:26-37) or the policy semantics; update LIMITATIONS.md only as F-3 below requires; the
controller then re-runs the gate (expected exit 0 → the coverage row becomes plain
`accepted`, **not** `accepted-pending-route`).

## 3. Idiomaticity (class 3) — finding F-2 (quality; concrete rewrite = §2 corrections)

**F-2:** the file reads as FC01-claim with FC07's two header lines grafted on; no canonical
example reads this way, and the graft is what breaks the gate (§2). A4 asks the artifact to
"read like the FC00–FC07 canonical examples" — correction (a) makes it read exactly like
FC07, correction (b) exactly like FC01+FC04. Everything else is idiomatic and needs no
change: PascalCase program/type names and lowercase field (PAS-14), `(** … *)` header block
modeled on FC05/FC06 (PAS-02), single `require` guard + bare `accept` (PAS-07), program
name derived from the unit slug with the truncated-slug expansion disclosed against
verified precedent (CU-029 `CardanoFoundationTemplateSimpleTransfer`, CU-019
`CardanoFoundationTemplateFactory` — both read this session; LIMITATIONS:69's claim that
CU-019 dropped `-aike` while CU-029 expanded is accurate).

## 4. Honesty (class 4) — PASS, with precision finding F-3 (not a REJECT trigger)

Every testable companion claim was audited; none is false:

- LIMITATIONS pascard :60-:67 — each entry verified against the source file and artifact in §1 above (no Plutus validator ✓; multisig gap and its two blockers ✓ — FC03 const-set needs literals, source:55 has none; set-typed datum field unattested per PAS-04 ✓; owner-to-datum deviation ✓; off-chain builders ✓; no added constraints ✓; unconstrained redeemer ✓; parse gate not run by the lane ✓ — consistent with WORK-ORDER-TEMPLATE §9 L-4, which bars lanes from running parsers and makes VERIFICATION.md controller-owned).
- LIMITATIONS :69 "Hash check ran: `shasum -a 256` output equals 689b3c2f…f5e359 exactly" — my independent run matches ✓.
- LIMITATIONS :69 purpose/program-name/multisig-choice uncertainties are flagged as judgments, not asserted as facts ✓ (bias-control standard met: no claim was credited without verification).
- VERIFICATION.md pascard block (:37-42) is truthful: command, `exit: 1`, diagnostic `…pascard:43:1: error: [PC-PARSE] type expects 'type <Name> r` — my reproduction is exit 1 with stderr `…pascard:43:1: error: [PC-PARSE] type expects 'type <Name> record field:Type …'`; the recorded line is an exact (mid-word truncated) prefix. No fake data.
- **F-3 (precision, fix in the same revise touch — header comment, not a code change):** artifact header :2-3 "One artifact over the locked PasCard surface." is imprecise: the file uses route-register forms only (§2.4). The sibling smoke-unit header states it exactly — CU-041 pascard :2-3 "under the locked PasCard surface, **route-register forms**". This is not class-4 dishonesty: PAS-15's own title uses "locked surface" for the union of fixture + FC examples, and the lane's LIMITATIONS is candid throughout; but the current phrasing, combined with the controller's `parse-rejected-route-prelock` state label (F-4), could mislead the integration gate into treating a route-register hybrid failure as a locked-form pending-route row. Correction: when applying F-1(a)/(b), amend header :2-3 to name the register, e.g. "…(Cardano Foundation Scalus template, wallet/authorization). One artifact under the locked PasCard surface, route-register forms (FC07 shell)." — analogous wording for option (b) ("FC01/FC04 shell").

No overstated fidelity claim, no missing limitation, no fake verification data → REJECT is
not triggered.

## 5. License/provenance (class 5) — PASS

- Twelve A1 keys, consecutive, exact order, nothing between (artifact :26-37): unit-id ✓, corpus-row `CC-0032` ✓ (= ask; = `manifest/contracts.jsonl` row ID, re-grepped), source-repo `cardano-foundation/cardano-templates` ✓ (= source-map row 32), source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓ (= ask; = the corpus pin directory name), source-path ✓ (file exists at that path under the pin), source-sha256 ✓ (my run), license `MIT` ✓ (corpus `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` contains the MIT grant text — my grep), purpose `spending` ✓, base-commit `2c2700dcc…` ✓ (= ask/SOURCE.md), date `2026-09-22` ✓, lane `pilot-cc-0032-pascard` ✓, `reviewer: queued` ✓ — correct for a first-round artifact per the ask (reviewer id is filled only after an earlier round; this unit has no prior pascard review dossier).
- SOURCE.md (:1-13) carries the same values plus category "Wallet / authorization / W1" (= catalogue `canonical_use_case`) and per-language artifact paths (all five files exist — my `ls`); "Provenance verified by lane: yes" is consistent with the lane's hash claim and my independent verification. A8: MIT is permissive; no GPL/AGPL involvement.
- Header form: `(** … *)` block with prose + A1 keys satisfies PAS-02 (FC05/FC06 precedent) and WORK-ORDER-TEMPLATE §7 (twelve consecutive key lines, controller-supplied PasCard comment prefix).

## 6. Parse evidence (class 6) — PASS on the recorded data; controller-side notes F-4

- **The check this ask names (run from `/Users/angerman/Projects/zw3rk/cabol`):**
  `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.pascard`
  → **exit 1**; stderr first diagnostic line:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.pascard:43:1: error: [PC-PARSE] type expects 'type <Name> record field:Type …'`
  — identical position, code and message prefix to VERIFICATION.md:42 and to the ask's expected first diagnostic line (`…pascard:43:1: error`). Reproduced and logged ✓ (A6 limb (b) holds; limb (a) fails per §2 → a6_confirmed false).
- **Binary not stale:** `_build/install/default/bin/pascard` → `_build/default/src/pascard/pascard_main.exe` dated Sep 14 08:44; last commit touching `src/pascard/parser.mly` is `7a3c8fbfb` (Sep 13 14:53, ancestor of HEAD `be17e1b92`); `git status --porcelain -- src/pascard/` clean. I did not build (prohibited); no missing/stale-executable finding arises.
- **F-4 (advisory, controller-owned — VERIFICATION.md is not the lane's file):** (i) the recorded diagnostic is truncated mid-word without an ellipsis marker (`type expects 'type <Name> r`) — systematic in this file (adabasic `dotted target nam`, cabol double-path cutoff, cardalog `invalid`); recommend full-length capture at T-16. (ii) The mechanical state `parse-rejected-route-prelock` attributes the rejection to locked-vs-pre-lock surface; for this pascard artifact the cause is the §2 hybrid composition under the FAM-1-forbidden token routing, and after the F-1 correction the expected state is **exit 0 / accepted**, not pending-route. (iii) **Systematic scope:** every pilot pascard artifact I inspected uses the same shell (`program …; / plutus v3 / purpose … / params Context / …`) — CU-005, CU-017, CU-019, CU-029, CU-041, CU-084, CU-112, CU-148, CU-201 (shell sections read this session); CU-029 and CU-041 re-run under parse and fail identically at their own type lines (exit 1, `[PC-PARSE] type expects 'type <Name> record field:Type …'` at CU-029:42:1 and CU-041:45:1). The same F-1 analysis will apply in their reviews; the controller may prefer one coordinated revise sweep and a pascard shell convention decision at T-16 (style-guide v1.1) over per-artifact divergence.

## 7. A6 determination

**a6_confirmed = false.** Limb (b) holds: the parse failure is reproduced by me and logged
in VERIFICATION.md (§6). Limb (a) fails: the rejection does not stem from a locked-surface
form — the artifact contains no locked-register form at all — but from the unsanctioned
`plutus v3` + untyped-`params Context` + multi-line-record composition (§2 evidence:
attestation grep, probe bisect, parser mechanism). Rubric §5: "Never credit an artifact
whose rejection stems from an unsanctioned construct." Accordingly the artifact may **not**
be recorded `accepted-pending-route`; with the F-1 correction applied it is expected to
record `accepted` on an exit-0 gate.

## 8. Checks I ran (this session, in order)

1. `ls -la` artifact directory (5 language artifacts + 3 companions present).
2. `shasum -a 256` artifact + corpus Scala source → `ba711e86…` and `689b3c2f…` (both = expected values from the ask/SOURCE.md/header).
3. Read in full: artifact (49 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, corpus `SimpleWalletTransactions.scala` (89 lines).
4. Read in full: REVIEW-RUBRIC.md, sections/pascard.md (384 lines), locked fixture pascard (20 lines), all 12 FC pascard examples, HARNESS.md, WORK-ORDER-TEMPLATE.md, campaign plan (472 lines), CU-041 CABOL round-2 smoke REVIEW.md (precedent context only — CABOL artifact, not this language).
5. `diff` of STYLE-GUIDE.md pascard section vs sections/pascard.md → identical.
6. **Parse gate on the artifact** (the ask's named command) → exit 1, `43:1 [PC-PARSE] type expects 'type <Name> record field:Type …'` (§6).
7. Parse comparisons: locked fixture → exit 1 `2:5 [PASC-E2001]` (= HARNESS baseline); FC00/FC01-claim/FC07 first, then all remaining 9 canonical examples (FC01 port/refund, FC02, FC03, FC04, FC05 vault/claim/cancel, FC06) → **exit 0 ×12**.
8. Parse of sibling pilot artifacts CU-029, CU-041 pascard → exit 1 each, same `[PC-PARSE]` diagnostic at their type lines (42:1, 45:1).
9. Probe bisect in `/tmp/pc-parse-probe/` (13 probes: probeA/B/C, p1–p7, p9, p11, p12) — contents and exits as cited in §2; p9 and p12 embed the artifact's real header :1-37 and verify both prescribed corrections exit 0.
10. Grammar/mechanism reading: `src/pascard/parser.mly` (headers/record/schema_fields/wirth rules: :1790-1860, :1925-2000, :2060-2160, :2260-2300), `src/pascard/lexer.mll:100-170`, `src/pascard/product_compile.ml:470-700` (`looks_like_script_argument_surface`, `select_current_route`, `looks_like_legacy_surface`), `src/pascard/pascard_main.ml:95-165` (`cmd_parse` via `Product_compile.parse_source`); `grep -rn "type expects" src/pascard/` → sole producer parser.mly:2140.
11. Binary freshness: `ls -la` symlink + exe mtime; `git log -1 --format=… 7a3c8fbfb` (Sep 13, ancestor of HEAD); `git status --porcelain -- src/pascard/` → clean.
12. Authority-chain hashes: `shasum -a 256` locked fixture (`3a8ae2ce…` = plan §5 pin) and PHASE8-DESIGN-ACTIONS.html (`454ed2ab…` = plan §5 pin).
13. Attestation grep `plutus` across FC examples + fixture → FC07:2 and fixture:3 only (§2.1).
14. Corpus manifest checks (read-only): `contracts.jsonl` CC-0032 row (Contract/Category/`"Script purpose": "Spending"`), `contract-source-map.jsonl:32` (repo/pin paths), `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` (MIT grant text via grep).
15. Phase 8 text extraction (python, read-only) → FAM-1 ("no token-based routing"), FAM-2 PasCard row, LD-P2 ("declarations never select a route"), PasCard locked-boundary row ("params plus two ordered checked as expressions").
16. Sibling shell survey: `sed -n '/^program/,/^begin/p'` over CU-005/017/019/084/112/148/201 pascard artifacts + CU-019/CU-005/CU-017 program-name grep (LIMITATIONS:69 naming-precedent claims verified).
17. `mkdir -p` this dossier; `shasum -a 256` of the three companions for SHA256SUMS; wrote this REVIEW.md and SHA256SUMS (my only repo writes).

## 9. What I did NOT check

- No `dune build` / `make` (prohibited by the ask); all runs used the pre-existing Sep-14 installed binary after verifying it is not stale versus `src/pascard` (check 11). No compile-to-UPLC, no execution of any artifact, no execution of corpus code (corpus read/hashed only).
- No network fetch of the upstream repo at the pin; the local hash-verified snapshot is the evidence.
- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) were **not** consulted as evidence and not modified; provenance was verified against the corpus manifests and the plan §5 pins instead.
- Sibling pilot-r1 review dossiers for this unit's other four languages exist but were deliberately not read (review independence); the CU-041 round-2 dossier I read concerns the CABOL artifact and was used only as process precedent.
- `lode/language-family/locked-surface-migration-2026-09-14/` untouched and unaudited (interlock I-3); the pre-existing dirty `migration-ledger.json` is not mine.
- The translator's self-report: not in the repo; not requested or reconstructed (bias control).
- Semantic equivalence / UPLC behavior: out of scope — the campaign is style-and-coverage and the artifact makes no equivalence claim (LIMITATIONS:60).
- Whether a future single-parser (post-FAM-1) route will accept the current hybrid shell: unknowable at base; integration-gate re-verification (T-22) will tell — one more reason the corrections target shells that pass **today**.
- The other four language artifacts in the unit directory (per-artifact review scope).

## 10. Verdict

**REVISE** (round 1 of ≤2), **a6_confirmed: false**. Blocking: F-1 (class 2) — replace
artifact :39-49 with correction (a) FC07-exact shell (preferred, lossless, probe-verified
exit 0) or (b) FC01/FC04-order shell (probe-verified exit 0); amend header :2-3 per F-3 to
name the register; change nothing else in the artifact, and nothing in the policy. Quality:
F-2 is discharged by the same rewrite. Controller advisories: F-4 (VERIFICATION.md state
label + truncated diagnostics + the systematic same-shell scope across the pilot pascard
artifacts; after correction the gate is expected exit 0 and the row becomes plain
`accepted`). Classes 1, 4, 5, 6 pass as recorded above. The revise lane is a fresh worker
with these notes attached (plan L-5); the original lane is not resumed.
