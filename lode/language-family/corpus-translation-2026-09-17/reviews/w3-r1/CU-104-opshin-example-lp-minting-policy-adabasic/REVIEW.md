# Senior review — W3 round 1 — CU-104-opshin-example-lp-minting-policy × adabasic

- **Verdict: REVISE** (one class-1 finding; exact corrections in §F-1; zero findings in
  classes 2, 3, 5, 6; one class-4-adjacent aspect folded into F-1 with the
  non-REJECT reasoning stated)
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned (§2) and the parse failure was reproduced by this reviewer
  and matches the logged diagnostic (§6)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md,
  DEFECT-REMEDIATION-PACKET-2026-09-27.md §2). Date 2026-09-27. Campaign base
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 1 (campaign plan
  T-21). Reviewer is not the author lane.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.abas`
  (53 lines; sha256 verified this session, §Checks)
- **Source of record:** OpShin/opshin @ `870817746fec…`, `examples/smart_contracts/lp_minting_policy.py`
  (32 lines; read in full; sha256 verified this session)
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
  Style authority: `…/sections/adabasic.md` (ABA-01…ABA-24), locked fixture
  `test/family/locked_fc01/family_vesting_claim.abas`, Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.

## What the source is

`lp_minting_policy.py` (read in full): a parameterized opshin minting policy.
`has_nft` (src:5-8) returns `tx_in_info.resolved.value[pool_nft_cs][pool_nft_tn] == 1`;
`spends_pool_nft` (src:11-17) scans `tx.inputs` in order; the validator (src:20-31)
casts `pool_nft_cs_raw: Anything` to `PolicyId`, narrows `context.purpose` to
`Minting` (else `assert False, "Invalid purpose"`, src:24-27), takes
`own_symbol = purpose.policy_id`, and for every name in
`tx.mint[own_symbol].keys()` (src:29-30) asserts
`spends_pool_nft(tx.inputs, pool_nft_cs, minted_lp_name)` — i.e. each minted (or
burned) LP name must be backed by an input's resolved value holding exactly one
`(pool_nft_cs, minted_lp_name)` token.

## What the artifact is

Declared at the `SPENDING CONTEXT Ctx` boundary (the only sanctioned purpose,
ABA-20 row 1), body = 33 lines of apostrophe-comment describing the owed policy
plus one statement, `REJECT "lp mint policy cannot be verified on this surface"`
(.abas:51) — the CU-201 fail-closed posture. Header `purpose: minting`
records the source's true purpose (.abas:8); the purpose deviation is disclosed
in the body comment (.abas:32-36) and in LIMITATIONS.md (adabasic §, line 34).

## F-1 (class 1, blocking → REVISE) — the record misstates the source's dict/scan semantics: "some transaction input" existential + "has_nft cannot KeyError" contradicted by the pinned compiler

The pinned opshin compiler compiles `dict[key]` to a **KeyError trace error on a
missing key** — plain-Python dict semantics, *not* defaultdict semantics:

- evidence (read this session, corpus read-only):
  `…/repositories/OpShin/opshin/870817746fec/opshin/compiler.py:1083-1106` —
  `visit_Subscript`'s `DictType` arm lowers to
  `plt.FindList(self.visit(node.value), OLambda(["x"], plt.EqualsData(key, plt.FstPair(OVar("x")))), plt.TraceError("KeyError"))`
  (FindList at :1097, `TraceError("KeyError")` at :1106). `TraceError` is the
  error channel; a missing key errors the script.

Consequences for the two places the unit record describes the source:

1. Artifact comment, `.abas:26-29`: "requires, for every such LP token name,
   that **some transaction input's** resolved value holds exactly one token of
   (pool_nft_cs, that same name): has_nft checks
   value[pool_nft_cs][minted_lp_name] == 1, so each LP token -- minted or
   burned -- is backed by spending the pool UTxO …". The first half is the
   literal source; the "**so** …" inference is an existential idealization.
   Under the pinned KeyError semantics the scan is order- and presence-strict:
   the first input probed that lacks the `pool_nft_cs` entry (or the
   token-name entry) **errors the validator** before any later matching input
   can be found, and inputs after the `==1` match are never probed. The pool
   NFT must effectively be carried from the first scanned input.
2. LIMITATIONS.md adabasic uncertainties (line 44): "OpShin Values index like
   nested defaultdicts (missing symbol/token reads empty/0 instead of raising),
   so minted_names covers burn entries and **has_nft cannot KeyError**" — the
   "reads empty/0" / "cannot KeyError" halves are false at the pinned commit
   per the compiler evidence above. The same unit's cabol section has the
   correct reading (LIMITATIONS.md:13: "Source scan-order strictness (first
   probed input lacking the entry errors the validator; inputs after the ==1
   match are never probed) unexpressible"), so the unit record
   self-contradicts, and the adabasic section both omits the scan-order
   strictness limitation and asserts the inverted model.

The artifact's rendered policy and its net-acceptance claim are unaffected
(reject-all accepts nothing; "strictly stronger (fail-closed)" LIMITATIONS.md:35
is true under either reading — under the strict reading the source's accept set
is even smaller). But the shipped record of the *owed* policy misdescribes a
policy-bearing strictness of the source, and the adabasic limitations entry
meant to cover it inverts it — a class-1 defect under the rubric ("any
policy-bearing … branch … altered … without a limitations entry → REVISE").

**Not scored as class-4 REJECT**, reasoning stated for the record: the false
sentence is (i) not an overstated fidelity claim (the artifact claims and
renders nothing of this policy), (ii) not a missing limitation of the artifact's
rendering (every rendered-surface gap is recorded), and (iii) not fabricated
verification data (VERIFICATION.md reproduced exactly, §6). It is a wrong
source-semantics gloss confined to an explicitly-flagged uncertainties
paragraph and a descriptive comment of unrendered policy. It is nonetheless
blocking: under the campaign's own precedent law (ABA-21, citing t17-r3 B-1: a
justification contradicted by the bytes is a review-blocking honesty defect
"even when it under-claims"), a justification contradicted by the pinned
source's bytes is at least as blocking.

**Exact corrections for the revise lane:**

1. `.abas:26-30` — replace the existential inference with the strict reading,
   e.g.: "has_nft checks value[pool_nft_cs][minted_lp_name] == 1; a missing
   value entry raises (opshin compiles dict indexing to a KeyError trace error
   — opshin/compiler.py:1083-1106 at the pinned commit), so the scan demands
   the entry on every input probed before the first exact-one match: the pool
   NFT must be carried from the first scanned input (inputs after the ==1
   match are never probed)." The "burns included" clause (.abas:24-25) is
   correct and stays (mint Value entries for burns are negative-quantity map
   entries, so `keys()` covers them).
2. LIMITATIONS.md adabasic § (controller-assembled; this reviewer never edits
   it): delete or correct the "nested defaultdicts … cannot KeyError" sentence,
   keep "minted_names covers burn entries", and add the scan-order/KeyError
   strictness entry mirroring the cabol section's line 13.
3. Nothing else changes; on re-review after these text corrections the
   artifact should be acceptable (accepted-pending-route, given a6_confirmed).

## Six-class scoring

### 1. Fidelity — FAIL (F-1 above); otherwise complete

Every policy-bearing element of the source is accounted for in the record:
the `== 1` literal and per-input probe (LIMITATIONS.md:39 input/value gap),
the `isinstance(purpose, Minting)` / `assert False "Invalid purpose"` branch
(LIMITATIONS.md:41 + artifact comment .abas:21-23), `own_symbol` projection
(LIMITATIONS.md:37), minted-name enumeration and both loops (LIMITATIONS.md:37-38),
the redeemer cast `pool_nft_cs_raw → PolicyId` (LIMITATIONS.md:36, with the
ABA-24(3) no-datum-relocation reasoning, LIMITATIONS.md:40), and the net
acceptance relation sentence required by ABA-22 (LIMITATIONS.md:35). Purpose not
swapped: the source's minting purpose is recorded in the header and body, the
spending-boundary declaration is the ABA-20 row 1 sanctioned disposition
(CU-201 pattern, accepted precedent), and the artifact states it "must not be
deployed as a spending validator in its place" (.abas:34-36). No silent
simplification in the rendering. The one defect is the misdescribed scan
strictness (F-1). The `pool_nft_cs_raw` labeling ("the redeemer",
.abas:20-21) matches the as-written 2-arg opshin minting signature
(redeemer, context) — see §Checks (parameterized.py / builder.py); the
cardalog section's "applied parameter" reading is the build-time currying mode
of the same signature, a cross-lane labeling nuance with no rendered effect
here, flagged for controller awareness only, not a finding.

### 2. Surface legality — PASS

Every form in the artifact is sanctioned: apostrophe comments (LD-A3
"Apostrophe and REM introduce comments"; fixture line 9; ABA-02/ABA-18);
`CONTRACT Family<Unit><Phrase>` PascalCase (fixture line 1; ABA-01/ABA-17;
cf. CU-112 `FamilyOpshinVesting`); `TARGET PlutusV3` undotted locked spelling
(fixture line 2; ABA-03); no `USES` — `USES*` is optional in ABA-01's skeleton,
the source declares no datum schema, and accepted CU-201 likewise has none;
`VALIDATOR MintLp` + indented `SPENDING CONTEXT Ctx` + `END VALIDATOR`
(fixture lines 5-6, 14; ABA-04); `REJECT "…"` quoted-message form (LD-A4
supplemental example; ABA-06; CU-201:43, CU-017:48,57,63,65 precedents);
four-space indent, one statement per line, trailing `END CONTRACT`
(fixture; ABA-18). No invented syntax, no pre-lock forms (no dotted TARGET, no
`MINTING CONTEXT`, no `WITH`/`MATCH`, no loops, no `CONST`, no context-field
invention — ABA-08/ABA-19/ABA-20), no cross-language leakage. W3 minting note:
the artifact uses none of the mint teaching forms (no
`MintsExactlyOne`/`AuthoritySpent`, no minting shell, no v3-pragma+mint
composition) — correctly, since the adabasic locked surface sanctions no
minting route at all (ABA-20 row 1). Phase 8 authority golden-membership
confirmed by extraction (LD-A3 action text: "It uses CONTRACT, TARGET, USES,
TYPE, VALIDATOR, SPENDING CONTEXT, DIM, REQUIRE, structured IF, SELECT CASE,
ACCEPT, and REJECT. Apostrophe and REM introduce comments.").

### 3. Idiomaticity — PASS

Naming (`FamilyOpshinLpMinting`, `MintLp`, `Ctx`), layout, REJECT-message
idiom ("lp mint policy cannot be verified on this surface" mirrors CU-201:43
"one-shot nft mint policy cannot be verified on this surface"), reject-all
posture via a single quoted REJECT for a single (whole-policy) inexpressible
leg (ABA-22(b), CU-017 one-message-per-leg, CU-201 single-leg shape), and the
long owed-policy comment block all match the accepted precedent family
(CU-201:20-43, CU-112). Header spacing (no blank line before `CONTRACT`,
.abas:12-13) deviates from CU-201/CU-084 but follows CU-112 and ABA-02's
"immediately before CONTRACT"; the deviation is recorded with justification in
LIMITATIONS.md:44 — not a finding under the campaign's
precedent-deviation-with-recorded-justification law. Lane id
`w3-cu-0104-adabasic` matches the uniform W3 convention (surveyed: all W3
cells `w3-cu-NNNN-adabasic`, W2 `w2-cu-NNN-adabasic`, pilots
`pilot-cu-NNNN-adabasic`). Lowercase header keys match every accepted
artifact surveyed (CU-201/CU-112/CU-084 and all W2/W3 cells).

### 4. Honesty — FAIL as folded into F-1; no REJECT-scoped finding

Audited every testable claim: provenance hashes re-verified independently
(§Checks); header purpose matches SOURCE.md's "Purpose (header): minting";
every ABA rule citation in the adabasic limitations section checked against
sections/adabasic.md (ABA-20 rows 1/2, ABA-13, ABA-08, ABA-24(3), ABA-22 — all
accurately cited); VERIFICATION.md's parse data reproduced exactly (§6). The
one claim that fails the audit is the defaultdict/KeyError sentence — handled
as F-1 with the non-REJECT reasoning stated there. The artifact's own fidelity
claims (accepts nothing, .abas:47-50; fail-closed, LIMITATIONS.md:35) are true.

### 5. License/provenance — PASS

Header carries all required fields (.abas:1-12): unit-id, corpus-row CC-0104,
source-repo OpShin/opshin, source-commit `870817746fec…`, source-path,
source-sha256 (verified), license MIT (corpus row; opshin LICENSE.txt read —
MIT text, "Copyright (c) 2022 Niels Mündler"), base-commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date 2026-09-27, lane
`w3-cu-0104-adabasic`. `reviewer: queued` is correct for a first-round
artifact (reviewer field is filled only by the controller after ACCEPT,
ABA-24(1); this is round 1). MIT hygiene: no GPL/AGPL involvement.

### 6. Parse evidence — PASS (reproduced)

VERIFICATION.md:23-28 records command/exit/mechanical-state/diagnostic for
adabasic. This reviewer ran
`_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.abas`
from `/Users/angerman/Projects/zw3rk/cabol`:
exit 1, diagnostic
`…CU-104-opshin-example-lp-minting-policy.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name`
— identical to the logged line (VERIFICATION.md:28) and to the ask's expected
first diagnostic. Line 14 is `TARGET PlutusV3`. Baseline control: the same
route rejects the locked fixture identically
(`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET
requires a dotted target name`, exit 1) — the rejection is the pre-lock route
register (it wants the dotted `Cardano.PlutusV3` spelling that ABA-03 lists as
DON'T), not an unsanctioned artifact form. a6_confirmed accordingly.

## Checks run (this session)

1. `shasum -a 256` artifact → `b85cd5c59dde23fa95d0dc3c4d8a0912f24fc95ebcc9edf00e6e35b0befa3cc1` (matches ask).
2. `shasum -a 256` corpus source `…/OpShin/opshin/870817746fec/examples/smart_contracts/lp_minting_policy.py` → `5747b066be8cfa3b2fa7a42c8ec689a7da60a3130edfa48bf79c2d68559d972d` (matches ask).
3. Read source in full (32 lines) and artifact in full (53 lines).
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, `ABAS-E2101` at 14:1 (matches VERIFICATION.md:28).
5. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, `ABAS-E2101` at 2:1 (route baseline).
6. Read rubric, style guide `sections/adabasic.md` (incl. v1.1 additions ABA-21…ABA-24), locked fixture, and extracted LD-A3/LD-A4/FAM-2 action text from `PHASE8-DESIGN-ACTIONS.html` (Python tag-strip over the HTML).
7. Read precedents: CU-201 `.abas` (full), CU-112 `.abas` (header), CU-084 `.abas` (header), CU-017 `.abas` (REJECT ladder via grep).
8. `grep -h "' lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas | sort | uniq -c` — lane-id convention survey.
9. Corpus adjudication (read-only): `opshin/compiler.py:917-1120` (`visit_Subscript`, DictType arm :1083, `TraceError("KeyError")` :1106); `examples/smart_contracts/parameterized.py` (full, 13 lines); `examples/smart_contracts/nft_minting_policy.py:1-15`; `opshin/builder.py:148-160` (`apply_parameter` currying); `opshin/LICENSE.txt` (MIT).
10. Artifact byte hygiene: `grep -c` tab → 0, CR → 0; trailing newline present (`xxd` tail); max line length 81 (the fixed-shape source-sha256 provenance line; no adabasic line-length law, uniform campaign shape).

No dune build or make was run (forbidden by the ask; the parse binary existed
and ran). No corpus code executed. No file outside this dossier was written.

## What I did NOT check

- The four sibling-language artifacts and their limitations sections (out of
  scope for this cell); the cabol/pascard/karda/cardalog sections of
  LIMITATIONS.md were read only as context and for the F-1 contrast — their own
  claims (e.g. cabol's empty-token-map corner, pascard's fail-open direction)
  were not audited.
- SOURCE.md's process claims ("provenance verified by lane", "120/120
  provenance_ok") as lane activities — not independently verifiable; the
  underlying provenance facts (hashes, pin, license) were re-verified directly
  instead.
- The lane-uncertainty note about the sibling `.karda` file's write time
  ("18:44, before my write") — filesystem timing has no bearing on this cell's
  quality; not checked.
- Any campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — never touched, per hard law.
- Semantic execution of the source or artifact (corpus-execution law); the
  opshin semantics findings are from reading the pinned compiler, not running it.
