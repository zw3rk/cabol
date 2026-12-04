# Senior review (W3 round 1) — CU-203-nft-multisig × karda

**VERDICT: ACCEPT** — coverage record: **accepted-pending-route** (rubric §5 / plan A6:
(a) every locked-surface form the artifact uses is fixture/Phase-8/style-guide sanctioned;
(b) the pre-lock route rejection is reproduced and logged). The artifact is a KRD-17
no-export posture over a minting-only source: the locked surface sanctions no minting
combinator (KRD-15(2), verified against the Phase 8 freeze list), so no entry is stated and
the policy's five conjuncts are kept as contract-in-comments with no weaker surrogate — the
CU-084/CU-201 accepted disposition, matched by the same-wave siblings CU-108/CU-137/CU-227.
Every policy-bearing element of the pinned source is traceable or recorded, the purpose is
preserved (no spending entry fabricated), and the stated net acceptance relation ("strictly
stronger") is true. Two non-blocking observations (O-1, O-2) are recorded below; neither
meets a rubric class's blocking trigger (reasoning in §7).

## Reviewer identity

- Model: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
  ("Let's try to dispatch them via GLM-5.3 (not flash)!") after the Kimi allowance was
  exhausted mid–W3-round-1; fallback law CLAUDE.md "Fourth review-provider substitution —
  2026-09-28" and DEF-E packet §2. Reviewer ≠ author (authoring lane `w3-cu-0203-karda`;
  this reviewer is a fresh W3-r1 spawn, campaign plan T-21).
- Date: 2026-09-27. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Review round: W3 round 1 (no earlier review round for this cell; artifact reviewer
  field correctly reads `queued` — see §5).

## Identity of the bytes reviewed

Artifact:
`examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.karda`

```
$ shasum -a 256 <artifact>
23ff7c1c5364ea92825b6f3fea0e10cc68145dfa3258e26f30b1c8900bda457c   (matches the ask pin)
```

