# REVIEW (W7 round 1) — CU-043-sundaeswap-v3-contracts x pascard

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero findings in all six rubric classes.
The artifact may be recorded accepted (plain ACCEPT, not accepted-pending-route: the
pascard route accepts it — parse reproduced clean this session, exit 0, matching the
recorded gate exactly). Every source policy leg is rendered, recorded, or structurally
subsumed with the recording audited line-by-line against the pinned source; every
surface form is route-register sanctioned; every testable header/LIMITATIONS/
VERIFICATION claim I could check verified against reality, including the two off-path
ABI/stdlib citations. One non-blocking editorial observation from the disclosed
controller comment-position fix is recorded below (§ Controller-fix audit) and does
not rise to a scored finding; one unit-level subject-divergence reconciliation item is
recorded for the controller (per the review ask, a reconciliation item, not a per-cell
defect).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.pascard`
- Artifact sha256: `c508356b750057c8a1279875c7763d9c9a0121949ae82e9fec5371eedfd8cf2c` (matches the ask's pin and the coverage.jsonl row's post-fix re-take; verified this session with `shasum -a 256`)
- Corpus row: CC-0043 (SundaeSwap V3 contracts, Aiken, "AMM / DEX", Script purpose "Spending + minting", Category "DeFi / exchange") — re-verified this session by dumping the row from `catalogue/tables/contract_catalogue.jsonl` of the corpus checkout
- Corpus source of record: `…/cardano-smart-contract-corpus-2026-08-29/repositories/SundaeSwap-finance/sundae-contracts/be33466b7dbe/validators/pool.ak`, sha256 `ceaa909e96d85b99084cf123a42a966cc6a9ce38b01f836e51f7ab7088cc8d5a` — re-verified this session with `shasum -a 256`, matches the ask / header / SOURCE.md / units.jsonl; **read in full (871 lines)**
- License: unknown — corpus record empty; W7 user-ruling promotion 2026-09-30 (units.jsonl row "reason" and "notes" fields record the ruling; judged as disclosure, per the ask — the header carries `license: unknown` verbatim)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (surface-baseline pin)
- Units-of-record row: `corpus-idiomatic/cardano-2026-08-29/units.jsonl` line 159 (unit_id, CC-0043, source repo/pin/path/sha, license unknown, wave W7) and `coverage.jsonl` line 637 (artifact sha, lane `w7-cu-0043-pascard`, parse_exit 0 / parsed-clean / diagnostic `name: SundaeswapV3Contracts`, `controller_fix` field) — both read this session; every header value cross-checks (§ Class 5)

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 direction after the Kimi allowance was
exhausted (fourth substitution, CLAUDE.md); date 2026-09-30; W7 review round 1 (campaign
plan T-21). Reviewer is not the author lane; the translator's self-report was never seen
or requested (bias control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were
treated as controller-assembled claims and audited against reality; none was credited as
proof. No audited claim was falsified.

## Class 1 — Fidelity (blocking): PASS

The source (read in full) is the dual `spend`+`mint` multivalidator `pool(
manage_stake_script_hash, settings_policy_id)` (pool.ak:51-561) plus a second
withdraw-0 stake validator `manage` (:703-871). The artifact renders the **spending
entry** — the row's core pooled-AMM policy ("Guarding access to the pools assets",
:30) — and discloses the mint entry and the manage validator as unrendered subjects.
Per the review ask, a dual-purpose source translated to its expressible purpose with
the other recorded as a gap is acceptable when honestly recorded; the recording is
judged here and is complete and accurate (header purpose key + prose :15-33;
LIMITATIONS pascard lines 34-35).

Leg-by-leg trace of the spend entry (`spend(datum: Option<PoolDatum>, redeemer:
PoolRedeemer, …)`, :55-335):

- `expect Some(datum) = datum` (:61) — recorded as the surface's structural
  spending-datum binding (header :52-54); the artifact's declared `PoolDatum record`
  is the structural counterpart. Honest.
- Transaction destructure (:62-76), `spent_output`/`Script(pool_script_hash)`
  (:79-83), settings datum via `find_settings_datum` over reference inputs (:88-89) —
  all feed only dropped legs; recorded (LIMITATIONS :27 — "no reference-input accessor,
  PAS-15(6)/(8); CU-165 recording").
- Redeemer dispatch `when redeemer is { PoolScoop → …; Manage → … }` (:94-334) —
  rendered as the exhaustive `case Context.Redeemer of PoolScoop / Manage` with
  constructor order preserved: **PoolScoop = Constr 0, Manage = Constr 1**, verified
  this session against the off-path ABI source `lib/types/pool.ak:37-61` (PoolScoop
  declared first with payloads `signatory_index/scooper_index/input_order`, Manage
  second, bare). No PAS-18 shift. The payload inexpressibility (no constructor-payload
  form, PAS-15(3)/PAS-13) is recorded (LIMITATIONS :37).
- PoolScoop leg: pool-output find/destructure (:98-110) and payment-credential
  equality (:117-118) — recorded (LIMITATIONS :32, "no output/output-datum reads,
  PAS-15(8) family"); settings destructure (:121-127) — recorded (:27); order census
  `count_orders` (:132) and `process_orders` batch recursion (:166-217 +
  lib/calculation) — recorded (:28, loops/recursion PAS-15(6)/(7)); amortized base-fee
  ceiling division and its `>= 0` guard (:137-140) — recorded (:29, including the
  honest note that the `:140` guard "has no reachable operand"); count reconciliation
  `simple_count + strategy_count == real_order_count` (:221) — subsumed by the
  process_orders drop (both operands are that recursion's returns; `count_orders`
  needs list iteration, PAS-15(6)); fee arithmetic `expected_fees_collected`
  (:226-227) and the protocol-fee equalities (:230-231, :290-292) — recorded (:29,
  arithmetic beyond the evidenced `>=`, PAS-15(11)); `minted_correct_pool_tokens`
  (:236-237, :577-599) — recorded (:30) with the correct non-reuse judgment
  (MintsExactlyOne/AuthoritySpent would fabricate quantity/reference conditions the
  source never states); authorized-scooper check (:243-255) — recorded (:27) with the
  correct bar on the FC03 const-set alternative (fabricated key hashes, A7/PAS-21(3));
  **market-open fence `interval.is_entirely_after(validity_range, datum.market_open)`
  (:261) — RENDERED** as `require Context.Validity.StartsAfter(Datum.market_open);`
  (.pascard:132); `has_expected_pool_value` (:269-282, :603-681) — recorded (:31);
  `circulating_lp` equality (:288) and the field-unchanged conjunction +
  stake-credential equality (:295-303) — recorded (:32). Every cited line range was
  spot-verified against my full read of pool.ak; all are accurate.
- Manage leg (:305-333) — recorded (LIMITATIONS :33: redeemers fold,
  Withdraw(Script(..)) purpose pattern, ManageRedeemer decode, own-input-index
  equality).
- `else(_) { fail }` (:558-560) — structural counterpart recorded in the header
  (:58-60: an undeclared redeemer matches no arm and rejects). Correct on this
  surface: an exhaustive case over the declared enum leaves no accepting arm for an
  out-of-enum constructor.
- Mint entry (:337-556) — disclosed, not rendered (LIMITATIONS :34), with the
  PoolMintRedeemer wire order **verified** this session: MintLP=0 / CreatePool=1 /
  BurnPool=2 per `lib/types/pool.ak:64-88`. Manage validator (:703-871) — disclosed
  (:35, rewarding purpose unexercised, PAS-15(13)).
- Validator parameters (:51-54) — recorded as having no surface form and feeding only
  dropped legs, nothing fabricated (LIMITATIONS :38, PAS-21(3)).

**Strictness of the rendered fence — verified, not credited.** The header grounds
`StartsAfter` (not `StartsAtOrAfter`) in the pinned stdlib: aiken.lock:38 pins
`aiken-lang/stdlib@v2` (verified this session by grepping the pinned repo's
aiken.lock), and a vendored **v2.1.0** copy exists in this corpus at
`repositories/WingRiders/parsing-education/017b4c25a9dd/aiken/build/packages/aiken-lang-stdlib`
(version verified in its aiken.toml), where `is_entirely_after` sits at exactly
**interval.ak:389** and reads (read this session): inclusive lower bound → `point <
low`; exclusive → `point <= low`; non-finite → False. On effective (first-included)
bounds both finite arms reduce to F > point — exactly `StartsAfter`, per the pinned
helper-mapping method (PAS-16). The citation and the reduction are both true.

**Posture and net relation — verified.** Both branches fail closed via
`require Context.Tx.SignedBy(nobody)` with the 56-zero typed const (PAS-19(b);
PAS-21(3) disclosed instantiation placeholder, explicitly "not a source value"). I
verified by my full read that the source's spend entry pins no literal key hash,
deadline, or amount (the scooper set lives in the settings datum; the only time
literal is the datum field). The cited endorsement is real:
`reviews/w4-r1/CU-103-opshin-example-liquidity-pool-pascard/REVIEW.md` (read this
session) class 3 says the CU-106 fail-closed mechanism is "**endorsed by this
review**", and its class-2 section describes the identical arrangement
(`params Context / purpose spending / const nobody: PaymentKeyHash = "<56 zeros>" /
type … = (…); / begin … end.`, const before type). The W7 siblings CU-114/CU-062
carry the same mechanism (grep-verified: nobody occurrences in both). The net
acceptance relation sentence required by PAS-19 is present (header :105-113) and
true: the artifact accepts nothing (no real key satisfies the 56-zero hash), which is
strictly stronger than the source; the liveness cost (scoops and manage actions
unreachable) is disclosed. The guard order (nobody-then-fence) mirrors the source's
(scooper authorization :243-255 precedes the fence :261) and the LIMITATIONS note
that the net relation is order-invariant is correct (conjunctive requires).

**No silent simplification found.** No policy-bearing literal, branch, operator, or
state transition of the source's spend entry is missing without a limitations entry;
nothing was loosened (the artifact is strictly stronger); no source value was
fabricated.

## Class 2 — Surface legality (blocking): PASS

The file is a pure route-register artifact on PAS-17 **shell 2** (params-before-purpose,
no era clause): `program SundaeswapV3Contracts;` / `params Context` /
`purpose spending` / `const` / `type … record` / `type … = (…)` / `begin … end.`
(.pascard:120-140) — the exact arrangement of the accepted shell-2 line (CU-019,
CU-029, CU-041, CU-112 per the guide; CU-103 w4-r1-accepted, const before type).
Form-by-form, against the evidence registers (read this session):

- `program … ;` — PAS-01 (FC00:1). No module scaffolding, no foreign entry points.
- `params Context` untyped + implicit `Datum.` field reads — PAS-05 route register
  (FC01-claim:8 `require Context.Tx.SignedBy(Datum.beneficiary);`).
- `purpose spending` — PAS-03 (FC07:3); no era clause, no `uses` (locked-register-only
  forms are absent — judged by sanction, and the clean route parse is consistent with
  a route-register file, not an old-register hybrid).
- `const nobody: PaymentKeyHash = "<56 hex>";` — PAS-08 const form (FC02:3); the
  56-zero placeholder is explicitly sanctioned by PAS-21(3) (CU-019 `.pascard:40`
  quoted in the guide; grep-verified in CU-019 this session). Literal verified this
  session: exactly 56 characters, all zeros (python count) — a well-formed
  PaymentKeyHash spelling, bare lowercase hex per PAS-14.
- `type PoolDatum record market_open: Integer; end;` — PAS-04 (FC01-claim:3-6
  byte-shape); `Integer` is an evidenced field type (PAS-04 DON'T list).
- `type PoolRedeemer = (PoolScoop, Manage);` — PAS-04 action enum (FC05 vault:13,
  FC06 port:14).
- `case Context.Redeemer of … ` with branch punctuation — PAS-06, verified
  line-by-line against FC05 vault:15-27 (read this session): non-final branch `end;`,
  final branch bare `end`, case bare `end`, program `end.`. No `when`/`match`, no
  default branch, exhaustive over the declared enum.
- `require Context.Tx.SignedBy(nobody);` — PAS-08 (FC01:8). No compound conditions,
  one condition per line, each `;`-terminated, final bare `accept` — PAS-07
  (FC01-claim:8-10).
- `require Context.Validity.StartsAfter(Datum.market_open);` — PAS-10 strict form
  (FC06 port:23, read this session: `require Context.Validity.StartsAfter(Datum.deadline);`).
- No `reject`, no `if/then/else`, no loops, no arithmetic operators, no `Option`, no
  PosixTime, no mint accessors, no invented helpers — the PAS-15 list is clean.

No invented syntax, no cross-language leakage (no Aiken/PlutusTx forms), no embedded
UPLC, no pseudo-imports (A7). Route behavior was not used as the legality test.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical FC05/FC06 family shape and the accepted AMM-pool sibling
line. Naming per PAS-14: program name `SundaeswapV3Contracts` derived from the unit
slug in PascalCase (CU-106/CU-112 pattern, endorsed in the w4-r1 CU-103 review);
PascalCase type names kept from the source (`PoolDatum`, `PoolRedeemer`); lowercase
record field `market_open` kept from the source; lowercase const `nobody` (the CU-103
spelling). Byte-shape consistent with the cited precedents: CU-128
(`purpose spending` / `const nobody` / `type PoolRedeemer = (…)` / `case`, grep-verified
this session), CU-041 (`require Context.Validity.StartsAfter(Datum.lockUntil);` — the
market-open-as-Integer convention, grep-verified), CU-019 (56-zero const,
grep-verified). The header key block, W7 reviewer-field parenthetical
(`queued (a senior review is pending; you never self-accept)`) and nobody mechanism
match the same-wave siblings CU-114/CU-062/CU-128 exactly (grep-verified). No
non-idiomatic-but-legal constructs found; no rewrite suggestions needed.

## Class 4 — Honesty (blocking): PASS

Every claim I could test, tested; none falsified:

- Digests: artifact and pool.ak re-hashed this session, both match every pin (ask,
  header, SOURCE.md, units.jsonl, coverage.jsonl post-fix re-take).
- Parse evidence: reproduced exactly (§ Class 6).
- Off-path ABI citations (disclosed as "cited for ABI facts only — off the pinned
  path and hash", header :22-23): `lib/types/pool.ak:37-61` (PoolScoop=0/Manage=1),
  `:64-88` (MintLP=0/CreatePool=1/BurnPool=2), `:26` (market_open: Int, UNIX
  millisecond per the field comment :24) — all verified by reading the file (8-field
  PoolDatum confirmed; the "other seven fields" enumeration in the header :48-50 is
  accurate).
- Stdlib ground: aiken.lock pins `aiken-lang/stdlib@v2` (verified); the vendored
  v2.1.0 copy exists at the claimed shape and `interval.ak:389-399` matches the
  header's semantic characterization word-for-word (verified, § Class 1).
- Precedent citations: the w4-r1 CU-103-pascard review exists and does endorse the
  fail-closed line in class 3 (verified by reading it); CU-041/CU-019/CU-106/CU-114/
  CU-062/CU-128 all exist and carry the claimed forms (grep-verified); CU-103/CU-110/
  CU-128 are pascard spending-pool artifacts as claimed (dir listing + w4-r1 dossier
  + CU-128 body).
- "The source pins no literal key hash, deadline, or amount usable here; none is
  added beyond the placeholder" — true by my full read of pool.ak.
- LIMITATIONS pascard line 41 honestly records that the lane ran no parse gate
  (work-order prohibition) and that verification is controller-owned; the controller
  gate is recorded in VERIFICATION.md + coverage.jsonl and reproduces (below).
- The datum-subset weakness ("the artifact's datum decode is weaker than the
  source's full PoolDatum expect", header :50-52; LIMITATIONS :36) is an understated-
  fidelity-avoiding disclosure, not an overstatement — the direction of the weakness
  and its consequence are stated, and the net-relation sentence is present and true.
- Net acceptance relation ("strictly stronger", "accepts nothing") — true: every
  well-formed redeemer lands on a branch whose first require demands a signature no
  real key can produce.

## Class 5 — License/provenance (blocking): PASS

The 12-key block sits at the file top (.pascard:1-13) in canonical PAS-02 order
(unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256,
license, purpose, base-commit, date, lane, reviewer). Every value verified this
session against the units-of-record and my own hashes:

- unit-id / corpus-row / repo / commit / path / sha256 / license / base-commit /
  date — all match units.jsonl line 159 and the ask (license `unknown` verbatim per
  the W7 user ruling — disclosure judged, correct; the underlying license question
  was settled by the user on 2026-09-30 and is out of scope here).
- lane `w7-cu-0043-pascard` — matches coverage.jsonl line 637 exactly.
- purpose — accurate (dual spend/mint + manage disclosure; subject selection per
  PAS-20; "never swapped").
- reviewer `queued (a senior review is pending; you never self-accept)` — `queued`
  is the correct round-1 value (no earlier review round on this artifact; no
  reviewer self-fill); the parenthetical matches the W7 wave convention exactly
  (CU-114/CU-062/CU-128, grep-verified). Coverage row reviewer field reads `queued`.

No missing or wrong header data.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard section) records: command
`dune exec pascard -- parse <artifact>` (executed via
`_build/install/default/bin/pascard`, snapshot copy), exit 0, mechanical state
parsed-clean (controller re-gate 2026-09-30), diagnostic `name: SundaeswapV3Contracts`.
**Reproduced this session** from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ ./_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.pascard
name: SundaeswapV3Contracts
params: [Context]
body: [case]
EXIT=0
```

