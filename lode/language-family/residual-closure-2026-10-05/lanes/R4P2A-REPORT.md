# R4-P2 lane A — adabasic parameterization re-expression (the 148-class rows): LANE REPORT

lane: R4P2A (RESIDUAL-CLOSURE 2026-10-05 stage R4 wave 2)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p2a-res01`, branch
`family/r4p2a-res01`, base `483e2800d` (controller HEAD at dispatch), lane
HEAD: this report's commit (history in §1).
binding: `work-orders/WO-R4P2A.md` + `work-orders/COMMON-LAWS.md`; the
design dossier `R4-parameterization-design/DESIGN-REVIEW.md` (§1 SS1
method + §4 R4-P2 mandate) and the landed spelling
(`sections/adabasic.md` **ABA-35**, applied as drafted; lane R4P1A).

## 0. Verdict

**Shipped as a LIMITATIONS-sharpening lane** — the outcome the WO names
for this language: *adabasic owns 0 recorded-gap rows* (verified against
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`: adabasic = 154
accepted, 0 recorded-gap; corpus total 770 = 717 accepted + 53
recorded-gap), so per WO item 2 **no artifact is re-expressible** and per
WO item 3 the lane's deliverable is sharpening the accepted rows'
parameterization bullets — **no artifact byte changes, no state
changes**. The SS1 derivation (§1) finds exactly **one** adabasic bullet
whose recorded parameter home is in the 148 class (instantiation /
placeholder / parametric-hash): CU-019's "translated as monomorphic
VALIDATOR Factory" one-instance rendering. That row's LIMITATIONS
bullets are sharpened (§2) to name the landed ABA-35 carrier and the
named residual (PolicyId outside the declared type set); the disclosed
deviation stands as history (goal §0.7). Nothing flipped; nothing
weakened; the five locked fixtures are byte-identical and pass all five
routes before and after; the adabasic sweep is 154 HOLD / 0 REGRESS.

## 1. SS1 derivation (done BEFORE editing; per WO item 1)

