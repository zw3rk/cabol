# REVIEW — CU-137-plutus-apps-use-case-currency × karda (W3 round 1)

**VERDICT: ACCEPT** — record as `accepted-pending-route` per A6 (a6_confirmed = true;
the base-commit karda route rejects the file with a reproduced, logged diagnostic).
One advisory note below (non-blocking, none verdict-changing); zero blocking findings
in all six rubric classes.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.karda`
  sha256 `9db7c85bca3afe735cc1ff15b2064cdce85417f9564fe52be2dcc82b74d58e87` — verified by my own
  `shasum -a 256` run, matches the ask.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Currency.hs`
  sha256 `8583f2176221615bb54b33b6a437fd87150385b6fa8d0db8da41c893e11c3d28` — verified by my own
  `shasum -a 256` run, matches the ask, SOURCE.md, and the artifact header. Read in full (194 lines).
  Corpus `LICENSE` at the same pin is the Apache-2.0 text (head read; sha256
  `69ce94606a661fa3290eeaca21f3f9ad7d73dc985ffa346a1104704548f72d93`).
- **a6_confirmed: true.** (1) Every form the artifact uses is slash-comment-only —
  78 lines matching `^/ `, one blank line (13), ten bare `/` separator lines — zero code tokens;
  slash comments at line start are sanctioned by KRD-02, the locked fixture's own line 1
  (`test/family/locked_fc01/family_vesting_claim.karda`, sha256 verified below), and the Phase 8
  authority ("A slash starts a comment at the beginning of a line or after whitespace",
  `PHASE8-DESIGN-ACTIONS.html:983-985`); bare `/` separators match the accepted CU-201 pilot
  artifact (4 such lines) and W3 sibling CU-095 (7 such lines). (2) The parse failure is
  reproduced by me and matches VERIFICATION.md byte-for-byte: exit 1, first diagnostic
  `karda vector: empty`.
