# REVIEW — CU-097-mesh-swap x karda (W2 round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6; a6_confirmed = true)

- unit_id: CU-097-mesh-swap
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.karda
- artifact sha256 (verified this session): fae5895dc5c45b475ce2442e3da59bdcd6cb0f1faf7e8674ef53c9da1ed909c5 (matches the review ask)
- corpus source: repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/swap/aiken-workspace-v2/validators/swap.ak under the corpus checkout; sha256 verified this session: 054d752c4b38eff556f0e2ee360f8f5c1e023377d3ba03815fd1eb9ab825a3fa (matches the review ask and SOURCE.md:9); read IN FULL (185 lines)
- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-26 (dossier campaign-dated per ask header 2026-09-22); campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified real: `git cat-file -t` → commit, "review(stage0): accept finite R4 exit correction"); W2 review round 1 (plan T-21)
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes, verdict law)
- style authorities: sections/karda.md (KRD-01..KRD-19), test/family/locked_fc01/family_vesting_claim.karda (locked fixture, read in full), examples/family/contracts/ FC00–FC07 (karda are pre-lock per KRD-01 — authority over idiom only where the style guide cites them), PHASE8-DESIGN-ACTIONS.html (line anchors spot-checked)

Zero findings in all six scored classes. Findings section below records the per-class audit with evidence.

---

## Class 1 — Fidelity (blocking): PASS

Complete policy inventory of the source validator (swap.ak:29-66) traced against the artifact and LIMITATIONS.md; nothing silently dropped, altered, or inverted.

| Source element (swap.ak line) | Disposition | Evidence |
|---|---|---|
| `validator swap` spending purpose, `else(_) { fail }` (29, 63-65) | purpose pinned by `PlutusV3.spendingValidator` combinator; disclosed | artifact:97-107; fixture:9-13 ("fixes purpose, raw ABI, datum presence, and datum type") |
| `expect Some(datum) = datum_opt` (36) | combinator's required-Just datum | artifact:100-102; KRD-15(3) |
| `SwapRedeemer { Cancel, Swap }` dispatch (24-27, 37) | no locked form (KRD-15(4)); recorded; Cancel guard applies to every spend | artifact:34-54; LIMITATIONS.md:53 |
| Swap: `find_input` + `inputs_at` + singleton match (39-46) | dropped, no surrogate, recorded | artifact:41-45, 89-93; LIMITATIONS.md:54 |
| Swap: `get_all_value_to`/`value_geq` proceeds leg (48-50) | dropped, no surrogate, recorded | artifact:43-44; LIMITATIONS.md:56 |
| Swap: `get_all_value_from`/`value_geq` coverage leg (51-53) | dropped, no surrogate, recorded | artifact:42-43; LIMITATIONS.md:55 |
| Swap: triple conjunction (54) | moot with all three legs dropped; recorded | artifact:89-93 |
| Cancel: `address_pub_key` expect (57) | datum field narrowed Address→PubKeyHash; script-credential initiators unrepresentable; disclosed both places | artifact:56-67; LIMITATIONS.md:57 |
| Cancel: `key_signed(tx.extra_signatories, pub_key)` (58) | translated: `require["initiator must sign";(datum`initiator) in tx`signatories]` | artifact:84-88; LIMITATIONS.md:59 (extra_signatories name has no locked view; membership over the documented signatories view, KRD-10) |
| `MValue`/`SwapDatum` shape (17-22) | fields declared in SwapDatumV1 module for datum-shape fidelity, never read; disclosed | artifact:64-77; LIMITATIONS.md:58 |
| mocktail test harness (68-184) | off-chain scaffolding; not translated; recorded | LIMITATIONS.md:60 |

