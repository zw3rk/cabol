# VERDICT: ACCEPT — CU-050-projected-nft-whirlpool × adabasic (W3 round 2, FINAL)

- reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fourth substitution, CLAUDE.md)
- date: 2026-09-28
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review time: `b91113cfa0e24ea13467ef08689266bebb3f5af8`, branch
  `integration/corpus-idiomatic-translation-20260917` (no branch switch; git read-only)
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.abas`
  sha256 `1488f3eb7b85388deec81679fa523bcea5162e3d20ecadaa56f3c6d6c5a0d8de` — **verified by my
  own `shasum -a 256` this session; matches the dispatch value** (revised bytes; round-1
  reviewed `e78a453d…`)
- a6_confirmed: **true** — every locked-surface form the artifact uses is
  fixture/authority-sanctioned (§2) and the route's parse failure is reproduced by me and
  logged in VERIFICATION.md (§6). Per the verdict law this ACCEPT records the artifact
  **accepted-pending-route**; the controller re-gates the bytes as usual when the route
  lands, and must NOT weaken the artifact to satisfy the pre-lock route.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier.
- round-1 dossier (REVISE):
  `reviews/w3-r1/CU-050-projected-nft-whirlpool-adabasic/REVIEW.md` — findings F-1, F-2.

Rubric scored: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
(sha256 `cf881b7a…`, re-hashed this session). Style authorities:
`sections/adabasic.md` (rule ids ABA-01..ABA-24, sha256 `a7f5bde4…`), the locked fixture
`test/family/locked_fc01/family_vesting_claim.abas` (sha256 `964b9604…` re-verified this
session, matches the guide's pin), the FC00–FC07 canonical examples under
`examples/family/contracts/` (FC05 `port.abas` REJECT idiom checked this session), and the
Phase 8 authority
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
(sha256 `454ed2ab…`). Bias control: the translator's and reviser's self-reports were never
requested or read; SOURCE.md / LIMITATIONS.md were audited as controller-assembled claims,
never credited as proof.

---

## 0. Corrections verification (round-1 findings → current bytes)

Round 1 returned REVISE with exactly two findings. Verified on the current bytes:

- **F-1 (DIM type token + header schema note): applied-exactly.**
  Round-1 correction: change line 132's `DIM LockState AS HololockerStateV1 = Ctx.Datum`
  to `DIM LockState AS HololockerState = Ctx.Datum`, and adjust the header schema note to
  name the module's inner type `HololockerState`. Current bytes:
  artifact `:134` reads `    DIM LockState AS HololockerState = Ctx.Datum` (raw-indent
  dump taken this session), and the schema note at `:115-122` now reads "…The DIM type
  token is the module's inner type HololockerState (module-minus-V1, the fixture's
  normative spelling), which names the source's own datum type State (:18-24)…". Both
  parts applied verbatim; no other code-line changed (code block `:124-143` matches the
  round-1 shape modulo the header growing two comment lines, which shifts TARGET from
  :123 to :125).
- **F-2 (LIMITATIONS precedent citations): applied-exactly.**
  Round-1 correction: rewrite the stand-in justification to cite the fixture's actual
  pattern, and drop "accepted" from the CU-016 references. Current
  `LIMITATIONS.md:59` cites "the locked fixture's normative pattern: `USES
  VestingDatumV1` + `DIM ClaimDatum AS VestingDatum`, CU-048 same convention" — both
  claims verified by me against reality: the fixture `:3,:7` spells exactly that, and
  CU-048 `.abas:70,79` reads `USES NebulaTradeDatumV1` + `DIM TradeDatum AS
  NebulaTradeDatum = Ctx.Datum` (same convention, hash pinned in SHA256SUMS).
  `LIMITATIONS.md:62` now reads "(CU-016 under review, not accepted)" — verified true:
  CU-016 `.abas:12` carries `reviewer: queued`.
- Non-blocking round-1 observation (pascard section's unbound-`policy` misstatement):
  also corrected in the unit record — `LIMITATIONS.md:43` now states
  `expect ScriptCredential(policy) = payc` (hololocker.ak:137) binds `policy` by
  pattern and marks the earlier claim as a W3 r1 correction. Verified against the
  source `:137` myself: the expect-binding is real.

The revision introduced no new defects: byte scan, census and parse gate below were all
run on the current (revised) bytes.

## 1. Fidelity (blocking) — PASS

Source read in full this session (435 lines by `wc -l`) at
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/PaimaStudios/projected-nft-whirlpool/53f8840c2535/cardano/validators/hololocker.ak`;
sha256 verified by me: `b0189eed56c95664b8a3d73e78a7dc93076cc620fc71b560ba7dc64d6546b813`
(matches header `:6`, SOURCE.md `:9` and the dispatch value). Corpus code never executed.

