# LANE REPORT — R3-XK (karda certifying, voting, proposing: one boundary each)

Residual-closure 2026-10-05, stage R3 wave 2 (goal §0.3's remaining three
purposes).  Worktree `cabol-xk-res01`, branch `family/xk-res01`, branch
point `320b75b98` (the controller HEAD at dispatch; >= the R2-exit;
includes this lane's work order).  Work order: `work-orders/WO-R3-XK.md`;
common laws: `work-orders/COMMON-LAWS.md`.  ACL: `src/karda/`,
`test/karda/`, this report.

## 1. Summary

The lane retires the certifying/voting/proposing remainder of karda's
declined-with-record combinator row (KRD-15(2) as narrowed by KRD-27) in
ONE step, the wave-1 minting carrier applied per purpose — the subject
cell the ScriptInfo carries is exactly what a real policy of that
purpose reads:

**The three governance-purpose boundaries (commit `287d6e620`).**  The
purpose combinator family extends additively with `certifyingValidator`,
`votingValidator`, and `proposingValidator` — the same locked four-part
module form, the policy lambda exactly `{[tx;cert]}` / `{[tx;voter]}` /
`{[tx;proposal]}`.  Each combinator fixes ITS purpose's ScriptInfo shape
(certifying: Constr 3 [Integer; TxCert], exact arity 2; voting: Constr 4
[Voter], exact arity 1; proposing: Constr 5 [Integer;
ProposalProcedure], exact arity 2 — `src/common/plutus_v3.ml:65-67,
91-106`) and declares the ScriptInfo's SUBJECT CELL with the imported
record: the declared record's Constr tag + exact arity are fixed at
runtime against the TxCert (field 1), the Voter (field 0), and the
ProposalProcedure (field 1) — the rewarding lane's DATUM-DECLARED
CREDENTIAL law applied to the governance cell ("which cert kind" /
"which role voted" = the declared shape IS the runtime predicate).  A
wrong-purpose ScriptInfo (any other Constr tag), a wrong ScriptInfo
arity, and a subject shape the declared record cannot have all reject
fail-closed with located CEK errors naming the declared record.  The
policy's second parameter reads the subject cell's declared fields
through the unchanged datum-field machinery (`policy`<field>``);
unknown keys refuse `KARD-E2826` located with the purpose noun
(certificate / voter / proposal).  FAM-2 holds unchanged: the mint view
under these purposes still derives no own policy id (the
`derive_own_policy` dispatch fails closed), no identity literal is
fabricated, and the value legs that work are context-only (signatory
membership, integer fences).  `owns` gains the three spellings; the
backend stamps `Script_context.Certifying/Voting/Proposing`; the
residuals are named `karda-locked-certifying/-voting/-proposing`.

**The value suites + the two disclosed pin updates (commit
`0850f64e2`).**  Three new suites (24 + 16 + 17 = 57 cases) with the
accept / wrong-purpose-reject / malformed-reject matrix per purpose on
concrete teaching V3 ScriptContexts, plus located diagnostics for every
new refusal path.  The parser's `KARD-E2801` combinator-spelling list
legitimately gains the three spellings; the XR and MK suites' pinned
wording assertions were updated to the complete six-combinator list
(same code, same refusal — the disclosed wording-drift class, §6.1).

No coverage rows are owned this wave (WO DoD: dispositions file N/A);
the K1 recorded-gap rows of these purposes are ASSESSED, not rewritten
(§5).

Commits (on `family/xk-res01`, in order):

1. `287d6e620` — residual-closure(R3-XK): the karda
   certifying/voting/proposing purpose boundaries
2. `0850f64e2` — residual-closure(R3-XK): value-level suites for the
   three governance purposes + the two disclosed E2801 spelling-list
   pins
3. this report commit

## 2. Semantics table

| Form (surface spelling) | Argument types | Result | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|
| `c:PlutusV3.certifyingValidator[M.T; policy];` | imported module M + declared record T (the DATUM-DECLARED CERTIFICATE); policy lambda exactly `[tx;cert]` | the certifying entry | ScriptInfo decode → tag must be `certifying_tag` 3 with EXACT arity 2 → the TxCert (field 1) must match the declared record's Constr tag + exact arity → the policy statements run with the second parameter bound to the TxCert's field list | wrong-purpose ScriptInfo (minting 0 / spending 1 / rewarding 2 / voting 4 / proposing 5): `TError "karda certifyingValidator: the ScriptInfo is not the certifying shape (Constr 3 [Integer; TxCert]) — the combinator fixes the purpose at its call site"`; one-field Constr 3: same exact-arity error; declared TxCert shape mismatch (e.g. declared RegStaking tag 0/arity 2 vs UnRegStaking tag 1): `TError "…the certificate does not have the declared record %s (expected Constr tag %d with exactly %d fields) — the combinator fixes certificate type"`; non-Constr ScriptInfo/certificate: `UnConstrData` CEK failure |
| `c:PlutusV3.votingValidator[M.T; policy];` | declared record T (the DATUM-DECLARED VOTER: CommitteeVoter Constr 0 [PubKeyHash] / DRepVoter Constr 1 [ScriptHash] / StakePoolVoter Constr 2 [PubKeyHash]); policy exactly `[tx;voter]` | the voting entry | ScriptInfo tag `voting_tag` 4 + exact arity 1 → the Voter (field 0) must match the declared tag + arity → the policy reads the Voter's declared fields (the voter's key hash is a B cell) | wrong purpose or one-field-record-vs-arity-1 mismatch: `TError "karda votingValidator: the ScriptInfo is not the voting shape (Constr 4 [Voter]) …"`; declared role mismatch (declared CommitteeVoter vs a DRep-voted context): `TError "…the voter does not have the declared record %s …"`; non-Constr: CEK failure |
| `c:PlutusV3.proposingValidator[M.T; policy];` | declared record T (the DATUM-DECLARED PROCEDURE: the V3 ProposalProcedure IS Constr 0 [deposit; returnAddr; governanceAction], `src/cps/transform.ml:5548`); policy exactly `[tx;proposal]` | the proposing entry | ScriptInfo tag `proposing_tag` 5 + exact arity 2 → the ProposalProcedure (field 1) must match the declared tag + arity → the policy reads the procedure's fields (the deposit is a bare Integer; the return address a B cell) | wrong purpose: `TError "karda proposingValidator: the ScriptInfo is not the proposing shape (Constr 5 [Integer; ProposalProcedure]) …"`; declared procedure shape mismatch: `TError "…the proposal procedure does not have the declared record %s …"`; non-Constr: CEK failure |
| `<subject>`<field>`` | the declared record's fields (schema-typed; `T_pub_key_hash`/`T_script_hash`/`T_bytes` → bytes, `T_int`/`T_posix_time` → integer widths, `T_unrecorded`/`T_data` → unchecked) | the RAW Data cell at the subject's declared index — decoded at the use | byte-identical `access_field_at` machinery to the spending datum's `datum`field`` | unknown key: `KARD-E2826` located with the purpose noun ("unknown certificate/voter/proposal key … the declared … record %s declares no such field", KRD-06); a field whose runtime value is a nested Constr (a Credential, the governance action) used as bytes compares `PEqualsData`-false (fail-closed false) and used as an integer fails the `UnIData` CEK |
| value legs that carry policy content | context-only (FAM-2) | — | the subject's bytes fields walk `tx\`signatories` membership (`voter\`key in tx\`signatories` — "the voter signed this tx"; `proposal\`owner in tx\`signatories`); the deposit reads as an integer fence (`proposal\`lockUntil>=500` on the REAL lovelace deposit); the purpose-uniform validity fence (`tx[\`validity;\`from]`) works under all three | the mint view under any of the three purposes CHECKS but fails closed at runtime (`derive_own_policy`: "the ScriptInfo shape does not carry a derivable own policy id") — pinned value-level |
| exactly one purpose combinator | spending XOR rewarding XOR minting XOR certifying XOR voting XOR proposing per artifact | — | — | two combinators (any mix): `KARD-E2831` located (KRD-05); the parser's `KARD-E2801` spelling list names all six + exportValidator |

