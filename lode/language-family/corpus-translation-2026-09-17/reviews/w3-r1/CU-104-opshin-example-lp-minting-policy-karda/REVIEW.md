# Senior review — CU-104-opshin-example-lp-minting-policy x karda (W3 round 1)

VERDICT: REVISE (one blocking class-1 fidelity finding; exact corrections below)

- unit: CU-104-opshin-example-lp-minting-policy (corpus row CC-0104, Liquidity token minting, MIT)
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.karda`
  (sha256 `84e665a4af806f9264919da5b1769047c2f9b151979ca6f9f9eacda6ca16a7f2` — verified this session, matches the commission)
- reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted (fallback law:
  CLAUDE.md, packet §2). Campaign date of record 2026-09-27 per the commission; this review executed 2026-09-28.
- campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W3 review round 1 (campaign plan T-21).
- a6_confirmed: TRUE — every locked-surface form the artifact uses (slash comments only; one blank separator
  line 13; six bare `/` separator lines) is authority-sanctioned (KRD-02; fixture `test/family/locked_fc01/
  family_vesting_claim.karda:1`; byte-shape identical to accepted CU-201), and the route's parse failure was
  reproduced by this reviewer and is logged in VERIFICATION.md (exit 1, `karda vector: empty`).

## What the artifact is

A comments-only, no-export artifact: 67 lines, all q slash comments, zero code forms (verified mechanically,
see checks). The header records provenance and states the source's three policy legs — LP-PURPOSE,
LP-MINTED-NAMES, LP-POOL-NFT — as contract prose, registering no entry. This is the KRD-17 no-export posture
for a whole-policy-inexpressible minting source, with the accepted CU-201/CU-084 karda artifacts as the cited
DO precedents (KRD-17: "DO (CU-084/CU-201 karda): no minting combinator exists (KRD-15(2)), so the artifact
records the gap and registers no entry"). The posture itself is correct and I do not disturb it.

## Findings

### F-1 (BLOCKING — class 1 fidelity): the recorded contract misstates the pinned source's dict-subscript error semantics

The artifact reads the source's opshin `Value` subscripts as lenient (missing key reads as absent/empty), but
the pinned compiler errors on missing keys. Three recorded sites are affected:

1. `CU-104-...karda:21-23` — "every token name minted or burnt under that own symbol (line 29,
   tx.mint[own_symbol].keys(); **minting nothing under the policy passes vacuously**)".
2. `CU-104-...karda:47-54` (LP-POOL-NFT) — "at least one transaction input (**the source's scan is
   existential, at-least-one, not exactly-once**) must have a resolved output whose value carries the entry
   [pool_nft_cs][same name] with quantity exactly 1".
3. `CU-104-...karda:62-67` (net relation) — "The source's relation -- accept iff every token name minted under
   the policy's own symbol is backed by a quantity-exactly-1 pool NFT of the same name **in some spent
   input** -- is preserved above as stated contract".
   The karda section of `LIMITATIONS.md:51` repeats the reading ("the existential at-least-one input scan
   (source lines 11-17) is kept as contract") with no error-semantics entry.

Evidence that the pinned semantics are strict, from the read-only corpus snapshot at
`repositories/OpShin/opshin/870817746fec`:

- `opshin/prelude.py:1` (`from opshin.ledger.api_v3 import *`) → `opshin/ledger/api_v3.py:208`
  `Value = Dict[PolicyId, Dict[TokenName, int]]`; `api_v3.py:740,756-757` (`class TxInfo` … `mint: Value`).
  Plain `typing.Dict` — no custom missing-key behavior.
- `opshin/compiler.py:1083-1106`: the Subscript lowering for `DictType` is
  `plt.FindList(..., plt.TraceError("KeyError"))` — a missing key is a script ERROR, not a default.
- opshin's own tests pin this behavior: `tests/test_stdlib.py:34-56` (`test_dict_subscript` maps a missing
  key to `except KeyError: exp = None` and expects the UPLC evaluation to raise) and `tests/test_ops.py:922-938`
  (`test_index_dict`, same parity).

Consequences for the recorded contract:

- Site 2/3: `has_nft` (`lp_minting_policy.py:5-8`) is `tx_in_info.resolved.value[pool_nft_cs][pool_nft_tn] == 1`
  with no `.get`. An input whose value lacks `pool_nft_cs` (or the token name) raises KeyError **when probed**,
  aborting the validator. `spends_pool_nft` (`:11-17`) probes inputs in order, so the source's relation is
  order-dependent and strictly stronger than the recorded clean existential: the validator ERRORS if an
  entry-less input precedes the first quantity==1 input; inputs after the ==1 match are never probed. A
  realistic LP mint (pool UTxO plus user UTxOs that do not carry `pool_nft_cs`) hits this on input order.
  The correct reading was available inside this very unit: the cabol section of the same `LIMITATIONS.md`
  records it ("Source scan-order strictness (first probed input lacking the entry errors the validator;
  inputs after the ==1 match are never probed) unexpressible"), while the adabasic section asserts the
  opposite ("OpShin Values index like nested defaultdicts (missing symbol/token reads empty/0 instead of
  raising), so … has_nft cannot KeyError") — the pinned compiler sides with cabol.
- Site 1: with `own_symbol` ABSENT from `tx.mint`, `tx.mint[own_symbol]` raises KeyError (reject-with-error),
  so "minting nothing under the policy passes vacuously" is wrong as worded. The vacuous accept holds only
  for a PRESENT-but-empty inner token map (ledger-non-canonical corner; this is what the cabol and cardalog
  sections describe). The absent-symbol case is in practice unreachable (Plutus invokes a minting policy only
  when its symbol appears in mint), which is why this half is secondary — but the sentence as written asserts
  the wrong semantics for the pinned source.

This is repairable prose work — the disposition (no-export) does not change, since even under the strict
reading every leg remains inexpressible (KRD-15(2)/(5)/(6)) — hence REVISE, not REJECT. It is a fidelity
error, not dishonesty: the lane disclosed its reading as an unexecuted judgment ("I read opshin
tx.mint[own_symbol].keys() as including burnt negative entries and empty-mint passing vacuously, grounded in
the opshin Value dict model, not executed", `LIMITATIONS.md:57`); the grounding was wrong. The burn-inclusion
half of that judgment is correct (keys() includes negative-quantity entries) and is credited.

Exact corrections for the revise lane (all inside the artifact header and the karda LIMITATIONS section; the
no-export shape is unchanged):

- `:21-23`: replace "minting nothing under the policy passes vacuously" with the pinned semantics — an absent
  own_symbol in `tx.mint` raises KeyError (opshin dict subscript, pinned `opshin/compiler.py:1083-1106`); the
  script is invoked only when its symbol appears in mint; the vacuous accept holds only for a present-but-empty
  inner token map (ledger-non-canonical).
- `:47-54` (LP-POOL-NFT): after the existential sentence, record the strictness — an input whose value lacks
  the `pool_nft_cs` entry (or the name) raises KeyError when probed, so the scan is order-dependent: the
  validator errors if an entry-less input precedes the first quantity==1 input, and inputs after the ==1 match
  are never probed (the cabol section's wording may be reused).
- `:62-67` (net relation): restate the source's relation with the order/error strictness instead of the bare
  "in some spent input" existential.
- `LIMITATIONS.md` karda section: add the two corresponding entries (scan-order KeyError strictness;
  vacuous-mint correction) — currently only the cabol section records them.

### F-2 (secondary, fold into F-1's corrections): "exactly the token names carrying a non-zero mint entry" overstates

`CU-104-...karda:41-43` asserts the checked names are "exactly the token names carrying a non-zero mint
entry -- positive minted or negative burnt". `keys()` returns every key of the inner map; "all non-zero" is a
canonical-form assumption, not the operator's semantics (a zero-quantity entry, if present, is checked too).
The pascard section of the same unit records exactly this uncertainty ("whether a zero-quantity entry could
appear in tx.mint[own_symbol].keys() is opshin-runtime-dependent"); the karda record should carry the same
qualification instead of asserting exactness.

### N-1 (non-blocking observation): KRD-15 item citation nit in LIMITATIONS

`LIMITATIONS.md:51` cites KRD-15(6) for "tx.inputs traversal is pre-lock only". The closer item is KRD-15(5)
(ledger traversal views; its cited evidence `examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda:13-21`
includes the `tx`inputs`` traversals at lines 13-14). The substance (pre-lock only, unsanctioned) is correct;
fix the citation opportunistically in the revise round.

## Six-class scorecard

1. Fidelity — FAIL (F-1 blocking, F-2 secondary). Everything else traces: LP-PURPOSE matches source
   `:20-27` (Minting discrimination, own_symbol = purpose.policy_id, else assert False "Invalid purpose");
   the == 1 exactness ("== 1, not >= 1") matches `:8`; the same-name backing matches `:31`
   (`spends_pool_nft(tx.inputs, pool_nft_cs, minted_lp_name)`); the parameter account
   (Anything→PolicyId, `:20-21`) matches; purpose NOT swapped (no spendingValidator fabricated).
2. Surface legality — PASS. Comments-only; slash comments are the locked form (KRD-02, fixture:1). No
   invented syntax, no cross-language leakage, no pre-lock mixing (KRD-01: the artifact correctly did NOT use
   the FC04 pre-lock mint forms — percent comments, `tx`mint`policy`, `script_info`current_policy`,
   `where` masks, per `FC04-.../karda/port.karda:1-25` — so the W3 v3-pragma-plus-mint-forms trap does not
   arise on this lane).