Net acceptance relation: header (artifact:48-54) and LIMITATIONS.md:53 state "neither weaker nor stronger" with the exact two-sided analysis. I verified both directions against the source: (a) the source Swap arm contains no signature check (swap.ak:38-55 — only input/value conditions), so the artifact rejects unsigned Swap spends the source accepts; (b) the source Cancel arm checks only `key_signed` (swap.ak:56-59), so an initiator-signed spend that pays nothing is admitted by the source only as Cancel, while the artifact admits it under any redeemer — the artifact accepts spends the source rejects under Swap. The characterization is correct and honest. Every source-line citation in the header and LIMITATIONS was checked against swap.ak and is accurate (17-22, 24-27, 29-66, 36, 37, 38-55, 39, 41-46, 48-50, 51-53, 54, 56-59, 57-58, 63-65, 68-184).

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact body (lines 79-110) is a fixture-sanctioned locked form; no invented syntax, no cross-language leakage, no pre-lock mixing, no embedded UPLC, no pseudo-imports:

- `imports:`PlutusV3`SwapDatumV1;` (artifact:79) — fixture:2 form (`imports:`PlutusV3`VestingDatumV1;`); KRD-03(1), KRD-14.
- Policy lambda `swapLogic:{[tx;datum] … 1b };` (artifact:84-95) — fixture:3-7 form; KRD-03(2), KRD-04 (pure, Boolean result; authority lines 939-940 "statically rejects a policy function with a non-Boolean result", spot-checked).
- `require["initiator must sign";(datum`initiator) in tx`signatories];` (artifact:88) — fixture:4 pattern verbatim-shaped; KRD-06 (parenthesized key left of infix), KRD-07 (guard-clause + `1b`), KRD-10 (membership over the complete decoded signatory list; authority lines 969-971 spot-checked).
- `compiledValidator:PlutusV3.spendingValidator[SwapDatumV1.SwapDatum; swapLogic];` (artifact:104-107) — fixture:10-13 form; qualified module type reference per KRD-14.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (artifact:110) — fixture:16 form; KRD-05.
- Slash comments only (KRD-02): all 78 header/comment lines start `/` at line start or after whitespace; no percent comments.
- The `SwapDatumV1` module convention: no in-repo module definition exists — but neither does one for the fixture's `VestingDatumV1` (grep: `VestingDatumV1` occurs only at test/family/locked_fc01/family_vesting_claim.karda:2,11; `SwapDatumV1` occurs nowhere outside corpus-idiomatic). The convention is fixture-sanctioned, adjudicated ACCEPT in w1-r1 (CU-144-plutus-apps-use-case-multisig-karda dossier: "**VERDICT: ACCEPT** — record as `accepted-pending-route` per A6"), and used by same-wave siblings (CU-011 karda:93 `imports:`PlutusV3`CrowdfundDatumV1;`, CU-019 karda:40, CU-094 karda:86). The unattested nested association-type field spellings are disclosed (artifact:69-77; LIMITATIONS.md:58) — only PubKeyHash/POSIXTime field spellings are attested in the authority (lines 947-953, spot-checked).
- The signer-membership spelling follows the CU-094 sibling precedent cited in the header (CU-094 karda:95 `require["seller must sign";(datum`seller) in tx`signatories];`).

A3 is judged by sanction, not route acceptance (rubric §5): all forms sanctioned.

## Class 3 — Idiomaticity (quality): PASS, no findings

Reads like the locked fixture, not the pre-lock FC00–FC07 layer: single locked layer cited in the header (artifact:14-15, KRD-01); four-part skeleton (KRD-03); lowerCamelCase `swapLogic`/`compiledValidator` (KRD-11); `1b` Boolean atom (KRD-12, no embedded key-hash literal — initiator arrives via datum relocation per KRD-19(3), disclosed); distinct `require` message; expressible-subset posture with the KRD-17 net-relation sentence present in LIMITATIONS.md:53; reviewer field `queued` (KRD-19(1)); lane id `w2-cu-0097-karda` matches the wave-wide sibling convention (CU-094: `w2-cu-0094-karda`, CU-210: `w2-cu-0210-karda`).

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md/LIMITATIONS.md claim audited against reality:

