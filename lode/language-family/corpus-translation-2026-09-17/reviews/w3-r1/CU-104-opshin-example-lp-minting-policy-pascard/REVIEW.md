# REVIEW (W3 round 1) — CU-104-opshin-example-lp-minting-policy x pascard

**VERDICT: ACCEPT** (coverage: **accepted**; **a6_confirmed: true**) — zero blocking findings
across the six rubric classes and no idiomaticity finding requiring revision. The artifact is
the PAS-17 shell-4 minimal minting program (`program / plutus v3 / purpose minting /
params Context / begin / accept / end.`), byte-shape identical to the accepted CU-201
`.pascard:31-35` shell and to the accepted CU-084 shell modulo the purpose keyword — the
direct precedent for this posture (whole policy inexpressible → documented fail-open bare
accept, PAS-19, CU-084). Every source policy leg is recorded as a capability gap in
LIMITATIONS.md with correct rule ids; the net acceptance relation (weaker, fail-open) is
stated in both the artifact header and LIMITATIONS per PAS-19; the purpose is preserved
(minting stays minting); the mechanical gate reproduces byte-exactly (exit 0, first
diagnostic line `name: OpshinExampleLpMintingPolicy`), re-run this session on the
base-commit parser (`git log 2c2700dcc..HEAD -- src/pascard` is empty — verified). Because
the route accepts the artifact (exit 0, no rejection to excuse), this is a plain ACCEPT,
not merely accepted-pending-route.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.pascard`
- Artifact sha256: `a3ee0f1cec5eb6eeb18c80dd24148f18e84497b0f5fe1fe659ad08d6988c27cb` (matches the ask's pin, the header `source-sha256` chain is separate — this is the artifact hash; verified this session with `shasum -a 256`; also matches the controller gate row `corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl` → `"artifact_sha256": "a3ee0f1c…8c27cb"`)
- Corpus row: CC-0104 ("OpShin example — LP minting policy", "Liquidity token minting",
  "Script purpose": "Minting") — re-verified this session against
  `…/cardano-smart-contract-corpus-2026-08-29/catalogue/tables/contract_catalogue.jsonl:104`
  and against `waves/W3-selection.md:80` (row 5, MIT)
- Corpus source of record:
  `…/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/lp_minting_policy.py`,
  sha256 `5747b066be8cfa3b2fa7a42c8ec689a7da60a3130edfa48bf79c2d68559d972d` — re-verified
  this session with `shasum -a 256`, matches the ask pin, the artifact header (:49) and
  SOURCE.md (:9); read in full (32 lines)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  `git log --oneline 2c2700dcc..HEAD -- src/pascard` → empty (ran this session) — the
  working-tree pascard parser is the baseline parser
- License: MIT — verified against the pinned checkout's
  `repositories/OpShin/opshin/870817746fec/LICENSE.txt` (MIT grant, "Copyright (c) 2022
  Niels Mündler") and the corpus `licenses/OpShin/opshin/870817746fec/` record

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 direction after the Kimi allowance was
exhausted (fallback law: CLAUDE.md, DEFECT-REMEDIATION-PACKET-2026-09-27.md §2); date
2026-09-27; W3 review round 1 (campaign plan T-21). Reviewer is not the author lane;
the translator's self-report was never seen, requested, or reconstructed —
`corpus-idiomatic/cardano-2026-08-29/staging/w3-self-reports.jsonl` was deliberately not
read (bias control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were assembled
by the controller from that self-report; every claim in them that I could test was audited
against reality and none was credited as proof.

## Class 1 — Fidelity (blocking): PASS

Source (read in full, 32 lines): a parameterized LP minting policy. `validator(pool_nft_cs_raw:
Anything, context)` binds `pool_nft_cs: PolicyId` (:20-21); at the Minting purpose
`own_symbol = purpose.policy_id` (:24-25), any other purpose `assert False, "Invalid
purpose"` (:27); `minted_names = tx.mint[own_symbol].keys()` (:29); for each minted name,
`assert spends_pool_nft(tx.inputs, pool_nft_cs, minted_lp_name)` (:30-31), where
`has_nft` tests `tx_in_info.resolved.value[pool_nft_cs][pool_nft_tn] == 1` (:5-8) and
`spends_pool_nft` scans inputs with early return (:11-17).

Every policy-bearing element traced to the artifact or to a LIMITATIONS entry:

| Source element | Source lines | Disposition |
|---|---|---|
| Parameter `pool_nft_cs_raw: Anything` → `PolicyId` | :20-21 | Recorded: no datum exists on the minting endpoint for PAS-21(3) relocation and no PolicyId const/identity type is evidenced (PAS-15(10) — evidenced field types are `PaymentKeyHash`/`Integer` only); parameter unconsumed, nothing fabricated (header :27-31, LIMITATIONS pascard ¶5). Verified: the artifact spells no second param, and a `const _: PaymentKeyHash` for a PolicyId would be a type fabrication — unconsumed-and-disclosed is the correct minimal treatment |
| Purpose narrowing `isinstance(purpose, Minting)` / `assert False` | :24-27 | Held structurally by the declared `purpose minting` (a non-minting invocation never reaches a purpose-minting program); "Invalid purpose" message drop recorded (no reject channel, PAS-07 / PAS-15(4)) — header :11-14, :39-41, LIMITATIONS pascard ¶6. Purpose NOT swapped: catalogue row purpose "Minting" = header `purpose: minting` = artifact `purpose minting` |
| `own_symbol = purpose.policy_id` | :25 | Recorded inexpressible: `Context.OwnPolicyId` is PAS-11-forbidden invented surface; used only to index `tx.mint` (header :17-18, LIMITATIONS pascard ¶1) |
| `tx.mint[own_symbol]` lookup + `.keys()` | :29 | Recorded: PAS-15(12) Value operations; PAS-11 forbids invented mint accessors (LIMITATIONS pascard ¶1) |
| Iteration over minted names | :30 | Recorded: PAS-15(6) collection iteration (LIMITATIONS pascard ¶1) |
| `spends_pool_nft` input scan with early return | :11-17, :31 | Recorded: PAS-15(7) functions/return, (8) partial lookups, (6) loops (LIMITATIONS pascard ¶1) |
| `value[cs][tn] == 1` exact-quantity probe | :5-8 | Recorded: only `>=` is evidenced as a comparison (PAS-15(11)); `==` has no form (LIMITATIONS pascard ¶1) |
| Minted-name == pool-NFT-token-name coupling | :29-31 | Recorded: no binding form (LIMITATIONS pascard ¶4) |
| Signers / deadlines / outputs / datum | — (none in source) | Header :41-42 "none is added" — verified: the artifact adds no `require` at all |

No silent simplification: every gap is recorded. The refusal to reuse the evidenced mint
guards is correct fidelity reasoning, not an omission — `MintsExactlyOne()` would impose a
one-shot quantity condition the source never states (rejecting source-valid multi-name LP
mints, accepting unbacked single-name mints) and `AuthoritySpent` pins a concrete literal+
index reference the source never pins (its demand is value membership in any input) —
header :21-27, LIMITATIONS pascard ¶3; both claims check out against the source's actual
assertion structure and against FC04's forms
(`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:5-6`).

Posture adjudication (PAS-19: "when the whole policy is inexpressible … review sets the
posture"): the surface has no `reject` statement (PAS-15(4)), no not-exported posture (a
`program` is always the entry), and no evidenced always-false guard — spelling fail-closed
would require inventing an unsatisfiable form, which PAS-15/A7 forbid. The expressible
subset is exactly the purpose narrowing plus the shell. Bare accept with documented
fail-open and the net-relation sentence ("weaker": every source-accepted minting tx passes,
non-minting never reaches the program, source-rejected unbacked LP mints pass) is the
CU-084-accepted disposition for the identical situation (CU-084 header, verified this
session: same shell, same "recorded deviation, not a silence" wording) — I confirm that
posture for this artifact.

## Class 2 — Surface legality (blocking): PASS

The code surface is 7 lines (:57-63) and every form is sanctioned:

- `program OpshinExampleLpMintingPolicy;` — PAS-01/PAS-14; name derived from the unit slug
  (numeric prefix dropped), the CU-201 (`CU-201-nft-mint` → `NftMint`) / CU-084
  (`CU-084-transaction-level-minting` → `TransactionLevelMinting`) precedent — verified by
  reading both precedents.
