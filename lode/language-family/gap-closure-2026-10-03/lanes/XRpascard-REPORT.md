# XR-pascard lane report — the pascard rewarding boundary (reward first)

Lane XR-pascard (W3, P3). Worktree
`/Users/angerman/Projects/zw3rk/cabol-xr-pascard-gap01`, branch
`family/xr-pascard-gap01` (branch point = post-QR-final `2dd36f6f8`).
Work order: `work-orders/WO-XR-pascard.md`; laws:
`work-orders/COMMON-LAWS.md`. All runs serialized (`-j 1`,
`DUNE_CACHE=enabled`, direnv) on this worktree.

## 1. Summary

Pascard now has a sanctioned **rewarding** boundary: the PAS-15(13) row is
flipped for `rewarding` (certifying / voting / proposing stay closed). A
`purpose rewarding` program (PAS-17 shell 2, the GEN-7 carrier) can state
policy over the reward recipient — the stake credential the Rewarding
ScriptInfo carries (`RewardingScript = Constr 2 [Credential]`,
`src/cps/transform.ml:5383` "Bind CURRENT-STAKE-CRED"), i.e. the
withdrawals view — through four flat-body `require` guards and one typed
bytes read on the canonical route:

- `Context.RewardCred` — the stake credential's payload bytes, read from
  the context only (FAM-2), usable as a bytes operand;
- `require Context.RewardCredIs(<credential operand>);` — bytewise
  equality (literal, declared const, or the `RewardCred` read);
- `require Context.RewardCredIsPubKey();` — the credential is the PubKey
  (stake-key) variant, fail-closed on a Script credential;
- `require Context.Tx.WithdrawsFrom(<credential operand>);` — the tx's
  withdrawals map (`TxInfo` field 6, `Map StakingCredential Lovelace`)
  carries an entry for the credential;
- `require Context.Tx.WithdrawsAtLeast(<credential operand>, <int>);` —
  that entry's withdrawn lovelace is at least the bound (the value-probe
  reuse for the staking-side quantity).

Files touched (all in-ACL): `src/pascard/{pascore,surface_ast}.ml(+.mli)`,
`surface_bridge.ml`, `surface_resolve.ml`, `canonical_v2.ml`,
`value_predicates.ml`, `v2_teaching.ml`, `v2_teaching_core.ml`,
`output_datum.ml`, `datum_bound_core.ml`, **new `src/pascard/reward_cred.ml`**
(the pascard-side CPS route, mirroring `validity_upper.ml`),
`src/pascard/dune`, `test/pascard/test_xr_rewarding.ml` (+dune stanza),
and two `Bytes_reward_cred` arms in `test/pascard/test_scalar_pkh_const.ml`
(teaching-atom pin, pattern-following, assertions untouched).
`src/pascard/parser.mly` and `lexer.mll` are **byte-untouched**
(`git diff 2dd36f6f8..HEAD` over them is empty) — the Menhir conflict
baseline is preserved by construction; the new spellings live in the
canonical route's hand parser.

Commits (in order):

1. `4c5b5ba53` — gap-closure(xr): pascard rewarding boundary — RewardCred
   read, RewardCredIs, RewardCredIsPubKey, WithdrawsFrom, WithdrawsAtLeast
2. `05d44711e` — gap-closure(xr): rewarding-boundary lane tests —
   value-level accept/reject, wrong-purpose gates, located diagnostics,
   additivity

**Second mission item (minting):** the WO scopes the second item to "add
only what your style guide's register names as missing, per the census".
The pascard register names no missing minting form: the FC04 idiom is
sanctioned (PAS-11 DO: `AuthoritySpent` + `MintsExactlyOne`), and M-P
added the mint quantity probes (`MintsAssetAtLeast`). This lane therefore
ships the rewarding half only — a deliberate, WO-conformant scope
decision, recorded here rather than guessed at.

## 2. Semantics table