- Source sha256 in SOURCE.md:9 and artifact:6 — verified this session (`shasum -a 256` on the corpus file → 054d752c…a3fa, matches).
- vodka helpers "outside the corpus snapshot" (artifact:29-32; LIMITATIONS.md:62) — TRUE: aiken.toml declares `sidan-lab/vodka 0.1.0-beta` as a github dependency; aiken.lock confirms; no `vodka*` directory or `vodka_inputs.ak` exists anywhere in the corpus checkout (find over the pinned repo tree).
- License Apache-2.0 — verified: repo-root LICENSE.md is Apache License 2.0; aiken.toml states `license = "Apache-2.0"`; catalogue row CC-0097 (catalogue/tables/contract_catalogue.jsonl) matches contract name "Mesh swap", use case "Peer-to-peer swap", purpose "Spending".
- "no Swap arm exists on this surface" (artifact:82-83) and the two-sided net-relation analysis — accurate per the class-1 audit; no overstated fidelity (the artifact claims exactly one expressible guard and states the acceptance-relation cost both ways).
- Sibling-precedent claims (artifact:41 "CU-094/CU-011 sibling precedent"; artifact:76-77 "adjudicated CU-011/CU-019/CU-144 module convention") — verified: all four sibling karda artifacts exist and use the cited forms; CU-144's w1-r1 dossier records ACCEPT.
- Lane-session claims (LIMITATIONS.md:62: "verified checks this session: source sha256, header token order, ASCII/tab purity") — the two mechanically testable ones reproduced here: sha256 matches; artifact is pure ASCII, zero tabs, 5908 bytes (python3 byte scan).
- Only-PubKeyHash/POSIXTime-attested claim (artifact:72-74) — verified against authority lines 947-953.
- Membership-semantics paraphrase (artifact:40-41 "membership over the complete signatory list") — verified against authority lines 969-971.
- Base commit 2c2700dcc — exists in this repository.
- No fake verification data: VERIFICATION.md karda record reproduced byte-identical (class 6).

## Class 5 — License/provenance (blocking): PASS

Artifact header (lines 1-12) carries the full A1 block with accurate values: unit-id CU-097-mesh-swap, corpus-row CC-0097, source-repo MeshJS/mesh, source-commit bb18f6138413b74a575ab71928e32afc2dd334dc (the pinned tree exists in the corpus checkout at that commit directory), source-path (file exists, hash matches), source-sha256 (verified), license Apache-2.0 (permissive — no A8 GPL/AGPL concern), purpose spending (matches catalogue "Spending"), base-commit 2c2700dcc…c36f (verified real), date 2026-09-24, lane w2-cu-0097-karda, reviewer `queued` — correct for an artifact in its first review round (rubric ask; KRD-19(1): lanes write `queued`, only the controller fills it after ACCEPT).

Observation (wave convention, not a finding): header `date: 2026-09-24` vs SOURCE.md `Translation date: 2026-09-26`. The same pairing appears in same-wave siblings CU-094 and CU-210 (headers 2026-09-24, SOURCE.md 2026-09-26) — the header carries the lane authoring date, SOURCE.md the controller assembly date; both dates are present as A1 requires and the pattern is uniform across the wave.

## Class 6 — Parse evidence (blocking): PASS; A6 confirmed

