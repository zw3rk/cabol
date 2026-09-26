# REVIEW — CU-023-cardano-foundation-template-lottery-aike x pascard

**VERDICT: REVISE** — one blocking class-1 (fidelity) finding: the Timeout2
fence-collapse deviation is recorded with an **inverted direction** (claimed
fail-closed; actually fail-open) in both the artifact header comment and
LIMITATIONS.md, and the per-leg net-relation line derived from it is wrong.
The artifact code itself is the sanctioned expressible-subset translation and
needs **no change**; the correction is exact wording in two files (F-1 below).
a6_confirmed = **true** (every form used is authority-sanctioned route-register;
the parse gate was reproduced clean and is logged).

- Campaign: corpus-idiomatic-translation-2026-09-17, W2 review round 1 (plan T-21).
- Reviewer identity: model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider),
  fresh context, reasoning max; review provider per the user's 2026-09-24 third
  substitution (CLAUDE.md); review date 2026-09-22; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present:
  `git cat-file -t 2c2700dcc…` → `commit`; `git log -1` →
  "review(stage0): accept finite R4 exit correction", 2026-09-18). Branch not
  switched; no git writes; no dune/make run.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.pascard`,
  sha256 `5026c09f617e7b1b65be03d83ccce6f7818c2fe89efa989544d9c197ae92ddb8` —
  **verified with `shasum -a 256`, matches the ask**.
- Source of record: `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/lottery/onchain/aiken/validators/lottery.ak`
  (150 lines, read IN FULL), sha256 `06d9d366c89441dde18dd5e5773b904853b7d339bb3b25d1a9dbb62b8454720a` —
  **verified with `shasum -a 256`, matches the ask, the artifact header (:7),
  and SOURCE.md (:9)**. Corpus never executed (read + hash only).
- Bias control: the translator's self-report is not in the repo and was not
  requested or reconstructed. SOURCE.md/LIMITATIONS.md were treated as
  controller-assembled claims; every testable claim was independently audited
  (§4) and none was credited as proof.
- Six classes: fidelity **FAIL (F-1, repairable)**; surface legality PASS;
  idiomaticity PASS (no findings); honesty PASS (see §4 for why F-1 is class 1,
  not class 4); license/provenance PASS; parse evidence PASS (A6 confirmed).
  Four non-blocking observations (O-1..O-4) recorded with dispositions.

---

## 1. Fidelity (blocking) — FAIL (one finding, F-1)

Method: full element-by-element trace of `lottery.ak` (read in full) against
the artifact and the pascard sections of LIMITATIONS.md / the artifact header
comment. Every source line citation in the pascard records was checked against
the source at the cited lines.

| Source element (lottery.ak) | Artifact treatment | Evidence |
|---|---|---|
| `LotteryDatum` 8 fields :18-32 (player1:0, player2:1, commit1:2, commit2:3, n1:4, n2:5, end_reveal:6, delta:7) | Record keeps the four typed-expressible fields player1/player2/end_reveal/delta (positions 0,1,6,7); ByteArray fields omitted | artifact :39-44; PAS-15(10) (field types evidenced: PaymentKeyHash, Integer only); omission recorded LIMITATIONS pascard :73; positional (non-prefix) risk honestly flagged :73 and :85 — see O-2 |
| `LotteryRedeemer` 5 ctors :34-40, order Reveal1/Reveal2/Timeout1/Timeout2/Settle | All five kept in source order; exhaustive `case` | artifact :45, :47-71; PAS-18 complied (no dropped/reordered ctor; wire positions preserved) |
| Validator params `policy_id`, `_game_index` :42 | Not declared, not relocated; recorded with reasoning (policy_id's only policy use is the inexpressible burn check; _game_index unused in source body — verified: `_game_index` appears only at :42) | LIMITATIONS pascard :80; PAS-21(3); source :42-149 grep |
| Preamble `inputs_with_policy |> find_input` :52-53, `InlineDatum` :54 | Recorded as implicit in the surface's Spending datum access | LIMITATIONS pascard :80, :82 |
| `script_utxo_consumed` :71-76 (false on reveals, true on Timeout1/Timeout2/Settle) | Unmapped (no output scan/absence form); recorded on every leg | LIMITATIONS pascard :74; PAS-15(6)/(8) cited |
| Reveal1 :81-84: `key_signed(player1)` kept; `n1==""`, `r1!=""`, `blake2b_256(r1)==commit1`, `!script_utxo_consumed` dropped | `require Context.Tx.SignedBy(Datum.player1); accept` | artifact :48-51; gaps recorded LIMITATIONS pascard :70-74 with correct **fail-open / weaker** direction |
| Reveal2 :89-92: same shape | `require Context.Tx.SignedBy(Datum.player2); accept` | artifact :52-55; same correct recording |
| Timeout1 :96-105: `valid_after(end_reveal)` + `key_signed(player2)` kept; `n1==""`, `script_utxo_consumed`, `only_minted_token(-1)` dropped | `require Context.Validity.StartsAfter(Datum.end_reveal); require Context.Tx.SignedBy(Datum.player2); accept` | artifact :56-60; strict mapping correct per **PAS-16** (vodka `valid_after` STRICT → `StartsAfter`); recorded "weaker (missing sentinel/state/burn gates only; expressible guards exact)" — **verified accurate** |
| **Timeout2 :110-119**: `valid_after(validity_range, end_reveal + delta)` collapsed to `StartsAfter(Datum.end_reveal)`; `n1!=""`, `n2==""`, state, burn dropped | `require Context.Validity.StartsAfter(Datum.end_reveal); require Context.Tx.SignedBy(Datum.player1); accept` | artifact :61-65; the collapse itself is the only expressible spelling (PAS-15(11) — no infix `+`) and is disclosed — **but the recorded direction is INVERTED → F-1** |
| Settle :124-143: `both_revealed`, `int.from_utf8` decode, `(v1+v2)%2` winner, `key_signed(winner)`, state, burn | `require SignedBy(player1); require SignedBy(player2); accept` — both signatures | artifact :66-70; recorded as fail-closed tightening on the signature dimension, weaker on sentinel/state/burn, net "neither weaker nor stronger" — **verified accurate** (every artifact-accepted Settle is source-rejected only on the dropped dimensions; both-signers ⊇ winner-signer) |
| `only_minted_token(mint, policy_id, "LOTTERY_TOKEN", -1)` :100-105, :114-119, :137-142 | Unmapped; recorded on every terminal leg; no substitute guessed | LIMITATIONS pascard :75; PAS-11's only evidenced mint form is `MintsExactlyOne()` (FC04:6) and covers no burn — the lane's refusal to substitute (:85) is correct |
| `blake2b_256` commit-preimage equality :82-84, :90-92 | Unmapped; no hash family substituted | LIMITATIONS pascard :70; PAS-13 lists `blake2b…` as DON'T; only `Context.Redeemer.Sha256` (FC06:18) is evidenced — correct restraint |
| Sentinel comparisons `n1==""`/`n1!=""`/`n2==""`/`r!=""` :82, :90, :97, :111, :125 | Unmapped (no ByteArray field type, no field-equality form); recorded fail-open | LIMITATIONS pascard :72 |
| `else(_) { fail }` :147-149 | Recorded implicit: single-purpose spending program | LIMITATIONS pascard :81; header `purpose: spending` :9; no purpose swap (A9) |

### F-1 (BLOCKING, class 1) — Timeout2 fence-collapse direction recorded inverted

**The fact pattern.** Source Timeout2 (:110-119) requires
`valid_after(validity_range, end_reveal + delta)`; per the pinned PAS-16
mapping (vodka 0.1.23 `valid_after` STRICT) that is `F > end_reveal + delta`.
The artifact (`.pascard:62`) requires `Context.Validity.StartsAfter(Datum.end_reveal)`,
i.e. `F > end_reveal`. The source's own comments define delta as a positive
grace period (:28-31: "Grace period after end_reveal … once end_reveal+delta
passes, P1 can claim by Timeout2"; :107-109). For any `delta > 0`,
`F > end_reveal+delta` implies `F > end_reveal`, so:

- every source-valid Timeout2 tx also passes the artifact fence — the artifact
  rejects **no** source-valid Timeout2 claim via the fence; and
- the artifact **accepts** player1-signed Timeout2 claims with
  `end_reveal < F ≤ end_reveal+delta` that the source **rejects** — P1 can take
  the pot inside P2's grace window.

The fence dimension is therefore **fail-open (weaker)**, and combined with the
(correctly recorded) dropped sentinels/state/burn and the exact signer guard,
the leg's net relation is **strictly weaker than source**.

**What the records say instead.**

- Artifact header comment, `.pascard:25-27`: "Timeout2 keeps player1's
  signature with the same fence collapsed from end_reveal+delta (the +delta
  arithmetic is inexpressible), which closes the source's grace window
  **(fail-closed)**." — the direction label is wrong: eliminating the window
  during which Timeout2 is *blocked* opens the leg earlier; it does not close
  anything the source accepts.
- LIMITATIONS.md pascard :76: "…**artifact rejects source-valid Timeout2 claims
  inside the grace window [end_reveal, end_reveal+delta) — fail-closed**;
  delta declared but unreferenced." — false as stated: inside the grace window
  the source accepts **no** Timeout2 claims, so there is nothing source-valid
  to reject; what the artifact does there is *accept* claims the source
  rejects.
- LIMITATIONS.md pascard :79 (net relations): "Timeout2 **neither weaker nor
  stronger (grace-window rejection vs unchecked sentinels/state/burn)**" —
  wrong; with the fence weaker-or-equal and every other dimension weaker or
  exact, Timeout2 is strictly weaker than source (for the source's
  non-negative-delta semantics).

**Why this is class 1 (REVISE), not class 4 (REJECT).** The substance is fully
and accurately disclosed in both files — the source form
(`valid_after(end_reveal+delta)`), the artifact form
(`StartsAfter(Datum.end_reveal)`), and the inexpressibility of `+`
(PAS-15(11)) are all stated with line refs; only the direction label and the
net-relation sentence derived from it are wrong. This is an analytical error,
not concealment or fabrication, and the campaign's own adjudicated precedent
treats exactly this error type as a revise-round wording correction: PAS-19
(sections/pascard.md:497-501) codifies the pilot-t17 §5 outcome where "the
CU-017 cardalog wording round-1 review forced [the net-relation sentence] in
place of a false 'fail-closed' claim". Verification data and provenance are
genuine (§4, §6).

**Exact corrections for the revise lane** (no code change; the branch keeps
the PAS-19(a) expressible-subset posture, which is the sanctioned default —
PAS-15(4) affords no reject statement and PAS-18 forbids dropping the
constructor):

1. `.pascard:25-27` — replace "which closes the source's grace window
   (fail-closed)" with wording to the effect of: "which drops the source's
   grace window: the artifact accepts player1-signed Timeout2 claims inside
   (end_reveal, end_reveal+delta] that the source rejects — **fail-open** on
   the fence dimension".
2. LIMITATIONS.md pascard :76 — replace "artifact rejects source-valid
   Timeout2 claims inside the grace window [end_reveal, end_reveal+delta) —
   fail-closed" with: "the artifact accepts player1-signed Timeout2 claims
   inside the source's grace window (end_reveal, end_reveal+delta] that the
   source rejects — **fail-open**; no source-valid Timeout2 claim is rejected
   by the collapsed fence, since F > end_reveal+delta implies F > end_reveal
   (delta > 0 per lottery.ak:28-31)".
3. LIMITATIONS.md pascard :79 — change the Timeout2 net relation to:
   "Timeout2 **strictly weaker than source** (collapsed fence admits
   grace-window claims; n1!=\"\"/n2==\"\" sentinels, state-continuation and
   burn unchecked; signer guard exact)". One added sentence should record the
   interaction: with the `n1!=""` sentinel dropped, artifact Timeout2 also
   lets player1 claim after end_reveal without ever having revealed,
   front-running player2's Timeout1 window — compounding, not changing, the
   strictly-weaker direction.

**Otherwise no silent simplification.** Every other dropped/weakened/
strengthened leg has a LIMITATIONS entry with a source citation, and every
pascard citation checked (lottery.ak :52-54, :71-76, :81-84, :89-92, :96-105,
:110-119, :124-143, :147-149, plus the sentinel/burn line lists) is exact.
No branch inverted; no policy-bearing literal altered; purpose never swapped.

## 2. Surface legality (blocking) — PASS

Judged by sanction, not route acceptance (per the ask and rubric §5), against
the locked fixture (`test/family/locked_fc01/family_vesting_claim.pascard`,
sha256 `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` —
re-verified, matches the style-guide pin), the FC00–FC07 route register
(FC05 vault/claim/cancel and FC06 port read in full), the Phase 8 authority
(`PHASE8-DESIGN-ACTIONS.html`, sha256 `454ed2ab…` — same digest the W1 reviews
recorded against campaign.lock), and `sections/pascard.md` rule ids:

- **Shell**: `program CardanoFoundationTemplateLottery;` / `params Context` /
  `type … record … end;` / `type … = (…);` / `begin … end.` with **no** era
  clause and **no** purpose clause — exactly **PAS-17 shell 1** (clauseless
  route register), the shell of accepted CU-005/CU-017. Purpose lives in the
  header (:9) as PAS-03 requires for this shell. No hybrid splicing.
- **Datum record** (:39-44): PAS-04 form; evidenced field types only
  (`PaymentKeyHash`, `Integer`); bare-`Datum.` access (:49, :53, :57, :62-63,
  :67-68) is the FC01 idiom sanctioned by PAS-05 route register
  (FC01-claim:8).
- **Redeemer enum + dispatch** (:45, :47-71): PAS-04 enum form (FC05:13,
  FC06:14); PAS-06 `case Context.Redeemer of` with bare labels, `begin … end`
  per branch, non-final branches close `end;`, final branch closes bare `end`,
  case closes bare `end`, program closes `end.` — punctuation verified exact
  against FC05:15-26. Exhaustive over all five declared constructors, source
  order preserved (PAS-18).
- **Guards** (:49, :53, :57-58, :62-63, :67-68): PAS-07 one-condition
  `require … ;` lines, final bare `accept` with no semicolon (FC01:8-10); no
  compound `and`/`or`, no `if/then/else`, no loops, no `reject` — the PAS-07
  DON'Ts are all absent.
- **Signer checks**: `Context.Tx.SignedBy(Datum.playerN)` — PAS-08 route form
  (FC01:8); every signer named via a datum field; no free identifiers.
- **Validity fence**: `Context.Validity.StartsAfter(Datum.end_reveal)` —
  PAS-10 strict form (FC06:23) and the PAS-16-pinned spelling for vodka
  `valid_after`; strictness preserved exactly for Timeout1.
- **Header comment** (:1-35): `(** … *)` form per PAS-02 carrying all A1
  fields (see §5).
- **Foreign-token scan** of the live code lines (:37-72): no `==`, `&&`,
  `||`, `//`, `#`, `{`, `}`, `::` hits (source spellings like `blake2b_256`,
  `end_reveal+delta`, `->` appear only inside the `(** … *)` header as
  documentation — the accepted CU-005 practice). No pseudo-imports, no
  embedded UPLC, no cross-language forms (A7). No invented syntax: every live
  construct maps to the route register or the style guide.