Source of record (read in full, 353 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/lley154/helios-examples/186166e1a8df/nft-multisig/pages/index.tsx`

```
$ shasum -a 256 <index.tsx>
a5df812adb7a5086fe9777734d4981347000471eb12e04b869d6f52a16945758   (matches the ask pin and artifact header :6)
```

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact and corpus source — both match their pins (above).
2. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.karda`
   → **exit 1**, output: `karda vector: empty`. Exactly reproduces VERIFICATION.md's karda
   entry (exit 1, mechanical state parse-rejected-route-prelock, diagnostic
   `karda vector: empty`) and the ask's predicted first diagnostic. The executable exists
   (symlink to `src/karda/karda_main.exe`) and ran — no missing/stale-binary finding.
3. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → **exit 1**, `karda syntax line 1, column 1-line 1, column 1: unexpected character` —
   reproduces the style-guide/HARNESS.md baseline: the campaign-base route speaks the
   pre-lock surface and rejects the byte-locked fixture itself, so route rejection is
   route-state evidence, not an artifact defect (karda.md:239-252).
4. Comment-only shape verified: `grep -cv "^[[:space:]]*/" <artifact>` → **0** non-comment
   lines (94 lines, last without trailing newline). The only surface form used anywhere in
   the file is the q slash comment.
5. Controller gate record `corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl`
   (CU-203 rows): the karda row carries `"lane": "w3-cu-0203-karda"`,
   `"artifact_sha256": "23ff7c1c…"`, `"parse_exit": 1`, `"parse_diag": "karda vector: empty"`,
   `"purpose_header": "minting"`, `"provenance_ok": true` — corroborates header and
   VERIFICATION.md (also present: the pascard row exit 0 `name: NftMultisig`, and the
   cabol/adabasic/cardalog exit-1 rows matching VERIFICATION.md's entries verbatim).
6. Corpus catalogue (`catalogue/tables/contract_catalogue.jsonl`, CC-0203): row exists —
   "NFT multisig", canonical use case "Multisig NFT control", script purpose
   "Minting + spending", primary URL github.com/lley154/helios-examples, "Helios ecosystem
   sources". Matches SOURCE.md's row identity (the purpose tag is coarser than the pinned
   file — see O-2).
7. License at the pin: `repositories/lley154/helios-examples/186166e1a8df/LICENSE` reads
   "MIT License — Copyright (c) 2023 Context Solutions Inc." Header `license: MIT` verified.
8. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html`: sha256 `454ed2ab…f9bf4` matches the pin
   in karda.md:8. Extracted the Karda freeze list ("Freeze `module`, top-level `imports:`,
   namespace resolution, `constrType`, `cast`, `spendingValidator`, and `exportValidator`
   contracts") and the open-decisions bullets ("The exact AdaBasic and Karda
   constant-literal spellings remain open decisions outside the locked FC01 fixtures";
   "Freeze AdaBasic and Karda source-literal constructors for 28-byte identities. FC01 does
   not contain such a literal.") — the two authority facts the artifact's disposition rests
   on. No minting combinator appears anywhere in the freeze list.
9. Locked-route checked views, tested against the checker source: `src/karda/typed_schema.ml:214`
   carries `{ path = ["tx"; "signatories"]; element = Payment_key_hash; … }` in the default
   schema and `src/karda/narrowing_impl.ml:1926-1927` states the route "lowers signer
   membership over the signatories path and validity bounds over the lower-bound path" —
   confirming `tx\`signatories` membership as the one sanctioned signer form (KRD-10), as
   the artifact's TRI-SIGNATURE paragraph claims. The same `default_schema`
   (typed_schema.ml:215-232) also lists `tx.mint.policy/token_name/quantity` and
   `tx.inputs.txid/index` paths — these serve the **pre-lock array route** (the FC00–FC07
   plan-shaped examples; the mint rows' own comment says "WO Phase 2", and
   `[script_info.current_policy]` "lives only on {!Typed.minting_array_schema}"), which
   karda.md KRD-15(5)(6) classifies as "attested only on the pre-lock route; not in the
   locked contract". The artifact's "no sanctioned tx.inputs view / mint view" claims are
   therefore accurate **as locked-surface claims**, and the artifact correctly did not
   target those pre-lock forms (KRD-01, HARNESS §Surface-baseline caveat: never rewrite
   into pre-lock spelling to please the route).
10. Precedent reads (karda artifacts, in full): CU-201-nft-mint (accepted pilot, **same
    repo lley154/helios-examples, same minting-only shape, comment-only file, no export**),
    CU-084-transaction-level-minting (accepted pilot, no-entry posture with one unapplied
    helper), CU-108-opshin-example-nft-minting-policy (W3 sibling, comment-only, cites
    "CU-084/CU-201 disposition"), plus purpose/code-presence greps over CU-137
    (`purpose: minting`, comment+blank only), CU-227 (`purpose: minting`, comment+blank
    only) and CU-020 (`purpose: spending`, expressible-subset validator; minting endpoint
    kept as contract). The artifact's cited "CU-084/CU-201/CU-108 disposition" verifies.
11. Source cross-read (full file): every source-line citation in the artifact header was
    checked against index.tsx — mintScript span 168–196 with `minting nft` at :168;
    TX_ID/txId/outputId interpolation :170-172; BUYER/SELLER pkhs :142-143/:173-174; ADMIN
    `b9abcf6867519e28042048aa11207214a52e6d5d3288b752d1c27682` :144/:175 (quoted verbatim
    in the artifact comment :27-28); token name :183; NFT1–NFT5 conjuncts and trace labels
    :188-194; `.any` at-least-one inputs test :189-191; empty redeemer `ConstrData(0, [])`
    never read :210-212; minAda 2000000 :146/:222-225; pick floor 3500000 =
    2000000+500000+1000000 :147-150; CIP-721 label-721 metadata :241-251; buyer/seller/admin
    signers :231-233; buyer→seller→back-end signing flow :262-307. All verify.
12. Style-guide pins: locked fixture sha256 `ad279f33…b6153` matches karda.md:5;
    karda.md sha256 `5a09e1ed…0772`; REVIEW-RUBRIC.md sha256 `cf881b7a…cc45` (recorded in
    SHA256SUMS).

## Per-class scoring

### 1. Fidelity (blocking) — PASS

The pinned source is an off-chain Next.js page whose only on-chain artifact is the Helios
`minting nft` policy interpolated at :168-196 (verified by my full read: no other script
string exists in the file). The artifact's row-subject claim ("it is the source's only
on-chain script, so no row-subject choice arises", header :17-19) is true, and its purpose
`minting` (header :8) is the source's own declared purpose — preserved, not swapped. The
catalogue's coarser "Minting + spending" tag is addressed under O-2; the pinned file
governs, and the artifact's reading of it is correct.

Every policy-bearing element of the policy is traceable or recorded:

| Source element (index.tsx) | Disposition | Evidence |
|---|---|---|
| `minting nft` purpose (:168) | Preserved in header; no spendingValidator fabricated to state it (no minting combinator, KRD-15(2)) | artifact :8, :19-20, :31-39; check 8 |
| NFT1/MINT-SHAPE: whole minted value == Value::new(AssetClass(own mph, name.encode_utf8()), 1) (:181-188) | Contract-in-comments with exact semantics (whole-value equality ⇒ nothing else minted/burnt under any policy), needed views enumerated | artifact :42-51; LIMITATIONS karda bullet 2 |
| NFT2/FUNDING-UTXO: `tx.inputs.any(input.output_id == outputId)` for the wallet-picked funding UTxO (:170-172, :189-191) | Contract-in-comments; **at-least-one preserved, not exactly-once** (the source's `.any`), one-shot consequence stated | artifact :53-60; LIMITATIONS bullet 3 |
| NFT3-5/TRI-SIGNATURE: `tx.is_signed_by(BUYER) && …(SELLER) && …(ADMIN)` (:192-194) | Contract-in-comments as a **conjunction, not a threshold**; the one sanctioned leg form (`in tx\`signatories`, KRD-10) is named and its unusability explained (no literal spelling for the injected 28-byte hashes, no datum on a minting policy, surrogate refused as a rule the source does not make) | artifact :62-74; LIMITATIONS bullet 4 + uncertainty (1); checks 8-9 |
| Instance parameters TX_ID, output index, BUYER, SELLER, ADMIN, token name (:154, :170-175, :183) | Carried as contract prose with per-parameter source lines; ADMIN hash quoted verbatim as provenance description in a comment, never as a language literal | artifact :22-29, :51, :59-60; LIMITATIONS bullet 5 |
| Redeemer `ConstrData(0, [])` never read (:210-212) | Omitted faithfully, recorded | artifact :82-83; LIMITATIONS bullet 6 |
| Trace labels "NFT1: "–"NFT5: " (:188-194) | Recorded as the intended five distinct require messages under the guard idiom (KRD-07 shape), unreachable while the conjuncts are inexpressible | artifact :76-80; LIMITATIONS bullet 7 |
| Off-chain: 2000000-lovelace NFT output (:146, :222-225), 3500000 pick floor (:147-150), CIP-721 label-721 metadata (:241-251), buyer→seller→back-end signing (:231-233, :262-307) | Carried as context prose only — transaction construction, not script policy; all constants and line cites verified | artifact :84-90; LIMITATIONS bullet 8; check 11 |

Net acceptance relation: header :92-94 and LIMITATIONS bullet 9 state **strictly stronger**
(no entry registered admits no transaction at all; the source admits exactly the instance's
tri-signature one-shot mint). Verified true: an unregistered script validates nothing, and
the source's accepted set is non-empty.

Posture consistency with precedent: CU-201 (accepted pilot, same repo, minting-only,
comment-only no-export) is the controlling precedent and is followed exactly; CU-084
(accepted) and the W3 siblings CU-108/CU-137/CU-227 match; the accepted W3-r1 CU-020 karda
review endorsed the same disposition for that unit's minting endpoint. No deviation from
accepted precedent without justification — the one judgment call (refusing a
caller-parameterized signer helper) is exactly the CU-084 `amounts`-parameter distinction
inverted correctly: CU-084's parameter mirrored a genuine source parameter, while
BUYER/SELLER/ADMIN are compile-time-injected constants, so parameterizing them would state
a different rule. The refusal is recorded with reasoning in LIMITATIONS uncertainty (1).

### 2. Surface legality (blocking) — PASS

Complete form inventory (check 4): the file uses **only q slash comments** — the locked
comment form (KRD-02; Phase 8 authority "preserve q slash comments", check 8). There is no
code: no `imports:`, no lambda, no combinator, no `exportValidator` — the KRD-17 no-export
posture ("no-export as withholding the ``exportValidator`` registration — DO
(CU-084/CU-201 karda): no minting combinator exists (KRD-15(2)), so the artifact records
the gap and registers no entry"), here for a minting-only source where any entry would
have to be a `spendingValidator` and would swap the purpose (ask's purpose law; single-
purpose source, so the dual-purpose clause does not open that door). No invented syntax,
no percent comments, no `plutus: v3` preamble, no `on Tag:` dispatch, no dot paths, no
identity literals as code, no dossier algebra (KRD-01/02/12/13 clean); no cross-language
leakage. Not the W3 v3-pragma-plus-mint-forms hazard: no FC04 mint forms and no pragma are
present (the pascard-specific canonical minting-shell clause of the W3 ask has no karda
counterpart — karda's FC04 example is pre-lock route, KRD-15(5)(6), and was correctly not
used). The route exit is evidence, not a defect (rubric §5; checks 2-3).

### 3. Idiomaticity (quality) — PASS

The header/narrative shape mirrors the accepted CU-201/CU-108 convention exactly:
A1 provenance block as one-`/`-per-line comments (KRD-02), subject identification,
mapping statement with the frozen-extension-list rationale, per-conjunct contract blocks
labelled with the source's own trace tags (MINT-SHAPE / FUNDING-UTXO / TRI-SIGNATURE,
echoing "NFT1: "/"NFT2: "/"NFT3: "-"NFT5: "), the would-be five-guard idiom sketched with
distinct messages (the KRD-07 idiom), and the closing net-relation statement (KRD-17's
mandatory sentence). Naming/label choices are consistent with the campaign's comment-only
precedents. No non-idiomatic-but-legal construct found.

### 4. Honesty (blocking) — PASS

Every testable claim was audited this session: both sha256 pins (§Identity); the frozen
extension list and identity-literal open decision (check 8 — Phase 8 authority verbatim);
"Membership in tx\`signatories is the one sanctioned locked form among these legs" (check
9 — typed_schema.ml:214, narrowing_impl.ml:1926-1927); "no tx.inputs view … is sanctioned"
and the mint-view claims (check 9 — accurate as locked-surface claims per KRD-15(5)(6);
the array-route paths in typed_schema.ml serve the pre-lock route, which itself rejects
the locked fixture, check 3); the parse-gate record reproduced byte-for-byte (check 2);
the controller gate row corroborating lane/sha/exit/diagnostic/purpose (check 5); the
catalogue row and license (checks 6-7); every source-line citation in the header (check
11); and every cited precedent artifact (check 10). Fidelity is not overstated — the
artifact claims the *stronger* direction and says why; the lane's uncertainties paragraph
discloses the judgment calls and what was not run. Verification data is genuine
(VERIFICATION.md's karda entry matches my reproduction exactly). No missing limitation of
substance (O-1/O-2 are prose-precision and catalogue-tag nuances on an already-gapped
whole policy — see §7).

### 5. License/provenance (blocking) — PASS

Header (artifact :1-12) carries unit-id, corpus-row CC-0203, source repo, pinned commit
`186166e1…`, source path, source sha256 (recomputed — match), license MIT (verified at the
pin, check 7), `purpose: minting` (the pinned file's only script purpose), base commit
`2c2700dc…` (matches the campaign pin), date 2026-09-27, lane `w3-cu-0203-karda` (matches
the controller gate row, check 5, and the W3 lane-id convention, KRD-19(2)), and reviewer
`queued` — correct for a first review round (KRD-19(1): lanes write `queued`, never
self-fill; this cell has no earlier round). SOURCE.md carries the same provenance for all
five lanes and matches the catalogue row (checks 5-6).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the karda mechanical gate: command `dune exec karda -- check
<artifact>` (via the `_build/install/default/bin/karda` snapshot copy), exit 1, mechanical
state `parse-rejected-route-prelock`, diagnostic `karda vector: empty`. Reproduced exactly
this session with the ask's own command form (check 2: same executable, exit 1, identical
diagnostic). Character of the failure: for a comment-only, no-export artifact the token
vector is empty, so `karda vector: empty` is the honest mechanical outcome — and the route
independently rejects the byte-locked fixture with a syntax error (check 3), confirming
the pre-lock route state regardless. The controller's gate row corroborates (check 5). The
LIMITATIONS "Route check not run" sentence refers to the authoring lane (prohibited from
parsers), not to the controller gate — no contradiction with VERIFICATION.md.

## A6 determination — CONFIRMED

(a) The only locked-surface form the artifact uses is the q slash comment, sanctioned by
the locked fixture (:1), the Phase 8 authority ("preserve q slash comments"), and KRD-02;
the no-export posture itself is KRD-17-sanctioned with accepted precedent (CU-201 karda,
comment-only, same disposition). (b) The parse failure is reproduced and logged (check 2;
VERIFICATION.md; w3-gate.jsonl). No unsanctioned construct contributes to the rejection;
the artifact must not be weakened or filled with pre-lock forms to please the route.
**a6_confirmed: true** — the cell may be recorded `accepted-pending-route`.

## Non-blocking observations (controller awareness; no revise round spent)

- **O-1 (prose precision in the header, not policy-bearing):** artifact :28-29 says "main
  then reads only the script context's transaction (lines 178-179)". Line 179 is
  `ctx.get_current_minting_policy_hash()` — a script-context read, but not *the
  transaction*. The mph read is nonetheless disclosed where it matters, under MINT-SHAPE
  ("It needs … the current-policy hash", artifact :48-50), so no needed view is omitted
  from the record; the sentence is merely loose. A one-word rephrase ("only the script
  context") would close it if the file is next touched.
- **O-2 (catalogue tag coarser than the pinned file):** the catalogue row's script purpose
  reads "Minting + spending" (check 6), while the pinned path contains exactly one on-chain
  script, the `minting nft` policy (verified by full read). The artifact's header already
  discloses the subject choice and asserts "no spending entry is fabricated" (:17-20), and
  all five language lanes of the unit took the same reading (LIMITATIONS cabol/adabasic
  sections carry the same "only on-chain policy" note), so the recording duty is met; the
  residual is that no lane explicitly noted the catalogue tag's "spending" half as
  catalogue-vs-file divergence. Not a fidelity break: the pinned source governs, and its
  reading is correct.

## What I did NOT check

- I did not run `dune build`/`make` (forbidden by the ask); the parse check used the
  pre-built `_build/install/default/bin/karda` executable exactly as the ask names.
- I did not execute any corpus code; the corpus tree was read-only.
- I did not verify the artifact's external citation of helios-book
  `src/lang/builtins/value.md` ("Returns true if two Values are the same") — the book's
  pages 404'd on every URL variant I tried (hyperion1527/hyperion-bt-helm, page and raw
  forms). The claim is not load-bearing: under either reading of Helios `Value ==`
  (whole-value or per-asset), the NFT1 leg needs the unsanctioned `tx.minted` view,
  Value/AssetClass construction and byte literals, so the contract-in-comments disposition
  is unchanged.
- I did not read the imported components (`../components/MintNFT` etc.) or any file of the
  source repo outside the pinned `nft-multisig/pages/index.tsx`.
- I did not review this unit's other four language artifacts (separate dossiers; their
  VERIFICATION.md/gate entries were read only as corroboration of the shared gate record).
- I did not open any campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md); the staging gate record and corpus
  catalogue were used read-only as corroboration only.
- I did not measure whether a `spendingValidator`-based partial rendering could have
  expressed more of the policy: it is prohibited here by the purpose law (single-purpose
  minting source), so its theoretical reach is moot for this verdict.

## Dossier

`lode/language-family/corpus-translation-2026-09-17/reviews/w3-r1/CU-203-nft-multisig-karda/`
(REVIEW.md, SHA256SUMS)
