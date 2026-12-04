# REVIEW (W3 round 1) — CU-020-cardano-foundation-template-factory-scal x pascard

**VERDICT: ACCEPT** (coverage: **accepted**; **a6_confirmed: true**) — zero findings in
all six rubric classes. The artifact is a route-register translation of the minting leg
of a dual-purpose Scalus factory (minting policy + spending validator compiled as one
combined script by the driver): the canonical FC04 minting shell (PAS-17 shell-2 clause
order, `params Context` / `purpose minting`, no era clause) carrying exactly the one
expressible source conjunct — `require Context.Tx.MintsExactlyOne();` for the source's
"exactly 1 token minted under this policy" (Factory.scala:101-107) — with every other
policy-bearing element of the source recorded in LIMITATIONS.md with source-line
citations and style-rule ids, and the net acceptance relation (neither weaker nor
stronger; weaker on Create evidence and redeemer labels, stronger on Destroy, one
disclosed fail-open corner) stated in both the artifact header and LIMITATIONS per
PAS-19. The mechanical gate reproduces byte-exactly: exit 0, first diagnostic line
`name: CardanoFoundationTemplateFactoryScal`. The artifact parses clean because the
shell is a route-register shell (no era clause, no `plutus v3`) — A3 sanction was judged
by the evidence registers, not by route acceptance, and every form used is sanctioned.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.pascard`
- Artifact sha256: `42514132df0615ec4460f7330f90c861ec3a79007a09ed5cc7e95d8ea93ae5e5` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0020 ("Cardano Foundation template — Factory (Scalus)", category "Factory / instance creation", "Script purpose": "Minting + spending") — re-verified this session against `catalogue/tables/contract_catalogue.jsonl` of the corpus checkout
- Corpus source of record: `…/cardano-templates/cbc86fc5d5a2/factory/fullstack/scalus/Factory.scala`, sha256 `610261602ee2859b0abaf770b2515c2dc3f4e41be63733ffed845a4bed1fe846` — re-verified this session with `shasum -a 256`, matches the ask pin and the header/SOURCE.md pin; read in full (205 lines)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty (ran this session) — the working-tree pascard parser is the baseline parser
- License: MIT — verified against `…/cbc86fc5d5a2/LICENSE` ("MIT License", "Copyright (c) 2025 Cardano Foundation")

## Reviewer identity

Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md); date 2026-09-27;
W3 review round 1 (campaign plan T-21). Reviewer is not the author lane; the translator's
self-report was never seen or requested (bias control, plan §9; the staging self-reports
file was deliberately not read). SOURCE.md / LIMITATIONS.md / VERIFICATION.md claims were
audited against reality; none were credited as proof.

## Class 1 — Fidelity (blocking): PASS

The source (read in full) is `@Compile object Factory` (Factory.scala:50-51) defining a
minting policy with redeemer `FactoryAction = Create(tag, seedUtxo) | Destroy` (:33-35)
and a paired spending validator `validateSpend` (:172-191); the driver
`FactoryExample.scala` (present in the pinned checkout, read this session) declares
"Factory Pattern Example — a combined minting + spending validator" (:14) with the
spending address equal to the minting policy hash (:24-25, :41). The catalogue row
itself carries "Minting + spending". The dual-purpose claim in the artifact header
(:10-12) is verified. The artifact translates the minting purpose (header
`purpose: minting/spending` in rendered/dropped order, .pascard:76) and records the
spending leg as dropped — the sanctioned handling of a dual-purpose source per the
review task ("judge the recording, not the gap"). The purpose choice is disclosed with
reasoning: the minting policy is the pinned file's own docstring subject ("A minting
policy acts as a factory", :37-45 — verified, the phrase sits at :39 inside the cited
doc block), and the spending leg's expressible content on this surface is nil — its
creator-sign check reads `datum.creator`, and the only datum-bearing teaching shortcut
admits exactly source-ordered `[beneficiary, deadline]` fields (verified:
`src/pascard/v2_teaching_core.ml:484-489`, `exact_datum_shortcut_legs`), which
`creator` does not fit; its token/burn checks have no value or mint forms (PAS-11/PAS-12
registers). The choice is the recorded-judgment kind, not a silence.

Every policy-bearing element of the source was traced to the artifact or to a
LIMITATIONS entry:

| Source element | Source lines | Disposition |
|---|---|---|
| `ProductDatum(tag: ByteString, creator: PubKeyHash)` | :21-25 | Recorded declared nowhere — minting policy has no spent datum to bind; field type `ByteString` unevidenced, PAS-15(10) (LIMITATIONS pascard :27; header :44-45) |
| `FactoryAction = Create(tag, seedUtxo) \| Destroy`, Constr 0/1 source order | :33-35 | Recorded dropped — case is canonical-Spending-only (PASC-P5-E013) and the minting teaching route rejects `V2_case`; no dispatch emitted, acceptance redeemer-independent (LIMITATIONS :28; header :47-52) |
| `computeTokenName` = `blake2b_256(serialiseData(seedUtxo))` | :62-63 | Recorded dropped — unevidenced hash/codec forms, PAS-13 (LIMITATIONS :24; header :32-36) |
| Seed consumed: `tx.inputs.exists(_.outRef === seedUtxo)` | :96 | Recorded dropped — redeemer payload unbindable (PAS-15(3)/PAS-13), no input-membership predicate; AuthoritySpent would need a pinned literal the source never pins, none fabricated (LIMITATIONS :23; header :28-32) |
| Exactly 1 token minted under this policy, name match, qty `=== 1` | :101-107 | **Translated**: `require Context.Tx.MintsExactlyOne();` (.pascard:86) — the FC04 idiom (FC04 port.pascard:6); the `tokenName === expectedTokenName` conjunct (:106) is inexpressible (name uncomputable) and is recorded inside the same entries |
| Product output at `spendingScriptHash` carrying the NFT qty 1 | :110-116 | Recorded dropped — no output scan (PAS-12/PAS-15(6)), no address/value introspection (PAS-15(11)/(12)), parameter has no surface form (LIMITATIONS :25; header :36-39) |
| Inline-datum decode + tag match + creator signature | :121-126 | Recorded dropped — minted-output datum unreachable from a minting policy on this surface; tag payload unbindable, PAS-13 (LIMITATIONS :26; header :39-44) |
| `validateDestroy`: exactly one token burned, qty `=== -1` | :145-155 (check :150-154) | Recorded unrendered — no burn/quantity predicate; MintsExactlyOne demands qty +1 and rejects every source-valid burn (LIMITATIONS :29; header :47-54). Semantics verified: `src/backend/residual_sc_fragment.ml:1793-1797` ("exactly one token name, quantity exactly one", `PEq [qty; 1]`) |
| `validateSpend`: creator signs; own-input exactly-one factory token; burn qty −1 | :172-191 | Recorded dropped as the disclosed purpose alternative (LIMITATIONS :30; header :15-22) |
| `validateDestroy` @note: Destroy authorization flows through the spending validator's creator gate | :129-139 | Recorded — cross-purpose dependency with no rendering once the spending leg is dropped (LIMITATIONS :31; header :64-66) |
| 12 error-message strings | :193-204 | Recorded dropped — failed require aborts silently, no reject channel, PAS-07/PAS-15(4) (LIMITATIONS :32; header :62-64); counted exactly 12 inline vals in source ✓ |
| Off-chain driver and tests | FactoryExample.scala, test/FactoryTest.scala | Recorded not translated — host scaffolding (header :66-67) |

No silent simplification found. Nothing was added that the source lacks: the single
guard is a strict conjunct-subset of the source's Create checks, and no
`AuthoritySpent` literal was invented (correct: the seed is redeemer-supplied, never
pinned, so PAS-21(3)'s placeholder/const forms do not apply to it; fabricating one
would be an A7 violation). The net acceptance relation (header :54-62; LIMITATIONS :33)
was re-derived independently and is correctly reasoned: every source-valid Create mints
exactly one token at qty +1 and passes the guard ("all source-valid Creates pass" ✓);
an arbitrary-name qty-1 mint passes without seed/name/output/datum/creator evidence and
any redeemer label is accepted (weaker corners ✓); every source-valid Destroy burn
(qty −1) is rejected (stronger, disclosed liveness loss ✓); a Destroy-labeled tx minting
exactly one token is accepted here and rejected by the source (the one fail-open
corner, disclosed ✓). "Neither weaker nor stronger" is the correct net
characterization.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact (.pascard:82-88) is sanctioned:

- `(** … *)` provenance header — PAS-02.
- `program CardanoFoundationTemplateFactoryScal;` / `params Context` / `purpose minting`
  / `begin … end.` with **no era clause** — the FC04 canonical minting shell verbatim
  (`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:1-4`,
  sha-pinned in SHA256SUMS), and PAS-17 shell-2 clause order (params-before-purpose, no
  era clause). The W3-specific composition rule is satisfied exactly: FC04 mint forms
  under `program / params / purpose minting / begin` **without** the `plutus v3` pragma;
  the known grammar failure (v3-pragma-plus-mint-forms) is not engaged. This is the
  same shape as the accepted W3 minting peers CU-137 (.pascard:45-51), CU-203, CU-051,
  CU-227 — and the controller gate's own CU-108 row records a fix "dropped plutus v3
  line (illegal composition with FC04 mint forms; body matches accepted CU-020/CU-137
  shapes)", corroborating this shape as the campaign reference.
- `require Context.Tx.MintsExactlyOne();` — FC04:6 verbatim; PAS-11 DO idiom.
- Bare final `accept`, no semicolon — PAS-07; no `reject` (none exists, PAS-15(4)).
- No invented syntax, no locked-register forms (no `uses`/`plutus v3`/typed params/`as`
  casts — Phase 8 LD-P2/P3/P4 not engaged), no cross-language leakage, no
  pseudo-imports, no embedded UPLC (A7). No `case`/`if`/loops/compound conditions —
  consistent with the teaching route's rejection of `V2_case`
  (`src/pascard/v2_teaching_core.ml:233`, read this session).

Sanction judged by authority (locked fixture + Phase 8 + style guide + FC00–FC07
registers), not by route acceptance; the route also happens to parse it clean (class 6).

## Class 3 — Idiomaticity (quality): PASS — no findings

- Naming per PAS-14: PascalCase program name derived from the unit slug —
  `CardanoFoundationTemplateFactoryScal`. This matches the dominant accepted `-scal`
  convention: CU-006 `CardanoFoundationTemplateAuctionScal`, CU-024
  `CardanoFoundationTemplateLotteryScal` (both verified this session by reading their
  `program` lines); CU-042's `CardanoFoundationTemplateVestingScalus` is the recorded
  outlier, and the lane disclosed the alternative (LIMITATIONS :36) — slug-exact
  derivation kept, which is what PAS-14 pins.
- Shell choice matches the accepted W3 minting-shell peers exactly (CU-137/CU-203/
  CU-051/CU-227: `params Context` / `purpose minting`, no era clause) — consistent
  campaign convention, no deviation.
- Body minimalism: only source-supported guards are emitted. The deliberate non-use of
  `AuthoritySpent` (no pinnable literal in the source) mirrors CU-137's accepted
  reasoning in the other direction ("MintsExactlyOne deliberately NOT added" there
  because the source mints k names; here `AuthoritySpent` not added because the source
  pins no seed literal) — each artifact adds exactly what its source supports, the
  campaign's established idiom.
- Redeemer-independent posture (no FactoryAction enum, no dispatch) matches the
  accepted precedents named in the header: CU-019 ("this artifact discriminates no
  redeemer shape", verified at CU-019 .pascard:16 region) and CU-201 ("no redeemer
  declaration or dispatch is emitted and acceptance is identical for every redeemer
  value", CU-201 .pascard:7-9).
- Header purpose token `minting/spending` follows CU-008's rendered/dropped order
  (verified: CU-008 .pascard:9 `purpose: spending/minting`) — consistent convention for
  dual-purpose sources.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim; none credited as proof, all held up:

- VERIFICATION.md pascard section claims exit 0 / parsed-clean / diagnostic
  `name: CardanoFoundationTemplateFactoryScal` — reproduced byte-identical this session
  (class 6).
- Every source line citation in the header and LIMITATIONS checked against the Scala
  source: :96 (seed consumed), :62-63 (token-name derivation), :101-107 (exactly-one
  mint, name, qty), :110-116 (product output), :121-126 (inline datum + tag + creator),
  :150-154 (burn qty −1), :172-191 (validateSpend), :129-139 (cross-purpose @note),
  :193-204 (error strings — counted 12, claims imply the block; ✓), :37-45 (docstring
  subject). All accurate.
- Parser/lowering claims in LIMITATIONS verified against the compiler sources read this
  session: teaching route rejects `V2_case` (`v2_teaching_core.ml:233`; LIMITATIONS
  cites :232 — off by one, advisory below); exact `[beneficiary, deadline]` datum
  shortcut (`v2_teaching_core.ml:484-489` ✓ exact); `Mint_one` lowers with no datum
  legs via `compile_fragment_legs` (:717-720) building `minting_exactly_one_token`
  (:306-313) ✓; +1 quantity semantics
  (`src/backend/residual_sc_fragment.ml:1793-1797` ✓ — the citation is module-relative,
  `module F = Cabol_backend.Residual_sc_fragment` at v2_teaching_core.ml:11, and the
  cited lines show exactly "exactly one token name, quantity exactly one" with
  `PEq [qty; 1]`); PASC-P5-E013 canonical-Spending-only (`canonical_v2.ml:1447,1502` ✓).
- Dual-purpose claim verified against `FactoryExample.scala:14,24-25,41` and the
  catalogue row CC-0020 ("Minting + spending").
- Precedent claims verified: CU-019 redeemer posture, CU-201 redeemer-independence and
  shell-4 parse history, CU-008 purpose-field order, CU-005/CU-006/CU-008 dual-purpose
  precedent pattern (all read this session).
- SOURCE.md's aggregate "120/120 provenance_ok" — verified exactly: the controller gate
  file `corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl` has 120 rows and 120
  carry `"provenance_ok": true` (counted this session). This unit's own gate row:
  `parse_exit: 0`, `parse_diag: name: CardanoFoundationTemplateFactoryScal`,
  `artifact_sha256: 42514132…`, `a1_ok: true` — all match my independent measurements.
- No overstated fidelity anywhere: the artifact claims exactly one guard and
  exhaustively enumerates what it does not check, including the fail-open corner —
  maximal candor.
- The lane's self-uncertainty note (LIMITATIONS :36) considers and rejects a
  CU-019-style spending artifact with a 56-zero placeholder creator "as fabricating the
  creator identity" — the disclosed reasoning is sound (creator is datum-carried runtime
  data in the source, not an instantiation parameter, so the PAS-21(3) placeholder form
  does not apply) and its disclosure is itself honesty-positive.

## Class 5 — License/provenance (blocking): PASS

Artifact header (.pascard:69-80) carries every A1 field: unit-id
`CU-020-cardano-foundation-template-factory-scal`, corpus-row CC-0020, source-repo
`cardano-foundation/cardano-templates`, pinned commit
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, source-path
`factory/fullstack/scalus/Factory.scala`, source-sha256 `61026160…` (verified this
session), license MIT (verified against the pinned checkout's LICENSE), purpose
`minting/spending`, base-commit `2c2700dcc…` (verified present in git), date
2026-09-27, lane `w3-cu-0020-pascard`, reviewer `queued (a senior review is pending;
you never self-accept)` — correct per PAS-21(1) (first review round; never self-filled).
Lane id matches the W3 unit-based sibling convention: the controller gate rows for this
unit's other four languages carry `w3-cu-0020-{adabasic,cabol,cardalog,karda}`, and the
accepted W3 pascard siblings use the same zero-padded form (`w3-cu-0016-pascard`,
`w3-cu-0137-pascard` — verified this session). SOURCE.md carries the same provenance
block (:3-12) and its pascard entry matches the artifact's header purpose
("minting/spending" ✓). W3 selection: `waves/W3-selection.md` exists and names CU-020
(grep-verified). License hygiene: MIT, no GPL/AGPL decision needed (A8).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard §) records: command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`), exit 0, mechanical state
parsed-clean, diagnostic `name: CardanoFoundationTemplateFactoryScal`.

