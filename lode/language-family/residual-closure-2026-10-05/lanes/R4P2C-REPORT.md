# R4-P2/cabol — parameterization re-expression (the 148-class rows): LANE REPORT

lane: R4P2C (RESIDUAL-CLOSURE 2026-10-05, stage R4-P2)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p2c-res01`, branch
`family/r4p2c-res01`, base `483e2800d` (controller HEAD at dispatch),
round-1 lane HEAD `0ede801f0` (3 round-1 commits: `bbdbfac60` v1
sharpening batch, `17186a935` SS1 derivation correction + 35 further
rows, `0ede801f0` report + dispositions; CORRECTION at review: the
round-1 text recorded lane HEAD `04caa6dd2` — a pre-amend hash
invalidated when the report commit was amended to insert it; the
amended report commit is `0ede801f0`). Two R2 fix-round commits sit on
top: `8a73204cd` corpus corrections + this report commit.
binding design: `…/R4-parameterization-design/DESIGN-REVIEW.md` SS1 method
+ SS4 R4-P2 mandate; work order `work-orders/WO-R4P2C.md`; common laws
`work-orders/COMMON-LAWS.md`; landed law SUB-PARAM-1 (STYLE-GUIDE.md:2129)
+ CBL-41 (sections/cabol.md, R4P1C proposal applied).

R2 fix round (2026-10-13, responder to the REVISE review at
`lode/critical-review/residual-closure-r4/r4p2c/REVIEW.md`, corpus fix
commit `8a73204cd`, this report commit): the review's findings 1–3 were
all real and are fixed; the round-1 text below is kept as history, with
the corrections named here.

- **Finding 1 (HIGH) — the CU-045 clause was substantively wrong.** The
  round-1 clause sanctioned WS-POOL-HASH — the pool address's OWN script
  hash (artifact `.cabol:105-106`; the censuses' key at :79) — as sidecar
  "external configuration": barred by SUB-PARAM-1/CBL-41 under BOTH
  readings of the disclosed §5.4 ambiguity, contradicting the artifact
  and this report's own "mixed" table row. FIXED (commit `8a73204cd`):
  the clause is rewritten to the CU-044/CU-212 pattern — the NFT/LP/Admin
  asset identities (other policies' policy ids and token names; live
  consumers `.cabol:388-530`) named as the served external-config
  component; WS-POOL-HASH named as the own-identity (FAM-2) residual
  (SUB-PARAM-1 forbids the channel standing in for owning-policy
  identity; hash-after-apply fixpoint; no self-hash binding); the seven
  deliberately-undeclared parameters unchanged (dead consumers = the
  recorded gaps). The review's mechanical count of the delivered clauses
  (36 external / 10 mixed vs the report's 35/11) is thereby closed: the
  delivered set is now exactly the round-1 table's claimed taxonomy
  (35 external / 16 own-identity / 11 mixed / 2 shape / 1 dead / 1
  machinery for the 66 round-1 rows), with CU-045 mixed as the table
  always said. CU-045's VERIFICATION.md gained the dated correction line
  under the keyed provenance heading.
- **Finding 2 (MEDIUM) — two gated (a) bullets had no recorded outcome.**
  CU-214#6 ("govActionId parameter is undeclared…; expiry/ownerPkh are
  disclosed deployment placeholders…") and CU-207#9
  ("ACCESS_TOKEN_SYMBOL/FAUCET_TOKEN_SYMBOL … rendered as unreferenced
  PIC X(28) VALUE SPACES parameters (CBL-30 disclosed-placeholder)") are
  gated, sub-shape (a), placeholder-home under the published method, but
  sat in NEITHER the 66 derived rows NOR the 41 itemized exclusions —
  the "every remaining (a) bullet was read and classified" claim was
  incomplete at the margin. FIXED (commit `8a73204cd`): both derived,
  with keyed provenance lines added to their VERIFICATION.md:
  - `CU-214-reward-governance-votes` (1 row) — mixed:
    WS-EXPIRY/WS-OWNER-PKH are served external configuration (a
    deployment deadline + the reward owner's payment key hash; live
    consumers `.cabol:267/:277`); govActionId is the dead-consumer
    residual (undeclared; its only consumer is the gapped vote lookup —
    the recorded gaps, not the parameter channel).
  - `CU-207-gimbalabs-helios-faucet` (1 row) — dead-consumer residual:
    WS-ACCESS-TOKEN-SYMBOL/WS-FAUCET-TOKEN-SYMBOL declared `.cabol:84-85`,
    unreferenced; their only consumers are the recorded SPV
    value-lookup gap legs (the CU-031 wallet_script_hash class).
  **Corrected derivation of record: 68 rows / 65 units** (was 66/63) —
  35 external-config, 16 own-identity, 12 mixed (11 own-identity-mixed +
  CU-214's served+dead mix), 2 shape, 2 dead-consumer, 1 machinery —
  plus **39 excluded bullets with recorded reasons** (was 41; the two
  bullets move from unrecorded to derived). 68 + 39 = the same 107 (a)
  bullets. The round-1 §1 counts and table stay as history; this section
  is the corrected partition.
- **Finding 3 (LOW) — stale self-HEAD.** The round-1 header cited lane
  HEAD `04caa6dd2`, a pre-amend hash (the report commit was first created
  with "(this commit)" in that line, then amended to insert the hash,
  invalidating it; content delta to `0ede801f0`: exactly the 2 header
  lines). FIXED in the header above — the round-1 lane record now cites
  `0ede801f0` with the cause named, and the fix-round commits are
  enumerated without citing a hash the report commit cannot know of
  itself.

Fix-round gates (run this session at the fix tree; the only later change
is this report file, which no gate reads): build exit 0; route sweep
cabol HOLD 154 / IMPROVE 0 / REGRESS 0; the five fixture pins
byte-identical to §GATE RESULTS; docs-only diff of commit `8a73204cd` =
exactly 6 files (3 × LIMITATIONS.md + 3 × VERIFICATION.md), zero
`.cabol/.pascard/.abas/.karda/.clog` bytes, zero `src/`/`test/`/ledger
files; the three LIMITATIONS lines are verbatim-original + appended/
rewritten R4-P2 clause inside the `## cabol` sections only, the three
VERIFICATION diffs are pure appends under the keyed heading; dispositions
stay `[]` (contract-valid; nothing flippable changed).