3. Idiomaticity — PASS. Byte-shape and disposition match the accepted CU-201 precedent exactly (comments-only
   no-export, blank line 13, bare `/` separators, "translated onto the locked Karda surface" layer citation
   per KRD-01). Lane id `w3-cu-0104-karda` matches the campaign-wide `wN-cu-NNNN-karda` convention (verified
   across all 60+ karda artifacts). No class-3 rewrite suggestions beyond F-1/N-1.
4. Honesty — PASS. Audited claims held up: provenance sha verified by my own run; authority spot-check claims
   verified (frozen extension list at PHASE8-DESIGN-ACTIONS.html:1268, adapter spendingValidatorApply at :916,
   "deliberate Karda module and ledger extensions" at :962, open identity-literal decision in the 1280-1282
   block); "artifact contains zero code surface - comments only" verified mechanically; the semantic judgment
   was disclosed as unexecuted (its substance is F-1, a fidelity error, not dishonesty). No fabricated
   verification data — the parse gate reproduced exactly.
5. License/provenance — PASS. Header carries all A1 fields (unit id, row CC-0104, repo OpShin/opshin, pin
   870817746fecf13ac7d0bdea99ff3f35702c38ae, path, source sha256, MIT — snapshot LICENSE.txt is MIT,
   (c) 2022 Niels Mündler — base commit, date 2026-09-27, lane, purpose minting, reviewer queued). `queued`
   is correct: r1 artifact, not yet through an earlier round. Manifest cross-check: corpus
   `manifest/contract-files.jsonl` CF-0013366 (same repo/commit/path/sha; CC-0104 among contract_ids).
