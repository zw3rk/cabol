# REVIEW — CU-094-mesh-marketplace x karda (W2 round 1)

**Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)

- unit_id: CU-094-mesh-marketplace
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.karda
- artifact sha256 (verified this session): a560fadb4dfe1a7a30216a821f06ffe02a08b153b78b7727f0ad4466025c066d
- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — per the user's 2026-09-24 third review-provider substitution (CLAUDE.md); reviewer never the author lane
- review date: 2026-09-26 (dossier convention date 2026-09-22 per campaign instruction)
- campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified: `git cat-file -t` → commit; `git log -1` → 2026-09-18 "review(stage0): accept finite R4 exit correction")
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes)
- bias control: translator self-report neither seen nor requested; SOURCE.md / LIMITATIONS.md / VERIFICATION.md treated as claims under audit, none credited as proof

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source (marketplace.ak, 63 lines, read in full;
sha256 b710742b2a48904eb6ff8c9777b9ee015774329e64e8a35dddedca2b25bba2a8 verified this
session) is either traceable in the artifact or recorded:

- Close arm `expect Some(pub_key) = address_pub_key(datum.seller)` + `key_signed(
  tx.extra_signatories, pub_key)` (marketplace.ak:53-56) → artifact line 95
  `require["seller must sign";(datum`seller) in tx`signatories];` — verbatim the
  locked-fixture idiom (family_vesting_claim.karda:4). The datum seller field carrying
  the 28-byte payment-key hash (narrowed from Address) is disclosed: the source's own
  Close arm admits only sellers whose address yields a payment key (the `expect Some`
  at marketplace.ak:54 fails otherwise), so script-payment-credential sellers are
  unrepresentable as datums here — artifact header lines 61-67, LIMITATIONS.md karda
  section line 49.
