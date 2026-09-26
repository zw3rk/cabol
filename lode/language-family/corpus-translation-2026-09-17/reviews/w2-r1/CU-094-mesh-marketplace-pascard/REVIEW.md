# REVIEW — CU-094-mesh-marketplace x pascard

**VERDICT: ACCEPT** (a6_confirmed = true; artifact parses clean on today's route AND every form it uses is authority-sanctioned — A3 judged by sanction, not by route acceptance)

- Campaign: corpus-idiomatic-translation-2026-09-17, W2 review round 1 (campaign plan T-21).
- Reviewer identity: model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). The ask carries "date 2026-09-22"; actual review execution date is 2026-09-26 (the 2026-09-22 token appears to be a template carry-over from the qwen substitution window; identity recorded here exactly as briefed). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present: `git cat-file -t 2c2700dcc…` → `commit`; `git log -1 --format=%ci` shows it is the stage-0 R4 exit correction commit. Repo HEAD at review time: branch `integration/corpus-idiomatic-translation-20260917` (not switched; git read-only).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.pascard` (84 lines, read in full), sha256 `5980939c31523d0a67578844d163d7ff8d9c7c44db98cf75b7f20cd0989838d7` — **verified with `shasum -a 256`, matches the ask**.
- Source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/marketplace/aiken-workspace-v2/validators/marketplace.ak` (64 lines, read IN FULL), sha256 `b710742b2a48904eb6ff8c9777b9ee015774329e64e8a35dddedca2b25bba2a8` — **verified with `shasum -a 256`, matches the ask, the artifact header (:7), and SOURCE.md (:9)**. Corpus never executed (read + hash only).
- Bias control: the translator's self-report is not in the repo and was not requested or reconstructed. SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims; every testable claim was independently audited (below) and none was credited as proof.
- Six classes: fidelity PASS, surface legality PASS, idiomaticity PASS (no findings), honesty PASS, license/provenance PASS, parse evidence PASS (A6 confirmed, parsed clean). Zero blocking findings. Two non-blocking observations recorded (O-1, O-2).

---

## 1. Fidelity (blocking) — PASS

Method: element-by-element trace of `marketplace.ak` (read in full) against the artifact and the pascard sections of LIMITATIONS.md and the artifact header. Every source line citation in the unit's records was checked against the source at the cited lines.