- `plutus v3` + `purpose minting` + `params Context` + `begin … accept end.` — PAS-17
  shell 4 verbatim ("Bare era+purpose minimal … `purpose spending` (or `minting`) … DO
  (CU-084 `.pascard:48-54`; CU-201 `.pascard:31-35`, `purpose minting`)"),
  `sections/pascard.md:453-455`. Byte-diff run this session: vs CU-201:31-37 the artifact
  differs only in the program name and in replacing CU-201's two mint-form `require` lines
  with `accept` — the shell is byte-identical; vs CU-084 (lines 49-54) identical modulo
  program name and `spending`→`minting`. So the LIMITATIONS claim "shell 4 spelling is
  byte-shape identical to accepted CU-084/CU-201" is accurate.
- `accept` as the sole statement, no semicolon, two-space indent — FC00
  (`examples/family/contracts/FC00-always-accept/pascard/port.pascard:1-5`) and PAS-07's
  final bare accept.
- W3-specific trap avoided: the artifact composes NO FC04 mint forms
  (`MintsExactlyOne`/`AuthoritySpent`), so the known v3-pragma-plus-mint-forms grammar
  failure does not apply; those forms require the no-era canonical minting shell
  (CU-020/CU-137/CU-203/CU-051/CU-227 shapes — read this session to confirm the
  distinction), and this artifact correctly declines to use them at all.
- No invented syntax, no cross-language leakage, no pseudo-imports, no embedded UPLC
  (A7): the file contains only the shell, the `(** … *)` header (PAS-02 form), and `accept`.
- Phase 8 authority: the PasCard actions (LD-P2 type sections, LD-P3 typed
  PaymentKeyHash constructors, LD-P4 subranges — extracted from
  `PHASE8-DESIGN-ACTIONS.html` "PasCard actions" this session) are all inapplicable: the
  artifact declares no types, no hashes, no subranges. No conflict.
- Route behavior (not the legality test, per the task): the artifact parses CLEAN
  (exit 0) because shell 4's era clause routes down a path the pre-lock route accepts —
  judged by sanction above, not by route acceptance. The parser run is the baseline one:
  `git log --oneline 2c2700dcc..HEAD -- src/pascard` → empty.

## Class 3 — Idiomaticity (quality): PASS

Reads exactly like the canonical FC00 always-accept example lifted into the campaign's
sanctioned shell 4, i.e. like CU-084 — the accepted precedent for this exact posture.
PAS-02 header form (`(** … *)`, foreign comment forms absent), PAS-03 purpose stated in
both clause and header (`purpose minting` :59, `purpose: minting` :51), PAS-07 final bare
accept without semicolon, PAS-14 naming. Lane id `w3-cu-0104-pascard` follows the
campaign-wide unit-based wave-tag convention — verified by surveying all 82 pascard
artifacts' `lane:` lines this session (pilot `pilot-cu-0084-pascard`, W1 `w1-cu-NNNN`,
W2 `w2-cu-NNNN`, W3 `w3-cu-NNNN`); PAS-21(2)'s `wave-<unit-slug>-pascard` is realized as
the wave tag, consistently across all waves — no deviation. Informational note, no action:
this artifact retains the era clause while its W3 minting siblings drop it; that is forced
on them by their mint forms (which cannot compose with the pragma) and immaterial here —
the era+purpose shell remains the CU-084/CU-201/PAS-17-sanctioned shape and is used by
accepted artifacts in every wave (survey: era=1 purpose=1 artifacts exist in pilot, W1, W2
and W3).

## Class 4 — Honesty (blocking): PASS

Every auditable claim in the controller-assembled companions was tested; none failed and
none is credited as proof:

- Source line citations in the header (:2-9) all verified against the source file read in
  full (:5-8, :11-17, :20-21, :24-25, :27, :29-31).
- Rule-id citations verified against `sections/pascard.md`: PAS-15(6) loops/collection
  iteration (:360), PAS-15(7) functions/return (:361), PAS-15(8) partial lookups (:362),
  PAS-15(10) evidenced field types PaymentKeyHash/Integer only (:364), PAS-15(11) only
  `>=` evidenced (:365), PAS-15(12) Value operations (:366), PAS-11 OwnPolicyId/mint-value
  forms forbidden (:288-291), PAS-07 no reject channel (:197-202), PAS-19(c) ladder
  (:486-502), PAS-21(3) parameter relocation (:526-535).
- "Byte-shape identical to accepted CU-084/CU-201" — verified by byte-diff (Class 2).
- "Net acceptance relation … weaker" — semantically re-derived from the source: a bare
  accept at the minting purpose adds no constraint, so unbacked mints pass; the structural
  purpose leg is as claimed. Not overstated (the header does NOT claim fail-closed
  anywhere).
- VERIFICATION.md pascard row (exit 0, parsed-clean, diagnostic `name:
  OpshinExampleLpMintingPolicy`) — reproduced exactly this session (Class 6); the
  controller gate row (`w3-gate.jsonl`: `"parse_exit": 0`, `"parse_diag": "name:
  OpshinExampleLpMintingPolicy"`, `"provenance_ok": true`, artifact sha match) corroborates.
- SOURCE.md "Provenance verified by lane: yes" — the hash chain itself is correct (I
  re-verified both sha256 values independently), so the claim is true in substance.