All forms are Rewarding-purpose-only; the lowering is one pascard-side
CPS residual per program (`reward_cred.ml`), flat-body only. Ground
shapes: ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo];
ScriptInfo (Rewarding) = Constr 2 [Credential]; Credential = Constr 0
[PubKeyHash] | Constr 1 [ScriptHash]; TxInfo field 6 (wdrl) = Map
StakingCredential Lovelace; StakingCredential = Constr 0 [Credential]
(base) | Constr 1 [pointer].

| # | Surface spelling | Argument types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|---|
| F1 | `Context.RewardCred` | — (bytes read) | bytes operand | ScriptInfo decoded Constr 2 → field 0 → credential Constr tag 0/1 → field 0 → `UnBData`; decoded once per program when any guard consumes it | wrong ScriptInfo/credential tags or arity reject located at run time; identity is context-derived, never a literal |
| F2 | `Context.RewardCredIs(x)` | x: bytes operand (quoted 56-hex literal, typed `const`, or F1) | guard | `PEqualsByteString` of the F1 payload against the resolved operand; accept iff equal | wrong credential payload rejects; Script vs PubKey variants compare by payload bytes (rewards can target either) |
| F3 | `Context.RewardCredIsPubKey()` | — (no operand; `()` is part of the form, `MintsExactlyOne()` precedent) | guard | `PEqualsInteger` of the credential tag against 0 | a Script (stake-script) credential rejects; any other tag rejects |
| F4 | `Context.Tx.WithdrawsFrom(x)` | x: bytes operand (as F2, or F1 — the FAM-2 form) | guard | `UnMapData` walk of TxInfo field 6; entry key StakingCredential Constr 0 → inner Credential payload bytes compared to x; pointer keys (Constr 1) can never match and are skipped | absent entry rejects; a DUPLICATE matching entry rejects (the value-lane map law — malformed, never merged); wrong tags reject; non-map errors the builtin |
| F5 | `Context.Tx.WithdrawsAtLeast(x, n)` | x: bytes operand; n: non-negative integer literal (literal arith folds at resolve, M-P) | guard | F4's walk carrying the matched entry's `UnIData` lovelace; at map end `n ≤ lovelace` gates the accept | below minimum rejects; missing entry = quantity 0 rejects; a negative literal is refused at resolve (E009); duplicate matching entry rejects |

Route laws (all located, fail-closed):

- **Purpose:** the effective purpose must be Rewarding (source-wins,
  DEF-H-07); anything else refuses `PASC-P5-E013` at check/compile with
  the effective purpose named — including the Spending DEFAULT, so a
  guard program with no purpose clause never compiles into a residual
  its runtime gate can never satisfy. The compiled residual additionally
  carries the runtime S-02 purpose gate (`B.Purpose_gate`, Rewarding
  shape tag 2 arity 1), so a Spending fixture fed to a rewarding residual
  rejects at evaluation.
- **Flat body:** guards lower as one residual; a guard under `case`
  dispatch, or composed with legacy/value/fence legs, refuses
  `PASC-P5-E025` (composition is the S-C lane seam).
- **No datum:** a `Datum.<field>` credential/minimum operand refuses
  E025 at check time — the Rewarding ScriptInfo carries no spending
  datum, so the read could only fail; the refusal is the honest posture,
  never a silent default (see §6).
- **Unsupported operands:** redeemer reads refuse `PASC-P5-E022` located
  AT THE READ's index span (the R-P posture); own-hash and output-datum
  reads refuse with their recorded postures.

## 3. Test evidence

`test/pascard/test_xr_rewarding.ml` — 13 OUnit cases, sequential stanza,
all through the shipped canonical route (`Canonical_v2.compile_source`)
on concrete V3 ScriptContext fixtures (a REWARDING ScriptContext with a
withdrawals map built by TxInfo surgery, the test_gen7 technique):

```
DUNE_CACHE=enabled direnv exec . dune exec -j 1 test/pascard/test_xr_rewarding.exe
Ran: 13 tests in: 0.24 seconds.
OK
```

