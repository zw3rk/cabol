# Senior review — W3 round 1 — CU-203-nft-multisig x cardalog

**VERDICT: ACCEPT** (record as `accepted-pending-route`: a6_confirmed = true and the
base-commit route rejects the locked surface — rubric §5 / plan A6)
**Language:** cardalog · **Unit:** CU-203-nft-multisig (corpus row CC-0203, NFT multisig,
Multisig NFT control, MIT) · **Wave/round:** W3 / r1 (first review of this artifact)
**Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 direction after
the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2). Date of
review: 2026-09-27 (campaign clock); session date 2026-09-28. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.

---

## 0. Hash verification (run this session)

```
$ shasum -a 256 \
    /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/lley154/helios-examples/186166e1a8df/nft-multisig/pages/index.tsx \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.clog
a5df812adb7a5086fe9777734d4981347000471eb12e04b869d6f52a16945758  .../nft-multisig/pages/index.tsx
5d305aac2ecee343eb00223c44922f8cb4028205191635055dc46544aa85bc95  .../CU-203-nft-multisig.clog
```

Both match the ask's expected values exactly. Corpus source read IN FULL (353 lines);
corpus tree never executed, never written.

## 1. Fidelity (class 1, blocking) — PASS

Source of record: `nft-multisig/pages/index.tsx` (Helios `minting nft` policy embedded
as a template string, source lines 168–196; compiled + attached as witness at 201–204).
Every policy-bearing element of the embedded policy is accounted for:

| Source element | Evidence | Disposition in artifact |
|---|---|---|
| NFT1 `value_minted == Value::new(assetclass(mph, utf8(name)), 1)` (188) | artifact:44-46, LIMITATIONS.md:63 | recorded unexpressible gap (no locked relation exposes TxInfo field 4 / Value-AssetClass construction+equality) — matches style-guide CLG-15 and the accepted CU-201:32-34 / CU-084:35-40 gap record |
| NFT2 `tx.inputs.any(input.output_id == outputId)` (189–191) | artifact:46-49, LIMITATIONS.md:64 | recorded unexpressible gap (no locked relation for TxInfo field 0 / TxOutputId equality); correctly refuses to import the pre-lock FC04 residual `authority_spent/2` — verified that `authority_spent("111...", 0)` is indeed the pre-lock residual at `examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog:3` |
| NFT3/4/5 `tx.is_signed_by(BUYER/SELLER/ADMIN)` (192–194) | artifact:113-118 | faithfully translated: three `tx_signer(TxInfo, X)` + `buyer/seller/admin(X)` conjunctions, source order preserved |
| ADMIN constant `b9abcf68…c27682` (144) | artifact:101 | exact literal, mechanically compared: `MATCH`, 56 hex chars (28 bytes), LD-D4 `pkh/1` typed fact |
| BUYER/SELLER runtime-derived pkhs (142–143) | artifact:54-60, 90-95, 99-100 | clauseless deployment relations, CLG-19.3 disclosed-placeholder route; the accepted CU-019 `factory_owner/1` is genuinely clauseless (CU-019 .clog:70-72 declares, no clause anywhere in file) — precedent confirmed |
| Token-name parameter (181–184) | artifact:45-46, LIMITATIONS.md:66 | no cardalog call site because it feeds only the gapped NFT1 leg — recorded |
| Redeemer never read (`main(ctx)` ignores it; empty `ConstrData(0,[])` at 212 is off-chain) | artifact:110 | `_Redeemer` named ignore — faithful |
| Minting-only purpose gate | artifact:36-41, LIMITATIONS.md:62 | `_ScriptInfo` named ignore matches every well-formed V3 purpose — strictly wider, honestly recorded; purpose never swapped to `spending_script` |
| Off-chain driver (wallet pick, min-Ada 2000000, collateral, CIP-721 metadata, 3-party signing, submission; 130–307) | artifact:27-30, LIMITATIONS.md:67 | not translated — tx construction, not on-chain policy; disclosed |

No silent simplification found. Every header line-citation I checked against the source
is accurate (168–196, 201–204, 170–172, 142–144, 181–184, 188, 189–191, 192–194, 130–307).
The header's "main never reads the redeemer" is true of the source. W3-selection.md row 3
(`lode/language-family/corpus-translation-2026-09-17/waves/W3-selection.md:78`) confirms
the row's subject is exactly this embedded policy, with the extraction caveat the header
discharges.