## 0. Summary

Cabol's ledger reality is **154 rows, all `accepted`, 0 `recorded-gap`**
(verified against `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` this
session; the campaign's 53 recorded-gap rows are karda 37 / cardalog 14 /
pascard 2). Per the work order's own ledger-reality clause, item 3 —
**LIMITATIONS sharpening for accepted rows, with zero artifact byte
changes and zero state changes** — IS the whole lane, and that is the
outcome shipped here.

Derived with the dossier's SS1 method and a complete hand verification of
every one of cabol's 107 sub-shape-(a) bullets: **66 direct-beneficiary
rows across 63 units**. Every derived bullet now carries a dated R4-P2
terminal clause naming either the new sanctioned form (CBL-41
SCRIPT-PARAMETERS SECTION + `cabol compile --params` sidecar, SUB-PARAM-1)
for the 35 external-deployment-configuration rows, or a named residual
(own-identity FAM-2 ×16, mixed ×11, placeholder-in-literal shape ×2,
dead-consumer ×1, machinery ×1) for the rest. No `.cabol` (or any
artifact) byte changed; no coverage state changed; provenance under
`## R4-P2 R4P2C provenance` in all 63 units' VERIFICATION.md.

`R4P2C-dispositions.json` is the **empty array** — there is nothing for
the controller to flip (see §4; the R1 `AD-dispositions.json` precedent
for a zero-flip lane).

## 1. SS1 derivation (recorded before editing; corrected once, disclosed)

Method (DESIGN-REVIEW.md §1): every `- ` bullet in the `## cabol` section
of all 154 units' LIMITATIONS.md (1461 bullets / 153 units; 154 units
checked, all LIMITATIONS.md present); parameter-subject gate (validator/
policy/script/compile-time/build-time/applied/contract parameter, the five
relocation-law cites, payeesData/apply_parameters/typedValidator/
DataParameterizedValidator, parameter+{relocat|placeholder|deployment|
instantiat|curry|no surface form|...}); governance-noise exclusions
(ParameterChange / UpdatePoolParameters); sub-shape precedence (b) > (c) >
(a); (a)-home classification.

Counts vs the dossier's expectation for cabol:

| class | dossier (2026-10-12) | this lane (2026-10-13) |
|---|---|---|
| (a) compile-time script parameters | 107 | **107 (exact)** |
| (b) higher-order callbacks | 17 | 18 (+1 boundary blur) |
| (c) config-data carriers | 6 | 7 (+1 boundary blur) |
| gated total | 130 | 133 (incl. 1 governance-noise hit) |

The ±1 (b)/(c) blur is the method's own disclosed boundary effect
("classes are frequency signals, not partitions"); neither class is in
this lane's scope (WO: NOT (b)/(c)).

### The (a)=107 hand partition (the derivation of record)

The regex home pass produced a first list of 35 (commit `bbdbfac60`);
the mandated before-editing recording then surfaced two regex gaps, and
**every remaining (a) bullet was read and classified by hand** (commit
`17186a935`). Final: **66 derived rows / 63 units**, plus 41 excluded
bullets each with a recorded reason:

- **35 external-config** — placeholder/instantiation home whose value is
  EXTERNAL deployment configuration (other policies' ids, external
  parties' key hashes/public keys, token names, merkle roots, byte
  payloads, deadlines, prices). SUB-PARAM-1's own DON'T line draws the
  line this lane applies: "a sidecar can configure what a policy checks,
  never what the script IS."
- **16 own-identity residual** — the placeholder is the script's OWN
  hash / own policy id (WS-OWN-HASH and its spellings). Genuinely
  identity: SUB-PARAM-1/CBL-41 forbid the channel standing in for
  owning-policy identity; additionally the applied instance's hash is
  knowable only AFTER apply, so no sidecar value can precede it
  (hash-after-apply fixpoint). Unblocks only via a context self-hash role
  (queued controller decision / FAM-2 family).
- **11 mixed** — external-config placeholders (served class) AND an
  own-identity placeholder in the same bullet; sharpened both ways.
- **2 shape residual** — the placeholder rides INSIDE the `SELECT …
  UTXO-REFERENCE` literal (CU-092 utxo_ref, CU-134 ref): CBL-41 binds
  declared USAGE DATA names consumed as operands; there is no
  substitution spelling for literal slots. Does not parameterize.
- **1 dead-consumer residual** — CU-031 wallet_script_hash: declared
  carrier, unreferenced (its consumer legs are the recorded gaps).
- **1 machinery residual** — CU-148 typedValidator/wrap: host-language
  meta-programming (per-instance program generation), not a Data
  parameter; the sidecar carries values, not combinators.

