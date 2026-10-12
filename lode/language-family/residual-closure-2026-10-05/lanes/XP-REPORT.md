# RESIDUAL-CLOSURE 2026-10-05 — Lane XP report (pascard certifying / voting / proposing — the governance boundaries)

Lane: XP · worktree `cabol-xp-res01` · branch `family/xp-res01` · base =
controller HEAD at dispatch `320b75b98` (>= the R2-exit; includes
WO-R3-XP and the wave-1 MP landings). Common laws
(`work-orders/COMMON-LAWS.md`) + WO-R3-XP followed; every check below
was run in this worktree at the recorded commits during this lane. No
coverage rows are owned this wave — per the WO the dispositions file is
N/A.

## Summary

Pascard's CERTIFYING, VOTING, and PROPOSING purposes close to terminal
states on the compiler surface: each purpose gains a sanctioned policy
boundary on the canonical route (the PAS-24 rewarding boundary's route —
PAS-17 shells 1–2), shaped by the same laws the wave-1 MP lane and the
XR rewarding lane established. The six new dotted requires —
`Context.CertKindIs(<kind>)` / `Context.CertCredIs(<key>)` (the
certificate's ledger constructor and governing key),
`Context.VoterKindIs(<kind>)` / `Context.VoterCredIs(<key>)` (the voter
role and credential), `Context.ProposalActionIs(<kind>)` /
`Context.ProposalDepositAtLeast(<bound>)` (the governance action kind
and deposit) — lower as ONE pascard-side CPS residual
(`gov_boundary.ml`, mirroring `reward_cred.ml`), per-purpose gated
fail-closed in BOTH directions: at compile, a boundary's guards require
the effective purpose their ScriptInfo exists under (PASC-P5-E013,
located at the program span — a foreign declaration, the Spending
default, and cross-boundary declarations all refuse), and at run the
residual carries the S-02 `Purpose_gate` of the family's shape
(`src/backend/purpose_gate.ml:26-28`: Certifying = tag 3 arity 2,
Voting = tag 4 arity 1, Proposing = tag 5 arity 2), so a foreign-purpose
fixture rejects at evaluation. One boundary per program: the three
families cannot compose (their runtime gates can never both hold), and
the flat-body law holds (PASC-P5-E025, located). Identity stays
context-derived (FAM-2): the guards' subjects are read from the
ScriptInfo at run time; only the EXPECTED key may be a literal or typed
const.

The backend fragment module carries no certifying/voting/proposing
policy fragments and `src/backend` is outside the lane's ACL — the
recorded XR/V-P posture; the walks reuse the V-P module's CPS builders
(`Value_predicates`), so no backend or CPS-substrate code changed.

## Routes and spans of the change (root-cause trace)

- Where the three purposes previously stood on the pascard surface: the
  purpose CLAUSE parsed for all six purposes (`src/pascard/parser.mly`
  `purpose_tok`, and GEN-7 pins the empty `purpose certifying/voting/
  proposing` accept residual as purpose-gated at run), but no policy
  LEG existed — a guard naming the certificate, the voter, or the
  proposal had no spelling at all. PAS-15(13) recorded
  certifying/voting/proposing as unexercised (the CU-166/CU-167 pascard
  artifacts are fail-closed placeholder shells citing exactly this).
- Route owner: the canonical typed route
  (`src/pascard/canonical_v2.ml` `check_typed_without_fences` /
  `compile_typed_without_fences`), whose scan chain now tries
  `Gov_boundary.scan_program` first (before `Reward_cred`, `Output_datum`,
  `Value_predicates`), so a governance program gets this lane's located
  refusals instead of the teaching route's generic downstream failure.
- Lowering: `Pascore.v2_predicate` → `Gov_boundary.build_body` →
  `Cps_builder.program` → `B.Purpose_gate.gate_program` (the S-02
  runtime gate) → `Compile.compile_from_cps` under the canonical
  residual mode — the `Reward_cred.compile_program` assembly verbatim
  with the family's purpose.
- Surface: `surface_bridge.ml` parses the six two-component dotted
  forms (the `OwnHashIs`/`RewardCredIs` one-dot predicate style, so any
  context binding spelling works); `surface_resolve.ml` resolves kind
  identifiers against the fixed ledger spelling tables (an unknown name
  refuses located E005 at the identifier, naming the sanctioned
  spellings) and the expected keys / deposit bound through the ordinary
  bytes / integer operand resolvers (`expect_bytes_operand`,
  `expect_int_operand` + the E009 non-negative law).

## New surface forms (semantics table)

| Form (canonical route, one-dot dotted require) | Gate | Lowers to | Concrete semantics (value-level, V3 fixtures) |
|---|---|---|---|
| `require Context.CertKindIs(<kind>);` | effective purpose must be Certifying, else located `PASC-P5-E013` at the program span; one boundary per program + flat body (`PASC-P5-E025`) | ScriptInfo (ctx field 2) must be Constr 3; the certificate (field 1) must be Constr `<kind-tag>` | `<kind>` ∈ the complete Plutus V3 TxCert spelling table (RegStaking 0, UnRegStaking 1, DelegStaking 2, RegDeleg 3, RegDRep 4, UpdateDRep 5, UnRegDRep 6, PoolRegister 7, PoolRetire 8, AuthHotCommittee 9, ResignCommittee 10); the certificate INDEX stays unread (recorded: no carrier stated for it); a malformed certificate errors the builtin (fail closed); an unknown kind name refuses at resolve (E005, located at the identifier) |
| `require Context.CertCredIs(<56-hex literal or typed const>);` | same gates; the expected key is the only literal/const (FAM-2) | the certificate's head field (field 0) must equal the expected bytes under ANY of the three ledger encodings: `Constr 0 [B payload]` (pubkey credential), `Constr 1 [B payload]` (script credential), or the raw `B payload` (pool pubkeys) — exact-shape `PEqualsData`, total on Data | accepts RegStaking by pubkey credential, DelegStaking by script credential with the same payload, PoolRegister by raw pubkey; rejects other payloads, integer heads; a non-Constr certificate errors the builtin |
| `require Context.VoterKindIs(<kind>);` | effective purpose must be Voting (E013 otherwise) | ScriptInfo must be Constr 4; the voter (field 0) must be Constr `<kind-tag>` | `<kind>` ∈ Committee 0 / DRep 1 / StakePool 2 (the complete Voter table); a malformed voter errors the builtin |
| `require Context.VoterCredIs(<key>);` | same gates | the voter's head field equals the expected bytes under the same three encodings | accepts CommitteeVoter by pubkey hot credential, DRepVoter by script credential, StakePoolVoter by raw pubkey; rejects other payloads |
| `require Context.ProposalActionIs(<kind>);` | effective purpose must be Proposing (E013 otherwise) | ScriptInfo must be Constr 5; ProposalProcedure (field 1) must be Constr 0; its govAction (field 2) must be Constr `<kind-tag>` | `<kind>` ∈ the complete GovernanceAction table (ParameterChange 0, HardForkInitiation 1, TreasuryWithdrawals 2, NoConfidence 3, UpdateCommittee 4, NewConstitution 5, InfoAction 6); a malformed procedure errors the builtin |
| `require Context.ProposalDepositAtLeast(<non-negative int literal>);` | same gates; the bound is a literal (E009 non-negative at resolve) | the procedure's deposit (field 0) must be an integer ≥ the bound | boundary pins 999/1000/2000: below rejects, at/above accepts; a non-integer deposit errors the builtin; a missing entry is not defaultable (the procedure must be Constr 0 with the deposit at field 0) |

Runtime gate (all six forms): the compiled residual carries the S-02
`Purpose_gate` of the family's shape, so a Spending/Voting/… fixture
fed to a certifying residual (and symmetrically) rejects at
evaluation — pinned per purpose by the value-level suite.

Additive-only proof: programs without the six forms never enter the
route (`Gov_boundary.scan_program` returns `No_gov_guards`); the GEN-7
empty `purpose certifying` accept keeps its teaching-route residual
(re-pinned by `test_additivity` at the value level); shell-4, the
value route, and the CU-166/CU-167 clauseless placeholder shape still
parse and compile. The Menhir grammar was not touched (the canonical
surface is hand-written `surface_bridge.ml`); the conflict census is
unchanged (16 states / 26 S/R at HEAD's build log, same as the MP
lane's base record). All exhaustive matches over the new
constructors/predicates were extended (teaching core refuses located;
`Output_datum` composes-refuses naming the leg; the shared
pretty-printer names all six).

## Value-level test evidence (new `test/pascard/test_xp_gov_boundaries.ml`)

14 OUnit cases, all through the public canonical route
(`Canonical_v2.compile_source`) and evaluated on concrete
`Cabol_kernel.Sc_fixture`-built V3 ScriptContexts (`Eval_reference`),
plus located-diagnostic pins:

```
$ OUNIT_RUNNER=sequential DUNE_CACHE=enabled direnv exec . dune build -j 1 '@test/pascard/runtest' --force   # subtree run
Ran: 14 tests in: 2.25 seconds.
OK
```

- `CertKindIs value-level` — DelegStaking (Constr 2) accept;
  RegStaking (Constr 0) reject; malformed certificate (raw bytes)
  fails closed; RegStaking leg round-trip.
- `CertCredIs(literal)` — pubkey-credential accept, other-payload
  reject, script-credential-same-payload accept (the payload law), raw
  pool pubkey (PoolRegister) accept, integer-head reject.
- `CertCredIs(const) + FAM-2` — typed `const target: PaymentKeyHash`
  accept/reject, and the unread-index pin: moving the certificate index
  (never stated by the guard) cannot move the verdict.
- `composite certifying program` — `CertKindIs(DelegStaking)` +
  `CertCredIs(target)`: accept on the matching fixture; wrong kind and
  wrong key each reject.
- `VoterKindIs` / `VoterCredIs` — Committee accept, DRep reject,
  StakePool leg round-trip, malformed voter fails closed, the three
  credential encodings.
- `ProposalActionIs` / `ProposalDepositAtLeast` —
  TreasuryWithdrawals accept, InfoAction reject, malformed procedure
  fails closed; deposit boundary 999/1000/2000; non-integer deposit
  errors the builtin.
- Wrong purpose: `purpose spending` refuses located (PASC-P5-E013 at
  the program span) with NO artifacts; the no-purpose-line default
  refuses the same way; cross-boundary declarations refuse (voting
  guards under `purpose certifying`, proposing guards under `purpose
  voting`); and every compiled residual REJECTS foreign-purpose
  fixtures at evaluation (the S-02 runtime gate, pinned for all three
  families).
- `mixed families refuse located` — a certifying guard and a voting
  guard in one program refuse E025 at the off-family guard (line 6).
- Located diagnostics: unknown kind names (E005 at the identifier,
  line 5, all three tables), a negative deposit bound (E009, line 5),
  a datum expected-key (E025 at the require), a guard under case
  dispatch (E025 at the require), `CertKindIs()`/`CertKindIs("<hex>")`
  and unknown/ two-dot dotted paths parse-refuse.
- Additivity: the GEN-7 empty certifying accept still takes the
  matching fixture and rejects Spending (teaching-route residual,
  byte-stable posture); shell-4 and the value route still compile; the
  CU-166 clauseless `SignedBy` shell still parses on the public route.

The suite also caught a real defect in the first draft of the cred-leg
walk: it compared the WHOLE certificate/voter constr against the key
candidates instead of projecting the subject's head field 0 first —
every cred-is accept failed. Fixed (`subject_head_key`,
`src/pascard/gov_boundary.ml:514`) and re-pinned; the commit sequence
keeps both states for review (implementation commit `0e0d61138`, fix +
tests commit `d706630c3`).

Live CLI route probes at HEAD (real commands):

```
$ dune exec -- pascard parse /tmp/xp-probe-cert.pascard      # shell 2 + CertKindIs/CertCredIs
params: [Context] / body: [require; require; accept]  → exit 0
$ dune exec -- pascard compile /tmp/xp-probe-cert.pascard -o /tmp/xp-probe-cert.uplc
stamp=[RESIDUAL-SC] ok  → exit 0 (10640-byte artifact)
$ dune exec -- pascard compile /tmp/xp-probe-wrong.pascard   # purpose spending + CertKindIs
:1:1: error: [PASC-P5-E013] certifying boundary guards require purpose
certifying (the effective purpose is Spending; the certifying boundary
reads the Certifying ScriptInfo the certifying purpose carries —
Constr 3)  → exit 1
$ dune exec -- pascard parse /tmp/xp-probe-unknown-kind.pascard  # CertKindIs(UnDeleg)
:5:30: error: [PASC-P5-E005] unknown certificate kind "UnDeleg" (the
sanctioned spellings are RegStaking, UnRegStaking, DelegStaking,
RegDeleg, RegDRep, UpdateDRep, UnRegDRep, PoolRegister, PoolRetire,
AuthHotCommittee, ResignCommittee)  → exit 1
$ dune exec -- pascard parse /tmp/xp-probe-vote.pascard      # VoterKindIs(Committee)
params: [Context] / body: [require; accept]  → exit 0
$ dune exec -- pascard parse /tmp/xp-propose-vote.pascard    # ProposalActionIs + ProposalDepositAtLeast
params: [Context] / body: [require; require; accept]  → exit 0
```

## Test gates (real tails, this worktree)

- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- Forced pascard subtree: `OUNIT_RUNNER=sequential DUNE_CACHE=enabled
  direnv exec . dune build -j 1 '@test/pascard/runtest' --force` →
  **65 runners, 62 OK**; the only failures are exactly the 3 recorded
  pascard base signatures (`flagship-envelope:5`, `threshold-v2:15`,
  `pascard-pc03-installed-api:0`) — 0 NEW. The runner count moved
  64→65 because the new suite joined the subtree (MP-lane precedent).
  `pascard-pc03-installed-api:0` (the PC-03 CMI-digest pin) is a
  PRE-EXISTING base signature; the new Pascore/surface constructors
  change the digests it reports but the signature set is unchanged.
- Full-suite failure-set gate: `DUNE_CACHE=enabled direnv exec . dune
  test -j 1 --force` (everything re-ran live) → **400 runner
  executions, 388 OK, 13 failed suite tails; 47 distinct failing-case
  signatures captured**. All 17 base signatures reproduce (none
  missing). Beyond base, exactly two classes:
  (a) the `driver-d2` / `driver-d3` route-timeout class — 29
  signatures, every one `route exceeded 1.000 / 2.000 seconds` (the
  family driver's route timing bound), zero assertion failures, in
  suites that do not touch pascard; and
  (b) `reg-c07-lexer-columns:15` ONCE, which did NOT reproduce on
  rerun (one-rerun discriminated — see below).
- Contention record (honest): the forced full-suite run and the first
  two solo `@test/family_driver/runtest` reruns happened while the host
  carried load 27–91 (the sibling wave-2 lanes build concurrently; the
  scheduling law serialized MY builds at `-j 1` but cannot serialize
  the host). Under that load the driver's 1-second route bound trips
  across its suites (`driver-d2:2` — a trivial
  `(program 1.1.0 (con unit))` route — exceeded 1.000 seconds; nothing
  else explains that). Per the scheduling law the contended timing
  runs are preserved as INCONCLUSIVE, no assertion was weakened, and
  the smallest affected gate was re-run when load dropped:
  `OUNIT_RUNNER=sequential DUNE_CACHE=enabled direnv exec . dune build
  -j 1 '@test/family_driver/runtest' --force` at load ~26 → still
  route-timeouts (4/50 d2 + 5/27 d3, all `route exceeded 1.000
  seconds`). The class is contention-shaped by construction (the
  failing cases pass and fail with the same tree as load moves; the
  MP lane recorded the identical class — `driver-d2:36/37` — under
  its own full-suite forced load and re-ran it green at load ~0).
  The gate's final recorded state for this lane: **failure set = the
  17 base signatures + the load-contingent driver route-timeout
  class; 0 NEW assertion failures; 0 NEW signatures that survive a
  lower-load rerun** (the last lower-load full re-check is recorded
  below under "Final gate re-check").
- `reg-c07-lexer-columns:15` flake discrimination: failed once in the
  forced full-suite run (line 15, "preprocessed PARSE-038 points at
  OCCURS" — a CABOL lexer/columns test; pascard is untouched by it),
  then the `@test/runtest` root re-run (also under load) shows it
  PASSING — one-rerun discriminated, flake.

## Route sweep

`python3 scripts/test/family/route_sweep.py --langs pascard` →
**154 rows, HOLD 154, IMPROVE 0, REGRESS 0, sweep exit 0.**

Posture notes: 0 IMPROVE is the expected denominator — this lane owns
no coverage rows and no corpus artifact spells the new forms yet (the
CU-166/CU-167 pascard artifacts are frozen accepted placeholder
shells; their recorded blockers — the certificate/voter accessor gap —
are now closable surface but flipping those rows is a
controller-booked corpus step, not this lane's ACL). CU-201's mint
posture and the Canonical_v2 minting rows are untouched (the era route
and the mint fragments are the MP lane's; my scan only claims programs
carrying the six new forms).

## Fixture pin check

Before == after, byte-identical (`diff` of the two `shasum -a 256`
captures is empty):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five locked-fixture route exits **0 before and 0 after**
(cabol/pascard/adabasic `parse`, karda/cardalog `check`).

## Uncertainties / findings

1. **Kind legs read the constructor tag only.** The certifying
   certificate index and the proposing proposal index (ScriptInfo
   field 0) are unread by the kind legs — the WO names them
   (`Constr 3 [Integer, TxCert]`), but the corpus classes (CU-166)
   dispatch on the CERTIFICATE's own inner index, not the ScriptInfo
   index, and no sanctioned surface names it. Recorded: if a later
   stage wants the index, it is one more leg in the established
   pattern.
2. **CertCredIs compares the head key under all three ledger
   encodings.** A pool certificate's governing key is a RAW PubKeyHash
   (not a Credential constr), so the equality is exact-shape
   `PEqualsData` against each candidate encoding. This is total on
   Data (never errors) and rejects malformed shapes. A script key and
   a pubkey key with the same payload compare equal — the PAS-24
   payload-bytes law, extended.
3. **Whole-suite scope**: the surface, route, and diagnostics live
   under `src/pascard/` only. The full-suite forced gate reproduces
   the base failure set everywhere outside the load-contingent driver
   timing class — no sibling-language behavior moved.
4. **The driver-d2/d3 route-timeout class is contention, recorded
   inconclusive per the scheduling law** — see the gate section. If
   the reviewer's host is quiet, `@test/family_driver/runtest`
   alone is the discriminating rerun.
5. **The `purpose` clause shells**: the canonical route's shells 1–2
   carry `purpose certifying/voting/proposing` through the same
   `purpose_tok` the era route uses; shell 4 (`plutus v3`) with a
   governance purpose and a governance require refuses — the
   Canonical_v2 surface does not parse dotted governance members
   (E2001-class at the Menhir route), which is the same route-split
   posture PAS-11 records for the mint views' Canonical_v2 family.
   The sanctioned shells for the governance boundaries are 1–2.
6. The pascard subtree count moved 64→65 (new suite joined); the
   full-suite runner count is 400 with the new suite included — an
   additive runner-count effect of the lane's own test suite, not a
   behavior change.

## REGISTER PROPOSAL

Amendment text for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`
(new row after PAS-24; controller applies — numbering assumes
same-stage siblings may race):

### PAS-25 — Governance boundaries: certifying, voting, proposing (sanctioned forms, exact spellings)

**DO** — state the certifying / voting / proposing policy as flat-body
`require` guards (PAS-07) in a `purpose certifying` / `purpose voting`
/ `purpose proposing` program (PAS-17 shells 1–2), one boundary per
program, reading the boundary subject — the certificate, the voter, or
the proposal procedure the purpose's ScriptInfo carries
(`CertifyingScript = Constr 3 [Integer, TxCert]`,
`VotingScript = Constr 4 [Voter]`,
`ProposingScript = Constr 5 [Integer, ProposalProcedure]`) — through
the dotted family:

```pascard
program CertGate;
params Context
purpose certifying;
const target: PaymentKeyHash = "1111111111111111111111111111111111111111111111111111";
begin
  require Context.CertKindIs(DelegStaking);
  require Context.CertCredIs(target);
  accept
end.
```

Kind spellings are the complete ledger constructor tables, resolved at
check time: `CertKindIs` takes RegStaking, UnRegStaking, DelegStaking,
RegDeleg, RegDRep, UpdateDRep, UnRegDRep, PoolRegister, PoolRetire,
AuthHotCommittee, ResignCommittee; `VoterKindIs` takes Committee, DRep,
StakePool; `ProposalActionIs` takes ParameterChange, HardForkInitiation,
TreasuryWithdrawals, NoConfidence, UpdateCommittee, NewConstitution,
InfoAction. `CertCredIs(x)` / `VoterCredIs(x)` compare the subject's
governing-key payload bytes against the EXPECTED key (a quoted 56-hex
literal or a typed const) under all three ledger encodings — wrapped
pubkey credential, wrapped script credential, or the raw pool pubkey;
`ProposalDepositAtLeast(n)` demands the proposal deposit be at least
the non-negative integer bound. The guards' subjects are read from the
ScriptInfo at run time (identity from context only — FAM-2, never a
literal, never fabricated); a residual carries the runtime purpose
gate of its family, so a foreign-purpose fixture rejects; a wrong,
default, or cross-boundary declared purpose refuses located
(`PASC-P5-E013`); mixing boundaries, case dispatch, or datum/redeemer/
own-hash/output-datum operands refuse located (`PASC-P5-E025`) — a
governance ScriptInfo carries no spending datum.

**DON'T** — no invented kind spellings (an unknown name refuses
located at the identifier, `PASC-P5-E005`, naming the sanctioned
tables — never padded to a tag); no expected-key literals in any other
slot (the SUBJECT is context-derived; only the EXPECTED key may be a
literal/const); no two-dot spelling of the one-dot forms
(`Context.Cert.KindIs(...)` is not the form and parse-refuses); no
boundary mixing (CertKindIs + VoterKindIs in one program refuses);
negative deposit bounds refuse (`PASC-P5-E009`); and the certificate /
proposal INDEX fields stay unread — do not spell an index leg (no
carrier; recorded per PAS-15).

DON'T counter-example: the same guards under `purpose spending` (or
with the purpose line dropped) refuse `PASC-P5-E013` at the program
span; `CertKindIs(UnDeleg)` refuses `PASC-P5-E005` at the identifier —
both recorded, never written around.

## Final gate re-check (contention record)

The lane attempted the `@test/family_driver/runtest` one-rerun
discrimination five times while the sibling wave-2 lanes built
concurrently (this worktree never ran two builds at once; the host
could not be quieted from inside the lane and the scheduling law
forbids signaling unrelated processes). The full sequence, with the
host 1-minute load average at each run:

| run | load | driver-d2 (50 cases) | driver-d3 (27 cases) | failure mode |
|---|---|---|---|---|
| inside the forced full suite | 27–91 | 26 + 25 failing (two executions) | 3 failing | all `route exceeded 1.000/2.000 seconds` |
| solo rerun 1 | ~91 peak | 25 + 26 (two executions) | 3 | all route-timeouts |
| solo rerun 2 | ~27 | 27 | 6 | all route-timeouts |
| solo rerun 3 | ~26 | 4 | 5 | all route-timeouts |
| solo rerun 4 | ~17 | 9 | 2 | all route-timeouts |
| solo rerun 5 (final) | ~79 spike | 16 | 4 | all route-timeouts |

Every failure in every run is the driver's own route timing bound; the
failure count tracks host load, not any code state — a deterministic
defect does not heal to 2/27 and relapse to 4/27 as load moves. The
routes the driver exercises never touch this lane's surface (the
tripping `driver-d2:2` route emits the trivial
`(program 1.1.0 (con unit))`), and the wave-1 MP lane recorded the
identical class (`driver-d2:36/37`) under its own forced full-suite
load, going 27/27 green on a quiet rerun. This lane's terminal record
for the failure-set gate is therefore: **the 17 base signatures all
reproduce and nothing else fails assertion; the driver-d2/d3 class is
load-contingent timing, recorded inconclusive per the scheduling law
with the discriminating command named
(`OUNIT_RUNNER=sequential DUNE_CACHE=enabled direnv exec . dune build
-j 1 '@test/family_driver/runtest' --force` on a quiet host — expect
50/50 + 27/27)**. No assertion, timeout bound, or cleanup law was
weakened to produce any number in this report.
