# XR-cabol lane report — cabol rewarding purpose boundary

Lane: XR-cabol · worktree `cabol-xr-cabol-gap01` · branch
`family/xr-cabol-gap01` · branch point `2dd36f6f8` (the post-Q-R HEAD,
controller record). WO: `work-orders/WO-XR-cabol.md` (controller repo);
laws: `work-orders/COMMON-LAWS.md`. Status at submission: **done** — five
CALL forms give cabol a sanctioned rewarding boundary (reward-credential
read + withdrawals-view probes), value-level accept/reject proven on
concrete V3 fixtures, zero regressions anywhere.

## 0. ACL amendment (QR-cabol precedent, controller-ruled)

WO-XR-cabol.md names the lane ACL as `src/cabol/` + `test/cabol/`; neither
directory exists — the cabol surface lives in the substrate. This is the
identical flaw QR-cabol escalated; the controller ruling **dwfq-2d399863-1**
(QRcabol-REPORT.md §0) amended the ACL to the cabol substrate ACL per the
generator's own note (`work-orders/gen-w2.py:45-47`), and the I-C lane ran
on that ACL. This lane applies the same amendment:

1. `src/cps/` (CALL dispatch + lowering helpers; `src/parser/` untouched —
   the CALL grammar is target-generic, no parser change was needed);
2. the generator's cabol test files — `test/test_call_cps.ml`,
   `test/test_call_statement.ml`, `test/test_features.ml` (extended, never
   weakened);
3. this report.

`src/common/`, `src/backend/`, `src/validation/`, `src/kernel/`, the golden
corpus, and every other language's sources: untouched.

## 1. Summary

The REWARDING script purpose now has a sanctioned cabol boundary. The V3
preamble already validated RewardingScript = `Constr 2 [Credential]` and
bound `CURRENT-STAKE-CRED` (fail-closed S-02A tag/arity gates), and the I-C
forms reuse it; what was missing was the *rewarding* read itself and the
withdrawals view (`txInfo.wdrl`, TxInfo field 6, Plutus `Map Credential →
Lovelace`) — the census's 224-hit withdrawals/rewarding class. Five new
CALL spellings (the sanctioned cabol purpose-boundary idiom, LD-C4/CBL-31
style):

- `reward-credential` — the stake credential being rewarded; REWARDING-only
  (compile-time located reject under the other five purposes);
- `count-tx-withdrawals` — withdrawals-map entry count (presence);
- `count-tx-withdrawals-at-credential` — entries keyed by a credential;
- `sum-withdrawal-lovelace` — total lovelace quantity withdrawn;
- `withdrawal-lovelace-at-credential` — the quantity at one credential.

Identity stays context-derived only (FAM-2): `reward-credential` reads the
preamble-validated ScriptInfo field; under a non-REWARDING declared purpose
it is a compile-time located reject, never a substitution (under SPENDING
the I-C `own-script-credential` would return the spent input's payment
credential — a different thing that would silently lie in a rewarding
policy).

**Minting second half (mission item 2):** nothing to add. Cabol's minting
boundary is already complete on the surface this register names:
`SCRIPT-PURPOSE. MINTING.` parses (parser.mly `script_purpose_paragraph`),
the preamble validates `MintingScript = Constr 0 [CurrencySymbol]` with a
roundtrip gate and binds `CURRENT-POLICY-ID` (transform.ml `with_scriptinfo`
Minting arm), the I-C forms give own-credential/hash under MINTING, and the
V-C mint probes (`value-of-mint-asset`, `count-mint-assets`) exist. The
style-guide register names no missing cabol minting surface, and the WO
constrains additions to what the register names — so none were made.

Commit list (all on `family/xr-cabol-gap01`, no trailers, not pushed):

- `befcaf40f` — rewarding boundary CALL forms: reward-credential read
  (REWARDING-gated) + withdrawals-view probes (transform.ml dispatch/builders,
  transform_v3_helpers{,.mli} XR section).
- `1a3c2b41b` — value-level tests (CEK accept/reject on concrete fixtures,
  located diagnostics, CPS-shape pins) in the three generator ACL test files.
- (this commit) the lane report.

Files touched: `src/cps/transform.ml` (+118, additive),
`src/cps/transform_v3_helpers.ml` (+138, new XR section),
`src/cps/transform_v3_helpers.mli` (+26 signatures),
`test/test_call_cps.ml`, `test/test_call_statement.ml`,
`test/test_features.ml` (additive), this report.

## 2. Semantics table

