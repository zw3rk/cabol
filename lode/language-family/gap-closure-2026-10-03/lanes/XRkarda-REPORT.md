# LANE REPORT — XR-karda (the rewarding purpose boundary)

Gap-closure 2026-10-03, Stage W3 X-R. Worktree `cabol-xr-karda-gap01`, branch
`family/xr-karda-gap01`, branch point `2dd36f6f8` (the post-Q-R HEAD).
Work order: `work-orders/WO-XR-karda.md`; common laws:
`work-orders/COMMON-LAWS.md`. ACL: `src/karda/`, `test/karda/`, this report.

## 1. Summary

The lane gives karda a sanctioned **rewarding** boundary: the locked
four-part module form (KRD-03: `imports:`, the pure policy lambda, the
purpose combinator, the `exportValidator` registration) extends additively
with the **`rewardingValidator`** combinator —

```
name:PlutusV3.rewardingValidator[Module.Type; policy];
```

with the policy lambda exactly `{[tx;cred]}`. The declared record `M.T` is
the **datum-declared credential**: the imported module declares the reward
credential's shape, the combinator fixes its Constr tag + exact arity at
runtime, and `cred` reads the declared fields through the EXISTING
datum-field machinery (typed views, unknown-key located refusals,
decode-at-use repr law, signatory membership). The V3 Credential is
`PubKeyCredential Constr 0 [B]` / `ScriptCredential Constr 1 [B]`
(`src/common/plutus_v3.ml:86-89`), so the mined single-PubKeyHash record
`BeneficiaryDatumV1.BeneficiaryDatum` (Constr 0, one `beneficiary:
PubKeyHash` field — `src/family_datums/family_datums_data.ml:401-403`,
CU-231/CU-235) declares exactly the stake-key credential: the declared
record IS the pubkey/stake-key shape check. Lowering: ScriptContext decode →
ScriptInfo must be the **rewarding shape Constr 2 [Credential]** (wrong
purpose = fail-closed located CEK error; the boundary never fabricates
identity, FAM-2) → declared-record tag + exact arity → the shared policy
statement emission and Boolean→Unit boundary; the backend `purpose` stamps
`Script_context.Rewarding` (the `Purpose` field of `Backend_input.t`, the
same field spendingValidator stamps `Spending` into).

Files touched:

- `src/karda/locked_surface.ml` — the extension (per-form `owns` gate gains
  the `PlutusV3.rewardingValidator[` spelling; the parser accepts the
  combinator spelling in the binding position; the checker parameterizes
  the subject noun ("datum"/"credential") and the combinator-name wordings;
  the new `decode_credential` CPS builder; `build_policy` branches by kind
  and stamps the backend purpose; the module header documents the
  boundary).
- `test/karda/test_karda_rewarding_route.ml` — the new 25-case value-level
  suite (§3).
- `test/karda/dune` — suite registration.
- `lode/language-family/gap-closure-2026-10-03/lanes/XRkarda-REPORT.md` —
  this report.

No other file changed. `surface.mli`/`canonical_route`, the
`installed_api_baseline.json` manifest and the fl-w2 clients are untouched
(no new module, no `.mli` change — `locked_surface.ml` has no `.mli`), so
the MERGE-GATE FIX class recorded in `sections/karda.md` §8 does not
re-engage; `test_fl_w2_installed_client` is green in the karda run (§3).

Commits (on `family/xr-karda-gap01`, in order):

1. `129e1ccad` — gap-closure(xr-karda): rewardingValidator — the rewarding
   purpose boundary on the locked module form
2. `f07c91cdc` — gap-closure(xr-karda): value-level suite for the rewarding
   boundary (25 green)
3. this report commit

## 2. Semantics table