Excluded (41): datum-home relocations 17 (terminal by CBL-30(3), dossier:
"the datum-home 130 … need nothing"); redeemer-home 2; dead/negated/
no-construct postures 20 (the contract-param-only remainder — parameters
not declared or refused because consumers are themselves recorded gaps:
CU-006, CU-014, CU-016, CU-019, CU-037, CU-048×2, CU-051#beacon, CU-052,
CU-053#utxo_ref, CU-055, CU-056#dapp_hash, CU-060, CU-063, CU-082,
CU-094, CU-095, CU-138#datum-hash, CU-141, CU-147#credName); non-home
notes 2 (CU-138 composition flag, CU-160 decode note).

Regex-correction record (v1 → final, both committed):
1. plural "placeholders" missed by `placeholder\b` (caught CU-010, CU-029,
   CU-040, CU-044, CU-045, CU-052*out, CU-055*out, CU-057, CU-113, CU-132,
   CU-135, CU-138#1, CU-145, CU-149, CU-153, CU-157, CU-167, CU-169,
   CU-181, CU-212, CU-227);
2. VALUE SPACES / "deployment constants" carriers without the word
   "placeholder" (caught CU-031#1, CU-081, CU-085, CU-086, CU-115, CU-147,
   CU-228, CU-232);
3. own-policy-id phrasing misfiled as the identity-literal class by v1
   (CU-008 is an own-identity PLACEHOLDER bullet, the same class as
   WS-OWN-HASH, not a credential-identity row);
4. v1 had already excluded 4 negated/dead false positives by hand
   (CU-051#beacon, CU-063, CU-082, CU-138#datum-hash) — the hand pass
   confirmed all four.

Identity-literal-blocked (a) bullets (the dossier's 84-class
intersection — external PolicyId/key-hash/credential/script-hash with no
sanctioned literal spelling) are NOT in the derived list per the WO; they
are the credential-identity census class / FAM-2 open decision and keep
their recorded postures untouched.

### Derived row list (63 units; `n` = bullets sharpened in the unit)

| unit | n | sharpening | coverage disposition |
|---|---|---|---|
| `CU-007-cardano-foundation-template-bet-aiken` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-008-cardano-foundation-template-bet-scalus` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-010-cardano-foundation-template-constant-pro` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-011-cardano-foundation-template-crowdfund-ai` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-013-cardano-foundation-template-decentralize` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-020-cardano-foundation-template-factory-scal` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-023-cardano-foundation-template-lottery-aike` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-024-cardano-foundation-template-lottery-scal` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-027-cardano-foundation-template-price-bet-ai` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-029-cardano-foundation-template-simple-trans` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-031-cardano-foundation-template-simple-walle` | 2 | external-config (sidecar-served class), dead-consumer residual | accepted (unchanged) |
| `CU-035-cardano-foundation-template-token-transf` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-040-cardano-foundation-template-vault-scalus` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-043-sundaeswap-v3-contracts` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-044-minswap-dex-v2` | 1 | mixed (external served + own-identity residual) | accepted (unchanged) |
| `CU-045-minswap-stableswap` | 1 | mixed (external served + own-identity residual) | accepted (unchanged) |
| `CU-050-projected-nft-whirlpool` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-051-encoins-core-aiken` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-053-cip-113-programmable-tokens-platform` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-056-cardano-swaps` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-057-fluidswaps` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-062-payment-subscription` | 1 | mixed (external served + own-identity residual) | accepted (unchanged) |
| `CU-081-cardano-ctf-aiken-challenges` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-083-withdraw-zero-stake-validator` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-085-merkleized-validator` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-086-parameter-validation` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-092-mesh-gift-card` | 2 | external-config (sidecar-served class), shape residual (placeholder-in-literal) | accepted (unchanged) |
| `CU-104-opshin-example-lp-minting-policy` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-106-opshin-example-micropayments` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-110-opshin-example-pool-validator` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-113-opshin-example-wrapped-token` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-115-teddyswap-uada` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-124-plinth-faucet-validator` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-127-muesliswap-order-book-contracts` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-128-muesliswap-pool-contracts` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-131-littercoin` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-132-cardano-options-catalyst-milestone` | 1 | mixed (external served + own-identity residual) | accepted (unchanged) |
| `CU-134-plutus-scaffold` | 1 | shape residual (placeholder-in-literal) | accepted (unchanged) |
| `CU-135-plutus-apps-use-case-auction` | 1 | mixed (external served + own-identity residual) | accepted (unchanged) |
| `CU-138-plutus-apps-use-case-escrow` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-145-plutus-apps-use-case-multisig-state-mach` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-146-plutus-apps-use-case-ping-pong` | 1 | own-identity residual (FAM-2) | accepted (unchanged) |
| `CU-147-plutus-apps-use-case-prism` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-148-plutus-apps-use-case-pubkey` | 1 | machinery residual | accepted (unchanged) |
| `CU-149-plutus-apps-use-case-sealed-bid-auction` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-150-plutus-apps-use-case-stablecoin` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-153-plutus-apps-use-case-uniswap` | 1 | mixed (external served + own-identity residual) | accepted (unchanged) |
| `CU-157-anastasia-yield-farming` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-160-wsc-programmable-token-proof-of-concept` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-167-plinth-plutarch-comparison-voting-hot-co` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-169-marlowe-example-zero-coupon-bond` | 1 | mixed (external served + own-identity residual) | accepted (unchanged) |
| `CU-170-marlowe-example-escrow` | 1 | mixed (external served + own-identity residual) | accepted (unchanged) |
| `CU-176-marlowe-example-cfd-with-oracle` | 1 | mixed (external served + own-identity residual) | accepted (unchanged) |
| `CU-181-marlowe-example` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-183-marlowe-example-zero-coupon-bond-variant` | 1 | mixed (external served + own-identity residual) | accepted (unchanged) |
| `CU-203-nft-multisig` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-212-pebble-two-party-escrow` | 2 | own-identity residual (FAM-2), external-config (sidecar-served class) | accepted (unchanged) |
| `CU-213-cardano-masterpiece` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-225-hydrozoa` | 1 | mixed (external served + own-identity residual) | accepted (unchanged) |
| `CU-226-bifrost-bridge` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-227-scalus-starter-hello-cardano` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-228-scalus-merkle-tree` | 1 | external-config (sidecar-served class) | accepted (unchanged) |
| `CU-232-purus-example-contracts` | 1 | external-config (sidecar-served class) | accepted (unchanged) |

(The dossier's most-load-bearing cabol units are covered: CU-057
fluidswaps — the 10-bullet exemplar — and CU-138 escrow both carry
derived rows; CU-031 simple-wallet and CU-148 pubkey carry the mixed/
machinery rows.)

## 2. What a sharpened bullet looks like (real tails)

External-config (CU-104, the dossier's named exemplar):

> … — R4-P2 (2026-10-13): the compile-time parameter channel now exists
> (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile
> --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned
> spelling for this deployment-configuration placeholder — a sidecar value
> configures what the policy checks, never what the script IS — POOL-NFT-CS
> as a declared leading Data binder with the pool NFT currency symbol
> applied from the sidecar (deployment-time substitution replacing opshin's
> apply_parameters currying, now with a sanctioned spelling); the accepted
> artifact keeps its VALUE SPACES posture as history (goal §0.7;
> accepted-row artifacts are byte-frozen this wave — no re-expression).

Own-identity residual (CU-131):

> … — R4-P2 (2026-10-13): the ctx.get_current_validator_hash stand-in —
> this placeholder is the script's OWN identity (hash/policy id) —
> genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the
> parameter channel standing in for owning-policy identity (identity
> arrives only from the script context, and the applied instance's hash is
> knowable only after apply, so no sidecar value can precede it), and the
> locked surface has no self-hash binding. Named residual: own-identity
> (FAM-2), unblocking only via a context self-hash role (queued controller
> decision); the accepted artifact keeps its placeholder posture as
> history (goal §0.7 …).

Original bullet text is preserved verbatim in every case; the clause is
appended to the same line inside the `## cabol` section only (sibling
languages' sections byte-untouched — `git diff` shows one rewritten line
per bullet, plus the VERIFICATION provenance blocks).

## 3. Protection law compliance

- Locked fixtures: `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  identical before/mid/after (§6, `/tmp/r4p2c-pins-before.txt` =
  `/tmp/r4p2c-pins-after.txt`).
- Accepted-row artifacts: `git status --porcelain | grep -E
  "\.(cabol|pascard|abas|karda|clog)$"` → 0 hits at every step; the
  ledger's `artifact_sha256` pins are untouched by construction.
- Corpus ledgers (coverage.jsonl / STATUS.md / migration-ledger.json):
  never opened for write; the controller flips from dispositions (§4).
- sections/*.md and STYLE-GUIDE.md: read-only (CBL-41/SUB-PARAM-1 quoted
  as landed).

## 4. Dispositions contract — why the file is empty

`R4P2C-dispositions.json` is `[]`. Mechanics: `apply-dispositions.py`
(483e2800d) validates every entry against the FLIPPABLE set — rows whose
note carries the honest-residual marker or whose `state == "recorded-gap"`
(launch of the script, `residual = …`; enforcement `apply-dispositions.py:113-116`:
`if art not in residual: ERROR … "not a flippable row (recorded-gap state
required)"`). Cabol has 0 recorded-gap rows and the ledger carries 0
honest-residual markers anywhere (both verified this session), so ANY
entry for a cabol row would hard-error the controller's scripted flip.
The empty array is the R1 precedent for exactly this shape
(`lanes/AD-dispositions.json`, 0 entries; AD-REPORT §Dispositions).

The per-row terminal record the dispositions file would otherwise carry
lives in §1's table + the sharpened bullets themselves: every derived row
is `accepted` (state unchanged, per goal §0.7), note = the appended
R4-P2 clause, provenance = "cabol LIMITATIONS bullet sharpened; artifact
bytes untouched; one-line provenance under `## R4-P2 R4P2C provenance` in
the unit VERIFICATION.md".

## 5. Findings, uncertainties, disclosed limitations

1. **The ±1 (b)/(c) regex blur** vs the dossier (18/7 vs 17/6) — method's
   own disclosed boundary effect; both classes are out of scope here.
2. **(c)/(a) boundary inconsistency, disclosed**: CU-134's tn bullet
   (WS-TOKEN-NAME placeholder + "no variable-length PIC") classifies (c)
   by payload-type precedence while CU-092's token-name bullet (same
   phenomenon, different phrasing) classifies (a)-placeholder. Both
   units end up sharpened via their other rows (CU-134 ref-literal row,
   CU-092 both rows); the boundary is the method's, not a hidden call.
3. **The own-identity residual's unblocking stage** is named honestly as
   a queued controller decision (a context self-hash role); this lane
   does NOT claim the VALUE SPACES own-hash placeholders are lifted —
   16 rows sharpen to the residual, not to the new form, because SUB-PARAM-1
   forbids it and the hash-after-apply fixpoint makes a sidecar own-hash
   value undefined.
4. **External key hashes / policy ids via sidecar are claimed as the
   SERVED class** on SUB-PARAM-1's own wording ("a sidecar can configure
   what a policy checks, never what the script IS") — the sharpened
   bullets attribute the claim to that law sentence. If the controller
   reads SUB-PARAM-1's "policy ids, key hashes, script hashes still
   arrive only from the script context" more broadly (ALL identities,
   not owning-identity), then the 35 external-config rows' honest note
   degrades to the same named residual as the own-identity class. The
   bullets' text stands either way (they name the law sentence, not a
   bare "served" claim); flagging the reading for the controller since
   the dossier's design intent (§2a: "owning-policy identity still
   arrives only from the context"; §3 (i-a) FAM-2 intact) supports the
   narrower reading this lane applied.
