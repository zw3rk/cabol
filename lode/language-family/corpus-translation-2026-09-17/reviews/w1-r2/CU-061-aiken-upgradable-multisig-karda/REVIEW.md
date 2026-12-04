# REVIEW — CU-061-aiken-upgradable-multisig × karda (W1-r2, FINAL re-review)

**VERDICT: ACCEPT** — both round-1 blocking corrections (F-1 lane token, F-2 date
token) are applied exactly on the revised bytes, the policy body is untouched, and all
six rubric classes pass on my independent re-derivation. **a6_confirmed: true** — every
locked-surface form the artifact uses is authority-sanctioned and the pre-lock route
rejection is reproduced by me and logged in the regenerated VERIFICATION.md, so the
controller records **accepted-pending-route** (route rejects at the base commit; the
artifact must not be weakened to please the pre-lock route). No findings; no third
round needed.

- Review round: W1 RE-REVIEW round 2 (campaign plan T-21/L-5, FINAL revise round),
  after controller-applied revise-round-1 corrections (commit `fccd5ef18`,
  "corpus-idiomatic: W1 revise round 1 (L-5) — 50 artifacts corrected per reviewer
  dossiers, gates re-run", 2026-09-23 22:47:35 +0900). Round-1 verdict for this cell:
  REVISE with exactly two class-5 findings (review-log.jsonl row
  `w1-r1-CU-061-aiken-upgradable-multisig-karda`, my read).

## Reviewer identity

- Model: **GLM-5.3-Flash** (Z.AI individual coding plan, the session model), fresh
  context — the interim review provider per the user's 2026-09-23 directive while the
  qwen3.8-max quota is exhausted (resets 2026-10-04). Reviewer provenance is recorded
  here as GLM-5.3-Flash, not Qwen.
- **Dossier provenance note:** a REVIEW.md/SHA256SUMS pair already existed at these
  dossier paths when this session began (mtimes 2026-09-24 00:35/00:36) from an
  earlier, interrupted incarnation of this same review task. Its content was
  substantively accurate — I re-verified its core claims myself this session (same
  artifact/round-1 pin hashes, same two-token diff, same parse reproduction, same
  authority readings) — but it named **qwen3.8-max** as the reviewer, which is a
  provenance misstatement under the campaign's 2026-09-23 substitution law ("dossiers
  from this window name GLM-5.3-Flash, not Qwen — never misstate reviewer
  provenance"). I have **overwritten both files** with this review: every claim below
  rests on checks I ran in this session, and the hash values I re-derived from the
  prior pair (r1 dossier files, sibling records, aiken.toml, .corpus-provenance.json)
  matched my own computations exactly before I adopted them into SHA256SUMS.
- Date: 2026-09-22 (reviewer identity per dispatch; session executed 2026-09-24 host
  time).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present
  (`git cat-file -t 2c2700dcc…` → `commit`) and equal to
  `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` `"campaign_base_commit"`
  (my grep, line 7).
- Reviewer ≠ author (plan I-6, L-5); fresh spawn per rubric §"Reviewer context". The
  round-1 REVIEW.md is reviewer work product (read to obtain the pinned corrections),
  not translator self-report. Translator self-report not in repo; not requested, not
  reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md treated as claims
  under audit; credited as proof for nothing.
- Writes confined to this dossier directory (`REVIEW.md`, `SHA256SUMS`). No campaign
  ledger modified (all ledger reads read-only). No file under
  `examples/corpus-idiomatic/`, `src/`, `test/`, `Makefile`, or the locked-surface
  migration dossier touched. No `dune build`/`make` run; no corpus code executed
  (corpus root opened read-only); no branch switch; no git add/commit.

## Inputs (sha256 verified this session with `shasum -a 256`; full values in SHA256SUMS)

| Input | sha256 (abbrev) | Status |
|---|---|---|
| Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.karda` (131 newline-terminated lines, pure ASCII — `perl -ne 'print if /[^\x09\x0a\x20-\x7e]/'` → empty) | `9f602a35…538c87` | matches the ask's expected sha exactly; equals the `fccd5ef18` blob (my `git show fccd5ef18:<path> \| shasum -a 256`); matches the re-stamped coverage.jsonl row |
| Round-1 pinned bytes of the same path (`git show 6697c680e:<path>`) | `26bfdf97…6d53a` | matches the round-1 dossier's own SHA256SUMS pin |
| Corpus source of record `…/repositories/Anastasia-Labs/aiken-upgradable-multisig/7cfc472dd011/validators/multisig.ak` (read in full, 41 lines) | `45810b16…667` | matches the ask, artifact header line 6, SOURCE.md:9, units.jsonl `source_sha256`, manifest `contract-files.jsonl` CF-0001831 |
| Corpus libraries read in full for the fidelity re-derivation: `lib/upgradable-multisig/multisig/validation.ak` (223 lines), `…/multisig/utils.ak` (98), `…/types.ak` (24) | `9b3b1379…`, `d6fcc86f…`, `9b6a99de…` | hashed this session |
| Locked fixture `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, read in full) | `ad279f33…` | matches karda.md:5 claim |
| Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (Karda sections read: sed 860–995 — LD-K1/K2/K3 in full; span 1263–1273 for the frozen-contract list) | `454ed2ab…f9bf4` | matches karda.md:8 claim |
| FC03 canonical example `examples/family/contracts/FC03-multisig-threshold/karda/port.karda` (read in full, 34 lines) | `6f90cb2f…` | the KRD-08/KRD-10 "canonical threshold" citation |
| Companions under audit: SOURCE.md, LIMITATIONS.md, VERIFICATION.md (unit directory) | `a6eea794…`, `35e6fd8d…`, `4ab468b7…` | read in full; audited, credited as proof for nothing |
| Style/rubric/template/harness: sections/karda.md, REVIEW-RUBRIC.md, WORK-ORDER-TEMPLATE.md, HARNESS.md | in SHA256SUMS | karda.md and rubric read in full; template reviewer law (:112, :122–123) and HARNESS karda baseline (:73) read |
| Sibling record artifacts spot-checked: CU-144, CU-211, CU-037, CU-207, CU-025 `.karda` | in SHA256SUMS | cited by the artifact as *records*; verified to exist and say what it claims |