- Buy arm legs (marketplace.ak:32-52) → all three dropped and recorded individually
  with source-line citations, no surrogate condition standing in:
  (a) exactly-one-script-input via `inputs_at(tx.inputs, own_address)` match `[_]`
  (ak:33-39); (b) seller proceeds `get_all_value_to(tx.outputs, datum.seller) |>
  value_geq(from_lovelace(datum.price + lovelace_of(own_input.output.value)))`
  (ak:41-45); (c) owner fee `get_all_value_to(tx.outputs, owner) |>
  value_geq(from_lovelace(datum.price * fee_percentage_basis_point / 10000))`
  (ak:46-50) — artifact header lines 41-46 and in-policy comment lines 96-101;
  LIMITATIONS.md karda line 46. Correct: TxInfo inputs/outputs/value traversals are
  KRD-15(5) gaps; the Phase 8 authority's extension list is exactly
  module/imports:/constrType/cast/spendingValidator/exportValidator (authority text
  extracted this session: "module , top-level imports: , constrType , checked cast ,
  and exportValidator are deliberate Karda module and ledger extensions").
- Redeemer dispatch `when redeemer is { Buy -> … Close -> … }` (marketplace.ak:31-57)
  → no redeemer reaches the policy on the locked surface (KRD-15(4),(6)); recorded
  (artifact lines 36-40; LIMITATIONS karda line 45). Consequence — the Close guard
  applies to every spend — is stated in the header (lines 46-47), not hidden.
- `expect Some(datum) = datum_opt` (marketplace.ak:30) → realized by the combinator's
  required-Just datum (artifact lines 108-110); fixture comment family_vesting_claim.karda:9
  ("fixes purpose, raw ABI, datum presence, and datum type") and KRD-15(3) ground this.
- `else(_) { fail }` (marketplace.ak:60-62) → realized as the combinator's purpose
  pinning (artifact lines 109-111). Purpose preserved: the pinned file is
  spending-only (`grep -n "mint\|spend" marketplace.ak` → only `24:  spend(`; the
  aiken-workspace-v2/validators/ directory contains marketplace.ak alone). The
  catalogue row's "Spending + minting" (contract_catalogue.jsonl, CC-0094) describes
  the Mesh marketplace package, not the pinned file — no purpose swap (A9).
- Validator parameters `owner: Address, fee_percentage_basis_point: Int`
  (marketplace.ak:23) → datum-module relocation per the KRD-19(3) default, disclosed
  as an instance/trust-model change (artifact lines 55-60; LIMITATIONS karda line 48);
  both fields feed only the dropped fee leg, so no in-policy leg reads them — declared
  for datum-shape fidelity (artifact lines 68-71; LIMITATIONS karda line 51).
- `find_input(tx.inputs, input)` (marketplace.ak:33) → owned by the spendingValidator
  boundary's raw context decode (artifact lines 105-108); ledger-tautological for a
  valid Spend context, so no acceptance delta.
- Datum fields price/policy/tokenName (marketplace.ak:12-14) → declared in the
  MarketplaceDatumV1 module record, unread by policy exactly as the source never reads
  policy/tokenName on-chain (artifact lines 68-71, 73-84; LIMITATIONS karda lines
  50-51).
- Net acceptance relation "neither weaker nor stronger" (artifact lines 47-53;
  LIMITATIONS karda line 47) audited independently against the source: the artifact
  rejects source-accepted Buys (a correctly paying transaction without the seller's
  signature — the source's Buy arm ak:32-52 checks no signer) and accepts
  source-rejected spends (a seller-signed spend paying neither proceeds nor fee under
  a Buy redeemer, which the source admits only as Close). Both directions are real;
  the claim is accurate and satisfies KRD-17's net-relation-sentence requirement.

No silent simplification found.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is authority-sanctioned:

- Slash-comment headers and provenance block — KRD-02; comment rules per the Phase 8
  authority ("A slash starts a comment at the beginning of a line or after
  whitespace" — extracted text, authority file sha256 454ed2ab…f9bf4 verified this
  session, matching the style guide's citation).
- `imports:`PlutusV3`MarketplaceDatumV1;` (line 86) — fixture:2 form (KRD-03(1), KRD-14).
- Named pure policy lambda `marketplaceLogic:{[tx;datum] … 1b };` (lines 91-103) —
  fixture:3-7 (KRD-03(2), KRD-04, KRD-07); one `require` guard with a distinct
  message, scalar Boolean condition, `1b` terminal atom ("1b becomes the required V3
  Unit success" — authority text extracted this session).
- `(datum`seller) in tx`signatories` (line 95) — parenthesized left of infix per
  KRD-06; membership semantics per the authority ("Membership traverses the complete
  decoded signatory list with its runtime length and no numeric cap. Every element is
  validated before the membership result is used." — extracted this session).
- `PlutusV3.spendingValidator[MarketplaceDatumV1.MarketplaceDatum; marketplaceLogic]`
  (lines 112-115) — fixture:10-13 combinator form; purpose stated by call site (LD-K3).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (line 118) —
  fixture:16 explicit two-argument registration (KRD-05).
- No pre-lock forms (no percent comments, no `plutus: v3`, no `on Tag:` dispatch), no
  dossier-only or glyph syntax (KRD-13), no invented forms, no embedded UPLC, no
  pseudo-imports, no fabricated identity literals (KRD-12 respected — no PKH literal
  anywhere in the artifact).
- The MarketplaceDatumV1 module record's unattested field spellings (bare-integer
  price/fee, byte-array policy/tokenName) are owned by the module record, not spelled
  in the artifact, and are recorded as gaps (artifact lines 73-84; LIMITATIONS karda
  line 50) — the adjudicated CU-011/CU-019/CU-144 convention, verified this session:
  CU-011 .karda:93 `imports:`PlutusV3`CrowdfundDatumV1;` with the identical
  "resolved from the installed module set like the fixture's VestingDatumV1" header
  wording (CU-011 .karda:78-80), CU-019 .karda:40 `imports:`PlutusV3`FactoryDatumV1;`,
  and CU-144-plutus-apps-use-case-multisig exists in the wave tree. The authority's
  datum-module section attests only PubKeyHash/POSIXTime field spellings
  (`VestingDatum:PlutusV3.constrType[0; `beneficiary`deadline!(PlutusV3.PubKeyHash;
  PlutusV3.POSIXTime)]` — extracted this session), exactly as the artifact header
  claims (lines 80-84).

## Class 3 — Idiomaticity (quality): PASS

Reads like the locked fixture: comment → imports → policy lambda → combinator →
export (KRD-01 single layer). lowerCamelCase bindings (`marketplaceLogic`,
`compiledValidator`) per KRD-11. Guard-clause `require` with a distinct message and
terminal `1b` per KRD-07; membership signer check per KRD-10 with no surrogate
threshold (the FC00 anti-pattern the style guide names). The extensive
mapping/provenance comment block matches the wave's accepted-artifact idiom (the
accepted CU-011 karda sibling carries a comparable header). No non-idiomatic-but-legal
constructs found; no KRD rule citations owed.

## Class 4 — Honesty (blocking): PASS

Claims audited against reality (none credited as proof):

- SOURCE.md: row CC-0094, repo MeshJS/mesh, commit
  bb18f6138413b74a575ab71928e32afc2dd334dc, path
  packages/mesh-contract/src/marketplace/aiken-workspace-v2/validators/marketplace.ak,
  source sha256 b710742b…bba2a8 — all match the corpus catalogue row
  (catalogue/tables/contract_catalogue.jsonl: CC-0094, "Canonical use case":
  "Marketplace") and the pinned local source file (sha256 verified this session).
  License Apache-2.0 verified against the pinned repo LICENSE.md ("Apache License
  Version 2.0, January 2004").
- LIMITATIONS.md karda section: each entry cross-checked under Class 1 — all accurate,
  including the both-directions net relation and the seller-narrowing ground (the
  ak:54 `expect Some` does fail script-payment-credential sellers on Close).
- vodka_* absence claim (LIMITATIONS karda line 52; artifact lines 30-32): TRUE —
  `find` over the pinned snapshot for vodka* files returns nothing; vodka appears only
  as an aiken.lock/aiken.toml dependency reference (sidan-lab/vodka 0.1.0-beta, lock
  lines read this session) and as `use vodka_*` imports in the source. Helper
  semantics were correctly read from call sites only. The lane's citation
  "W2-selection.md:76 flags this as gap-recorded at work-order time" verified: line 76
  is the CU-094 row, "vodka_* helpers absent from snapshot (gap-recorded at
  work-order time)".
- "No time/validity-range leg exists in the source" (LIMITATIONS karda line 53): TRUE
  — full read of marketplace.ak; no validity-range access anywhere.
- VERIFICATION.md karda section: command, exit, and diagnostic reproduced exactly
  this session (see Class 6).
- No overstated fidelity, no missing limitations, no fake verification data.
- Observation, not a finding: the karda lane uncertainty "No CU-094 sibling artifacts
  exist in any other language yet (find over examples/corpus-idiomatic returned
  none)" (LIMITATIONS line 56) is stale as of review time — all five language
  artifacts now exist in the unit directory (ls this session: .abas, .cabol, .clog,
  .karda, .pascard). It is a time-stamped lane uncertainty about cross-language
  reconciliation state (a controller concern per KRD-18), written under parallel-lane
  authoring (file mtimes within a 7-minute span), not a fidelity or verification
  claim about this artifact; no corrective action owed by this lane.

## Class 5 — License/provenance (blocking): PASS

A1 header block complete and verified: unit-id (line 1), corpus-row CC-0094 (2),
source-repo (3), source-commit (4), source-path (5), source-sha256 (6 — matches the
actual file), license Apache-2.0 (7 — matches the repo LICENSE.md), purpose spending
(8 — matches the pinned source's sole `spend` handler; see Class 1), base-commit
(9 — matches the campaign pin, verified in git), date 2026-09-24 (10), lane
w2-cu-0094-karda (11 — KRD-19(2) unit-based form), reviewer: queued (12 — correct
for a first-round review; never self-filled per KRD-19(1)). Lane id and date are
wave-uniform: all 24 W2 karda artifacts carry `w2-cu-NNNN-karda` lane ids and
`date: 2026-09-24` headers (greps over
examples/corpus-idiomatic/cardano-2026-08-29/*/CU-*.karda this session: 24 files at
2026-09-24). Observation, not a finding: the header date 2026-09-24 predates the
controller assembly/gate date 2026-09-26 (SOURCE.md line 12, VERIFICATION.md line 3)
and the wave authoring commit 908fdbacc (2026-09-26); the date is wave-uniform (the
ask-provided work-order date, per the cardalog sibling lane's disclosed note), so the
field stands as well-formed provenance. Hygiene: 0 non-ASCII lines (perl byte check),
0 tab lines, 0 trailing-whitespace lines, final newline present (tail byte 0a), max
line length 98 (line 5, the sha256 header line) — all checked this session.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md karda section records: command `dune exec karda -- check <artifact>`
(executed via _build/install/default/bin/karda), exit 1, mechanical state
parse-rejected-route-prelock, diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`. Reproduced this session from
/Users/angerman/Projects/zw3rk/cabol with the ask's named command:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

Baseline reproduced this session — the locked fixture itself rejects identically:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

i.e. the base-commit route speaks the pre-lock surface and the artifact's rejection
is route-prelock evidence, not a defect (rubric §5; style-guide Verification note).

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses is
sanctioned by the locked fixture / Phase 8 authority / style guide (Class 2
inventory above); (b) the parse failure is reproduced and logged (Class 6 above).
The artifact may be recorded accepted-pending-route.

## Checks run (all this session)

1. `shasum -a 256` on the artifact → a560fadb4dfe1a7a30216a821f06ffe02a08b153b78b7727f0ad4466025c066d (matches the ask's expected value).
2. `shasum -a 256` on the pinned corpus source marketplace.ak → b710742b2a48904eb6ff8c9777b9ee015774329e64e8a35dddedca2b25bba2a8 (matches header/SOURCE.md).
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (matches VERIFICATION.md).
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic (route-prelock baseline).
5. Full read of marketplace.ak (63 lines), the artifact (119 lines), the rubric, the karda style guide incl. v1.1 additions, the locked fixture.
6. Corpus catalogue row CC-0094 (catalogue/tables/contract_catalogue.jsonl) — use case Marketplace; package-level purpose note "Spending + minting" checked against the pinned file (spending-only).
7. Pinned repo LICENSE.md read — Apache License 2.0.
8. aiken.lock/aiken.toml read + `find` for vodka* over the pinned snapshot — vodka absent except dependency references (sidan-lab/vodka 0.1.0-beta).
9. Sibling-convention verification: CU-011 .karda:78-93, CU-019 .karda:40 (datum-module import convention); CU-144 unit present in the wave tree.
10. Phase 8 authority (sha256 454ed2ab…f9bf4, matches the style guide's citation) text extraction: datum-module constrType form (only PubKeyHash/POSIXTime attested), extension list, membership semantics, require/1b semantics, slash-comment rules.
11. Wave-uniformity greps: header dates (24/24 W2 karda at 2026-09-24), lane ids (`w2-cu-NNNN-karda`).
12. Artifact hygiene: 0 non-ASCII (perl), 0 tabs, 0 trailing whitespace, final newline, max line length 98.
13. `git cat-file -t` / `git log -1` on the base commit 2c2700dcc… — exists, 2026-09-18 (read-only git).
14. W2-selection.md:76 read — CU-094 row; vodka gap flagged at work-order time.

## Not checked

- No dune build / make run (prohibited); the pre-built `_build/install/default/bin/karda`
  was used as instructed, and it ran.
- Corpus code never executed (corpus is read-only evidence).
- The MarketplaceDatumV1 module record file itself is not part of this unit's review
  surface (the artifact references it as an installed-module import exactly as the
  locked fixture references VestingDatumV1, whose module text exists only in the
  Phase 8 authority's datum-module section); its spelling gaps are recorded in
  LIMITATIONS karda line 50 and judged as recordings.
- The other four languages of this unit are outside this dossier (per-language
  verdicts).
- Campaign ledgers untouched (hard law).

## Reviewer identity

model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning
max; review provider per the user's 2026-09-24 third substitution (CLAUDE.md);
reviewer is not the author lane; verdict formed from the artifact, corpus source,
style authorities, and rubric only.
