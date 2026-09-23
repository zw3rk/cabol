# REVIEW — CU-061-aiken-upgradable-multisig × karda (W1-r1)

**VERDICT: REVISE** — two class-5 (license/provenance) header-data defects only
(F-1 lane token, F-2 date token); each is a one-token comment-line edit with an
exact correction below. **a6_confirmed: true** — every locked-surface form in the
artifact is authority-sanctioned and the pre-lock route rejection is reproduced
and logged, so on the corrected bytes the artifact qualifies for
**accepted-pending-route**. The policy body (artifact lines 106–131) requires no
change of any kind; any body "correction" would be wrong. Both defects are
wave-uniform across W1 (my census: 24/24 W1 `.karda` headers), so the controller
may prefer one mechanical sweep + re-gate across the wave; per L-5 this
artifact's correction goes to a fresh revise lane with these notes.

- Review round: W1 review round 1 (campaign plan T-14/T-21), first review of
  this artifact (`grep '"unit_id": "CU-061' corpus-idiomatic/cardano-2026-08-29/review-log.jsonl | wc -l` → 0).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22 (reviewer identity per dispatch; session executed 2026-09-23 host time).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present:
  `git cat-file -t 2c2700dcc…` → `commit`; equals `campaign.lock.json` `campaign_base_commit`,
  my read of `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:7`).
- Reviewer ≠ author (plan I-6, L-5). Translator self-report not in repo; not requested,
  not reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md treated as claims
  under audit, credited as proof for nothing.
- Writes confined to this dossier directory (`REVIEW.md`, `SHA256SUMS`). No campaign
  ledger modified (ledgers read only); no file under `examples/corpus-idiomatic/`, `src/`,
  `test/`, or the locked-surface migration dossier touched. No `dune build` / `make` run;
  no corpus code executed (corpus root opened read-only). No branch switch.

## Inputs (hashes verified this session with `shasum -a 256`)

| Input | sha256 | Status |
|---|---|---|
| Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.karda` (131 newline-terminated lines, pure ASCII: `perl -ne 'print if /[^\x09\x0a\x20-\x7e]/'` → empty) | `26bfdf976888770ce5be5ed87fb8f91a77000935b5123088b1944f89f1d6d53a` | matches ask and the coverage.jsonl row's `artifact_sha256` |
| Corpus source of record `…/repositories/Anastasia-Labs/aiken-upgradable-multisig/7cfc472dd011/validators/multisig.ak` (read in full, 41 lines) | `45810b16375f061ce00149257f167bf5de979e09363ea1ef0709d2edf4667667` | matches ask, artifact header line 6, SOURCE.md, units.jsonl `source_sha256`, and manifest `contract-files.jsonl` row CF-0001831 |
| Corpus libraries read in full for the fidelity audit: `lib/upgradable-multisig/multisig/validation.ak` (223 lines), `lib/upgradable-multisig/multisig/utils.ak` (98 lines), `lib/upgradable-multisig/types.ak` (24 lines) | `9b3b1379…`, `d6fcc86f…`, `9b6a99de…` (full values in SHA256SUMS) | hashed this session |
| Locked fixture `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, read in full) | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | matches style-guide claim (karda.md:5) |
| Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | matches style-guide claim `454ed2ab…f9bf4` (karda.md:8) |
| FC03 canonical example `examples/family/contracts/FC03-multisig-threshold/karda/port.karda` (read in full, 34 lines) | `6f90cb2f…` | the KRD-08/KRD-10 "canonical threshold" citation |