5. **Gate window contention**: load average 87 (four sibling R4-P2 lane
   gates + the controller repo's own suite ran concurrently — `ps` cwd
   evidence recorded). Per the host-load law the driver-d2/d3 process-wait
   identities are treated as the recorded flake class and discriminated
   by the run-2 rerun, not weakened (§6).
6. gap_census.py reads these bullets for the campaign-close census
   re-measure; the appended clauses keep every bullet's original
   parameter-subject text intact, so the close-time DROP measure remains
   the controller's to take.

## 6. Gates (real commands, real tails)

- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0.
- Full-suite failure-set gate run 1 (`DUNE_CACHE=enabled direnv exec .
  dune test -j 1 --force`, 350+ suite summaries, `/tmp/r4p2c-fulltest-run1.log`):
  **all 17 base signatures reproduce** (`comm -23 base run1` is EMPTY),
  NEW identities = 28 × `driver-d2:{2..49}` + `reg-c07-lexer-columns:15`
  — the recorded process-wait/contended-timing flake classes (load 87;
  driver-d2 identities also absent from the base record by design: the
  class varies run-to-run and is discriminated by rerun). One grep
  artifact ("Unexpected token…") is a captured EXPECTED diagnostic inside
  a PASSING 63-test suite, excluded by the signature pattern.