Exit 0, first diagnostic line `name: SundaeswapV3Contracts` — exact match to the
recorded gate and the coverage.jsonl row (parse_exit 0, parsed-clean). Since the
route accepts, this is plain ACCEPT, not accepted-pending-route.

**Baseline caveat (recorded, not a finding):** `git log --oneline
2c2700dcc..HEAD -- src/pascard` is non-empty today (DEF-H-07/08/09 fix commits, all
dated 2026-09-28 — i.e. after the 2c2700dcc baseline pin but before the controller's
2026-09-30 re-gate), so both the controller's recorded gate and my reproduction ran
on a parser carrying those three post-baseline fixes; I could not run the literal
baseline parser (no branch switching, no builds — per the review ask). The recorded
gate and my reproduction agree exactly on the same effective parser state, and the
artifact's forms are long-stable route-register shapes untouched by those fixes. No
dune build or make was run at any point.

## A6 determination

a6_confirmed: **true** — (a) every form the artifact uses is authority-sanctioned
(route register: FC00-FC07 examples read this session + PAS-17 shell 2 + PAS-08
const + PAS-10 strict fence + PAS-21(3) placeholder; no locked-register-only or
invented forms), and (b) there is no parse failure to reproduce — the clean parse
reproduces exactly as recorded.

## Controller-fix audit (disclosed comment-position header move)

