# REVIEW (W3 round 1) — CU-137-plutus-apps-use-case-currency x pascard

**VERDICT: ACCEPT** (coverage: **accepted**; **a6_confirmed: true**) — zero findings in
all six rubric classes. The artifact is a route-register translation of the one on-chain
policy in `Plutus.Contracts.Currency` — the parameterized one-shot minting policy
`checkPolicy`/`curPolicy` — under the canonical FC04 minting shell (PAS-17 shell-2
clause order `program / params Context / purpose minting / begin`, no era clause, the
composition the review task pins as the W3 minting shape) carrying exactly the one
expressible source conjunct: `require Context.Tx.AuthoritySpent("0…0", 0);` for the
source's `spendsOutput txinfo refHash refIdx` leg, with the parameterized output
reference spelled as the disclosed PAS-21(3) all-zero 64-hex instantiation template
(the accepted CU-203 precedent form). The other source conjunct — the exact-mint
equality `expected == txInfoMint` built from `ownCurrencySymbol` and the `curAmounts`
map — is wholly below the expressive subset (PAS-15(12) Value ops, PAS-11 mint-accessor
DON'T) and is recorded as a capability gap in both the artifact header and LIMITATIONS.md
with its fail-open direction stated, never silenced. The deliberately omitted
`MintsExactlyOne()` is the correct fidelity call for this source (the source mints k
token names with arbitrary per-name amounts, k possibly 0 — Currency.hs:148-152) and is
recorded with its reasoning. The net acceptance relation ("neither weaker nor stronger")
is stated per PAS-19 in both header and LIMITATIONS. The mechanical gate reproduces
exactly: exit 0, parsed-clean, first diagnostic line `name: PlutusAppsUseCaseCurrency`.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.pascard`
- Artifact sha256: `9f6216e03a08a66de8f5cffa5a0eddde5031f886220907969cb675007aafe755` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0137 ("plutus-apps use case — Currency", Canonical use case "Token
  minting", Script purpose "Minting", Category "Token / policy") — re-verified this
  session by grepping `catalogue/tables/contract_catalogue.jsonl` of the corpus checkout
- Corpus source of record: `…/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Currency.hs`,
  sha256 `8583f2176221615bb54b33b6a437fd87150385b6fa8d0db8da41c893e11c3d28` — verified
  this session with `shasum -a 256`, matches the ask pin and the header/SOURCE.md pin;
  **read in full (194 lines)**
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty (ran this session) — the
  working-tree pascard parser is the baseline parser
- License: Apache-2.0 — verified against `…/dbafa0ffdc1b/LICENSE` (first line "Apache License")

## Reviewer identity

Model `account:zai-individual-coding-plan/GLM-5.3` (GLM-5.3, max reasoning), fresh
context — review provider per the user's 2026-09-28 fourth substitution after the Kimi
allowance was exhausted (CLAUDE.md, DEFECT-REMEDIATION-PACKET §2 fallback law); date
2026-09-27; W3 review round 1 (campaign plan T-21). Reviewer is not the author lane;
the translator's self-report was never seen or requested (bias control, plan §9;
staging files were deliberately not read). SOURCE.md / LIMITATIONS.md / VERIFICATION.md
were assembled by the controller from that self-report and were audited against
reality; none of their claims were credited as proof.

## Class 1 — Fidelity (blocking): PASS

The source read in full contains exactly one on-chain policy: `checkPolicy`
(Currency.hs:86-107, wrapped as `MintingPolicy` by `curPolicy` :109-113 via
`makeLift` :71 + `applyCode`/`liftCode`). Everything else in the file — `mintedValue`
:129-130, `currencySymbol` :132-133, `currencyPolicyId` :135-136, `CurrencyError`
:138-146, `mintContract` :153-171, `SimpleMPS` :175-179, `CurrencySchema` :183-184,
`mintCurrency` :187-193 — is off-chain Contract-monad/PAB wallet code with no on-chain
form; it is recorded untranslated (artifact header :26-28, LIMITATIONS.md:28). Purpose
is preserved: source is a `MintingPolicy` (:109), artifact declares `purpose minting`
(.pascard:47) and `purpose: minting` in the header (:39). Every policy-bearing element
of the source was traced to the artifact or to a LIMITATIONS entry:

| Source element | Source lines | Disposition |
|---|---|---|
| `ownSymbol = V2.ownCurrencySymbol ctx` | :90 | folded into C0 gap — header :14-16, LIMITATIONS.md:24 |
| `minted = V2.txInfoMint txinfo` | :92 | folded into C0 gap — LIMITATIONS.md:24 |
| `expected = currencyValue ownSymbol c` (per-name fold, :73-77) | :93 | folded into C0 gap with helpers :73-84 — LIMITATIONS.md:30 |
| `mintOK` equality + trace "C0" | :97-99 | inexpressible (PAS-15(12), PAS-11 DON'T), recorded fail-open — header :13-19, LIMITATIONS.md:24 |
| `txOutputSpent = V2.spendsOutput txinfo refHash refIdx` + trace "C1" | :103-105 | **spelled**: `require Context.Tx.AuthoritySpent("0…0", 0);` (.pascard:49) — the CU-201/CU-203 mapping of spendsOutput; trace label dropped and recorded (header :29-30, LIMITATIONS.md:29) |
| conjunction `mintOK && txOutputSpent` | :107 | sequential single-`require` structure (PAS-07; no `and` exists on this surface) — one require = the one expressible conjunct |
| `OneShotCurrency (refHash, refIdx)` parameter (lifted) | :60-67, :71, :109-113 | no parameterization form; ref rendered as disclosed all-zero 64-hex + index 0 instantiation template (PAS-21(3)) — header :7-13, LIMITATIONS.md:25 |
| `curAmounts :: AssocMap.Map TokenName Integer` | :64 | folded into C0 gap (map types / function decls are PAS-15(7)/PAS-15(9)-class gaps) — LIMITATIONS.md:30 |
| k token names, k may be 0 (haddock) | :148-152 | cited by the omission rationale for `MintsExactlyOne()` — header :20-23, LIMITATIONS.md:27 |

No silent simplification found: the header states the fail-open direction of the C0
loss in plain words ("its loss makes the artifact fail-open on minted amounts and token
names", :18-19) — the opposite of overstatement. PAS-19's mandatory net-relation
sentence is present in both records: "neither weaker nor stronger than the source
policy family — the missing C0 weakens, C1 pinned to the placeholder reference
strengthens" (header :23-26, LIMITATIONS.md:26). I checked the relation claim: at the
literal placeholder instance the artifact accepts nothing (an all-zero 32-byte TxId is
not a spendable output in practice) — strengthening; at a substituted reference the
artifact accepts any mint contents on a ref-spending tx — the C0 weakening. Both
directions are stated; the claim is coherent.

**`MintsExactlyOne()` omission — reviewed and judged correct.** Every other accepted
W3 pascard minting artifact (CU-020 :86, CU-051, CU-203, CU-227) carries it, so the
omission is a deviation from the accepted precedent set; it is recorded with
source-anchored justification (header :20-23, LIMITATIONS.md:27, uncertainty note
:33), so it is not an unjustified deviation. Substantively the justification is right:
in the precedents the source itself demanded a one-token mint fragment (CU-020's
"exactly 1 token minted", Factory.scala:101-107; CU-203's NFT1; CU-227's rule 1), so
`MintsExactlyOne()` anchored a source leg. This source has no such fragment — k is
arbitrary and per-name amounts are arbitrary positive integers (the defining feature
of a currency vs an NFT; even the `SimpleMPS` k=1 wrapper takes a configured `amount`,
:175-179, not necessarily 1). Adding it would fabricate a source-inexistent leg and
reject the policy's core use case (every k≠1 or amount≠1 mint, including the k=0
corner :148-152) while still not expressing C0's exact-equality content. The lane took
PAS-19 rung (a) — spell the expressible subset exactly, record the gap — which is the
correct rung here.

Header line citations were verified one by one against the source read this session:
:86-113, :92-99, :99/:105, :103-105, :71, :109-113, :148-152, :153-193, :60-71, :73-84
— all accurate.

## Class 2 — Surface legality (blocking): PASS

Judged by sanction (A3/A7), not by route acceptance:

- Shell: `program PlutusAppsUseCaseCurrency;` / `params Context` / `purpose minting` /
  `begin … end.` (.pascard:45-51) — exactly FC04's clause order
  (`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:1-4`), i.e.
  PAS-17 shell 2 with the minting purpose; **no** `plutus v3` pragma, so it avoids the
  known v3-pragma-plus-mint-forms grammar failure the review task names. This is the
  composition the task pins as the accepted W3 minting shape (CU-020/CU-137/CU-203/
  CU-051/CU-227 class).
- Guard: `require Context.Tx.AuthoritySpent("…64-hex…", 0);` (.pascard:49) — the FC04
  idiom verbatim (FC04:5, PAS-11); unparenthesized route-register `require` per PAS-07.
- Final bare `accept` with no semicolon, `end.` terminator (PAS-07, PAS-01).
- No invented syntax, no dossier-only forms (`unit`/`interface`/`implementation`,
  `validator … on …`, `data variant`, `reject(…)`, `if/then`, loops, functions, Value
  ops — none present), no foreign entry points, no cross-language leakage (no Aiken
  `expect`, no Haskell `txInfo*` plumbing), exactly one `program` per file.
- Literal: bare lowercase 64-hex, no `0x`/bech32 (PAS-14); index integer `0`.

A6 determination: every form the artifact uses is authority-sanctioned (FC04 route
register + PAS-17.2 + PAS-11 + PAS-14), and there is no parse failure to reproduce —
the artifact parses clean on the baseline route, reproduced below, matching the logged
record. **a6_confirmed: true.** Note per the task's legality law: the clean parse is
not itself the legality evidence — sanction is; the clean parse is consistent with a
route-register artifact and confirms no old-register forms are in play (no `uses`, no
era clause, no `var … as` downcasts).

## Class 3 — Idiomaticity (quality): PASS

- Reads like the canonical FC04 minting example modulo the one justified omission
  discussed in class 1 — same clause order, same guard idiom, same bare-`accept` close.
- Provenance header is the FC05/FC06-form `(** … *)` block (PAS-02) carrying all plan
  §8-A1 fields; density matches the accepted W3 sibling headers (CU-020/CU-051/
  CU-227).
- Naming per PAS-14: program name `PlutusAppsUseCaseCurrency` derived from the unit
  slug in PascalCase; lowercase keywords; no snake_case.
- Lane id `w3-cu-0137-pascard` matches every W3 sibling verbatim (CU-020 :79,
  CU-051, CU-203, CU-227) — the wave-wide convention already reconciled as W2's O-2;
  no unjustified deviation from accepted precedent.
- No style-rule citations to issue: the only legal-but-debatable constructs
  (placeholder inline literal rather than a typed const; `MintsExactlyOne` omission;
  shell 2 over shell 4) are each recorded in LIMITATIONS with rule ids and are the
  precedent forms (CU-203's inline 64-zero txid + index 0 placeholder; CU-019's
  disclosed-placeholder posture).

## Class 4 — Honesty (blocking): PASS

Every testable claim in the companions was audited; none credited as proof:

- VERIFICATION.md pascard section (exit 0, `parsed-clean`, diagnostic `name:
  PlutusAppsUseCaseCurrency`) — **reproduced byte-exactly this session** (command
  below). The recorded "diagnostic" is the first line of the tool's output, as the
  task's parse-evidence law specifies.
- Artifact sha256 `9f6216e0…` and source sha256 `8583f217…` — both re-hashed this
  session, both match the ask pins and the header (:32-37)/SOURCE.md (:3-12) pins.
- Header purpose/date/lane/base-commit/license claims all match reality (verified
  above and in class 5).
- All header/LIMITATIONS source-line citations checked accurate (class 1).
- LIMITATIONS.md pascard section exists and states the net relation (PAS-19), the
  C0 gap with direction, the parameter posture, the omission rationale, the trace-label
  loss, and the off-chain drop — no missing limitation found; the fail-open leg is
  stated in the strongest clear terms, not euphemized.
- The "lane uncertainties" paragraph flags the three judgment calls (placeholder
  posture, MintsExactlyOne omission, shell choice) for exactly the points a reviewer
  would probe — consistent with honest self-reporting, and each was independently
  re-judged above.

## Class 5 — License / provenance (blocking): PASS

Header block (.pascard:32-43) carries: unit-id, corpus-row CC-0137, source-repo
`IntersectMBO/plutus-apps`, source-commit `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
source-path, source-sha256, license Apache-2.0, purpose minting, base-commit
`2c2700dcc…`, date 2026-09-27, lane `w3-cu-0137-pascard`, `reviewer: queued`. SOURCE.md
carries the same data (:3-12). `reviewer: queued` is the correct spelling for an
artifact in its first review round (the queued-plus-reviewer-id form is for artifacts
already through an earlier round, per the review task). License verified against the
pinned repo's LICENSE (Apache); Apache-2.0 is permissive — no GPL/AGPL hygiene issue;
no license text or boilerplate copied into the artifact.

## Class 6 — Parse evidence (blocking): PASS

Reproduced this session, from `/Users/angerman/Projects/zw3rk/cabol`, exactly as the
task names it (no `dune build`/`make` run; the prebuilt binary was present and current
for the baseline — `git log 2c2700dcc..HEAD -- src/pascard` empty):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-137-plutus-apps-use-case-currency/CU-137-plutus-apps-use-case-currency.pascard
name: PlutusAppsUseCaseCurrency
params: [Context]
body: [require; accept]
EXIT=0
```

Exit 0, parsed-clean; first diagnostic line `name: PlutusAppsUseCaseCurrency` —
matching VERIFICATION.md's pascard record (`exit: 0`, `mechanical state: parsed-clean`,
`diagnostic: name: PlutusAppsUseCaseCurrency`) verbatim. The artifact's acceptance is
therefore plain **accepted** (route admits it; no accepted-pending-route disposition is
needed).

## Checks run this session

1. `shasum -a 256` on the artifact and the corpus source — both match the ask pins.
2. Full read of `Currency.hs` (194 lines) at the pinned checkout.
3. Full read of the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. `_build/install/default/bin/pascard parse <artifact>` from the repo root — exit 0,
   output above (no build performed; binary prebuilt).
5. `git log --oneline 2c2700dcc..HEAD -- src/pascard` — empty (baseline parser).
6. Style-authority reads: REVIEW-RUBRIC.md, sections/pascard.md (PAS-01..PAS-21),
   locked fixture `family_vesting_claim.pascard`, FC04 example; precedent reads:
   CU-201 (pilot), CU-020/CU-051/CU-203/CU-227 (W3 siblings).
7. Catalogue-row grep for CC-0137; LICENSE head at the pinned checkout; existence of
   `waves/W3-selection.md`.
8. Hash pinning of all consulted inputs in `SHA256SUMS`.

## What I did NOT check

- The unit's four sibling-language artifacts (cabol/adabasic/karda/cardalog) — out of
  scope for this cell; their own dossiers exist.
- SOURCE.md's controller-level "120/120 provenance_ok" wave claim and any
  staging/gate mechanics — staging files deliberately not read (bias control, plan §9).
- No semantic execution of the artifact (no compile/run of the policy; route behavior
  is explicitly not the legality test at this pin, and no build was permitted).
- Corpus repository code was never executed (read/hash only).
- The translator's self-report: never seen, never requested, never reconstructed.

## Verdict

**ACCEPT** — a6_confirmed: true; zero findings across all six rubric classes. The
artifact may be recorded accepted (plain accept; the baseline route parses it clean).
