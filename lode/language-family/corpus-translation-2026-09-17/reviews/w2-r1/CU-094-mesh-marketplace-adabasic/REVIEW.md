# VERDICT: ACCEPT — CU-094-mesh-marketplace × adabasic (W2 round 1)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-22 per the dispatch's reviewer-identity block; session executed 2026-09-26 host time
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified to
  exist this session (`git cat-file -e` OK; `git log -1 --format=%ci` shows 2026-09-18)
- repo HEAD at review time: `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2
  authoring (T-19/T-12) — 120 artifacts across 24 units, …"), branch
  `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.abas`
  sha256 `e2d8b0a37a88e29b0c84c8d68e2869db37c0935b3280ddbdf6bde2b1beae831b` — verified by my own
  `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row
  (`artifact_sha256`, sha-pinned to the bytes I reviewed)
- recommended recording: **accepted-pending-route** (a6_confirmed = **true** — every locked-surface
  form the artifact uses is fixture/Phase-8/style-guide sanctioned (§2), and the parse failure is
  reproduced by me and logged in VERIFICATION.md byte-identically (§6))
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w2-r1/CU-094-mesh-marketplace-adabasic/`, created with `mkdir -p`). No
  campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md`), `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged; the artifact was not modified;
  no corpus code executed (corpus files read and hashed only); git used read-only (`log`,
  `cat-file`); no builds run (the pre-existing `_build/install/default/bin/adabasic` binary —
  symlink to `../../../default/src/adabasic/adabasic_main.exe`, dated Sep 13 — was invoked for the
  prescribed parse gate only). Campaign ledgers were **read** only, to audit header↔ledger
  consistency per ABA-24(2) and the W1/W2 precedent.

## 0. Verdict in one paragraph

The artifact is a correct, honest, fully sanctioned locked-surface rendering of the MeshJS mesh
marketplace listing validator's spending policy under whole-policy fail-closed posture: the typed
datum decode mirrors the source's own `expect Some(datum)` via the fixture-shaped `DIM` (ABA-07),
the two-arm redeemer dispatch with total `CASE ELSE` is the LD-A4 sanctioned supplemental form
(ABA-12), and both arms — every one of whose source checks is inexpressible on this surface — fail
closed with one distinct quoted `REJECT` per arm, the exact ABA-22 reject-all ladder the accepted
CU-017 precedent established. Every policy-bearing element of the source (single-script-input
guard, seller-proceeds floor, owner-fee leg, seller-key signer check, both validator parameters) is
enumerated in the header banner and again in LIMITATIONS.md with line-accurate citations I
re-verified against `marketplace.ak`; the stated net acceptance relation (strictly stronger — the
artifact accepts nothing) is true; the parse rejection is reproduced and logged byte-identically.
Zero findings in all six rubric classes.

## 1. Fidelity (blocking) — PASS

Source of record read IN FULL this session:
`…/repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/marketplace/aiken-workspace-v2/validators/marketplace.ak`
(63 lines), sha256 `b710742b2a48904eb6ff8c9777b9ee015774329e64e8a35dddedca2b25bba2a8` — my own
`shasum -a 256` matches the dispatch value, the artifact header (`:6`), SOURCE.md (`:9`), and
units.jsonl (`source_sha256`).

Line-by-line trace (source line refs verified against the file as read):

- **Datum decode** — source `:30` `expect Some(datum) = datum_opt` → artifact `:72`
  `DIM Listing AS MarketplaceDatum = Ctx.Datum`. LD-A3: a missing/malformed datum rejects at the
  `DIM`, so the typed decode is carried faithfully; header `:69-72` and LIMITATIONS adabasic §
  lane-note claim exactly this and no more ("datum presence is not a tightening" — correct: the
  source also rejects a missing datum at `:30`).
- **Redeemer dispatch** — source `:31` `when redeemer is { Buy … Close … }` over the two-variant
  type (`:18-21`) → artifact `:74-92` `SELECT CASE REDEEMER / CASE Buy / CASE Close / CASE ELSE`.
  Structure faithful; `CASE ELSE` is unreachable in the source (two-variant match is total) and is
  disclosed as totality-only in header `:60-61` and LIMITATIONS §6 — accurate.
- **Buy arm** — source `:32-52`: `find_input(tx.inputs, input)` (`:33`), `inputs_at` single-match
  (`:35-39`), seller proceeds `get_all_value_to(tx.outputs, datum.seller) |> value_geq(from_lovelace(datum.price + lovelace_of(own_input.output.value)))` (`:41-45`), owner fee
  `get_all_value_to(tx.outputs, owner) |> value_geq(from_lovelace(datum.price * fee_percentage_basis_point / 10000))` (`:46-50`), conjunction at `:51`. Every leg needs tx
  input/output/value inspection, list counting, or arithmetic — none sanctioned (ABA-08: only
  `Ctx.Signers`, `Ctx.ValidityStart`; ABA-13: no iteration; ABA-20 table: value predicates
  pre-lock-only, boolean combinations unattested). Fail-closed `REJECT "buy cannot be verified"`
  (artifact `:80`) is ABA-22 rung b, and reject-all is the permitted posture when the whole policy
  is inexpressible (ABA-22, citing CU-017 — I read that accepted artifact:
  `CU-017-…escrow-aiken.abas:48,57,63,65` is the same one-REJECT-per-arm ladder). Recorded in
  LIMITATIONS adabasic §1 with correct line cites (`:33-39`, `:41-45`, `:46-50`).
- **Close arm** — source `:53-56`: `address_pub_key(datum.seller)` (`:54`) then
  `key_signed(tx.extra_signatories, pub_key)` (`:55`). The locked surface has no address-to-key
  resolution and `Ctx.Signers` is `LIST OF PaymentKeyHash` (ABA-08/ABA-15) while the datum seller
  is Address-typed — no sanctioned coercion exists, so the membership leg cannot be spelled without
  inventing one. Fail-closed `REJECT "close cannot be verified"` (artifact `:87`); recorded in
  LIMITATIONS §2. Reasoning verified against the style guide's sanction lists.
- **Non-spend purposes** — source `:60-62` `else(_) { fail }` → artifact's `SPENDING CONTEXT Ctx`
  (`:68`); per LD-A3 a wrong purpose rejects at the purpose constraint. Purpose never swapped:
  source file is a spend validator, artifact declares and constrains `spending`. (The corpus
  catalogue row's "Spending + minting" is a package-level classification; the pinned source of
  record expresses only the spend purpose, so there is nothing dual-purpose to record at the
  source-file level.)
- **Validator parameters** — source `:23` `validator marketplace(owner: Address, fee_percentage_basis_point: Int)`; both feed only the inexpressible Buy fee leg (`:46-50`).
  The artifact deliberately does NOT relocate them into the datum (header `:44-49`, LIMITATIONS
  §3), citing the CU-031 `wallet_script_hash` precedent — I read that W1-accepted artifact:
  `CU-031-…simple-walle.abas:46-49` carries the identical reasoning verbatim ("its only consumers
  are the inexpressible intent-mechanics legs, the artifact never reads it, and a datum field would
  be dead payload"). This is a disclosed, precedented deviation from ABA-24(3)'s relocation
  default, not a silent drop: under the reject-all posture the parameters have zero acceptance
  impact, and relocating them would break the datum module's shape fidelity to the source datum
  (`:9-16`: seller/price/policy/tokenName — exactly the four fields the schema note at header
  `:51-54` declares).
- **policy/tokenName unread** — header `:19-21` and LIMITATIONS §7 claim the source never reads
  `datum.policy`/`datum.tokenName` on-chain. Verified: the source body (`:30-57`) references only
  `datum.seller` (`:42`, `:54`) and `datum.price` (`:44`, `:49`).
- **Net acceptance relation** — header `:56-59` and LIMITATIONS §4 state "strictly stronger than
  the source: the artifact accepts nothing; the source accepts correctly-constructed Buys (:32-52)
  and seller-signed Closes (:53-56)". True, and stated per ABA-22's net-relation law.
- **vodka_* helpers** — the source imports `address_pub_key`, `key_signed`, `inputs_at`,
  `get_all_value_to`, `value_geq` (`:4-7`) from the vodka workspace, absent from the corpus
  snapshot; W2-selection.md:76 records this as gap-recorded at work-order time, and the artifact's
  treatment (inexpressibility recorded per leg) does not depend on their internals beyond what the
  call sites show. No silent simplification found.

No policy-bearing literal, branch, operator, or state transition is missing, altered, or inverted
without a limitations entry. **No class-1 finding.**

## 2. Surface legality (blocking) — PASS

Form-by-form sanction audit (fixture = `test/family/locked_fc01/family_vesting_claim.abas`, sha256
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` re-verified this session —
matches the style guide's pin):