Every policy-bearing element of the source checked against the artifact's records
(header `:14-122`, LIMITATIONS adabasic section `:48-62`); line citations re-verified
by me against the source this session, including: State `:18-24`; Status Locked |
Unlocking{out_ref, for_how_long} `:28-40` (slots note `:37`); Owner PKH/NFT/Receipt
`:44-53`; Redeem record `:59-64` (single record, no variants — correctly drives "no
SELECT CASE rendered", LIMITATIONS `:57`); MintRedeemer `:66-69`; minimum_lock_time
300000 `:75`; empty ada constants `:77-79`; spend signature `:85` and unconditional
datum decode `:107` (the artifact's one rendered leg, `DIM LockState … = Ctx.Datum`
`:134`, is faithful — a missing/malformed datum rejects at the DIM per LD-A3/ABA-07 as
the failed decode does in the source); PKH signer arm `:113-116`; NFT arm
`:119-131` incl. `quantity_of == 1` `:130`; Receipt arm `:134-157` (own credential
`:135-137`, burn −1 `:142`, Locked mint-next-receipt `:144-151`, Unlocking no-mint
`:153-155`); Locked branch `:163-187` (Finite(upper) `:164-166`, continuation datum
`upper + minimum_lock_time` `:169-176`, find_outputs_offset `:178-179`/`:252-264`,
partial withdraw `:181-183`/`:266-325` incl. Locked-status remainder `:283-286`,
`in_ada <= rem_ada + out_ada` `:309`, ada policy `:310-311`, native-asset conservation
`:313-322`, both addresses `:324`; full withdraw `:185`/`:327-358` incl. `:352-353`,
`:355`, `:357`); Unlocking branch `:189-196` (`for_how_long <= lower` `:195`); mint
endpoint `:203-247` (BurnTokens all −1 `:218-226`, serialise base `:230-231`,
blake2b_256 names `:420-435`, mint-to-output-datum checks `:364-416`, burn-skip
`:400-411`). All citations resolve to the content the header says they do.

Dual-purpose handling is the rubric's sanctioned shape: the expressible purpose
(spending) is rendered via its one faithful leg; the inexpressible mint purpose is
honestly recorded (header `:105-113`, LIMITATIONS `:48`) — ABA-20 table row 1 (only
`SPENDING CONTEXT` sanctioned). No purpose swap, no silent simplification, no missing,
altered or inverted policy literal found. Reject-all posture (`:141`) is ABA-22 rung
(b) with the net-relation sentence in both header (`:100-103`) and LIMITATIONS
(`:49`): the single unconditional REJECT accepts nothing — the sentence is true of the
bytes.

## 2. Surface legality (blocking) — PASS

Every statement form in the code block (`:124-143`) is fixture-sanctioned (fixture
bytes re-read this session): `CONTRACT FamilyHololocker` PascalCase (fixture `:1`),
`TARGET PlutusV3` — the locked spelling, not the pre-lock `Cardano.PlutusV3` ABA-03
bans (fixture `:2`), `USES HololockerStateV1` one module (fixture `:3`), `VALIDATOR
Hololocker` + indented `SPENDING CONTEXT Ctx` (fixture `:5-6`), `DIM LockState AS
HololockerState = Ctx.Datum` (fixture `:7` — AS token now the module's inner type,
module-minus-V1, exactly the fixture's `ClaimDatum AS VestingDatum` pattern),
apostrophe comments (fixture `:9`; LD-A3), quoted `REJECT "…"` (ABA-06/LD-A4; FC05
`port.abas:25` idiom), `END VALIDATOR`/`END CONTRACT` (fixture `:14-15`). No `WITH`
nesting, no `MATCH/WHEN`, no `TRANSACTION_*` builtins, no `MINTING CONTEXT` (the mint
endpoint is a recorded gap, which ABA-20 row 1 requires), no FC04 mint teaching forms
(the artifact uses no mint forms at all — the sanctioned disposition), no v3-pragma
composition, no in-file type declarations, no constants, no iteration, no
cross-language leakage. Byte scan this session: 0 tabs, 0 non-ASCII bytes (perl scan);
the only `{`/`}` occurrences (5 lines) are Aiken record syntax quoted inside apostrophe
comments (`Unlocking { out_ref, for_how_long }`, e.g. `:26,:49,:121`) — not comment
delimiters; four-space indent confirmed by `cat -A` dump of `:124-143`.

## 3. Idiomaticity (quality) — PASS, zero findings

- The corrected DIM token now matches the locked fixture's normative spelling (LD-A3)
  and the campaign's uniform convention: my census this session over all 82 `.abas`
  artifacts under `examples/corpus-idiomatic/cardano-2026-08-29/` finds **zero**
  artifacts spelling the DIM type as the `USES` module name (CU-016, the round-1
  co-deviant, has also been revised: `USES ReferenceNftDatumV1` + `DIM RefNftState AS
  ReferenceNftDatum`, CU-016 `.abas:81,88`). Extraction sanity-checked against 12
  sampled artifacts.
- Naming per ABA-17 and the accepted reject-all family: `CONTRACT FamilyHololocker`
  (cf. accepted CU-032 `CONTRACT FamilySimpleWallet` + one validator + one
  unconditional REJECT at CU-032 `.abas:14,17,44`; CU-017 `FamilyEscrowSwap`), one
  role-name validator `Hololocker`, short `Ctx`, PascalCase typed local `LockState`
  (`XState` family, cf. fixture `ClaimDatum`, CU-048 `TradeDatum`).
- Lane id `w3-cu-0050-adabasic` matches the uniform `wave-unit-adabasic` convention
  (82/82 unique lane ids, census this session). Header keys are the campaign's uniform
  lowercase form. Comments are apostrophe-form rationale comments in the fixture's
  style (ABA-02/ABA-18). LIMITATIONS precedent citations are now accurate (§0).

## 4. Honesty (blocking) — PASS

Audited every testable claim in SOURCE.md, VERIFICATION.md and the LIMITATIONS adabasic
section against reality:

- Both sha256 pins verified by my own `shasum -a 256` (artifact `1488f3eb…` matches the
  dispatch; source `b0189eed…` matches header/SOURCE.md/dispatch).
- "Purpose (header): spending" (SOURCE.md `:32`) matches artifact header `:8`.
- Every source line citation in the header re-verified this session against the full
  source read (§1 list). No misstatement found.
- The inexpressibility claims match ABA-20's table rows (variant discrimination,
  redeemer access beyond bare REDEEMER, iteration, no input/value/mint/credential
  access, no CONST spelling, full validity interval unspelled, arithmetic unattested).
- The revised precedent citations are true (§0): the fixture pattern claim, "CU-048
  same convention", "CU-016 under review, not accepted".
- The net-relation sentence is true of the bytes (§1).
- VERIFICATION.md's adabasic entry reproduces exactly under my own run (§6). Not
  fabricated. Its line number (`:125:1`) is the post-revision truth; see §6 note on
  the dispatch's stale `:123:1`.
- No overstated fidelity, no missing limitation, no fake verification data.

## 5. License / provenance (blocking) — PASS

Artifact header `:1-12` carries all required fields, all correct: unit-id, corpus-row
CC-0050 (matches SOURCE.md `:3` and the dispatch row), source-repo
PaimaStudios/projected-nft-whirlpool, source-commit
53f8840c25350cbe7509e02e935e801d31ff762e, source-path
cardano/validators/hololocker.ak, source-sha256 `b0189eed…` (verified), license MIT
(matches the corpus row), base-commit `2c2700dcc…`, date 2026-09-27, lane
w3-cu-0050-adabasic, purpose spending. `reviewer: queued` is the correct value on an
unaccepted artifact at this round — the controller fills it after ACCEPT per
ABA-24(1); the ledger records the review (not re-verified by me, see "did NOT check").
No GPL/AGPL hygiene issue. Comment form is the fixture's apostrophe block (ABA-02).

## 6. Parse evidence (blocking) — PASS, reproduced

Command I ran (from `/Users/angerman/Projects/zw3rk/cabol`, the exact command the
dispatch names):

```
./_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.abas
```

Output (verbatim): 
```
examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.abas:125:1: [ABAS-E2101] TARGET requires a dotted target name
```
exit code **1** — identical to VERIFICATION.md's adabasic entry (exit 1, mechanical
state `parse-rejected-route-prelock`, same first diagnostic line, re-gated post
w3-r1-revise). Artifact line 125 is `TARGET PlutusV3`, the locked-surface spelling the
pre-lock route rejects — evidence, not a defect (A6).

