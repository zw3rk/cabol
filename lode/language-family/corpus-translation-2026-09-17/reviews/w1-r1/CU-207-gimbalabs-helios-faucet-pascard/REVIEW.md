# REVIEW — CU-207-gimbalabs-helios-faucet × pascard (W1 round 1)

**Verdict: REVISE** — `a6_confirmed: false`

- unit_id: `CU-207-gimbalabs-helios-faucet`
- language: `pascard`
- corpus row: CC-0207 (Gimbalabs Helios faucet, Faucet / controlled distribution, MIT)
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.pascard`
- artifact sha256: `60c4af853d777d53132ef81aebcc014d18ad3ce471b71f603e39f4a544847a4e` (verified, matches the ask and `coverage.jsonl`)
- review round: W1 r1 (campaign plan T-14/T-21); revise rounds remaining: 2 (rubric §4)

## Reviewer identity

Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
Date 2026-09-22. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
Reviewer is not the author. The translator's self-report was neither requested nor
reconstructed (rubric §3 bias control); `SOURCE.md` and `LIMITATIONS.md` were treated
as claims under audit and credited as proof for nothing. Every finding below rests on
a file I read or a command I ran in this session.

## Headline

The artifact's single blocking defect is structural and small: `type FaucetAction =
(Withdraw);` at `.pascard:66` declares a **one-constructor** action type, and the
current PasCard surface requires **at least two** for a `case` dispatch. That is not
a pre-lock route artifact — it is a tested law of the v2 surface
(`src/pascard/surface_resolve.ml:975-980`, unit test
`test/pascard/test_recovery_vault_v2.ml:1025` labelled *"one constructor"*), and the
form is attested nowhere in either sanctioned register. Consequently A6 shelter is
unavailable and `a6_confirmed` is **false**.

Everything else about the artifact is strong. Fidelity *recording* is thorough and
line-accurate, provenance data all verified correct, no value is fabricated, no
cross-language leakage, and the lane's own uncertainty #1 flagged the exact defect
this review found — honesty of a high order, and the reason this is REVISE rather
than anything worse.

---

## Class-by-class scores

### 1. Fidelity — PASS (no blocking finding); one consequential correction folded into F-3

I read the pinned source in full
(`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl`,
61 lines) and traced every policy-bearing element:

| Source (faucet.hl) | Artifact | Recorded |
|---|---|---|
| `spending faucet` :1 | `purpose spending` :62 | ✓ purpose preserved, never swapped |
| `Datum.withdrawalAmount: Int` :4 | `withdrawalAmount: Integer` :64 | ✓ traceable; type `Integer` is PAS-04-evidenced |
| `Datum.faucetTokenName: ByteArray` :5 | absent | ✓ header :19-21, LIMITATIONS:72 (CU-005 precedent) |
| `Redeemer.Withdraw{senderPkh, accessTokenName}` :8-13 | `type FaucetAction = (Withdraw);` :66 | constructor name + wire position 0 ✓; payloads dropped — header :21-23, LIMITATIONS:73 |
| `const ACCESS_TOKEN_SYMBOL / FAUCET_TOKEN_SYMBOL = #` :15-16 | absent | ✓ header :23-25, LIMITATIONS:78; **no hex fabricated** (grep: artifact contains no hash literal at all) |
| `ctx.get_current_validator_hash()` + `tx.outputs_locked_by(vHash)` :20-21 | absent | ✓ header :25-28, LIMITATIONS:77 |
| `ctx.get_current_input().value` :22 | absent | ✓ header :30-33, LIMITATIONS:74 |
| SPV1 `faucetAssetValIn - faucetAssetValOut == withdrawalAmount` :44 | absent | ✓ LIMITATIONS:74 |
| SPV2 `faucetAssetPkhOut == withdrawalAmount` :45 | absent | ✓ LIMITATIONS:74 |
| SPV3 `accessTokenPkhOut == 1` :46 | absent | ✓ LIMITATIONS:75 |
| SPV4 inline-datum decode + `datumOut == datumIn` :47-53 | absent | ✓ LIMITATIONS:76 |
| SPV5 `length == 1 && length >= 1` :38-39, :55-57 | absent | ✓ LIMITATIONS:77 |
| SPV6 `else => false` :59 | claimed mapped to typed dispatch :66-72 | ⚠ see F-3 — claim does not survive the F-1 correction |
| `.trace("SPVn")` ×6 :44-46,52,56,59 | dropped | ✓ LIMITATIONS:79 |