| Artifact form (line) | Sanction |
|---|---|
| `CONTRACT FamilyMeshMarketplace` … `END CONTRACT` (`:63`,`:94`) | fixture `:1`,`:15`; ABA-01 |
| `TARGET PlutusV3` (`:64`) | fixture `:2`; ABA-03 DO (locked spelling) |
| `USES MarketplaceDatumV1` (`:65`) | fixture `:3`; ABA-03 one module per line |
| `VALIDATOR Marketplace` + `SPENDING CONTEXT Ctx` (`:67-68`) | fixture `:5-6`; ABA-04 |
| `DIM Listing AS MarketplaceDatum = Ctx.Datum` (`:72`) | fixture `:7` (`DIM ClaimDatum AS VestingDatum = Ctx.Datum`); ABA-07 — module-vs-type naming (`MarketplaceDatumV1` module providing `MarketplaceDatum`) mirrors the fixture's `VestingDatumV1`/`VestingDatum` exactly |
| `SELECT CASE REDEEMER` / `CASE Buy` / `CASE Close` / `CASE ELSE` / `END SELECT` (`:74-92`) | LD-A4 supplemental form; ABA-12 DO (verbatim shape incl. `CASE ELSE`) |
| `REJECT "buy cannot be verified"` / `"close cannot be verified"` / `"unsupported redeemer"` (`:80`,`:87`,`:91`) | ABA-06 quoted-message form; LD-A4 (`REJECT "refund is unavailable"`, `REJECT "unsupported redeemer"`); distinct literal per arm per ABA-22 DO |
| Apostrophe comments throughout (`:1-62`, `:69-71`, `:76-79`, `:82-86`, `:89-90`) | ABA-02/ABA-18; LD-A3 (apostrophe/REM only) |