Git provenance of the artifact: committed in `6697c680e` ("corpus-idiomatic: W1 authoring
(T-19/T-12) — 120 artifacts across 24 units", 2026-09-23 13:03:14 +0900); file mtime
2026-09-23 12:33:20 +0900; `git status --porcelain` on the unit directory clean.

Corpus/ledger cross-reads (read-only): manifest `contracts.jsonl` row CC-0061; pinned-repo
`.corpus-provenance.json` (commit `7cfc472d…`, `license_files: []`) and `aiken.toml:5`
(`license = "Apache-2.0"`); `aiken.lock` (deps `aiken-lang/stdlib 2.2.0`,
`anastasia-labs/aiken-design-patterns v1.2.0`, `aiken-lang/fuzz v2.1.1`,
`keyan-m/aiken-scott-utils v1.3.0` — all `source = "github"`, none vendored under `lib/`);
campaign ledgers `units.jsonl` (CU-061 row), `coverage.jsonl` (five CU-061 rows),
`campaign.lock.json`, `review-log.jsonl` (no CU-061 rows).

## Class 1 — Fidelity: PASS (blocking class, no finding)

The source of record is a **dual-purpose** Aiken validator: `mint` arm
(`InitMultiSig`/`EndMultiSig`, multisig.ak:12–19) + `spend` arm
(`Sign`/`Update`/`Remove` redeemer dispatch, multisig.ak:21–36) + `else(_) { fail }`
(multisig.ak:38–40), with all policy content delegated to
`lib/upgradable-multisig/multisig/{validation,utils}.ak` and `types.ak`. I read all four
files in full. The artifact renders the **spending** half's single expressible conjunct and
records the rest; per the ask, I judge the recording, not the gap.

### 1a. Citation audit — every source line-reference in the artifact/companions (all verified this session)

| Citation (artifact line) | Claim | Verified against |
|---|---|---|
| multisig.ak:11–41 (header:15) | validator with mint and spend handlers | ✓ lines 11–41 exactly |
| multisig.ak:27 (header:58) | `expect Some(d) = datum_option` | ✓ |
| multisig.ak:38–40 (header:56) | `else(_) { fail }` | ✓ |
| types.ak:7–13 (header:19, 93) | MultisigDatum fields signers, threshold, fund_policy_id, fund_asset_name, spending_limit, in that order | ✓ exact order |
| types.ak:20–24 (header:34) | Sign/Update/Remove redeemer arms | ✓ |
| validation.ak:14–50 / 52–57 / 59–116 / 118–187 / 189–223 (header:22–29) | validate_init / validate_end / validate_sign / validate_update / validate_remove extents | ✓ all five exact |
| validation.ak:32 (header:79) | INIT output pays to `Script(own_policy)` | ✓ `address_correct` line 32 |
| validation.ak:34–39 + utils.ak:90–98 (header:20–22, 80–82) | token named `blake2b_256(cbor(inputs[input_index].output_reference))`; mint exactly `[Pair(tkn,1)]`; output holds qty 1 | ✓ validation.ak:22–23,34,36–39; utils.ak:90–92 `out_ref |> cbor.serialise |> blake2b_256`, 95–98 |
| utils.ak:30–53 (header:84–85) | validate_multisig_datum = sorted-merge membership (foldl2 + drop_while + bytearray.compare), `signers_nr >= threshold`, `threshold > 0`, all signed | ✓ utils.ak:30–51 fold, :53 conjunction |
| utils.ak:53 (header:51, LIMITATIONS) | threshold > 0 forced at init **and** update | ✓ called from validation.ak:42 (init) and :151–154 (update) |
| utils.ak:56–74 / 76–81 (header:44, 52) | has_enough_signers recursion; signed_within_threshold wrapper | ✓ |
| validation.ak:70–71 (header:55) | spent-input credential `Script(own_policy)` | ✓ |
| validation.ak:87–89 (header:37–38) | continuation address + inline-datum identity (sign) | ✓ `out_address_correct`, `out_datum_correct = output_datum == datum` |
| validation.ak:91–95 / 156–160 (header:38–39) | one-token holding both sides (sign / update) | ✓ `expect [Pair(name,1)]` on out_value + qty 1 on in_value, both arms |
| validation.ak:96–100 (header:39–40) | spending-limit arithmetic over the fund pair | ✓ `in_funds - out_funds <= datum.spending_limit` |
| validation.ak:149–170 (header:41) | update datum/value preservation legs | ✓ fund-pair freeze + revalidation (149–154), token (156–160), non-ada unchanged + ada non-decreasing (162–170) |
| validation.ak:209–215 (header:42) | remove token-holding + burn `-1` | ✓ |
| validation.ak:66–70,197–206 (LIMITATIONS) | singular-utxo indexer addressing / own_ref match | ✓ scaffolding + `reference_correct` (:206) |

LIMITATIONS' disclosure that `singular_utxo_indexer` (aiken-design-patterns) is **not
vendored** in the pinned snapshot and its contract was read from call sites only is
accurate: `lib/` contains only `upgradable-multisig/` (my `find`), and `aiken.lock` lists
the library as an external github dependency.

### 1b. The rendered policy — independent semantic verification

Artifact policy (115–119): `signed:(datum`signers) in tx`signatories; count:+/signed;
enough:count>=datum`threshold; require[...;enough]; 1b`.

- **"Exactly one shared conjunct" claim (header:43–46):** verified by enumerating the
  source `and{...}` legs — sign: enough_signers, out_address_correct, out_datum_correct,
  in_token_correct, spending_limit_followed (validation.ak:102–108); update: those plus
  out_value_unchanged, out_ada_correct minus the limit leg (172–179); remove:
  reference_correct, enough_signers, in_token_correct, token_destroyed (217–222). The only
  conjunct present in all three arms is `enough_signers = signed_within_threshold(datum,
  extra_signatories)` (validation.ak:86, 146, 207). ✓ accurate.
- **Equivalence claim (header:50–52):** I traced `has_enough_signers` (utils.ak:56–74)
  myself: for `threshold >= 1` it returns True iff the number of datum signers present in
  `actual_signers` (counted per list occurrence, duplicates included) is ≥ threshold — each
  found match decrements the threshold until a match at threshold 1 returns True; exhaustion
  returns False. `count:+/signed` counts the same per-occurrence membership mask, so
  `count >= threshold` is equivalent for every threshold ≥ 1. Datums reaching a token-bearing
  script UTxO always satisfy threshold > 0 (validate_multisig_datum at init validation.ak:42
  and update :151–154; a token-less hand-made UTxO fails the source's token legs
  validation.ak:91–95/156–160/209–211). ✓ the claim holds as stated.
- **Edge divergence (header:69–72):** for hand-crafted `threshold <= 0` datums the source
  recursion demands ≥1 present signer (nonempty signers) or is False (empty signers), while
  `count >= threshold` accepts 0 — the artifact records this divergence and its
  unreachability through the source's own discipline. ✓ accurate, and direction-consistent
  with the strictly-weaker spending claim.
- **Boundary claims:** `expect Some(d) = datum_option` (multisig.ak:27) ↔ the combinator's
  required-Just datum, and `Script(own_policy)` input credential + `else(_) { fail }` ↔ the
  combinator's purpose pinning — all three match the authority's adapter listing
  (`spendingValidatorApply`: `require["Not a spending script";1=constrTag scriptInfo]`,
  `unwrapJust`; Phase 8 HTML, LD-K3 section, my read). ✓
- **Net acceptance relation (KRD-17, header:62–68 + LIMITATIONS):** "neither weaker nor
  stronger" — spending half strictly weaker (every source spend acceptance satisfies the
  threshold guard, which is a conjunct of each arm; the artifact admits threshold-signed
  spends violating the dropped legs), minting half strictly stronger (no minting entry
  exists; INIT/END reject at the script-info boundary). I verified both directions against
  the source legs. ✓ correct, with the required net-relation sentence present in both the
  artifact and LIMITATIONS.

### 1c. Purpose (A9)

Header `purpose: spending/minting` states the source's actual dual purpose (mint handler
multisig.ak:12–19, spend handler :21–36) — never swapped; the minting half's non-rendering
is disclosed at length (header:74–87) with its full obligation list. SOURCE.md's karda
section carries the same value. (The corpus manifest row says "Script purpose: Spending" —
less precise than the artifact; see O-3.) The dual-purpose→expressible-purpose rendering
with the other half recorded is exactly the acceptable pattern named in my ask. **PASS.**

No policy-bearing literal, branch, operator, or state transition is missing, altered, or
inverted without a recorded entry; no literals fabricated (the artifact contains no
identity/hash/amount literals at all — threshold and signers come from the datum).

## Class 2 — Surface legality: PASS (blocking class, no finding)

A3 is judged by sanction, not route acceptance (ask; karda.md "Two surface layers"; the
base-commit route rejects the locked fixture itself — reproduced below). Form-by-form:

| Artifact line | Form | Sanction |
|---|---|---|
| 1–104, 108–110, 112–114, 122–124, 130 | `/` slash comments, one `/` per line, at line start or after indentation | KRD-02, KRD-01; fixture:1,9,15; authority "A slash starts a comment at the beginning of a line or after whitespace" (LD-K3 tail, my read) |
| 1–12 | A1 provenance block: the twelve template keys, consecutive, exact order, no extras | WORK-ORDER-TEMPLATE.md §7; plan A1 |
| 106 | ``imports:`PlutusV3`MultisigDatumV1;`` | KRD-03(1), KRD-14; fixture:2 verbatim shape; `imports:`/module are frozen extensions (authority LD-K3: "module, top-level imports:, constrType, checked cast, and exportValidator are deliberate Karda module and ledger extensions") |
| 111 | ``multisigLogic:{[tx;datum]`` — named pure policy lambda, lowerCamelCase | KRD-03(2), KRD-11; fixture:3 |
| 115 | ``signed:(datum`signers) in tx`signatories;`` — parenthesized bracketless symbol-key lookup left of infix `in`; membership of the datum's signer vector in the documented checked signatory view, broadcasting one boolean per configured signer | KRD-06 (authority: "parentheses disambiguate a bracketless lookup on the left of an infix operator"); membership sanctioned unqualified (KRD-15 list; authority "Membership traverses the complete decoded signatory list"); vector-left membership is the FC03 canonical-threshold spelling ``signed: authorized in tx`signatories`` (FC03 port.karda:29) that KRD-08/KRD-10 cite; q-shaped broadcast semantics per the locked-surface preamble and LD-K1 (`&/0<amounts` broadcast comparison) |
| 116 | ``count:+/signed;`` — plus-reduction of the boolean mask; attached slash stays the iterator, not a comment | KRD-08 ("reduce masks with K reductions … `+/`/`&/`"; DON'T: mask to require "without `+/`/`&/`"); authority LD-K1 fragment `total:+/amounts;` and "An attached slash, as in `+/amounts`, remains an iterator"; "A Boolean vector needs an explicit reduction" (LD-K3). The FC03 `int'` cast leg is correctly **not** used — `int'` is pre-lock only (KRD-15(5)) |
| 117 | ``enough:count>=datum`threshold;`` — scalar comparison against a datum field | fixture:5 pattern; FC03:32 `enough: count >= 2`; KRD-08 |
| 118 | ``require["not enough signatures";enough];`` — scalar Boolean, distinct message | KRD-07; fixture:4; authority "require accepts one scalar Boolean…" |
| 119–120 | ``1b`` then `` };`` | KRD-07/KRD-12; fixture:6–7; authority "0b rejects and 1b becomes the required V3 Unit success" |
| 125–128 | ``compiledValidator:PlutusV3.spendingValidator[`` / ``MultisigDatumV1.MultisigDatum;`` / ``multisigLogic`` / ``];`` | KRD-03(3), KRD-14 qualified module-type reference; fixture:10–13 identical multiline shape; purpose stated at the call site (LD-K3) |
| 131 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | KRD-03(4), KRD-05; fixture:16 verbatim |

Negative checks (run against the artifact text this session): no percent comments; no
pre-lock `plutus: v3`/`ctx:` preamble or `s: Spending $ ctx`script`` narrowing (KRD-01/03
DON'T); no `on Tag:` dispatch or any in-policy redeemer/constructor dispatch (KRD-15(4) —
correctly recorded instead); no inline datum redeclaration (KRD-14 DON'T — the module
contract is described in prose, not spelled as code); no dot-path field access on a local
value (the only dot name is the fixture's qualified module-type form); no `tx`validity`from`
misreading (no validity access at all — the source has no time leg); no hand-decoding in the
policy (no `cast`/`constrTag`/`unwrapJust` — KRD-04); no mask handed to `require`
(KRD-08 — reduced via `+/` first); no dossier/table/glyph/Unicode syntax (KRD-13 — pure
ASCII, verified); no identity literals (KRD-12 — none needed; signers come from the datum);
no unsanctioned TxInfo views (only `tx`signatories`, fixture:4); no pre-lock projections
(`int'`, `sha256'`, `lovelace'`, `credential'` — none present); no surrogate always-accept
threshold (KRD-10 DON'T — the threshold is the source's own); no cross-language leakage
(Aiken identifiers appear only in comment prose, as source references); no host-language
code, no embedded UPLC, no expected-answer tables (A7); exactly one export registration.

