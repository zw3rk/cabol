# REVIEW (W3 round 1) — CU-035-cardano-foundation-template-token-transf x pascard

**VERDICT: ACCEPT** (coverage: **accepted**; **a6_confirmed: true**) — zero findings in
all six rubric classes. The artifact is a route-register translation of the spend
validator of the Cardano Foundation token-transfer Aiken template: PAS-17 shell-2
clause order (`program` / `params Context` / `purpose spending` / typed `const` /
`begin … end.`, no era clause — the CU-019 shape verbatim) carrying exactly the one
expressible source conjunct — `require Context.Tx.SignedBy(receiver);` for the source's
`key_signed(extra_signatories, receiver)` (token-transfer.ak:67) — with the receiver
validator parameter rendered as the PAS-21(3) disclosed 56-zero typed placeholder
(datum relocation rejected on record as a trust-model change), the `policy` and
`assetName` parameters dropped for want of any carrier form, and every other
policy-bearing element of the source (asset-presence conditionality, anti-batching
scan, asset-name membership, dust escape hatch, tautological conjunct, unused
datum/redeemer, purpose pinning, test scaffolding) recorded in the artifact header and
LIMITATIONS.md with source-line citations and PAS rule ids. The net acceptance relation
(neither weaker nor stronger; weaker on the asset-present leg, stronger on the dust
escape hatch) is stated per PAS-19 in both places and re-derived independently below as
correct. The mechanical gate reproduces byte-exactly: exit 0, first diagnostic line
`name: CardanoFoundationTemplateTokenTransfer`. The artifact parses clean because it is
a pure route-register shell; A3 sanction was judged by the evidence registers, not by
route acceptance, and every form used is sanctioned.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.pascard` (60 lines, read in full)
- Artifact sha256: `cf1b65b9eca6c18e4b56626f02034a538d4326e9d4d1678d375c151600b53aa2` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0035 ("Cardano Foundation template — Token transfer (Aiken)", category "Token / payment", "Script purpose": "Spending + minting") — re-verified this session against `catalogue/tables/contract_catalogue.jsonl` of the corpus checkout
- Corpus source of record: `…/cardano-templates/cbc86fc5d5a2/token-transfer/onchain/aiken/validators/token-transfer.ak`, sha256 `b71a7fc67abecf28fdde76e3bb016303797cadb8e51f5cd771a76be5d2683f02` — re-verified this session with `shasum -a 256`, matches the ask pin and the header/SOURCE.md pin; read in full (218 lines)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git merge-base --is-ancestor 2c2700dcc HEAD` true and `git log --oneline 2c2700dcc..HEAD -- src/pascard` empty (both ran this session) — the working-tree pascard parser is the baseline parser
- License: MIT — verified against `…/cbc86fc5d5a2/LICENSE` ("MIT License", "Copyright (c) 2025 Cardano Foundation")

## Reviewer identity

Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md); date 2026-09-27;
W3 review round 1 (campaign plan T-21). Reviewer is not the author lane; the translator's
self-report was never seen or requested (bias control, plan §9). SOURCE.md / LIMITATIONS.md /
VERIFICATION.md were assembled by the controller from that self-report; every testable claim
in them was audited against reality below and none was credited as proof.

## Class 1 — Fidelity (blocking): PASS

The source (read in full) is `validator token_transfer(receiver, policy, assetName)`
(token-transfer.ak:20-24) with a single live purpose `spend(_datum_opt, _redeemer, utxo, tx)`
(:25-30) and `else(_) { fail }` (:77-79) failing every other purpose. Its spend policy:
resolve the spent input (:31-32), scan the spent value's policies for `policy` (:33-35),
then branch (:36): if present, demand (a) no output departing the script address carries a
foreign policy or an unexpected asset name under the expected policy (:40-62, consumed at
:64), (b) `expected_policy == policy` (:65), (c) the spent value carries `assetName` under
`policy` (:41, :66), (d) the receiver signed (:67); if absent, accept unconditionally
(:70-73). Four Aiken `test` blocks follow (:85-218).

Every policy-bearing element was traced to the artifact or to a recorded limitation:

| Source element | Source lines | Disposition |
|---|---|---|
| Validator parameters `(receiver, policy, assetName)` | :15-24 | receiver → typed 56-zero placeholder `const receiver: PaymentKeyHash` (.pascard:56) per PAS-21(3), datum relocation rejected on record as a trust-model change (header :21-27; LIMITATIONS pascard :22); policy/assetName dropped — no PolicyId/ByteArray const forms on this surface (header :25-27; LIMITATIONS :22) |
| `find_input` + `expect Some(spent_input)` | :32 | Structural plumbing, not policy: the spend validator runs only for the input being spent, so this cannot fail in practice; not translated, and (unlike the karda/cardalog sections) not separately itemized for pascard — acceptable, it is non-policy-bearing |
| `list.find(policies, …)` Some/None conditionality | :34-36, :73 | Recorded dropped — no Option matching (PAS-15(8)), no if/else (PAS-15(5)); signature demanded unconditionally instead (header :31-34; LIMITATIONS :23) |
| Anti-batching scan `unexpected_assets_sent` | :42-62, :64 | Recorded dropped — no value inspection (PAS-15(12)), no output iteration (PAS-15(6)), no value/address comparison forms (header :35-39; LIMITATIONS :25) |
| `expected_policy == policy` | :65 | Recorded omitted — tautological given the `list.find` equality predicate (header implicitly, LIMITATIONS :27 explicitly) |
| `dict.has_key(expected_tokens, assetName)` | :66 | Recorded dropped — no value inspection (PAS-15(12)) (header :34-36; LIMITATIONS :24) |
| `key_signed(extra_signatories, receiver)` | :67 | **Translated**: `require Context.Tx.SignedBy(receiver);` (.pascard:58) — the FC02/PAS-08 idiom verbatim |
| `None -> True` dust escape hatch | :70-73 | Recorded fail-closed: artifact keeps every spend receiver-gated where the source opens asset-absent UTxOs to anyone (header :42-45; LIMITATIONS :26) — disclosed, not silent |
| `else(_) { fail }` | :77-79 | Purpose pinning: single-purpose `purpose spending` artifact (header :48-49; LIMITATIONS :30) |
| `_datum_opt`, `_redeemer` unused | :26-27 | Verified unused (grep: both identifiers occur only at their declarations); no datum record declared, no redeemer arm dispatched — faithful, no ABI to preserve (header :46-48; LIMITATIONS :28) |
| Four Aiken test blocks | :85, :115, :153, :184 | Test scaffolding, not on-chain policy — not translated (header :49-50; LIMITATIONS :29) |

No silent simplification found, and nothing was added the source lacks: the single guard is
a strict conjunct-subset of the source's Some-branch `and { … }` (:63-68). The net
acceptance relation was re-derived independently: a source-valid asset-present spend passes
here (all source-valid txs are receiver-signed); an asset-present spend routing foreign
tokens, or missing the target name, is accepted here and rejected by the source (weaker
corner ✓); an asset-absent spend by a non-receiver is accepted by the source (:73) and
rejected here (stronger corner ✓). "Neither weaker nor stronger" (header :40-45;
LIMITATIONS :26) is the correct net characterization, and matches the sibling languages'
independent analyses (karda LIMITATIONS :54, adabasic :40, cardalog :68 — read for unit
context only).