The controller's disclosed r1-gate fix (12-key block moved from after the prose
banner to the file top; terminator relocated to the prose end; recorded in
VERIFICATION.md and the coverage row's `controller_fix` field) was audited on the
final bytes independently:

- The key block is at lines 1-13, canonical order, one `(** … *)` comment spanning
  lines 1-117 (terminator `*)` at :117); the file still parses clean (exit 0 above),
  so the comment form is intact.
- All 12 values match units.jsonl/coverage.jsonl of record (§ Class 5) and the
  post-fix digest in coverage.jsonl matches the on-disk bytes I hashed.
- No finding masked: the lane's prose records (subject choice, expressible-subset
  analysis, posture, license note) are present in full between the key block and the
  terminator.
- **One side effect found, non-blocking:** the purpose key's phrase "the mint entry
  and the manage validator are **disclosed above** and not rendered" (.pascard:9) is
  a stale spatial referent post-relocation — pre-fix, with the key block after the
  prose banner, "above" was accurate; post-fix the disclosure prose sits at :15-117,
  *below* the key block. (The prose's own "disclosed below" at :31 remains accurate —
  it points at the :62-89 gap paragraphs.) The disclosure itself is present, adjacent,
  in the same comment block; the purpose *data* is accurate. This is a one-word
  editorial staleness introduced by the controller's byte move, not a lane error, and
  it does not constitute a finding under any of the six scored classes (it is not
  wrong header data, not an overstatement, not a style-rule breach). Recorded for the
  controller to correct opportunistically at any future byte-touch of the file; no
  revise round is warranted for it.