Reproduced this session with the named binary from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.pascard
name: CardanoFoundationTemplateFactoryScal
params: [Context]
body: [require; accept]
EXIT=0
```

Exit 0 and the first diagnostic line match VERIFICATION.md exactly. Route-at-baseline
checked: `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty (the parser is the
baseline parser); `dune build`/`make` forbidden by the ask and not run; the prebuilt
binary (symlink to `../../../default/src/pascard/pascard_main.exe`) was present and
current for the baseline surface.

**A6 determination: a6_confirmed = true.** The artifact uses zero locked-surface forms
(every form is route-register FC04 — class 2), so "every locked-surface form is
authority-sanctioned" holds vacuously and, substantively, A3 sanction was confirmed by
the authority registers rather than by route acceptance. No parse failure exists, so
the route-lag caveat is not engaged; the successful gate is reproduced and logged.
Coverage is plain **accepted** (not accepted-pending-route), matching the usage of the
flag in the accepted CU-016 W3-r1 pascard dossier (read this session).

## Checks run (this session)

1. `shasum -a 256` on the artifact → `42514132…ae5e5` (matches the ask pin; the gate
   record's `artifact_sha256` matches).
2. `shasum -a 256` on the corpus source `Factory.scala` → `61026160…1fe846` (matches
   the ask pin, header :74, SOURCE.md:9); read in full (205 lines).
3. `_build/install/default/bin/pascard parse <artifact>` → exit 0, output above
   (reproduces VERIFICATION.md byte-exactly).
4. `git log --oneline 2c2700dcc..HEAD -- src/pascard` → empty (parser is baseline);
   the base commit exists (the log command resolved it).
5. Read in full: the artifact (88 lines), REVIEW-RUBRIC.md, sections/pascard.md
   (PAS-01..PAS-21), the locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`, FC04
   `port.pascard` (the minting shell authority), FactoryExample.scala (dual-purpose
   driver evidence), and the precedent artifacts CU-201, CU-137, CU-203 (shell region),
   CU-227 (shell region), CU-051 (grep), CU-019 (posture region), CU-008 (purpose field),
   CU-005/CU-006 (purpose-field grep); plus `program`-line reads of CU-006/CU-024/CU-042
   for the naming convention.
6. Compiler-source verifications (read-only greps/seds): `v2_teaching_core.ml:233`
   (V2_case rejected on the teaching route), `:484-489` (exact [beneficiary, deadline]
   datum shortcut), `:306-313` + `:666-675` + `:717-720` (Mint_one enrollment and
   no-datum lowering), `src/backend/residual_sc_fragment.ml:1695,1793-1797` (+1
   quantity semantics), `canonical_v2.ml:1447,1502` (PASC-P5-E013).
7. Corpus catalogue row CC-0020 re-read (`contract_catalogue.jsonl`): name, category
   "Factory / instance creation", "Minting + spending" purpose confirmed.
8. License verified: pinned checkout `LICENSE` = MIT, Cardano Foundation.
9. Controller gate record `corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl`:
   this unit's pascard row (`parse_exit: 0`, `parse_diag` matching, `provenance_ok:
   true`, sha256 matching, sibling lane ids); wave-wide `provenance_ok` count 120/120;
   the CU-108 row's `controller_fix` citing "accepted CU-020/CU-137 shapes".
10. `waves/W3-selection.md` grep — CU-020 is in the W3 selection.
11. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`) consulted for the PasCard actions
    (LD-P2/LD-P3/LD-P4); not engaged by this route-register artifact (no type section,
    no PaymentKeyHash literal, no subranges).