Verified-accurate header/LIMITATIONS claims (each checked against the source, not
credited): datum shape (`faucet.hl:3-6`); single-constructor redeemer
(`faucet.hl:8-13`); `#` = empty ByteArray (`faucet.hl:15-16`, digitless literal);
`withdrawalAmount`'s only uses are the value-accounting legs SPV1/SPV2
(`faucet.hl:44,45`); `length == 1` / `length >= 1` (`faucet.hl:38-39`);
**"The source has no signer or validity-interval constraint; none is added"**
(header :37-38) — confirmed, `faucet.hl` contains no `signatories`, `sigCheck`,
`tx.spend`, or time-range use, and the artifact adds no `require` at all.

No silent simplification: every dropped element carries a located entry. PAS-19's
procedural demands are met — the LIMITATIONS pascard section states the net
acceptance relation explicitly (line 80) and does **not** claim fail-closed, which
would have been false.

**Posture determination (PAS-19 assigns this to review).** I set the posture to
**(c) documented fail-open**. Rationale, grounded: rung (a) yields zero guards
because no sanctioned predicate can consume what survives — `ValuePaidToAtLeast`
needs a recipient (the source's is the dropped redeemer payload `red.senderPkh`,
and PAS-13 DON'T forbids constructor-payload binding), `StartsAtOrAfter`/`StartsAfter`
would fabricate a time constraint the source does not have (PAS-03 DON'T, A7), and
`SignedBy` has no datum field to name. Rung (b) is therefore unreachable without
fabrication. This matches the pilot-accepted precedent PAS-19 itself names
(CU-084 `.pascard:52-53` bare accept against a source that rejects), which I parsed
clean at EXIT=0. The posture is acceptable **only** with the F-3 recording updates,
because a bare accept on a token faucet lets any redeemer drain the full balance —
the deviation must stay loud in both the header and LIMITATIONS.

Cross-language note for the controller (not scored per-artifact): adabasic, cabol's
net relation aside, cardalog and karda all land **fail-closed** on this unit
(LIMITATIONS:9, :40, :64) while pascard lands fail-open. PAS-19 permits per-language
postures and each is recorded, but the unit tells two safety stories. Worth a
controller reconciliation pass; not a defect in this artifact.

### 2. Surface legality — **FAIL (blocking)** → F-1

### 3. Idiomaticity — good, one quality note → F-5

Attested and correct: PAS-17 **shell 2** exactly (`program N;` / `params Context` /
`purpose spending` / `type` declarations / `begin … end.`), which I confirmed against
CU-041 `.pascard:42-50` — same clause order, parses EXIT=0. PAS-14 naming:
PascalCase program `GimbalabsHeliosFaucet` derived from the unit slug, PascalCase
types `FaucetDatum`/`FaucetAction`, lowercase record field `withdrawalAmount`
preserving source spelling, lowercase keywords throughout. PAS-02 `(** … *)` header
with the A1 field block. PAS-03 `purpose spending` matching the source and restated
in the header. PAS-06 case punctuation (final branch bare `end`, `case` bare `end`,
program `end.`) is correct for the branch count present. No `uses` clause and no
invented module name — notably cleaner than the sibling `.abas`, which imports
`FaucetDatumV1` with no backing schema. A7 satisfied: grep for `check`/`when`/
`Constr`/`builtin`/`--` finds nothing outside the header prose; no embedded UPLC; no
cross-language leakage.

### 4. Honesty — PASS; one unsupported SOURCE.md claim → F-6

Nothing fabricated, no overstated fidelity, no fake verification data. The lane
recorded that it did **not** run the parse gate (LIMITATIONS uncertainty #4) rather
than implying it had, and the header hedges its own SPV6 claim in the same sentence
("was not verified in this lane", :16-17). Uncertainty #1 states "every register
dispatch (FC05/FC06/CU-005 and W1 siblings) has >=2 branches" — I verified this is
**true** (see F-1 evidence), so the lane correctly pre-identified the blocking
defect. Uncertainty #3 honestly declares the 1-field-vs-2-field datum decode
behaviour unknown rather than asserting the net relation unconditionally.
REJECT is not warranted: no class-4 break.

### 5. License/provenance — PASS on substance; header lane id wrong → F-4

Verified correct: `corpus-row: CC-0207`; `source-repo: gimbalabs/ppbl-2024-helios-examples`;
`source-commit: 59037411336a…`; `source-path: contracts/faucet.hl`; `license: MIT`;
`base-commit: 2c2700dc…`; `purpose: spending`; `unit-id`. All match
`corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` and `units.jsonl` for
CC-0207 (license `MIT`, `source_sha256` `aff230e8…f2c03`, wave W1). A8 clean — MIT,
no GPL/AGPL, no user decision needed. `reviewer: queued` is **correct** per
PAS-21(1) and the ask (this artifact has had no earlier review round).

### 6. Parse evidence — data present and exactly reproduced, but **state misclassified (blocking)** → F-2

---

## Findings

### F-1 — BLOCKING (class 2, surface legality): one-constructor action type is unsanctioned and unparseable on the current surface

**Location:** `.pascard:66` (`type FaucetAction = (Withdraw);`) and the dispatch it
feeds at `.pascard:68-72`.

**The rejection is reproduced, and it is not the pre-lock phenomenon.**

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.pascard
…pascard:66:6: error: [PASC-P5-E016] case action type must declare at least two constructors
…pascard:69:3: error: [PASC-P5-E017] unknown action constructor "Withdraw"
…pascard:66:6: error: [PASC-P5-E016] unknown action type "FaucetAction"
EXIT=1
```

Three control runs establish what kind of failure this is:

| Control | Command | Result |
|---|---|---|
| Locked fixture (the documented A6 baseline) | `pascard parse test/family/locked_fc01/family_vesting_claim.pascard` | EXIT=1, `2:5 [PASC-E2001] syntax error` — a **syntax-level** rejection, exactly the baseline HARNESS.md:54,71 records |
| FC05 vault — **same shell 2**, 2-constructor enum | `pascard parse examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard` | **EXIT=0** (`name: VaultClaimCancelV2 / params: [Context] / body: [case]`) |
| CU-041 — same shell 2, datum record, pilot lane | `pascard parse examples/corpus-idiomatic/…/CU-041-….pascard` | **EXIT=0** |

The shell parses. The record parses. The `case` form parses. Only the **arity**
fails. This is a route-register artifact (`sections/pascard.md:383-384`: "Route-register
artifacts … are expected to parse"), so it was expected to parse and does not.

**The arity law belongs to the current v2 surface, not the pre-lock route:**

- `src/pascard/surface_resolve.ml:975-980` — `[ (_decl, action) ] when List.length action.P.constructors >= 2 -> Some action | [ (decl, _) ] -> add "PASC-P5-E016" … "case action type must declare at least two constructors"`. This is the `S.V2_case` resolution path (same file :952-964), i.e. the current surface, and the artifact reached it — meaning it parsed syntactically first.
- `test/pascard/test_recovery_vault_v2.ml:1025-1027` — an explicit, named unit test: `check_code "one constructor" (Str.global_replace (Str.regexp "(Claim, Cancel)") "(Claim)" source) "PASC-P5-E016"`. A single-constructor enum is a *deliberately asserted* rejection, not an accident.
- `src/pascard/product_compile.ml:543-556` — "legacy line-oriented PROGRAM surface is retired (v2-only product default)". There is no older surface behind this route for the error to be an artifact of.
- `git diff --stat 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD -- src/` → **empty output**; base is an ancestor of HEAD (`git merge-base --is-ancestor` → YES). So the binary I ran *is* the base-commit route. Measured at the baseline pin, as A5 requires.

**No authority sanctions the form:**

- Locked fixture `test/family/locked_fc01/family_vesting_claim.pascard:1-19` — contains no `case` and no action type at all.
- `sections/pascard.md` PAS-04 (:109-110) evidences action enums only as `type RecoveryAction = (Claim, Cancel);` (FC05:13) and `type HashlockAction = (Claim, Refund);` (FC06:14) — both 2-ary. PAS-06 (:152-180) attests "one branch per action" against the same 2-branch examples.
- Grep of both registers for `^type .* = (` returns exactly two hits, FC05:13 and FC06:14, both 2-constructor.
- Survey of all 34 `examples/corpus-idiomatic/**/*.pascard` artifacts: 16 action enums, **15 with ≥2 constructors**; `.pascard:66` is the only unary one.
- `grep -io "at least two constructors|single-constructor|one-constructor|unary enum"` over `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` → **no output**. Same over `lode/language-family/corpus-translation-2026-09-17/` (excluding reviews) → **no output**. And over `lode/language-family/locked-surface-migration-2026-09-14/` → **no output**.

**PAS-18 forecloses the obvious repair.** The source enum has exactly one
constructor (`faucet.hl:8-13`). PAS-18 forbids dropping or reordering constructors,
and A7 forbids fabrication — so a second constructor cannot be invented to reach
arity 2. Conclusion: **a `case` dispatch cannot represent this source's redeemer on
this surface at all.** That is a capability gap to be recorded, not a form to keep.

**Exact correction (pick one; review recommends A).**

**A — PAS-17 shell 3, CU-032-exact** (`CU-032-….pascard:40-49`, which I parsed at
EXIT=0). Keeps the surviving datum field and states the redeemer constraint honestly
as unconstrained. Note PAS-17(3) requires the record on a **single line**, and
CU-032's spelling has no space after the colon:

```pascard
program GimbalabsHeliosFaucet;
plutus v3
purpose spending
type FaucetDatum record withdrawalAmount:Integer
params Context: ScriptContext of FaucetDatum
redeemer _
begin
  accept
end.
```

**B — PAS-17 shell 4, CU-084-exact** (`CU-084-….pascard:48-54`, parsed at EXIT=0):
`program N;` / `plutus v3` / `purpose spending` / `params Context` / `begin accept end.`
— drops the datum record and documents the datum ABI in the header only.

Do **not** use CU-201 as the fallback, contra LIMITATIONS uncertainty #1 — see F-7.

Either way: replace the `case` body with the bare `accept`, delete
`type FaucetAction = (Withdraw);`, and apply F-3's recording updates. Re-run the
gate; the corrected form should exit 0, and VERIFICATION.md must then record
`parsed-clean` rather than a rejection (A5).

### F-2 — BLOCKING (class 6, parse evidence): mechanical state `parse-rejected-route-prelock` misclassifies this failure, and A6 does not apply

`VERIFICATION.md:41` records `mechanical state: parse-rejected-route-prelock` and
`coverage.jsonl` records `"parse_state": "parse-rejected-route-prelock"` with
`"gate_verdict": "OK"`. The diagnostic itself is faithfully logged —
`VERIFICATION.md:42` matches my reproduction character-for-character on the first
line, and `coverage.jsonl`'s `diagnostic` field matches too. So nothing is hidden
or invented; the defect is the *classification*.

`parse-rejected-route-prelock` is defined by HARNESS.md:45-60 and
`sections/pascard.md:375-384` as the route still speaking the pre-lock surface,
whose pascard signature is `2:5 [PASC-E2001] syntax error` on the locked fixture —
which I reproduced (F-1 control 1). CU-207's rejection is a `PASC-P5-E016`
**resolve-phase** arity law of the current v2 surface, on an artifact that uses no
locked-register form at all. Labeling it pre-lock is what makes an
`accepted-pending-route` disposition look available.

**A6 determination: `a6_confirmed = false`.** Rubric §5 requires *both* (a) the
rejected form is sanctioned by the locked fixture / Phase 8 authority / style guide,
and (b) the failure is reproduced and logged. (b) is satisfied — I reproduced it and
it is logged. (a) **fails** on the evidence in F-1: no fixture, no FC00–FC07
example, no style rule, no Phase 8 text sanctions a unary action type, and the
rejection is a tested law of the current surface rather than pre-lock lag. Per
rubric §5, "Never credit an artifact whose rejection stems from an unsanctioned
construct." This artifact may **not** be recorded `accepted-pending-route`.

**Correction:** after F-1 is applied, re-run the gate and record the true state
(expected `parsed-clean`, exit 0). If the controller keeps a rejection row for the
pre-correction artifact, its state must not read `parse-rejected-route-prelock`;
`gate_verdict: OK` should not stand against an unsanctioned construct.

### F-3 — BLOCKING-adjacent (class 1, consequential): the SPV6 mapping claim collapses with F-1 and must be re-recorded

Header :13-17 claims the case dispatch stands in for the source's
`redeemer.switch` and that `else => false ("SPV6: wrong redeemer")` "maps to the
typed one-constructor dispatch", with foreign-constructor rejection riding "the
route's typed redeemer binding". That claim is honest about being unverified
(:16-17, and LIMITATIONS uncertainty #2), but it is the *only* policy content the
artifact asserts — and it dies with F-1, since no `case` dispatch survives the
correction. Under `redeemer _` (option A) or no redeemer clause (option B) **no**
redeemer value is rejected, so SPV6 becomes a capability gap.

**Exact corrections:**

1. Header :13-17 — delete the "maps to the typed one-constructor dispatch" claim; record SPV6 (`faucet.hl:59`) as a dropped capability gap: no ≥2-constructor action type can be formed from a one-constructor source enum without fabricating ABI (PAS-18, A7), and the surface admits no `reject` statement (PAS-15(4)).
2. Header :41-45 and LIMITATIONS:80 — the net acceptance relation must drop its SPV6 exemption. Currently: "every transaction the source rejects through SPV1..SPV5 is accepted too". Correct to: every transaction the source rejects through **SPV1..SPV6** is accepted, i.e. **unconditionally strictly weaker** than the source, modulo the recorded 1-field-vs-2-field datum-ABI deviation (LIMITATIONS uncertainty #3 — still unknown, still must stay disclosed).
3. LIMITATIONS pascard — add an SPV6 line alongside the SPV1–SPV5 entries, and record the PAS-19 posture review set: **(c) documented fail-open**, with the reason no higher rung was reachable (no sanctioned predicate can consume a lone `Integer` datum field; the source's recipient is the dropped redeemer payload; adding a signer or time guard would fabricate policy the source does not have). PAS-19 DON'T forbids leaving the direction implicit.

### F-4 — class 5 (license/provenance): header `lane:` does not match `coverage.jsonl` and uses the retired CC-row form

`.pascard:57` reads `lane: w1-cc-0207-pascard`. `coverage.jsonl` for this artifact
reads `"lane": "w1-cu-207-pascard"`. PAS-21(2) (`sections/pascard.md:522-524`):
"Lane ids are unit-based, `wave-<unit-slug>-pascard`, **matching coverage.jsonl**;
the pilot's CC-row-based `pilot-cc-NNNN-pascard` header ids are **retired** (S-9)."

**Correction:** `.pascard:57` → `lane: w1-cu-207-pascard`.

**Scope caveat for the controller — this is systematic, not a lane slip.** I compared
header `lane:` against `coverage.jsonl` for all pascard artifacts: **31 of 31
mismatch**, every one row-based in the header (`w1-cc-NNNN-pascard` /
`pilot-cc-NNNN-pascard`) and unit-based in the ledger (`w1-cu-NNN-pascard` /
`pilot-cu-NNN-pascard`). The W1 work order evidently pinned the row-based token —
the sibling cabol lane disclosed exactly this tension (LIMITATIONS:36, judgment call
(1): "the work order's explicit value wins"), though the pascard lane did not. Since
the work order and PAS-21(2)+ledger contradict each other wave-wide, fix this once
by controller decision rather than 31 times per artifact; record whichever way it
goes. It does not change this verdict — F-1 already forces REVISE.

### F-5 — class 3 (idiomaticity, quality; non-blocking): the datum record is declared and wholly unread — an unattested shape

`.pascard:63-65` declares `type FaucetDatum record withdrawalAmount: Integer; end;`
and no statement references `Datum.` I surveyed all 34 corpus pascard artifacts for
`^type .* record` without any `Datum.` use: **CU-207 is the only hit.** The header's
CU-041 precedent (:11-12, "cf. CU-041's unread owner field") is accurate but not
quite on point — I verified CU-041 declares `owner: PaymentKeyHash` unread while
*other* fields of the same record are read via `Datum.beneficiary` and
`Datum.lockUntil`, and CU-041 parses EXIT=0. An entirely unreferenced record is a
different shape.

Not blocking: PAS-04 sanctions record declarations and does not require a read; the
route raised no diagnostic against `FaucetDatum` (only E016/E017 against the action
type); and the header already discloses the field as "typed Integer but unread"
(:10-12). **Recommendation:** keep the record under correction option A — spelling
the one surviving datum field is worth more than avoiding an unused declaration —
and keep the existing unread disclosure verbatim. Option B removes the declaration
at the cost of leaving the datum ABI in prose only; both are acceptable. Do not
invent a `require` just to consume the field (PAS-03 DON'T, A7).

### F-6 — class 4 (minor observation; not a REJECT trigger): SOURCE.md asserts lane provenance verification the pascard lane never recorded

`SOURCE.md:45` states `Provenance verified by lane: yes` for pascard. The pascard
section of `LIMITATIONS.md` (:70-82) never mentions `shasum`, provenance, or a hash
check — unlike all four sibling sections, each of which quotes the command and the
`aff230e8…f2c03` output (LIMITATIONS:20, :36, :51, :68). The claim is therefore
unsupported by the lane's own record.

It is not false in substance, and I do not treat it as dishonest: I verified the
hash myself —
`shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/…/59037411336a/contracts/faucet.hl`
→ `aff230e8edcdca094744dcdb3a711fd90267a29961bf7b58121178419d4f2c03`, matching the
ask, the artifact header (:52), `SOURCE.md:9`, `catalogue-map.jsonl` and
`units.jsonl`. Provenance is sound. **Correction (controller-side):** either
substantiate the pascard row or soften it; do not carry an unverifiable
"verified by lane: yes" into the record.

### F-7 — observation: the fallback cited in LIMITATIONS uncertainty #1 does not itself parse

LIMITATIONS:82 offers "the CU-201 fallback (no redeemer declaration, unconstrained
redeemer)". I parsed it: `pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard`
→ **EXIT=1**, `36:39 [PASC-E2001] syntax error` (CU-201's `AuthoritySpent("abc123", 0)`
is not a 64-hex policy id, contra PAS-11). CU-201 is therefore unsafe to cite as a
shape precedent. Use **CU-084** (shell 4, EXIT=0) or **CU-032** (shell 3 with
`redeemer _`, EXIT=0) — both measured this session. Correct the uncertainty entry
when F-3 rewrites the section.

### F-8 — observation: translation date differs between SOURCE.md and the header

`SOURCE.md:12` says `Translation date: 2026-09-23`; `.pascard:56` says
`date: 2026-09-22`. All 31 sibling pascard headers also read `2026-09-22` (the
authoring date the work order pinned — the adabasic lane notes this at
LIMITATIONS:20), while `coverage.jsonl` and `VERIFICATION.md:3` read `2026-09-23`
for the gate. Read as *translation* date vs *gate* date the two are reconcilable and
the artifact follows wave convention, so I score no finding against it. Controller
should make SOURCE.md's label unambiguous.

### F-9 — observation: the row's companion validator is neither translated nor mentioned

`catalogue-map.jsonl` for CC-0207 notes: "companion one-shot.hl (CF-0006262) is a
second small validator in the same row — multi-script; split at wave selection if
both wanted." I confirmed the file exists beside the pinned source
(`…/59037411336a/contracts/one-shot.hl`, 1342 bytes). The unit's `source-path` is
pinned to `contracts/faucet.hl` in `SOURCE.md:8`, the header (:51), and both
ledgers, so one-shot.hl is outside this artifact's declared scope and its omission
is **not** a fidelity break — PAS-20 governs contract-free rows and does not apply
here. Neither the header nor LIMITATIONS mentions the dropped companion. A one-line
disclosure would close the loop; controller-level, non-blocking.

---

## Checks run (all executed in this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.pascard` → `60c4af85…847a4e` — **matches** the ask and `coverage.jsonl`.
2. `shasum -a 256 …/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl` → `aff230e8…9d4f2c03` — **matches** the expected pin, header :52, SOURCE.md:9, catalogue-map.jsonl, units.jsonl.
3. **The ask's named gate:** `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.pascard` → **EXIT=1**; first diagnostic `…pascard:66:6: error: [PASC-P5-E016] case action type must declare at least two constructors` — **character-identical** to VERIFICATION.md:42 and the ask. Two further diagnostics: `69:3 [PASC-P5-E017] unknown action constructor "Withdraw"`, `66:6 [PASC-P5-E016] unknown action type "FaucetAction"`.
4. Control parse, locked fixture → EXIT=1, `2:5 [PASC-E2001]` (matches HARNESS.md:54,71 baseline).
5. Control parse, `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard` → **EXIT=0**.
6. Control parse, CU-041 pascard → **EXIT=0**. Control parse, CU-032 pascard → **EXIT=0**. Control parse, CU-084 pascard → **EXIT=0**. Control parse, CU-201 pascard → EXIT=1, `36:39 [PASC-E2001]`.
7. Read `faucet.hl` in full (61 lines) and traced all 14 policy-bearing elements (fidelity table above).
8. `grep -rn "at least two constructors\|PASC-P5-E016\|E016" src/pascard/` → located the law at `surface_resolve.ml:975-980`; read :950-999.
9. `grep -n "one constructor" test/pascard/test_recovery_vault_v2.ml` → line **1025**; read :1000-1040 and :1075-1095.
10. `git diff --stat 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD -- src/` → **empty**; `git merge-base --is-ancestor <base> HEAD` → **YES**. Confirms the measured route is the base-commit route.
11. Executable freshness: `find src/pascard -type f -newer _build/default/src/pascard/pascard_main.exe` → **0 files**; `git log --oneline --since=2026-09-14 -- src/pascard` → **empty**. Binary not stale for pascard (see "not checked" below for the three `src/parser` mtimes).
12. Register survey: `grep -rn "^type .* = (" examples/family/contracts/*/pascard/*.pascard test/family/locked_fc01/*.pascard` → 2 hits, both 2-ary. Same over all 34 corpus pascard artifacts → 16 enums, 15 with ≥2 constructors.
13. Unread-record survey: loop over all 34 corpus pascard artifacts testing `^type .* record` present and `Datum.` absent → **CU-207 is the sole hit**.
14. Header/ledger cross-check: loop over all 31 header-bearing pascard artifacts comparing `lane:` to `coverage.jsonl` → **31/31 mismatch**.
15. Authority grep for a unary-enum sanction across `PHASE8-DESIGN-ACTIONS.html`, `lode/language-family/corpus-translation-2026-09-17/` (excl. reviews), and `lode/language-family/locked-surface-migration-2026-09-14/` → **no output** from any.
16. Read in full: `REVIEW-RUBRIC.md` (80 lines), `sections/pascard.md` (535 lines, PAS-01..PAS-21 + parse-gate note), `test/family/locked_fc01/family_vesting_claim.pascard` (19 lines), FC05 `vault.pascard`, FC06 `port.pascard`, CU-084/CU-201/CU-032/CU-041/CU-005 pascard excerpts, HARNESS.md:40-75, STYLE-GUIDE.md:305-325 + 446-470, and the CU-207 unit companions.
17. Ledger reads (read-only, nothing written): `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl` rows for CC-0207 / CU-207.
18. A7 leakage grep on the artifact for `check `/`when `/`Constr `/`builtin`/`--` → nothing outside the header prose; no hash or hex literal anywhere in the file.
19. `ls …/59037411336a/contracts/` → `faucet.hl`, `one-shot.hl` (F-9).

## What I did NOT check

- **No build.** Per the ask I never ran `dune build` or `make`. Three files under `src/` have mtimes newer than `pascard_main.exe`: `src/parser/parse.ml`, `src/parser/parser.mly`, `src/parser/syntax_helper.ml` (Sep 14 08:52-08:53 vs the exe's Sep 14 08:44). `git diff --stat base..HEAD -- src/` is empty, so their *content* is identical at base and HEAD; and `src/pascard/dune:12` lists `cabol.backend cabol.cps cabol.common cabol.kernel cabol.uplc zarith unix yojson` — `cabol.parser` is not a direct dependency. I did **not** verify transitively that no pascard dependency links `cabol.parser`, and I did not rebuild to settle it. The gate ran and produced coherent output with a clean EXIT=0 control, so I treat the measurement as sound, but the exe-vs-source freshness question is answered by mtime and git-content reasoning, not by a rebuild.
- **No execution, eval, or compile of the artifact** — only `parse`. I did not run `pascard eval`/`compile`, so no UPLC, no execution-unit cost, and no on-chain behaviour was measured. The fail-open consequence in F-3 is reasoned from the source and the artifact text, not observed by running a transaction.
- **No corpus code executed**, nothing written inside the corpus root (read-only, per the ask).
- **Not empirically verified: the corrected form.** My write ACL is REVIEW.md + SHA256SUMS in this dossier only, so I could not create a scratch `.pascard` file to parse the option-A/option-B replacement. The corrections are grounded in CU-032 (EXIT=0) and CU-084 (EXIT=0), which I did parse; the exact CU-207 text after substitution is unmeasured. The revise lane must re-run the gate.
- **Route decode behaviour for a 2-field source datum against a 1-field record** — unknown, as the lane itself stated (LIMITATIONS uncertainty #3). Not resolvable by `parse`; I did not attempt it.
- **Whether the route's typed redeemer binding rejects foreign constructors** — moot after F-1 (the dispatch is removed), and I did not test it.
- **The four sibling-language artifacts** in this unit (`.abas`, `.cabol`, `.clog`, `.karda`) — out of scope for this per-artifact verdict. I read their LIMITATIONS sections only where the pascard claims cross-referenced them, and I ran none of their gates.
- **The other 30 W1 pascard artifacts** were surveyed only for the two wave-wide patterns in F-4 and F-5; none was individually reviewed.
- **Ledgers untouched.** I wrote nothing to `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, or `STATUS.md`; no `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, or locked-surface-migration file was modified; the artifact and everything under `examples/corpus-idiomatic/` is unaltered. My only writes are `REVIEW.md` and `SHA256SUMS` in this dossier directory.

## Verdict and disposition

**REVISE**, round 1 of a permitted 2 (rubric §4). Not REJECT: there is no class-4
honesty break — the lane fabricated nothing, hid nothing, and pre-flagged the
blocking defect itself.

The artifact may **not** be recorded `accepted` or `accepted-pending-route`:
`a6_confirmed = false` because the rejected form is unsanctioned (rubric §5(a)).

Blocking, must be fixed: **F-1** (replace the unary action type + case with
CU-032-exact shell 3 or CU-084-exact shell 4), **F-2** (correct the mechanical
state; A6 unavailable), **F-3** (re-record SPV6 as a gap; net relation becomes
unconditionally strictly weaker; record the posture review set — (c) documented
fail-open). Secondary: **F-4** (`lane: w1-cu-207-pascard`, subject to the
controller's wave-wide decision), **F-6** (substantiate or soften SOURCE.md's
pascard provenance line). Quality/observations: **F-5**, **F-7**, **F-8**, **F-9**.

A fresh revise lane takes this file; the original lane is never resumed (rubric §4).
