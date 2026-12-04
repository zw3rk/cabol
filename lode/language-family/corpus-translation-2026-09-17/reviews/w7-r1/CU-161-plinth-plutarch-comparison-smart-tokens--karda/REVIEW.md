# W7 r1 senior review — CU-161-plinth-plutarch-comparison-smart-tokens- x karda

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed true and the base-commit route rejects)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date
  2026-09-30; W7 review round 1 (campaign plan T-21); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.karda`
  (sha256 `d3e18dcc8dbfd24d210a1187160c89696342df76f8263a66546fff635ae33f4c`, verified this session).
- **Source of record:** `repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/SmartTokens/Contracts/ProgrammableLogicBase.hs`,
  read in full (1162 lines); sha256 `3720864b9d9365504baab5e9c40d5dadb6bd7d03df059811a951343f3a91d6a0`
  verified this session. Corpus row CC-0161, category Programmable tokens, BSD-3-Clause.

## Rubric scoring

### 1. Fidelity — PASS (blocking)

Every policy-bearing decision of the source is either rendered as one of the eight kernels or
recorded as a gap with accurate line cites. I checked ~45 of the artifact's source-line citations
against the pinned file; all were accurate. The eight kernels against their sources:

- `credInWithdrawals` (`present:cred in withdrawalCreds`) — hasCred's head-then-tail walk
  (:1045-1057) and isScriptInvokedEntries (:433-451) are both membership over withdrawal
  credentials; the flattening is disclosed in the kernel comment and LIMITATIONS.
- `signedByOwner` (`(ownerPkh) in tx`signatories`) — txSignedByPkh = pelem (:457-459), used at
  :515; signatories are a documented checked view (fixture:4, KRD-06/KRD-10).
- `transferScriptMatches` (`transferScript=cachedScript`) — :722 `#==` equality.
- `nodeMatchesKey` (`nodeKey=currentCs`) — :724 and :783 `#==`.
- `firstNonAdaIsCs` — :468-470 first non-Ada CS equality.
- `intervalBrackets` (`below&above` over `nodeKey<currentCs`, `currentCs<nodeNext`) — :704/:707
  and :796-797, operand order preserved exactly as written in the source.
- `qtysCovered` (`&/actualQtys>=requiredQtys`) — tokenPairsContain's per-pair :396
  `actualQty #>= requiredQty` in the source's own operand order; empty-vector and
  negative-required arms (:397-403) recorded, not claimed.
- `qtySufficient` (`actualQty>=requiredQty`) — :571-572 and :587.

Unrendered legs are all recorded, none silent: CONTEXT-VIEWS (wdrl :1040-1041, mint :1108/:1145,
reference inputs :1080, outputs :1128, redeemers map :1158 — none has a sanctioned TxInfo view per
KRD-15(5),(6)), REDEEMER-DISPATCH (:1088-1131), RECURSION-ALGEBRA (:71-120, :140-374, :817-875),
TRAVERSALS (:486-644, :650-811, :881-1011 — includes the corresponding-pair address/fields
equality :917-921 and the credential equalities :509/:550/:915), CONSTR-DECODE (:453-455, :1020-1029,
:1159), WD-DISJUNCTION (:722-723). Purpose never swapped: no entry registered; the header states
rewarding and LIMITATIONS honestly discloses that the base endpoint's rewarding deployment is
inference from the Plinth twin (:604-613, `DMap.member stakeCred wdrl` — verified in the twin this
session), not stated in the pinned file. The twin file's sha256
(`e6df97298c04fe63f3b8ef3a06c3e39bc6a01e8c2ec6a0123fee0e3a9cd51161`) and its cited line ranges
(:211-213, :403-417, :455-468, :584-597, :700, :705-711) were all verified. The "Time mapping"
claim ("no validity-interval or POSIX construct occurs in the pinned file") was verified by grep —
true. Net acceptance relation stated per KRD-17 ("neither weaker nor stronger", no entry registered).

### 2. Surface legality — PASS (blocking)