On purpose (A9): the catalogue row reads "Spending + minting", but the pinned source file
defines exactly one live purpose (`spend`); every other purpose fails by `else(_) { fail }`.
`purpose spending` with purpose pinning is the faithful reading — the same treatment the
accepted pilot CU-019 gave the identically-shaped factory.ak (`else` branch = "the purpose
pinning of this artifact", CU-019 .pascard:21-22). No dual-purpose gap recording is owed
for a source whose second purpose is reject-only.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact (.pascard:53-60) is sanctioned:

- `(** … *)` provenance header — PAS-02 (FC05/FC06 header convention; A1 fields inside).
- `program CardanoFoundationTemplateTokenTransfer;` / `params Context` / `purpose spending`
  / `const receiver: PaymentKeyHash = "…";` / `begin … accept end.` with **no era clause** —
  PAS-17 shell 2 exactly (params-before-purpose, no era clause), the DO-cited CU-019 shape:
  CU-019 .pascard:37-45 is identical modulo its extra `MintsExactlyOne` guard (verified by
  reading CU-019 this session).
- `const receiver: PaymentKeyHash = "000…00";` — PAS-08 route-register const form
  (FC02 port.pascard:3 `const owner: PaymentKeyHash = "0ee8…";` verified this session) and
  the PAS-21(3) DO placeholder spelling (56 zeros — counted exactly 56 hex digits this
  session via `grep -o` + `awk length`; bare lowercase hex, no `0x`, per PAS-14).
- `require Context.Tx.SignedBy(receiver);` — PAS-07/PAS-08 route-register idiom
  (FC02 port.pascard:6 `require Context.Tx.SignedBy(owner);` verbatim-analogous, verified
  this session; FC01 claim.pascard:8 for the datum-field variant).
- Bare final `accept` with no semicolon — PAS-07; no `reject` anywhere (none exists,
  PAS-15(4)).
- No invented syntax, no locked-register forms (no `uses` / `plutus v3` / typed `params` /
  `var` / `as` casts — the locked fixture's register is not engaged), no cross-language
  leakage, no pseudo-imports, no embedded UPLC (A7). No `case`/`if`/loops/compound
  conditions (PAS-06/PAS-15(5)(6)); no mint forms, so the W3-specific
  v3-pragma-plus-mint-forms grammar failure is not engaged (no era clause at all).

Sanction judged by authority (locked fixture + Phase 8 + style guide + FC00–FC07
registers), not by route acceptance; the route also happens to parse it clean (class 6),
as PAS-17's note on `has_plutus` routing (`src/pascard/product_compile.ml:503,542`, cited
by the style guide) predicts for a no-era-clause shell.

## Class 3 — Idiomaticity (quality): PASS — no findings

- Naming per PAS-14: PascalCase program name derived from the unit slug with the truncated
  slug word `transf` expanded to `TokenTransfer` — the exact CU-025 precedent
  (`payment-spli` → `program CardanoFoundationTemplatePaymentSplitter;`, CU-025
  .pascard:61, verified this session); the lane disclosed the expansion in LIMITATIONS :32.
- `receiver` is a lowercase typed scalar const per PAS-14 (`owner`, `cust` precedent;
  FC02:3 verified). Header comment form and prose density match the accepted register
  (CU-019/CU-020 headers carry the same strategy-and-ABI narrative).
- Shell choice is the campaign's canonical shape for a parameterised spending source with
  one expressible signature leg: identical to accepted pilot CU-019 (shell 2, placeholder
  const, `SignedBy`, bare `accept`). No deviation from precedent requiring justification.
- Redeemer-independent posture (no enum, no dispatch) matches the source (redeemer unused)
  and the accepted CU-019/CU-201 posture for redeemer-less sources.
- Body minimalism: exactly the source-supported guard is emitted; the four dropped conjuncts
  are recorded, not silently swallowed. Header field order (A1 block first, narrative after)
  differs from CU-019's narrative-first order, but PAS-02 pins only the `(** … *)` form and
  the A1 field set, not their order; both orders exist among accepted artifacts. Not a
  finding.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md; none credited
as proof, all held up:

- VERIFICATION.md pascard section claims exit 0 / parsed-clean / diagnostic
  `name: CardanoFoundationTemplateTokenTransfer` — reproduced byte-identical this session
  (class 6).
- Every source-line citation in the artifact header and LIMITATIONS checked against the
  Aiken source: :15-24 (parameterisation — comment :15-19 + signature :20-24 ✓), :67
  (`key_signed(extra_signatories, receiver)` ✓), :34-36 + :73 (found_policy binding,
  `when … is {`, `None -> True` ✓), :66 (`dict.has_key(expected_tokens, assetName)` ✓),
  :42-62 (the `unexpected_assets_sent` scan ✓), :65 (tautology ✓), :77-79
  (`else(_) { fail }` ✓), "four Aiken test blocks" (:85/:115/:153/:184 ✓ — exactly four).
- "The source datum (_datum_opt) and redeemer (_redeemer) are both unused in the source"
  (header :46-47) — verified by grep: both occur only at their declarations (:26-27).
- "no PolicyId or ByteArray const forms" on this surface (header :25-26) — consistent with
  PAS-04/PAS-15(10) (evidenced field/const scalar types are `PaymentKeyHash` and `Integer`
  only; FC02/FC01-refund/FC03 consts verified).
- SOURCE.md provenance block (:3-12): row id, repo, pinned commit, source path, source
  sha256, license, base commit, date — all re-verified this session (catalogue row CC-0035;
  `.corpus-provenance.json` commit_sha matches; LICENSE MIT; sha256 matches; the base
  commit exists and is an ancestor of HEAD).
- SOURCE.md's "120/120 provenance_ok" aggregate and the controller gate row: the staging
  gate file the CU-020 W3-r1 dossier cited
  (`corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl`) is **not present** in the
  tree this session (find returned nothing) — this aggregate claim could not be
  re-verified and is not credited; the unit-level provenance it summarises was verified
  independently and directly (above), so nothing load-bearing rests on it.
- Lane uncertainties (LIMITATIONS :32) are disclosed honestly, including the judgment call
  a reviewer could reverse (datum relocation vs placeholder) and the `reviewer: queued`
  bare-token choice. The uncertainty note says the lane did not run parse; VERIFICATION.md
  presents the gate data as the mechanical record — which I reproduced exactly, so the
  record is accurate whoever produced it.
- No overstated fidelity anywhere: the artifact claims exactly one translated conjunct and
  exhaustively enumerates what it does not enforce, including the direction of each
  acceptance-relation corner. Maximal candor.

## Class 5 — License/provenance (blocking): PASS

Artifact header (.pascard:2-13) carries every A1 field: unit-id
`CU-035-cardano-foundation-template-token-transf`, corpus-row CC-0035, source-repo
`cardano-foundation/cardano-templates`, pinned commit
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, source-path
`token-transfer/onchain/aiken/validators/token-transfer.ak`, source-sha256 `b71a7fc6…`
(verified this session), license MIT (verified against the pinned checkout's LICENSE),
purpose `spending` (stated in the header per PAS-03/A9), base-commit `2c2700dcc…`
(verified present in git), date 2026-09-27, lane `w3-cu-0035-pascard`, reviewer `queued`.
`queued` is correct per PAS-21(1) — this is the artifact's first review round; lanes write
`queued`, never self-fill. The bare `queued` token matches accepted W3 siblings CU-014,
CU-016, CU-053, CU-137, CU-147, CU-203 (surveyed this session); the parenthesised variant
used by CU-013/CU-020 and others is equally attested — both are within convention. Lane id
matches the W3 unit-based zero-padded sibling convention (`w3-cu-0013-pascard`,
`w3-cu-0020-pascard`, … — full survey this session). SOURCE.md carries the same provenance
block (:3-12) and its pascard entry matches the artifact's header purpose ("spending" ✓)
and path. License hygiene: MIT, no GPL/AGPL decision needed (A8).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard §) records: command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`, snapshot copy), exit 0, mechanical
state parsed-clean, diagnostic `name: CardanoFoundationTemplateTokenTransfer`.

Reproduced this session with the named binary from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.pascard
name: CardanoFoundationTemplateTokenTransfer
params: [Context]
body: [require; accept]
EXIT=0
```

Exit 0 and the first diagnostic line match VERIFICATION.md exactly (the trailing
`params:`/`body:` lines are the route's normal success echo, matching the CU-020
reproduction). Route-at-baseline checked: `git log --oneline 2c2700dcc..HEAD -- src/pascard`
is empty (the parser is the baseline parser) and the base commit is an ancestor of HEAD;
`dune build`/`make` forbidden by the ask and not run; the prebuilt binary (symlink to
`../../../default/src/pascard/pascard_main.exe`) was present and current for the baseline
surface.

**A6 determination: a6_confirmed = true.** The artifact uses zero locked-surface forms
(every form is route-register shell 2 / FC02-idiom — class 2), so "every locked-surface
form is authority-sanctioned" holds vacuously and, substantively, A3 sanction was
confirmed by the authority registers rather than by route acceptance. There is no parse
failure to reproduce; the successful gate is reproduced and logged. Coverage is plain
**accepted** (not accepted-pending-route), matching the a6-flag usage in the accepted
CU-020 and CU-016 W3-r1 pascard dossiers (read this session for format/flag precedent).

## Checks run (this session)

1. `shasum -a 256` on the artifact → `cf1b65b9…b53aa2` (matches the ask pin).
2. `shasum -a 256` on the corpus source `token-transfer.ak` → `b71a7fc6…683f02` (matches
   the ask pin, header :7, SOURCE.md:9); read in full (218 lines).
3. `_build/install/default/bin/pascard parse <artifact>` → exit 0, output above
   (reproduces VERIFICATION.md byte-exactly). Exact command run from
   `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.pascard`.
4. `git log --oneline 2c2700dcc..HEAD -- src/pascard` → empty (parser is baseline);
   `git merge-base --is-ancestor 2c2700dcc HEAD` → true. Read-only git only; no
   add/commit; no builds.
5. Read in full: the artifact (60 lines), REVIEW-RUBRIC.md, sections/pascard.md
   (PAS-01..PAS-21), the locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard` (sha256 `3a8ae2ce…` matches the
   style guide's pin), FC02 `port.pascard` (the const + SignedBy authority), the precedent
   artifacts CU-019 (shell-2 shape, placeholder const, purpose-pinning note) and CU-025
   (`program` line, slug-expansion precedent), and SOURCE.md / LIMITATIONS.md /
   VERIFICATION.md of this unit.
6. Receiver placeholder width: `grep -o '"[0-9a-f]*"'` on the artifact + `awk length` →
   56 (matches PAS-21(3)'s 56-zero form and the CU-019 .pascard:40 literal).
7. Source datum/redeemer use: `grep -n "_datum_opt\|_redeemer\|datum_opt\|redeemer"` on
   token-transfer.ak → only :26-27 (declarations); both unused in the body ✓.
8. Corpus catalogue row CC-0035 re-read (`contract_catalogue.jsonl`): name, category
   "Token / payment", "Script purpose": "Spending + minting" confirmed; repo provenance
   `.corpus-provenance.json` commit_sha matches the pin.
9. License verified: pinned checkout `LICENSE` = MIT, Cardano Foundation.
10. W3 sibling convention survey: `lane:` and `reviewer:` header fields across all
    pascard artifacts under `examples/corpus-idiomatic/cardano-2026-08-29/` (grep) —
    `w3-cu-0035-pascard` and bare `queued` both within the accepted convention set.
11. `waves/W3-selection.md` read — CU-035 is in the W3 selection (row 35).
12. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`) consulted for the PasCard design
    actions; not engaged by this route-register artifact (no `uses`/typed params/`as`
    casts — the locked-register actions it defines do not apply to shell 2).