Coverage: RewardCredIs value-level accept/reject (literal + const + the
self-equality FAM-2 form + payload-compare across credential variants);
RewardCredIsPubKey (stake-script rejects); WithdrawsFrom (present /
absent / empty map / pointer-credential no-match / duplicate-rejects);
WithdrawsAtLeast (999/1000/2000 boundary, missing-entry-is-zero); the
composite guard program; wrong purpose at compile (declared spending AND
the spending default → E013, no artifacts) and at evaluation (a Spending
fixture and a Minting-shaped ScriptInfo fed to the rewarding residual
reject through the runtime gate); located diagnostics (E025 under case,
E025 no-datum operand, E022 redeemer operand at its index span, E005
int-slot and digest-slot refusals, E009 negative minimum, malformed
`RewardCredIsPubKey(x)` / bare `RewardCredIs` parse-refused); additivity
(the GEN-7 empty `purpose rewarding` accept keeps its teaching residual
and its accept/reject matrix; shell-4 keeps the legacy public route; a
V-P value-predicate program keeps its route and purpose gate).

**Build** — `DUNE_CACHE=enabled direnv exec . dune build -j 1` → green.

**Language test dir** — `DUNE_CACHE=enabled direnv exec . dune test -j 1
test/pascard/` → exactly the three recorded signatures
`flagship-envelope:5`, `threshold-v2:15`,
`pascard-pc03-installed-api:0`; nothing else.

**Full suite** — `DUNE_CACHE=enabled direnv exec . dune test -j 1`
(fresh `oUnit` logs deleted first) → failing runners: constant
provenance:6/7, CPS producer seams:0/1/10/11/12/13, flagship-envelope:5,
threshold-v2:15, test_blaster_theorem_keywords:2,
pascard-pc03-installed-api:0, a4g-fc05-residual:12. The first ten are the
recorded base signatures (QR report §3). The two honest notes:

- `pascard-pc03-installed-api:0` is the **documented CMI-digest class**:
  this lane changed `pascore.mli`/`surface_ast.mli`, so the approved
  PC-03 pin mismatches. Same posture as R-P/V-P/QR recorded: the pin is
  not touched in-lane; the controller re-pins at merge. I verified it
  PASSES at the base commit (exit 0), so the lane is the cause, of the
  documented, expected kind.