VERIFICATION.md:30-35 records for karda: command `dune exec karda -- check <artifact>` (executed via `_build/install/default/bin/karda`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`. This matches the style guide's verification note (sections/karda.md:239-252: the pre-lock route rejects the locked fixture with exactly this diagnostic; `check` is the karda syntax route per HARNESS.md:24,32-36).

Reproduced this session (the named check), from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Exit 1, diagnostic byte-identical to VERIFICATION.md and to the style guide's recorded baseline. Per rubric §5/A6: (a) every locked-surface form the artifact uses is authority-sanctioned (class-2 audit: all forms are fixture:1-16 forms), and (b) the parse failure is reproduced and logged. → **a6_confirmed = true**; the artifact may be recorded `accepted-pending-route`.

---

## Checks run (all this session)

1. `shasum -a 256` on the artifact → fae5895d…909c5 (matches ask).
2. `shasum -a 256` on the corpus source → 054d752c…a3fa (matches ask, SOURCE.md:9, artifact:6).
3. Read in full: artifact (110 lines); corpus source swap.ak (185 lines); SOURCE.md; LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md; sections/karda.md; test/family/locked_fc01/family_vesting_claim.karda.
4. `_build/install/default/bin/karda check <artifact>` from the repo root → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (reproduces VERIFICATION.md).
5. `grep` repo for `VestingDatumV1`/`SwapDatumV1` module definitions → none outside the fixture usage / corpus-idiomatic (convention audit).
6. Corpus catalogue row lookup: `grep CC-0097 catalogue/tables/contract_catalogue.jsonl` → "Mesh swap" / "Peer-to-peer swap" / "Spending" (matches header/SOURCE.md).
7. License verification: head of repo-root LICENSE.md (Apache License 2.0); `cat aiken.toml` (`license = "Apache-2.0"`).
8. vodka vendoring check: `cat aiken.toml`/`aiken.lock` (external github dep sidan-lab/vodka 0.1.0-beta); `find` for vodka sources in the corpus checkout → none.
9. Sibling-precedent checks: grep of CU-011/CU-019/CU-094/CU-144 karda artifacts for `in tx`signatories` / `*DatumV1` forms (all present as cited); CU-144 w1-r1 dossier verdict line read (ACCEPT, accepted-pending-route).
10. Phase 8 authority line anchors spot-checked with `sed -n` + tag strip: lines 947-953 (constrType with PubKeyHash/POSIXTime), 969-971 (membership over the complete decoded signatory list), 936-940 (require/Boolean-result contract).
11. `git cat-file -t 2c2700dcc…c36f` → commit (base commit real).
12. python3 byte scan of the artifact: 5908 bytes, zero non-ASCII bytes, zero tab characters.
13. W2 sibling header convention comparison (CU-094, CU-210 karda headers: date 2026-09-24, lane `w2-cu-NNNN-karda`; SOURCE.md translation dates 2026-09-26) — establishes the date/lane patterns as wave-wide.

## What I did NOT check

- I did not run `dune exec …` or any build (ask forbids builds; the ask named `_build/install/default/bin/karda check`, which I ran — the installed-binary route VERIFICATION.md itself records).
- I did not execute or evaluate the compiled validator (no execution semantics at the pre-lock base commit; none claimed).
- I did not verify that `SwapDatumV1` resolves against any real module set — none exists in-repo; the convention is fixture-sanctioned, adjudicated in W1, and the unattested field spellings are disclosed.
- I did not verify vodka helper internals (get_all_value_from/to, value_geq) against vodka source — not vendored in the corpus snapshot; the artifact reads them from call sites only and says so; every leg that depends on them is dropped-and-recorded, so no translated semantics rests on that assumption.
- The translator's self-report is not in the repo; per bias control (plan §9) I did not request or reconstruct it. SOURCE.md/LIMITATIONS.md were credited only where independently verified above.
- Other languages' artifacts in this unit (`.abas`/`.cabol`/`.clog`/`.pascard`) are out of scope for this per-artifact review; I read the cabol section of LIMITATIONS.md only to audit the karda section's cross-language reconciliation note (LIMITATIONS.md:62 — the "strictly stronger" cabol posture vs "neither weaker nor stronger" karda posture is a real capability difference, redeemer dispatch existing on the cabol locked surface per CBL-28 and not on karda per KRD-15(4); the note flags it for controller reconciliation, which is the correct handling, not a karda-side finding).
- pascard's parsed-clean record in VERIFICATION.md (exit 0) was not reproduced — out of scope for this dossier.

## Reviewer identity

model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third review-provider substitution (CLAUDE.md: Kimi K3 in place of Qwen; GLM-5.3 fallback; never misstate provenance). W2 review round 1 (campaign plan T-21). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
