# REVIEW — CU-011-cardano-foundation-template-crowdfund-ai × cardalog (W2 round 2, FINAL)

**Verdict: ACCEPT** (coverage: **accepted-pending-route**). Both round-1 corrections
verified applied exactly; all six rubric classes pass on the revised bytes. A6
**confirmed**: every locked-surface form is authority-sanctioned and the parse
failure is reproduced and logged (pre-lock route register, not an artifact defect).
Round 2 of the ≤2 revise-round law (plan L-5) — this verdict is final for this
artifact.

**Reviewer:** moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max — review provider per the user's 2026-09-24 third substitution
(CLAUDE.md). Review date 2026-09-26; campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W2 RE-REVIEW round 2 (campaign plan L-5).

**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.clog`
sha256 `8d9719dbff0ef9b1ff40f02d9c18364356ee77d9c8fb0bf397b5a4e12cc346e4` (verified
this session with `shasum -a 256`; matches the ask's recorded value, see SHA256SUMS).

**Round-1 baseline bytes:** the pre-revise blob (`git show 811403f23~1:<artifact>`)
hashes to `b35e756ebf3df6e38c65f36bbe21a1a9a88fb97e5e927d876f73cf860e9a0b13` —
exactly the round-1 dossier's pinned sha256, so the diff below is against the exact
bytes the round-1 reviewer scored.

**Source of record:** `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/crowdfund/onchain/aiken/validators/crowdfund.ak`
sha256 `a2a83372428f20a4858d15f14b4ce10720770f3a9cfc73fa086e18528b7e2d31` (re-verified
this session; unchanged, matches artifact header :6 and SOURCE.md :9).

---

## Round-1 correction verification

The revise commit `811403f23` changed exactly two files in this unit
(`git diff --stat 811403f23~1 811403f23 -- <unit dir>`): the `.clog` (2 lines) and
`VERIFICATION.md` (regeneration banner, 1 line). SOURCE.md and LIMITATIONS.md are
untouched.

### F-1 (class 2, blocking in round 1) — CORRECTED, precedent-verbatim option applied

Round-1 prescription: swap goals 2 and 3 of the `crowdfund_spend` body so the
`in`-mode deployment test follows the signatory enumeration. The revised body
(`CU-011-….clog:191-196`) reads:

```prolog
    selected_withdraw(Action),
    tx_signer(TxInfo, Beneficiary),
    crowdfund_beneficiary(Beneficiary),
    crowdfund_deadline(Deadline),
    tx_validity_start(TxInfo, From),
    From > Deadline.