## Part 0 — Round-1 corrections verified applied (blocking precondition of this round)

Round-1 dossier (`reviews/w1-r1/CU-061-aiken-upgradable-multisig-karda/REVIEW.md`,
verdict REVISE) issued exactly two corrections, both class 5, both one-token
comment-line edits; its §Class 1–3/6 explicitly required **no body change** ("The
policy body (artifact lines 106–131) requires no change of any kind; any body
'correction' would be wrong").

1. **F-1 applied exactly.** Artifact line 11 now reads `/ lane: w1-cu-061-karda`
   (was `/ lane: w1-cc-0061-karda`). Matches KRD-19(2) unit-based lane ids ("matching
   coverage.jsonl"; KRD-19 committed in `e7d9a30f7`, 2026-09-23 09:12:00 +0900, my
   `git log -1`, i.e. before W1 authoring) and the coverage.jsonl row for this exact
   artifact (`"lane": "w1-cu-061-karda"`, my read).
2. **F-2 applied exactly.** Artifact line 10 now reads `/ date: 2026-09-23`
   (was `/ date: 2026-09-22`). Matches SOURCE.md:12 "**Translation date:** 2026-09-23"
   and the coverage.jsonl row (`"date": "2026-09-23"`).
3. **Nothing else changed.** I hashed the round-1 committed bytes
   (`git show 6697c680e:<path>` → `26bfdf97…`, = the round-1 SHA256SUMS pin) and
   diffed them against the current bytes (`9f602a35…`, = the ask's expected sha): the
   only difference is exactly the two `-/+` line pairs above; the file remains 131
   lines, pure ASCII; `git status --porcelain` on the unit directory → clean, and the
   `fccd5ef18` blob hashes `9f602a35…` (committed = reviewed bytes).
4. **Controller re-gate obligations from round 1 met (A11).** VERIFICATION.md is
   regenerated ("date: 2026-09-23 (regenerated after W1 revise round 1)") and its
   karda section records exit 1 / `parse-rejected-route-prelock` / the
   line-1-column-1 diagnostic on the corrected bytes; coverage.jsonl re-stamped:
   `"artifact_sha256": "9f602a35…538c87"` (current bytes), `"parse_exit": 1`, same
   diagnostic, `"gate_verdict": "OK"`, `"state": "mechanical-gate-passed"`,
   `"revision": "w1-r1-revise (2026-09-23)"`, `"review": "REVISE (W1 round 1) —
   corrections applied; round-2 re-review queued"` (my read of the CU-061 karda row).
5. **Companion churn is out of karda scope.** My `git diff 6697c680e fccd5ef18` over
   the unit directory touches LIMITATIONS.md only in its cardalog and pascard
   sections and VERIFICATION.md only in its header date line and pascard gate rows;
   SOURCE.md is byte-unchanged (`a6eea794…` before and after). The karda section of
   LIMITATIONS.md and the karda rows of VERIFICATION.md are byte-identical to the
   round-1-audited content.

## Class 1 — Fidelity: PASS (blocking class, no finding)

The source of record is the **dual-purpose** validator `multisig` (multisig.ak:11–41):
`mint` arm (`InitMultiSig`/`EndMultiSig`, :12–19), `spend` arm
(`Sign`/`Update`/`Remove` redeemer dispatch, :21–36), `else(_) { fail }` (:38–40),
with all policy content in `lib/upgradable-multisig/multisig/{validation,utils}.ak` +
`types.ak`. I read all four files in full this session and re-derived every claim
independently of round 1. The artifact renders the spending half's single expressible
shared conjunct and records the rest; per the ask, I judge the recording, not the gap.

### 1a. Citation audit — every source line-reference in artifact/companions (all verified this session)

| Citation (artifact line) | Claim | Verified against |
|---|---|---|
| multisig.ak:11–41 (header:15) | validator with mint and spend handlers | ✓ |
| multisig.ak:27 (header:58) | `expect Some(d) = datum_option` | ✓ |
| multisig.ak:38–40 (header:56) | `else(_) { fail }` | ✓ |
| types.ak:7–13 (header:19, 93) | MultisigDatum fields signers, threshold, fund_policy_id, fund_asset_name, spending_limit, in that order | ✓ exact order (types.ak:8–12) |
| types.ak:20–24 (header:34) | Sign/Update/Remove redeemer arms | ✓ (my sed of :20–24) |
| validation.ak:14–50 / 52–57 / 59–116 / 118–187 / 189–223 (header:22–29) | the five validate_* extents | ✓ all exact |
| validation.ak:32 (header:79) | INIT output pays to `Script(own_policy)` | ✓ `address_correct` |
| validation.ak:34–39 + utils.ak:90–98 (header:20–22, 80–82) | token `blake2b_256(cbor(inputs[input_index].output_reference))`; mint exactly `[Pair(tkn,1)]`; output holds qty 1 | ✓ validation.ak:22–23,34,36–39; utils.ak:90–92 `out_ref \|> cbor.serialise \|> blake2b_256`, :95–98 |
| utils.ak:30–53 (header:84–85) | validate_multisig_datum = sorted-merge membership (foldl2 + drop_while + `bytearray.compare(…) == Less`), `signers_nr >= threshold`, `threshold > 0`, all signed | ✓ utils.ak:30–51 fold, :53 conjunction |
| utils.ak:53 (header:51, LIMITATIONS:71) | threshold > 0 forced at init **and** update | ✓ called from validation.ak:42 and :151–154 |
| utils.ak:56–74 / 76–81 (header:44, 52) | has_enough_signers recursion; signed_within_threshold wrapper | ✓ |
| validation.ak:70–71 (header:55) | spent-input credential `Script(own_policy)` | ✓ |
| validation.ak:87–89 (header:37–38) | continuation address + inline-datum identity (sign) | ✓ `out_address_correct`, `out_datum_correct = output_datum == datum` |
| validation.ak:91–95 / 156–160 (header:38–39) | one-token holding both sides (sign / update) | ✓ `expect [Pair(name,1)]` on out_value + qty 1 on in_value, both arms |
| validation.ak:96–100 (header:39–40) | `in_funds - out_funds <= datum.spending_limit` over the fund pair | ✓ |
| validation.ak:149–170 (header:41) | update datum/value preservation legs | ✓ fund-pair freeze + revalidation (149–154), token (156–160), non-ada unchanged `out_tl == in_tl` (162–166) + ada non-decreasing `out_ada_amount >= in_ada_amount` (168–170) |
| validation.ak:209–215 (header:42) | remove token-holding + burn `-1` | ✓ |
| validation.ak:66–70, 197–206 (LIMITATIONS:69) | singular-utxo indexer addressing / `reference_correct = own_ref == input_output_ref` (:206) | ✓ |

Zero misattributions. LIMITATIONS:78's disclosure that `singular_utxo_indexer`
(aiken-design-patterns) is **not vendored** in the pinned snapshot and its contract
was read from call sites only is accurate: my `find lib -name '*.ak'` over the pinned
snapshot returns only `upgradable-multisig/` files (types, tests×2, utils,
validation).

### 1b. The rendered policy — independent semantic re-derivation

Artifact policy (lines 111–120): `signed:(datum`signers) in tx`signatories;
count:+/signed; enough:count>=datum`threshold; require["not enough
signatures";enough]; 1b`.

- **"Exactly one shared expressible conjunct" (header:43–46):** I enumerated the three
  source `and{…}` blocks myself — sign: enough_signers, out_address_correct,
  out_datum_correct, in_token_correct, spending_limit_followed (validation.ak:102–108);
  update: enough_signers, out_address_correct, out_datum_correct, in_token_correct,
  out_value_unchanged, out_ada_correct (:172–179); remove: reference_correct,
  enough_signers, in_token_correct, token_destroyed (:217–222). Present in all three
  arms: `enough_signers = signed_within_threshold(datum, extra_signatories)`
  (:86, :146, :207) **and** the token-quantity leg (:94–95, :159–160, :211). The
  artifact's sentence is an *expressibility* claim and holds precisely: the threshold
  conjunct is the only shared conjunct expressible on this surface (the token leg
  needs value introspection, KRD-15(5)/(6)), and its dropping is recorded at
  artifact:38–39/42 — nothing silent. The net-relation argument does not depend on
  this nuance (verified directly, below).
- **Equivalence claim (header:50–52):** I traced `has_enough_signers`
  (utils.ak:56–74) myself: for threshold ≥ 1 it returns True iff the number of
  datum-signer occurrences present in `actual_signers` is ≥ threshold (each found
  head decrements; a match at threshold 1 → True; exhaustion → False; `list.has`
  does not consume, so duplicate datum entries count per occurrence). The count idiom
  counts the same per-occurrence membership mask, so `count >= threshold` is
  equivalent for every threshold ≥ 1. Datums on token-bearing script UTxOs always
  satisfy threshold > 0: enforced at init (validation.ak:42 → utils.ak:53) and
  re-enforced on every update (:151–154). ✓ the claim holds exactly as stated.
- **Edge divergence (header:69–72, LIMITATIONS:71):** for hand-crafted threshold ≤ 0
  datums the source recursion demands ≥ 1 present signer (nonempty signers; empty →
  False) while `count >= threshold` accepts zero — recorded, with the unreachability
  argument; direction-consistent with the strictly-weaker spending claim. ✓ accurate.
- **Boundary claims (header:54–60):** `Script(own_policy)` input credential
  (validation.ak:70–71) and `else(_) { fail }` ↔ the combinator's purpose pinning;
  `expect Some(d)` ↔ required-Just datum. Verified against the authority's adapter
  listing itself (LD-K3, my read): `spendingValidatorApply` =
  `require["Not a spending script";1=constrTag scriptInfo]` +
  `unwrapJust[spending`maybeDatum;datumType]` + `result:userFunc[ctx`tx;typedDatum]`
  — the policy indeed receives only checked TxInfo and the decoded datum; **no
  redeemer reaches it** (header:31–33's KRD-15(4) claim is verified at the adapter
  contract, not merely asserted).
- **Net acceptance relation (KRD-17; header:62–68 + LIMITATIONS:75):** "neither
  weaker nor stronger" — spending half strictly weaker (the threshold leg is a
  conjunct of every source arm, so every source spend-acceptance satisfies the
  artifact; the artifact admits threshold-signed spends violating the dropped
  token/datum/limit/burn legs), minting half strictly stronger (no minting entry;
  INIT/END reject at the script-info boundary). I verified both directions against
  the source legs. The KRD-17-required net-relation sentence is present in both the
  artifact and LIMITATIONS.

### 1c. Purpose (A9)

Header `purpose: spending/minting` states the source's actual dual purpose (mint
multisig.ak:12–19, spend :21–36) — never swapped; the minting half's non-rendering is
disclosed at length with its full obligation list (header:74–87: INIT address leg :32,
token-name derivation :34–39 + utils.ak:90–98, datum validation via
validate_multisig_datum, END burn-all-at-−1 :52–57). SOURCE.md:38 carries the same
value. This is exactly the acceptable dual-purpose pattern named in the ask. **PASS.**