12. Read the accepted CU-016 W3-r1 pascard dossier (format and a6-flag usage
    precedent) and the CU-020-adabasic W3-r1 sibling dossier's verdict header (unit
    context only; this verdict was formed independently from the pascard evidence).

## Not checked

- The other four languages' artifacts in this unit directory (out of scope: one
  artifact under review). Their existence and the unit-level purpose-split pattern were
  noted only as context; cross-language reconciliation is the controller's CBL-29 task,
  not this review's gate.
- `staging/w3-self-reports.jsonl` — deliberately NOT read (bias control, plan §9; the
  translator's self-report must not be seen or reconstructed).
- The full Phase 8 HTML was surveyed for pascard-relevant actions, not read end to end
  (the normative surface for this review is the locked fixture + style guide + FC00–FC07
  registers; the artifact engages none of the locked-boundary actions).
- `test/FactoryTest.scala` in the pinned checkout (host scaffolding; the artifact header
  records it as not translated — existence confirmed by directory listing only).
- No revise-round history was assumed: this is W3 round 1; `reviewer: queued` in the
  header confirms no prior round filled it.

## Advisory (non-blocking)

- LIMITATIONS :28 cites `v2_teaching_core.ml:232` for the teaching route's `V2_case`
  rejection; the rejecting clause is at :233 (`| P.V2_case { span; _ } :: _ -> Error
  (Unsupported span)`). Off-by-one citation; substance verified true.
- LIMITATIONS :36 cites `v2_teaching_core.ml:707-712` for "Mint_one lowers under
  Minting with no datum legs"; those lines are the tail of the Spending datum-shortcut
  branch — the substantive evidence is :306-313 (Mint_one builds
  `minting_exactly_one_token`), :666-675 (enrolled on Minting only) and :717-720 (the
  no-datum-legs `compile_fragment_legs` path). Claim verified true; citation range
  imprecise. Both advisories sit in the lane-uncertainty note, not in the verification
  record, and neither affects any rubric class.