| Form (surface spelling) | Argument types | Result | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|
| `c:PlutusV3.rewardingValidator[M.T; policy];` | imported module M + declared record T (Constr tag, exact arity); policy lambda exactly `[tx;cred]` | the rewarding entry | ScriptContext decode → ScriptInfo tag must be 2 (Rewarding, field 0 = the Credential) → the credential's Constr tag + exact arity must equal the declared record's → the policy statements run against the credential's declared field list | wrong-purpose ScriptInfo (spending Constr 1, certifying Constr 3, …): `TError "…not the rewarding shape (Constr 2 [Credential])…"` fail-closed; wrong credential tag/arity: `TError "…does not have the declared record T (expected Constr tag %d with exactly %d fields)…"`; malformed credential (raw bytes, not a Constr): `UnConstrData` CEK failure; policy arity ≠ 2: `KARD-E2830` located ("exactly [tx;cred]") |
| `cred`<field>` | the declared record's fields (schema-typed: `T_pub_key_hash`/`T_script_hash`/`T_bytes` → bytes; `T_int` → Integer; …) | the RAW Data cell of the declared field (repr `RData`, decoded at the use) | `access_field_at cred_flds index` — byte-identical machinery to the spending datum's `datum`field`` | unknown key: `KARD-E2826` located, credential-noun wording ("unknown credential key … the declared credential record T declares no such field", KRD-06); malformed payload at a bytes use: `UnBData` CEK failure (fail-closed) |
| bare `cred` in any non-view position | — | — | refused at check time | `KARD-E2825`/`KARD-E2823`-class located refusals (the credential is not a byte value; it compares only through its declared views — the boundary never fabricates identity, FAM-2) |
| the policy body over `cred` | membership `cred`payload in tx`signatories`` (KRD-10 walk), bytewise `=`/`<>` against bytes, ordering/arithmetic only on integer-family declared fields | scalar Boolean per require | the shared locked-route emission (`emit_stmts`, signatory walk, validity endpoints) — unchanged | identical to the spending laws (KRD-06/07/08/09/10; an infinite validity bound rejects on ACCESS only when a fence reads it) |
| `PlutusV3.exportValidator[`name; c];` | the rewarding combinator binding | registers the one entry | the residual is the named policy behind the rewarding combinator; backend `purpose = Rewarding` | wrong binding: `KARD-E2831` ("…must be the rewardingValidator binding…"); missing export: `KARD-E2832` |
| exactly one purpose combinator | spending XOR rewarding per artifact | — | — | two combinators (any mix): `KARD-E2831` located ("applies a purpose combinator more than once …", KRD-05) |

The 0b/1b boundary message names the spelling the artifact used
("karda rewardingValidator: the policy returned 0b …").

## 3. Test evidence

All commands serialized (`DUNE_CACHE=enabled direnv exec . … -j 1`), run in
this lane at the lane head (commit `f07c91cdc`):

- `dune build -j 1` — **exit 0**, no diagnostics.
- `dune test -j 1 test/karda/` — **exit 0**; the whole karda directory
  green (70 `OK` blocks in `/tmp/xrk_karda_tests.log`, including
  `test_fl_w2_installed_client` — the api-compat manifest suite the
  register's §8 merge-gate fix watches — and the QR locked-route suite
  25/25 … the pre-existing suites unchanged).
- `_build/default/test/karda/test_karda_rewarding_route.exe` — **`Ran: 25
  tests in: 0.13 seconds. OK`**. The suite pins, per the DoD:
  - (a) check-positives: the rewarding four-part form with membership,
    payload-equality, validity-fence, and Boolean-atom policies;
  - (b) located diagnostics (exact code AND line): `KARD-E2826` (unknown
    credential key, line 4) with the credential-noun wording asserted
    verbatim; `KARD-E2821` (unknown name); `KARD-E2810` (unknown module,
    line 2; module-not-imported); `KARD-E2830` (undeclared record; policy
    arity with "exactly [tx;cred]"); `KARD-E2823` ×2 (bytes-vs-int
    ordering and equality against the credential payload); `KARD-E2825`
    (the bare credential in a byte slot); `KARD-E2831` (wrong export
    binding, "rewardingValidator binding"; double purpose combinator);
    `KARD-E2832` (missing combinator — the message names both spellings —
    and missing export); `KARD-E2801` (the parser's combinator-name
    refusal, message names all three spellings);
  - (c) value semantics on concrete V3 ScriptContexts (BE-009 CEK):
    accept/reject membership matrix (stake key signed / not signed /
    empty; the unread-infinite-bound corner pinned INERT — see §6.1);
    bytewise payload equality direct and through a BOUND declared field
    (accept at the equal payload, reject on the value); validity fences
    under the rewarding purpose (closed at-t accept / t−1 reject, open
    t→t+1 accept / t→t−1+… reject, infinite-lower reject ON ACCESS); the
    0b boundary rejects; the WRONG-PURPOSE cases in BOTH directions (the
    rewarding residual rejects a spending ScriptInfo; the spending
    residual rejects a rewarding ScriptInfo; a certifying-shaped tag
    rejects); the declared-record shape law fail-closed (ScriptCredential
    under the tag-0 record, arity 0, arity 2, raw-bytes credential,
    integer payload).
- Full `dune test -j 1` — exit 1 with **exactly the 13 recorded base
  signatures** (`constant provenance:6/7`, `CPS producer seams:
  0/1/10/11/12/13`, `flagship-envelope:5`, `pascard-pc03-installed-api:0`,
  `test_blaster_theorem_keywords:2`, `threshold-v2:15`,
  `a4g-fc05-residual:12`); `comm -13` against
  `lode/language-family/gap-closure-2026-10-03/base-test-failures.txt` is
  **empty — zero NEW signatures**.
- `python3 scripts/test/family/route_sweep.py --langs karda` (the WO's
  constraint-4 check) — before AND after: **154 rows, HOLD 154, IMPROVE 0,
  REGRESS 0** (exit 0; `/tmp/xrk_sweep_before.jsonl` /
  `/tmp/xrk_sweep_after.jsonl`). Row-level delta: **0 exit drift**. The
  qr-final ledger
  (`sweep-qr-final-reverification.jsonl`, karda rows) records IMPROVE 101 /
  HOLD 53 because it was captured BEFORE the controller re-banked
  `coverage.jsonl` at `2dd36f6f8` (the live ledger now records 101 rows
  `parsed-clean` + 53 `parse-rejected-route-prelock`); against the banked
  ledger my sweep is HOLD 154 = every current route result matches the
  recorded state — the banked QR flips are held, zero regressions. The 53
  still-rejecting rows keep their classes (13 `KARD-E2830`, 9
  `KARD-E2826`, 17 `KARD-E2832`, 14 unchanged-from-base — the QR census's
  exact distribution); 17 of them show a MESSAGE-WORDING change only
  (same `KARD-E2832` code, same `line 1, column 1` span: the
  missing-combinator refusal now names both combinator spellings).
- `make test-golden-uplc` / `make compile-examples` — both fail at the
  lane head, and both were demonstrated PRE-EXISTING at the base commit
  `2dd36f6f8` in throwaway checkouts (deleted afterwards; no
  controller-repo write): `test-golden-uplc` fails identically at base and
  head (`test/golden/always_accept.uplc` vs the current `cabol.exe`
  output — the `v3_shape_tag_equal…` construct; the failure diff content
  is identical, timestamps aside), and `compile-examples` fails with the
  BYTE-IDENTICAL 153-example ✗ set at base and head (`diff` of the sorted
  ✗ lists: 0 lines). Both gates exercise `src/cabol.exe` only — this
  lane's diff (`src/karda/`, `test/karda/`) cannot reach them. Recorded
  per the COMMON-LAWS pre-existing-breakage clause, not fixed in-lane.

## 4. Fixture pin check

Before and after byte-identical (all five, `shasum -a 256`):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits, before → after (all at the lane's branch point, which carries
the W1/W2 route landings — the five fixtures' current recorded behavior is
exit 0; the COMMON-LAWS "exit 1 expected" text describes the campaign BASE,
superseded per-language by the landed routes):

| route | before | after |
|---|---|---|
| `cabol parse …cabol` | 0 (`Contract: FAMILY-VESTING-CLAIM`) | **0 (unchanged)** |
| `pascard parse …pascard` | 0 (`body: [require-cardano; …]`) | **0 (unchanged)** |
| `adabasic parse …abas` | 0 (`validator 1: Claim (purpose: SPENDING, …)`) | **0 (unchanged)** |
| `karda check …karda` | 0 (`ok:` + `CPS optimizations: 2 substitutions`) | **0 (unchanged)** |
| `cardalog check …clog` | 0 (`cardalog.locked.manifest.v1` JSON) | **0 (unchanged)** |

## 5. GAP-class retirement claim

- **GAP-ANALYSIS-2026-10-02 §9, P1 "Non-spending purposes (rewarding
  first)" — the REWARDING half RETIRED for karda.** The class census
  counts 224 limitation-bullet hits ("withdrawals/rewarding views");
  the WO's charter sentence scopes this lane to "the class's rewarding
  half". Karda's rewarding boundary now exists, checks, lowers, and
  evaluates (§2–§3); a corpus row whose source leg is "the reward goes to
  the account whose stake key signed" is EXPRESSIBLE on this surface for
  the first time (`cred`beneficiary in tx`signatories``).