| Surface spelling | Arguments | RETURNING type | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|
| `CALL "reward-credential" RETURNING cred.` | none | Credential Data (`Constr 0 [B pkh]` / `Constr 1 [B script-hash]`), registered Data-bound | Binds the preamble-validated `CURRENT-STAKE-CRED` (RewardingScript field 0); the preamble has already gated the ScriptInfo tag (2) and arity (1). | Non-REWARDING declared purpose → compile-time located reject (`reward-credential requires SCRIPT-PURPOSE. REWARDING. …; <P> ScriptInfo carries no reward credential` at the CALL's `file:line:col`); a REWARDING program run on a non-rewarding ScriptInfo → runtime `TError` S-02A tag gate before any policy runs (fail-closed). |
| `CALL "count-tx-withdrawals" RETURNING n.` | none | Integer count | UnMapData of `txInfo.wdrl` (field 6) → unbounded fix fold, +1 per entry. | Absent/empty map → 0; malformed map → `unMapData` machine fault (fail-closed). |
| `CALL "count-tx-withdrawals-at-credential" USING cred RETURNING n.` | one Credential Data operand (e.g. `reward-credential`'s result or a declared `USAGE DATA` field) | Integer count | Same fold; each key compared with `PEqualsData` (tag-sensitive, total) against the operand. | No matching key → 0; a malformed key compares unequal (`PEqualsData` never faults, never fabricates a match); operand arity misuse → located reject. |
| `CALL "sum-withdrawal-lovelace" RETURNING total.` | none | Integer lovelace | Same fold; each entry value unwrapped with `UnIData` and summed. | Empty map → 0; a non-integer entry value faults `UnIData` (fail-closed). |
| `CALL "withdrawal-lovelace-at-credential" USING cred RETURNING amount.` | one Credential Data operand | Integer lovelace | Same fold; key-matching entries contribute `UnIData` of the value, others 0. | Missing key → 0 (map-sum semantics; pair with the count probe to separate absent from zero, the CBL-32 presence-before-amount convention); non-integer value → machine fault. |

Wrong-purpose runtime rejection (WO DoD a) is two-sided and pinned by tests:
a REWARDING program fed a Spending ScriptInfo fails at the preamble's
`S-02A: invalid Rewarding ScriptInfo tag`; a SPENDING program fed the
rewarding fixture fails at `S-02A: invalid Spending ScriptInfo tag`. The
withdrawals probes are deliberately purpose-agnostic (they read txInfo,
like every V-C output probe) — a spending contract may verify a reward was
withdrawn.

## 3. Test evidence

All serialized (`DUNE_CACHE=enabled … -j 1`) on the lane branch.

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0 at every commit.
- `dune exec test/test_call_cps.exe` → `Ran: 192 tests … OK` (13 new XR
  tests). Value-level highlights (full pipeline parse → CPS → backend, run
  on the in-tree CEK reference `Cabol_backend.Eval_reference` against
  hand-built concrete V3 ScriptContext fixtures):
  - The rewarding policy (`XR-REWARD-POLICY`: declared-recipient equality
    via a redeemer LINKAGE `USAGE DATA` field + `script-credential-equals`,
    claim count at the stake credential, lovelace floor) **accepts** on the
    claimed-reward fixture and **rejects** the unclaimed (empty wdrl map),
    other-recipient (declared ≠ ScriptInfo credential) and below-floor
    (999 999 < 1 000 000) fixtures — four concrete fixtures, rewarding
    `ScriptInfo = Constr 2 [Constr 1 [B hash]]`, withdrawals `Map`.
  - Wrong-purpose fixtures: the same REWARDING program on the Spending
    fixture (tag 1 + Just datum) rejects; a SPENDING fence program on the
    rewarding fixture rejects; ScriptInfo `Constr 2 []` (arity 0) rejects.
    The S-02A diagnostic strings are pinned at CPS level
    (`vc_contains_terror`) — the backend lowers every TError to a bare
    UPLC `error`, so CEK-level rejections report `error term` (message
    surfaces documented in the test section header).
  - `sum-withdrawal-lovelace`/`count-tx-withdrawals` evaluated on concrete
    entries: two-entry map (1000 + 500) plus an absent-key read (0) plus
    entry count (2) → 1502; single-entry → 1001 — the missing-key-reads-
    zero law on real evaluation.
  - Stake-key predicate composition (`data-constr-tag` over
    `reward-credential`): accepts a pubkey credential (tag 0), rejects a
    script credential (tag 1) — the W3 generalization leg with existing
    machinery, no new predicate form.
  - CPS-shape pins: `CURRENT-STAKE-CRED` reuse, Data-bound registration,
    delta counts over a purpose-matched no-CALL control (PUnMapData +4,
    PEqualsData +2, PUnIData +2, PNullList +4, fix +4 — the
    `count_user_primop` baseline is a SPENDING program and mis-subtracts
    under REWARDING, hence the delta pattern), located diagnostics at raw
    `16:8`/`17:8` (the F4 0-based column convention) for the five
    non-REWARDING purposes and all four arity misuses.
- `dune exec test/test_features.exe` → `Ran: 28 tests … OK` (2 new XR):
  whole-surface compile gate (all five forms + policy wiring through
  codegen); `reward-credential` under CERTIFYING is a located compile-time
  reject naming the purpose at `16:8`.
- `dune exec test/test_call_statement.exe` → `Ran: 17 tests … OK` (1 new
  XR): the five spellings parse with exact USING arities and RETURNING
  targets.
- Full suite `DUNE_CACHE=enabled direnv exec . dune test -j 1` → FAILED,
  and the failing-signature set is the controller's recorded
  `base-test-failures.txt` (`a4g-fc05-residual:12`, `constant
  provenance:6/7`, `CPS producer seams:0/1/10/11/12/13`,
  `flagship-envelope:5`, `pascard-pc03-installed-api:0`,
  `test_blaster_theorem_keywords:2`, `threshold-v2:15`) plus ONE
  unrecorded signature, `reg-c07-lexer-columns:15:FIX3`, which I
  re-demonstrated standalone at the branch base `2dd36f6f8` (scratch
  worktree, `dune exec test/reg_C07_lexer_columns.exe` →
  `FAILED: … Failures: 1`, `Error: reg-c07-lexer-columns:15:FIX3… expected:
  34 but got: 11`) — pre-existing and order-dependent, exactly the QR-cabol
  lane's finding (their §3/§6; green in their runs 1/2/4, absent from the
  base record). **Zero new failing signatures.**
- `direnv exec . make test-golden-uplc` → FAILED: `always_accept` golden
  drift (hunk `v3_shape_tag_equal_58_1190`, the I-C lane's recorded
  base drift). Byte-compare proof it is not mine: `dune exec cabol --
  compile test/contracts/always_accept.cabol` at base `2dd36f6f8` and at
  HEAD → identical sha256 `ce6243b4f5050d7f33422a5be45d5b57cef266ab99552f798bf74a7ba3af0a8e`.
  The golden file is outside the lane ACL; not regenerated.
- `direnv exec . make compile-examples` → FAILED, **153 failures at HEAD =
  153 failures at the base checkout, failure-set diff empty** (zero files
  failing at HEAD that pass at base). Red at the campaign base, recorded,
  not "fixed".
- Sweep-delta check (WO constraint 4):
  `python3 scripts/test/family/route_sweep.py --langs cabol --out …` →
  exit 0, **154 rows: HOLD 154, IMPROVE 0, REGRESS 0**, and a per-row
  comparison of `current_exit` against
  `sweep-qr-final-reverification.jsonl` (154 cabol rows): **0 mismatches** —
  the banked QR flips all HOLD.
- No lake/Lean commands (none needed).

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— before (baseline step) and after (final gate step): **byte-identical**,
diff empty:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits — before and after, identical (one zsh word-splitting artifact
in my first baseline loop was diagnosed and corrected before recording; the
COMMON-LAWS "exit 1 expected" parenthetical predates the QR merges — at
this post-QR base all five locked fixtures are accepted, and that is the
baseline the lane holds):

| fixture route | before | after |
|---|---|---|
| `cabol parse …claim.cabol` | 0 (`Successfully parsed`) | 0 (unchanged) |
| `pascard parse …claim.pascard` | 0 | 0 (unchanged) |
| `adabasic parse …claim.abas` | 0 | 0 (unchanged) |
| `karda check …claim.karda` | 0 | 0 (unchanged) |
| `cardalog check …claim.clog` | 0 (locked manifest JSON) | 0 (unchanged) |

Additive-only cross-check: all eight canonical `FC00–FC07 ref.cabol` files
parse exit 0 after the change (×8).

## 5. GAP-class retirement claim

- Retires the **rewarding half** of the census class
  `withdrawals/rewarding views` (GAP-ANALYSIS-2026-10-02 §1/§9 P1
  "Non-spending purposes (rewarding first)", 224 limitation-bullet hits;
  §2 cross-cutting gap 1): a cabol artifact under
  `SCRIPT-PURPOSE. REWARDING.` can now state the reward recipient from the
  context (`reward-credential`), compare it against a declared credential
  (`script-credential-equals`, I-C), require the claim in the withdrawals
  view (`count-tx-withdrawals[-at-credential]`), and enforce a lovelace
  policy (`withdrawal-lovelace-at-credential`, `sum-withdrawal-lovelace`)
  — the oracle-reward/staking policy shape the census recorded as
  untranslatable.
- Unblocked LIMITATIONS-bullet shape: "reward paid to the stake credential
  this script governs", "the transaction must withdraw the reward"
  (presence/count legs), "withdrawal amount ≥ floor" — value reads on the
  withdrawals view, the exact bullet family the census lists under
  `no value/mint/withdrawal views` for sibling languages.
- Narrows, does not retire, the class: the **staking-side views beyond
  withdrawals** (certificates, votes, treasury) stay unprobed, and
  certifying/voting/proposing purposes remain boundary-less in cabol
  (their I-C identity forms are compile-time rejects by design — ScriptInfo
  carries no own credential there). The spending-side half of the
  withdrawals class (a spending contract verifying a reward leg) is also
  expressible now (the probes are purpose-agnostic).

## 6. Uncertainties / findings

1. **Pre-existing FUNCTION-composition bug (not fixed — outside this
   lane's mission, demonstrated at base).** `MOVE FUNCTION CONSTR-DATA(tag,
   FUNCTION LIST-DATA(bytes)) TO <USAGE DATA var>` faults at runtime with
   `iData: expected integer`: `lift_data_arg` (src/cps/transform_expr.ml,
   the FUNCTION-argument lift) does not recognize an `OpFunctionCall`
   operand as already-Data and applies its integer fallback (`PIData`) to
   the LIST-DATA result. Repro compiled at base `2dd36f6f8` and at HEAD →
   byte-identical UPLC (sha256 `fbc5e484c191f2d124c6767bdfa7ab9bcb7aaa93b34b901dc88fb1af22503e87`
   both) — my committed diff (transform.ml/transform_v3_helpers only) cannot
   have introduced it, and `transform_expr.ml` is untouched. The existing
   `test_function_constr_data_cps` test only pins CPS primops, never
   evaluation, so this has been latent. My first policy-draft test tripped
   it; the shipped tests use the LINKAGE-declared credential route
   (redeemer `USAGE DATA` field) instead, which is also the more honest
   corpus shape. Suggested follow-up lane: teach `lift_data_arg` (and the
   parallel `lift_operand_to_data` already-Data check) that Data-producing
   FUNCTION catalogue entries are already-Data, plus an evaluation test for
   the composition.
2. **Pre-existing full-suite failures.** The failing signatures match the
   controller's `base-test-failures.txt` plus `reg-c07-lexer-columns:15`,
   re-demonstrated standalone at the branch base (scratch worktree
   `/tmp/xr_base_check`, removed after each use). The QR-cabol lane
   documented the same C07 case as order-dependent with a shared
   temp-file path; not fixable inside this lane's ACL.
3. **Golden drift is base-inherited.** `test/golden/always_accept.uplc`
   differs from the current compiler output at base and HEAD identically
   (byte-compare above); regeneration (`make update-golden-uplc`) is
   controller action — `test/golden/` is outside the lane ACL.
4. **No new golden `.uplc` for the new forms** (COMMON-LAWS golden law):
   same ACL limitation as I-C recorded; value-level evidence is carried by
   the CEK accept/reject fixtures instead, which are stronger than text
   goldens for this purpose.
5. **CEK message surface.** The backend lowers every TError to a bare UPLC
   `error`, so runtime rejections evaluate to `Failure("error term")` on
   the CEK regardless of the REJECT reason; the reason strings are pinned
   where they live — CPS-level `vc_contains_terror` (S-02A gates) and
   `vc_expect_located_error` (compile diagnostics). Only builtin failures
   carry runtime message text (`tailList: empty list`,
   `iData: expected integer`). This is the I-C/T-C convention, not a
   weakening: the fail-closed *behavior* is asserted on every rejection
   path.
6. **The withdrawals fold is unbounded.** The wdrl map has no OCCURS-style
   declared bound in the LINKAGE model (no census row declares withdrawal
   bounds), so all four probes use the fix walker; the bounded-fold
   machinery applies only where a declared bound exists. Reuse probe: the
   lovelace probes reuse the V-C sum semantics (missing → 0).
7. **Minting second half: nothing added** — see §1; the register names no
   missing cabol minting surface, and the census's minting boundary for
   cabol (MINTING-INFO / CURRENT-POLICY-ID) is already landed and tested.
8. **Baseline note for the record:** at this post-QR branch point all five
   locked fixtures are accepted (exit 0) — the COMMON-LAWS fixture-check
   text ("exit 1 expected") predates the QR merges. The lane held the
   observed baseline byte- and exit-identical, which is the law's actual
   requirement.

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
(controller-owned file; numbering continues after the QR lane's CBL-33 —
CBL-31/32/33 are taken by the W1/W2/QR rows). Amends the CBL-04 purpose
rows by adding the rewarding row.

---

**CBL-34 — The rewarding purpose boundary: `reward-credential` from the
context, the withdrawals view through the CALL probes.** A rewarding
policy declares `SCRIPT-PURPOSE. REWARDING.` (CBL-04) and states its
legs with five CALL spellings: `CALL "reward-credential" RETURNING
WS-STAKE-CRED.` binds the stake credential the reward is paid to
(RewardingScript = `Constr 2 [Credential]`, preamble-validated — the
same fail-closed S-02A gate the spending boundary uses), and the
withdrawals view of the transaction is read with
`count-tx-withdrawals` (entry count / presence),
`count-tx-withdrawals-at-credential USING cred` (claim at one
credential), `sum-withdrawal-lovelace` (total withdrawn), and
`withdrawal-lovelace-at-credential USING cred` (quantity at one
credential; 0 when absent — pair it with the count probe to separate
absent from zero, CBL-32's presence-before-amount law). Identity is
context-derived only (FAM-2): `reward-credential` is a compile-time
located reject under every other declared purpose — never approximate
it with `own-script-credential` under SPENDING (the spent input's
payment credential is a different credential) or with a SELECT-deployed
literal. Declared-credential equality composes with the I-C forms: the
expected recipient rides a `USAGE DATA` field (datum under SPENDING,
redeemer under REWARDING) into `script-credential-equals`, and the
pubkey-vs-script stake-key predicate is `data-constr-tag` over the
reward credential (0 = stake key, 1 = script) — no dedicated predicate
spelling exists.

DO (oracle-reward claim policy, CU-oracle shape):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. ORACLE-REWARD-CLAIM.
       SCRIPT-PURPOSE. REWARDING.
      * (DATA/LINKAGE: WS-STAKE-CRED PIC X(200); counters COMP-5;
      *  05 REWARD-REDEEMER. 10 EXPECTED-CRED USAGE DATA.)
       PROCEDURE DIVISION.
           MAIN.
               CALL "reward-credential" RETURNING WS-STAKE-CRED.
               CALL "script-credential-equals"
                    USING EXPECTED-CRED OF REWARD-REDEEMER WS-STAKE-CRED
                    RETURNING WS-IS-EXPECTED.
               IF WS-IS-EXPECTED IS NOT EQUAL TO 1
                  REJECT BECAUSE "reward paid to unexpected stake credential"
               END-IF.
               CALL "count-tx-withdrawals-at-credential"
                    USING WS-STAKE-CRED
                    RETURNING WS-CLAIM-COUNT.
               IF WS-CLAIM-COUNT IS LESS THAN 1
                  REJECT BECAUSE "reward not claimed in this transaction"
               END-IF.
               CALL "withdrawal-lovelace-at-credential"
                    USING WS-STAKE-CRED
                    RETURNING WS-CLAIM-AMOUNT.
               IF WS-CLAIM-AMOUNT IS LESS THAN 1000000
                  REJECT BECAUSE "reward amount below policy floor"
               END-IF.
               ACCEPT.
```

DON'T: spell `reward-credential` in a SPENDING/MINTING/CERTIFYING/
VOTING/PROPOSING artifact (compile-time located reject — the stake
credential exists only in Rewarding ScriptInfo); treat a 0 from
`withdrawal-lovelace-at-credential` as "withdraws zero" without the
count probe (absent and zero read the same — the ledger never pays a
zero reward, but the policy should test presence explicitly); or read
the withdrawals view by hand-rolled `DATA-FIELD` walks over `TX-INFO
FIELD-INDEX WITHDRAWALS` (a Map, not a list — the probes own the
UnMapData fold; the positional walk faults).

---

*Checks run for this report: §3's commands verbatim (serialized `-j 1`
build and tests, the three ACL test executables, the full-suite run with
its base-comparison for the one unrecorded signature, the golden and
compile-examples gates with their base byte-compare/failure-set diffs, the
sweep with its per-row record comparison), §4's pin diff, route exits and
FC×8. Every number above was produced by a command in this lane session.*
