# Senior review — W4 r1 — CU-055-cardano-options × cardalog

**Verdict: ACCEPT** — accepted-pending-route per A6 (a6_confirmed = true: every
locked-surface form used is authority-sanctioned, and the parse failure is
reproduced by this reviewer and logged in the unit's VERIFICATION.md).

- **Unit:** CU-055-cardano-options (corpus row CC-0055, DeFi / derivatives)
- **Language / lane:** cardalog / `w4-cu-0055-cardalog`
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Review date:** 2026-09-28 (W4 review round 1, campaign plan T-21)
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.clog`
  — sha256 `a015b61e2d308e409f8a7c5ab77795b08ba64bb95dfc08ed8421cb61f56862f4` (recomputed, matches the ask)
- **Corpus source:** `repositories/fallen-icarus/cardano-options/b69127fd6db0/aiken/validators/cardano-options.ak`
  — sha256 `0b8be87670b2eb40b15b2ab7f2fae7c809502e82a193c4443239598e906867ab` (recomputed, matches expected; read in full, 656 lines)

## Checks run (all executed this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on artifact + pinned source → both match the ask's expected
   hashes (values above).
2. Read the pinned source IN FULL (656 lines) plus sibling lib files at the same
   commit: `data/redeemers.ak` (full), `utils.ak` (lines 55–80, 120–155),
   `data/datums.ak` (lines 1–80). Corpus tree read-only; never executed.
3. Mechanical parse gate reproduced:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.clog`
   → **exit 1**, diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.clog:152:34-152:34: invalid character '['`
   — byte-identical to the VERIFICATION.md cardalog entry and to the ask's
   expected first diagnostic. Line 152 col 34 is the `[` of the `module/2`
   export list — the same locked form whose rejection is the recorded baseline
   for the locked fixture itself (HARNESS.md:74, `1:33 invalid character '['`).
4. Syntax scans on the artifact: no `;`, `->`, `!`, `/*…*/`, `#`, no Mercury
   `pred … is …` forms outside `%` comments; no non-ASCII bytes
   (`LC_ALL=C grep -n '[^ -~]'` → empty); exactly one `use_module`;
   `grep -c "^options_script"` → 0 (the entry truly has no clause).
5. Style authorities read: `sections/cardalog.md` (CLG-01..CLG-19), the locked
   fixture `test/family/locked_fc01/family_vesting_claim.clog` (20 lines, full),
   `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog`
   (full), FC00–FC07 directory listing.
6. Precedent verification (read, not assumed): CU-052 cardalog artifact (W3,
   full read — identical reject-all skeleton) and its W3-r1 review verdict
   (**ACCEPT**, accepted-pending-route, a6_confirmed=true); CU-017 cardalog
   artifact (pilot, full read — LD-D3 directives with `integer` type + tag
   facts); CU-047 `.clog:40-41` ("redeemer-pattern heads unattested,
   CLG-09/CLG-15" — the cited wording exists); CU-104 `.clog:69-70` (datum
   import omitted as dead — the cited skeleton note exists); CU-084 pilot
   review `REVIEW.md:145` (`tx_redeemer_constr/1` yields the own tag — the
   cited record exists); CU-010 `.clog` items 4 and 6 of its numbered
   expressibility census (inputs walk / value algebra — both exist, at the
   cited content) and its shell-refusal note (`:99-101`).
7. Lane-id convention survey: `grep -h "^% lane:" …/*/*.clog` → W1/W2/W3 use
   `w{1,2,3}-cu-NNNN-cardalog`; `w4-cu-0055-cardalog` is the consistent W4 form.
8. Companions audited: SOURCE.md, LIMITATIONS.md, VERIFICATION.md (full reads).

## Six rubric classes

### 1. Fidelity (blocking) — pass

- **Subject selection, disclosed:** the pinned file defines four validators;
  the artifact renders `options_script` (spending — `tx.Spend(out_ref)` at
  source :48/:90/:126/:154/:194) and discloses the other three as dropped
  subjects in both the header (`.clog:15-37`) and LIMITATIONS (cardalog
  section). All five lanes of the unit rendered the same subject (SOURCE.md +
  per-language LIMITATIONS sections) — CLG-18 consistency holds. The
  four-validator source is the multi-purpose case; the recording is thorough
  (validator spans :33-226/:238-293/:316-521/:541-654 all verified accurate,
  including why the dropped bodies delegate off-file).
- **Every policy leg of the rendered subject traced:** CloseOrUpdateProposal
  (writer approval + beacon-guarded `CreateCloseOrUpdateProposals` execution,
  :36-81), PurchaseContract (:83-109) and ExecuteContract (:111-144) active-
  beacon `dict.get(redeemers, Mint(policy)) == Some(req_redeemer)` demands,
  CloseExpiredContract (:146-186, guarded repeat), UpdatePaymentAddress
  (:188-223, observer withdrawals probe) — each documented with line cites in
  the header (`.clog:39-65`) and each recorded inexpressible in LIMITATIONS.
  I verified every cited source span against the pinned file; all accurate.
- **Redeemer ABI verified independently:** `redeemers.ak:4-20` declares
  CloseOrUpdateProposal, PurchaseContract{desired_terms_index: Int},
  ExecuteContract, CloseExpiredContract,
  UpdatePaymentAddress{new_address: Address, deposit_increase: Int} — the
  artifact's tag facts 0–4 in declaration order and its payload description
  (`.clog:67-75`, `:158-163`) are exactly right.
- **No silent simplification:** I independently checked the "no expressible
  subset beyond the entry declaration and the tag ladder" claim against the
  style guide's attested relation set (CLG-04 head-patterns-only context
  access; CLG-06 `tx_signer/2`/`tx_validity_start/2`; pre-lock
  `tx_redeemer_constr/1` own-tag only). Concurrence: the writer-approval leg
  needs the spent input's staking credential (no input-reading relation
  exists; `tx_signer(TxInfo, _)` would be an invented any-signer
  strengthening), the beacon legs need the transaction redeemer map keyed by
  other scripts' Mint purposes, the guards need value introspection, the
  observer leg needs withdrawals — none has a locked spelling (CLG-15). A
  datum-shape-only clause would accept every spending context — fail-open on
  transition gates — and is correctly refused under CLG-17 rung (b), with the
  accepted CU-052 posture identical.