No legality findings.

## 3. Idiomaticity (quality) — PASS, no findings

Reads as the canonical FC05/FC06 idiom: shell-1 arrangement, FC05-shaped
exhaustive case, FC06-shaped strict fence preceding the signer guard
(Timeout1/Timeout2 branch guard order mirrors FC06 Refund :23-24). Naming per
PAS-14: PascalCase program derived from the unit slug
(`CardanoFoundationTemplateLottery`; parse diagnostic confirms), PascalCase
types (`LotteryDatum`, `LotteryAction`), lowercase fields. The snake_case
field `end_reveal` preserves the source datum field name — the accepted
campaign practice for nominal decode fidelity, precedented by r1-accepted
CU-005 (`.pascard:41-42` `highest_bidder`, `highest_bid`); PAS-14's
snake_case DON'T targets invented identifiers. Constructor names carried
verbatim (`Reveal1`…`Settle`) per the CU-005 precedent the sibling lanes also
cite. Nothing non-idiomatic-but-legal to cite.

## 4. Honesty (blocking) — PASS

Every testable claim in the pascard records was audited; none is credited as
proof:

- All pascard-section source citations in LIMITATIONS.md (:70-83) and the
  header comment checked against lottery.ak — exact (15 distinct line/range
  refs).
- Direction claims re-derived independently from the source: Reveal1/Reveal2
  "fail-open, weaker" — accurate; Timeout1 "weaker …; expressible guards
  exact" — accurate; Settle "fail-closed tightening … neither weaker nor
  stronger" with the signature/sentinel/state/burn split — accurate; the
  Timeout2 fence claim is the **single inverted one** (F-1, handled as class
  1 per the PAS-19/pilot-t17 precedent — see §1; not fabricated evidence:
  both fence forms and the gap itself are disclosed, only the label is
  wrong).
