# REVIEW — CU-201-nft-mint × karda (pilot round 1)

**VERDICT: ACCEPT** — record as `accepted-pending-route` per A6 (a6_confirmed = true;
route rejects at the base commit with a reproduced, logged diagnostic). Zero findings in
all six rubric classes; four advisory notes for the controller below (none artifact-level,
none verdict-changing).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.karda`
  sha256 `829cd4471e6835e13f2ff034d916a62328cab5730a2dac6a946c001b4f073c88` — verified by my own
  `shasum -a 256` run, matches the ask.
- **Corpus source of record:** `repositories/lley154/helios-examples/186166e1a8df/nft/contracts/nft.hl`
  sha256 `aeb154b9982fb039278f2771b615adf38d2352deb5840d0f85385769ffa110e3` — verified by my own
  `shasum -a 256` run, matches the ask, SOURCE.md, and the artifact header. Read in full (28 lines).
- **a6_confirmed:** true. (1) Every locked-surface form the artifact uses — q slash comments only,
  one `/` per line at column 0, no code — is sanctioned by KRD-02 and the locked fixture
  (`test/family/locked_fc01/family_vesting_claim.karda:1`). No invented syntax, no unsanctioned
  construct exists in the file to be rejected. (2) The parse failure is reproduced by me and logged
  in VERIFICATION.md (both: exit 1, `karda vector: empty` — verbatim identical).
- **Shape of the artifact:** a code-free disposition record: A1 provenance header (lines 1–12) plus
  contract-prose comments (lines 14–52) keeping both policy conjuncts of the source as their
  contract, with the capability-gap reasoning. This is the shape plan §4.4 contemplates
  ("a unit may skip a language only with a recorded capability gap (which is still a five-cell
  registry row, two of them disposition records)") and the shape its two in-corpus siblings take
  (CU-084: no entry stated for minting-endpoint logic; CU-019: fail-closed entry **only because**
  that source is spending).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present and an ancestor of HEAD `be17e1b92…` via `git cat-file -t` +
  `git merge-base --is-ancestor`). Pilot review round 1 (campaign plan T-14).
- Bias control honored: the translator's self-report was not requested or reconstructed. SOURCE.md
  and LIMITATIONS.md were treated as controller-assembled claims and audited against reality;
  none was credited as proof. No sibling REVIEW.md dossiers were read before forming this verdict.
  No corpus code was executed. Writes were confined to this dossier directory (REVIEW.md, SHA256SUMS).

## Class 1 — Fidelity (blocking): PASS

Source (`nft.hl`, all 28 lines read) vs artifact. Every policy-bearing element is traceable in the
artifact prose or recorded in LIMITATIONS.md (karda section):

| Source element | nft.hl line(s) | Where traceable |
|---|---|---|
| `minting nft` purpose | 1 | artifact header `purpose: minting` (line 8) + prose line 15 |
| `enum Redeemer { Init }`, discarded by `main(_, …)` | 3–5, 13 | prose lines 21–22; LIMITATIONS karda line 49 (faithful omission — source discards it) |
| `TX_ID = #abc123`, `TxId::new`, `TX_IDX = 0`, `TxOutputId::new` | 7–10 | prose lines 17–18, 43–44; LIMITATIONS karda line 48 (no frozen byte-literal spelling; TX_IDX=0 stated in prose, not as a dangling binding) |
| `TN = ""` token name | 11 | prose lines 16–17, 35–36 |
| NFT1: `tx.minted == Value::new(AssetClass::new(mph, TN.encode_utf8()), 1)` | 15–23 | prose lines 34–40 kept as contract; unenforceability recorded (LIMITATIONS karda line 46: tx.minted, current-policy hash, Value/AssetClass construction+equality all unsanctioned — KRD-15 items 5–6, verified) |
| NFT2: `tx.inputs.any(input.output_id == outputId)` | 24–27 | prose lines 42–46 kept as contract, with the correct `any` = at-least-one reading explicitly distinguished from exactly-once; LIMITATIONS karda line 47 |
| `&&` conjunction of NFT1/NFT2 | 23 | prose "both conjuncts" (lines 31–32) + lines 48–52: under the locked guard idiom they become separate `require` guards (KRD-07 two-require idiom, recorded as unreachable while the conjuncts are inexpressible — LIMITATIONS karda line 50) |
| `.trace("NFT1: ")/.trace("NFT2: ")` labels | 23, 25 | prose lines 49–51; LIMITATIONS karda line 50 (no trace facility; labels preserved in the recorded guard mapping) |
| One-shot consequence of the authority UTxO | 7–10, 24–27 | prose lines 18–20 — correct reasoning (spent authority ⇒ input check unsatisfiable thereafter) |