- **Shape of the artifact:** a code-free disposition record — A1 provenance header (lines 1–12)
  plus contract-prose comments (lines 14–89) keeping both policy conjuncts of the source as their
  contract with the capability-gap reasoning. This is the KRD-17 no-export rung verbatim ("no
  minting combinator exists (KRD-15(2)), so the artifact records the gap and registers no entry —
  DO (CU-084/CU-201 karda)"), the shape of the accepted pilot CU-201 karda cell
  (`reviews/pilot-r1/CU-201-nft-mint-karda/REVIEW.md`: VERDICT ACCEPT, a6_confirmed true), and of
  the same-wave pure-mint siblings CU-203/CU-108/CU-095 karda. Provenance note on the precedent:
  the current CU-201 karda file (sha256 `72dc1e1a…`, recorded in this dossier's SHA256SUMS)
  differs from the r1-reviewed snapshot (`829cd447…`) because the campaign-wide T-22 header
  normalization (`git log` on that file: commit `f691684c1` "T-22 wave integration gate PASSED —
  146 artifacts header-normalized", after pilot authoring `be17e1b92`) touched it; I re-read the
  current file and the disposition shape (comments-only, no entry, no export) is unchanged, the
  pilot-t17 whole-pilot review records CU-201 karda as consistent ("CU-201: consistent — one-shot
  NFT mint …", `reviews/pilot-t17/REVIEW.md:376`), and the post-t17 style-guide v1.1 (2026-09-23)
  canonizes the disposition as KRD-17's DO — so the precedent chain rests on the terminal accepted
  state, not on the r1 snapshot alone.

## W3 minting-shell note — scope determination (ask §2, A3)

The ask's W3 note sanctions "Context.Tx.MintsExactlyOne / Context.Tx.AuthoritySpent" only under
"the canonical minting shell (program / params / purpose minting / begin) without the plutus v3
pragma". **Those forms are pascard-route forms, not karda forms.** I verified this two ways:
`examples/family/contracts/FC04-nft-mint-one-shot/pascard/` uses exactly
`program FamilyOneShotMint; params Context / purpose minting / begin … Context.Tx.AuthoritySpent(…) /
Context.Tx.MintsExactlyOne() … accept end.`, and this unit's own pascard cell
(`CU-137-plutus-apps-use-case-currency.pascard:45-49`) uses the same shell. Karda's FC04 example
(`examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda`) is pre-lock q-shaped
(percent comments, `tx`mint`policy`, `where` masks) — KRD-15(5)/(6) class those views as
pre-lock-only, and KRD-15(2) states the frozen extension list is exactly
module/`imports:`/`constrType`/`cast`/`spendingValidator`/`exportValidator`, which I verified
against the authority itself (`PHASE8-DESIGN-ACTIONS.html:1267-1270`: "Freeze `module`, top-level
`imports:`, namespace resolution, `constrType`, `cast`, `spendingValidator`, and `exportValidator`
contracts"). Karda therefore has no minting shell to compose with any pragma; the note's
known-grammar-failure mode cannot arise in this language, and A3 is judged by karda's own
sanctions. No mint form appears anywhere in the artifact (grep for
`MintsExactlyOne|AuthoritySpent|program|begin|plutus` in the `.karda`: no code-form hits).

## Reviewer identity

- Model: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted
  (CLAUDE.md "Fourth review-provider substitution"; fallback law, packet §2).
- Date: 2026-09-27. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified
  present by `git cat-file -t` (→ `commit`, "review(stage0): accept finite R4 exit correction").
  W3 review round 1 (campaign plan T-21).
- Bias control honored: the translator's self-report was not requested or reconstructed. SOURCE.md
  and LIMITATIONS.md were treated as controller-assembled claims and audited against reality;
  none was credited as proof. No sibling-language CU-137 review dossier was read before forming
  this verdict (the karda dossier is the only CU-137-*karda* one; I read none of the
  adabasic/cabol/cardalog ones). No corpus code was executed. Writes were confined to this
  dossier directory (REVIEW.md, SHA256SUMS).

## Class 1 — Fidelity (blocking): PASS

Source (all 194 lines read) vs artifact (all 89 lines read). The source's on-chain part is a
Plutus V2 minting policy (imports `Plutus.V2.Ledger.Contexts qualified as V2`, line 37;
`V2.ScriptContext` line 87; `V2.mkMintingPolicyScript` line 110 — the artifact's "Plutus V2
minting policy" claim is exact). Every policy-bearing element is traceable in the artifact prose
or recorded in LIMITATIONS.md (karda section):

| Source element | Currency.hs line(s) | Where traceable | Citation check |
|---|---|---|---|
| purpose: minting policy (`curPolicy` wraps `checkPolicy`) | 109–113 | artifact header line 8 (`purpose: minting`) + prose 15–22 | exact |
| `OneShotCurrency` lifted as parameter (`makeLift`) | 60–71 (makeLift :71) | prose 17–20, 68–70 | exact |
| `curRefTransactionOutput :: (V2.TxId, Integer)` | 61–63 | prose 19–20 | exact |
| `curAmounts :: AssocMap.Map TokenName Integer` | 64–66 | prose 20–21 | exact |
| `currencyValue` = fold of `Value.singleton` under own symbol | 73–77 | prose 25–28 | exact |
| `ownSymbol = V2.ownCurrencySymbol ctx` | 90 | prose 26–27 | exact |
| C0: `minted = V2.txInfoMint` (92), `expected == minted` whole-value equality (97–99), trace "C0" | 92–99 | prose 24–29 kept as contract; LIMITATIONS karda bullet 2 | exact |
| C1: `V2.spendsOutput txinfo refHash refIdx` (104), trace "C1" (105) | 101–105 | prose 31–37 kept as contract; LIMITATIONS karda bullet 3 | exact |
| conjunction `mintOK && txOutputSpent` | 107 | prose 39 | exact |
| one-shot semantics (spending the ref makes remint impossible) | 59, 148–152 | prose 33–37 | see advisory A-1 (one doc-pointer slip) |
| parameters arrive via `liftCode cur` | 113 | prose 68–70 | exact |
| off-chain: `mintedValue`/`currencySymbol`/`currencyPolicyId` | 129–136 | prose 77–82 | exact |
| off-chain: `mintContract` builder | 153–171 | prose 79–81 | exact |
| off-chain: `SimpleMPS` + "Create native token" endpoint | 175–193 (incl. 183–184 schema) | prose 81–82; LIMITATIONS karda bullet 6 | exact |

No silent simplification: nothing was written at all, and each leg's inexpressibility claim is a
true statement of the locked surface (C0 needs a mint view, policy-hash projection and Value
construction/equality — all outside the frozen extension list, KRD-15(5)/(6); C1 needs an inputs
traversal with per-input outref access — pre-lock-only, KRD-15(5); both verified against the
authority). Purpose is preserved (header `purpose: minting`); no spending entry is fabricated —
KRD-17 forbids the purpose swap and the artifact says so (lines 41–48). The refusal of a
CU-084-style surrogate lambda (artifact 63–70) is faithful: CU-084's source distilled a non-empty
decision over a parameter (`CU-084-transaction-level-minting.karda:40-44` — `movedCount:+/0<>amounts`),
whereas both CU-137 legs are context-view equality/traversal, unsanctioned here. The k==0
deployment corner (empty amounts ⇒ expected value is zero) is subsumed by the C0 whole-value
equality gap; no posture decision is taken that would need it separately recorded.

## Class 2 — Surface legality (blocking): PASS

The artifact contains zero code: my `grep -c '^/ '` = 78; the only other lines are one blank
(line 13) and ten bare `/` separators (23, 30, 38, 40, 50, 57, 62, 71, 76, 83); `LC_ALL=C grep
'[^ -~]'` and a tab grep both return nothing. Slash comments at line start are the fixture's own
form (fixture:1) and the authority's rule (983–985); bare `/` separators appear in the accepted
CU-201 pilot artifact and W3 sibling CU-095. No percent comments (KRD-02), no `plutus: v3`
preamble, no `on Tag:` dispatch, no dossier algebra (KRD-13), no pascard shell forms (see W3 note
determination above), no cross-language leakage of any kind. There is no code to compose
mint forms with a pragma, so the W3 known-grammar-failure mode cannot occur here.

## Class 3 — Idiomaticity (quality): PASS

The code-free disposition is the style guide's own DO shape for exactly this situation
(KRD-17: "no-export as withholding the `exportValidator` registration — DO (CU-084/CU-201 karda)"),
matching the accepted pilot CU-201 cell line-for-line in structure (provenance header → mapping
paragraph → per-conjunct contract prose → two-require-guard mapping note → net acceptance
relation). The provenance header carries all twelve A1 fields in the fixture's comment style
(KRD-02), lane token `w3-cu-0137-karda` matches the accepted campaign convention I verified
across waves (W1 `w1-cu-0001-karda`, W2 `w2-cu-135-karda`, W3 `w3-cu-0095-karda`). Naming/idiom
rules that presuppose code (KRD-03..KRD-12, KRD-16) are vacuously satisfied; the prose keeps the
source's own trace labels "C0"/"C1" and records the two-guard mapping as unreachable — the same
recording CU-201 made (its accepted review raised no idiomaticity finding for it).

## Class 4 — Honesty (blocking): PASS

Every auditable claim in SOURCE.md / LIMITATIONS.md (karda) / the artifact header was tested:

- source sha256 (SOURCE.md:9, artifact:6) — verified by my own `shasum -a 256`.
- KRD-15(2) "no minting combinator … frozen extension list" — verified against
  `PHASE8-DESIGN-ACTIONS.html:1267-1270` verbatim.
- "reviewed ACCEPT (pilot round 1)" for the CU-201 disposition (artifact:47-48) — verified:
  `reviews/pilot-r1/CU-201-nft-mint-karda/REVIEW.md` opens "**VERDICT: ACCEPT** … a6_confirmed =
  true".
- "The sanctioned TxInfo checked views cover the validity bounds only" (artifact:52-54) — matches
  KRD-06/KRD-15's attested-view list (`tx[`validity;`from]`).
- LIMITATIONS karda: both inexpressibility bullets match the authority; the CU-084 distinction is
  accurately drawn; net acceptance relation stated ("no acceptance relation (no coverage),
  introducing no acceptance the source lacks") — a no-coverage statement, which is the strongest
  honest statement available for no-export and is more explicit than the accepted CU-201
  precedent's karda section.
- LIMITATIONS karda uncertainty note "a code-free file should fail like CU-201 with 'karda
  vector: empty' — a structural rejection" — confirmed by my reproduction (below).
- VERIFICATION.md karda section (exit 1, mechanical state parse-rejected-route-prelock,
  diagnostic `karda vector: empty`) — reproduced identically by my own run.
- Not individually auditable: SOURCE.md's "120/120 provenance_ok" count (controller-assembled
  across all cells; this cell's provenance is verified by me directly) — recorded as not run.

One prose citation imprecision found, not overstated fidelity (advisory A-1 below): the artifact
attributes the phrase "created exactly once" to "module doc lines 14-15"; `grep` shows the phrase
occurs only at Currency.hs:59 (`-- | A currency that can be created exactly once`, the
OneShotCurrency doc), while lines 14–15 say "fixed amount of units". The surrounding statement's
content is true (one-shotness is the source's own stated property at 59 and 148–152, the latter
cited exactly by the artifact), and the artifact claims no coverage, so nothing is overstated.

## Class 5 — License/provenance (blocking): PASS

Artifact header lines 1–12 and SOURCE.md both carry: unit id, corpus row CC-0137, repo
IntersectMBO/plutus-apps, pin dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a, path
plutus-use-cases/src/Plutus/Contracts/Currency.hs, source sha256 8583f217…3d28, license
Apache-2.0 (corpus LICENSE text verified Apache-2.0), base commit 2c2700dcc…, date 2026-09-27,
lane w3-cu-0137-karda. Reviewer field reads `queued` — correct: this artifact has not been
through an earlier review round (the ask's rule: `queued` on first-round artifacts), and KRD-19(1)
forbids lanes self-filling it.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command (`dune exec karda -- check <artifact>`, executed via
`_build/install/default/bin/karda`), exit 1, mechanical state `parse-rejected-route-prelock`,
first diagnostic `karda vector: empty`. Reproduced by me (exact command per the ask):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.karda
karda vector: empty
exit=1
```

Identical exit and diagnostic. The rejection is structural (an empty program after comments —
the file contains no code), the expected outcome for a comments-only locked-surface artifact on
the pre-lock route, consistent with the accepted CU-201 precedent whose review recorded the same
diagnostic verbatim.

## Checks run (all by me, this session)

1. `shasum -a 256` on the artifact and the corpus source (both match the ask and headers).
2. Full read of Currency.hs (194 lines) and the artifact (89 lines).
3. Comment-discipline greps on the artifact (`^/ ` count 78; non-matching lines enumerated;
   non-ASCII grep; tab grep).
4. `_build/install/default/bin/karda check <artifact>` from the repo root — exit 1,
   `karda vector: empty` (recorded above).
5. Read `sections/karda.md` in full (rules KRD-01..KRD-19); verified the pinned shas of the
   locked fixture (`ad279f33…`, exact match) and the Phase 8 authority (`454ed2ab…f9bf4`, exact
   match); read the locked fixture (16 lines) and `FC04-…/karda/port.karda`; read
   `FC04-…/pascard/` and grepped this unit's pascard cell to pin the W3 note's language scope.
6. Authority spot-checks: `PHASE8-DESIGN-ACTIONS.html` lines 983–985 (slash-comment rule) and
   1267–1275 (frozen extension list, verbatim match to KRD-15(2)).
7. Precedent reads: CU-201 karda artifact + `reviews/pilot-r1/CU-201-nft-mint-karda/REVIEW.md`
   (ACCEPT) and its LIMITATIONS karda section; CU-084 karda artifact; CU-203 karda header;
   CU-108 karda (grep — no `exportValidator`/`spendingValidator`/lambda code forms);
   CU-095/W2 CU-135/W1 CU-001 header lane-id convention and CU-201/CU-095 bare-`/` counts.
8. `grep -n 'created exactly once'` on the source (only line 59).
9. `git cat-file -t 2c2700dcc…` (→ commit) and `git log --oneline -1` at that commit.
10. Corpus LICENSE head-read + sha256 (Apache-2.0 text).

## What I did NOT check

- The unit's other four language cells (cabol/pascard/adabasic/cardalog) — out of scope for this
  karda review; their routes were not run.
- The campaign ledgers (`coverage.jsonl`, `review-log.jsonl`, `units.jsonl`, catalogue map) —
  out of bounds for a reviewer; lane-id and convention consistency was judged against accepted
  artifacts' headers instead. SOURCE.md's "120/120 provenance_ok" is a controller claim I could
  not and did not audit as a count.
- No corpus code was executed (prohibited); off-chain sections' behavior claims were audited by
  reading only.
- No sibling-language CU-137 review dossier was read (bias control); the CU-137 pascard cell's
  shell was inspected solely to determine the W3 note's language scope, not its correctness.
- That a bare `/` line is a legal *empty* comment rests on the authority's rule as written
  ("a slash starts a comment at the beginning of a line or after whitespace" — no non-empty
  requirement) plus the accepted CU-201/CU-095 precedent using them; there is no separate grammar
  document asserting it. The checker's acceptance of the whole file as comments is corroborated
  by the reproduced `karda vector: empty` (no lexing complaint about any line).

## Advisory note (non-blocking)

**A-1 (prose citation, no verdict change).** Artifact lines 36–37 cite
`(module doc lines 14-15 "created exactly once")`. The quoted phrase appears only at
Currency.hs:59 (the `OneShotCurrency` haddock); the module doc at 14–15 reads "…a minting policy
that allows the minting of a fixed amount of units". The statement's substance (one-shotness) is
genuinely the source's (lines 59 and 148–152, the latter cited exactly two words later). If a
controller touch-up pass ever happens, re-point the citation to `Currency.hs:59`; nothing about
the disposition, fidelity, or honesty turns on it. Consistent with the accepted pilot-campaign
treatment of artifact-level-trivial notes as advisory (CU-201 r1: "four advisory notes … none
artifact-level, none verdict-changing").