```

This is the round-1 "exact correction (minimal, precedent-verbatim)" verbatim — the
diff shows the two lines transposed and nothing else in the clause. Mode consistency
under LD-D3 restored: `tx_signer/2` enumerates signatories
(`:- traversal_bound(tx_signer/2, signatories_of(1))` at `:134`, CLG-13) producing
`Beneficiary`, then `crowdfund_beneficiary/1` (`payment_key_hash, in`, semidet,
`:159-161`) consumes it bound. Precedents re-verified this session:

- CU-019 `.clog:93-95`: `selected_create_product(Action), tx_signer(TxInfo, Owner),
  factory_owner(Owner).` — identical producer-before-test shape with an
  `in`/semidet clauseless deployment relation declared at `:70-72`.
- CU-039 `.clog:157-158` (and `:174-175`): `tx_signer(TxInfo, Owner),
  vault_owner(Owner).` — same order.

Declarations, comments, and the header's stated semantics (`:144-145`,
"consumes a key (in)") are unchanged and now agree with the call order.

### F-2 (class 5, minor in round 1) — CORRECTED

Artifact header `:10` now reads `% date: 2026-09-26` (was `2026-09-24`), agreeing
with SOURCE.md `:12` ("**Translation date:** 2026-09-26") and the W2 authoring
commit date. The diff confirms this is the only header line touched. (The adabasic
lane's LIMITATIONS lane-uncertainties paragraph still narrates the ask-induced
2026-09-24 value as historical disclosure; that is the sibling lane's self-report,
not this artifact's provenance, and was not part of F-2's correction scope.)

---

## Per-class re-scores on the revised artifact

### 1. Fidelity (blocking) — PASS

The revise delta touches only the WITHDRAW clause's goal order and the header date;
the expressed conjunct set is unchanged: redeemer tag selection
(`selected_withdraw/1` over Constr 1, `:170-172`), beneficiary signature
(`tx_signer` + `crowdfund_beneficiary`, `:192-193` ← source `key_signed(
extra_signatories, beneficiary)`, crowdfund.ak:49 — re-read this session at
crowdfund.ak:46-50), strict post-deadline clock (`tx_validity_start` + `From >
Deadline`, `:194-196` ← `valid_after(validity_range, deadline)`, crowdfund.ak:47).
The dropped goal gate (`assets.lovelace_of(spent_utxo.output.value) >= goal`,
crowdfund.ak:48 — re-read this session) remains recorded in the header (`:67-76`)
and LIMITATIONS cardalog bullet 1 with the correct net-weaker direction. Round 1's
full 129-line source trace (parameters, datum, redeemer tags, WITHDRAW/RECLAIM/
DONATE legs, dust leg, find_input, else-fail, CLG-17 net relation) stands: the
delta neither adds nor drops a policy-bearing element. The goal-order swap is
conjunct order inside a conjunction — no acceptance-set change.

### 2. Surface legality (blocking) — PASS

The sole round-1 unsanctioned composition (F-1) is repaired to the exact
CU-019/CU-039 form. All other forms were verified sanctioned in round 1 and are
byte-unchanged: `module/2` + export list, `use_module(cardano_plutus_v3)`, datum
module, `plutus(v3)`, `export_validator/1`, `traversal_bound/2` (locked fixture
skeleton `test/family/locked_fc01/family_vesting_claim.clog:1-7`, CLG-02);
LD-D3-sanctioned `predicate/argument/determinism` directives; FC05 tag-fact idiom
(CLG-08); nested `script_context/spending_script/just(crowdfund_datum(_))` head
(CLG-04); named ignores (CLG-05); imported relations not re-declared; strict `From
> Deadline` (CLG-16). No cut/negation/aggregates/pseudo-imports/embedded UPLC;
percent comments only. No finding.

### 3. Idiomaticity (quality) — PASS

The corrected goal order now matches the accepted corpus idiom verbatim
(producer-before-test, CU-019/CU-039). Round 1 found no other class-3 deviation;
the rest of the artifact is byte-unchanged (skeleton order, snake_case
policy-descriptive names, per-leg comment blocks naming source lines). No finding.

### 4. Honesty (blocking) — PASS

Round 1 verified every testable claim in SOURCE.md / LIMITATIONS.md / the header
against reality. The delta introduces one new claim — VERIFICATION.md's
"regenerated after W2 revise round 1" banner and re-run rows — and its cardalog row
(command, exit 1, `parse-rejected-route-prelock`, diagnostic at `:128:59`) matches
my own reproduction this session byte-for-byte (below). No overstated fidelity, no
missing limitation, no fake verification data. No finding.

### 5. License/provenance (blocking) — PASS

F-2 reconciled (header `:10` = SOURCE.md `:12` = 2026-09-26). The rest of the A1
header block is byte-unchanged from the round-1-verified state: unit-id, corpus-row
CC-0011, source-repo, pinned commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`,
source path, source sha256 (re-verified this session, exact match), license MIT
(round 1 independently verified the corpus LICENSE file), purpose spending, base
commit, lane `w2-cu-0011-cardalog`, reviewer `queued`. No finding.

### 6. Parse evidence (blocking) — PASS; A6 CONFIRMED