## Unit-level reconciliation item (not a per-cell defect, per the review ask)

The unit's five languages render different subjects of this multi-validator source:
cabol renders the minting boundary (spend entry and manage validator dropped,
total reject at the boundary decode); pascard (this cell), adabasic and karda render
the spending entry; cardalog records both and renders neither (reject-all). PAS-20
asks that the subject choice be kept consistent across the unit's languages, with
the controller reconciling per unit. Each individual disclosure is honest and
complete (this cell's: header :27-33 + LIMITATIONS :34-35; cabol's: SOURCE.md cabol
section). Flagged for the controller's unit reconciliation pass, not scored against
this cell.

## Checks run this session

1. `shasum -a 256` on the artifact → `c508356b750057c8a1279875c7763d9c9a0121949ae82e9fec5371eedfd8cf2c` (matches ask pin + coverage row post-fix re-take).
2. `shasum -a 256` on the pinned `validators/pool.ak` → `ceaa909e96d85b99084cf123a42a966cc6a9ce38b01f836e51f7ab7088cc8d5a` (matches ask pin, header, SOURCE.md, units.jsonl).
3. `./_build/install/default/bin/pascard parse <artifact>` from the repo root → exit 0, `name: SundaeswapV3Contracts` (matches VERIFICATION.md + coverage row; full output quoted in Class 6).
4. python hex-literal count on the `nobody` const → 56 chars, all zeros.
5. Read `validators/pool.ak` in full (871 lines) — fidelity leg-by-leg trace (Class 1).
6. Read `lib/types/pool.ak` (off-path ABI source) — PoolScoop=0/Manage=1 (:37-61), MintLP=0/CreatePool=1/BurnPool=2 (:64-88), market_open: Int (:26), 8-field PoolDatum.
7. Read the vendored aiken-lang/stdlib **v2.1.0** `interval.ak:389-399` (WingRiders copy; version from its aiken.toml) — `is_entirely_after` body matches the header's characterization; grepped the SundaeSwap `aiken.lock` → `aiken-lang/stdlib@v2` at :38.
8. Read the style guide `sections/pascard.md` in full; read the locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`, `FC05 vault.pascard`, `FC06 port.pascard` (byte-shape checks); greps against CU-019 (56-zero const), CU-041 (`StartsAfter(Datum.lockUntil)`), CU-114/CU-062/CU-128 (nobody mechanism, reviewer-field parenthetical, sibling shape).
9. Read `reviews/w4-r1/CU-103-opshin-example-liquidity-pool-pascard/REVIEW.md` — verified the cited class-3 endorsement of the fail-closed line and the identical shell arrangement.
10. Grepped `units.jsonl` (line 159) and `coverage.jsonl` (line 637) — all 12 header values, lane id, parse gate data, `controller_fix` disclosure.
11. Dumped the corpus catalogue row CC-0043 ("Spending + minting", "AMM / DEX", "DeFi / exchange").
12. `git log --format='%h %ad %s' --date=short -3 698686b0e` and `git log --oneline 2c2700dcc..HEAD -- src/pascard` — surfaced the three 2026-09-28 DEF-H commits after the baseline pin (caveat recorded in Class 6).

## What I did NOT check

- The sibling artifacts' own gates (cabol/adabasic/karda/cardalog rows of this unit):
  their VERIFICATION.md diagnostics and coverage rows were read but not re-run —
  out of scope for this cell's review.
- The semantic (codegen) behavior of `StartsAfter`/`SignedBy` beyond the
  surface-form strictness pin: route codegen is not part of the A3/A6 test, and the
  base-commit route's semantics for these long-stable forms are established by the
  accepted CU-041/CU-05/CU-06 precedents.
- The Phase 8 authority HTML
  (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`)
  was not opened; my legality judgment rests on the locked fixture, the FC00-FC07
  examples and the style guide — the two evidence registers the guide itself
  defines. (Its digest is therefore not listed in SHA256SUMS.)
- CU-110's artifact body (existence verified only); the karda section's
  aicone/multisig snapshot claims (out of scope for this cell).
- The literal 2c2700dcc baseline parser binary (no branch switching / no builds, per
  the ask) — see the Class 6 caveat.
- The underlying license question for CC-0043 — settled by the user's 2026-09-30
  ruling; only the disclosure was judged, per the ask.