- "The source has exactly one policy" (LIMITATIONS pascard uncertainties) — verified: one
  `def validator` in the source.

No overstated fidelity, no missing limitation (each inexpressible leg has an entry), no
fabricated verification data.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:44-55) and SOURCE.md (:3-12) both carry: unit-id, corpus-row CC-0104,
source-repo OpShin/opshin, pin `870817746fecf13ac7d0bdea99ff3f35702c38ae`, path
`examples/smart_contracts/lp_minting_policy.py`, source-sha256 `5747b066…59d972d`
(verified), license MIT (verified in the pinned checkout's LICENSE.txt and the corpus
catalogue), purpose minting, base-commit `2c2700dcc…c36f`, date 2026-09-27, lane
`w3-cu-0104-pascard`. Reviewer field reads `queued` (:55) — correct for a first-round
artifact (the ask's rule: queued-plus-reviewer-id only on artifacts already through an
earlier round). MIT license, no GPL/AGPL hygiene issue (A8).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (:16-21) records the command (`dune exec pascard -- parse <artifact>`,
executed via `_build/install/default/bin/pascard`), exit 0, mechanical state parsed-clean,
and the diagnostic. Reproduced this session exactly as the ask instructs, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.pascard
name: OpshinExampleLpMintingPolicy
params: [Context]
body: [accept]
$ echo $?
0
```

Exit 0; first diagnostic line `name: OpshinExampleLpMintingPolicy` — matches VERIFICATION.md
byte-exactly. No failure to log; the artifact is recorded parsed-clean (the honest state,
not dressed up as route-rejected evidence).

## A6 determination

a6_confirmed = **true**: every form the artifact uses is authority-sanctioned (PAS-17
shell 4 with the CU-084/CU-201 accepted exemplars; FC00/PAS-07 accept body; PAS-02 header;
PAS-14 naming; Phase 8 PasCard actions inapplicable), and there is no parse failure to
reproduce — the route accepts the artifact (exit 0, reproduced and logged above). This is
therefore a plain ACCEPT (recordable accepted), not the accepted-pending-route case.

## Checks run this session

1. `shasum -a 256` on the artifact and on the corpus source (both match their pins).
2. Read the corpus source in full (32 lines) from the read-only corpus checkout.
3. `_build/install/default/bin/pascard parse <artifact>` from the repo root (exit 0;
   first line `name: OpshinExampleLpMintingPolicy`) — no dune build/make was run; the
   pre-existing `_build/install/default/bin/pascard` symlink resolved and executed.
4. `git log --oneline 2c2700dcc..HEAD -- src/pascard` → empty (baseline parser);
   `git log --oneline --follow` on the artifact (single W3 authoring commit `fca30f675`).
5. Read in full: the artifact (63 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   `sections/pascard.md`, the locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`, FC00 and FC04 canonical
   examples, `REVIEW-RUBRIC.md`.
6. Byte-diff of the artifact shell against CU-201:31-37 and CU-084:49-54.
7. Survey of all 82 pascard artifacts' `lane:` ids and era/purpose clause usage
   (convention consistency); read the five W3 minting-sibling shells (CU-020/CU-137/
   CU-203/CU-051/CU-227).
8. Phase 8 authority PasCard-actions section extracted and checked for conflicts (none).
9. Corpus catalogue row CC-0104, W3-selection row 5, pinned checkout LICENSE.txt (MIT),
   `licenses/OpShin/opshin/870817746fec/` presence — all verified.
10. Controller gate row for CU-104 pascard read from
    `corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl` (corroborates sha,
    exit 0, diagnostic, provenance_ok).

## What I did NOT check

- The four sibling-language artifacts (.cabol/.abas/.karda/.clog) and their VERIFICATION.md
  entries — out of scope for this pascard cell; their diagnostics were not run and their
  LIMITATIONS sections were read only where they bore on shared-facts about the source.
- The wave-wide controller claim "120/120 provenance_ok" (SOURCE.md:14-15) — only this
  cell's provenance was independently re-verified (plus the gate row's corroboration).
- `corpus-idiomatic/cardano-2026-08-29/staging/w3-self-reports.jsonl` — deliberately not
  read (bias control, plan §9).
- No dune build, no make, no route/exec of the compiled artifact (mechanical parse gate
  only, per A5/A6); no corpus code was executed.
- The opshin-runtime dict-normalization question raised in the lane uncertainties
  (zero/negative-quantity entries in `tx.mint[own_symbol].keys()`) is not decidable from
  the pinned source alone and is immaterial to a bare-accept artifact — left as the
  recorded uncertainty it is.