**Dispatch-line note (not an artifact defect):** the dispatch states the expected
first diagnostic as `…abas:123:1`; that is the pre-revision line numbering (round-1
bytes had TARGET at :123). The F-1 header-note adjustment grew the header by two
comment lines, so TARGET now sits at :125, and VERIFICATION.md's re-gated record
correctly says `:125:1`. My own reproduction above is the authoritative one; the
unit's record matches the current bytes, so class 6 stands.

Corroboration that the rejection is the route's pre-lock state, not the artifact's
fault: the locked fixture fails the same way this session —
`./_build/install/default/bin/adabasic parse
test/family/locked_fc01/family_vesting_claim.abas` →
`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a
dotted target name`, exit 1.

Caveat recorded: the binary I ran is the working tree's
`_build/install/default/bin/adabasic` at HEAD `b91113cfa` (no rebuild — builds are
forbidden for this review); its diagnostic matches the logged re-gated run
byte-for-byte, so the recorded evidence stands.

A6 determination: **confirmed** — every locked-surface form used is
authority-sanctioned (§2) and the failure is reproduced and logged (§6). The artifact
must NOT be weakened to `Cardano.PlutusV3` to satisfy the route.

---

## Checks run this session

1. `shasum -a 256` on the artifact → `1488f3eb…` (matches dispatch) and on the corpus
   source → `b0189eed…` (matches header/SOURCE.md/dispatch); companion, authority,
   precedent and fixture hashes pinned in SHA256SUMS (fixture matches the guide's pin
   `964b9604…`).
