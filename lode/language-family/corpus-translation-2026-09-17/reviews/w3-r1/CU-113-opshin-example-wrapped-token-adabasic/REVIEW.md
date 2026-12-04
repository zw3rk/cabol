# Senior review — W3 round 1 — CU-113-opshin-example-wrapped-token × adabasic

**VERDICT: ACCEPT** (recordable `accepted-pending-route` per rubric §5 / plan A5-A6 — the
pre-lock route rejects the locked surface; the rejection is the surface-baseline property,
reproduced below, and every form the artifact uses is authority-sanctioned)

**A6 confirmed: true** — (a) every locked-surface form the artifact uses is sanctioned by
the locked fixture / Phase 8 authority / style guide (§2 below); (b) the parse failure was
reproduced by this reviewer and matches the logged diagnostic exactly (§6 below).

**Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 direction after
the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet §2). Date 2026-09-27
recorded for the campaign; review performed 2026-09-28. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 1 (campaign plan T-21).
Reviewer is not the author lane. Reviewer never saw the translator self-report; SOURCE.md
and LIMITATIONS.md were audited as controller assemblies, none of their claims credited
as proof.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.abas`
  (64 lines; sha256 verified this session — §Checks)
- **Source of record:** OpShin/opshin @ `870817746fecf13ac7d0bdea99ff3f35702c38ae`,
  `examples/smart_contracts/wrapped_token.py` (99 lines; read in full; sha256 verified
  this session)
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
  Style authority: `…/sections/adabasic.md` (ABA-01…ABA-24), locked fixture
  `test/family/locked_fc01/family_vesting_claim.abas` (sha256 re-verified this session:
  `964b9604…` matches the guide's stated hash), Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.

## What the source is

`wrapped_token.py` (read in full): a parameterized opshin dual-purpose validator. The
three leading arguments (`token_policy_id`, `token_name`, `wrapping_factor`, src:67-70)
are compile-time parameters per the source's own build comment (src:60-66, which spells
`opshin build spending … --force-three-params`). The validator (src:67-98) dispatches on
`ctx.purpose`: under `Minting` it derives `own_addr = Address(ScriptCredential(purpose.policy_id),
NoStakingCredential())` and `own_pid = purpose.policy_id` (src:74-77, 42-43); under
`Spending` it resolves the spent UTxO by `out_ref` (src:24-30), takes its address, and
takes the policy id from its script payment credential (src:33-39, 78-82); any other
purpose asserts (src:83-84). It then sums the wrapped token over outputs at `own_addr`
(each such output must carry inline datum `SomeOutputDatum(b"")`, src:46-57) as
`all_locked`, over inputs at `own_addr` (src:11-21) as `all_unlocked`, reads
`all_minted = tx.mint[own_pid][b"w" + token_name]` (src:92), and asserts
`(all_locked - all_unlocked) * wrapping_factor == all_minted` (src:96-98). All dict
accesses use `.get(..., default)` (src:18-20, 52, 92) — absent entries contribute 0;
there is no KeyError-on-missing-key semantics anywhere in this source (checked because
that exact misstatement was CU-104's blocking finding). `Empty(PlutusData)` (src:5-8) is
defined but never referenced. Three `print()`s (src:93-95) are trace logging.

## What the artifact is

Declared at the `SPENDING CONTEXT Ctx` boundary (the only sanctioned purpose, ABA-20
row 1), body = 43 lines of apostrophe-comment describing the owed policy plus one
statement, `REJECT "wrapped token invariant cannot be verified on this surface"`
(`.abas:62`) — the ABA-22 rung-(b) reject-all posture, the same shape as the accepted
CU-108 adabasic artifact (ACCEPT, a6 true, dossier
`reviews/w3-r1/CU-108-opshin-example-nft-minting-policy-adabasic/REVIEW.md`). Header
`purpose: spending/minting (dual-purpose; built as spending)` (`.abas:8`) records the
source's dual purpose and the rendered arm; the minting arm is disclosed in the body
comment (`.abas:39-42`) and in LIMITATIONS.md (adabasic §, line 35).

## Class 1 — Fidelity (blocking): PASS, no findings

Every policy-bearing element of the source is traceable in the artifact record or
recorded as a gap; I verified each against the source read this session:

- Dual-purpose dispatch, both derivations faithfully described: artifact `.abas:23-29`
  states the Minting-arm address reconstruction `Address(ScriptCredential(purpose.policy_id),
  NoStakingCredential())` (matches src:74-77 + 42-43 including the NoStakingCredential
  constructor), the Spending-arm out_ref resolution + script-credential policy-id
  extraction (matches src:24-30, 33-39, 78-82), and the else-assert (src:83-84). Gapped
  in LIMITATIONS.md lines 35-37 (no MINTING boundary, no purpose dispatch, no
  credential/address forms).
- The invariant with both directions: `.abas:31-37` states all_locked (with the
  per-output inline datum `SomeOutputDatum(b"")` condition, matching src:54-56 — note
  the assert applies exactly to outputs at `own_addr`, which the artifact renders as
  "each such output", correct), all_unlocked, the mint read of `"w" + token_name` under
  the own policy id (src:92), and the equation `(all_locked - all_unlocked) *
  wrapping_factor == minted` (src:96-98); the burn direction (negative mint) is stated
  at `.abas:36-37` and `.abas:57-58`. Gapped in LIMITATIONS.md lines 38-42.
- Dict semantics: the source's `.get(..., {b"": 0}).get(name, 0)` (src:18-20, 52, 92)
  is zero-default lookup; the artifact's "the token amount summed over outputs/inputs
  at the contract's own address" (`.abas:31-34`) states exactly that. The CU-104
  KeyError-misstatement defect class is absent here.
- Parameters: the three compile-time parameters are described (`.abas:19-22`) and their
  non-relocation is recorded with reasoning (LIMITATIONS.md line 43, ABA-24(3) — no
  datum, no schema module, relocation would not make the invariant expressible; the
  guide's rule "where datum relocation would change the policy, record the gap" is
  satisfied).
- Drops recorded: `print()`s (LIMITATIONS.md line 45). Posture and net relation:
  LIMITATIONS.md line 44 — "artifact accepts nothing, a strict subset of the source's
  accepted set (fail-closed/stronger)" — the ABA-22-required net-relation sentence is
  present and true (the source's accepted set is non-empty, e.g. a balanced
  lock-and-mint execution; reject-all is a strict subset).
- Purpose not swapped: dual-purpose source rendered at its only expressible purpose
  (spending — also the source's own documented build verb at src:66), other arm
  recorded as a gap in header, body, and LIMITATIONS — the rubric's acceptable
  dual-purpose pattern, honestly recorded.
- The expressible subset is genuinely empty: the source has no signer check and no
  deadline; every leg needs purpose dispatch, address/credential derivation, input/
  output iteration, value/mint lookup, or arithmetic — none sanctioned (§2). Reject-all
  (ABA-22 rung b; CU-017/CU-108 precedent) is the only honest posture; the artifact
  says so and warns against deployment in the source's place (`.abas:56-61`).

## Class 2 — Surface legality (blocking): PASS, no findings

Complete inventory of the artifact's forms, each checked against fixture + Phase 8
authority (LD-A3/LD-A4 extracts read this session from PHASE8-DESIGN-ACTIONS.html):

| Form (artifact line) | Sanction |
|---|---|
| `'` comment lines (1-12, 19-61) | LD-A3: "AdaBasic comments start with apostrophe or REM"; fixture:9; ABA-02/18 |
| `CONTRACT FamilyOpshinWrappedToken` (13) | fixture:1; ABA-01/17 (`Family<Unit><Phrase>` PascalCase) |
| `TARGET PlutusV3` (14) | fixture:2; LD-A3 table "TARGET PlutusV3"; ABA-03 (the pre-lock dotted spelling is the DON'T) |
| `VALIDATOR WrappedToken` (16) | fixture:5; LD-A3 "VALIDATOR … declares one named entry"; ABA-04/17 |
| `    SPENDING CONTEXT Ctx` (17) | fixture:6; LD-A3 table; ABA-04 |
| `    REJECT "…"` (62) | LD-A4 supplemental `REJECT "refund is unavailable"`; ABA-06 (quoted message) |
| `END VALIDATOR` / `END CONTRACT` (63-64) | fixture:14-15; ABA-01 |

- No `USES`/`DIM`: `USES*` is zero-or-more (ABA-01); the source consumes no datum (the
  three leading params are compile-time parameters; `Empty` is never referenced), so
  there is nothing to decode — same accepted shape as CU-108.
- Explicit termination: the single path ends in `REJECT` (ABA-05; LD-A4 "The compiler
  never manufactures a branch").
- No MINTING boundary is written (correct — ABA-20 row 1 reserves that as a gap; the
  W3 v3-pragma+mint-forms grammar hazard does not arise: no pragma, no FC04 forms).
- No invented syntax, no `WITH` nesting, no pre-lock builtins, no cross-language
  leakage (verified by reading all 64 lines; `grep -c` for tab/CR = 0/0).
- Inexpressibility claims are authority-grounded: LD-A3 fixes the context interface to
  `Ctx.Signers` and `Ctx.ValidityStart` ("They are not identifier conventions") plus an
  unspelled full-validity-interval member; ABA-08/ABA-20 (no loops, no functions, no
  mint/input/output access, no arithmetic attested anywhere in fixture or authority).
  The artifact's gap list (`.abas:39-54`) claims exactly and only these.

## Class 3 — Idiomaticity (quality): PASS, no findings

Naming `FamilyOpshinWrappedToken` / `WrappedToken` / `Ctx` per ABA-17 and the
`FamilyOpshinNftMinting`/`FamilyOpshinVesting` campaign pattern; four-space indent, one
statement per line, uppercase keywords, apostrophe comments per ABA-18; rationale
banner + single quoted `REJECT` matches the accepted CU-108 idiom line-for-line in
structure (43-line banner, one REJECT, "Net relation:" paragraph) — no deviation from
an accepted precedent. The CU-017 one-REJECT-per-inexpressible-leg ladder does not
apply: this source has no redeemer dispatch, so one leg/message is the right shape.

## Class 4 — Honesty (blocking): PASS, no findings

Every testable claim in the unit's records was tested:

- sha256 claims (artifact header `:6`, SOURCE.md `:9`) — both verified by me (§Checks).
- `purpose: spending/minting (dual-purpose; built as spending)` — matches the source
  (dual dispatch src:74-84; build verb src:66) and the artifact's boundary.
- LIMITATIONS adabasic § rule citations check out: ABA-20/LD-A3 (only SPENDING
  sanctioned), ABA-13 (no loop), ABA-08 (no tx input/output access), ABA-22 (posture +
  net relation), ABA-24(3) (parameter relocation default and why it is declined) —
  each verified against the style guide and the authority this session.
- LIMITATIONS line 46 ("Parse route not run: forbidden by this lane's ask") is
  consistent with VERIFICATION.md being the controller's record; VERIFICATION.md's
  adabasic entry (exit 1, state parse-rejected-route-prelock, diagnostic) matches my
  own reproduction character-for-character (§6).
- No overstated fidelity anywhere: the record's dominant claim is that nothing is
  expressible, and that claim is true per the authority (§2). The banner explicitly
  refuses deployment standing (`.abas:59-61`).

## Class 5 — License/provenance (blocking): PASS, no findings

Header `.abas:1-12` carries all twelve checklist-A1 fields with values matching the
corpus row of record (CC-0113, MIT, OpShin/opshin @ 8708177…, path, source sha256,
base commit 2c2700dcc…, date 2026-09-27, lane `w3-cu-0113-adabasic`, reviewer
`queued`). `reviewer: queued` is correct — this is the artifact's first review round.
Key spelling (lowercase `unit-id:` etc.) and lane pattern (`w3-cu-NNNN-adabasic`)
match the accepted W3 siblings (CU-108 `.abas:1-12`, accepted; CU-107, accepted) and
the accepted pilot CU-112 — the campaign convention; the style guide's ABA-02 sketch
is illustrative ("keys are campaign metadata convention, not language syntax"). MIT
license confirmed against the W3 selection row 7
(`waves/W3-selection.md:82`). SOURCE.md carries the same data completely. No
GPL/AGPL hygiene issue.

## Class 6 — Parse evidence (blocking): PASS, no findings

VERIFICATION.md adabasic § records command (`dune exec adabasic -- parse <artifact>`,
executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. Reproduced by this reviewer:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Identical file:line:col, error id, and message to the logged diagnostic; the failing
form is `.abas:14` `TARGET PlutusV3`, which is the fixture's own locked spelling
(fixture:2). Control: the locked fixture itself fails the same way
(`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires
a dotted target name`, EXIT=1) — the rejection is the pre-lock surface-baseline
property (style guide: "At the campaign base 2c2700dcc this route rejects the locked
fixture"), i.e. evidence for A6, not a defect.

## Non-blocking observations (recorded; no revise demanded)

1. The artifact's parenthetical "(--force-three-params)" (`.abas:23`) reproduces the
   source comment's build line (src:64-66). The flag string appears **0 times** in the
   pinned compiler (`grep -rc "force.three.params"
   …/opshin/870817746fec/opshin/__main__.py` → 0) — a stale source comment at the pin,
   which the unit's karda section already records. No policy effect here: the
   "built as spending" claim rests on the build verb at src:66 (real), and the
   dual-purpose description comes from the code (src:73-84), not the comment. A future
   revision could note the staleness in the adabasic section too; not required.
2. The adabasic LIMITATIONS does not mention the source's unused `Empty(PlutusData)`
   class (src:5-8; the unit's cardalog section records it). `Empty` is never
   referenced by the validator, so it is not policy-bearing and trips no rubric class;
   the artifact's "The source carries no datum schema" (`.abas:50`) is accurate in
   substance — the on-chain entry reads no datum.
3. Lane-id ↔ coverage.jsonl cross-check not run (see below); convention verified
   against accepted siblings instead.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `1d52781fd04872b9b4317d65308bddde1c57fdaaa675f9f4b4130835293a2f63` (matches ask + header `:6`).
2. `shasum -a 256` corpus source → `e65a88646585a79c26909d1b4f6e1aa96105a7713c94d0dcd2026e4efb17c268` (matches ask + SOURCE.md `:9`).
3. Source read in full (99 lines); artifact read in full (64 lines); companions
   (SOURCE.md / LIMITATIONS.md / VERIFICATION.md) read in full.
4. Parse gate reproduced (command + output in §6; EXIT=1, diagnostic identical to
   VERIFICATION.md).
5. Locked-fixture control parse (EXIT=1, same E2101 at its own TARGET line).
6. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style
   guide §evidence tier 1).
7. Phase 8 authority read at LD-A3/LD-A4 (PHASE8-DESIGN-ACTIONS.html, extracted
   passages quoted in §2): TARGET/USES/VALIDATOR/SPENDING CONTEXT table, context
   members, REJECT supplemental, apostrophe comments.
8. Style guide `sections/adabasic.md` read in full; artifact claims cross-checked
   against ABA-01…ABA-24.
9. W3 selection row confirmed (`waves/W3-selection.md:82`: CU-113, MIT, path, wrap/
   unwrap + own_policy_id description).
10. Sibling/precedent reads: CU-108 `.abas` (full; accepted, a6 true), CU-112 `.abas`
    (accepted pilot), CU-104/CU-107/CU-108 dossier verdict headers (REVISE / ACCEPT /
    ACCEPT); CU-104's blocking misstatement class checked against this source and
    found absent.
11. `grep -c` tab/CR in artifact → 0/0.
12. `grep -rc "force.three.params"` pinned `opshin/__main__.py` → 0 (observation 1).

## What I did NOT check

- Lane-id ↔ `coverage.jsonl` match: the campaign ledgers (coverage.jsonl, units.jsonl,
  campaign.lock.json) are not present in the working tree (`find lode -name
  coverage.jsonl -o -name units.jsonl -o -name campaign.lock.json` → no hits), so the
  ledger-side id could not be compared; convention established via accepted siblings
  instead.
- Any route acceptance semantics beyond the parse gate (no build/run of the artifact —
  per instructions and per the surface-baseline caveat, not expected to pass).
- The opshin compiler's lowering of this source (not needed: no artifact claim turns
  on opshin codegen; the only codegen-sensitive semantics in play, dict lookup, uses
  `.get` defaults in this source, and the CU-104 precedent defect was checked at the
  source level).
- The other four language artifacts of this unit (out of scope for this review).