- Run 2 (rerun at the final tree): see GATE RESULTS section below.
- Route sweep: see GATE RESULTS section below.
- Fixture pins + five route exits: see GATE RESULTS section below.

## GATE RESULTS

### Run 2 (rerun, final tree — `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force`, `/tmp/r4p2c-fulltest-run2.log`)

- **All 17 base signatures reproduce again** (`comm -23 base run2` EMPTY).
- Flake identities moved exactly as the recorded classes predict:
  driver-d2 identities differ run1↔run2 (+: :19,:21,:24,:34,:35,:48;
  −: :28,:29 — the recorded "identities VARY" class), driver-d3 flaked
  wholesale in run 2 (22 identities; R4P1C recorded the same class under
  lower load), reg-c07-lexer-columns:15 recurred under both contended
  runs.
- **Solo discriminations at the final tree** (host-load law: rerun the
  smallest affected check):
  - `dune exec test/reg_C07_lexer_columns.exe` → `Ran: 17 tests … OK`,
    exit 0;
  - `dune exec test/family_driver/test_driver_d2.exe` (rerun A: 1 flake;
    rerun B) → `Ran: 50 tests … OK`, exit 0;
  - `dune exec test/family_driver/test_driver_d3.exe` → `Ran: 27 tests …
    OK`, exit 0.