No silent simplification; nothing altered or inverted. **Purpose never swapped:** the source is a
minting policy; the artifact states `purpose: minting`, registers no `spendingValidator` and exports
nothing, exactly per plan A9 ("a Minting policy stays minting") — registering the only sanctioned
combinator would have fixed a spending purpose the source does not have (Phase 8: purpose is fixed
by the combinator call site; style guide KRD-03/LD-K3).

**Expressible subset is genuinely empty — verified, not taken on faith.** The locked surface sanctions
only q bindings/lambdas/application, symbol-key lookup, membership, comparisons, `+/`/`&/` reductions,
`require`, Boolean atoms, the six frozen extensions, and documented TxInfo checked views (KRD-15
preamble). NFT1 needs a minted-value view, a current-policy-hash projection, Value/AssetClass
construction and equality, and an empty byte-string spelling (KRD-15 items 5–6, 1 — all verified
against the style guide and Phase 8 authority). NFT2 needs an inputs view, per-input output-id
access, and a TxId literal form (items 5, 1). A CU-084-style unregistered pure lambda was correctly
not written: CU-084 could express its decision (`+/0<>amounts`) because its own source distilled the
check to a non-empty decision over quantities passed as a parameter; CU-201's checks are an equality
against a constructed Value and a membership against an unfrozen literal — any lambda would either
invent unsanctioned ops or state a weaker surrogate rule, which the CU-019 in-corpus law
("a surrogate condition would state a rule the source does not make",
`CU-019-…karda:59-60`), KRD-10 DON'T, and plan §3 ("never invents syntax or silently drops
policy") all forbid. The CU-019 fail-closed spending shape was correctly rejected for this source:
CU-019's source **is** spending, so its fail-closed entry preserves purpose; here it would swap it.