Method (dossier §1, reproduced): every `- ` bullet in the `## adabasic`
section of all 154 unit LIMITATIONS.md files; gate on the
parameter-subject regex families the dossier names (validator/policy/
script/compile-time/build-time/applied/contract parameter, the ABA-24(3)
relocation-law cite, payeesData/apply_parameters/typedValidator/
DataParameterizedValidator, parameter+{relocat|placeholder|deployment|
instantiat|curry|no … spelling}); exclude governance-action noise;
sub-shape precedence (b) > (c) > (a); then the positive home gate from
the WO: **homes placeholder / instantiation / parametric-hash, NOT
datum-relocated, NOT redeemer, NOT identity-literal-blocked (the
script's OWN identity), NOT (b)/(c)**. Every gated bullet was read and
classified by hand (per-bullet rows in the appendix; the script's
`[^.]` in one regex family initially missed CU-208's "datum parameters
(validator.js:30-32 changeParam)" bullet — found by the instantiation/
deployment completeness sweep and classified anyway: datum-home,
excluded).

Numbers (my reproduction, script `/tmp/r4p2a-ss1-extract.py`):

| step | count |
|---|---|
| adabasic subject-gate hits (107 bullets / 89 units) | 107 |
| sub-shape (a) by home — datum-relocated (terminal) | 27 |
| sub-shape (a) — redeemer-family (terminal) | 2 |
| sub-shape (a) — recorded-not-relocated / documentation-only (the contract-param-only remainder) | 64 |
| sub-shape (a) — **instantiation home (the 148 class)** | **1** |
| sub-shape (a) total (my mesh) | 94 |
| sub-shape (c) payload-type-blocked | 11 |
| regex overcatch (subject is not a parameter: net-acceptance summaries) | 2 |

vs the dossier's expectation for adabasic: (a) = 72 (dossier §1 table).
My (a) mesh is wider (94) — my subject regex admits relocation-
consequence/provisioning bullets the dossier's tighter gate excludes;
the dossier itself discloses this property of wider nets ("(a) at 455 vs
the disjoint census's 222: … my wider net admits — same phenomenon,
wider mesh"). The 148-class subset is independent of that width: the
home taxonomy is what matters, and adabasic has **no placeholder
alternative** (dossier §0.5: ABA-16/FAM-2, no sanctioned literal
spelling — confirmed in-bulk by bullets recording "no placeholder-const
alternative exists"), and no artifact records a per-instantiation
identity home (all such wording is either a datum-relocation corollary,
e.g. CU-029:13 "one applied instance per receiver" → datum, or a
recorded absence, e.g. CU-213 "recorded, not instantiated", CU-157
"per-instance parameterization dropped"). The corpus-wide
instantiation-language sweep lands pascard 42 / adabasic 2 (1 mine +
1 datum-consequence) / karda 2 / cardalog 3 — the instantiation home
concentrates in the languages that HAVE placeholder/fact carriers.

**Derived row list (the lane's ACL for edits): 1 row —
`CU-019-cardano-foundation-template-factory-aike` (adabasic), the
bullet at LIMITATIONS.md:9.** Its companion bullet at :10 (the owner
signer leg blocked on "no identity-constant/parameter spelling") is the
same parameter's consumption gap and is sharpened with it.

Near-miss candidates weighed and excluded (appendix has all 107):

- **CU-152:11** "instance configuration stays at script-compilation
  time (mkTypedValidatorParam)" — describes the SOURCE's posture; the
  artifact carries no parameter content (custody leg inexpressible →
  REJECTs all spends; "dead payload"). The dossier files CU-152 under
  (c) via its cardalog bullet. Recorded-not-relocated. Excluded.
- **CU-124:52** "they remain compile-time lifted as in source" — same
  shape: source-posture note; all consuming legs REJECT. Excluded.
- **CU-227:42** — the dossier's parametric exemplar quote ("parametric
  policy rendered as one instantiation") is CU-227's KARDA section; the
  adabasic bullet records relocation *declined* (trust-model). Excluded.
- **CU-020:49** — factory policy id + spending script hash are the
  script's OWN identity (self-referential authorization) — the
  identity-literal exclusion, applied. Excluded.
- **CU-083:44/51** — (b) unit (library of functions rendered as one
  validator; higher-order callback); withdraw_script_hash "carried as a
  documented parameter" = documentation-only home. Excluded.

## 2. The sharpening (commit `c709467e1`)

`examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-
template-factory-aike/LIMITATIONS.md`, adabasic bullets 1–2 — original
disclosure preserved as history, terminal text appended ("Sharpened
R4-P2: …"):

- Bullet 1 (the 148-class bullet): *had no locked-surface spelling at
  authoring time (PARAMETER was pre-lock/dossier sketch, ABA-20);
  translated as monomorphic VALIDATOR Factory …* → names the landed
  carrier: **ABA-35** leading `PARAMETER <Name> AS <Type>` section,
  values bind only from the `--params` deployment sidecar (SUB-PARAM-1;
  never source literals, FAM-2 unchanged); `owner` (VerificationKeyHash)
  maps to the PaymentKeyHash decode-surface scalar;
  `factory_marker_policy` keeps the **named residual**: PolicyId is not
  one of ABA-35's six declared parameter types (Integer, ByteString,
  PaymentKeyHash, PosixTime, Lovelace, TxId). Re-expression not taken
  this wave (byte-frozen accepted artifact, §0.7); a future row action
  may declare the section and supply the sidecar.
- Bullet 2: the owner signer leg — the parameter spelling now exists
  (`PARAMETER Owner AS PaymentKeyHash` + sidecar value; a sidecar value
  is deployment configuration, not the banned source literal —
  ABA-16/FAM-2 unchanged); the leg stays unwritten in the byte-frozen
  artifact and would spell `REQUIRE TRANSACTION_SIGNED_BY(Owner)`
  (the ABA-35 DO form, R4P1A value-proven).

Provenance: one-line entry under `## R4-P2 R4P2A provenance` in the
unit's VERIFICATION.md (keyed heading per COMMON-LAWS; no sibling lane
has written that heading in this unit). Dispositions JSON:
`lanes/R4P2A-dispositions.json` — one entry, `disposition: "accepted"`,
the sharpened terminal note, provenance "no artifact change — correct
posture …". **Script-contract note:** `apply-dispositions.py:113`
gates flips on `state=recorded-gap`, so an all-accepted language's file
is by design NOT a flip input — it is the wave's terminal-state audit
record (the controller's F7 gate-fix commit records exactly this
reality for cabol/adabasic). No ledger file was touched by this lane.

## 3. Protection law compliance

- The five locked fixtures: byte-identical before/after (§5); the
  corpus `.abas` artifact was never opened for edit — its sha256
  (80c839bb…) predates the lane (last touched by `f691684c1`,
  the T-22 header-normalization wave) and is unchanged.
- Touched files: exactly two — CU-019's LIMITATIONS.md (adabasic
  section, two bullets) and CU-019's VERIFICATION.md (appended
  lane-keyed provenance heading). No artifact, no ledger
  (coverage.jsonl/STATUS.md), no migration-ledger.json, no
  `sections/*.md`, no STYLE-GUIDE.md, no test code, no compiler code.
- Additive-only: no compiler surface touched at all; the diff is two
  corpus documentation files.

## 4. Honest findings and disclosures

1. **Controller-tree incident (disclosed, repaired, verified).** The
   shell working directory resets to the controller repository between
   commands in this environment. Two early evidence commands and one
   `cat >>` append executed with relative paths resolved there, and one
   `git commit` landed on the controller's checked-out branch
   (`integration/corpus-idiomatic-translation-20260917`), committing
   the VERIFICATION.md append as `742bc66b8`. Repaired in-session,
   surgically: `git reset --mixed HEAD~1` (branch back to `483e2800d`)
   then `git checkout -- <VERIFICATION.md>` (original bytes restored) —
   verified after repair: controller HEAD = `483e2800d`,
   `git diff HEAD` empty (zero tracked-file modifications; the
   repository's untracked files were never touched). The same append
   was then applied at the correct absolute path in my worktree and
   committed on `family/r4p2a-res01` (`c709467e1`). Two `dune exec`
   route runs also briefly executed in the controller tree before the
   incident was understood (build side effects under its gitignored
   `_build/` only; no tracked content affected — same verification).
   All evidence recorded in this report was afterwards re-produced
   inside the lane worktree (§5–§6).
2. The lane's honest center of gravity: for adabasic, R4-P2's
   re-expression power has exactly one in-scope row, and even there the
   carrier serves 1 of 2 parameters fully (owner) with a named residual
   for the second (PolicyId outside the declared type set). The
   datum-relocated 27-bullet family is terminal per the dossier ("the
   datum-home 130 are already terminal by relocation and need
   nothing"); the 64-bullet recorded-not-relocated family is the
   contract-param-only remainder the WO excludes from the derivation.
   Sharpening beyond the derived row (mass-editing those families'
   bullets) would have exceeded the derived ACL and rewritten terminal
   disclosures the protection law holds as history.
3. Types are surface-only in P1 (R4P1A §8.1): a mismatched sidecar
   value fails closed at the consuming leg at runtime. Quoted here
   because the sharpened bullet's "maps to the PaymentKeyHash
   decode-surface scalar" claim inherits that law.

## 5. Fixture pins + five route exits (before AND after, lane worktree)

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— identical before/after (`/tmp/r4p2a-pins-before.txt` =
`/tmp/r4p2a-pins-after.txt`; `cmp` clean):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five route exits — all 0 before AND after (`/tmp/r4p2a-routes-before.txt`
= `/tmp/r4p2a-routes-after.txt`): `cabol parse` / `pascard parse` /
`adabasic parse` / `karda check` / `cardalog check`. (An earlier
five-route reading recorded all-exit-1: that run was invalidated — a
zsh word-splitting artifact that invoked dune with one garbage argument
from the controller cwd; superseded by the worktree runs above.)

Per-row direct route evidence (the WO's flip verification — no flips
this lane, recorded for the one derived row): `dune exec adabasic --
parse <CU-019 …abas>` → exit 0 before and after the LIMITATIONS edit.

## 6. Gates

- **Build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0
  at lane HEAD, run in the lane worktree (`/tmp/r4p2a-build.log`; no
  compiler surface changed; corpus-documentation-only diff).
- **Language route sweep**:
  `python3 scripts/test/family/route_sweep.py --langs adabasic --out
  /tmp/r4p2a-sweep-adabasic.jsonl` →
  `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0` (expected: this
  lane flips nothing, so no IMPROVE is possible yet; 0 REGRESS is the
  gate).
- **Full-suite failure-set gate (--force)**: §6.1 below — two full
  captures + targeted discrimination, 17/17 base, 0 NEW deterministic.

### 6.1 Full-suite result

Two full serialized captures at lane HEAD, then targeted discrimination:

- **Run 1** (`DUNE_CACHE=enabled direnv exec . dune test -j 1 --force`,
  `/tmp/r4p2a-fulltest-run1.log`): **all 17 base signatures reproduce**
  (`a4g-fc05-residual:12`; `adabasic-installed-api:{0,1,8}`;
  `constant provenance:{6,7}`; `CPS producer seams:{0,1,10,11,12,13}`;
  `flagship-envelope:5`; `lsp_compile_helper:5`;
  `pascard-pc03-installed-api:0`; `test_blaster_theorem_keywords:2`;
  `threshold-v2:15` — none missing). One non-base class:
  `driver-d2` (28 cases, all `route exceeded 1.000 seconds` timeouts).
- **Run 2** (rerun, `/tmp/r4p2a-fulltest-run2.log`): **17/17 base
  again**; `driver-d2` 28 cases (same family) plus `driver-d3` 21
  cases — the third runner of the same `test/family_driver/`
  process-spawn timing family, appearing only in this run.
- **Discrimination** (the recorded contended-timing class, R4P0/R4P1A
  §7 precedent; the host carries five concurrent R4-P2 lanes):
  - `driver-d2` in isolation at lane HEAD: 18/50 fail (all
    route-timeouts, `/tmp/r4p2a-d2-isolation.log`); at the dispatch
    base `483e2800d` in a throwaway worktree with the family helpers
    built: **19/50 fail (16 route-timeouts,
    `/tmp/r4p2a-d2-base2.log`)** — the class fails at base at the same
    rate; not lane-introduced.
  - `driver-d3` in isolation at lane HEAD: 1/27
    (`driver-d3:22`, `route exceeded 2.000 seconds`,
    `/tmp/r4p2a-d3-isolation.log`); at base, helpers built: **27/27
    PASS** (`/tmp/r4p2a-d3-base2.log`) — pure load flake (1/27 quiet →
    21/27 under full-suite load).
  - Contamination disclosure: the FIRST base attempt ran the driver
    exes without building the family helpers — every spawn failed
    instantly with `Unix.ENOENT … d2_helper.exe`
    (`test_driver_d3.ml:163` resolves the helper beside the test exe),
    producing invalid "48/50 / 25/27" numbers
    (`/tmp/r4p2a-d2-base.log`, `/tmp/r4p2a-d3-base.log` — superseded).
    The throwaway worktree was rebuilt with
    `dune build -j 1 test/family_driver/` (exit 0) before the valid
    runs above; worktree removed after the proof.

**0 NEW deterministic signatures** — the only non-base failures are the
recorded driver timing family, discriminated by rerun + isolation +
base proof. No test reads the corpus LIMITATIONS files (verified by
grep over `test/` — the two textual hits are unrelated comments), so
this lane's diff is mechanically inert to the suite, as the identical
failure sets across runs also show.

## 7. Uncertainties / honest limitations

1. The SS1 classification is a hand reading of 107 gated bullets. The
   per-bullet table (appendix) is committed so a reviewer can check any
   row; the one judgment call that changes the lane's size is the
   instantiation-home rule (artifact-embodied one-instance rendering vs
   source-posture prose), applied uniformly and argued per candidate in
   §1. A reviewer reading CU-152/CU-124's "compile-time" clauses as
   artifact parametric-schema homes would widen the derived list to 3
   rows — all three would STILL be LIMITATIONS-sharpening-only (0
   recorded-gap rows either way); the sharpening content for those two
   would name the same ABA-35 carrier plus the dead-payload residual.
2. The dispositions file's `accepted` entries are not consumable by
   `apply-dispositions.py` as flips (state gate, by design). If the
   controller wants the sharpened notes mirrored into the ledger's note
   fields, that is a controller-side scripted edit outside this lane's
   authority — proposed, not applied.
3. `dune build` was run only to satisfy the build-discipline law; with
   a corpus-documentation-only diff, no build output can change — the
   sweep and fixture evidence above are the behavior-level proof.

## 8. Dispositions

`lanes/R4P2A-dispositions.json` — 1 entry (CU-019, accepted, sharpened
terminal note, provenance). The complete per-class verdict: 148-class
adabasic rows = 1; accepted-and-sharpened = 1; recorded-gap = 0;
flips = 0 (none admissible).

## REGISTER PROPOSAL

(You propose, controller applies. `sections/adabasic.md` tails at
ABA-35 after the R4-P1 merge — verified in this session; siblings race,
the controller owns final numbers. Drafted as **ABA-36**, amending the
carrier's declared type set — the one residual this lane's derivation
surfaces with corpus evidence.)

**ABA-36 — PolicyId is a declared PARAMETER type: external-policy
configuration, never own identity.**

> **ABA-36 — A `PARAMETER <Name> AS PolicyId` line is admitted under
> ABA-35's leading section with the same sidecar and binder laws; the
> declared type set gains PolicyId beside the six decode-surface
> scalars.** A PolicyId parameter decodes as a 28-byte ByteString-shaped
> Data value (same element law as ByteString) and may configure only
> what the policy CHECKS about other policies — e.g. that a minted
> asset, a spent input's token, or a referenced output carries this
> policy's mark. It must never name the script's own identity (the
> script's own currency symbol / validation credential still arrives
> only from the script context — FAM-2 unchanged; ABA-16/SUB-PARAM-1
> unchanged: still never a source literal, only a sidecar value).
> Corpus evidence (SS1, this lane): the named residual of
> CU-019 (factory_marker_policy) and the recorded-not-relocated family
> CU-023 (policy_id), CU-064 (oracle_nft), CU-226 (oracle_policy_id),
> CU-052 (registry_node_cs/params_policy) are PolicyId-valued
> configuration parameters this type would serve.
>
> DO:
>
> ```basic
> VALIDATOR Factory
>     SPENDING CONTEXT Ctx
>     PARAMETER Owner AS PaymentKeyHash
>     PARAMETER Marker AS PolicyId
>     WITH DATUM AS FactoryParam
>         REQUIRE TRANSACTION_SIGNED_BY(Owner)
>         … check Ctx inputs for a token under Marker …
> ```
>
> ```json
> {"params":[{"name":"Owner","data":"486f776e65722d6b31"},
>            {"name":"Marker","data":"581c…28-byte policy id…"}]}
> ```
>
> DON'T: use a PolicyId parameter (or the sidecar) to carry the
> script's OWN currency symbol, own validator hash, or own credential
> (identity comes from the context); spell a policy id as a source
> literal; or widen the type set beyond external-configuration scalars
> without the same evidence discipline.

---

*Evidence files this session: `/tmp/r4p2a-pins-before.txt` /
`-after.txt`, `/tmp/r4p2a-routes-before.txt` / `-after.txt`,
`/tmp/r4p2a-sweep-adabasic.jsonl`,
`/tmp/r4p2a-cu019-route.log`,
`/tmp/r4p2a-cu019-abas-before.txt` / `-after.txt`,
`/tmp/r4p2a-build.log`,
`/tmp/r4p2a-fulltest-run1.log`, `/tmp/r4p2a-fulltest-run2.log`,
`/tmp/r4p2a-d2-isolation.log`, `/tmp/r4p2a-d3-isolation.log`,
`/tmp/r4p2a-d2-base.log` + `/tmp/r4p2a-d3-base.log` (contaminated
first base attempt, superseded), `/tmp/r4p2a-d2-base2.log`,
`/tmp/r4p2a-d3-base2.log` (valid base proofs, helpers built),
`/tmp/r4p2a-ss1-gated.json`, `/tmp/r4p2a-ss1-classified.md` (appendix
source). All committed evidence is on the lane branch.*

## Appendix — SS1 per-bullet classification (all 107 gated adabasic bullets)

Classes: `A-DATUM` (a), datum-relocation home (terminal) · `A-REDEEMER`
(a), redeemer-position home · `A-RECORD` (a), recorded-not-relocated /
documentation-only · `A-INST` (a), instantiation home (**the 148
class**) · `C` sub-shape (c), payload type has no locked home ·
`NOISE` regex overcatch.

| CU-006-cardano-foundation-template-auction-scal:22 | A-RECORD | TxOutRef param dropped unused; no relocation needed |
| CU-010-cardano-foundation-template-constant-pro:46 | A-RECORD | AmmParams not relocated; no consuming leg (CU-113 posture) |
| CU-011-cardano-foundation-template-crowdfund-ai:14 | A-RECORD | relocation declined (donor-settable); outright gaps recorded |
| CU-019-cardano-foundation-template-factory-aike:9 | A-INST | translated as monomorphic VALIDATOR Factory = one-instance rendering; params in comments only |
| CU-020-cardano-foundation-template-factory-scal:49 | A-RECORD | factory policy id + spending script hash = script's OWN identity; datum must not name own authorization policy (identity-blocked) |
| CU-021-cardano-foundation-template-htlc-aiken:10 | A-DATUM | secret/expiration/owner relocate to datum (ABA-24(3)) |
| CU-021-cardano-foundation-template-htlc-aiken:11 | A-DATUM | relocation corollary (digest in datum, not script hash) |
| CU-023-cardano-foundation-template-lottery-aike:14 | A-RECORD | policy_id/_game_index recorded gap (relocation would change policy) |
| CU-025-cardano-foundation-template-payment-spli:12 | C | payees list payload (script_hashes list — dossier (c) exemplar unit); datum-relocated |
| CU-025-cardano-foundation-template-payment-spli:14 | C | payees-list datum module provisioning note (CU-025 (c)) |
| CU-026-cardano-foundation-template-payment-spli:12 | C | payeesData payload (dossier (c) exemplar); datum-relocated |
| CU-028-cardano-foundation-template-price-bet-sc:40 | A-RECORD | oracleScriptHash dead payload, not relocated |
| CU-029-cardano-foundation-template-simple-trans:9 | A-DATUM | receiver relocated to datum field (ABA-16/FAM-2 route) |
| CU-031-cardano-foundation-template-simple-walle:14 | A-DATUM | owner relocated to datum field Owner |
| CU-031-cardano-foundation-template-simple-walle:15 | A-RECORD | wallet_script_hash dead payload, deliberately not relocated |
| CU-031-cardano-foundation-template-simple-walle:17 | NOISE | net-acceptance summary; subject is acceptance relation |
| CU-032-cardano-foundation-template-simple-walle:12 | C | IndexedSeq[AddrKeyHash] list + threshold — payload type has no home |
| CU-035-cardano-foundation-template-token-transf:36 | A-DATUM | receiver/policy/assetName relocated to datum |
| CU-037-cardano-foundation-template-upgradable-p:11 | A-RECORD | UPDATE-leg mechanism gap (seed-parameter derivation) |
| CU-037-cardano-foundation-template-upgradable-p:13 | A-RECORD | seed utxo_ref relocation refused (trust-model; dossier exemplar); identity-blocked flavor (state-token identity) |
| CU-039-cardano-foundation-template-vault-aiken:13 | A-DATUM | owner/waitTime relocate to datum fields |
| CU-043-sundaeswap-v3-contracts:61 | A-RECORD | manage_stake_script_hash/settings_policy_id recorded, not relocated |
| CU-044-minswap-dex-v2:47 | A-RECORD | authen_policy_id/pool_payment_cred recorded (no literal, no datum consumer) |
| CU-045-minswap-stableswap:53 | A-RECORD | PoolParams recorded gap (relocation = trust-model change) |
| CU-048-nebula:45 | A-RECORD | protocol_key/royalty_token dead payload, not relocated |
| CU-050-projected-nft-whirlpool:51 | C | variant payload: no PaymentKeyHash projection (datum-shape gap) |
| CU-051-encoins-core-aiken:60 | A-RECORD | beacon/verifierPKH/policyId recorded in header (Value payload untypeable; (c) flavor) |
| CU-052-cip-113-programmable-tokens-core:40 | A-RECORD | four params, mint path, no datum to relocate into (CU-052) |
| CU-053-cip-113-programmable-tokens-platform:46 | A-RECORD | utxo_ref/manager_pkh recorded (mint policy has no datum) |
| CU-056-cardano-swaps:51 | A-RECORD | dapp_hash moot (no expressible consumer) |
| CU-057-fluidswaps:44 | A-DATUM | 4 consumed params relocate to datum fields |
| CU-057-fluidswaps:45 | A-RECORD | unused fifth param dropped (recorded ABI deviation) |
| CU-059-charli3-pull-oracle-contracts:60 | A-RECORD | nfts_config/oracle_conf recorded (CU-060 precedent) |
| CU-060-pyth-crosschain-cardano-components:45 | A-RECORD | pyth_id not relocated (would change policy; CU-227 precedent) |
| CU-062-payment-subscription:53 | A-RECORD | service_policy_id/account_policy_id recorded (no datum position, no literal) |
| CU-063-zklogin-aiken:39 | A-RECORD | zk_login_id recorded-not-relocated (no USES/DIM vehicle) |
| CU-064-cardano-ambassador-tool-validators:38 | A-RECORD | oracle_nft recorded (datum relocation would move trusted selection) |
| CU-081-cardano-ctf-aiken-challenges:40 | A-RECORD | config_policy_id dead payload (inexpressible consumer) |
| CU-082-wingriders-parsing-comparison:63 | A-RECORD | four PoolConfig params recorded (no literal; trust model) |
| CU-086-parameter-validation:10 | A-RECORD | blake2b_224 param-hash check dropped (crypto builtin gap) |
| CU-092-mesh-gift-card:38 | A-RECORD | token_name/policy_id/utxo_ref deliberately not relocated (CU-020 precedent) |
| CU-094-mesh-marketplace:11 | A-RECORD | owner/fee dead payload; script-hash-time pinning not representable |
| CU-095-mesh-nft-minting-machine:42 | A-RECORD | collection_name/oracle_nft recorded gap (no script datum) |
| CU-104-opshin-example-lp-minting-policy:41 | A-REDEEMER | redeemer relocation to datum declined (no datum schema) |
| CU-108-opshin-example-nft-minting-policy:41 | A-REDEEMER | redeemer (raw TxOutRef) unbound; datum use declined |
| CU-111-opshin-example-simple-script:9 | C | Script-tree parameter: six-constructor union payload unreadable (no schema module) |
| CU-113-opshin-example-wrapped-token:46 | C | three compile-time params: no type declaration, no schema module (payload-type blocker) |
| CU-115-teddyswap-uada:53 | A-RECORD | parameter_auth_nft_policy_id recorded (no literal, no datum record) |
| CU-123-plinth-template-auction:11 | A-RECORD | apMinBid consumed by no expressible leg; not relocated |
| CU-123-plinth-template-auction:20 | A-RECORD | apSeller/apCurrencySymbol/apTokenName recorded (no literal) |
| CU-123-plinth-template-auction:21 | A-DATUM | apEndTime relocated to datum as EndTime |
| CU-124-plinth-faucet-validator:52 | A-RECORD | accessTokenSymbol/faucetTokenSymbol 'remain compile-time lifted as in source' = source-posture note; artifact carries no param content (all legs REJECT) |
| CU-128-muesliswap-pool-contracts:64 | A-RECORD | PoolParams recorded (no literal; relocation set aside) |
| CU-129-muesliswap-myield-contracts:36 | A-RECORD | MintingParams relocation set aside (no datum; legs inexpressible) |
| CU-130-spectrum-finance-cardano-dex:50 | A-DATUM | PoolConfig maps to spent datum slot (no relocation needed) |
| CU-131-littercoin:44 | A-RECORD | OWNER_PKH const no spelling; relocation trust-model change |
| CU-132-cardano-options-catalyst-milestone:56 | A-RECORD | nft_policy_id/fee_config_nft/spend_hash recorded gap |
| CU-134-plutus-scaffold:39 | A-RECORD | password/hash param recorded (source datum PUnit) |
| CU-135-plutus-apps-use-case-auction:15 | A-DATUM | Owner/EndTime flattened into datum record |
| CU-136-plutus-apps-use-case-crowdfunding:10 | A-DATUM | Campaign relocated into decoded datum |
| CU-136-plutus-apps-use-case-crowdfunding:11 | A-DATUM | datum flattened to 4-field record (relocation corollary) |
| CU-137-plutus-apps-use-case-currency:41 | A-RECORD | OneShotCurrency declined+disclosed (no carrier of any kind) |
| CU-138-plutus-apps-use-case-escrow:10 | NOISE | net-acceptance summary; subject is acceptance relation |
| CU-138-plutus-apps-use-case-escrow:11 | A-DATUM | Deadline relocated from EscrowParams into datum |
| CU-141-plutus-apps-use-case-game:41 | A-RECORD | GameParam unused by source validation; address-param role noted |
| CU-142-plutus-apps-use-case-game-state-machine:54 | A-RECORD | GameParam not relocated; parameterizes script address only |
| CU-143-plutus-apps-use-case-governance:47 | A-RECORD | Params not relocated (datum carries State; no placeholder consts) |
| CU-144-plutus-apps-use-case-multisig:11 | C | multisig signatory list + count — set/list payload, no datum field spelling (dossier (c) exemplar) |
| CU-145-plutus-apps-use-case-multisig-state-mach:52 | C | mspSignatories/mspRequiredSigs — same set/list payload family |
| CU-147-plutus-apps-use-case-prism:37 | A-DATUM | ucAddress + credAuthority relocated into datum |
| CU-148-plutus-apps-use-case-pubkey:9 | A-DATUM | key hash travels in datum field Owner (CU-148 adabasic row is datum-home, unlike its cardalog sibling) |
| CU-149-plutus-apps-use-case-sealed-bid-auction:15 | A-DATUM | apOwner/apEndTime/apPayoutTime relocated into datum |
| CU-150-plutus-apps-use-case-stablecoin:41 | A-RECORD | oracle PaymentPubKey: no literal, no datum position |
| CU-150-plutus-apps-use-case-stablecoin:48 | A-RECORD | eight lifted Stablecoin params do not relocate |
| CU-152-plutus-apps-use-case-token-account:11 | A-RECORD | Account/AssetClass dead payload; 'instance configuration stays at script-compilation time' describes the SOURCE (mkTypedValidatorParam) — artifact carries no param content (REJECTs all spends); dossier files CU-152 under (c) via its cardalog bullet |
| CU-152-plutus-apps-use-case-token-account:15 | A-RECORD | zero USES/DIM skeleton note (parameter not relocated) |
| CU-153-plutus-apps-use-case-uniswap:51 | A-RECORD | usCoin/pool-state coin/tn: no datum position, no literal |
| CU-154-plutus-apps-use-case-vesting:10 | A-DATUM | signer leg + tranche dates spelled from relocated params |
| CU-154-plutus-apps-use-case-vesting:11 | A-DATUM | VestingParams relocated into decoded datum |
| CU-154-plutus-apps-use-case-vesting:14 | A-DATUM | USES VestingParamsV1 skeleton (relocation corollary) |
| CU-157-anastasia-yield-farming:47 | A-RECORD | batcherCS/batcherTN: per-instance parameterization DROPPED (recorded absence) |
| CU-159-cardano-open-oracle-protocol:37 | A-RECORD | trustedCs recorded (relocation moves trusted selection) |
| CU-160-wsc-programmable-token-proof-of-concept:46 | A-RECORD | globalCred/seizeCred recorded (relocation moves stake-validator selection) |
| CU-161-plinth-plutarch-comparison-smart-tokens-:52 | A-RECORD | protocolParamsCS/stakeCred recorded (rewarding endpoint reads no datum) |
| CU-162-plinth-plutarch-comparison-guardrail-pro:36 | A-RECORD | script-argument configuration recorded/refused (no USES/DIM; relocation disclosed-refused) |
| CU-165-plinth-plutarch-comparison-sundaeswap-nf:45 | A-RECORD | bootUtxo recorded (consumer in mint-arm gap) |
| CU-166-plinth-plutarch-comparison-certifying-vo:35 | A-RECORD | Expiration script argument recorded |
| CU-167-plinth-plutarch-comparison-voting-hot-co:37 | A-RECORD | NFT cs/tn not relocated (recovers no leg) |
| CU-169-marlowe-example-zero-coupon-bond:43 | C | Marlowe state datum shape (accounts/choices/values) — no stand-in record |
| CU-183-marlowe-example-zero-coupon-bond-variant:38 | C | Marlowe state + merkleized continuation (CU-142 precedent) |
| CU-203-nft-multisig:37 | A-RECORD | fixed ADMIN (identity) + interpolated BUYER/SELLER recorded; datum declined |
| CU-205-donation:12 | A-DATUM | AdminPkh relocation to datum (instance/trust-model change) |
| CU-207-gimbalabs-helios-faucet:14 | A-RECORD | const ByteArray literals no spelling; relocation declined |
| CU-210-helios-escrow:15 | A-RECORD | TREASURY_PKH hard-coded source constant; unexpressed |
| CU-212-pebble-two-party-escrow:12 | A-DATUM | buyer/seller/price relocated to datum |
| CU-212-pebble-two-party-escrow:13 | A-DATUM | relocated schema consequence (DIM rejects source-shaped deposits) |
| CU-213-cardano-masterpiece:51 | A-RECORD | stewardshipContractHash/genesisUtxo/bmpHeader 'recorded, not instantiated' |
| CU-214-reward-governance-votes:41 | A-DATUM | parameters moved to output-datum configuration |
| CU-226-bifrost-bridge:56 | A-RECORD | oracle_policy_id/config_nft_policy_id recorded (no datum decodes; params change policy) |
| CU-227-scalus-starter-hello-cardano:42 | A-RECORD | MintingConfig deployment-time param: relocation DECLINED (trust-model) — recorded home (the 'rendered as one instantiation' wording is CU-227's karda section, not adabasic) |
| CU-227-scalus-starter-hello-cardano:43 | A-RECORD | admin leg dropped (depends on relocated key) |
| CU-228-scalus-merkle-tree:41 | A-RECORD | caller-supplied root/element/proof recorded (relocation = trust-model change) |
| CU-229-scalus-merkle-patricia-forestry:40 | A-RECORD | caller parameters recorded (no placeholder alternative exists) |
| CU-232-purus-example-contracts:30 | A-DATUM | pinned signer key relocated to spent-output datum |
| CU-232-purus-example-contracts:34 | A-DATUM | datum introduced solely by the parameter relocation |
| CU-235-imperator-proof-of-concept-contracts:37 | A-DATUM | Beneficiary field carries the key hash (relocation pattern) |
| CU-235-imperator-proof-of-concept-contracts:40 | A-DATUM | identity travels in the datum (no literal fabricated) |