| Source element (marketplace.ak) | Artifact treatment | Evidence |
|---|---|---|
| `pub type MarketplaceDatum { seller: Address, price: Int, policy: ByteArray, tokenName: ByteArray }` :9-16 | `type MarketplaceDatum record seller: PaymentKeyHash; price: Integer; end;` — seller/price positions 0-1 preserved, trailing ByteArray fields dropped, recorded | artifact :68-71; header :49-51; LIMITATIONS pascard :64. Claim "the source validator never reads them" **verified true**: full read shows datum field reads only `datum.seller` (:42, :54) and `datum.price` (:44, :49); `policy`/`tokenName` appear nowhere outside the type declaration |
| `pub type MarketplaceRedeemer { Buy, Close }` :18-21 (Buy=Constr 0, Close=Constr 1 by declaration order) | `type MarketplaceAction = (Buy, Close);` — source order preserved, no constructor dropped or reordered (PAS-18) | artifact :72; header :62-63 |
| `validator marketplace(owner: Address, fee_percentage_basis_point: Int)` :23 — validator parameters | Not instantiated, not relocated to datum; disclosed with reasoning; no literal fabricated | header :44-49; LIMITATIONS pascard :63. Cited precedents verified real: CU-029 `.pascard` header :12-15 establishes "every fixture and example binds exactly one params entry, the ScriptContext" (no script-parameter form); CU-047 `.pascard` header :62-63 is the no-fabricated-key/fee-literal precedent. Both files exist and say what the unit claims |
| `expect Some(datum) = datum_opt` :30 — missing datum rejects | Implicit-datum idiom (`Datum.seller`); header claims rejection at binding | artifact :76, :80; header :59-61. Surface-semantics claim consistent with the FC01/FC05 implicit-datum idiom's documented reading; **not independently executed** (see "What I did NOT check") |
| Buy leg `expect Some(own_input) = find_input(tx.inputs, input)` + `inputs_at … [_]` exactly-one-script-input check :33-39 | Dropped, recorded as capability gap (PAS-15(6) enumeration/counting; PAS-15(8) FindOutput family) | header :43-44; LIMITATIONS pascard :61. Cited range :35-39 **verified exact** (the `when inputs_at … is { [_] -> True; _ -> False }` match) |
| Buy leg proceeds `get_all_value_to(tx.outputs, datum.seller) \|> value_geq(from_lovelace(datum.price + lovelace_of(own_input.output.value)))` :41-45 | Weakened to `require Context.Tx.ValuePaidToAtLeast(Datum.seller, Datum.price);` — floor Datum.price instead of price + spent-input Lovelace; recorded as weakening with net direction | artifact :76; header :36-42, :57-58; LIMITATIONS pascard :60. Cited range :41-45 **verified exact** |
| Buy leg fee `get_all_value_to(tx.outputs, owner) \|> value_geq(from_lovelace(datum.price * fee_percentage_basis_point / 10000))` :46-50 | Dropped, recorded fail-open on fee (needs infix `*`/`/` — PAS-15(11) — plus the owner parameter) | header :44-49; LIMITATIONS pascard :62. Cited range :46-50 **verified exact** |
| Close leg `expect Some(pub_key) = address_pub_key(datum.seller)` :54 + `key_signed(tx.extra_signatories, pub_key)` :55 | `require Context.Tx.SignedBy(Datum.seller);` with `seller: PaymentKeyHash` — exact on expressible datums; Address→PaymentKeyHash retype recorded (stake/script-address sellers unexpressible; source's own expect-Some already restricted Close to pubkey sellers) | artifact :80; header :29-33, :52-53, :56-57; LIMITATIONS pascard :65. Cited range :53-56 **verified exact** |
| `else(_) { fail }` :60-62 — non-spend purposes reject | Purpose pinning: artifact is the spending purpose; stated in header | header :9, :27; source :60-62 verified |
| No validity-interval constraint anywhere in source | None added | header :61-62; LIMITATIONS pascard :67; full read confirms no time/interval helper appears in marketplace.ak |

- No branch inverted: case labels map Buy→Constr 0 policy, Close→Constr 1 policy, matching source tag order; the case is exhaustive over the declared enum (PAS-06).
- Purpose never swapped (A9): catalogue row CC-0094 lists "Spending + minting" (`catalogue/tables/contract_catalogue.jsonl:94`), but the pinned file of record implements only `spend` and fails every other purpose via `else(_) { fail }` (:60-62) — so `purpose: spending` (header :9, SOURCE.md :44) is accurate for the file of record; no dual-purpose gap exists to record.
- Net acceptance relation (PAS-19) stated in header :56-59 and LIMITATIONS pascard :66: Close exact on expressible datums, Buy strictly weaker (payment legs). See observation O-1 for a scoping nit on that sentence — the underlying facts are all recorded.
- No silent simplification found: every dropped/weakened leg has a LIMITATIONS entry with a source citation, and every citation (5 distinct ranges) checked exact.

## 2. Surface legality (blocking) — PASS

Method: every construct in the artifact was matched against the two sanctioned evidence registers (PAS "Evidence registers": locked fixture + FC00–FC07 route examples) and the PAS-15 never-write list. Parse-clean status was NOT credited as legality evidence; sanction was judged form by form.

| Construct (artifact line) | Sanction |
|---|---|
| `(** … *)` provenance header :1-64 | PAS-02 (FC05/FC06 header-comment form) with all A1 fields |
| `program MeshMarketplace;` :66 | PAS-01/PAS-14 (PascalCase from unit slug); FC00:1 |
| `params Context` :67 | FC00:2, FC01-claim:2, FC05-vault:6 |
| `type MarketplaceDatum record … seller: PaymentKeyHash; price: Integer; end;` :68-71 | PAS-04 (FC01-claim:3-6); field types restricted to the evidenced `PaymentKeyHash`/`Integer` pair (PAS-04 DON'T, PAS-15(10)) |
| `type MarketplaceAction = (Buy, Close);` :72 | PAS-04 (FC05-vault:13, FC06:14) |
| `case Context.Redeemer of` with bare constructor labels, per-branch `begin … end`, non-final `end;`, final bare `end`, case-closing bare `end`, program `end.` :74-84 | PAS-06 exact — punctuation verified against FC05-vault:15-26 and FC06:16-27; exhaustive, no `otherwise` |
| `require Context.Tx.ValuePaidToAtLeast(Datum.seller, Datum.price);` :76 | PAS-12 (FC05-vault:19) |
| `require Context.Tx.SignedBy(Datum.seller);` :80 | PAS-08 (FC01-claim:8) |
| final bare `accept` with no semicolon :77, :81 | PAS-07 |
| File shell overall: `program` / `params Context` / type record + enum / `begin … end.`, no era clause, no purpose clause | PAS-17 shell 1 (clauseless route register) exactly — the CU-005/CU-017 precedent the header cites (:17) |

- No PAS-15 gap form is used (no `unit`/`interface`, `validator … on`, `data variant`, `reject(…)`, `if/then/else`, loops, functions, `Option`, subranges, `PosixTime`, infix arithmetic, `Value` ops, non-spending/minting purpose). Verified by full read of the artifact against the PAS-15 list.
- No cross-language leakage: no COBOL/divisions, no karda/cardalog/adabasic forms; comment syntax is the pascard `(** … *)` only.
- The route accepted the file (exit 0) and, independently, every form is register-sanctioned — no old-register or dossier-only form hides behind the clean parse.
- Mechanical hygiene: no tabs, no trailing whitespace, no CR (`grep -n "$(printf '\t')"` → none; `grep -nE ' +$|\r'` → none); file ends `end.\n`.

## 3. Idiomaticity (quality) — PASS, no findings

The artifact reads as FC05 `vault.pascard` with a two-field datum: same shell, same case-dispatch layout, same `require`-then-bare-`accept` rhythm. Naming follows PAS-14 (PascalCase program/type names `MeshMarketplace`/`MarketplaceDatum`/`MarketplaceAction`; lowercase record fields `seller`/`price`; lowercase keywords). Datum operands come from the implicit datum exactly as FC01-claim:8/FC05-vault:17-19. Nothing non-idiomatic-but-legal found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md, LIMITATIONS.md (pascard section + lane uncertainties), VERIFICATION.md, and the artifact header was audited:

- Source sha256 claim (`b710742b…bba2a8`, SOURCE.md :9, header :7, LIMITATIONS pascard lane note :70) — **re-verified this session**: `shasum -a 256` on the pinned file returns exactly that digest.
- Header line citations to marketplace.ak (:35-39, :41-45, :46-50, :53-56, :60-62) — all **verified exact** against the source (see §1 table).
- "The source validator never reads them" (policy/tokenName, header :50-51) — **verified true** by full read (only `datum.seller`/`datum.price` are read).
- "no script-parameter form here (CU-029 precedent)" (header :46) — **verified**: CU-029 `.pascard:12-15` establishes exactly that.
- "no key hash or fee literal is fabricated (CU-047 precedent)" (header :48) — **verified**: CU-047 `.pascard:62-63` is that precedent; and the CU-094 artifact indeed declares no const/literal for owner or fee.
- "Parse gate not run by this lane (forbidden); controller owns verification" (LIMITATIONS pascard :68) — consistent with VERIFICATION.md being controller-owned wave-gate data; the lane's "expected to parse … unverified here" hedge (:70) is accurate and the parse does in fact succeed (§6).
- VERIFICATION.md pascard data (exit 0, parsed-clean, diagnostic `name: MeshMarketplace | params: [Context] | body: [case]`) — **reproduced exactly** by this reviewer (§6); no fake verification data.
- SOURCE.md pascard block (:41-45): artifact path exists, purpose spending accurate, "Provenance verified by lane: yes" independently confirmed.
- No overstated fidelity: the header and LIMITATIONS state the Buy weakening and the dropped legs up front (header :39-63) before any acceptance claim; the net acceptance relation is stated per PAS-19.
- No fabricated helpers, no pseudo-imports, no embedded UPLC (A7).

## 5. License/provenance (blocking) — PASS

- Header carries all A1 fields: unit-id (:2), corpus-row CC-0094 (:3), source-repo MeshJS/mesh (:4), pinned commit (:5), source path (:6), source sha256 (:7, verified), license Apache-2.0 (:8), purpose spending (:9), base commit (:10, verified present), date (:11), lane (:12), reviewer (:13).
- License Apache-2.0 **verified at the pinned snapshot**: `repositories/MeshJS/mesh/bb18f6138413/LICENSE.md:1-3` is Apache License 2.0; corpus also carries `licenses/MeshJS/mesh/bb18f6138413/LICENSE.md`. No GPL/AGPL issue (A8). Corpus row CC-0094 confirmed in `catalogue/tables/contract_catalogue.jsonl:94` ("Mesh marketplace", Marketplace) and W2-selection.md:76 (row 11, Apache-2.0).
- `reviewer: queued` (:13) is correct — this artifact has not been through an earlier review round (W2 round 1; PAS-21(1)).
- Lane id `w2-cu-0094-pascard` (:12) is unit-based per PAS-21(2) and matches the wave convention used by the sibling lanes (the cardalog lane note records these ids were pinned verbatim by the work orders).
- Date split (header :11 `2026-09-24` vs SOURCE.md :12 / VERIFICATION.md :3 `2026-09-26`): the W2 authoring commit `908fdbacc` is dated 2026-09-26 (`git log -1 --format=%ci 908fdbacc` → `2026-09-26 13:48:55 +0900`); the sibling cardalog lane note records header dates were taken verbatim from the lane asks. Both dates are thus explained (ask-pinned header date vs controller gate date); not a fabrication — see O-2.

## 6. Parse evidence (blocking) — PASS; A6 confirmed

- VERIFICATION.md pascard entry (:37-42) records: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), exit 0, mechanical state `parsed-clean`, diagnostic `name: MeshMarketplace | params: [Context] | body: [case]`.
- Reproduced by this reviewer with the ask's named command, run from `/Users/angerman/Projects/zw3rk/cabol`:
  ```
  $ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-094-mesh-marketplace/CU-094-mesh-marketplace.pascard
  name: MeshMarketplace
  params: [Context]
  body: [case]
  EXIT=0
  ```
  Exit and diagnostic match VERIFICATION.md exactly. The executable was present and current (no missing/stale-executable condition; nothing was built — `dune build`/`make` never run).
- **A6 determination: confirmed true.** Every form the artifact uses is authority-sanctioned (route register, §2 table), and there is no parse failure to log — the artifact parses clean. Per the ask, a6_confirmed requires sanction of every form used plus reproduction/logging of any parse failure; both conditions are satisfied (sanction verified form-by-form; parse success reproduced and recorded here). Because the artifact parses clean rather than failing on locked-surface forms, the accepted-pending-route caveat does not need to be invoked — the A3 sanction call stands on the register audit alone.

## Non-blocking observations (not findings; no correction demanded)

- **O-1 — net-relation sentence scoping (class 1/4 territory, judged non-blocking).** Header :57 states "Buy is strictly WEAKER than the source" unscoped, while the Close sentence (:56) is scoped "on expressible datums". Over the full source datum domain, the `seller: PaymentKeyHash` typing also fail-closes Buys whose datum seller carries a script/stake credential (the source's Buy path tolerates any `Address`, ak:41-45; only Close restricts via `address_pub_key`, ak:54) — so over the source's full domain Buy is weaker on payment legs but stronger on credential decode. The underlying fact IS recorded in the same unit records (LIMITATIONS pascard :65 "stake/script-address sellers unexpressible"; header :52-53), and the sibling cardalog/cabol lanes spell out the Buy-side tightening explicitly. The pilot precedent for a misstated net-relation sentence (PAS-19 note re CU-017 cardalog) was repaired as a wording correction, not treated as dishonesty; here the sentence is accurate over the artifact's expressible-datum domain, which the header establishes as its frame, so I judge it a precision nit, not a class-4 overstatement. A future touch-up could append "on expressible datums" to the Buy sentence for symmetry.
- **O-2 — header/gate date split** (header 2026-09-24 vs SOURCE.md/VERIFICATION.md 2026-09-26). Both dates are explained (ask-pinned header date per sibling lane note; authoring-gate date matching commit `908fdbacc` 2026-09-26). Recorded for controller awareness; no provenance defect.

## What I did NOT check

- I did not execute the compiled artifact against any datum/redeemer fixture — no such execution check was named in the ask, and building/running test harnesses was forbidden. The header claim "a missing datum still rejects at the binding" (:59-61) is credited from the sanctioned implicit-datum idiom's documented semantics (FC01/FC05), not from execution.
- vodka_* helper bodies (`address_pub_key`, `key_signed`, `inputs_at`, `get_all_value_to`, `value_geq`, `from_lovelace`, `lovelace_of`) are absent from the corpus snapshot (flagged at work-order time, W2-selection.md:76); their semantics were judged at the call-site level only. This does not affect the verdict: the Buy legs built on them are recorded gaps/weakenings, and the Close mapping (`key_signed` = extra-signatories membership) is the standard reading consistent with PAS-08's `SignedBy` idiom.
- Sibling-language artifacts of CU-094 were not reviewed (out of scope: one artifact); cross-language reconciliation of the seller-narrowing/parameter handling is controller-owned (the unit's own lane notes flag it pending).
- The Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, 98 KB, 31 pascard/PasCard mentions) was confirmed present and hashed, and consulted as the design authority behind the locked surface; no construct in the artifact required a Phase 8 clause-level adjudication beyond the register audit.

## Checks run (this session, in order)

1. `shasum -a 256` artifact → `5980939c…98d7` ✓ matches ask.
2. `shasum -a 256` corpus source `marketplace.ak` → `b710742b…b2a8` ✓ matches ask/header/SOURCE.md.
3. Full read: artifact (84 lines); source `marketplace.ak` (64 lines); REVIEW-RUBRIC.md; SOURCE.md; LIMITATIONS.md; VERIFICATION.md; sections/pascard.md (PAS-01..PAS-21); locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`; FC00/FC01-claim/FC02/FC05-vault/FC06/FC07 pascard examples.
4. `_build/install/default/bin/pascard parse <artifact>` from repo root → exit 0, diagnostic `name: MeshMarketplace / params: [Context] / body: [case]` ✓ reproduces VERIFICATION.md.
5. `grep -n "CU-094\|CC-0094" …/waves/W2-selection.md` → row 11 (:76), Apache-2.0, vodka gap note.
6. `grep -rn "CC-0094" …/catalogue/` → `contract_catalogue.jsonl:94` (Mesh marketplace, Marketplace, "Spending + minting" row purpose).
7. `head -5 …/repositories/MeshJS/mesh/bb18f6138413/LICENSE.md` → Apache License 2.0 ✓.
8. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1 --format="%ci %h %s" 908fdbacc` → 2026-09-26 W2 authoring commit.
9. Precedent verification: `grep` over CU-029 `.pascard` (header :12-15, no script-parameter form) and CU-047 `.pascard` (header :62-63, no fabricated literals) — both cited precedents real.
10. Hygiene: `grep -n "$(printf '\t')"` and `grep -nE ' +$|\r'` on the artifact → no tabs, no trailing whitespace, no CR; `tail -c 20 | xxd` → ends `end.\n`.
11. `shasum -a 256` over all review inputs for SHA256SUMS (artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, source of record, locked fixture, pascard style section, rubric, Phase 8 authority).
