# W7 r1 senior review — CU-057-fluidswaps × cardalog

- **Verdict: REVISE** (one finding, exact correction below; no REJECT grounds)
- **a6_confirmed: true** (every locked-surface form authority-sanctioned; parse failure
  reproduced and logged — see §6)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-30.
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W7 review round 1
  (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.clog`
  — sha256 `61344da2d2114e978f6a7b6b005190fd323737eff776957d1e2d534852bcb5e5`
  (my own `shasum -a 256`, matches the ask and coverage.jsonl row 660).
- **Source of record:** `validators/swap.ak` @ `FluidTokens/ft-cardano-fluidswaps-sc`
  pin `cf50edf86ffce037a2337ea834bc7d11a7079b56` — sha256
  `3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02`
  (my own `shasum -a 256`, matches the ask). Read in full (131 lines).
- Bias control: the translator's self-report was not requested or reconstructed;
  SOURCE.md/LIMITATIONS.md claims were audited against reality, none credited as proof.

---

## 1. Fidelity (blocking) — PASS (one wording defect routed to class 4, §4/F-1)

Every policy-bearing element of `swap.ak` accounted for:

| Source element | Evidence | Disposition in artifact |
|---|---|---|
| 5 validator params, application order (swap.ak:13-17) | read myself | relocated to datum in same order: `swap_datum(_HashedPassword, Owner, _OwnerExternalChainPubkey, Deadline, _ExternalUserChainPubkey)` (.clog:155-158); CLG-19.3 default, disclosed in header (.clog:72-90) AND LIMITATIONS.md:81 |
| `spend(...)` + `else(_) { fail }` (swap.ak:19-24, 52-54) | read myself | spending purpose in head via `spending_script/2` (.clog:154); other purposes = ordinary clause failure, disclosed (.clog:22-24) |
| Redeemer `Claim{preimage,signature}`=Constr 0, `Cancel`=Constr 1 | verified in `lib/redeemer.ak:16-19` (corpus snapshot) | `claim_tag(0).` `cancel_tag(1).` (.clog:138-139), declaration order preserved |
| Claim: `sha2_256(preimage) == hashed_password` (swap.ak:29) | read myself | recorded gap, LIMITATIONS.md:77; header .clog:32-33 |
| BTC framing: 1-byte BE length, `#"18"` ++ magic_btc, double sha2_256 (swap.ak:65-81) | read myself; `lib/constants.ak:1-2` = `@"Bitcoin Signed Message:\n"` (read myself) | recorded gap, LIMITATIONS.md:78; header .clog:33-36 accurate |
| ETH framing: decimal-string length, `#"19"` ++ magic_eth, keccak_256 (swap.ak:83-97) | read myself; `lib/constants.ak:4-5` = `@"Ethereum Signed Message:\n"` (read myself) | recorded gap, LIMITATIONS.md:79; header .clog:37-39 accurate |
| `or {` two secp256k1 verifies `}` (swap.ak:30-41, 99-101) | read myself | recorded gap incl. disjunction outside locked form list, LIMITATIONS.md:80; header .clog:40-49 |
| Claim leg posture | — | CLG-17(b) fail-closed: `claim_tag(0)` kept, NO clause selects it (.clog:124-127,138-139) — exactly the accepted CU-017 `deposit_tag` ladder (CU-017 .clog:36-63, read myself). A tag-only clause would accept unverified fund release; rung (b) is the sanctioned choice |
| Cancel: `validate_swap_expired` raw `begin > deadline` (swap.ak:57-63, 60) | read myself | `tx_validity_start(TxInfo, From), From > Deadline.` (.clog:162-163) — strict family, correct per CLG-16 (source helper spells its own strict `>`); CU-041 accepted precedent `.clog:92-93` uses the identical `From > LockUntil` |
| Cancel: `list.has(self.extra_signatories, owner_ada_pubkey_hash)` (swap.ak:47) | read myself | `tx_signer(TxInfo, Owner)` (.clog:161) — CU-021 accepted `key_signed`→`tx_signer/2` mapping (CU-021 .clog:48,121, read myself) |
| non-finite lower bound `_ -> False` (swap.ak:62) | read myself | relation-without-solution rejection, disclosed (.clog:64-67; LIMITATIONS.md:86) |
| test fixtures `const` + `test validation()` (swap.ak:103-130) | read myself; verified the four consts are referenced ONLY inside the test block, never in the validator body | not translated, no hex fabricated (CLG-10), LIMITATIONS.md:84 — claim verified true |
| `_owner_external_chain_pubkey` unused (swap.ak:15) | read myself | named schema-checked ignore in datum (.clog:156), LIMITATIONS.md:82 |

No silent simplification found: every inexpressible element is in LIMITATIONS.md
with source line cites I verified one by one.

## 2. Surface legality (blocking) — PASS

Form-by-form against the locked fixture `test/family/locked_fc01/family_vesting_claim.clog`
(read in full) and authorities:

- Directive skeleton .clog:114-120 is byte-order-identical in shape to fixture:1-7
  (`module/2`, `use_module(cardano_plutus_v3)`, `use_module(swap_datum_v1)`,
  `plutus(v3)`, `export_validator(swap/1)`, `traversal_bound(tx_signer/2,
  signatories_of(1))`).
- `:- predicate/1`, `:- argument/4`, `:- determinism/2` (.clog:128-136): LD-D3
  authority-sanctioned supplemental forms (Phase 8 authority grepped this session:
  "Use Prolog-shaped directives. Do not import Mercury declaration syntax");
  489 `argument(..., integer, ...)` uses across accepted corpus `.clog` artifacts
  (grep this session); identical to accepted CU-017 .clog:36-50.
- `tx_redeemer_constr/1` (.clog:142): pre-lock attested (FC05 `dispatch.clog:7,15`,
  read this session), pending-route recorded LIMITATIONS.md:85.
- Head shape `swap(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef,
  just(swap_datum(...)))))` (.clog:150-158): fixture:10-17 form; named ignores
  each used once (CLG-04/CLG-05).
- No invented syntax: grep for `;` `->` `!` `once` `findall` `forall` `bagof`
  `setof` `\+` `not(` `assert` `retract` `call(` `=..` `:- purpose(` outside `%`
  comments returned nothing (command logged in §Checks). Percent comments only
  (CLG-01); no cross-language leakage.
- The route rejection is the locked-surface class, not a defect: exit 1 at the
  module export-list `[` (.clog:114:29) — the same `invalid character '['`
  rejection the locked fixture itself takes (HARNESS.md baseline,
  `lode/language-family/corpus-translation-2026-09-17/HARNESS.md:74`).

## 3. Idiomaticity (quality) — PASS, no findings

Module name `cu057_fluidswaps` follows the campaign convention (40+ accepted
artifacts: `cuNNN_<unit-slug-snake>`, grep this session); datum module
`swap_datum_v1` follows the fixture's `<contract>_datum_v1`; entry `swap/1`
mirrors the source validator name as CU-017's `escrow/1` does; the tag ladder
mirrors CU-017/FC05 exactly; comparison spelled `From > Deadline` var-on-left as
the fixture spells `From >= Deadline`; header provenance block + explanatory
comments match campaign layout. Reads like the canonical family style.

## 4. Honesty (blocking) — ONE FINDING → REVISE

**F-1 (class 4, REVISE): the net-acceptance-relation label is wrong — "never a
widening" is contradicted by the artifact's own recorded open-bound corner.**

- Header claim (.clog:92-99): "Net acceptance relation (CLG-17): STRICTLY STRONGER
  than the source - a narrowing only, never a widening. ... the Cancel arm is
  neither weaker nor stronger than the source for an output whose datum carries
  the applied instance values".
- The artifact's own LIMITATIONS.md:86 records: "Open-bound edge:
  tx_validity_start/2 exposes the effective closed finite lower bound, so a source
  open lower bound begin == deadline would read one tick differently than the raw
  swap.ak:60 comparison". Working the corner: source raw `begin > deadline` at
  open t == deadline → `deadline > deadline` false → **rejects**; surface
  effective bound t+1 (CLG-16: "open bounds normalize to t + 1 ms";
  `sections/cardalog.md:368-371`) → `t+1 > deadline` true → **accepts**. That is a
  widening input inside Cancel, so "a narrowing only, never a widening" is false;
  and on the decodable-datum scope the artifact's Cancel accepts a superset of the
  source's (weakly weaker), so "neither weaker nor stronger" is also the wrong
  label for that scoped clause — the correct whole-entry label is **neither weaker
  nor stronger** (narrower on Claim and datum-decodability, wider by exactly this
  one corner).
- Accepted precedent for this exact corner class labels it "neither weaker nor
  stronger": CU-040 `.clog:82-91` (read this session) spells both directions;
  this same unit's cabol lane words it "relation neither weaker nor stronger
  (CU-040 corner class)" (LIMITATIONS.md:11). LIMITATIONS.md:83 repeats the wrong
  label ("the disclosed narrowing inside the net strictly-stronger relation").
- CLG-17 law: the net relation must be stated AND correct — the pilot's CU-017
  false "fail-closed" claim was forced to exact wording in round 1
  (`reviews/pilot-t17/REVIEW.md:260`, read this session). Same genus here.
- NOT a REJECT: the divergence itself is honestly recorded with its trigger
  (LIMITATIONS.md:86) and the underlying facts everywhere match the source; this
  is a mislabeled summary sentence, not fabricated or hidden evidence.

**Exact correction for the revise lane (headers and LIMITATIONS):** replace
.clog:92-99's first two sentences and the LIMITATIONS.md:83 "net strictly-stronger
relation" phrase with the corner-class wording, e.g.:

> Net acceptance relation (CLG-17): neither weaker nor stronger than the source.
> Narrower on the Claim leg (every conditionally-accepted Claim rejects here:
> fail-closed tag ladder) and on datum decodability (a spend with no decodable
> 5-field swap_datum rejects here though the source ignores its _datum,
> swap.ak:20); wider by exactly one corner — an open finite lower bound at
> t == deadline rejects in the source (raw `begin > deadline`, swap.ak:60) and
> accepts here (tx_validity_start/2 normalizes the open bound to t+1, LD-D1;
> LIMITATIONS open-bound edge); identical on closed finite bounds and non-spending
> purposes reject in both.

All other audited claims verified true: sha256 claims (recomputed by me), every
swap.ak line citation in header and LIMITATIONS (checked one by one against the
file I read), redeemer.ak/constants.ak citations (files read), README citations
(HTLC "cross-chain atomic swaps", "after the deadline"/"beyond the deadline"
wording found), "no hex literal fabricated" (consts used only by the test block),
CU-017/CU-021/CU-097 precedent references (artifacts exist and say what is
claimed), W7-makeup-selection.md exists.

## 5. License/provenance (blocking) — PASS

Header carries the complete A1 block (unit-id, corpus-row, repo, commit, path,
source-sha256, license, purpose, base-commit, date, lane, reviewer) at .clog:1-12;
SOURCE.md carries the matching record. Lane `w7-cu-0057-cardalog` matches
coverage.jsonl row 660 (read-only). Reviewer field `queued (a senior review is
pending; you never self-accept)` — the parenthetical form is established
convention in accepted artifacts (CU-043/CU-056 .clog:12, identical string), and
per the ask `queued` is correct for a first-round artifact. License `unknown`
recorded verbatim per the user's 2026-09-30 W7 promotion ruling; the disclosure
(not the underlying license question) was judged and matches the ruling. Context
noted, out of scope per the ask: upstream `aiken.toml` declares Apache-2.0 while
the corpus row is empty — no action for this review.

## 6. Parse evidence (blocking) — PASS, reproduced

VERIFICATION.md (cardalog section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. I reproduced the gate myself:

```
$ _build/install/default/bin/cardalog check \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.clog:114:29-114:29: invalid character '['
EXIT: 1
```

Identical diagnostic (path, 114:29-114:29, `invalid character '['`) to
VERIFICATION.md's record and coverage.jsonl row 660. The rejected character is
the `[` of `:- module(cu057_fluidswaps, [swap/1]).` — the first locked-surface
form in the file, the same rejection class the locked fixture itself takes
(HARNESS.md:74). Lane honestly recorded it ran no parsers (LIMITATIONS.md:87);
the gate record is controller-owned, consistent with the coverage row.

**A6 determination:** every form used is fixture-attested, authority-sanctioned
supplement, or accepted-corpus precedent (§2), and the parse failure is
reproduced and logged → **a6_confirmed = true**. Post-REVISE, the artifact is a
candidate for accepted-pending-route.

---

## Checks run (this session, this ask)

1. `shasum -a 256` artifact → `61344da2…bcb5e5` (matches ask + coverage.jsonl:660).
2. `shasum -a 256` pinned `validators/swap.ak` → `3cb668dd…c6f02` (matches ask).
3. Read `swap.ak` in full (131 lines); read `lib/redeemer.ak` (19 lines) and
   `lib/constants.ak` (5 lines) — every redeemer/magic citation verified.
4. README.md spot-read (HTLC cross-chain claim; cancel "after/beyond the deadline").
5. `_build/install/default/bin/cardalog check <artifact>` from the repo root →
   exit 1, diagnostic above (§6).
6. Read locked fixture `test/family/locked_fc01/family_vesting_claim.clog` (full).
7. Forbidden-form grep on the artifact (`;`, `->`, `!`, once/findall/forall/bagof/
   setof, `\+`, not/assert/retract/call/=.., `:- purpose(`) outside `%` comments →
   no hits.
8. Precedent greps: module-naming across 40+ accepted `.clog` artifacts;
   `argument(...integer...)` (489 hits); `tx_redeemer_constr` accepted uses;
   CU-017 ladder and CU-021 `key_signed`→`tx_signer/2` (files read); CU-040
   net-relation wording (read); reviewer-field convention (CU-043/CU-056/CU-112/
   CU-201); `waves/W7-makeup-selection.md` and `CU-097-mesh-swap` exist.
9. Phase 8 authority grep (LD-D3 "Prolog-shaped directives") — sanctioned.
10. coverage.jsonl row 660 read (state authored-pending-review, lane, sha, gate).
11. Pilot-t17 REVIEW.md read for the net-relabel precedent treatment.

## Not checked

- The other four languages' cells of this unit (out of scope for this cell); the
  unit-level reconciliation (CLG-18/PAS-20 posture divergence between languages)
  is the controller's item — noted: all five lanes here fail-close/drop the Claim
  leg, so no posture split was observed at the LIMITATIONS level.
- The "5/5 provenance_ok" claim beyond cardalog (verified by me), cabol and
  adabasic (shas cross-checked against coverage.jsonl rows 656/658 — match);
  pascard/karda shas not recomputed.
- Aiken stdlib v2.2.0 `interval.ak` — not vendored in the corpus snapshot; the
  open-bound corner semantics rest on the campaign's pinned ground (CLG-16/LD-D1,
  CU-040 accepted wording) and the artifact's own LIMITATIONS.md:86, not on my
  reading of Aiken source. The source's raw-bound reading itself is unambiguous
  (`bound_type` match, swap.ak:59-61).
- No corpus code executed, no builds/make run (law); the cardalog binary was
  present and ran — no stale-executable finding.