The artifact's entire code surface is eight kernels (artifact lines 191-282; every other line is a
slash comment). Each form is sanctioned: slash comments (fixture:1; Phase 8 freeze list "q slash
comments", authority lines 1266-1269); `name:{[p;q] … };` lambdas (fixture:3-7; freeze list
"lambdas"); `binding:expr;` semicolon sequencing (fixture:4-5); `x in vector` membership
(fixture:4); `tx`signatories` symbol-key lookup on a documented checked view (fixture:4, KRD-06);
parenthesized operand left of an infix operator (fixture:4); `>=` (fixture:5); `<` (KRD-16);
`=` equality (authority line 118 sanctions shared "comparison operators"; accepted precedent
CU-166 `.karda:119-120` `outer:delegTag=1`); scalar `&` conjunction (accepted precedents
CU-060 `.karda:160` `active:hashMatches&lowerInside&upperInside`, CU-166 `.karda:121`);
`&/` reduction over a comparison mask (KRD-08 `&/0<amounts`; accepted CU-162 `.karda:134`
`allHolds:&/actual>=expecteds` — the identical shape); bare-name Boolean lambda result (accepted
CU-084 `.karda:57-61`). No module/`imports:`/`constrType`/`cast`/combinator use — matching the
frozen extension list and the accepted CU-162/CU-166/CU-084 no-import/no-export arrangement for
non-spending purposes. Scans found: no non-ASCII, no pre-lock forms (`plutus:`, `on Tag:`, percent
comments, dot paths), no dossier algebra (`select`/`join`/`align`/`lookup[`/`covers`/`0v`), no
cross-language leakage — the only textual hits for banned words are inside comment prose. Route
behavior was reproduced and is evidence, not a defect (see §6).

### 3. Idiomaticity — PASS with one minor note (quality)

Naming is KRD-11-conformant (lowerCamelCase kernels; short lowercase per-leg bindings
`present`/`signed`/`matches`/`below`/`above`/`bracket`/`covered`/`sufficient`); the kernel-only
no-export arrangement and comment style follow the accepted CU-084/CU-162/CU-166 family idiom.

- **Finding (minor, non-blocking): citation hygiene.** The artifact cites "the CU-083 device" and
  "the CU-115 withdrawalInvoked shape" as idiom support (artifact lines 171-172, 188-189), but both
  are same-wave W7 artifacts still pending review — coverage.jsonl records lanes `w7-cu-0083-karda`
  and `w7-cu-0115-karda`, state `authored-pending-review`, review `queued (W7 r1)` — not accepted
  precedent. Likewise the "CU-088/CU-060/CU-115 note" (line 158) is verifiable in CU-060 `.karda:108`
  and CU-115 `.karda:129` but not in CU-088's text. No legality rests on these cites: the same
  claims are grounded in fixture:4, the accepted CU-166/CU-060/CU-162 precedents, and my own sweep
  (below). No correction required for acceptance; future lanes should cite only accepted artifacts
  or the primary authorities as attestation.

### 4. Honesty — PASS (blocking)

Every testable claim in SOURCE.md/LIMITATIONS.md (karda sections) and the artifact header was
audited and held: both sha256s; the twin's hash and line cites; the "no time fence" grep; the
"no accepted karda artifact spells scalar |" claim (verified independently: an awk sweep of every
code line of every `*.karda` in the campaign corpus found zero `|` occurrences); the
empty-vector-unattested note for `qtysCovered` (mirrors accepted CU-162's own honest note verbatim);
the license-promotion disclosure (W7 user-ruling row — judged as disclosure, and it is present in
SOURCE.md, the header, and LIMITATIONS); the purpose-inference disclosure for
mkProgrammableLogicBase; the "I ran no compiler" lane statement, with the controller gate honestly
recorded in VERIFICATION.md rather than claimed as a lane run; the interlock claim (only the
.karda written). No overstated fidelity, no missing limitation found, no fabricated verification
data — VERIFICATION.md's karda diagnostic matches my own reproduction exactly.

### 5. License / provenance — PASS (blocking)

The artifact header carries all twelve keys, each verified against the ledgers and the ask:
unit-id, corpus-row CC-0161, repo, pin `e215326…`, path, source sha256 (verified), license
`BSD-3-Clause` (recorded verbatim; units.jsonl row 145 records the 2026-09-23 user ruling and the
promotion basis — disclosure adequate, underlying question settled by the user 2026-09-30), base
commit `2c2700dcc…` (matches ask and ledger), date 2026-09-30, lane `w7-cu-0161-karda` (matches
coverage.jsonl:739). Reviewer field reads `queued (a senior review is pending; you never
self-accept)` — the value is `queued` with an explanatory parenthetical that neither fills a
reviewer id nor self-accepts; this exact spelling was carried by CU-162 through its W5-r1 ACCEPT,
so it is an accepted family convention, not a defect (plain `queued` would be the stricter letter
for a round-1 artifact).

### 6. Parse evidence — PASS (blocking); A6 confirmed

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Baseline corroboration: the locked fixture `test/family/locked_fc01/family_vesting_claim.karda`
(sha256 `ad279f33…`, verified) exits 1 with the byte-identical diagnostic — the rejection is
route-level (pre-lock route), not artifact-specific. VERIFICATION.md's karda record (command via
`_build/install/default/bin/karda`, exit 1, `parse-rejected-route-prelock`, first diagnostic line
`karda syntax line 1, column 1-line 1, column 1: unexpected character`) matches my reproduction
exactly.

**a6_confirmed = true**: every locked-surface form the artifact uses is authority-sanctioned
(fixture + Phase 8 freeze list + KRD rules + accepted precedents, §2) AND the parse failure is
reproduced and logged (this section).

## Findings

1. **(minor, non-blocking — idiomaticity)** Citation hygiene: CU-083/CU-115 cited as idiom
   corroboration are same-wave W7 artifacts pending review (coverage.jsonl: `w7-cu-0083-karda`,
   `w7-cu-0115-karda`, `queued (W7 r1)`), and the CU-088 leg of the "CU-088/CU-060/CU-115 note" is
   not verbatim in CU-088. Evidence: artifact lines 158, 169, 171-172, 188-189; coverage.jsonl
   lanes above; CU-060 `.karda:108`; CU-115 `.karda:129`. All operative claims independently hold.
2. **(observation, no action)** Reviewer field carries a parenthetical beyond bare `queued`
   (artifact line 12); identical spelling accepted on CU-162 in W5-r1; value remains queued, no
   self-acceptance.
3. **(observation, unit-level reconciliation item)** The unit's adabasic sibling flags a Plutus V3
   ScriptInfo constructor-order question (constr 2 read as Certifying in one ordering) against this
   cell's constr-2-is-rewarding reading. The karda cell's story is repo-corroborated (the twin's
   typed check at ProgrammableLogicBasePlinth.hs:211-213 uses the same index 2, and the repo's
   driver `withRewardingScript` exists at
   `test/ProgrammableTokens/Test/ScriptContext/Builder.hs:429`) and its inference basis is
   disclosed in LIMITATIONS. Per the ask, unit-level posture divergence is a controller
   reconciliation item, not a per-cell defect.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `d3e18dcc…ae33f4c` (matches ask and coverage.jsonl:739).
2. `shasum -a 256` pinned source → `3720864b…a91d6a0` (matches expected; read the file in full).
3. `shasum -a 256` Plinth twin → `e6df9729…d51161` (matches artifact's variant-record claim).
4. Twin line-range spot checks via sed (205-220, 600-615, 698-712, 185-205, 403-417, 455-468,
   584-597) — all cited content present.
5. Grep of pinned source for validity/POSIX/interval/time constructs → none (artifact claim true).
6. `shasum -a 256` locked fixture → `ad279f33…b6153` (matches style guide); `shasum -a 256`
   PHASE8-DESIGN-ACTIONS.html → `454ed2ab…f9bf4` (matches style guide citation).
7. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic reproduced (§6).
8. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` →
   exit 1, identical diagnostic (baseline).
9. Read units.jsonl row 145 (CC-0161 license-promotion record) and coverage.jsonl:736-740 (this
   unit's five lanes; karda lane id, artifact hash, parse state) — read-only.
10. review-log.jsonl precedent acceptances confirmed: CU-084, CU-201, CU-088, CU-060, CU-162,
    CU-166 x karda all ACCEPT (CU-162/CU-166 W5-r1 with a6_confirmed true).
11. awk sweep of every code (non-comment) line of every `*.karda` under
    `examples/corpus-idiomatic/cardano-2026-08-29/` for `|` → zero occurrences (verifies the
    artifact's "no accepted karda artifact spells scalar |" claim).
12. Non-ASCII and banned/pre-lock token scan of the artifact (code and comments) → clean; all
    banned-word hits are comment prose only.
13. Corpus test grep: `withRewardingScript` at
    `test/ProgrammableTokens/Test/ScriptContext/Builder.hs:429` (corroborates the unit's purpose
    story).
14. Style-guide and authority reading: sections/karda.md in full; locked fixture in full;
    PHASE8-DESIGN-ACTIONS.html lines 110-121 and 1265-1272.

## Not checked

- No dune/make builds (forbidden by the ask); the parse gate used the prebuilt
  `_build/install/default/bin/karda` binary exactly as the ask instructed.
- The unit's four sibling-language artifacts (cabol/pascard/adabasic/cardalog) — out of scope for
  this per-cell review; only their ledger rows and the cross-lane purpose/encoding observations
  were read.
- The Plutus V3 ScriptInfo constructor-order question was not independently adjudicated (a
  library-version fact outside this repo); recorded as a unit-level reconciliation item (Finding 3).
- The lane's "I wrote only the .karda" interlock claim was not verified beyond observing the unit
  directory's file set.
- The translator self-report was not requested and not reconstructed (bias control, plan §9); all
  audited claims were tested against the artifact, the corpus, the ledgers and the authorities.