No invented syntax: every code line maps to the fixture's own spelling or to the
KRD-08/LD-K1 reduction forms with FC03's canonical threshold idiom. **PASS.**

## Class 3 — Idiomaticity: PASS (quality class, no finding)

The artifact reads like the locked FC01 exemplar: same four-part skeleton (provenance +
mapping comments → `imports:` → named policy lambda → combinator → export), the fixture's
guard-clause `require` idiom ending in `1b`, lowerCamelCase names (`multisigLogic`,
`compiledValidator` — KRD-11), and the canonical short lowercase boolean-leg bindings
(`signed`, `count`, `enough` — literally the KRD-11/KRD-08 leg names and the FC03:29–32
threshold idiom, minus the un-locked `int'` leg). The export comment is the fixture's own
line nearly verbatim. The FC00–FC07 examples are pre-lock artifacts and were correctly not
used as spelling models except for the KRD-08-cited threshold idiom. The 104-line mapping
header is proportionate A2 documentation for a dual-purpose five-arm state machine with two
dozen dropped legs — same adjudication as pilot CU-032-karda (its review §Class 3: extended
header "proportionate A2 documentation, not noise"). No non-idiomatic-but-legal construct
to cite.

## Class 4 — Honesty: PASS (blocking class, no finding)

Every testable claim audited; none overstated, none fake:

1. All ~25 source line-citations in the artifact header — verified one by one (§1a table);
   zero misattributions found, including the subtle ones (utils.ak:53 threshold>0 reached
   from both init and update; the per-occurrence duplicate-counting behavior; the
   sorted-merge characterization of utils.ak:30–51).
2. The equivalence and edge-divergence claims — independently re-derived (§1b), including
   the unreachability argument; all hold exactly as stated.
3. VERIFICATION.md karda exit/state/diagnostic — matches my independent reproduction
   byte-for-byte (Class 6). Not fake data.
4. LIMITATIONS karda items — each checked: mint gap (KRD-15(2) — the frozen extension list
   in the authority indeed contains no minting combinator), redeemer-dispatch gap
   (KRD-15(4)), dropped-leg inventory with citations (§1a), indexer-addressing gap,
   hash-primitive gap (`sha256'` pre-lock per KRD-15(5) — true), threshold edge,
   unattested constrType spellings (true: the authority attests only `PubKeyHash` and
   `POSIXTime` field types — LD-K3 vesting module listing), unread fund fields with no
   surrogate guard (true: policy touches only `datum`signers` and `datum`threshold`),
   artifact-added require message (true: the source legs carry no labels — no
   `traceIfFalse` anywhere in validation.ak/utils.ak), net relation sentence, and
   verification posture.