VERIFICATION.md (regenerated 2026-09-26) cardalog row records command, exit 1,
mechanical state `parse-rejected-route-prelock`, and the diagnostic. My own
reproduction this session, from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.clog:128:59-128:59: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md and to the ask's recorded mechanical state. The
byte at `:128:59` is the `[` of the locked `module/2` export list (verified:
`awk 'NR==128{print index($0,"["), length($0)}'` → `59 79`; `cut -c59` → `[`).
The rejection is the pre-lock route register: the byte-locked fixture fails the same
route the same way —

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

Both reject at the sanctioned locked `module/2` export-list `[` (style guide §"two
surface strata", HARNESS.md baseline). With F-1 repaired, every locked-surface form
in the artifact is authority-sanctioned (class 2 above) and the parse failure is
reproduced and logged — per plan A6/§5 of the rubric, **a6_confirmed = true**, and
coverage records as **accepted-pending-route**.

---

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact> <corpus source>` — artifact
   `8d9719dbff0ef9b1ff40f02d9c18364356ee77d9c8fb0bf397b5a4e12cc346e4` (matches ask);
   source `a2a83372428f20a4858d15f14b4ce10720770f3a9cfc73fa086e18528b7e2d31`
   (matches ask, header :6, SOURCE.md :9).
2. `git show 811403f23~1:<artifact> | shasum -a 256` → `b35e756e…` — ties the
   round-1 pinned bytes to the pre-revise blob, so the correction diff is exact.
3. `git diff 811403f23~1 811403f23 -- <unit dir>` (+ `--stat`) — exactly two files
   changed: `.clog` (date line; goal transposition) and VERIFICATION.md
   (regeneration banner). SOURCE.md / LIMITATIONS.md untouched.
4. `_build/install/default/bin/cardalog check <artifact>` — exit 1, diagnostic
   `CLOG-LC2-E-PARSE …:128:59-128:59: invalid character '['` (byte-identical to
   VERIFICATION.md).
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   — exit 1, same error class at `:1:33` (pre-lock route register confirmed).
6. Byte-at-diagnostic check: `cut -c59` on artifact line 128 → `[`; `awk` index →
   column 59, line length 79.
7. Full read: rubric; round-1 dossier REVIEW.md + SHA256SUMS; revised artifact
   (203 lines per round-1 count; `wc -l` 202 + trailing newline); SOURCE.md;
   LIMITATIONS.md; VERIFICATION.md.
8. Source re-read (corpus, read-only): crowdfund.ak:40-50 WITHDRAW arm
   (`valid_after` :47, goal gate :48, `key_signed` :49) — fidelity of the
   reordered clause re-verified; source unchanged since round 1 (sha256 match).
9. Precedent re-verification: CU-019 `.clog:70-72` (declarations) and `:93-95`
   (`selected_create_product, tx_signer, factory_owner` order); CU-039 `.clog`
   `:157-158`, `:174-175` (`tx_signer` before `vault_owner`).
10. Hygiene (perl/awk/xxd): no non-ASCII, no tabs, no trailing whitespace, final
    newline present (last byte 0x0a); max line length 81 (line 6, sha256 header) —
    unchanged from round 1.

## What I did NOT check

- I did not build or run `dune build`/`make` (prohibited by the ask); the parse
  check used the prebuilt `_build/install/default/bin/cardalog`, which existed and
  ran.
- I did not execute any corpus code (read-only inspection only).
- I did not re-audit claims whose verification in round 1 covers byte-unchanged
  content beyond spot re-reads (vodka pin, driver citations, backend narrowing
  lines): the revise delta is two lines, both verified here, and the source sha256
  is unchanged, so round-1 verifications of unchanged content carry over.
- The mode-checker behavior behind LD-D3 is not executable at the base commit
  (route is pre-lock); the F-1 repair is judged on the authority text and the
  accepted corpus idiom (CU-019/CU-039), not on a run.
- Campaign ledger rows were not touched or audited (forbidden to modify; not needed
  for the verdict).