- **KRD-15(2) (the karda expressibility register, non-Spending purposes
  row) — NARROWED**: `rewardingValidator` is sanctioned; the row's
  remainder (minting/certifying/voting/proposing combinators) stands as
  recorded (§6.3 for the minting analysis).
- **LIMITATIONS-bullet shape unblocked**: the "no rewarding/withdrawal
  entry exists at all" bullet class (ABA-20/KRD-15/CLG-15 phrasing) —
  for karda the rewarding leg of that bullet flips from
  record-the-gap to spell-the-policy; rows still needing the WITHDRAWAL
  AMOUNT (the `tx.wdrl` lovelace quantity) or a cross-purpose
  datum-declared recipient keep their recorded gap (§6.2, §6.4).

## 6. Uncertainties / findings

1. **The unread-validity-bound corner is pinned as INERT (a test expectation
   fixed during authoring).** The first suite draft expected a membership
   policy with an infinite lower validity bound to reject; it ACCEPTS,
   and that is the correct law: KRD-06's infinite-bound rejection fires on
   ACCESS (the `tx[`validity;…]` view), and a policy that never reads the
   interval never accesses it. The suite now pins both sides:
   `-bound-unread` accepts (membership, bound unread) and the fence
   matrix's `-neginf` rejects on access. No implementation change was
   involved — the wrong expectation was in the test.
2. **The withdrawals-side AMOUNT probes and the lovelace quantity are NOT
   shipped.** The WO's minimum surface lists them "if your language's
   value views extend naturally" / "reuse your value probes". Karda's
   LOCKED route has no value views (the KRD-20/D-K/T-K/M-K views are
   canonical-route products; the locked route's views are
   `tx`signatories` + the two validity endpoints), and `tx.wdrl` (TxInfo
   field 6) is a Map — reading it needs a new map-view class, which is not
   a natural extension of the attested locked set and would invent
   surface. Recorded, not built: a rewarding policy on this surface
   cannot yet state the withdrawn lovelace quantity.