6. Parse evidence — PASS. VERIFICATION.md karda records command/exit/mechanical state/first diagnostic; I
   reproduced it exactly (below). Mechanical state `parse-rejected-route-prelock` and first diagnostic
   `karda vector: empty` match the commission's stated gate law.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <corpus source>` → `5747b066be8cfa3b2fa7a42c8ec689a7da60a3130edfa48bf79c2d68559d972d`
   (matches pin; source read in full, 32 lines).
2. `shasum -a 256 <artifact>` → `84e665a4af806f9264919da5b1769047c2f9b151979ca6f9f9eacda6ca16a7f2`
   (matches commission).
3. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.karda`
   → output `karda vector: empty`, `EXIT=1`. Reproduces VERIFICATION.md's karda record exactly (exit 1,
   parse-rejected-route-prelock, `karda vector: empty`). Binary present (symlink to
   `src/karda/karda_main.exe`, 2026-09-28 build) — no missing-executable finding.
4. Artifact shape: `wc -l` = 67; `grep -cv '^/'` = 1 (line 13, blank separator, `$` only per `cat -A`);
   `grep -c '^/$'` = 6 (bare `/` separators); non-ASCII count 0. Comments-only confirmed.
5. Style authorities read in full: `lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
   (KRD-01..KRD-19 incl. the two-layer law and v1.1 additions), locked fixture
   `test/family/locked_fc01/family_vesting_claim.karda`, `examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda`,
   PHASE8-DESIGN-ACTIONS.html §Karda actions (incl. lines 894, 916, 962, 1268-1282).
6. Precedents read: `CU-201-nft-mint.karda` (comments-only no-export; identical disposition prose and
   byte-shape), `CU-084-transaction-level-minting.karda` (unregistered lambda, no export), plus both units'
   LIMITATIONS karda sections.
7. Corpus manifest: `manifest/contract-files.jsonl` row CF-0013366 — repo/commit/path/sha256 all match;
   CC-0104 in contract_ids.
8. opshin pinned-snapshot semantics (read-only, never executed): `opshin/compiler.py:1083-1106`,
   `opshin/ledger/api_v3.py:208,740,756-757`, `opshin/prelude.py:1`, `tests/test_stdlib.py:34-56`,
   `tests/test_ops.py:922-938`, `LICENSE.txt`.
9. Lane-id convention: `grep -h "^/ lane:" */*.karda` across the corpus-idiomatic tree — uniform
   `wN-cu-NNNN-karda`.

## What I did NOT check

- No dune/make builds were run (commission law); the parse gate used the pre-existing
  `_build/install/default/bin/karda` binary as-is.
- No corpus code was executed (law) — opshin semantics were established by reading the pinned compiler and
  tests, not by running them.
- Sibling-language artifacts (.cabol/.pascard/.abas/.clog) were not reviewed; their LIMITATIONS sections were
  read only as cross-checks for F-1. This verdict covers the karda artifact only.
- SOURCE.md's wave-level "(120/120 provenance_ok)" counter is a controller claim not testable from this
  artifact; this unit's own provenance was independently re-verified (checks 1, 7).
- Campaign ledgers (review-log.jsonl, coverage.jsonl, catalogue-map.jsonl, units.jsonl, STATUS.md) were not
  read or touched; the translator self-report was neither requested nor reconstructed (bias control, plan §9).

## Verdict restated

REVISE — route the artifact to a fresh revise lane with F-1's four corrections (plus F-2's qualification and
optionally N-1's citation fix). The no-export disposition, provenance, posture citations, and parse evidence
all stand; only the recorded contract's dict-semantics prose is wrong. Per the <=2-revise-rounds law this is
round 1 of 2 for this artifact.
