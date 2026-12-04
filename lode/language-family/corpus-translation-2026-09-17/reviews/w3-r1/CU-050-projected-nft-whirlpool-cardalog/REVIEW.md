# Senior review — W3 round 1 — CU-050-projected-nft-whirlpool x cardalog

**VERDICT: ACCEPT** (recorded `accepted-pending-route`: a6_confirmed = true and the
pre-lock route rejects the locked-surface forms — reproduced below).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.clog`
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2).
- Date: 2026-09-27. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
  (verified to exist: `git log --oneline -1 2c2700dcc` → "review(stage0): accept
  finite R4 exit correction"). W3 review round 1 (campaign plan T-21).
- Bias control: translator self-report neither requested nor reconstructed; SOURCE.md /
  LIMITATIONS.md audited as controller-assembled claims, none credited as proof.

## Hash verification (run this session)

- Corpus source
  `repositories/PaimaStudios/projected-nft-whirlpool/53f8840c2535/cardano/validators/hololocker.ak`:
  `shasum -a 256` → `b0189eed56c95664b8a3d73e78a7dc93076cc620fc71b560ba7dc64d6546b813`
  — matches the expected sha256 in the ask and the artifact header line 6.
- Artifact `.clog`: `shasum -a 256` →
  `541913ac70b42c3af714d3af52c3fb020790a03c3bf0c29795a3fc3c90165ccf` — matches the ask.
- Source read IN FULL (436 lines) before scoring.

## Class 1 — Fidelity (blocking): PASS, no findings

Expressed subset = Owner=PKH + Status=Unlocking leg of `fn spend`. Element-by-element:

| Source (hololocker.ak) | Artifact | Check |
|---|---|---|
| `expect Spend(own_out_ref) = purpose` (:88) | `spending_script(_TxOutRef, …)` head (:140) | exact, fixture form |
| PKH arm `expect list.has(extra_signatories, signer)` (:113-115) | `tx_signer(TxInfo, Signer)` (:144) | exact membership mirror (CLG-06) |
| Unlocking arm `expect Finite(lower); for_how_long <= lower` (:189-196) | `tx_validity_start(TxInfo, From), From >= ForHowLong` (:145-146) | exact inclusive operator mirror; finite-expect fold verified against authority ("forbidden infinite lower bounds" are tested rejects; open bounds "+1 normalization" — PHASE8-DESIGN-ACTIONS.html interval-test list) |
| datum `State{owner,status}` (:18-24), `Owner`/`Status` variants in declaration order (:28-53) | `state(owner_pkh(Signer), unlocking(_OutRef, ForHowLong))` (:141-142); constructor list in header (:30-33) | field/variant order and arities verified against :44-53 and :28-40 |
| `Unlocking{out_ref, for_how_long}` field order (:36-38); out_ref ignored in this arm (:189) | `unlocking(_OutRef, ForHowLong)` | order preserved, named ignore (CLG-05) |
| `Redeem` record fields feed only dropped legs (:59-64; uses at :121,:145,:181) | `_Redeemer` (:139) | verified — all three consumers are in fail-closed legs |

Dropped policy elements — each has an accurate LIMITATIONS.md entry with line cites I
spot-verified: mint validator entirely :203-247 (LIMITATIONS:78); PKH+Locked :163-187
incl. `upper + minimum_lock_time` :174, find_outputs_offset :252-264, partial/full
withdraw output/ADA/address checks :266-358 (LIMITATIONS:79); NFT arm :119-132
(LIMITATIONS:80); Receipt arm :134-157 incl. ScriptCredential check :137, burn −1 :142,
mint +1 :150 (LIMITATIONS:81); constants `minimum_lock_time=300000` :75 and empty
`ada_policy`/`ada_token_name` :77-79 recorded-not-instantiated, their only call sites
being dropped legs (LIMITATIONS:83 — verified: :174 and :288-311/:336-353 respectively);
own-input lookup :99-100 structural (LIMITATIONS:88).

Dual-purpose disposition judged per the ask ("judge the recording, not the gap"):
spending endpoint expressed, mint fail-closed with no clause accepting a minting-purpose
context, header token `minting+spending` — exactly the same-wave CU-016 convention
(CU-016 `.clog:8` `% purpose: minting+spending`; also W1 CU-037:8, pilot CU-084:8).
Verified `minting_script` is unattested: `grep -rn "minting_script" examples/family/contracts/*/cardalog/*.clog test/family/locked_fc01/*.clog examples/corpus-idiomatic/.../*/*.clog`
returns only prose mentions in comments — no artifact uses the constructor.

Net acceptance relation (LIMITATIONS:89) independently re-derived and found accurate:
on the expressed pair identical on closed lower bounds; weaker by exactly the one-tick
open-bound slack (open@L → From=L+1, so open@(fhl−1) accepted where source's
`for_how_long <= lower` rejects); infinite lower bounds reject in both; strictly
stronger on every other owner/status pair and the mint purpose; accepts nothing further.

## Class 2 — Surface legality (blocking): PASS, no findings

Directive skeleton (artifact :117-128) is the locked fixture's exact skeleton
(`test/family/locked_fc01/family_vesting_claim.clog:1-7`): `module/2` →
`use_module(cardano_plutus_v3)` → datum module → `plutus(v3)` → `export_validator/1` →
`traversal_bound(tx_signer/2, signatories_of(1))`. Clause head/body forms
(`script_context/3`, `spending_script/2`, `just/1`, conjunction, ground-then-compare
`>=`) all fixture-attested (:10-20). Percent comments only. No `->`/`;`/cut/findall,
no Mercury declarations, no cross-language forms, no invented accessors. Comparison
ordered after grounding (CLG-07). The three-level datum nesting
(`just(state(owner_pkh(…), unlocking(…)))`) uses the sanctioned compound-term grammar
(the fixture itself nests four schema-constructor levels); its admissibility rests on
the not-yet-resolvable `hololocker_datum_v1` product — CLG-15's table row explicitly
assigns that to A6 accepted-pending-route, and LIMITATIONS:92(2) discloses the depth
as unattested (my grep confirms CU-050 is the only corpus `.clog` nesting datum
constructors three deep; CU-017 nests two). W3 mint-forms caveat inapplicable: no FC04
mint forms are used and no v3-pragma+mint composition exists here.

## Class 3 — Idiomaticity (quality): PASS, no findings

Reads like the locked fixture and the accepted CU-112 (same policy shape: signer +
inclusive deadline, `.clog:84-93`). Module name = full unit slug (CU-017/CU-112
pattern); entry `hololocker_unlock/1` policy-descriptive snake_case (CLG-14); datum
module `hololocker_datum_v1` follows the `<contract>_datum_v1` sibling convention with
the generic-`State` contract-based naming disclosed (header :27-29, CU-017 precedent);
constructor rename `owner_pkh/owner_nft/owner_receipt` disclosed one-to-one and
motivated by the LD-D4 `pkh/1` typed-term collision (authority LD-D4 row: "Typed pkh/1
term; ordinary Prolog atoms remain atoms"); traversal bound declared for the one
enumerating call (CLG-13). No non-idiomatic-but-legal constructs found.

## Class 4 — Honesty (blocking): PASS for this artifact

Every testable claim audited: hashes (above); purpose tokens (above); all four
fail-closed posture claims verified against the artifact body (single clause, head
matches only `state(owner_pkh(_), unlocking(_,_))`; a Locked/NFT/Receipt datum or
non-spending purpose fails the head → reject); "no check/compile run from this lane"
consistent with VERIFICATION.md attributing the gate run to the controller snapshot;
one-tick-slack and infinite-bound claims verified against the Phase 8 authority;
three-level-nesting-unattested claim verified by grep. No overstated fidelity, no
missing limitations, no fabricated verification data.

Out-of-scope observation for the controller (NOT a finding against this artifact):
LIMITATIONS.md's **pascard** section (line 38/41) claims the pinned source "appears
not to compile as-is" because spend's Receipt arm "references unbound `policy`
(:137,:142,:150)". That is factually wrong — `expect ScriptCredential(policy) = payc`
(hololocker.ak:137) *binds* `policy` by pattern destructuring before :142/:150 use it.
The cardalog section makes no such claim; recorded here so the controller can correct
the pascard lane's record.

## Class 5 — License/provenance (blocking): PASS, no findings

Header block complete (artifact :1-12): unit-id, corpus-row CC-0050, repo, pin, path,
source-sha256 (hash-verified), license MIT (verified: pinned repo `LICENSE` line 1
"MIT License", Copyright dcSpark), base-commit, date 2026-09-27, lane
`w3-cu-0050-cardalog` (matches the accepted W3 convention — CU-016:11
`w3-cu-0016-cardalog`; W1 CU-037:11 `w1-cu-037-cardalog`), reviewer `queued` — correct
for a round-1 artifact per the rubric (queued-plus-reviewer-id is for artifacts already
through an earlier round). SOURCE.md mirrors the block.

## Class 6 — Parse evidence (blocking): PASS, no findings

VERIFICATION.md cardalog section records command, exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic first line
`cardalog check: CLOG-LC2-E-PARSE: examples/.../CU-050-projected-nft-whirlpool.clog:117:42-117:42:`.
Reproduced by me from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.clog:117:42-117:42: invalid character '['
exit: 1
```