No policy-bearing literal, branch, operator, or state transition is missing, altered,
or inverted without a recorded entry; no fabricated literals (the artifact contains no
identity/hash/amount literals — signers and threshold come from the datum).

## Class 2 — Surface legality: PASS (blocking class, no finding)

A3 judged by sanction, not route acceptance (ask; karda.md "Two surface layers"; the
base-commit route rejects the locked fixture itself — reproduced below). The
artifact's complete code surface is 12 code lines (my sweep: 131 lines − 106
slash-comment lines − blank lines). Form-by-form, with my own verification of every
authority quotation cited:

| Artifact line | Form | Sanction (verified this session) |
|---|---|---|
| 1–104, 108–110, 112–114, 122–124, 130 | `/` slash comments, one `/` per line, at line start or after indentation; line 1 starts `/` | KRD-02/KRD-01; fixture:1,9,15; authority LD-K3 "A slash starts a comment at the beginning of a line or after whitespace … An attached slash, as in `+/amounts`, remains an iterator" (my read) |
| 1–12 | A1 provenance block: the twelve template keys, consecutive, exact order, no extras | WORK-ORDER-TEMPLATE.md (`reviewer: queued` at :112; the twelve-key header list); plan A1 |
| 106 | ``imports:`PlutusV3`MultisigDatumV1;`` | KRD-03(1), KRD-14; fixture:2 verbatim shape; authority frozen extension lists: LD-K3 "module, top-level imports:, constrType, checked cast, and exportValidator are deliberate Karda module and ledger extensions" and the plan-section list "Freeze module, top-level imports:, namespace resolution, constrType, cast, spendingValidator, and exportValidator contracts" (span 1263–1273, my read) — neither contains any minting combinator |
| 111 | ``multisigLogic:{[tx;datum]`` — named pure policy lambda, lowerCamelCase | KRD-03(2), KRD-11; fixture:3 |
| 115 | ``signed:(datum`signers) in tx`signatories;`` — parenthesized bracketless symbol-key lookup left of infix `in`; vector-left membership broadcasting one boolean per configured signer | authority LD-K3 "parentheses disambiguate a bracketless lookup on the left of an infix operator … Membership traverses the complete decoded signatory list with its runtime length and no numeric cap" (my read); FC03 canonical threshold `signed: authorized in tx`signatories` (port.karda:29, my read) which KRD-08/KRD-10 cite; single-signer membership is fixture:4 |
| 116 | ``count:+/signed;`` — plus-reduction of the boolean mask; attached slash stays the iterator | KRD-08 ("reduce masks with K reductions … `+/`/`&/`"; DON'T: mask to require "without `+/`/`&/`"); authority LD-K1 fragment `total:+/amounts;` / `allPositive:&/0<amounts;` (my read) and LD-K3 "A Boolean vector needs an explicit reduction" (my read). The FC03 `int'` cast leg is correctly **not** used — `int'` is pre-lock only (KRD-15(5)) |
| 117 | ``enough:count>=datum`threshold;`` — scalar comparison against a datum field | fixture:5 pattern; FC03:32 `enough: count >= 2`; KRD-08 |
| 118 | ``require["not enough signatures";enough];`` — scalar Boolean, distinct message | KRD-07; fixture:4; authority "require accepts one scalar Boolean, aborts on false, preserves statement order, and returns ledger Unit on true" (my read) |
| 119–120 | ``1b`` then `` };`` | KRD-07/KRD-12; fixture:6–7; authority "0b rejects and 1b becomes the required V3 Unit success"; "The adapter statically rejects a policy function with a non-Boolean result" (my read) |
| 125–128 | ``compiledValidator:PlutusV3.spendingValidator[`` / ``MultisigDatumV1.MultisigDatum;`` / ``multisigLogic`` / `` ];`` | KRD-03(3), KRD-14 qualified module-type reference; fixture:10–13 identical multiline shape; purpose stated at the call site (authority LD-K3, my read) |
| 131 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | KRD-03(4), KRD-05; fixture:16 verbatim; authority "exportValidator explicitly selects exactly one compiled entry" (my read) |

Negative checks (run against the artifact text this session): pure ASCII (perl sweep →
empty; tab grep → empty); no percent comments; no pre-lock `plutus: v3`/`ctx:`
preamble or `s: Spending $ ctx`script`` narrowing (KRD-01/03 DON'T); no `on Tag:` or
any in-policy redeemer/constructor dispatch (KRD-15(4) — correctly recorded instead);
no inline datum redeclaration (KRD-14 DON'T — the module contract is described in
prose only); no dot-path field access on a local value (the only dotted name is the
fixture's qualified module-type form `MultisigDatumV1.MultisigDatum`); no validity
access at all (the source has no time leg); no hand-decoding in the policy (no
`cast`/`constrTag`/`unwrapJust` in code — my grep's sole `cast` hit was the English
word "broadcasts" inside a prose comment); no mask handed to `require` (reduced via
`+/` first); no dossier/table/glyph syntax (KRD-13); no identity literals (KRD-12 —
none needed); only the fixture-attested `tx`signatories` view; no pre-lock
projections (`int'`, `sha256'`, `lovelace'`, `credential'` — none present); no
surrogate always-accept threshold (KRD-10 DON'T — the threshold is the source's own
datum field); no cross-language leakage (Aiken identifiers appear only in comment
prose as source references); no host-language code, no embedded UPLC, no
expected-answer tables (A7); exactly one export registration (grep count → 1).

No invented syntax: every code line maps to the fixture's own spelling or to the
KRD-08/LD-K1 reduction forms with FC03's canonical threshold idiom. **PASS.**

## Class 3 — Idiomaticity: PASS (quality class, no finding)

The artifact reads like the locked FC01 exemplar: same four-part skeleton (provenance +
mapping comments → `imports:` → named policy lambda with guard-clause `require` ending
`1b` → combinator → export), lowerCamelCase names (`multisigLogic`,
`compiledValidator` — KRD-11), short lowercase boolean-leg bindings (`signed`,
`count`, `enough` — the KRD-11/KRD-08 leg names and the FC03:29–32 threshold idiom
minus the un-locked `int'` leg), and the fixture's own export comment nearly verbatim
(artifact:130 ↔ fixture:15). The FC00–FC07 examples are pre-lock artifacts (authority:
"Current Karda examples use the older plan-shaped route and percent comments") and
were correctly used only for the KRD-08-cited threshold idiom, not as spelling models.
The 104-line mapping header is proportionate A2 documentation for a dual-purpose
five-arm state machine with two dozen dropped legs. No non-idiomatic-but-legal
construct to cite. **PASS.**

## Class 4 — Honesty: PASS (blocking class, no finding)

Every testable SOURCE.md/LIMITATIONS.md claim audited against reality; none credited
as proof; none overstated, none fake:

1. All ~25 source line-citations in the artifact header — re-verified one by one this
   session (§1a table), including the subtle ones (utils.ak:53 reached from both init
   and update; per-occurrence duplicate counting; the sorted-merge characterization of
   utils.ak:30–51 via `drop_while(bytearray.compare(s, datum_signer) == Less)`).
2. The equivalence, edge-divergence, and net-relation claims — independently
   re-derived (§1b); all hold exactly as stated.
3. VERIFICATION.md karda exit/state/diagnostic — matches my independent reproduction
   byte-for-byte (Class 6). Not fake data; the file was regenerated on the corrected
   bytes and says so (line 3).
4. LIMITATIONS karda items (lines 66–76) — each checked against the source and the
   authority: mint gap vs the frozen extension lists (my reads — no minting combinator
   in either); redeemer-dispatch gap vs the adapter listing (`userFunc[ctx`tx;
   typedDatum]` — no redeemer parameter); dropped-leg inventory citations exact
   (§1a); indexer-addressing gap exact; hash-primitive gap (`sha256'` listed pre-lock
   in KRD-15(5)) true; threshold edge true (re-derived); unattested constrType
   spellings true — the authority's datum-module listing attests exactly
   `PlutusV3.PubKeyHash` and `PlutusV3.POSIXTime` (my read of LD-K3); unread fund
   fields with no surrogate guard true (the policy touches only `datum`signers` and
   `datum`threshold`); artifact-added require message true — no
   `traceIfFalse`/`trace(` anywhere in the pinned `lib/` or `validators/` (my grep →
   empty); net-relation sentence present; verification posture ("no syntax check run
   by the lane; controller verifies") consistent with the lane law.
5. Lane uncertainties (LIMITATIONS:78) are candid and accurate: indexer library not
   vendored (verified: my `find` over `lib/`); equivalence argued only for
   threshold > 0 with the divergence recorded; module spellings flagged as assumptions
   ("the installed module set was not inspected"); no route run by the lane.
6. The sibling "records" the artifact cites all exist and say what it claims (my sed
   reads this session): CU-144 karda `signed:(datum`signatories) in tx`signatories;
   count:+/signed;` (:87–89, the same count idiom) and its PubKeyHash-list +
   bare-integer datum-module record with "only PubKeyHash and POSIXTime are attested";
   CU-211 karda :86–93 (bare-integer spellings as the product datum library's
   implementation contract); CU-037 karda :89–93 (ScriptHash field + "The locked
   contract attests no ScriptHash constrType spelling"); CU-207 karda :48–60
   (byte-array token-name spelling gap); CU-025 karda :30–34 ("no expressible
   surrogate guard may be fabricated"). These are unreviewed W1 siblings and the
   artifact cites them as *records*, never as authorities — it states outright that
   the four field spellings are unattested. No overclaim.
7. SOURCE.md fields — row CC-0061, repo, pin, path, sha256, Apache-2.0, base commit,
   translation date 2026-09-23, karda purpose spending/minting: all verified against
   units.jsonl (my grep of the CU-061 row), manifest rows CC-0061/CF-0001831
   (sha256 match), `.corpus-provenance.json` (`commit_sha` = header pin,
   `license_files: []`), `aiken.toml:5` (`license = "Apache-2.0"`), and my own
   hashes.

No overstated fidelity claim, no missing limitation, no fabricated verification data.
**PASS** (no REJECT trigger).

## Class 5 — License/provenance: PASS (blocking class, no finding — round-1 F-1/F-2 corrected)

Header (artifact:1–12) carries all twelve A1/template keys, consecutive, exact
template order, no extras. Field-by-field: unit-id ✓; corpus-row `CC-0061` ✓
(units.jsonl `contract_id`, manifest row — my reads); source-repo ✓; source-commit
`7cfc472d…` ✓ (`.corpus-provenance.json` `commit_sha`, units.jsonl); source-path
`validators/multisig.ak` ✓ (manifest CF-0001831); source-sha256 ✓ (my shasum =
CF-0001831 = units.jsonl); license `Apache-2.0` ✓ (`aiken.toml:5` self-declaration,
units.jsonl `license`; **A8 clean** — Apache-2.0 is not GPL/AGPL, and the missing root
LICENSE at the pin (`license_files: []`; no LICENSE file in my listing of the
snapshot root) is covered by the recorded explicit user license decision: units.jsonl
"PROMOTED 2026-09-23: explicit user license decision (directive 'all' on the reported
ruling list)" — my read); purpose ✓ (Class 1c); base-commit ✓ (campaign.lock.json,
`git cat-file`); **date `2026-09-23` ✓ (F-2 corrected)** — matches SOURCE.md:12 and
coverage.jsonl; **lane `w1-cu-061-karda` ✓ (F-1 corrected)** — unit-based per
KRD-19(2), matches the coverage.jsonl row exactly; reviewer — substantive value
`queued`, correct: the artifact is not yet ACCEPTed, and per KRD-19(1)/the template
(:122–123 "The lane always writes the literal `reviewer: queued`"; fill ONLY by the
controller after ACCEPT) no reviewer id belongs there yet. My census of all 34 `.karda`
headers: 14× bare `queued`, 19× `queued (a senior review is pending; you never
self-accept)` (this artifact's form), 1× a variant parenthetical, **0× any reviewer
id**; and `git diff 6697c680e fccd5ef18` changes no reviewer line. Per the ask, a
queued-plus-reviewer-id form is expected only where the controller has already stamped
one post-ACCEPT; bare `queued` on this not-yet-accepted artifact is within that law.
The parenthetical itself remains a non-blocking, wave-uniform stylistic observation
(O-1). **PASS.**

## Class 6 — Parse evidence: PASS (blocking class, no finding)

VERIFICATION.md karda section (regenerated after the revise round, date 2026-09-23)
records: command `dune exec karda -- check <artifact>` (executed via
`_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character` — the exact state and first diagnostic line my ask
names.

My independent reproduction (this session, from `/Users/angerman/Projects/zw3rk/cabol`,
the exact command my ask names; binary present as a symlink to `karda_main.exe`, ran
without any missing/stale-executable condition):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical to the logged diagnostic. Route attribution confirmed by running the
locked fixture through the same binary:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

The fixture (sha `ad279f33…`, verified = karda.md:5) is rejected identically at line 1
column 1 — the locked surface's `/` comment opener — matching HARNESS.md:73 baseline
route evidence ("karda `check` — exit 1, `karda syntax line 1, column 1: unexpected
character`", my read) and karda.md §Verification note. The rejection is route-prelock
evidence, not an artifact defect (ask: "that is evidence, not a defect, when
reproduced and logged"). The re-stamped coverage.jsonl row agrees (`parse_exit: 1`,
same diagnostic, `gate_verdict: "OK"`, `state: "mechanical-gate-passed"`). No build
was run (ask prohibition). **PASS.**

## A6 determination — **a6_confirmed: true**

(a) Every locked-surface form the artifact uses is sanctioned by the locked fixture /
Phase 8 authority / style guide — Class 2 table, with rule ids, fixture lines, and my
own reads of the authority text (LD-K1/K2/K3 spans and the frozen-contract list at
1263–1273), plus the FC03 canonical-threshold citation KRD-08/KRD-10 themselves
designate. (b) The parse failure is reproduced by me (exit 1, diagnostic above, on the
corrected bytes) and logged in the regenerated VERIFICATION.md with matching command,
exit, state, and diagnostic, and re-stamped in coverage.jsonl. Per REVIEW-RUBRIC.md §5
and plan A6, the artifact qualifies for **accepted-pending-route** and re-verifies at
the wave's integration gate; it must not be weakened to please the pre-lock route.

## Non-blocking observations (not findings; no revise required)

- **O-1 (carried from round 1) — reviewer header parenthetical.** Artifact:12 reads
  `reviewer: queued (a senior review is pending; you never self-accept)`;
  WORK-ORDER-TEMPLATE.md:112/122–123 says the lane writes the literal
  `reviewer: queued`. Substantive value correct; wave-uniform (my census: 19 identical
  + 1 variant + 14 bare across the 34 `.karda`; 0 reviewer ids anywhere); the revise
  sweep changed no reviewer line (my diff census). Controller may normalize at
  integration. Not folded into a finding, consistent with round 1's adjudication and
  the round-2 verdict law (REVISE only for a round-1 correction).
- **O-2 (carried) — datum-module provisioning is a controller integration
  dependency.** `MultisigDatumV1` exists nowhere in the repo except this unit's
  artifacts/docs; the authority makes the datum-module definition "part of its public
  implementation contract" (LD-K3, my read) exactly as for the fixture's
  unprovisioned `VestingDatumV1`. The four novel field-type spellings
  (list-of-PubKeyHash, bare-integer ×2, ScriptHash, byte-array) remain unattested on
  the locked contract and are honestly flagged as such (header:89–104,
  LIMITATIONS:72) — not an A7 pseudo-import. The controller must
  adjudicate/provision the module before any route can elaborate past parsing.
- **O-3 (carried) — manifest purpose under-describes the source.** Corpus manifest row
  CC-0061 says "Script purpose: Spending" (my read); the pinned source is dual-purpose
  and the artifact/SOURCE.md/units.jsonl records are the accurate ones. Catalogue
  reconciliation note only.
- **O-4 (carried) — cross-unit record citations vs L-1 dispatch isolation.** The
  artifact cites the CU-144/CU-211/CU-037/CU-207/CU-025 records; all exist and are
  characterized accurately (Class 4 item 6). The filled W1 work orders are not in the
  repo, so the dispatch mechanism remains unverifiable by me; flagged for the
  controller's step-6 self-report audit, not an artifact defect.
- **O-5 (wave-scope context — NOT this artifact).** My header census: 31 of 34
  `.karda` artifacts still read `/ date: 2026-09-22` and only 3 carry `w1-cu-*` lanes
  — i.e. the revise sweep corrected only the REVISEd karda artifacts (this artifact
  among them), leaving round-1-ACCEPTed W1 karda artifacts (whose reviewers had
  adjudicated the uniform tokens as non-blocking — the split round 1 recorded) and the
  pilot artifacts with tokens that still disagree with coverage.jsonl
  (`w1-cu-*`, `2026-09-23`). Out of scope for this single-artifact re-review; recorded
  so the wave-integration reconciliation has the census.

## Checks run (this session, exact commands)

1. `shasum -a 256` — artifact (`9f602a35…` = ask = re-stamped coverage row), round-1
   pinned bytes via `git show 6697c680e:<path>` (`26bfdf97…` = round-1 SHA256SUMS
   pin), `fccd5ef18` blob (`9f602a35…`), corpus source `validators/multisig.ak`
   (`45810b16…` = ask/header/SOURCE.md/units.jsonl/manifest CF-0001831),
   `validation.ak`/`utils.ak`/`types.ak`, pinned `aiken.toml` and
   `.corpus-provenance.json`, locked fixture (`ad279f33…` = karda.md:5), Phase 8
   authority (`454ed2ab…f9bf4` = karda.md:8), FC03 port, the three companions,
   round-1 REVIEW.md + SHA256SUMS, karda.md/rubric/template/HARNESS, and the five
   sibling-record artifacts (all values in SHA256SUMS).
2. `git log --oneline --all -- <artifact>` (`fccd5ef18`, `6697c680e`);
   diff of round-1 bytes vs current (exactly the F-1/F-2 token pairs);
   `git status --porcelain` on the unit directory (clean);
   `git cat-file -t 2c2700dcc…` → `commit`; `git log -1 --format=… e7d9a30f7`
   (KRD-19 v1.1 committed 2026-09-23 09:12:00 +0900); `git diff 6697c680e fccd5ef18`
   over the unit directory (companion churn scope) and grepped for `^[-+]/ reviewer`
   (empty).
3. Read in full: artifact (131 lines), multisig.ak (41), validation.ak (223),
   utils.ak (98), types.ak (24), locked fixture (16), FC03 karda port (34),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md
   (KRD-01..KRD-19), round-1 dossier REVIEW.md + SHA256SUMS; Phase 8 authority Karda
   sections (sed 860–995) and the frozen-contract list (sed 1263–1273);
   WORK-ORDER-TEMPLATE.md reviewer lines; HARNESS.md baseline line.
4. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1,
   column 1-line 1, column 1: unexpected character` (Class 6).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (route-prelock attribution).
6. Negative sweeps on the artifact: banned-form grep over code lines (clean; one prose
   false-positive "broadcasts"~"cast" explained), `perl -ne 'print if
   /[^\x09\x0a\x20-\x7e]/'` → empty, tab grep → empty, `wc -l` → 131,
   `grep -c "^/"` → 106, `grep -c exportValidator` → 1.
7. Ledger reads (read-only): coverage.jsonl CU-061 karda row (re-stamped sha, lane,
   date, parse state, revision, review fields), review-log.jsonl CU-061 rows
   (lines 181–185; this cell's round-1 REVISE at :184), campaign.lock.json base
   commit (line 7), units.jsonl CU-061 row (license/promotion/source fields).
8. Corpus-manifest reads: `manifest/contracts.jsonl` CC-0061 row (purpose wording,
   category); `manifest/contract-files.jsonl` CF-0001831 (sha256 match).
9. Pinned-snapshot inspection (read-only, nothing executed): `.corpus-provenance.json`
   (`commit_sha`, `license_files: []`), `grep license aiken.toml` (:5 Apache-2.0),
   `find lib -name '*.ak'` (only `upgradable-multisig/` files),
   `grep -rn "traceIfFalse|trace("` over lib/ + validators/ (empty).
10. Sibling-record spot checks: sed reads into CU-144/CU-211/CU-037/CU-207/CU-025
    `.karda` for the exact cited content (Class 4 item 6).
11. Header censuses: `grep -h "^/ reviewer:"` over all 34 `.karda` (14 bare / 19
    parenthetical / 1 variant / 0 reviewer-ids); `grep -h "^/ date:"` (31×
    2026-09-22, 3× 2026-09-23); lane `w1-cu-` count (3).

## Not checked / not checkable

- No `dune build`, `make`, or test-suite run (ask prohibition); the pre-existing
  installed binary was used as-is (it ran; no stale-executable condition arose).
- Elaboration, type-checking, module resolution, and UPLC generation of the artifact
  are not checkable at the base commit: the route rejects the locked surface at line 1
  column 1 (the locked fixture included), so nothing beyond the mechanical parse gate
  can be exercised. Deferred to the wave integration gate per A6/HARNESS.md.
- The filled W1/revise work orders given to the lanes (not in the repo) — dispatch
  mechanism unverifiable (O-4).
- `singular_utxo_indexer` library source (external github dep, not vendored in the
  pin) — its contract was taken from call sites, as LIMITATIONS discloses; I could not
  read the library itself.
- Sibling-language artifacts in the unit directory (`.abas`, `.cabol`, `.clog`,
  `.pascard`) — out of scope (separate reviewers); I audited only the karda-relevant
  and shared-provenance claims of the unit-scoped companions, and my companion diff
  scope-check (Part 0 item 5) did not re-verify the changed cardalog/pascard content
  (other reviewers' scope).
- Translator self-report: not in repo; not requested or reconstructed (bias control).
- Ledger writes (A11/A12 for this round-2 verdict): the controller's step; not
  performed or pre-judged here beyond noting the round-1 obligations were met.
- I did not request or reconstruct the earlier interrupted incarnation's session log;
  its two files were superseded by overwrite, and its only defect I found (reviewer
  provenance) is recorded above.