## 2. Surface legality (class 2, blocking) — PASS

Every form in the artifact is sanctioned; none invented; no cross-language leakage.

- `:- module(cu203_nft_multisig, [nft_multisig_mint/1]).` — fixture:1 form
  (`test/family/locked_fc01/family_vesting_claim.clog:1`); module name = unit's lowercase
  snake identifier (CLG-02), matching the accepted cu019_/cu201_ convention.
- `:- use_module(cardano_plutus_v3).` — fixture:2. No datum module imported — correct for
  a datum-less minting policy; accepted precedents CU-201:52-53 and CU-084:62-63 do the
  same (CU-104:79-80 likewise).
- `:- plutus(v3).` / `:- export_validator(nft_multisig_mint/1).` — fixture:5-6.
- `:- traversal_bound(tx_signer/2, signatories_of(1)).` — fixture:7 **verbatim**; required
  here because the clause enumerates signatories through `tx_signer/2` (CLG-13; contrast
  CU-201:45-47, which correctly omits it with no enumeration).
- `:- predicate/1`, `:- argument/4`, `:- determinism/2` — exact Phase 8 authority LD-D3
  spellings; signer tests `in`/`semidet` per LD-D3 ("A signer test consumes a key, so it
  is in and semidet"); imported `tx_signer/2` correctly NOT re-declared (LD-D3: "A
  contract does not repeat them").
- `admin(pkh('b9abcf…c27682')).` — exact LD-D4 typed-constant spelling
  (`beneficiary(pkh('…')).`), CLG-10 locked-surface form.
- Head `nft_multisig_mint(script_context(TxInfo, _Redeemer, _ScriptInfo))` —
  context tag 0 arity 3 per LD-D1/fixture:10-13; named ignores per CLG-05/LD-D1; the
  `_ScriptInfo` ignore is the accepted CU-201:63-66 / CU-095:43-49 minting-row spelling.
- Body: conjunction of imported-relation and declared-relation calls with final period —
  LD-D4's own `allow(Tx, Key) :- beneficiary(Key), tx_signer(Tx, Key).` call pattern
  (call-order `tx_signer` first is required by the `in` mode and matches accepted CU-019:94-95).
- Forbidden-form sweep (run this session):
  `grep -n -E '/\*|\*/|^[[:space:]]*#|;|->|![,)[:space:]]|findall|bagof|setof|once\(|assert\(|retract\(|not\(|\\\\\+|::|is nondet|forall|call\(|='`
  over the artifact → all matches are inside `%` comment lines (12,19-29,34-76,97,104);
  zero matches in code lines 79-118. No cut, disjunction, if-then-else, aggregates,
  Mercury syntax, block comments, or foreign family spellings.
- The W3 FC04 minting-shell composition hazard (Context.Tx.MintsExactlyOne /
  AuthoritySpent under `program/params/purpose minting/begin`) is not applicable: this
  artifact uses no FC04 mint forms at all.

## 3. Idiomaticity (class 3, quality) — PASS (two non-blocking observations, below)

The artifact reads like the locked fixture family and the accepted CU-019/CU-201
lineage: same directive skeleton and order, same comment discipline (percent-only,
provenance block first, one explanatory comment at the head — modeled on fixture:9),
same naming discipline (`cu203_nft_multisig`, `nft_multisig_mint/1`, snake_case,
CLG-14), same bound discipline, same clause layout as CU-019:86-95.

## 4. Honesty (class 4, blocking) — PASS

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md that bears
on the cardalog artifact:

- Source-line citations: spot-checked all (see §1) — accurate.
- "the pre-lock FC04 residual fact authority_spent/2, port.clog:3" — verified at
  `examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog:3` — accurate;
  and no dead fact is fabricated in the artifact (no `authority_spent`/`mints_exactly_one`
  anywhere in it).
- "fixture line 7" for the traversal bound — verified (fixture:7).
- "the CU-019 factory_owner/1 precedent" — verified clauseless (CU-019 .clog has no
  factory_owner clause).
- "disposition mirrors the recorded CU-201/CU-084/CU-095 minting rows" — CU-201 and
  CU-084 are accepted pilot artifacts with the identical `_ScriptInfo` disposition
  (CU-201:24-31, CU-084:29-33); CU-095 is a same-wave W3 sibling (corroborating only —
  the accepted precedents carry the disposition on their own).
- Net acceptance relation stated per CLG-17, and stated for BOTH states: as written
  (clauseless buyer/seller ⇒ no solution ⇒ rejects every context until deployment keys
  are supplied) and instantiated (weaker than source: signer-satisfied contexts accepted
  without mint-shape/provenance/purpose gates; no source-accepted mint rejected) —
  artifact:59-67, LIMITATIONS.md:65,68. This is the honest two-state reporting the
  pilot round-1 review forced into CU-017; no false fail-closed or fail-open claim.
- VERIFICATION.md cardalog row — reproduced exactly by me (see §6). No fabricated data.
- No overstatement found; nothing in the companions contradicts the artifact.

## 5. License / provenance (class 5, blocking) — PASS

Artifact header (lines 1-12) carries every A1 field and all verify: unit-id
CU-203-nft-multisig; corpus-row CC-0203 (matches ask and W3-selection.md:78); repo
lley154/helios-examples; pin 186166e1a8dff66b1ddc6a064bc28f322e57150d; path
nft-multisig/pages/index.tsx; source-sha256 a5df812a…5758 (hash verified by me);
license MIT (matches corpus row and W3-selection.md); base-commit 2c2700dcc4b…36f;
date 2026-09-27; lane w3-cu-0203-cardalog (matches the W3 sibling convention
cu-0095/cu-0104/cu-0108); reviewer field reads `queued` — correct for a first-round
artifact (the ask's queued-plus-reviewer-id form is only for artifacts already through
an earlier round). SOURCE.md's per-language block matches the artifact on disk
(path, purpose: minting).

## 6. Parse evidence (class 6, blocking) — PASS, and A6 determination

Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.clog:79:31-79:31: invalid character '['
EXIT: 1
```

Identical (command form, exit, diagnostic) to VERIFICATION.md:39-42. Line 79 col 31 is
the `[` of the module export list (verified: `awk 'NR==79'` → `:- module(cu203_nft_multisig, [nft_multisig_mint/1]).`, col 31 = `[`). I also ran the byte-locked fixture
through the same route: exit 1, `CLOG-LC2-E-PARSE: …family_vesting_claim.clog:1:33-1:33:
invalid character '['` — the same error class on the same locked form, confirming the
HARNESS.md baseline (HARNESS.md:74) and the artifact's claim (artifact:75-77,
LIMITATIONS.md:69). Fixture sha256 recomputed: `a806be07…2ff5`, matching the style
guide's recorded hash. The executable existed and ran (symlink into `_build/default`,
mtime 2026-09-28); no build was attempted (ask forbids it), no staleness finding — the
reproduction matched the recorded evidence and the published baseline.

**A6 determination: a6_confirmed = TRUE.** (a) every locked-surface form used is
sanctioned (§2: fixture-verbatim skeleton, Phase 8 LD-D1–LD-D4 supplemental forms,
CLG-10/CLG-05/CLG-06 spellings, accepted CU-019/CU-201 dispositions); (b) the parse
failure is reproduced by me and logged in VERIFICATION.md. The rejection is the
pre-lock route rejecting the locked surface — evidence, not a defect (rubric §5).

## 7. Non-blocking observations (recorded; neither crosses a blocking class)

**OBS-1 — LIMITATIONS.md omits the CLG-12-mandated note for the LD-D3 directives.**
Style guide CLG-12: the directive forms "are authority-sanctioned supplemental forms,
not fixture-attested; note that in `LIMITATIONS.md` when used." The cardalog section of
this unit's LIMITATIONS.md contains no such note (grep for `CLG-12|supplemental|canonical`
over LIMITATIONS.md → no match), while the accepted CU-019 precedent carries it
(CU-019 LIMITATIONS: "LD-D3 directive declarations … authority-sanctioned supplemental
forms that no canonical `.clog` uses yet (CLG-12) … pending-route with the whole
artifact") and same-wave CU-095 carries it (CU-095 .clog:81-83). Mitigation already in
place: the artifact header cites CLG-12 for the directives (artifact:73-74) and the same
LIMITATIONS section carries the artifact-wide accepted-pending-route disclosure
(LIMITATIONS.md:69). Why not blocking: the construct itself is sanctioned (class 2
clean), no claim is false or overstated (class 4 clean — the note's practical content,
route rejection, is disclosed), and the artifact's constructs are fully idiomatic
(class 3 clean). Exact correction if the controller wants the letter met:
append to the cardalog section — "LD-D3 directive declarations for admin/1, buyer/1,
seller/1 are authority-sanctioned supplemental forms that no canonical .clog uses yet
(CLG-12); pending-route with the whole artifact."

**OBS-2 — trace-label disposition unrecorded in the cardalog section.** The source's
`.trace("NFT1: ")`…`.trace("NFT5: ")` labels (index.tsx:188-194) are dropped without a
cardalog LIMITATIONS entry, while all four sibling languages record the drop
(LIMITATIONS.md:13 cabol, :25 pascard, :39 adabasic, :52 karda; grep in the cardalog
section → no match). Why not blocking: Helios `.trace()` is value-transparent (it
returns its argument; it cannot change the boolean result), so the labels are not
policy-bearing literals, branches, operators, or state transitions under rubric class 1,
and their absence misstates nothing (class 4). Exact correction if desired: append —
"Source .trace labels NFT1:..NFT5: (188-194) dropped as value-transparent diagnostics
with no acceptance effect; no trace construct exists on the locked surface."

## 8. Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the corpus source and the artifact — both match the ask (§0).
2. Full read of the corpus source (353 lines) and of the artifact (118 lines; final
   period + newline verified via `od -c`).
3. Read of rubric, cardalog style guide, locked fixture, FC04 pre-lock port, Phase 8
   authority LD-D1–LD-D4 extract (`sed -n '766,880p' … PHASE8-DESIGN-ACTIONS.html`).
4. Read of precedent artifacts: CU-019, CU-201, CU-084 (accepted pilot), CU-095,
   CU-104, CU-108 (W3 siblings, corroborating only).
5. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic above (§6).
6. Same route on `test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
   `1:33 … invalid character '['`; fixture sha256 recomputed and matched.
7. `awk 'NR==79'` column check: col 31 = `[`.
8. Forbidden/foreign-form grep sweep over the artifact (§2) — code clean.
9. Mechanical ADMIN-literal comparison artifact vs source via grep extraction — MATCH,
   56 hex chars.
10. `grep` over HARNESS.md for the cardalog baseline (lines 25, 42, 74 confirm).
11. W3-selection.md row-3 check (exists; repo/path/category/license match).
12. LIMITATIONS.md greps: CLG-12/supplemental/canonical absent; trace-label entries
    present for four siblings, absent for cardalog.

## 9. What I did NOT check

- The four sibling-language artifacts (.cabol/.pascard/.abas/.karda) and their
  mechanical rows in VERIFICATION.md — each has its own per-language reviewer. In
  particular I did not investigate the cabol row's truncated diagnostic ("…Sy",
  VERIFICATION.md:14) or the karda row's `karda vector: empty` (VERIFICATION.md:35).
- SOURCE.md's campaign-level claims "Controller pre-resolved and hash-verified
  provenance; each lane re-verified independently (120/120 provenance_ok)"
  (SOURCE.md:14-15) — campaign-ledger data outside this review's scope. I verified THIS
  unit's provenance hashes and header data independently instead.
- No dune build / make (forbidden by the ask); no rebuild of the cardalog executable.
- The `cardano_plutus_v3` schema module's actual product behavior — it is a
  named-but-unbuilt product at the base commit (style guide CLG-15 table); no check
  beyond the parse gate is possible, which is exactly what A6/accepted-pending-route
  anticipates.
- The translator's self-report — not in the repo, not requested, not reconstructed
  (plan §9 bias control). SOURCE.md/LIMITATIONS.md were treated as claims to audit, and
  no claim in them was credited as proof without independent verification.
- Corpus code was never executed; the corpus root was never written; no campaign
  ledger, locked-surface dossier, or file under `examples/corpus-idiomatic/` was
  modified. My only writes are this REVIEW.md and SHA256SUMS in this dossier.

## 10. Verdict

**ACCEPT — record `accepted-pending-route` (a6_confirmed = true).** Zero blocking
findings across the six rubric classes; two non-blocking documentation observations
(OBS-1, OBS-2) recorded above with exact one-line corrections should the controller
choose to apply them at recording time. Per the <=2 revise-rounds law no revise round
is spent on this artifact.