Exact match on exit and diagnostic. The rejected `[` is the export list of the
sanctioned `module/2` directive at artifact :117 — the identical failure class the
locked fixture itself suffers (HARNESS.md:74 baseline: fixture fails at its own line-1
`[` col 33; CU-050's header comments push the directive to :117 col 42). The rejection
stems from a sanctioned locked form, not an unsanctioned construct.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form used is sanctioned — the
parse-rejected form is the fixture's own `module/2` export-list form, and the remaining
forms are fixture/authority spellings (the datum nesting rides the CLG-15 pending
schema-module row, disclosed); (b) the parse failure is reproduced (above) and logged
in VERIFICATION.md.

## Checks run (all this session, from the cabol root)

1. `shasum -a 256` on corpus source hololocker.ak and on the artifact — both match.
2. Full read of hololocker.ak (436 lines), the artifact, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, the rubric, the cardalog style guide, the locked fixture.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic above.
4. `grep -rn "minting_script"` over all canonical + corpus `.clog` files (prose only).
5. `grep -rn "just("` / nesting-pattern greps over all corpus `.clog` artifacts
   (three-level nesting unique to CU-050; CU-017/CU-016/CU-005 etc. at two).
6. Precedent reads: CU-016, CU-017, CU-019, CU-041, CU-112, CU-084, CU-201, CU-037
   headers/bodies (purpose, lane, reviewer, `_Redeemer`, strict-vs-inclusive bounds).
7. Phase 8 authority extraction: LD-D4 `pkh/1` row, interval test list ("open
   boundaries … after +1 normalization", "forbidden infinite lower bounds"), coverage
   statement ("No current CardaLog fixture uses the complete locked module and
   nested-head form").
8. `git log --oneline -1 2c2700dcc…` (base commit exists); W3-selection.md row 15
   matches (CU-050, MIT, hololocker.ak, Historical/superseded model reference);
   pinned repo LICENSE is MIT.

## What I did NOT check

- The locked-surface route itself (does not exist at the base commit; `check` speaks
  the pre-lock surface — that is the A6 premise, not a gap I can close).
- Whether a future `hololocker_datum_v1` product would accept the three-level head
  nesting (unverifiable at this commit; disclosed as lane uncertainty 2 — flagged for
  the route-integration gate, not a revise item).
- SOURCE.md's "120/120 provenance_ok" census across all W3 lanes (controller-wide
  claim; I verified only this unit's two hashes).
- Sibling-language sections of LIMITATIONS.md beyond the one pascard observation above
  (each is its own artifact's review).
- No dune build or make was run (per instructions); the `cardalog` binary used was the
  existing `_build/install/default/bin/cardalog` symlink, which resolved and executed.