13. Read the accepted CU-020 W3-r1 pascard dossier (format, a6-flag usage, and gate
    reproduction style precedent) and the pilot-t17 REVIEW.md's CU-019/placeholder-owner
    discussion (S-7, shell census) — precedent context only; this verdict was formed
    independently from the CU-035 evidence.

## Not checked

- The other four languages' artifacts in this unit directory (out of scope: one artifact
  under review). Their LIMITATIONS sections were read for unit-context consistency of the
  net-relation analysis only; cross-language reconciliation is the controller's task, not
  this review's gate.
- The translator's self-report and any staging self-reports file — deliberately NOT read
  (bias control, plan §9; must not be seen or reconstructed). The controller gate file
  `staging/w3-gate.jsonl` cited by the CU-020 dossier is absent from the tree this
  session, so the SOURCE.md "120/120 provenance_ok" aggregate and this unit's gate row
  could not be re-verified — reported as not run, not credited; the underlying provenance
  facts were verified directly.
- The full Phase 8 HTML was surveyed for pascard-relevant actions, not read end to end;
  the style guide's grep-verified register summary (PAS-01..PAS-15) plus the locked
  fixture and FC00–FC07 examples carried the sanction load, and no locked-register form
  is used by this artifact.
- Compiler internals (e.g. `src/pascard/product_compile.ml:503,542` `has_plutus` routing)
  were not re-read this session; they are cited from the style guide, and nothing in the
  verdict rests on them beyond the guide's own parse-gate note.
- Off-chain components of the token-transfer template (if any exist outside the pinned
  validator file) were not reviewed; the unit's source of record is the pinned
  token-transfer.ak alone.
