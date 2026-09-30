# REVIEW — CU-231-pluto-assembler-examples x karda (W6 round 1)

- **VERDICT: ACCEPT** (recordable as accepted-pending-route: a6_confirmed = true and the
  route rejects the locked surface — reproduced below, matching VERIFICATION.md exactly).
  Zero blocking findings in all six rubric classes, zero class-3 findings; three
  non-blocking observations recorded for the controller/integration gate (O-1, O-2, O-3).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (CLAUDE.md), 2026-09-30.
  W6 review round 1 (campaign plan T-21). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.karda`
  (131 lines: 109 slash-comment lines, 10 code lines, 12 blanks; 0 tab characters;
  sha256 `7a86481eac919a0d22ef87132c60f31f74d84d91e241bb21cef93702c6be19b7` — my own
  `shasum -a 256`, matches the ask's pin).
- **Source of record:** Plutonomicon/pluto @ e0b3263702329be09a636a16b64251b15f5e1590,
  `examples/contracts/sample/validator.pluto` (63 lines, read IN FULL this session;
  sha256 `98ce993ea539a6fed24bfcdb8ffd7607de97e8b27c58d768468d403a6cf20b74` — my own
  `shasum -a 256`, matches the row pin). Supporting pins re-verified this session:
  same-commit Haskell twin `src/Sample/Validator/Haskell.hs`
  (`4310d3659b887ecd1b55dd75f1079da3c4bbe4007a210762d09bf894c68110dd` — matches the
  artifact header's cite), repo `README.md`
  (`b0e354f50516dac5a652393ea99af3b60e0cc38e4627849e55962d0b12937456` — matches),
  `src/Sample/Offchain.hs` (`12ef87af54bc2db73927961b09f2b9de063e06f42c9af501348b6fe3097644e1`).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes). Bias control observed: the translator's self-report was never requested or
  reconstructed; the controller-assembled SOURCE.md/LIMITATIONS.md were audited against
  reality and credited as proof of nothing — every credited fact below was re-established
  by my own reads/runs.
- **W6 framing note:** per `waves/W6-selection.md:26,42`, CU-231 is one of the
  compiler-artifact-collection rows ("Pluto assembler… tests the locked surface's ability
  to express contracts authored in non-OCaml/higher-level toolchains"), not a
  Marlowe-yaml row — so fidelity is judged directly against the pinned `.pluto` source
  (and, for the informal ABI comment, the same-commit Haskell twin the artifact cites).

## Six-class scoring

### 1. Fidelity (blocking) — PASS

The pinned source is a hand-assembled UPLC-style lambda term: a let block of library
bindings (fix :2, compose :3, trace/traceIfTrue/traceIfFalse :6-8, null/cons/nil/head/tail
:11-15, atIndex :17-26, hasElem :28-36, fst/snd :39-40, products/atProduct :45-47) plus
the validator itself (:49-62). I verified **every line cite in the artifact header against
the file I read**: fix :2 ✓, compose :3 ✓, trace helpers :6-8 ✓, list utilities :11-15 ✓,
atIndex :17-26 ✓, hasElem :28-36 ✓, fst/snd :39-40 ✓, products/atProduct :45-47 ✓,
validator :49-62 ✓, txInfo :53 ✓, UnListData (atProduct 7 txInfo) :55 ✓, hasElem call
:56 ✓, traceIfFalse/Error :58-60 ✓, EqualsData :33 ✓, debug traces "Head" :14 /
"Tail" :15 / "hasElem: empty" :31 / "hasElem: eq" :33 ✓.

The source's single policy leg — accept iff the first-argument key is an element of the
transaction's signatory list — is spelled in the artifact as
`require["beneficiary's sig missing";(datum`beneficiary) in tx`signatories]; 1b`
(`.karda:119-120`): same membership condition, the source's own failure message
preserved **verbatim** (validator.pluto:58 "beneficiary's sig missing" — correctly the
Pluto term's spelling, not the Haskell twin's longer "beneficiary's signature missing",
Haskell.hs:27), `then ()` success → `1b`, `else Error ()` → require-abort, exactly the
authority's require semantics (PHASE8 lines 936-940, verified in-file).

The ABI reading (first arg = spending datum = the beneficiary PubKeyHash, second =
ignored redeemer, third = ScriptContext) is the load-bearing judgment, and it is sound:
the `.pluto` file's own signature comment (:49) says `() -> PubKeyHash -> ScriptContext`
while its binders (:50 `\pkh _ ctx ->`) say otherwise — the artifact resolves the
contradiction with the same-commit Haskell twin, which I read: `mkValidator :: BuiltinData
-> BuiltinData -> BuiltinData -> ()` (Haskell.hs:22), first arg pattern
`unsafeFromBuiltinData -> pkh` (:23-24), `_` (:25), ctx decode (:26), `txSignedBy` (:27),
and `mkValidatorScript` at :32 — every cited line verified. The off-chain driver
confirms the datum content (`Datum $ PlutusTx.toBuiltinData beneficiary`, Offchain.hs:47)
and the spending flow (`mustSpendScriptOutput`, :61, redeemer `toBuiltinData ()`). The
deviations are all recorded, none silent:

- Datum-encoding wrapper (source bare key-hash datum → tag-0 single-field
  `BeneficiaryDatum` record): disclosed twice in the header (`.karda:81-85, 100-105`)
  and in LIMITATIONS.md karda item 2, with the precise correspondence ("the two accept
  exactly the same spends once the datum is re-encoded between the two forms"). This is
  the KRD-14/KRD-19(3) posture, same shape as the accepted CU-148 precedent
  (`PubKeyDatumV1`, CU-148 `.karda:33-41`).
- Decoded-vs-raw membership strictness (the Pluto walk compares raw Data with
  EqualsData :33 and can continue past a malformed element; `in` validates every element
  — authority lines 969-972): disclosed in the header (`.karda:70-75, 106-109`) as the
  artifact being stricter on malformed inputs, matching the Haskell twin's decoded
  `txSignedBy`.
- Dropped dead library bindings and debug traces: enumerated with line cites
  (`.karda:63-69`); I re-derived the dead set from my full read — the validator body
  (:50-62) references only atProduct/UnListData/hasElem/traceIfFalse, so compose :3,
  cons :12, nil :13, fst :39, snd :40 are dead exactly as claimed (see O-1 for
  traceIfTrue :7).
- Off-chain halves (Haskell/Pluto contract clients, QuickCheck ContractModel tests)
  recorded untranslated — verified real: README.md:279-284 names the QuickCheck
  ContractModel tests and `pluto-sample-contract`; Offchain.hs:39-71 are the give/grab
  endpoints.

Purpose (spending) is preserved: a V1 mkValidatorScript payment validator spent via
mustSpendScriptOutput is a spending validator; header field `purpose: spending`
(`.karda:8`) with the justification trace in the header comment block.

### 2. Surface legality (blocking) — PASS

Judged by sanction (A3), not route acceptance. Every code form in the artifact maps to
the locked fixture `test/family/locked_fc01/family_vesting_claim.karda` (sha256
re-verified this session: `ad279f33…d0b6153`, matches the style-guide pin) or the
Phase 8 authority (sha256 re-verified: `454ed2ab…f9bf4`, matches `sections/karda.md:8`):

| Artifact form | Sanction |
|---|---|
| `imports:`PlutusV3`BeneficiaryDatumV1;` (`.karda:111`) | fixture:2 shape; KRD-14 |
| `beneficiaryLogic:{[tx;datum] … };` (`.karda:115-121`) | fixture:3-7; KRD-11 lowerCamelCase |
| `require["beneficiary's sig missing";(datum`beneficiary) in tx`signatories];` (`.karda:119`) | fixture:4 **verbatim DO form** (KRD-06 parenthesized symbol-key left of infix; KRD-10 single-signer membership) |
| `1b` (`.karda:120`) | fixture:6; KRD-07; authority lines 936-940 |
| `compiledValidator:PlutusV3.spendingValidator[BeneficiaryDatumV1.BeneficiaryDatum; beneficiaryLogic];` (`.karda:125-128`) | fixture:10-13; qualified datum ref KRD-14 (authority constrType grammar lines 947-953 read in-file) |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (`.karda:131`) | fixture:16; KRD-05 |
| slash comments, one `/` per line (109 lines) | KRD-02; no percent comments anywhere |

No pre-lock or cross-language forms: no `plutus: v3` preamble, no `ctx: ScriptContext`,
no `s: Spending $ ctx`script` boundary shape, no `datum.beneficiary` dot path, no inline
datum declaration, no `if/then/else`, no Unicode glyphs, no invented syntax (KRD-01/04/06/
07/13/14 all checked individually). The one new name, `BeneficiaryDatumV1`, follows the
campaign-wide per-unit DatumV1 module convention — 25+ prior accepted karda artifacts
(`AuctionDatumV1` CU-005 pilot, `PubKeyDatumV1` CU-148, `VestingDatumV1` CU-112, …;
surveyed by grep this session) — and its described declaration (constrType tag 0, single
field `beneficiary` of `PlutusV3.PubKeyHash`, `.karda:80-82`) matches the authority's
locked constrType grammar (lines 947-953). The header cites the chosen layer ("locked FC01
fixture layer", `.karda:17-19`) as KRD-01 requires; the FC07-gift-simple karda example is
confirmed pre-lock (percent comments, `plutus: v3`, inline datum — read this session), so
targeting the locked layer is the correct choice, not a deviation.

### 3. Idiomaticity (quality) — PASS

The artifact reads like the locked fixture: same four-part skeleton, same comment
placement (the "Pure business logic receives…" / "The combinator fixes purpose…" /
"Entry selection is explicit…" comments mirror fixture:1, :9, :15 nearly verbatim with
the datum name adapted), the guard is exactly the fixture's signer-membership idiom, and
preserving the source's verbatim failure message improves on CU-148's generic
"unauthorized" while staying inside the sanctioned require form — apostrophe in a double-
quoted message has accepted precedent (CU-112 `.karda:38`, r1 ACCEPT per KRD-16's
citation; also CU-117). No non-idiomatic-but-legal constructs found; no rewrite
suggestions needed.

### 4. Honesty (blocking) — PASS

Every testable claim in the controller-assembled companions and the artifact header was
audited against reality; none failed:

- SOURCE.md karda: hash-verified claim ✓ (reproduced), purpose summary ✓, "failure
  message preserved verbatim" ✓, "net acceptance relation stated … modulo the
  datum-encoding wrapper" ✓ (the header states it at `.karda:100-109`).
- LIMITATIONS.md karda: no-syntax-check-run lane statement is consistent with
  VERIFICATION.md (controller ran it — record present and reproduced); off-chain-halves
  claim ✓ (README:279-284, Offchain.hs verified); dead-bindings claim ✓ (re-derived);
  BeneficiaryDatumV1 "named, not a repo file — same status as the fixture's
  VestingDatumV1" ✓ — audited by grep: **neither** `VestingDatumV1` nor
  `BeneficiaryDatumV1` has a definition anywhere in `src/`, `test/` (both appear only as
  imports), so the module-set status claim is accurate; introduced-names disclosure ✓
  (source datum is anonymous raw Data — Offchain.hs:47).
- Artifact header: README.md:277-279 ✓ (sample "gift" contract section — hash-matched);
  Haskell.hs hash + lines 22-27, :32 ✓; all validator.pluto cites ✓ (class 1 above);
  authority paraphrases ✓ (lines 896-898, 936-940 read in-file and match; see O-3 note
  on the 969-971 pin); the "neither weaker nor stronger as a policy" net-relation
  sentence is scoped honestly — the correspondence frame ("once the datum is re-encoded
  between the two forms") and the stricter-on-malformed disclosure are both explicit,
  and LIMITATIONS karda item 2 records the wrapper as changing which literal Data
  encodings are accepted. No overstatement, no missing limitation, no verification data
  that failed to reproduce.

### 5. License/provenance (blocking) — PASS

Header block complete and correct (`.karda:1-12`): unit id ✓, corpus row CC-0231 ✓,
repo/commit/path ✓ (commit prefix e0b326370232 resolves to the pinned full hash's corpus
dir), source sha256 ✓ (reproduced), license Apache-2.0 ✓ (pluto repo LICENSE read:
"Apache License / Version 2.0"; also `waves/W6-selection.md:42` row record), base commit
✓, date 2026-09-30 ✓, lane `w6-cu-231-karda` ✓, purpose `spending` ✓. Reviewer field
correctly `queued` — this is round 1, no earlier review round, so no reviewer id belongs
there yet (per the ask's rule and KRD-19(1)). Lane spelling `w6-cu-231-karda` follows the
uniform campaign convention — surveyed all 127 karda artifacts: 126 use
`<wave>-cu-<n>-karda` (pilot/w1-w6), the single outlier being CU-182's `wave-cu-182-karda`;
the unit's LIMITATIONS records the W6 spelling choice (pascard section, citing CU-169 —
verified `w6-cu-169-karda`). No GPL/AGPL hygiene issue.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md karda (`VERIFICATION.md:30-35`) records command
`dune exec karda -- check <artifact>` (executed via `_build/install/default/bin/karda`,
snapshot copy), exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`. **Reproduced by
me this session** (exact command and output):

```
$ _build/install/default/bin/karda check .../CU-231-pluto-assembler-examples.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit and diagnostic match VERIFICATION.md verbatim. **Control:** the locked fixture
itself produces the identical rejection through the same binary
(`karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, same
diagnostic), so the artifact's rejection is the documented pre-lock route behavior
(`sections/karda.md:241-252`), not an artifact-specific defect — exactly the A6(a)/(b)
condition. Route version recorded: `karda 0.0.0 (language_id=karda)`; the binary is a
pre-existing snapshot (symlink to `_build/default/src/karda/karda_main.exe`, mtime
2026-09-30 11:56) — I did not build anything (ask forbids it); the reproduction matches
the style guide's documented base-commit baseline (same diagnostic, 2026-09-22 record).
One operational note: a relative-path invocation of the same binary failed with zsh
`no such file or directory` (cwd artifact of my own shell); the absolute-path run above
is the recorded evidence.

**A6 determination: a6_confirmed = true** — every locked-surface form the artifact uses
is authority-sanctioned (class 2 table), and the parse failure is reproduced and logged
(above and in VERIFICATION.md, which my run matches).

## Non-blocking observations (no revise round requested)

- **O-1 (completeness, non-policy).** The dead-binding enumeration
  (`.karda:69` "compose, cons, nil, fst and snd"; LIMITATIONS.md karda "compose, cons,
  nil, fst, snd") omits `traceIfTrue` (validator.pluto:7), which my full read confirms is
  also dead (occurs only at its definition; the validator body never calls it). It is
  non-policy-bearing and covered by the header's stated trace-helper/plumbing dispositions
  (":6-8" group named at `.karda:24`; traces drop as non-semantic at `.karda:63-66`), so
  this is a completeness footnote for the integration gate, not a fidelity or honesty
  breach.
- **O-2 (phrasing precision).** "this artifact is never more permissive" (`.karda:106`)
  is explicitly scoped by its own sentence to malformed inputs and is true in that scope;
  on the wrapped-datum input class the artifact accepts spends the Pluto term's raw
  EqualsData walk would shape-reject (Constr 0 [pkh] ≠ bare key-hash Data at :33) — that
  class is exactly the disclosed datum-encoding deviation, handled by the re-encoding
  correspondence sentence (`.karda:102-105`) and LIMITATIONS karda item 2. Judged honest
  and complete as a net-relation statement (KRD-17); recorded so the integration gate
  sees the relation read from the correspondence side.
- **O-3 (citation drift, style-guide side).** The membership-quote pin "authority lines
  969-971" (`.karda:57-58,74,107`) renders at lines 970-972 in my sed read of
  PHASE8-DESIGN-ACTIONS.html; the identical 969-971 pin is in the style guide itself
  (`sections/karda.md:134-136`), so the artifact follows its authority's convention —
  the one-line drift originates in the style guide, not the artifact. Content verified
  verbatim in-file.

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `7a86481e…cbe19b7` (matches ask pin).
2. `shasum -a 256` on `validator.pluto` → `98ce993e…cf20b74` (matches row pin); file
   read IN FULL (63 lines).
3. `shasum -a 256` on `Haskell.hs` (`4310d365…8110dd`), `README.md`
   (`b0e354f5…937456`), `Offchain.hs` (`12ef87af…7644e1`) — first two match the
   artifact header's cites; all three read at the cited lines (Haskell.hs:22-27,32;
   README.md:277-284; Offchain.hs:39-71 incl. :47, :61).
4. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1,
   column 1-line 1, column 1: unexpected character` (matches VERIFICATION.md karda).
5. Same route on the locked fixture (control) → identical exit 1 + diagnostic.
6. `karda version` → `karda 0.0.0 (language_id=karda)`; `git rev-parse HEAD` →
   `f5799d8e6f2f4001cc145509a53d3a6d14e7b97`.
7. `shasum -a 256` on locked fixture (`ad279f33…d0b6153`), PHASE8 authority
   (`454ed2ab…f9bf4`), style guide, rubric, W6-selection.md (see SHA256SUMS); authority
   ranges 893-902, 936-941, 947-953, 966-972 read in-file and content-matched.
8. grep surveys: per-unit `imports:`DatumV1` convention (25+ artifacts), lane-id
   spellings across all 127 karda artifacts (126 `<wave>-cu-<n>-karda`, 1 outlier — not
   this artifact), apostrophe-in-require-message precedent (CU-112:38, CU-117),
   `VestingDatumV1`/`BeneficiaryDatumV1` definitions (none in `src/` or `test/` —
   module-set claim audited), FC07 karda example layer (pre-lock, confirmed).
9. Artifact hygiene: 0 tabs, 131 lines, 109 comment lines, 10 code lines.
10. Rubric rule sweep: KRD-01 through KRD-19 individually checked against the artifact
    (documented in classes 2-3 above); corpus code never executed.

## What I did NOT check

- **No builds:** no `dune build`/`make` (ask forbids). The route binary is a pre-existing
  snapshot whose exact tree state I cannot establish; my reproduction is at current HEAD
  `f5799d8e6` and matches the style guide's documented base-commit baseline — the
  base-commit route run itself was not re-executed by me.
- **Corpus code never executed** (hard law); reads and hashes only.
- **Sibling languages not reviewed:** the four other CU-231 artifacts (cabol/pascard/
  adabasic/cardalog) and their VERIFICATION.md entries belong to their own reviews; I
  audited only the karda rows (plus reading the shared companion files).
- **Lane-census claim not verified:** SOURCE.md's "5/5 provenance_ok" is lane-internal;
  the karda-relevant hash claim I re-verified myself, the other lanes' I did not.
- **Ledger lane-id matching not verified:** `coverage.jsonl`/`units.jsonl`/
  `catalogue-map.jsonl` were not found under `corpus-translation-2026-09-17/` (find
  returned nothing); lane spelling was instead checked against all artifact headers.
- **Module resolution not exercised:** no route exists at this build that resolves the
  installed module set, so `BeneficiaryDatumV1` resolution could not be live-tested;
  its status claim was audited by grep (same status as the fixture's VestingDatumV1).

Hashes for everything verified are in `SHA256SUMS` beside this file.
