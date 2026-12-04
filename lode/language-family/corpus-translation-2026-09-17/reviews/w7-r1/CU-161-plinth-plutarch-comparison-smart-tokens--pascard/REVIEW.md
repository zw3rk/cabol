# W7 r1 senior review — CU-161-plinth-plutarch-comparison-smart-tokens- x pascard

**VERDICT: ACCEPT** (a6_confirmed = true; the route parses the artifact clean —
plain accept, not accepted-pending-route)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md) after the Kimi allowance was exhausted.
- **Date:** 2026-09-30 review window (session 2026-10-02). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W7 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.pascard`
  (sha256 `800231f81ea73cf82f8a212d2b38fc18f6d8e20ae69a95e36038f3341b4365ce`, verified by me).
- **Corpus source of record:** `seungheonoh/plinth-plutarch-comparison` @
  `e21532661107f5d4feb380f9b1dcdf3ddb3b023f`,
  `src/SmartTokens/Contracts/ProgrammableLogicBase.hs`
  (sha256 `3720864b9d9365504baab5e9c40d5dadb6bd7d03df059811a951343f3a91d6a0`, verified by me;
  read in full, 1162 lines).
- **Style authorities applied:** `sections/pascard.md` (PAS-01..PAS-21), locked
  fixture `test/family/locked_fc01/family_vesting_claim.pascard` (sha256
  `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` re-verified),
  the FC00–FC07 canonical examples (FC05/FC06 inspected at byte level), Phase 8
  authority, prior-wave accepted precedents CU-144/CU-052/CU-143/CU-162/CU-166
  (coverage.jsonl states confirmed: all `accepted`).

Bias control (plan §9): the translator self-report was neither available nor
requested; the controller-assembled SOURCE.md/LIMITATIONS.md claims were audited
against reality and none was credited as proof — every load-bearing claim below
was re-verified from the artifact, the corpus bytes, a ledger, or a command I ran.

---

## Six rubric classes

### 1. Fidelity (blocking) — PASS

The source exports two rewarding-purpose validators plus a helper library; the
lane rendered `mkProgrammableLogicGlobal` (`ProgrammableLogicBase.hs:1064-1161`)
and recorded the sibling `mkProgrammableLogicBase` (`:1037-1058`) as narrative
only (PAS-20 subject choice, disclosed in header AND LIMITATIONS pascard §).

- **Redeemer ABI preserved (PAS-18):** artifact line 151
  `type ProgrammableLogicGlobalRedeemer = (TransferAct, SeizeAct);` keeps both
  constructors in source order. Verified against the off-pinned-path sibling types
  file `src/SmartTokens/Types/ProgrammableLogicGlobal.hs` (read by me): the Plinth
  `asData` declaration and the Plutarch twin both declare `TransferAct` first,
  `SeizeAct` second with exactly the four integer fields the header names
  (`directoryNodeIdx, inputIdxs, outputsStartIdx, lengthInputIdxs`). Constructor
  payloads are PAS-15(3) gaps (data variant with payloads) — correctly dropped,
  not fabricated.
- **Every policy leg is recorded, none silently simplified.** I traced each leg of
  both redeemer arms against my full read of the source; every line citation in
  the header and LIMITATIONS pascard section checked out — spot-verified ~30 cites,
  all accurate, including: rewarding ScriptInfo check `:1125` (source line 1125
  `isRewardingScriptInfo (pdata pscriptContext'scriptInfo)`; def `:455` `#== 2`),
  cached script from first withdrawal `:1090`, staking-witness legs `:513-517`
  (pubkey, requires `txSignedByPkh`) and `:518-523` (script, requires
  `isScriptInvokedEntries`), exact-key branch `:720-735`, covering branch
  `:705-719`, mint discipline `:783-793`/`:794-804`/`:806-809`, mint-union gate
  `:1107-1122`, output containment `:562-644` applied `:1126-1129`, SeizeAct walk
  `:938-1011`, address/field preservation `:914-929`, script-credential tag 1
  `:931-935`, delta confinement `:818-875` + `subtractTokens :328-374`, balance
  invariant `:949-1008`, issuer invocation `:1156`, node value auth `:1157`,
  `enforceNSpendRedeemers :1017-1031` applied `:1158`, length equation `:1159`,
  and the base validator's withdrawal-membership scan `:1040-1058`.
- **Expressed subset is maximal-legal:** the only surface-expressible policy
  content of this source is the redeemer ABI plus a fail-closed guard; all value
  algebra (PAS-15(12)), list walks/recursion (15(6)/(7)), credential equality
  (15(10)), arithmetic and equality operators (15(11)), and any non-spending
  purpose (15(13)) are evidenced nowhere on the surface. Each gap entry cites the
  correct PAS-15 item (I checked the numbering against `sections/pascard.md`).
- **Posture (PAS-19(b)) with net-relation sentence:** both case branches guard on
  the 56-zero placeholder signer (artifact lines 155, 159) — the PAS-21(3) DO
  placeholder (identical to CU-019:40, CU-143:130, CU-162:86, CU-166:109), which
  no real key can satisfy, so the artifact rejects every transaction. Header
  states the relation verbatim: "strictly stronger — the artifact rejects every
  transaction and accepts nothing the source accepts (a disclosed liveness
  loss…)". This is the accepted CU-143/CU-162/CU-166 convention; the divergence
  from same-domain W7 sibling CU-160 (rung (c), fail-open dead branches) is
  disclosed with reasons in LIMITATIONS pascard uncertainties — CU-160-pascard is
  itself still `authored-pending-review` (coverage.jsonl), so this is not a
  deviation from an accepted precedent.
- **Purpose never swapped:** `purpose: rewarding` in the header only (no purpose
  clause exists on this surface — gap 13); never rendered as spending/minting.
  Corroborated the rewarding deployment myself: the repo's own driver
  `withRewardingScript` sets `scbScriptInfo = RewardingScript cred`
  (`test/…/ScriptContext/Builder.hs:429-438`) and `mkGlobalTransferMintCtx` drives
  the global validator through it (`test/…/ProgrammableLogicGlobal.hs:357-363`).
- **No fabricated literals (A7):** the only literal is the disclosed placeholder
  const; no datum is declared (a rewarding endpoint reads no spend datum — the
  source's datum reads are reference-input datums inside recorded gaps).

### 2. Surface legality (blocking) — PASS

- **Shell = PAS-17(1) clauseless route register, byte-verified:** `program …;` /
  `params Context` / `const …;` / `type … = (…);` / `begin … end.` with no era,
  no `purpose`, no `uses` clause (body lines 148–163 inspected with `cat -A`: no
  stray clauses, no tabs/trailing whitespace). `const` inside the clauseless
  shell is attested by accepted precedents CU-162/CU-166 (coverage: ACCEPT W5
  r1, parsed-clean) in the identical position and value; `type A = (C0, C1);` in
  the clauseless shell is attested by CU-005/CU-017 (PAS-17(1) DO). No
  hybridization.
- **Every body form sanctioned:** enum decl = FC06:14 `type HashlockAction =
  (Claim, Refund);`; case dispatch with bare labels and exact FC05:15–26
  punctuation (non-final branch `end;`, final branch bare `end`, case bare
  `end`, program `end.`) — identical to `FC05…/vault.pascard` which I read;
  `require Context.Tx.SignedBy(signatory);` = FC01:8 route form; typed 56-hex
  const = FC02:3 / PAS-21(3) (I counted the const: exactly 56 hex zero chars).
  Exhaustive case over both declared constructors (PAS-06). No invented syntax,
  no cross-language leakage (no Aiken/PlutusTx/Haskell/opshin forms anywhere).
- **Controller gate fix audited on final bytes:** the 12-key provenance block now
  sits at the top of the leading `(** … *)` comment (lines 2–13) in canonical
  token order — byte-identical arrangement to the W7 sibling CU-160 pascard
  (post-fix, inspected) — with the terminator `*)` at the prose end (line 145)
  per PAS-02. All values verified against `units.jsonl` of record (row read:
  repo/pin/path/sha256/license BSD-3-Clause/CC-0161 all match) and the file
  digest matches the ask's expected sha256. The edit is comment-position only:
  the body (lines 148–163) is untouched and every record the lane expressed
  (posture, subject choice, gap register, net relation) survives intact. I found
  no finding introduced or masked by the fix.
- **Route behavior:** the artifact parses clean (see class 6) — expected for a
  route-register artifact per the style-guide parse-gate note; A3 judged by
  sanction (above), not by route acceptance.

### 3. Idiomaticity (quality) — PASS

Reads like the canonical FC05/FC06 pattern: PascalCase program name derived from
the unit slug (`PlinthPlutarchComparisonSmartTokens`, diagnostic-confirmed),
lowercase typed const (`signatory` per PAS-14), PascalCase type name, one
`require` per line, final bare `accept`, 2-space indentation matching the
examples. Header narrative carries contract identity, subject choice, per-leg
source mapping with line cites, posture and net relation — the FC06
header-records-intent convention (PAS-10 analog) done thoroughly. No
non-idiomatic-but-legal constructs found.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited;
none overstated, none fabricated:

- Source sha256 claim — re-hashed by me, matches.
- "Provenance verified by lane: yes" — consistent with the verified hash.
- VERIFICATION pascard row (exit 0, parsed-clean, first diagnostic
  `name: PlinthPlutarchComparisonSmartTokens`) — reproduced by me exactly (below).
- "Snapshot has no LICENSE file; the cabal corroborates" — verified: no
  LICENSE/COPYING in the pinned snapshot root listing; `plinth-plutarch-paper-code.cabal`
  declares `license: BSD-3-Clause`. The W7 user-ruling promotion is disclosed in
  LIMITATIONS and recorded in `units.jsonl` ("only evidence is cabal
  'license: BSD-3-Clause' … PROMOTED 2026-09-23: explicit user license decision").
- "order TransferAct=0/SeizeAct=1 per sibling types file :51-61/:70-80" — verified
  by reading that file (order and fields correct; ranges match the file's layout).
- The lane honestly recorded "Parse gate not run per the work order" while
  VERIFICATION.md attributes the run to the controller re-gate — coherent
  division of labor, no fabricated lane verification data.
- Reviewed nuance (not a finding): the header's "demands the rewarding ScriptInfo,
  constr 2" repeats the source function's own name and the row's curated purpose;
  the standard V3 ScriptInfo encoding would tag index 2 as certifying, an upstream
  quirk which the unit's shared LIMITATIONS.md discloses in the adabasic section
  ("index 2 would be the certifying envelope — while the repo's own drivers drive
  the validator with RewardingScript envelopes"). No rendered policy in this cell
  depends on the tag (the check is a recorded gap 13), the drivers corroborate the
  rewarding intent (verified, class 1), and the purpose is never swapped — so no
  overstatement in this cell's claims.

### 5. License/provenance (blocking) — PASS

Artifact header carries all 12 keys (lines 2–13): unit-id, corpus-row CC-0161,
source-repo, source-commit, source-path, source-sha256 (verified equal to the
actual source hash), license `BSD-3-Clause` (the user-ruled value recorded
verbatim — disclosure judged, the underlying license question settled by the user
per the ask), purpose, base-commit (matches the ask), date 2026-09-30, lane
`w7-cu-0161-pascard` (matches coverage.jsonl), reviewer `queued` — correct for a
first-round artifact. SOURCE.md carries the same fields. No GPL/AGPL issue; the
promotion disclosure is present and accurate.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the pascard mechanical gate (exit 0, parsed-clean, first
diagnostic `name: PlinthPlutarchComparisonSmartTokens`). I reproduced it myself
from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.pascard
name: PlinthPlutarchComparisonSmartTokens
params: [Context]
body: [case]
EXIT=0
```

Matches the recorded state exactly (exit 0; first diagnostic line identical).

**A6 determination:** every form the artifact uses is authority-sanctioned
(class 2), and there is no parse failure to reproduce — the clean parse was
reproduced and logged above. a6_confirmed = **true**; since the route accepts
(pars-clean), the artifact is a plain accept, not accepted-pending-route.

---

## Checks run (all by me, this session)

1. `shasum -a 256` on artifact and pinned source — both match the expected digests.
2. Full read of `ProgrammableLogicBase.hs` (1162 lines) + sibling
   `Types/ProgrammableLogicGlobal.hs` (ABI order/fields) + repo driver
   `Builder.hs:429-438` / `ProgrammableLogicGlobal.hs:352-368` (rewarding envelopes).
3. Parse gate reproduction (command + output above).
4. Byte-level inspection of the artifact body (`cat -A`), header position/order,
   and const hex length (56).
5. Read of FC05 `vault.pascard`, FC06 `port.pascard` (case/type forms); sha256 of
   the locked fixture re-verified against the style guide pin.
6. Ledger reads (read-only): `coverage.jsonl` rows for CU-052/143/144/160/161/162/166
   pascard (precedent acceptance + this lane/state), `units.jsonl` CU-161 row
   (provenance/license/promotion).
7. Precedent artifact reads: CU-143/144/160/162/166 pascard shells and CU-160
   post-fix header block.
8. Existence/mention check of `waves/W7-makeup-selection.md`; snapshot root listing
   (no LICENSE) + cabal license line.

## What I did NOT check

- I did not run the other four language routes on their artifacts (other cells'
  reviews); the pascard VERIFICATION rows for cabol/adabasic/karda/cardalog were
  read but not re-executed.
- I did not verify the pinned Plutus/Plinth dependency version's ScriptInfo
  constructor encoding (the constr-2/rewarding nuance, class 4) — no policy in
  this cell depends on it; the unit's adabasic section already discloses it.
- I did not check the two sibling type files' sha256 values (48cb823e…, 8d729d13…)
  named in the cabol lane's uncertainties — cabol-cell material, outside this
  pascard review; the ABI facts I needed I verified by reading the file.
- No dune build/make was run (forbidden by the ask); the pascard binary was
  already present at `_build/install/default/bin/pascard` and worked.

## Notes for the controller (non-blocking)

- Posture reconciliation at unit level: pascard rung (b) fail-closed vs the cabol
  lane's explicitly weaker-than-source rendering (LIMITATIONS cabol: "net
  acceptance relation: strictly WEAKER than source") vs cardalog rung (b)
  reject-all vs karda no-export — per the review law this is a reconciliation
  item across the unit's languages, not a per-cell defect; each cell's choice is
  disclosed with its reasoning.
- The `constr 2` encoding nuance (class 4) is disclosed in the unit's adabasic
  section only; if a future round touches the pascard header, mirroring one clause
  there would be a nicety, not a requirement.

Verdict: **ACCEPT** — zero findings in all six classes.