- **Posture + net relation:** reject-all stated with the CLG-17-required net
  acceptance sentence ("strictly stronger than the source… nothing is accepted
  where the source rejects", `.clog:115-120`; LIMITATIONS cardalog line 1).
  Trace/error strings recorded as dropped with no Horn spelling.

### 2. Surface legality (blocking) — pass

Forms used, each sanctioned: `module/2` with export list (fixture:1),
`use_module(cardano_plutus_v3)` (fixture:2), `plutus(v3)` (fixture:5),
`export_validator/1` (fixture:6), LD-D3 `predicate/argument/determinism`
directives with type `integer`, mode `in`, determinism `semidet` (authority
LD-D3 via CLG-12; accepted precedents CU-017 `.clog:36-44`, CU-052
`.clog:94-99`), bare integer tag facts (CLG-08; FC05 dispatch:17-18), percent
comments only (CLG-01). The clauseless exported entry is the CLG-17
reject-all posture explicitly permitted ("reject-all as the entry relation
with a tag-fact ladder and no satisfying clause") and identical in shape to
the ACCEPTED W3 CU-052 artifact. No datum-module import and no
`traversal_bound` are justified (nothing reads a datum; no enumeration —
unused bounds are located errors, LD-D2) and match CU-052 exactly. No FC04
minting forms, no v3-pragma composition issue (not a minting-shell artifact),
no foreign markers, no invented syntax (scans in check 4). Route behavior is
not the legality test per the ask; the reproduced nonzero exit is on a
locked form (module export list), which is evidence, not a defect.

### 3. Idiomaticity (quality) — pass

Skeleton order matches the locked fixture modulo the recorded, precedented
datum-import omission; module name `cu055_cardano_options` and predicate names
`<redeemer>_tag/1` are policy-descriptive snake_case per CLG-14 (CU-052's
`cu052_…`/`ref_input_tag` pattern); the tag-ladder-under-reject-all shape is
the campaign's established idiom (CU-017/CU-052), and the retained tag facts
keep the redeemer ABI auditable. The long `%` header (151 lines) is within
campaign convention (CU-052: 82; CU-010: ~130). No non-idiomatic-but-legal
construct rose to a REVISE-level finding.

### 4. Honesty (blocking) — pass

Every auditable claim tested held: hashes recomputed; purpose field matches
SOURCE.md and the artifact; all source/sibling line citations spot-checked
accurate (including utils.ak :60-77/:126-141/:145-150 — the None→True arm, the
pubkey/script disjunction, the withdrawals probe — and datums.ak:12-76's
two-variant OptionsDatum); every precedent citation resolves to a real record
(check 6); the parse evidence is genuine (reproduced byte-identically); the
tag numbers/payloads match the actual declaration order. No overstated
fidelity, no missing limitation, no fabricated verification data. Bias
control honored: SOURCE.md/LIMITATIONS.md claims were audited against
reality, none credited as proof.

### 5. License/provenance (blocking) — pass

Header block complete and correct: unit-id, corpus-row CC-0055, repo
fallen-icarus/cardano-options, pin b69127fd…, path, source sha256 (verified),
license Apache-2.0 (no GPL/AGPL hygiene issue), purpose, base commit
2c2700dc…, date 2026-09-28, lane `w4-cu-0055-cardalog` (matches the W1–W3
wave convention), reviewer `queued` — correct for a round-1 artifact that has
not been through an earlier review round; the field was not self-filled.

### 6. Parse evidence (blocking) — pass

VERIFICATION.md records the cardalog command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line — all four
match my independent reproduction exactly (check 3).

## Findings

None blocking; verdict is ACCEPT. Three non-blocking observations, recorded
for the controller (no artifact change requested):

1. **(cosmetic, class 5)** The reviewer field reads
   `queued (a senior review is pending; you never self-accept)` rather than
   the bare `queued` of accepted precedents (CU-017/CU-052). The field is not
   self-filled and states the truth; at most a one-token normalization when
   the controller fills the reviewer id per A11/A12.
2. **(precedent weight, class 1/4)** The header's "CU-010 item-4/item-6
   record" citation points at a same-wave (W4) sibling artifact, not a
   prior-wave accepted artifact. I verified the cited records exist
   (CU-010 `.clog` numbered census) AND that the substantive claims are
   independently true per the style guide (CLG-04/CLG-06/CLG-15), so no
   weight rests on the sibling. No action needed.
3. **(controller-assembled claim)** SOURCE.md's "90/90 provenance_ok" spans
   all lanes and is not verifiable from this cell; I re-verified this unit's
   own two hashes myself (both match). Credited only to that extent.

## What I did NOT check

- The locked checker itself does not exist at the base commit (the route is
  pre-lock — that is the A6 situation); no post-lock validation was possible
  or attempted.
- The other four lanes' VERIFICATION.md entries (cabol/pascard/adabasic/
  karda) — out of this cell's scope; only the cardalog entry was reproduced.
- The empty W4-r1 dossier directory for CU-010-cardalog was deliberately not
  read beyond confirming emptiness, to avoid same-wave review contamination;
  precedent weight rests on W3 CU-052 (ACCEPT, a6_confirmed=true) and pilot
  CU-017, both read in full.
- Aiken's declaration-order Constr numbering was not confirmed by running a
  compiler (corpus code must not be executed); it is the disclosed,
  unit-consistent campaign assumption (LIMITATIONS cardalog lane
  uncertainties) and the declaration order itself is verified against
  redeemers.ak.
- No campaign ledger, locked-surface dossier, or file outside this review
  dossier was written; no builds or makes were run.