- **0 NEW persistent signatures.** Every non-base identity is the
  recorded 1-second route-timeout / process-wait class, cleared solo.

### Route sweep

`python3 scripts/test/family/route_sweep.py --langs cabol --out
/tmp/r4p2c-sweep-cabol.jsonl` →

```
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  cabol     HOLD 154  IMPROVE   0  REGRESS   0
```

0 REGRESS ✓. 0 IMPROVE is the EXPECTED shape for this wave: the ledger
does not yet expect any cabol row to move (protection law — accepted rows
hold state), so per-row verification was done by direct route runs and
the ledger reality check instead of sweep IMPROVEs.

### Fixture pins + five route exits (AFTER)

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— byte-identical before/mid/after (`/tmp/r4p2c-pins-before.txt` =
`/tmp/r4p2c-pins-after.txt`, diff empty):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five route exits at the final tree — all 0 (matching the BEFORE record in
`/tmp/r4p2c-routes-before.txt`): `cabol parse` 0, `pascard parse` 0,
`adabasic parse` 0, `karda check` 0, `cardalog check` 0.

### Definition-of-done cross-check (WO)

- derived row list with counts vs dossier expectation: §1 ((a) 107 exact;
  (b)/(c) ±1 disclosed blur; 66 rows / 63 units derived) ✓
- per-row terminal outcomes: §1 table — every row terminal, zero state
  changes (accepted rows; goal §0.7); route evidence n/a for flips (no
  flips exist: 0 recorded-gap rows) ✓
- sweep 0 REGRESS ✓ (HOLD 154, verified per-row by direct route runs and
  ledger reality rather than sweep IMPROVEs)
- failure-set gate --force: 17 base, 0 NEW persistent ✓ (§6 + run 2)
- fixture pins + five route exits unchanged ✓

## REGISTER PROPOSAL

(You propose, controller applies. This lane changed no surface, so the
proposal is an AMENDMENT to the landed CBL-41 — the corpus work surfaced
exactly one law-shaped distinction the register does not yet say
concretely: which placeholders are parameters and which are identity.
Numbering: none needed; cites CBL-41 + SUB-PARAM-1.)

---

**CBL-41 amendment (DON'T clause, replace the final sentence's tail) —
name the own-identity case concretely:**

> … or let a parameter stand in for owning-policy identity — a sidecar
> can configure what the policy checks, never what the script IS. The
> script's own hash / own policy id is never a parameter: it is knowable
> only after apply (hash-after-apply), it arrives from the script
> context, and the locked surface has no self-hash binding — declare NO
> SCRIPT-PARAMETERS entry where the corpus spells WS-OWN-HASH; that
> VALUE SPACES placeholder stands until a context self-hash role exists.
> A parameter also needs a live consumer: a declared-but-unread entry
> adds sidecar obligation, not capability.

DO (the served class, corpus CU-104 as the example):

```cobol
DATA DIVISION.
SCRIPT-PARAMETERS SECTION.
05 POOL-NFT-CS USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.  *> …
```

```json
{"params": [{"name": "POOL-NFT-CS", "data": "<the pool NFT currency symbol, 28-byte hex>"}]}
```

DON'T (the corpus's own recorded refusals, now law-named): a SCRIPT-PARAMETERS
entry for the script's own hash (FAM-2; CU-007/CU-011/CU-024/CU-027/CU-040/
CU-050/CU-056/CU-106/CU-110/CU-124/CU-127/CU-131/CU-146/CU-212 class);
substitution into a literal slot (the SELECT … UTXO-REFERENCE
TO_BE_FILLED_BY_COMPILER shape — CU-092/CU-134/CU-053; parameters are
declared names consumed as operands); a parameter for host-language
meta-programming (typedValidator/wrap, CU-148 — the channel carries
Data, not combinators).

---

*Evidence files this session: `/tmp/r4p2c-pins-{before,after}.txt`,
`/tmp/r4p2c-routes-before.txt` (+ after in GATE RESULTS),
`/tmp/r4p2c-fulltest-run{1,2}.log`, `/tmp/r4p2c-sigs-run1.txt`,
`/tmp/r4p2c-sweep-cabol.jsonl`, derivation workfiles
`/tmp/r4p2c-*.json`. All lane state is committed on
`family/r4p2c-res01`.*