**Lane-flagged uncertainty (1) — Helios `Value ==` whole-map vs per-asset-class — could not be
resolved mechanically from the bundle** (see "Not checked"); the artifact's whole-value reading is
the natural reading of `value_minted == Value::new(tt_assetclass, 1)` and the uncertainty is
explicitly flagged with its direction in LIMITATIONS ("the stated NFT1 contract would be slightly
stronger than the source") — honest handling, not a fidelity break.

## Class 2 — Surface legality (blocking): PASS

The file contains only q slash comments (header block lines 1–12, prose lines 14–52), each line
starting `/ ` at column 0 — the comment form of the locked fixture
(`family_vesting_claim.karda:1`) and KRD-02 ("write the A1 provenance block … as q slash comments,
one `/` per line"). KRD-01 layer citation present: prose lines 14–15 ("translated onto the locked
Karda surface"). No percent comments, no pre-lock vocabulary, no code at all, hence no invented
syntax and no cross-language leakage (Helios spellings appear only as quoted source-mapping
documentation inside comments; `require` appears only as a reference to the karda idiom).
A7 clean: no host-language code, no expected-answer tables, no embedded UPLC, no pseudo-imports
(no `imports:` line is present — correct, since nothing is imported or compiled).

Frozen-extension claim verified: artifact prose lines 25–27 state the list as exactly
module/`imports:`/`constrType`/`cast`/`spendingValidator`/`exportValidator` — matches KRD-15 item 2
and the Phase 8 authority text ("Freeze `module`, top-level `imports:`, namespace resolution,
`constrType`, `cast`, `spendingValidator`, and `exportValidator` contracts",
PHASE8-DESIGN-ACTIONS.html lines 1268–1270; the style guide and LIMITATIONS cite this as
"1267–1269" — see advisory note N2). No minting combinator exists there; claim verified.

Route behavior was treated as evidence, not as the legality test (ask, class 2): at the base commit
the route rejects even the locked fixture itself — reproduced: `_build/install/default/bin/karda
check test/family/locked_fc01/family_vesting_claim.karda` → exit 1,
`karda syntax line 1, column 1-line 1, column 1: unexpected character` (matches the style guide's
Verification note exactly).

## Class 3 — Idiomaticity (quality): PASS (no findings)

No code exists to judge against KRD-04…KRD-14; the disposition-record prose is idiomatically
consistent with its two in-corpus siblings (same header block layout as CU-084/CU-019 karda cells,
same slash-comment mapping-prose structure, lowerCamelCase n/a). Nothing to rewrite; zero
quality findings.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md and LIMITATIONS.md (karda section) was audited and held:

- `CU-084-transaction-level-minting.karda:26-31` — cited content verified verbatim in that file
  (source declares no validator entry; a spendingValidator registration would fabricate an entry
  and datum; no minting combinator is sanctioned; nothing exported).
- CU-019 surrogate law — verified at `CU-019-…-factory-aike.karda:59-60`.
- FC04 contrast ("the family's FC04 canonical one-shot mint instead requires the authority ref
  exactly once — I followed the source, not FC04") — verified:
  `examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda` comment "must occur exactly
  once among inputs" and `authority_once: (+/ int' authority_matches) = 1`. The artifact followed
  the source's `any` (at-least-one) — correct fidelity choice.
- KRD-15 item citations (1, 2, 5, 6) — verified against `sections/karda.md`.
- Phase 8 citations: lines 190–192 ("The exact AdaBasic and Karda constant-literal spellings remain
  open decisions outside the locked FC01 fixtures") — verified verbatim; line 1281 ("Freeze AdaBasic
  and Karda source-literal constructors for 28-byte identities") — verified.
- "Route check not run by the lane; controller verifies; accepted-pending-route per A6" — consistent
  with VERIFICATION.md, whose karda diagnostic I reproduced verbatim (class 6 below). No fake
  verification data anywhere in the unit's VERIFICATION.md karda row.
- SOURCE.md karda section (artifact path, purpose minting, provenance verified) — matches reality
  (my independent shasum run confirms the provenance).
- No overstated fidelity claims: the artifact and LIMITATIONS describe the conjuncts as *kept as
  contract, not as code*, and enumerate each missing capability; the three lane uncertainties are
  flagged with direction and alternative readings rather than buried.

## Class 5 — License/provenance (blocking): PASS

- Header (artifact lines 1–12) carries all A1/KRD-02 fields: unit-id, corpus-row (CC-0201),
  source-repo (lley154/helios-examples), source-commit (186166e1a8df…), source-path
  (nft/contracts/nft.hl), source-sha256 (matches my run), license MIT, purpose minting,
  base-commit 2c2700dcc… (exists; ancestor of HEAD), date 2026-09-22, lane pilot-cc-0201-karda,
  `reviewer: queued` — correct per the ask: this artifact has had no earlier review round
  (no prior CU-201 dossier exists under `reviews/`; only pilot-r1, this round).
- MIT verified independently: `repositories/lley154/helios-examples/186166e1a8df/LICENSE` begins
  "MIT License / Copyright (c) 2023 Context Solutions Inc."; corpus `licenses/lley154` registry dir
  present. No GPL/AGPL concern (A8).
- Catalogue row verified independently: `manifest/contracts.jsonl` CC-0201 — "NFT mint", canonical
  use case "NFT minting", Script purpose "Minting", language Helios, primary URL
  github.com/lley154/helios-examples; matches the ask's row data, W0-pilot-selection.md row 8, and
  SOURCE.md. The nft example's `package-lock.json` resolves `@hyperionbt/helios` at exactly 0.13.28.

## Class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md karda row records: command `dune exec karda -- check <artifact>` (executed via
  `_build/install/default/bin/karda`), exit 1, mechanical state `parse-rejected-route-prelock`,
  diagnostic `karda vector: empty`; baseline pin `2c2700dcc…` recorded in the file header.
- **Reproduced myself** (from `/Users/angerman/Projects/zw3rk/cabol`):
  `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.karda`
  → stdout/stderr `karda vector: empty`, `EXIT=1`. Diagnostic and exit match the record verbatim.
- A6 determination: **a6_confirmed = true** — every form used is authority-sanctioned (comments
  only, KRD-02/fixture) and the failure is reproduced and logged. See advisory note N1 on the
  precise nature of this rejection before labelling the cell.

## Advisory notes (non-blocking; controller-owned records, not artifact defects)

- **N1 — the karda rejection is structural, not surface-baseline.** The fixture fails the pre-lock
  route with `unexpected character` at 1:1 (a locked-form rejection that disappears when the route
  catches up); this artifact fails with `karda vector: empty` because the file is deliberately
  code-free — a diagnostic that will **recur** at the integration gate even after the locked route
  lands, unless disposition-record cells are exempted from the parse gate or labelled accordingly.
  The VERIFICATION.md template label `parse-rejected-route-prelock` misattributes the cause for
  this row; the underlying data (exit + diagnostic) is exact. Recommend the coverage row read
  `accepted-pending-route` with a disposition-record annotation so the integration gate does not
  treat the recurring `vector: empty` as a regression.
- **N2 — citation range off by one.** Style guide KRD-15 item 2 and LIMITATIONS.md karda line 44
  cite the frozen-extension list as "authority lines 1267–1269"; the Freeze sentence actually spans
  PHASE8-DESIGN-ACTIONS.html lines 1268–1270 (`spendingValidator`/`exportValidator` fall on 1270).
  Content verified true; the range should be corrected in STYLE-GUIDE v1.1 maintenance (plan T-25),
  not in this artifact.
- **N3 — the CU-084 precedent is sibling authorship, not reviewed-accepted.** The artifact's
  "recorded CU-084 disposition" (prose lines 30–31) refers to the disposition CU-084's karda cell
  records in-corpus (verified at its lines 26–31); CU-084's own header reads `reviewer: queued` and
  its review runs in this same pilot round, and no campaign ledger exists yet (no
  review-log.jsonl/coverage.jsonl found in the campaign directory). If the CU-084 review rejects
  that disposition, revisit this cell's precedent citation — though this artifact's disposition
  stands independently on plan §3/A9 and KRD-15 regardless.
- **N4 — lane uncertainty (1) unresolved from the bundle.** The bundle's HeliosLang checkout is
  `@helios-lang/compiler` v0.17.32 while the example pins v0.13.28; the v0.13-era `Value.__eq`
  builtin is not present in the bundled compiler subtree. Partial evidence consistent with the
  artifact's whole-value reading: the bundled compiler's generic equality is
  `__core__equalsData(to_data(self), to_data(other))` (`makeRawFuncs.js:55-57`) — whole-serialization
  equality. Recorded as unresolved; the LIMITATIONS flag already states the direction of the
  possible deviation ("slightly stronger than the source"), which is the honest posture.

## Checks run (all executed in this review session, 2026-09-22)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.karda`
   → `829cd447…073c88` (matches ask).
2. `shasum -a 256 …/repositories/lley154/helios-examples/186166e1a8df/nft/contracts/nft.hl`
   → `aeb154b9…a110e3` (matches ask/SOURCE.md/header).
3. Full read of `nft.hl` (28 lines) and of the artifact (52 lines).
4. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.karda`
   → `karda vector: empty`, `EXIT=1` (reproduces VERIFICATION.md karda row verbatim).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → `karda syntax line 1, column 1-line 1, column 1: unexpected character`, `FIXTURE_EXIT=1`
   (confirms pre-lock route at base commit, per style guide Verification note).
6. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda`
   → `ad279f33…5d0b6153` (matches the style guide's exemplar pin).
7. `git cat-file -t 2c2700dcc…` → `commit`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
   `git rev-parse HEAD` → `be17e1b92…`.
8. Full reads: SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md;
   plan §3/§4/A1–A12 extracts (`sed -n '120,160p;270,305p'`); Phase 8 authority extracts
   (lines 188–193, 1266–1270, 1281 via `sed`/`grep`).
9. Precedent reads: `CU-084-transaction-level-minting.karda` (full), `CU-019-…-factory-aike.karda`
   (full), `examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda` (full).
10. Corpus bundle (read-only): `manifest/contracts.jsonl` CC-0201 row; `manifest/contract-source-map.jsonl`
    CC-0201 row; pinned checkout `LICENSE` (MIT, Context Solutions Inc.); `licenses/lley154` presence;
    `nft/package.json` + `package-lock.json` (helios 0.13.28 resolved).
11. Bundled HeliosLang compiler inspection for Value `==` semantics (v0.17.32; `makeRawFuncs.js:55-57`
    generic equalsData; no v0.13 Value builtin found — N4).
12. Campaign-ledger search (read-only): no `review-log.jsonl`/`coverage.jsonl`/`campaign.lock.json`/
    `STATUS.md` exists yet under `corpus-translation-2026-09-17/` (N3); `waves/W0-pilot-selection.md`
    row 8 verified for CU-201 (MIT, minting, W0-candidate).

## Not checked

- The other four language cells of this unit (.abas/.cabol/.clog/.pascard) and their gates — out of
  scope; separate reviewers.
- Execution or compilation of the Helios source (prohibited); Helios v0.13.28 `Value ==` exact
  builtin semantics (v0.13 sources not in bundle — N4).
- Karda checker internals explaining why the fixture diagnostic differs from the artifact's
  (observed behavior only; both reproduced).
- Translator self-report — does not exist in the repo per bias control; not requested or reconstructed.
- Sibling pilot-r1 REVIEW.md dossiers — deliberately not read before forming this verdict.
- A11/A12 ledger recording — no ledgers exist yet; controller-owned next step after this verdict.
- No builds were run (`dune build`/`make` prohibited); the installed binaries under
  `_build/install/default/bin/` were used as found and did not report staleness.