Negative checks run this session: no `*>`/`{…}`/`%`/`//` comment forms, no `WITH`/`MATCH`/`WHEN`/
`FOR EACH`/`TRANSACTION_*`/CONST literals, no tabs (`grep -c "$(printf '\t')"` → 0), ASCII only
(`file`), one statement per line, 4/8/12-space indent matching the accepted CU-017 layout. No
invented syntax, no pseudo-imports, no embedded UPLC, no cross-language leakage (no CABOL/Clog/
Karda/Pascal forms anywhere in the file).

`USES MarketplaceDatumV1` stand-in: recorded in header `:51-54` and LIMITATIONS §5 as a campaign
datum-module stand-in with "no schema products resolve at this base" — I verified the premise:
`grep -rn "VestingDatumV1" src/ examples/family` returns nothing (even the fixture's own module
does not resolve in-repo at this base), and `MarketplaceDatumV1` appears only in this unit's own
files. Same stand-in pattern as accepted CU-017 (`USES EscrowDatumV1`, `:29`) and CU-031 (`USES
FundsDatumV1`, `:71`). **No class-2 finding.**

## 3. Idiomaticity (quality) — PASS

Reads like the canonical examples and the accepted W1 fail-closed ladder: `Family`-prefixed
PascalCase contract name (`FamilyMeshMarketplace`, ABA-17's `Family<Unit><Phrase>` shape), role
validator name (`Marketplace`, cf. fixture `Claim`, CU-017 `Escrow`), PascalCase typed local
(`Listing`), PascalCase datum fields in the schema note, uppercase keywords, apostrophe rationale
comments on the `DIM` and each `CASE` arm (ABA-10's rationale-comment spirit), explicit `CASE ELSE`
with a totality comment (LD-A4/ABA-12), and the net-relation sentence in both header and
LIMITATIONS (ABA-22). The two >79-character lines (`:5`, `:6`) are provenance comment lines (commit
hash, source path); the adabasic guide sets no column cap (the 72-column discipline in the unit's
LIMITATIONS is the cabol section's own rule). **No class-3 finding.**

## 4. Honesty (blocking) — PASS

Claims audited against reality (SOURCE.md/LIMITATIONS.md credited as proof of nothing; each testable
claim re-derived by me):

- Source sha256 — re-verified independently (§1). Header/SOURCE.md/units.jsonl all agree.
- Every line citation in the header (`:23` parameters; `:30` decode; `:33-39` single-input;
  `:41-45` proceeds; `:46-50` fee; `:51` conjunction; `:53-56` Close; `:54` address_pub_key; `:55`
  key_signed) — checked against the source as read; all accurate.
- Inexpressibility claims (no tx input/output/value inspection, no iteration/counting, no
  arithmetic, no address-to-key resolution, `Ctx.Signers` typing) — consistent with ABA-08,
  ABA-13, ABA-15, and the ABA-20 sanction table.
- "No schema products resolve at this base" — verified by grep (§2).
- "The source never reads policy/tokenName on-chain" — verified (§1).
- Net acceptance relation "strictly stronger" — true by construction (artifact accepts nothing) and
  correctly scoped ("datum presence is not a tightening").
- LIMITATIONS exists and is complete (A10): eight adabasic entries plus a lane-uncertainties
  paragraph; nothing in it overstates fidelity. Its "Parse route not executed (work order forbids
  running parsers)" is consistent with VERIFICATION.md being the controller's own 2026-09-26 gate
  record — division of labor, not contradiction.
- Non-relocation of parameters — disclosed with reasoning and precedent, not concealed (§1).
- Lane-uncertainty line "no other CU-094 language artifacts existed on disk when written" — a
  correctly-framed lane-time statement (siblings exist now; it is flagged as an uncertainty, not
  asserted as current state).

**No class-4 finding.**

## 5. License/provenance (blocking) — PASS

Header block (`:1-12`) carries every checklist-A1 field: unit-id `CU-094-mesh-marketplace`,
corpus-row `CC-0094`, source-repo `MeshJS/mesh`, source-commit `bb18f6138413b74a575ab71928e32afc2dd334dc`,
source-path (matches the pinned file), source-sha256 (verified), license `Apache-2.0`, purpose
`spending`, base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date `2026-09-24`, lane
`w2-cu-0094-adabasic`, reviewer `queued`.

- License: Apache-2.0 verified against the pinned checkout's own `LICENSE.md` (Apache License 2.0
  text, sha256 `062a5f13…2fba`) and the corpus license record (`licenses/MeshJS/mesh`); units.jsonl
  and W2-selection.md:76 agree. No GPL/AGPL issue (A8).
- `reviewer: queued` is correct for a first review round (ABA-24(1); never self-filled).
- Ledger consistency (read-only audit): coverage.jsonl CU-094×adabasic row matches the artifact on
  path, sha256, baseline pin, parse exit, and diagnostic; units.jsonl matches repo/commit/path/
  sha256/license.
- Two cosmetic, campaign-wide conventions observed (not findings): (a) header `date: 2026-09-24`
  (lane-ask date, per LIMITATIONS lane note) vs SOURCE.md/VERIFICATION.md `2026-09-26` (authoring
  gate) — the W2 sibling CU-097 carries the identical pair, and both dates are disclosed; (b)
  header lane `w2-cu-0094-adabasic` (zero-padded, per the lane ask) vs coverage.jsonl
  `w2-cu-094-adabasic` — the same padding pattern appears in accepted artifacts (CU-005 header
  `pilot-cu-0005-adabasic` vs ledger `pilot-cu-005-adabasic`; accepted W2 sibling CU-047 header
  `w2-cu-0047-adabasic`). Neither conceals anything; both are recorded here for the controller's
  reconciliation, not charged against the artifact.

**No class-5 finding.**

## 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md (adabasic section) records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`…/CU-094-mesh-marketplace.abas:64:1: [ABAS-E2101] TARGET requires a dotted target name`,
surface-baseline pin `2c2700dcc…`, date 2026-09-26.

Reproduced by me this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.abas:64:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical diagnostic, same exit code, same line:column. Artifact line 64 is `TARGET PlutusV3`
— the locked spelling; the pre-lock route demands the dotted pre-lock spelling (`TARGET
Cardano.PlutusV3`, ABA-03 DON'T, FC00 `port.abas:2`). The rejection therefore stems from a
sanctioned locked form, exactly the A5/A6 evidence state the style guide describes ("this route
rejects the locked fixture … never by weakening the artifact to satisfy the pre-lock route").
Per rubric §5: (a) every rejected/used form is fixture/Phase-8/style-guide sanctioned (§2 table);
(b) the parse failure is reproduced by me and logged in VERIFICATION.md. **a6_confirmed = true;
recommended recording: accepted-pending-route.**

## 7. Checks run (this session, exact commands)

1. `shasum -a 256` on the artifact → `e2d8b0a3…ae831b` (matches dispatch + coverage.jsonl).
2. `shasum -a 256` on the corpus source → `b710742b…bba2a8` (matches dispatch + header + SOURCE.md
   + units.jsonl).
3. `shasum -a 256` on the locked fixture → `964b9604…f649d9` (matches the style-guide pin).
4. `_build/install/default/bin/adabasic parse <artifact>` from repo root → exit 1, diagnostic
   `:64:1: [ABAS-E2101] TARGET requires a dotted target name` (§6).
5. Read in full: artifact (95 lines), source `marketplace.ak` (63 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, style guide `sections/adabasic.md`, rubric, locked fixture.
6. Read precedents: CU-017 `.abas` (accepted fail-closed ladder), CU-031 `.abas` (accepted
   parameter non-relocation precedent), CU-097 `.abas` header (W2 date-convention sibling).
7. `grep -rn "VestingDatumV1" src examples/family` → no matches; `grep -rln "MarketplaceDatumV1"
   src examples` → only this unit's files (schema stand-in premise verified).
8. Read-only ledger audit: `grep CU-094 corpus-idiomatic/cardano-2026-08-29/{units,coverage}.jsonl`;
   lane-padding cross-check via `grep -o '"lane": …' coverage.jsonl` vs `grep "^' lane:"` on
   CU-005/CU-041/CU-047 headers.
9. License: `head -3` of pinned `LICENSE.md` (Apache-2.0 text); corpus `licenses/MeshJS/mesh`
   record exists; corpus catalogue row CC-0094 read (`catalogue/tables/contract_catalogue.jsonl:94`
   — "Spending + minting" is the package-level purpose field).
10. Hygiene: `file` (ASCII), tab count 0, line-length scan (two >79-char provenance comments only).
11. `git log -1` (HEAD `908fdbacc…`), `git cat-file -e 2c2700dcc…` (base pin exists).
12. W2-selection.md:76 read — CU-094 row notes vodka_* helpers absent, gap-recorded at work-order
    time.

## 8. What I did NOT check

- I did not build anything (`dune build`/`make` forbidden by the dispatch); the parse gate used the
  pre-existing installed binary only. The binary's provenance (which source revision produced it)
  was not audited beyond its symlink target and date.
- I did not execute or compile any corpus code (READ ONLY law); the vodka_* helper bodies are
  absent from the snapshot, so their semantics were assessed only at the call-site level, as the
  work order's own gap record does.
- I did not review the sibling artifacts (`.cabol`, `.clog`, `.karda`, `.pascard`) of this unit;
  they are separate cells with their own reviewers. Cross-language reconciliation of the parameter
  non-relocation choice (karda relocated them; pascard/cardalog/cabol variants differ per their
  LIMITATIONS sections) is controller-owned per ABA-23/KRD-18-style unit reconciliation and is not
  this cell's blocking concern — the adabasic choice is internally sound, disclosed, and precedented.
- I did not verify the off-screen content of the Phase 8 authority HTML beyond the actions the
  style guide cites (LD-A3/LD-A4/FAM-1/FAM-2 as quoted in `sections/adabasic.md`); its sha256 is
  pinned in SHA256SUMS.
- The `tests/marketplace.ak` sibling file in the corpus checkout (off-chain test driver) was not
  reviewed; it is not the source of record.

## 9. Reviewer identity and bias control

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max; review provider
per the user's 2026-09-24 third substitution (CLAUDE.md). I am not the authoring lane. The
translator's self-report was never requested, seen, or reconstructed; SOURCE.md/LIMITATIONS.md were
treated as claims under audit, not evidence (bias control, plan §9 / rubric §3). Every credited
fact above derives from my own reads and runs listed in §7.