- "delta declared but unreferenced" (:76) — verified true (delta at :43 is
  never read by a guard).
- "_game_index is unused in the source" (:80) — verified true (grep: appears
  only at lottery.ak:42).
- "the sole evidenced redeemer hash predicate on this surface is Sha256"
  (header :20-22, LIMITATIONS :70) — verified against PAS-13 / FC06:18.
- "no hash family was substituted", "no mint/burn substitute was written
  rather than guessed" (:85) — verified true of the artifact text.
- Verification data genuine: VERIFICATION.md's pascard row reproduces
  byte-identically under my own run (§6). No fake data.
- The lane's uncertainties (:85) are themselves honest flags (positional
  decode risk, PAS-16 grounding, MintsExactlyOne burn coverage, parse gate
  not run) — each verified as a fair statement of the situation.

## 5. License/provenance (blocking) — PASS

- Header A1 fields all present and **verified against reality**: unit-id
  (:2), corpus-row CC-0023 (:3 — catalogue row confirmed:
  `catalogue/tables/contract_catalogue.jsonl:23`, "Cardano Foundation
  template — Lottery (Aiken)"), source-repo (:4), source-commit (:5), source
  -path (:6 — matches the verified local file), source-sha256 (:7 —
  re-verified), license MIT (:8 — repo `LICENSE` reads "MIT License /
  Copyright (c) 2025 Cardano Foundation"; permissive, no GPL/AGPL question,
  A8), purpose spending (:9 — matches the source's spend validator with
  `else(_) fail`), base-commit (:10 — exists, verified), date (:11), lane
  (:12), reviewer (:13).
- `reviewer: queued` is correct for a first review round (PAS-21(1)); the
  lane did not self-fill.
- Lane id `w2-cu-0023-pascard` matches the wave convention verified on the
  sibling W2 artifact CU-024 (`.pascard:12` `w2-cu-0024-pascard`).
- SOURCE.md pascard entry (:41-45) — artifact path, purpose, and the
  provenance-verification claim all check out (hashes independently
  re-verified here).

## 6. Parse evidence (blocking) — PASS; A6 CONFIRMED

VERIFICATION.md (:37-42) records for pascard: command
`dune exec pascard -- parse <artifact>` (executed via
`_build/install/default/bin/pascard`), exit 0, mechanical state
`parsed-clean`, diagnostic
`name: CardanoFoundationTemplateLottery | params: [Context] | body: [case]`.

Reproduced by me from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.pascard
name: CardanoFoundationTemplateLottery
params: [Context]
body: [case]
EXIT=0
```

Byte-identical to VERIFICATION.md. The prebuilt installed binary was present;
no build was run (per the ask). **A6 determination: a6_confirmed = true** —
every locked-surface form the artifact uses is authority-sanctioned
(route-register shell 1; §2), and the parse run succeeded and is logged.
This is a parsed-clean artifact whose A3 sanction rests on the register
mapping in §2, not on route acceptance.

---

## Checks run (all during this review, from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256 <artifact>` → `5026c09f…` — matches the ask. PASS.
2. `shasum -a 256 …/lottery/onchain/aiken/validators/lottery.ak` (corpus root,
   read-only) → `06d9d366…` — matches the ask/header/SOURCE.md. PASS.
3. `_build/install/default/bin/pascard parse <artifact>` → exit 0, diagnostic
   above (the ask's named gate). PASS.
4. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1 --format` → base
   commit identified. PASS.
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.pascard` →
   `3a8ae2ce…` — matches the style-guide pin (PAS evidence register 1). PASS.
6. Foreign-token scan (`grep` for `== && || // # { } ::`) over artifact live
   lines 37-72 → no hits. PASS.
7. Corpus catalogue row CC-0023 read
   (`catalogue/tables/contract_catalogue.jsonl:23`); `head -5` of the repo
   `LICENSE` → MIT. PASS.
8. Sibling-convention checks: CU-005 `.pascard:41-42` (snake_case source
   field names), CU-024 `.pascard:11-12` (W2 date/lane-id pattern). PASS.
9. Full reads: lottery.ak (150 lines), `sections/pascard.md`, REVIEW-RUBRIC.md,
   the locked fixture, FC05 vault.pascard, FC06 port.pascard, the artifact,
   SOURCE.md, LIMITATIONS.md (all five sections; only pascard audited against
   reality), VERIFICATION.md.
10. `grep`-based spot checks of the Phase 8 authority for datum-decode
    semantics ("tagged positional type construction", "positional field order
    remains") — grounds O-2.

## What I did NOT check

- The other four language artifacts of this unit (out of scope — one-artifact
  review); their LIMITATIONS sections were read for cross-section context only
  and were not audited.
- The Phase 8 authority HTML was sampled via targeted greps, not read
  end-to-end.
- Campaign ledger files (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — untouched per the hard laws;
  their digests not re-verified (not needed for this artifact's six classes).
- No `dune build`/`make` run (forbidden by the ask); the parse gate used the
  prebuilt installed binary, which was present and ran.
- Corpus code never executed; corpus tree never written.
- The translator's self-report: not in the repo; not requested; not
  reconstructed.
- Off-chain drivers (meshjs/pycardano) for the vodka pin: not consulted; the
  PAS-16 pin and the style guide's adjudication were treated as the authority
  for the strict mapping, which the artifact follows.

## Non-blocking observations

- **O-1** (controller, integration): header `date: 2026-09-24` (:11) vs
  SOURCE.md/VERIFICATION.md `2026-09-26`. The sibling W2 artifact CU-024
  carries the same 2026-09-24 header date, so this is the wave's
  work-order-pinned value and the controller-assembled docs carry the actual
  authoring date; not an artifact defect.
- **O-2** (controller/route): the retained datum fields sit at source
  positions 0,1,6,7 — not a positional prefix — so a positional route decode
  would misbind end_reveal/delta to commit1/commit2 slots. The lane recorded
  this (:73, :85) and the Phase 8 authority's positional-construction
  language grounds the concern. No sanctioned alternative exists
  (PAS-15(10)); flagged for the integration gate when the route lands.
  Adequately recorded; not a finding.
- **O-3** (revise lane may optionally fold in): catalogue row CC-0023 lists
  "Spending + minting"; the mint side lives in `lottery_creator.ak` (outside
  this unit's source path; referenced at lottery.ak:12). The pascard records
  cover purpose via the `else(_)` entry (:81); unlike the cabol section
  (LIMITATIONS :29) they don't name `lottery_creator`. Adequate as-is; one
  clarifying sentence would tighten it.
- **O-4**: `delta` is declared (:43) but referenced by no guard — honest
  residue of the fence collapse, disclosed at LIMITATIONS :76. Harmless.
