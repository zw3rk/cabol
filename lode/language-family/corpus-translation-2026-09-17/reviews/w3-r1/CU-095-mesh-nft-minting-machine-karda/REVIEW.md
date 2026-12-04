# Senior review — CU-095-mesh-nft-minting-machine × karda (W3 round 1)

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the route rejects — rubric §5, plan A6)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.karda`
  sha256 `25e3e83ac3b030e95ae75d256e1c0ea8cc67a3b0b18ec566f3182aaf486445f2` — verified by me (`shasum -a 256`, matches the ask).
- Corpus source of record: `…/cardano-smart-contract-corpus-2026-08-29/repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/plutus-nft/aiken-workspace/validators/plutus_nft.ak`
  sha256 `b77aab8e9233eba372a68d4e5d3a9d5624d69fb4429e20b433d9751dbbdf2021` — verified by me, read in full (161 lines incl. the seven mocktail tests, lines 43–160).
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md, DEF-packet §2). Review date recorded 2026-09-27 as directed by the review ask. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 review round 1 (campaign plan T-21). Reviewer is not the author lane.
- Bias control: the translator self-report was not in the repo, not requested, not reconstructed. SOURCE.md / LIMITATIONS.md claims were audited against reality; none credited as proof.

## Artifact shape

The artifact is a 123-line slash-comment-only file: the 12-field provenance header
(artifact lines 1–12) plus a mapping narrative (lines 14–123). It states no code, no
`imports:`, no combinator, no `exportValidator` — the CU-201 no-export disposition
(KRD-17: "When the whole policy is inexpressible … no-export [is] a permitted
posture", style guide `sections/karda.md:300-305`). Verified mechanically: every
non-blank line begins with `/` (`grep -n -v '^\s*$' <artifact> | grep -v '^[0-9]*:/'`
→ no output), and greps for `plutus:`, `ctx:`, `on Tag`, `require[`, `spendingValidator`,
`exportValidator`, `imports:`, `module`, `constrType` hit only prose inside comments —
no pre-lock vocabulary or code forms are present, so no layer mixing (KRD-01) and no
invented syntax (A7).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `plutus_nft.ak` is traced and recorded; nothing is
silently simplified because nothing was written and every leg is recorded as a gap.
Source-to-record audit (all source line numbers checked against my full read):

| Source element | Source lines | Recorded at |
|---|---|---|
| validator params `collection_name: ByteArray`, `oracle_nft: PolicyId` | plutus_nft.ak:18 | artifact :95–102; LIMITATIONS karda :59 (KRD-19(3) documentation-only, no fabricated literal) |
| `MintPolarity` = RMint/RBurn enum | :13–16 | artifact :20–21; LIMITATIONS :58 |
| RMint (1) exactly-one oracle-policy input `expect [auth_input] = inputs_with_policy(inputs, oracle_nft)` | :23 | artifact :42–45; LIMITATIONS :52 (KRD-15(5)) |
| RMint (2) inline datum `expect InlineDatum(input_datum)` | :24 | artifact :46; LIMITATIONS :53 (KRD-15(3)/(5)) |
| RMint (3) `OracleDatum { count, .. }` projection (type at oracle.ak:21–25: `count: Int, lovelace_price: Int, fee_address: Address` — **verified verbatim**) | :25 | artifact :47–50; LIMITATIONS :54 (KRD-15(6)) |
| RMint (4) asset name `collection_name ++ " (" ++ convert_int_to_bytes(count) ++ ")"` | :26–30 | artifact :51–56; LIMITATIONS :55 (KRD-12, KRD-15(1)) |
| RMint (5) `only_minted_token(mint, policy_id, asset_name, 1)` whole-mint guard | :31 | artifact :57–64; LIMITATIONS :56 (KRD-15(6)) |
| RBurn `check_policy_only_burn(tx.mint, policy_id)` | :34 | artifact :66–77; LIMITATIONS :57 (KRD-15(6)) |
| redeemer dispatch `when redeemer is {RMint/RBurn}` | :20–35 | artifact :89–93; LIMITATIONS :58 (KRD-15(4)) |
| `else(_) { fail }` non-mint purpose rejection | :38–40 | artifact :17–19 (purpose preservation argument) |
| seven mocktail tests as off-chain scaffolding, untranslated | :43–160 | artifact :115–122; LIMITATIONS :60 |

The test-pin claims check out against the source I read: `success_mint` mints
`"collection (0)"` with count 0 (:60); `fail_mint_with_mix` (:89–111) adds a second
quantity-1 mint under the oracle policy `mock_policy_id(0)` and asserts failure — the
whole-mint scoping claim is correct; the burn quartet (:113–160) behaves as described.
The cross-policy-freedom claim for `check_policy_only_burn` is pinned exactly as the
artifact says: `oracle_nft.ak:80-90` (`success_burn_with_other_minting`) calls the same
helper (imported at oracle_nft.ak:8, called at :31) and accepts a −1 under the own
policy beside a −1 under `mock_policy_id(1)` — a different policy. Note the artifact
words the in-file test (:125–135, whose second −1 reuses the *same* policy) as "a
second −1 entry beside the first accepts", carefully not claiming cross-policy scope
from it — the honest reading.

Purpose never swapped (A9): source is a mint-only validator (`mint` at :19, `else fail`
at :38–40); artifact header `purpose: minting`; no `spendingValidator` registration was
substituted, and the header (:106–110) records why the reject-all-under-spending
alternative was rejected (it would fabricate an entry and swap the purpose).

Net acceptance relation stated as required by KRD-17: "neither weaker nor stronger —
no validator exists to compare" (LIMITATIONS karda :51). The no-export posture is the
KRD-17-sanctioned rung for a wholly inexpressible policy and matches the accepted
pilot precedent CU-201 (`CU-201-nft-mint.karda`, all-comment, no entry — read in full).
I stress-tested whether any expressible subset exists that the artifact wrongly
withheld: every leg needs a KRD-15 gap form (mint-value view, input-value scan,
foreign-input datum, byte concat/int-to-bytes, constructor dispatch); the only
sanctioned TxInfo views (signatories membership, `tx[`validity;`from]`) correspond to
constraints the source does not have (artifact :24–27 correctly notes no
signer/deadline/payment/validity constraints), so any `require` guard would fabricate
policy — the FC00 surrogate anti-pattern (KRD-10). No expressible subset exists.

## Class 2 — Surface legality (blocking): PASS

The only surface form the artifact uses is the line-initial slash comment — sanctioned
by KRD-02 and the locked fixture line 1 (`test/family/locked_fc01/family_vesting_claim.karda:1`,
read in full). No percent comments, no `plutus: v3` preamble, no pre-lock boundary
vocabulary, no dossier algebra (KRD-13), no cross-language leakage (verified by the
greps listed under "Artifact shape"). The W3 minting-shell warning in the review ask
(FC04 `Context.Tx.MintsExactlyOne` / `Context.Tx.AuthoritySpent` forms) does not apply:
the artifact contains no forms at all. Route behavior was not used as the legality
test, per the ask.

## Class 3 — Idiomaticity (quality): PASS (no findings requiring rewrite)

The file follows the accepted CU-201 shape for a wholly-inexpressible minting policy:
comment-only, layer cited in the header ("translated onto the locked Karda surface",
artifact :15, satisfying KRD-01's cite-the-layer requirement), A1 provenance block as
one-`/`-per-line comments (KRD-02), gap records carrying citable rule ids. Naming and
guard idioms (KRD-04..KRD-11, KRD-14) are inapplicable — there is no code. Deviation
from an accepted precedent: none found (CU-084 wrote its one expressible fragment;
CU-095 has none, like CU-201).

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md / LIMITATIONS.md / VERIFICATION.md / header claim I could
check held up:

- Header/source sha256 `b77aab8e…` matches the actual file (I hashed it). Repo, commit,
  path, license Apache-2.0, base commit, date, lane all match the corpus row and the ask.
- "the aiken-workspace carries only validators" (artifact :118–119): **verified** — the
  workspace tree contains exactly `validators/{plutus_nft,oracle,oracle_nft}.ak` plus
  `.gitignore`, `aiken.lock`, `aiken.toml`, `plutus.json`, `README.md`; no
  `vodka_inputs`/`vodka_mints`/`vodka_converter` modules exist in the snapshot.
- "mocktail belongs to the pinned sidan-lab/vodka 0.1.1-beta dependency (aiken.lock)"
  (artifact :121–122): **verified** — aiken.lock pins `name = "sidan-lab/vodka"`,
  `version = "0.1.1-beta"`, source github.
- oracle.ak:21–25 OracleDatum shape: **verified verbatim**.
- oracle_nft.ak:80–90 same-helper cross-policy burn acceptance: **verified** (above).
- W3 membership: SOURCE.md "Wave W3 (T-19 selection: waves/W3-selection.md)" —
  **verified**: `waves/W3-selection.md:81` lists `CU-095-mesh-nft-minting-machine |
  Mesh NFT minting machine | NFT minting machine | Apache-2.0 | MeshJS/mesh :: …/plutus_nft.ak`.
- LIMITATIONS karda :64 honestly marks what is *unpinned* (`check_policy_only_burn`
  minimum-entry question; `convert_int_to_bytes` pinned only at count 0) rather than
  overstating. The one generalization in the header ("renders the count's decimal
  digits", artifact :52–53) cites its only pin (count 0 → "collection (0)") inline, and
  LIMITATIONS states the boundary — transparent, and nothing policy-bearing rests on it.
- No fabricated verification data: VERIFICATION.md's karda numbers reproduce exactly
  under my own run (class 6 below).

## Class 5 — License/provenance (blocking): PASS

Header (artifact :1–12) carries all required fields: unit-id, corpus-row CC-0095,
source-repo MeshJS/mesh, source-commit bb18f6138413…, source-path, source-sha256
(matching), license Apache-2.0 (matches the corpus row; permissive — no A8 issue),
purpose minting, base-commit 2c2700dc… (matches campaign base), date 2026-09-27, lane
`w3-cu-0095-karda`, reviewer `queued (a senior review is pending; you never
self-accept)`. SOURCE.md carries row id, repo, pin, path, sha, license, base commit,
date, and per-language artifact paths with purpose minting (checked against the header).
This is the artifact's first review round, and the reviewer field reads
`queued`-plus-parenthetical, not `queued`-plus-reviewer-id — no reviewer is claimed, no
self-acceptance implied. Lane id follows the campaign-wide `<wave>-cu-<NNNN>-karda`
convention (census over all 82 checked-in `.karda` artifacts: 10 pilot / 24 w1 / 24 w2 /
24 w3, all that form). See findings F-1/F-2 for the two non-blocking convention notes.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md karda section records command (`dune exec karda -- check <artifact>`,
executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda vector: empty`. I reproduced the gate
myself, from `/Users/angerman/Projects/zw3rk/cabol`, on the current working tree's
binary (I did not build; the ask forbids it):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.karda
karda vector: empty        (on stderr)
$ echo $?
1
```

Exit and diagnostic match VERIFICATION.md verbatim. Corroborating route context I ran:
the locked fixture itself still exits 1 with `karda syntax line 1, column 1-line 1,
column 1: unexpected character` — consistent with the style guide's HARNESS baseline
note (`sections/karda.md:243-246`). The differing diagnostics are explained by the
route source I read: the vector leg treats any `/`-initial line as a comment
(`src/karda/surface.ml:151-160`) and an empty significant-line set is a located refuse
`KARD-E2400 "karda vector: empty"` (`src/karda/surface.ml:419-425`); the canonical
lexer honors only `%` and `//` (`src/karda/syntax.ml:136-147`), which is why the
fixture dies at 1:1. The empty-vector refusal is positive evidence that the artifact
contains no non-comment forms for the route to reject — corroborating class 2.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses — only the
line-initial slash comment — is authority-sanctioned (KRD-02; fixture line 1). (b) The
parse failure is reproduced and logged: by me above, and in VERIFICATION.md (matching
command, exit, diagnostic). Per the verdict law, the controller may record
**accepted-pending-route**.

## Findings

All findings are non-blocking observations; none triggers REVISE/REJECT.

- **F-1 (convention note, class 5).** Reviewer field reads `queued (a senior review is
  pending; you never self-accept)` rather than the bare `queued` the first-round law
  names (KRD-19(1)). Sampled W3 karda siblings are mixed: CU-050, CU-048, CU-051,
  CU-092, CU-116, CU-131 carry the parenthesized form; CU-052 and CU-104 carry bare
  `queued`; pilot/W1/W2 headers I sampled carry bare `queued`. The artifact follows the
  W3-majority spelling; the field still communicates queued status, claims no reviewer
  id, and denies self-acceptance. Evidence: grep of `^/ reviewer:` across the cited
  units. Not a wrong-data finding; noted so the controller can normalize the token when
  filling the reviewer field (A11/A12).
- **F-2 (convention note, class 5).** KRD-19(2) words the lane-id form as
  `wave-<unit-slug>-karda`; the artifact uses `w3-cu-0095-karda`, which is the form all
  82 checked-in `.karda` artifacts use (`<wave>-cu-<NNNN>-karda`; census above). The
  artifact follows campaign practice; the style guide's literal example is the outlier.
  No action for this artifact.
- **F-3 (transparency note, class 4).** Header :52–53 generalizes
  `convert_int_to_bytes` as rendering "the count's decimal digits" while its only pin
  is count 0 → `"collection (0)"`; LIMITATIONS karda :64 states the boundary ("pinned
  only at count 0"). The extrapolation is visible in the artifact's own citation and
  nothing policy-bearing depends on it (the leg is a recorded gap). Acceptable as-is.
- **F-4 (label nuance, class 6).** Mechanical state `parse-rejected-route-prelock` for
  a diagnostic that is an empty-significant-vector refuse (`KARD-E2400`,
  surface.ml:419-425) rather than a lexer rejection of a form: the route never saw a
  significant line to reject. The recorded command/exit/diagnostic are verbatim-accurate
  and the campaign's mechanical-state law covers nonzero exit on locked-surface files,
  so the label stands; noted for the record only.

## Checks run (this session, by me)

1. `shasum -a 256` on the artifact → `25e3e83a…86445f2` (matches ask).
2. `shasum -a 256` on the corpus source `plutus_nft.ak` → `b77aab8e…bdf2021` (matches ask, header, SOURCE.md).
3. Full reads: `plutus_nft.ak` (161 lines), `oracle.ak` (283 lines), `oracle_nft.ak` (116 lines), the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the locked fixture, `sections/karda.md`, `REVIEW-RUBRIC.md`, CU-084/CU-201 precedent `.karda` artifacts.
4. `_build/install/default/bin/karda check <artifact>` → exit 1, stderr `karda vector: empty` (class 6).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (route baseline corroboration).
6. Workspace listing of the aiken-workspace (only `validators/` .ak files + config); `grep` of aiken.lock → `sidan-lab/vodka` / `0.1.1-beta` / github.
7. Comment-only confirmation greps on the artifact (non-comment lines; pre-lock vocabulary).
8. Convention censuses: `^/ lane:` prefixes over all `*/*.karda` (10 pilot / 24 w1 / 24 w2 / 24 w3); `^/ reviewer:` across sampled pilot/W2/W3 units.
9. `grep` of `waves/W3-selection.md` → line 81 lists CU-095 with matching row data.
10. Route-source reads: `src/karda/surface.ml:100-165,360-430`, `src/karda/syntax.ml:130-215` (read-only; no build).

## What I did NOT check

- The other four language cells of this unit (cabol/pascard/adabasic/cardalog artifacts and their route runs) — out of scope for this karda review; their VERIFICATION.md entries were not re-run.
- SOURCE.md's campaign-level "120/120 provenance_ok" and the controller's per-lane re-verification claims — not artifact-level and not reproducible from the artifacts alone.
- The pascard lane's claim of fetching vodka helper sources from github raw — a pascard-cell statement, irrelevant to the karda cell, which explicitly pins helper semantics from call sites and in-file tests only.
- The actual bodies of `inputs_with_policy` / `only_minted_token` / `check_policy_only_burn` / `convert_int_to_bytes` — absent from the corpus snapshot (verified); I could not and did not verify helper semantics beyond the in-file tests, exactly as LIMITATIONS discloses.
- The base-commit build of the route: I ran the current working tree's `_build/install/default/bin/karda` (branch `integration/corpus-idiomatic-translation-20260917`); building is forbidden by the ask. The style-guide HARNESS baseline (base commit) is quoted, not re-measured.
- Campaign ledgers (`units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `campaign.lock.json`, `catalogue-map.jsonl`, STATUS.md) — read nothing, wrote nothing, per hard law.