- `a4g-fc05-residual:12` (an **AdaBasic** runner, `test/adabasic/`,
  outside this lane's ACL) fails deterministically here. I verified it
  fails **identically at the base commit** `2dd36f6f8` (throwaway
  worktree at the branch point, `dune exec -j 1
  test/adabasic/test_a4g_fc05_residual.exe` → exit 1, same
  `:12:source map references` case) — it is pre-existing on this branch
  point, not a lane regression. (The QR report recorded it passing on the
  QR tree; this branch point behaves differently — recorded here so the
  controller knows.) Zero new failing signatures.

**Route sweep** — `python3 scripts/test/family/route_sweep.py --langs
pascard --out /tmp/xr_route_sweep_pascard.jsonl`:

```
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  pascard   HOLD 154  IMPROVE   0  REGRESS   0
```

exit 0, and a per-row diff against
`lode/language-family/gap-closure-2026-10-03/sweep-qr-final-reverification.jsonl`
(154 pascard rows): **154/154 verdict HOLD and exit-stable, 0 verdict
changes, 0 regressions, 0 new/missing rows** — the QR banked surface is
byte-stable through the new scan.

**Codegen impact:** the WO does not flag codegen impact, so the
`make test-golden-uplc` / `make compile-examples` extra gates were not
required; the existing golden/envelope tests inside `dune test -j 1`
(flagship-envelope, threshold-v2, a4g) exercised the compiled-output
paths, and the sweep's 154-HOLD is the route-level codegen-stability
evidence.

## 4. Fixture pin check

Five locked fixtures, sha256 before (= branch point) and after (= branch
head) — identical:

| fixture | sha256 (before = after) |
|---|---|
| `family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` |
| `family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` (matches plan §5's `3a8ae2ce…`) |
| `family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |

Route exits (before → after; measured at the base commit and at this
head, identical):

| route | before | after | note |
|---|---|---|---|
| `cabol parse …cabol` | 0 | 0 | COMMON-LAWS' "exit 1 expected" note predates the route-landing merges; at this post-QR-final branch point all five locked fixtures parse/check clean (the QR-final state), and they stay that way |
| `pascard parse …pascard` | 0 (`name: FamilyVestingClaim / params: [ctx] / body: [require-cardano; require-cardano; accept]`) | 0, same output | unchanged ✓ |
| `adabasic parse …abas` | 0 | 0 | unchanged ✓ |
| `karda check …karda` | 0 (`ok: …`) | 0 | unchanged ✓ |
| `cardalog check …clog` | 0 (locked manifest v1) | 0 | unchanged ✓ |

(The COMMON-LAWS fixture block's "exit 1 expected" reflects the
pre-route-landing baseline recorded in HARNESS.md; the binding law is
before == after, which holds byte-for-byte.)

## 5. GAP-class retirement claim

Retires the **rewarding half** of GAP-ANALYSIS-2026-10-02 §1's
"withdrawals/rewarding views" class (the census's 224 limitation-bullet
hits): every oracle-reward / staking row's *rewarding* leg is now
translatable as a sanctioned pascard policy — the reward credential can
be read (F1), pinned to an expected key (F2), pinned to a stake key
rather than a stake script (F3), and the claiming transaction can be
required to withdraw from it (F4) with a lovelace bound (F5) — the
LIMITATIONS-bullet shape "reward paid to credential X; claiming tx must
withdraw ≥ n from X" unblocks.

PAS-15(13) narrows accordingly: `rewarding` leaves the unexercised list;
`certifying`, `voting`, `proposing` remain closed.

## 6. Uncertainties / findings

1. **"Equality against a datum-declared credential" is structurally
   impossible under rewarding, and the surface refuses it honestly.**
   The WO's minimum surface names a datum-declared credential operand;
   but a REWARDING ScriptInfo carries no spending datum (Plutus V3:
   only Spending binds `Maybe Datum`), so there is nothing a
   `Datum.<field>` operand could read at run time. The lane's answer is
   the recorded fail-closed posture: `Datum.<field>` operands refuse
   E025 at check time with the explanation spelled out; the sanctioned
   credential operands are the quoted 56-hex literal, the typed `const`,
   and the context-derived `Context.RewardCred` read (which makes the
   common policy datum-free). Inventing a datum channel would have been
   fabricated semantics; an off-chain-provided datum (e.g. via the
   redeemer) is the E022 composition posture recorded for a follow-up.
2. **Withdrawals count probes = presence.** A withdrawals map is keyed,
   so the matching-entry count is 0/1 by the duplicate law; the "count
   probe" the WO offers collapses into `WithdrawsFrom` (presence), and
   the quantity axis is `WithdrawsAtLeast`. A distinct count-of-entries
   form would be meaningless on a map and was not spelled.
3. **`pascard-pc03-installed-api:0`** — expected in-lane CMI-digest
   mismatch after `.mli` changes (verified passing at base); the
   controller re-pins at merge, exactly the recorded R-P/V-P posture.
4. **`a4g-fc05-residual:12`** — pre-existing at this branch point
   (verified at `2dd36f6f8`), AdaBasic-side, outside this lane's ACL;
   left untouched per the never-fix-unrelated-code law.
5. **Base-worktree cross-check caveat:** the throwaway base worktree's
   `threshold-v2` run failed `:17/:18` with `create_process(…pascard_
   main.exe): No such file or directory` — an artifact of the throwaway
   build, not base behavior; the artifact SIZES print identical
   (pretty=61139 compact=38215) on both trees, and my tree reproduces
   exactly the recorded `threshold-v2:15` base signature.
6. **Case-shape notes for reviewers:** the canonical v2 `case` takes no
   trailing `;` after its closing `end`, demands ≥2 declared
   constructors, and carries a per-arm `accept` instead of a
   program-level one — my composition-refusal test needed three shape
   corrections before it exercised the E025 path (the refusals were
   correct throughout; the test sources were malformed).
7. **OCaml char-escape lesson, recorded for honesty:** the first test
   run's seven accept-path failures were MY test's bug
   (`'\021'` is decimal 21, not octal — the fixture payload bytes never
   matched the hex literal), surfaced via a standalone debug executable
   and fixed with `Char.chr 0x11/0x22`; the implementation never
   changed.

## 7. REGISTER PROPOSAL

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`
(controller applies; the register's applied tail currently reads
PAS-22/PAS-23 with two competing PAS-23 drafts (I-P own-identity and D-P
output-datum reads) — the number below assumes the controller
renumbers; if both PAS-23s land as drafted, take this as PAS-24).

---

### PAS-15(13) (amended — was "`certifying`, `rewarding`, `voting`, `proposing` are unexercised")

13. purposes other than `spending`/`minting` — `certifying`, `voting`,
    `proposing` are unexercised; **`rewarding` is sanctioned since
    PAS-24** (gap-closure XR, 2026-10-03).

### PAS-24 — Rewarding boundary (sanctioned forms, exact spellings)

**DO** — state the rewarding policy as flat-body `require` guards
(PAS-07) in a `purpose rewarding` program (PAS-17 shell 2), reading the
reward recipient — the stake credential the Rewarding ScriptInfo carries
(`RewardingScript = Constr 2 [Credential]`), i.e. the withdrawals view —
through the dotted family:

```pascard
program RewardGate;
params Context
purpose rewarding;
const target: PaymentKeyHash = "1111111111111111111111111111111111111111111111111111111111";
begin
  require Context.RewardCredIs(target);
  require Context.RewardCredIsPubKey();
  require Context.Tx.WithdrawsFrom(Context.RewardCred);
  require Context.Tx.WithdrawsAtLeast(Context.RewardCred, 1000);
  accept
end.
```

`Context.RewardCred` is the stake credential's payload bytes, derived
from the context only (FAM-2 — never a literal, never fabricated);
`RewardCredIs(x)` is bytewise equality against a quoted 56-hex literal,
a typed `const`, or the `RewardCred` read itself (PubKey and Script
stake credentials compare by payload bytes); `RewardCredIsPubKey()`
demands the PubKey (stake-key) variant — empty parens are part of the
form; `Context.Tx.WithdrawsFrom(x)` demands the transaction's
withdrawals map carry an entry for x; `Context.Tx.WithdrawsAtLeast(x, n)`
demands that entry's withdrawn lovelace be at least the non-negative
integer bound. A rewarding residual has **no spending datum**: a
`Datum.<field>` operand refuses, located, at check time — never a silent
default. Duplicate matching withdrawal entries reject (the value-lane
map law); a pointer staking credential never matches a hash operand;
wrong ScriptInfo/credential/withdrawals shapes reject; the residual
carries the runtime purpose gate, so a Spending fixture fed to a
rewarding residual rejects. The guards are flat-body only (PAS-07) and
Rewarding-only (`PASC-P5-E013` otherwise).

**DON'T** — no `Context.OwnPolicyId`-style invented identity spellings
(`StakeCred`, `RewardHash`, `WithdrawalOf`); no reward-credential
literals in the guard's subject position (the subject is
context-derived; only the EXPECTED credential may be a literal/const);
no datum or redeemer operand reads in the credential/minimum slots
(located refusals — record composition as a capability gap per PAS-15);
no `OwnHashIs`/identity legs mixed with rewarding guards in one program
(record the composition per PAS-15 until the fragment seam composes);
no `rewarding` guard inside `case` arms (flat-body, PAS-07; E025); and
do not spell the no-operand form without its parens
(`Context.RewardCredIsPubKey` alone is a parse error).

---