3. **Minting (the WO's "second" item) is NOT shipped — design recorded.**
   Karda has no minting boundary ("the others have none"), and after
   weighing the surface I chose not to land a decorative one: a
   `mintingValidator`'s ScriptInfo is `Constr 0 [CurrencySymbol]` — the
   policy's second parameter would be the own policy id (raw bytes,
   FAM-2 context identity), but on THIS surface it has no expressible
   policy leg: no minted-amount views (canonical-route-only), no
   identity-literal equality (KRD-12), and membership/fences don't
   involve it — every real minting policy would degenerate to
   signatory/validity legs that ignore the parameter. Shipping that would
   be surface without semantics; the KRD-17 no-export posture remains the
   honest rendering for mint rows. The rewarding decode in
   `locked_surface.ml` is structured so a symmetric minting decode is one
   function away if the controller rules otherwise.
4. **Diagnostic-wording drift on 17 already-rejected corpus rows.** The
   missing-combinator refusal (`KARD-E2832`) now names both combinator
   spellings, so 17 HOLD rows' diagnostic TEXT changed (code, span, exit,
   and class unchanged — sweep-verified, §3). The spending-shaped wordings
   the QR suite asserts ("applies the spendingValidator combinator" was
   reworded to "applies a purpose combinator … name:PlutusV3.spendingValidator[…]; or
   name:PlutusV3.rewardingValidator[…]") — the QR suite's `contains`-style
   assertion (`"spendingValidator"`) still passes (substring intact); the
   verbatim string changed. Flagged for the controller because the
   HARNESS baseline records diagnostics verbatim for some routes; the
   affected rows were already rejected at the same code/span.
5. **The karda fixture's route exit is 0 at this branch point**, not the
   COMMON-LAWS baseline's "exit 1 expected": the W1/W2 route-landing
   merges flipped all five fixtures to accept, and the WO's additive law
   ("existing programs' behavior byte-stable") is measured against the
   branch point's recorded behavior. Both recorded in §4.
6. **`owns` remains textual (the QR round-2 INFORMATIONAL class).** The
   gate now also claims `PlutusV3.rewardingValidator[` anywhere outside
   comments; the string-literal corner the QR review recorded (a pre-lock
   program CONTAINING the spelling inside a string literal would be
   claimed and then refuse with a locked-route diagnostic) extends to the
   new spelling by the same mechanism — unattested, recorded, unchanged
   posture.
7. **Design alternative rejected: fixed credential views
   (`cred`payload`/`cred`is_key`/`cred`is_script`).** A fixed three-key
   view set would have invented unattested keys; the shipped
   declared-record design instead reuses the datum-field machinery the
   corpus already attests (schema-typed views, unknown-key refusals,
   decode-at-use), gives "datum-declared credential" a literal reading
   (the credential's shape IS a module declaration), and makes the
   pubkey/stake-key predicate a checked SHAPE (a tag-0 single-PubKeyHash
   record accepts only PubKeyCredentials; a tag-1 single-ScriptHash
   record would accept only ScriptCredentials — separate artifacts per
   decision path, the family idiom).

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(controller applies; numbering continues at the controller's discretion —
written as the next KRD number):

---

**KRD-23 — The rewarding purpose boundary (`rewardingValidator`).** The
locked four-part module form (KRD-03) extends additively: the purpose
combinator family gains `name:PlutusV3.rewardingValidator[Module.Type;
policy];` with the policy lambda exactly `{[tx;cred]}` — `tx` is the
checked TxInfo, `cred` is the reward credential (the stake credential the
reward is paid to — the withdrawals view, identity-from-context only,
FAM-2; the boundary never fabricates identity and there is no literal
spelling for it, KRD-12). The declared record `Module.Type` is the
**datum-declared credential**: the imported datum module declares the
reward credential's shape, the combinator fixes its Constr tag and exact
arity at runtime (mirroring "the combinator fixes datum type"), and
`cred`<field>`` reads the declared fields through the schema-typed
datum-field machinery (unknown keys refuse `KARD-E2826` located; byte
fields decode at the use). The V3 Credential shapes are
PubKeyCredential `Constr 0 [B]` and ScriptCredential `Constr 1 [B]`, so a
tag-0 single-PubKeyHash record (e.g. the mined
`BeneficiaryDatumV1.BeneficiaryDatum`) declares exactly the stake-key
credential and a tag-1 single-ScriptHash record the script-stake
credential — the declared shape IS the pubkey/stake-key predicate, one
artifact per decision path. The policy body keeps every locked law
(KRD-06/07/08/09/10): the sanctioned rewarding legs are the declared
payload's membership in `tx`signatories``, its bytewise equality against
a byte-typed value, and the validity fences. ScriptInfo must be the
rewarding shape `Constr 2 [Credential]` — a wrong-purpose shape rejects
fail-closed at the boundary, as does a credential that mismatches the
declared record. Exactly one purpose combinator per artifact (spending XOR
rewarding, KRD-05); the export names the combinator binding.

DO (the claim-authorization policy: the stake key holder signs):

```
/ reward claim policy: the stake key holder signs
imports:`PlutusV3`BeneficiaryDatumV1;
claimReward:{[tx;cred]
  require["unauthorized";cred`beneficiary in tx`signatories];
  1b
 };
compiledValidator:PlutusV3.rewardingValidator[
  BeneficiaryDatumV1.BeneficiaryDatum;
  claimReward
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

DON'T: compare the BARE `cred` (it is not a byte value — it reads only
through its declared views; `cred in tx`signatories`` refuses
`KARD-E2825`); order or integer-compare the payload (`cred`beneficiary>=5`
refuses `KARD-E2823` — bytes have only bytewise equality, KRD-09); spell
the expected recipient as a 28-byte literal (KRD-12's open decision —
"reward to the datum's beneficiary" stays a recorded gap: the rewarding
ScriptInfo carries no datum instance, so the cross-purpose
datum-declared-recipient equality is NOT expressible here; net relation:
weaker than the source policy, fail-closed on the unreadable leg); read
the withdrawn lovelace quantity (`tx.wdrl` has no locked view — record
the gap, KRD-17); or apply both purpose combinators in one artifact
(`KARD-E2831`).

**Amendment to KRD-15(2).** The non-Spending purposes row narrows:
`rewardingValidator` is sanctioned (this rule); the row's remainder —
minting, certifying, voting, proposing combinators — stands as recorded.

---

*Prepared by the XR-karda lane worker (GLM-5.3-Flash); expect an
independent GLM-5.3 review per COMMON-LAWS.*