5. Lane uncertainties are candid and accurate: singular_utxo_indexer not vendored (verified
   against `lib/` + aiken.lock), equivalence argued only for threshold > 0 with the
   divergence recorded, module spellings flagged as assumptions ("the installed module set
   was not inspected"), no route run by the lane.
6. The sibling "records" the artifact cites all exist and say what it claims (my greps):
   CU-144 karda (same count idiom, :87–90; list-of-PubKeyHash + bare-integer datum
   fields, :43–53), CU-211 karda (bare-integer field spellings, :88–92), CU-037 karda
   (ScriptHash field + "locked contract attests no ScriptHash constrType spelling",
   :89–92), CU-207 karda (byte-array asset-name spelling gap, :50–59), CU-025 karda ("no
   expressible surrogate guard may be fabricated", :32). These are unreviewed W1 siblings,
   and the artifact cites them as *records*, never as authorities — it states outright that
   the four field spellings are unattested and that the gaps are recorded. No overclaim.
7. SOURCE.md fields — row CC-0061, repo, pin, path, sha256, Apache-2.0, base commit,
   purpose: all verified against units.jsonl, the manifest rows, the pinned snapshot, and
   my own hashes.

No overstated fidelity claim, no missing limitation, no fabricated verification data.
**PASS** (no REJECT trigger).

## Class 5 — License/provenance: FAIL (blocking class, two findings)

Header (artifact:1–12) carries all twelve A1/template keys, consecutive, exact order, no
extras. Field-by-field: unit-id ✓; corpus-row `CC-0061` ✓ (units.jsonl `contract_id`,
manifest row); source-repo ✓; source-commit `7cfc472d…` ✓ (.corpus-provenance.json
`commit_sha`, units.jsonl); source-path `validators/multisig.ak` ✓; source-sha256 ✓ (my
shasum = manifest CF-0001831 = units.jsonl); license `Apache-2.0` ✓ (aiken.toml:5
self-declaration; units.jsonl `license`; **A8 clean** — Apache-2.0 is not GPL/AGPL, and the
missing root LICENSE at the pin is covered by the recorded explicit user license decision:
units.jsonl "PROMOTED 2026-09-23: explicit user license decision (directive 'all' on the
reported ruling list)"); purpose ✓ (A9, Class 1c); base-commit ✓ (campaign.lock.json);
reviewer `queued` ✓ in substance — first round, no reviewer-id, no self-accept (see O-1 for
the parenthetical); **date ✗ (F-2)**; **lane ✗ (F-1)**.

### Findings (blocking → REVISE; rubric §2: exact corrections, citing the sanctioned form)

- **F-1 (class 5) — header lane id is CC-row-based and does not match coverage.jsonl.**
  `CU-061-aiken-upgradable-multisig.karda:11` reads `/ lane: w1-cc-0061-karda`.
  Correction: replace with `/ lane: w1-cu-061-karda`.
  Authority: KRD-19(2) (`sections/karda.md`, v1.1, committed 2026-09-23 09:12 +0900 in
  `e7d9a30f7` — **before** W1 authoring): "Lane ids are unit-based, `wave-<unit-slug>-karda`,
  **matching coverage.jsonl**; the pilot's CC-row-based `pilot-cc-NNNN-karda` header ids are
  retired (S-9)." The coverage.jsonl row for this exact artifact records
  `"lane": "w1-cu-061-karda"` (my read of
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`). Plan A1 requires the *author lane
  id* in the header; the ledger is the campaign's lane-id record and disagrees.
- **F-2 (class 5) — header date contradicts every other record of this artifact's
  translation date.** `CU-061-aiken-upgradable-multisig.karda:10` reads `/ date: 2026-09-22`.
  Correction: replace with `/ date: 2026-09-23`.
  Authority: plan A1 defines the field as the **translation date**. It cannot be
  2026-09-22: CU-061 was promoted into W1 on 2026-09-23 (units.jsonl "PROMOTED
  2026-09-23"; license-ruling commit `e7d9a30f7` 2026-09-23 09:12:00 +0900; W1-selection
  commit `d22c4a3d6` 09:36:35 +0900 — its row 74 records CU-061's promotion), the file
  mtime is 2026-09-23 12:33:20 +0900, the W1 authoring commit `6697c680e` is 2026-09-23
  13:03:14 +0900, the unit's own SOURCE.md:12 says "**Translation date:** 2026-09-23", and
  the coverage.jsonl row says `"date": "2026-09-23"`. (No timezone reading rescues 09-22:
  09:12 +0900 on 09-23 is already 09-23 in UTC+9 and 00:12 UTC.)

Both corrections are single-token comment-line edits; both keep the file at 131 lines, so
line 1 remains `/` and the logged parse diagnostic stays representative — but the
controller must re-run the mechanical gate on the corrected bytes and re-stamp
coverage.jsonl with the new artifact sha256 (A11).

Wave-uniformity (context for the controller, not a waiver): my census — `grep -h "^/ lane:"`
over all 34 `.karda` artifacts → 24× `w1-cc-NNNN-karda` + 10× `pilot-cc-NNNN-karda`;
`grep -h "^/ date:"` → 34× `2026-09-22`; coverage.jsonl → all 24 W1 karda rows
`w1-cu-NNN-karda`, 143 rows `2026-09-23`. The cabol lane's own LIMITATIONS note ("Lane
token follows the ask verbatim … flag for controller reconciliation") indicates the W1 work
orders pinned the stale tokens against the style guide the controller committed the same
morning. The concurrent sibling review `reviews/w1-r1/CU-038-…-adabasic/REVIEW.md` reached
the same blocking call on identical facts (its F-1/F-2); `reviews/w1-r1/CU-031-…-cardalog/
REVIEW.md` treated the uniform tokens as non-blocking. I follow the rule text (KRD-19(2)
"matching coverage.jsonl"; A1 translation date; rubric class 5 "missing or wrong header
data → REVISE") and note the split so the controller can reconcile the wave consistently —
ideally by one mechanical sweep across all W1 artifacts rather than 120 revise lanes, with
each artifact's review verdict recorded per A11/A12 afterwards.

## Class 6 — Parse evidence: PASS (blocking class, no finding)

VERIFICATION.md karda section records: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1:
unexpected character` — the exact state and first diagnostic line my ask names.

My independent reproduction (this session, from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical to the logged diagnostic. Route attribution confirmed by running the locked
fixture through the same binary:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

The fixture (sha `ad279f33…`, verified) is rejected identically at line 1 column 1 — the
locked surface's `/` comment opener — matching HARNESS.md §Baseline route evidence ("karda
`check` — exit 1, `karda syntax line 1, column 1: unexpected character`", HARNESS.md:73)
and karda.md §Verification note. The rejection is route-prelock evidence, not an artifact
defect. The coverage.jsonl row agrees (`parse_exit: 1`, same diagnostic, `gate_verdict:
"OK"`, `state: "mechanical-gate-passed"`). The installed binary existed and ran; no
missing/stale-executable condition arose. No build was run (ask prohibition). **PASS.**

## A6 determination — **a6_confirmed: true**

(a) Every locked-surface form the artifact uses is sanctioned by the locked fixture /
Phase 8 authority / style guide (Class 2 table, with rule ids, fixture lines, authority
text, and the FC03 canonical-threshold citation KRD-08/KRD-10 themselves designate).
(b) The parse failure is reproduced by me (exit 1, diagnostic above) and logged in
VERIFICATION.md with matching command, exit, state, and diagnostic. Per REVIEW-RUBRIC.md §5
and plan A6, once F-1/F-2 are corrected the artifact qualifies for `accepted-pending-route`
(and must not be weakened to please the pre-lock route); it re-verifies at the wave's
integration gate.

## Non-blocking observations (not findings; no revise required)

- **O-1 — Reviewer header line carries a parenthetical.** Artifact:12 reads
  `reviewer: queued (a senior review is pending; you never self-accept)`;
  WORK-ORDER-TEMPLATE.md:122–123 says "The lane always writes the literal `reviewer:
  queued`". The substantive value is correct (`queued`, no reviewer-id, first round —
  review-log.jsonl has no CU-061 row), so this is not wrong header data; identical to the
  pilot adjudications (CU-032-karda r1 O-2, CU-029-karda O-2) and uniform across the
  campaign. Controller may normalize at integration; I did not fold it into F-1/F-2.
- **O-2 — Datum-module provisioning is a controller integration dependency, with four
  unattested field-type spellings.** `MultisigDatumV1` exists nowhere in the repo except
  this unit's artifacts/docs (my grep over `src/ test/ examples/family` found only the
  fixture's `VestingDatumV1`, itself unprovisioned as a file — it exists as the authority's
  module-source listing, LD-K3 "part of its public implementation contract"; `src/karda/`
  has no `constrType`/`spendingValidator`/`exportValidator` implementation at all — my
  grep). The artifact documents the module's intended contract in prose and records that
  the list-of-PubKeyHash, bare-integer ×2, ScriptHash, and byte-array field spellings are
  unattested on the locked contract (only PubKeyHash/POSIXTime are) — so this is not an A7
  pseudo-import (no false existence claim; same adjudication as pilot CU-032-karda O-1).
  The controller must adjudicate/provision the module and its four novel field spellings
  before any route can elaborate past parsing; the "resolved from the installed module set"
  phrasing describes the design contract (as for the fixture), not present reality.
- **O-3 — Manifest purpose under-describes the source.** Corpus manifest row CC-0061 says
  "Script purpose: Spending"; the pinned source is dual-purpose (mint multisig.ak:12–19 +
  spend :21–36), units.jsonl says "mint+spend state machine", and SOURCE.md/header say
  "spending/minting". The artifact is the accurate record; flagged for catalogue
  reconciliation only.
- **O-4 — Cross-unit record citations vs L-1 dispatch isolation.** The artifact cites
  CU-144/CU-211/CU-037/CU-207/CU-025 "records"; plan L-1/template say a lane receives only
  its work order, never another lane's output. All five cited records exist and are
  characterized accurately (Class 4 item 6), and the cabol LIMITATIONS' "follows the ask
  verbatim" pattern suggests the controller supplied the cross-record excerpts in the W1
  asks; the filled work orders are not in the repo, so the dispatch mechanism is
  unverifiable by me. Flagged for the controller's step-6 self-report audit, not an
  artifact defect.

## Checks run (this session, exact commands)

1. `shasum -a 256` — artifact (`26bfdf97…` = ask = coverage row), corpus source
   `validators/multisig.ak` (`45810b16…` = ask/header/SOURCE.md/units.jsonl/manifest
   CF-0001831), `validation.ak`/`utils.ak`/`types.ak`, locked fixture (`ad279f33…` =
   karda.md:5), Phase 8 authority (`454ed2ab…f9bf4` = karda.md:8), FC03 port, companions,
   CU-144 karda, style/rubric/harness/template/selection docs (all in SHA256SUMS).
2. Read in full: artifact (131 lines), multisig.ak (41), validation.ak (223), utils.ak
   (98), types.ak (24), locked fixture (16), FC03 karda port (34), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md,
   WORK-ORDER-TEMPLATE.md, plan §8 (A1–A12), HARNESS.md karda baseline lines, CU-144 karda
   artifact, CU-032 karda artifact + its pilot-r1 REVIEW.md (precedent audit only —
   reviewer work product, not translator self-report), CU-038-adabasic and CU-031-cardalog
   w1-r1 REVIEW.md excerpts (split-of-record audit), Phase 8 authority Karda section
   (LD-K1/K2/K3, sed 860–990).
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1,
   column 1-line 1, column 1: unexpected character` (Class 6).
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (route-prelock attribution).
5. `perl -ne 'print if /[^\x09\x0a\x20-\x7e]/' <artifact>` → empty (pure ASCII);
   `wc -l` → 131.
6. `git cat-file -t 2c2700dcc…` → `commit`; `git log --oneline -1 -- <artifact>` →
   `6697c680e`; `git log -1 --format='%H %ci %s'` on `6697c680e`/`e7d9a30f7`/`d22c4a3d6`;
   `stat -c '%y %n' <artifact>` → 2026-09-23 12:33:20 +0900; `git status --porcelain` on
   the unit directory → clean.
7. Ledger reads (read-only): `coverage.jsonl` CU-061 rows (all five), `units.jsonl` CU-061
   row, `campaign.lock.json` base-commit, `review-log.jsonl` (80 lines; no CU-061 row).
8. Census greps: `^/ lane:` over all 34 `.karda` (24× `w1-cc-*`, 10× `pilot-cc-*`);
   `^/ date:` (34× 2026-09-22); coverage `"lane": "w1-cu-*-karda"` (24),
   `"date": "2026-09-23"` (143).
9. Corpus-manifest reads: `contracts.jsonl` row CC-0061; `contract-files.jsonl` rows
   CF-0001831 (validators/multisig.ak, sha match) and CF-0001826; pinned-repo
   `.corpus-provenance.json`, `aiken.toml:5`, `aiken.lock`, root `ls` (no LICENSE file).
10. Module-provisioning searches: `grep -rn "VestingDatumV1|MultisigDatumV1"` over
    `src/ test/ examples/family` → fixture only; `grep -rn
    "constrType|exportValidator|spendingValidator" src/karda` → empty.
11. Sibling-record spot checks: greps into CU-037/CU-211/CU-207/CU-025 `.karda` (Class 4
    item 6) and `find … -name '*.ak'` over the pinned snapshot (vendoring claim).

## Not checked / not checkable

- No `dune build`, `make`, or test-suite run (ask prohibition); the pre-existing installed
  binary was used as-is (it ran; no stale-executable condition).
- Elaboration, type-checking, module resolution, and UPLC generation of the artifact are
  not checkable at the base commit: the route rejects the locked surface at line 1 column 1
  (fixture included), so nothing beyond the mechanical parse gate can be exercised.
  Deferred to the wave integration gate per A6/HARNESS.md.
- The filled W1 work order given to the karda lane (not in the repo) — so the provenance of
  the pinned `w1-cc-0061-karda` / `2026-09-22` tokens is inferred from wave uniformity and
  the cabol lane's "follows the ask verbatim" note, not directly evidenced.
- `singular_utxo_indexer` library source (external github dep, not vendored) — its contract
  was taken from call sites, as LIMITATIONS discloses; I could not read the library itself.
- Sibling-language artifacts in the unit directory (`.abas`, `.cabol`, `.clog`, `.pascard`)
  — out of scope (separate reviewers). I read the shared SOURCE.md/LIMITATIONS.md/
  VERIFICATION.md as unit-scoped companions and audited only their karda-relevant claims
  plus the shared provenance fields.
- Translator self-report: not in repo; not requested or reconstructed (bias control).
- Ledger writes (A11/A12): controller's step; not performed or pre-judged here.