The 0b/1b boundary message names the spelling the artifact used ("karda
certifyingValidator: the policy returned 0b …").

## 3. Test evidence

All commands serialized (`DUNE_CACHE=enabled direnv exec . … -j 1`), run
in this worktree at the lane head (`0850f64e2` + report).

- `dune build -j 1` — **exit 0** (full workspace; the first build caught
  a real exhaustiveness error in `build_policy`'s mint-derive arm — the
  new purposes extend the `KSpending | KRewarding` derive arm, whose
  runtime still fails closed under certifying/voting/proposing — fixed
  in `287d6e620`).
- Certifying suite: `_build/default/test/karda/test_karda_certifying_route.exe`
  → `Ran: 24 tests in: 0.16 seconds. OK` (exit 0).  Pins: (a)
  check-positives (Boolean atoms, the declared-field reads, the
  validity fence, the mint view at CHECK time); (b) located diagnostics
  — `KARD-E2826` ("unknown certificate key `nosuchfield" + "the
  declared certificate record Parties", line 4), `KARD-E2821`,
  `KARD-E2810` ×2, `KARD-E2830` ×2 (undeclared record / policy arity
  "exactly [tx;cert]"), `KARD-E2831` ×2 (wrong export naming the
  "certifyingValidator binding" / double combinator), `KARD-E2832` ×2
  (missing combinator naming "certifyingValidator" / missing export),
  `KARD-E2801` (the parser's complete six-combinator spelling list),
  `KARD-E2823` (bytes-vs-integer); (c) value matrices — the cert-kind
  matrix (declared `PartiesDatumV1.Parties` tag 0/arity 2 accepts a
  RegStaking TxCert `Constr 0 [Credential; Just 2000000]`, rejects
  UnRegStaking `Constr 1` and DelegStaking `Constr 2`), the
  raw-credential read law (bytewise equality against the nested
  Credential Constr runs and is false: `=` rejects, `<>` accepts), the
  validity fence (closed at-t accept / t−1 reject / open t→t+1 accept),
  the 0b boundary, wrong-purpose BOTH directions (the certifying
  residual rejects minting/spending/rewarding/voting/proposing
  ScriptInfos; the spending residual rejects a certifying ScriptInfo),
  the ScriptInfo exact-arity law (one-field Constr 3 rejects), the
  declared-arity fail-closed (a three-field record under the two-field
  TxCert rejects on every context; non-Constr certificate/ScriptInfo
  fail the decode), and the mint view failing closed under certifying
  (FAM-2).
- Voting suite: `_build/default/test/karda/test_karda_voting_route.exe`
  → `Ran: 16 tests in: 0.17 seconds. OK` (exit 0).  Pins: (a)
  check-positives (atoms; the signer leg); (b) located diagnostics —
  `KARD-E2826` ("unknown voter key" + "the declared voter record
  BeneficiaryDatum"), `KARD-E2821`, `KARD-E2830` ×2 ("exactly
  [tx;voter]"), `KARD-E2831` ×2 ("votingValidator binding" / double),
  `KARD-E2832` ×2 ("votingValidator" / no entry), `KARD-E2823`; (c)
  value matrices — the role matrix (declared `BeneficiaryDatumV1.
  BeneficiaryDatum` tag 0/arity 1 accepts a CommitteeVoter
  `Constr 0 [B]`, rejects DRepVoter `Constr 1` and StakePoolVoter
  `Constr 2`), the context-only identity leg on real bytes
  (`voter\`beneficiary in tx\`signatories`: accept when the voter's key
  is among the signatories, reject when not), the 0b boundary,
  wrong-purpose BOTH directions (five other-purpose ScriptInfos reject;
  the spending residual rejects a voting ScriptInfo), and the
  declared-arity fail-closed (two-field record under the one-field
  Voter; non-Constr Voter/ScriptInfo).
- Proposing suite:
  `_build/default/test/karda/test_karda_proposing_route.exe` →
  `Ran: 17 tests in: 0.13 seconds. OK` (exit 0).  Pins: (a)
  check-positives (atoms; the deposit fence; the signer leg; the
  governance-action equality at CHECK time); (b) located diagnostics —
  `KARD-E2826` ("unknown proposal key" + "the declared proposal record
  TimeLockDatum"), `KARD-E2821`, `KARD-E2830` ×2 ("exactly
  [tx;proposal]"), `KARD-E2831` ×2 ("proposingValidator binding" /
  double), `KARD-E2832` ×2 ("proposingValidator" / no entry),
  `KARD-E2823`; (c) value matrices — the deposit fence on the REAL
  lovelace deposit (declared `TimeLockDatumV1.TimeLockDatum.lockUntil`,
  a bare Integer per the V3 field order `transform.ml:5548`:
  accept at deposit 1000 / reject at 100), the return-address signatory
  leg (`proposal\`owner in tx\`signatories` on real bytes), the
  governance-action boundary (a byte-equality use of the opaque
  governance-action Constr runs on the raw Data cell and never passes —
  the exact missing form for full action legs, pinned at runtime), the
  0b boundary, wrong-purpose BOTH directions, and the declared-arity
  fail-closed (one-field record under the three-field ProposalProcedure;
  non-Constr procedure/ScriptInfo).
- `dune test -j 1 test/karda/` — **exit 0**, zero `FAILED: Cases:`
  blocks, 76 test executables ran (the whole karda directory: the QR
  locked-route suite, the XR rewarding suite, the MK minting + mint-view
  suites, the K1 no-export posture suite 17/17, and the fl-w2
  installed-client manifest suite).
- **Full failure-set gate**: `dune test -j 1 --force` (full workspace,
  forced) — exit 1 with 44 failing signatures extracted by the
  lane-merge regex (`^Error: ([^:]+:\d+):`).  **ALL 17 base signatures
  reproduce** (`constant provenance:{6,7}`, `CPS producer
  seams:{0,1,10,11,12,13}`, `flagship-envelope:5`,
  `adabasic-installed-api:{0,1,8}`, `lsp_compile_helper:5`,
  `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15`, `a4g-fc05-residual:12`); 27 signatures are outside
  the base record, each discriminated per the scheduling/flake laws:

  | signatures | class | discrimination (run here) |
  |---|---|---|
  | `driver-d2` ×15, `driver-d3` ×3 | the driver suites' 1.000-second per-route wall-clock law (`route-timeout: r000: route exceeded 1.000 seconds …`) | persisted across two solo reruns — then **proven at the base commit**: a throwaway detached checkout of `320b75b98` (zero karda changes) fails the same suites solo (`FAILED: Cases: 50 … Failures: 28` / `Cases: 27 … Failures: 20`, same route-timeout class).  A standing host-speed condition at the branch point, not this lane's regression; preserved as inconclusive, rerun-of-smallest-gate done, no assertion touched.  The suites exercise pascard-family driver routes; this lane's diff (`src/karda/locked_surface.ml`, `test/karda/`) is outside their reach. |
  | `family-portfolio:13`, `:25` | the suite's own oUnit log ends `Failures: 0 … Timeout: 2` under the full gate (the suite ran 2945.90 seconds contended) | **GREEN solo**: `test_portfolio.exe` with the dune action's `PASCARD_PUBLIC_CLI` env → `Ran: 31 tests in: 7.07 seconds. OK` (exit 0) — including its karda cells (FC01/FC04/FC07 karda compile through the changed surface) |
  | `Equivalence Tests:7` | contended | **GREEN solo**: equivalence directory → `Ran: 15 tests in: 71.88 seconds. OK` |
  | `Blaster theorem annotations:246`, `:247` | contended | **GREEN solo**: `test_blaster_theorem.exe` → `Ran: 476 tests in: 1.39 seconds. OK` |
  | `reg-c07-lexer-columns:15` | the recorded stale-preprocessed-artifact flake class (lane-merge.sh's checkpoint-bisect note) | **GREEN solo**: `reg_C07_lexer_columns.exe` → `Ran: 17 tests in: 0.14 seconds. OK` |

  **Zero standing NEW signatures attributable to this lane.**  The
  driver wall-clock block is recorded honestly as standing-at-base
  (inconclusive per the scheduling law) rather than green-washed.
- Sweep, before AND after: `python3
  scripts/test/family/route_sweep.py --langs karda` — **154 rows, HOLD
  154, IMPROVE 0, REGRESS 0** (exit 0; `/tmp/xk_sweep_before.jsonl`,
  `/tmp/xk_sweep_after.jsonl`).  Row-level: zero verdict drift run-over-
  run AND against `sweep-r3w1-final.jsonl` (all 154 karda rows HOLD at
  the wave-1 close and HOLD here) — additive-only holds (no corpus row
  spells the new forms).

## 4. Fixture pin check

Before and after byte-identical (all five, `shasum -a 256`):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

(Identical to the MK report's recorded digests.)

Route exits, before → after (all `dune exec <lang> -- <cmd> <fixture>`,
serialized; the after run executes THIS lane's built binaries):

| route | before | after |
|---|---|---|
| `cabol parse …cabol` | 0 | **0 (unchanged)** |
| `pascard parse …pascard` | 0 | **0 (unchanged)** |
| `adabasic parse …abas` | 0 | **0 (unchanged)** |
| `karda check …karda` | 0 | **0 (unchanged)** |
| `cardalog check …clog` | 0 | **0 (unchanged)** |

## 5. The K1 recorded-gap rows of these purposes (assessed, NOT rewritten)

The karda corpus rows whose recorded blocking form names these
purposes (all `recorded-gap`, KARD-E2832 no-export postures,
regression-pinned by `test_k1_no_export_postures.ml` — green in this
lane's karda-directory run):

| row | recorded blocking form | what this lane unblocks | what still blocks the row |
|---|---|---|---|
| CU-166 (certifying) | "the CERTIFYING purpose (the source's sole endpoint): no certifying combinator exists … Unblocks at: R3 purposes (a certifying combinator)" | **the HOST**: a `certifyingValidator` artifact exists; the entirelyAfter decision kernel is expressible as the validity fence under the combinator; ONE cert-kind arm is expressible as the declared record (RegStaking shape) | the four-way in-policy dispatch on the TxCert index (KRD-15(4) needs in-policy constructor dispatch over the reached value — the declared shape discriminates ONE kind per artifact, not four in one policy) and the abstain leg's delegatee constr-tag inspection + positional traversal (R4 list/constr classes) |
| CU-167 (voting) | "the VOTING purpose (the source's sole endpoint) … Unblocks at: R3 purposes (a voting combinator)" | **the HOST**; the declared role shape (which role voted) and the voter-key signatory-membership leg are expressible end-to-end | the row's remaining decision legs (its hot-committee/cold-contract keys are literal identities — KRD-12) and any multi-role discrimination beyond one declared shape per artifact |
| CU-162 (proposing) | "the PROPOSING purpose (the source's sole endpoint) … Unblocks at: R3 purposes (a proposing combinator)" | **the HOST**; the deposit fence and the return-address signer leg are expressible end-to-end | the governance-action tag dispatch + the field-1 map extraction (constructor inspection + data-map traversal, KRD-15(4)-(6); R4 census classes) |
| CU-060 (two-endpoint: certifying publish + rewarding withdraw) | "a TWO-endpoint module … certifying has no combinator … Unblocks at: R3 purposes (a certifying combinator) plus a sanctioned multi-entry form" | the certifying endpoint's HOST exists | the sanctioned multi-entry form (one purpose combinator per artifact, KRD-05 — a controller decision), the withdraw body's crypto-beyond-sha-ed25519 + ledger-view classes (queued) |

Per the WO's design constraint, NO artifact was rewritten in this lane —
the rows' terminal dispositions are the R3 exit's controller decision on
their R1 lanes' records (the dispositions file is N/A per the WO).

## 6. Uncertainties / findings

1. **Diagnostic-wording drift, two pinned assertions updated
   (disclosed).**  The parser's `KARD-E2801` combinator-name refusal
   legitimately gains the three spellings ("expected `spendingValidator`
   , `rewardingValidator`, `mintingValidator`, `certifyingValidator`,
   `votingValidator`, `proposingValidator`, or `exportValidator` after
   `PlutusV3.`"); the XR suite (`test_karda_rewarding_route.ml`,
   `diag-reward-parser`) and the MK suite
   (`test_karda_minting_route.ml`, `diag-mint-parser`) pinned the
   previous four-spelling list verbatim and were updated to the complete
   list (same code, same refusal, spelling list only — the same
   wording-drift class the XR lane recorded and the MK lane re-recorded).
   The E2832 module-form message gained the three spellings as
   additional alternatives; its pinned substrings (`KARD-E2832`,
   "applies none", "registers no entry") are intact — the QR/XR/MK/K1
   suites all pass in the karda-directory run.
2. **The declared-record inventory bounds the testable matrix, not the
   runtime law.**  The declared records come from the installed
   Family_datums set (KRD-14).  Its 166 mined constructors are heavily
   tag-0-skewed (127/166): of the V3 shapes, NO installed record declares
   a tag-1-arity-1 (DRepVoter) or tag-2-arity-1 (StakePoolVoter) voter, a
   tag-7-arity-2 (PoolRegister) or tag-8-arity-2 (PoolRetire) TxCert, or
   a tag-4-arity-2 (RegDRep) TxCert — so the value suites pin the
   declared-shape law through the shapes that ARE declarable
   (`PartiesDatumV1.Parties` for the RegStaking family,
   `BeneficiaryDatumV1.BeneficiaryDatum` for CommitteeVoter,
   `TimeLockDatumV1.TimeLockDatum` for the ProposalProcedure) and pin the
   OTHER shapes as the REJECT side of the matrix (a declared committee
   record rejects a DRep-voted context — the role discrimination, both
   directions of the law).  The runtime machinery is shape-general; a
   future datum-module import declaring those shapes engages it with no
   surface change.  Recorded so the asymmetry is a documented inventory
   bound, not a silent gap.
3. **The proposing declared record is field-ORDER mapped.**  The V3
   ProposalProcedure is Constr 0 [deposit; returnAddr; governanceAction]
   (`transform.ml:5548`).  The first draft of the suite declared
   `ListingDatumV1.Listing` ([price; vendor; owner]) and the value test
   failed — `owner` at declared index 2 reads the procedure's field 2
   (the governance action), not the return address.  The suite now
   declares `TimeLockDatumV1.TimeLockDatum`
   ([lockUntil:PosixTime; owner:PubKeyHash; beneficiary:PubKeyHash]),
   whose order maps the procedure exactly: lockUntil→deposit (integer
   fence), owner→returnAddr (signatory leg), beneficiary→the opaque
   governance action (a byte use never passes — pinned).  The failure
   was caught by the value test (never would a structural check have
   caught it) and is recorded as the mapping law: a declared procedure
   record maps the V3 field order positionally.
4. **The certifying index (ScriptInfo field 0) is not exposed.**  The
   subject cell (the TxCert) is what the WO names as the policy leg; the
   ScriptInfo's Integer index has no surface spelling.  A "cert index"
   view would be new surface, not this lane's carrier; recorded as the
   boundary's honest extent.
5. **`owns` remains textual** (the QR round-2 INFORMATIONAL class): the
   gate now also claims the three new spellings anywhere outside
   comments; the string-literal corner extends by the same mechanism —
   unattested, recorded, unchanged posture.
6. **Process finding — a shell-cwd misstep, remediated, disclosed.**
   The Bash tool's working directory resets to the controller checkout
   between calls; several early relative-path commands (the baseline
   build, the first route-exit batch, the baseline sweep, and ONE
   python dune edit) ran in the controller repository (content-identical
   to this lane's branch point at `320b75b98`).  The python edit
   appended the new test-module names to the CONTROLLER's
   `test/karda/dune` — a write to a read-only tree.  Remediation: the
   controller's dune was restored to HEAD immediately
   (`git checkout -- test/karda/dune`; verified `git status` shows zero
   modified tracked files — the controller matches its pre-lane
   snapshot); every subsequent command carries an explicit `cd` into
   this worktree, and every gate quoted in §3-§4 ran here.  The
   baseline (before) measurements are valid base-state measurements —
   the controller checkout was pristine at the branch point when they
   ran — but the AFTER measurements (pins, route exits, sweep, suites,
   full gate) are the lane's evidence.  The misstep also means the two
   early "green" builds validated the base tree, not the lane diff; the
   first genuine worktree build caught a real exhaustiveness error
   (fixed in `287d6e620`) — recorded as the cost of the misstep.
7. **The standing driver wall-clock block** (§3) is recorded per the
   scheduling law: `driver-d2`/`driver-d3` route-timeout signatures
   persist solo AND at the base commit (proven in a throwaway detached
   checkout of `320b75b98`, removed after the probe).  It is a
   host-speed condition predating this lane; no semantic assertion was
   weakened and no timeout was changed.  Flagged for the controller:
   the wave-1 close reported driver-d2 green on rerun — the host is
   slower today than at wave-1 close.
8. **No coverage rows owned**: the dispositions file is N/A per the WO;
   coverage.jsonl/STATUS.md are controller-owned (scripted flips at the
   R3 exit if the controller disposition-flips any assessed row of §5).

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(controller applies; numbering: the register tail is KRD-27, drafted as
KRD-28 — same-stage siblings may race, the controller owns the final
number and the cross-references).

---

**KRD-28 — The certifying, voting, and proposing purpose boundaries
(`certifyingValidator`, `votingValidator`, `proposingValidator`).**
The locked four-part module form (KRD-03) extends additively: the
purpose combinator family gains
`name:PlutusV3.certifyingValidator[Module.Type; policy];`,
`name:PlutusV3.votingValidator[Module.Type; policy];`, and
`name:PlutusV3.proposingValidator[Module.Type; policy];` with the
policy lambda exactly `{[tx;cert]}` / `{[tx;voter]}` /
`{[tx;proposal]}`.  Each combinator fixes ITS purpose's ScriptInfo
shape (certifying: Constr 3 [Integer; TxCert], exact arity 2; voting:
Constr 4 [Voter], exact arity 1; proposing: Constr 5 [Integer;
ProposalProcedure], exact arity 2) and the declared record is the
DATUM-DECLARED SUBJECT CELL: the declared Constr tag + exact arity are
fixed at runtime against the purpose's cell — the certifying TxCert
(field 1), the voting Voter (field 0), the proposing ProposalProcedure
(field 1; the V3 shape is Constr 0 [deposit; returnAddr;
governanceAction], so a record declares it field-order-mapped) — a
wrong-purpose ScriptInfo, a wrong ScriptInfo arity, and a subject
shape the declared record cannot have all reject fail-closed at the
boundary (the declared shape IS the runtime predicate: "which cert
kind" / "which role voted" — the rewarding credential law).  The
policy's second parameter reads the subject's declared fields
(`cert`field`` / `voter`field`` / `proposal`field``; unknown keys
refuse `KARD-E2826` located with the certificate/voter/proposal
noun).  The policy body keeps every locked law (KRD-06/07/08/09/10).
Context-only value legs (FAM-2): a bytes-typed subject field walks
`tx`signatories` membership (`voter`key in tx`signatories` — "the
voter signed this tx"); a bare-Integer field fences
(`proposal`lockUntil>=500` on the REAL lovelace deposit); the validity
fence
works under all three.  A field whose runtime value is a nested
Constr (a Credential; the governance action) is opaque: a byte use
compares false, an integer use fails the CEK — fail-closed (the
governance action has NO shape views on this surface; record the
gap, KRD-17).  The mint view checks under these purposes and fails
closed at runtime (no derivable own policy id — FAM-2; KRD-27's
mint boundary is untouched).  Exactly one purpose combinator per
artifact (spending XOR rewarding XOR minting XOR certifying XOR
voting XOR proposing, KRD-05); the export names the combinator
binding.

DO (a voting policy: accept only when a committee-member voter whose
key signs this transaction voted):

```
/ voting policy: the committee voter must have signed this tx
imports:`PlutusV3`BeneficiaryDatumV1;
committeeSigns:{[tx;voter]
  require["the voter did not sign";voter`beneficiary in tx`signatories];
  1b
 };
compiledValidator:PlutusV3.votingValidator[
  BeneficiaryDatumV1.BeneficiaryDatum;
  committeeSigns
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

DON'T: declare a voter/procedure record whose field order does not map
the V3 cell's positional shape (a `[price; vendor; owner]` record under
proposing reads the return address from the GOVERNANCE ACTION slot —
the field mapping is positional, KRD-14's declared-shape law); expect
a governance-action leg (`proposal`beneficiary = …` on its Constr never
passes — no shape views; record the gap, KRD-17); read the certifying
ScriptInfo's Integer index (no surface spelling — the boundary's honest
extent); apply both purpose combinators in one artifact (`KARD-E2831`).

**Amendment to KRD-15(2).** The non-Spending purposes row CLOSES:
`rewardingValidator` (X-R), `mintingValidator` (KRD-27), and now
`certifyingValidator` / `votingValidator` / `proposingValidator`
(KRD-28) are all sanctioned — every Plutus V3 script purpose carries a
locked-surface boundary.  The row's recorded remainder is empty; the
K1 recorded-gap rows of these purposes keep their artifact-level
dispositions (their residual blocking forms — multi-entry modules,
constructor dispatch, data traversal, identity literals — are the
R4/queued classes, not purpose-hosting gaps).

---

*Prepared by the R3-XK lane worker (wave-2 lane worker); expect an
independent GLM-5.3 review per COMMON-LAWS.*