2. Full read of `hololocker.ak` (435 lines) and re-verification of the header's source
   citations (§1). Corpus code never executed.
3. Parse reproduction (exact exit + diagnostic, §6), plus the same run on the locked
   fixture as route-state corroboration.
4. Census over all 82 `.abas` artifacts: DIM-type-token convention (zero
   module-as-type spellings remain), lane-id convention (82/82 uniform), with a
   12-artifact extraction sanity check.
5. Byte scan of the artifact: 0 tabs, 0 non-ASCII (perl), 0 `*>`/`REM`/`//`/Pascal
   comment forms (the 5 brace hits are quoted Aiken record syntax inside apostrophe
   comments); raw indent dump of `:124-143`.
6. Reads: round-1 REVIEW.md (corrections), artifact, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md, locked fixture, CU-016 /
   CU-017 / CU-032 / CU-048 siblings (grep-level for the cited claims), FC05
   port.abas REJECT idiom.

## What I did NOT check

- The unit's other four language artifacts (cabol/pascard/karda/cardalog) — out of
  scope; their LIMITATIONS sections were read only where a claim was testable against
  the shared source (the pascard `policy`-binding note, §0).
- No `dune build` / `make` (forbidden); the existing `_build/install/default/bin/adabasic`
  binary was used as-is at HEAD, with the HEAD-vs-base caveat recorded in §6.
- Name resolution of `HololockerStateV1` / `HololockerState` cannot be checked at this
  base (no schema products resolve; the route rejects at TARGET first) — judged by
  convention against the fixture and the 82-artifact census, not mechanically.
- SOURCE.md's "120/120 provenance_ok" census claim is not independently auditable from
  this dossier; only this unit's own hashes were verified.
- The campaign ledgers (coverage.jsonl, review-log.jsonl, STATUS.md, …) were not read
  or written this session — the rubric's "ledger records the review" step is the
  controller's, not mine (write-prohibited in any case).
- The Phase 8 authority HTML was hash-pinned and its LD-A3/LD-A4 content taken via the
  style guide's extensive verbatim quotations; I did not re-parse the full HTML.
- No commit, no branch switch, no writes outside this dossier.

## Verdict

**ACCEPT** — round-1 corrections F-1 and F-2 applied exactly; zero findings in all six
rubric classes on a fresh scoring of the current bytes. a6_confirmed true with the
route rejecting the locked surface, so the artifact is recorded
**accepted-pending-route** — FINAL at this round per the L-5 two-revise-round law (no
further revise loop; the controller re-gates the bytes when the route lands and must
never weaken `TARGET PlutusV3` to satisfy the pre-lock route).
