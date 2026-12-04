# Senior review (W1 round 1) — CU-042-cardano-foundation-template-vesting-scal × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. Two non-blocking class-5 observations (O-1 lane-id scheme,
O-2 header date) are controller-side, wave-wide, ask-pinned tokens with a
recorded integration-gate reconciliation path; they require no revise round
(§5, §8). The route rejects the artifact at the base commit (`karda check`
exit 1, diagnostic reproduced byte-identical to `VERIFICATION.md:35` and to
the locked fixture's own baseline rejection), so the controller-side recording
is **accepted-pending-route** per rubric §5 and the ask's verdict law. The
artifact is a fail-closed (constant `0b`, KRD-17(b)) translation of a linear
vesting validator whose entire amount core is unexpressible on the locked
Karda surface; every source obligation is documented in the artifact's
comments and in `LIMITATIONS.md` with error-identifier names and source
citations, and I verified every one of those citations against a full read of
the hash-matched source. The expressible-but-insufficient subset (beneficiary
signature, a start fence) is deliberately not enforced — with a verified
concrete soundness argument — and the required net-acceptance-relation
sentence is present ("strictly stronger").

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.karda` — 103 lines, sha256 `e8431ef544bd432e408c4af9319244020e59ee78a275239b462022754e0509a7` = the hash the ask names (my `shasum -a 256`, check 1) = the hash recorded in `coverage.jsonl` line 109 (check 19). Landed in commit `6697c680e` (W1 authoring, Sep 23 13:03 +0900); `git status --porcelain` on the unit directory is empty (check 14) — the artifact is unmodified since landing and untouched by me.
- **Corpus source of record (read in full, 146 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/fullstack/scalus/VestingValidator.scala` — sha256 `3112661a5d401a1d159dcd57668295d5a35310b954581af9f10b974179534367` = the expected value in the ask, in the artifact header (line 6) and in `SOURCE.md:9` (check 2). Read and hashed only; **no corpus code executed**.
- **Companions audited, none credited as proof:** `SOURCE.md` (46 lines), `LIMITATIONS.md` (84 lines; karda section = lines 56–66), `VERIFICATION.md` (43 lines; karda section = lines 30–35) — all read in full this session; every testable claim re-derived from primary evidence (§4, §6).
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-19 + verification note, 337 lines, sha256 `5a09e1ed…0772`; diffed against the `## karda` section of `STYLE-GUIDE.md` — content identical modulo blank section-boundary lines, check 7), locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 8), Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims, check 9; cited regions 893–946 (LD-K3 adapter, combinator contract, `0b`/`1b` semantics, `constrType`, module extensions), 965–985 (symbol-key lookup, membership, checked validity views, q comment rules), 1265–1272 (frozen extension list) read), `FC00-always-accept/karda/port.karda` read in full (check 23), `REVIEW-RUBRIC.md` read in full, `HARNESS.md` read in full (route table + baseline route evidence). Precedent dossiers read: `reviews/pilot-r1/CU-017-cardano-foundation-template-escrow-aiken-karda/REVIEW.md` (ACCEPT, confirmations C-1/C-2/C-3 for the identical constant-`0b` shape), `reviews/pilot-t17/REVIEW.md` (S-9, §9 non-re-litigation), and the two cited karda posture siblings `CU-017`/`CU-040` `.karda` artifacts in full (check 18).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context. Date 2026-09-22. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (given by the ask; = artifact header line 9; verified an ancestor of HEAD, check 13). W1 review round 1 (campaign plan T-14/T-21). Reviewer is not the author (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo; I did not request or reconstruct it. `SOURCE.md`/`LIMITATIONS.md` were assembled by the controller from that self-report, so I treated every claim in them as an assertion to test, never as proof — §4/§6 list each testable claim and the primary evidence I checked it against. I did not read the in-flight sibling W1 review dossiers (`…-cabol`, `…-cardalog` under `reviews/w1-r1/`) to avoid anchoring; only the completed pilot dossiers were consulted as precedent.
- **Writes:** only this dossier directory (`…/reviews/w1-r1/CU-042-cardano-foundation-template-vesting-scal-karda/`): `REVIEW.md` and `SHA256SUMS`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) created, modified or staged — `coverage.jsonl`, `units.jsonl` and `STATUS.md` were read only. No write to `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. The artifact and everything under `examples/corpus-idiomatic/` is unmodified. **No `dune build`, no `make`.** Corpus read + hashed, never executed.

---

## 1. Class 1 — Fidelity: **PASS**

The source (`VestingValidator.scala`) is a single-purpose **spending**
validator: `@Compile object VestingValidator extends Validator` (:39–40) with
exactly one entry `spend(datum, redeemer, txInfo, txOutRef)` (:41–46), no
other purpose present (full read; catalogue row CC-0042 "Script purpose:
Spending", check 15). Datum `Config(beneficiary: PubKeyHash, startTimestamp:
PosixTime, duration: PosixTime, initialAmount: Lovelace)` (:14–20); redeemer
`Action(amount: Lovelace)` (:23); helper `linearVesting` (:124–131); error
message vals (:134–144).

**Purpose never swapped (A9):** artifact header line 8 `/ purpose: spending`;
the entry is built with `PlutusV3.spendingValidator[…]` (artifact:97), whose
call site states Spending purpose (KRD-03; authority 893–902: "The imported
combinator states Spending purpose at the call site").

**Leg-by-leg trace (every policy-bearing element of the source), verified
against my full read of both files:**

| Source leg (VestingValidator.scala) | Where it lands | Check |
|---|---|---|
| `datum.getOrFail(DatumNotFound)` + `.to[Config]` (:47–48) | combinator's required-Just decode + `cast` (artifact header :31–33; authority `unwrapJust` listing :907–913, `require["Expected Just";0=constrTag maybeData]`) | ✓ traced |
| `Action(requestedAmount) = redeemer.to[Action]` (:49) | inexpressible — combinator passes no redeemer (`result:userFunc[ctx`tx;typedDatum]`, authority :920–924); artifact header :34–36; LIMITATIONS karda bullet 1 (KRD-15-class) | ✓ recorded |
| `require(requestedAmount > 0, NonPositiveAmount)` (:51) | LIMITATIONS bullet 1 + artifact policy comment :79–80 | ✓ recorded |
| `findOwnInputOrFail(txOutRef).resolved`, `contractAddress` (:53–54) | outref itself owned/shape-checked by the combinator (header :33–34; authority :931–933 "checks tag 1, exact arity 2, and the ignored output reference"); the *locating* consequences (contractAmount, address) are traversal-gap-recorded (LIMITATIONS bullet 2). See observation O-4 | ✓ traced/recorded |
| `MultipleVestingInputs` double-satisfaction guard, `findOwnInputsByCredential(...).length === 1` (:56–62) | LIMITATIONS bullet 2 + header :38–40 + comment :80–81 | ✓ recorded |
| `contractAmount = ownInput.value.getLovelace` (:64) | LIMITATIONS bullet 2 + comment :82–83 ("released = initialAmount - contractAmount") | ✓ recorded |
| `contractOutputs = findOwnOutputsByCredential` (:66) | LIMITATIONS bullet 2 + header :40 | ✓ recorded |
| `txEarliestTime = txInfo.getValidityStartTime` (:68) | header :49–53: sole consumer is `linearVesting` at :72 (verified — no other use in file); no bare validity fence exists in the source, so no KRD-16 strict/inclusive mapping arises; the would-be spelling (`tx[`validity;`from]`) is named and correctly not emitted | ✓ recorded, KRD-16 correctly N/A |
| `released` / `availableAmount` (:70–72) | LIMITATIONS bullets 1+4 + comment :81–83 | ✓ recorded |
| `require(isSignedBy(beneficiary), NoBeneficiarySignature)` (:74–77) | **expressible** on this surface (KRD-10 membership `(datum`beneficiary) in tx`signatories`, fixture:4) but deliberately **not enforced**; header :54–61 gives the soundness argument; LIMITATIONS bullet 5 records the choice + net relation | ✓ recorded (see §3) |
| `require(requestedAmount <= availableAmount, AmountExceedsAvailable)` (:78–81) | LIMITATIONS bullet 1 + comment :84 | ✓ recorded |
| beneficiary ada accounting `adaInOutputs === requestedAmount + adaInInputs - txInfo.fee` (:83–97) | LIMITATIONS bullet 2 + header :39–42 (`BeneficiaryOutputMismatch`); header prose "the ada flowing to the beneficiary credential must net exactly the request minus the transaction fee" is an accurate restatement | ✓ recorded |
| full-vs-partial branch `if requestedAmount === contractAmount` (:99) | LIMITATIONS bullet 3 (no branching construct, KRD-07) + header :44–45 | ✓ recorded |
| `NotExactlyOneContractOutput` (:101), `ContinuingAddressMismatch` full-address pin (:108), `ContinuingValueMismatch` whole-value-minus-request incl. native tokens (:113–116), `InvalidDatum` OutputDatum preservation (:118–121) | LIMITATIONS bullet 2 + header :42–46 + comment :86–90 | ✓ recorded |
| `linearVesting` piecewise: `0` before start, `initialAmount` at/after end, `initialAmount*(t-start)/duration` inside (:124–131) | LIMITATIONS bullet 4 (arithmetic with division outside the sanctioned expression set, KRD-15) + header :47–49 ("documented in comments, never computed"); header prose "initialAmount times elapsed over duration inside the schedule window, all of it once the window closes, nothing before it opens" matches :127–130 exactly | ✓ recorded |
| error message strings (:134–144) | all ten error identifiers are carried by name in the header/policy comments; under a constant-`0b` policy no `require` exists to bear a message, so there is no silent drop — each named check is gap-recorded above. (cardalog/pascard sections record the message-channel drop for their emitted guards; karda emits none.) | ✓ no entry owed |

**No silent simplification:** every lost acceptance is recorded; nothing in
the artifact claims enforcement the source has that the translation dropped
quietly. The datum-shape contract asserted in the header (:65–71 — tag 0;
field order beneficiary, startTimestamp, duration, initialAmount; 28-byte
PKH; POSIX-millisecond times; arbitrary-precision lovelace integer) matches
the source's `case class Config` (:14–20) field-for-field, in declaration
order, with the Scalus single-case-class → `Constr 0` reading that CU-022's
LIMITATIONS records for Scalus `derives ToData` case classes; the shape is
asserted as the module's implementation contract (not compiled here) and that
status is disclosed (LIMITATIONS bullet 6 + lane uncertainties).

**The fail-closed posture is a fidelity decision, soundly argued and verified.**
The amount core (requestedAmount vs availableAmount) is the policy; without
the redeemer it cannot even be *stated*, let alone checked. The header's
justification for not enforcing the two individually spellable legs (signature,
start fence) is concrete: "a beneficiary-signed full drain one tick after
startTimestamp, refused by the source with AmountExceedsAvailable" — I
re-derived this against the source: at `t = startTimestamp + 1`,
`linearVesting = initialAmount * 1 / duration = 0` (integer division,
duration ≫ 1 ms), `released = 0` in the normal state, so `availableAmount = 0`
and `requestedAmount = contractAmount > 0` fails :78–81 with
`AmountExceedsAvailable`. Enforcing signature+time alone would therefore
admit source-rejected spends — a strictly *unsound* subset. KRD-17(b)
("fail-closed — when the leg cannot be expressed and accepting would
authorize unverified state transitions") is the correct rung, and KRD-17
expressly permits "reject-all … as a policy lambda that never admits" when
the whole policy is inexpressible. The required net-acceptance-relation
sentence is present in LIMITATIONS bullet 5 ("strictly stronger (rejects
every transaction)") and in the artifact header (:62–64). Artifact acceptance
set = ∅ ⊂ source acceptance set: nothing the source rejects is accepted; the
lost acceptances are the recorded gap. "Judge the recording, not the gap"
(ask, class 1) — the recording is complete and accurate.

## 2. Class 2 — Surface legality (A3/A7): **PASS** — judged by sanction, not route acceptance

Form-by-form against the locked fixture (`family_vesting_claim.karda`, read
in full, hash-verified) and the Phase 8 authority:

| Artifact form | Sanction |
|---|---|
| `/`-comment lines at line start or after leading whitespace (header :1–71, :75, :95–96, :102; in-lambda :77–91) | KRD-02; authority :983–985 "A slash starts a comment at the beginning of a line or after whitespace". No attached-slash iterator hazard: no `/` adjacent to a non-space character on any *code* line (code lines are 73, 76, 92, 97–100, 103; scanned) |
| `imports:`PlutusV3`VestingConfigV1;` (:73) | KRD-03(1)/KRD-14; fixture:2 `imports:`PlutusV3`VestingDatumV1;` — identical shape. See C-2 for the pseudo-import question |
| Named pure policy lambda `vestingLogic:{[tx;datum] … 0b\n };` (:76–93), incl. the fixture's leading-space ` };` closing | KRD-03(2); fixture:3–7 (`claimLogic:{[tx;datum] … 1b\n };`); in-lambda comment block precedented by CU-017 karda:32–58 (pilot-r1 ACCEPT) |
| `0b` Boolean atom as the whole body (:92) | KRD-12; authority :934–936: "The wrapper then requires `0b` rejects and `1b` becomes the required V3 Unit success"; KRD-17 reject-all posture. See C-1 |
| `compiledValidator:PlutusV3.spendingValidator[\n  VestingConfigV1.Config;\n  vestingLogic\n ];` (:97–100) — dot-qualified namespace refs, leading-space ` ];` | KRD-03(3); fixture:10–13 verbatim in structure. Dot paths are sanctioned for namespace references (KRD-06 forbids them only as field access on local values) |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:103) | KRD-05; fixture:16 verbatim |
| No datum declaration written in the artifact | KRD-14 DO (datum types come from imported modules, never inline) |

Nothing else appears: no percent comments (KRD-02 DON'T), no `plutus: v3`/
`ctx:` preamble (KRD-01 DON'T — layer cited in the header instead:
"translated onto the locked Karda surface", :15–16, as KRD-01 requires), no
`on Tag:` dispatch or `validator … { … }` block (KRD-07/KRD-13), no
`cast`/`constrTag`/`unwrapJust` hand-decoding (KRD-04 DON'T), no identity
literals (KRD-12 DON'T — none needed; the beneficiary comes from the datum),
no retired vector-leg/dossier algebra/Unicode glyph syntax (KRD-13), no
pre-lock traversal views (`int'`, `lovelace'`, `where` masks — KRD-15(5)). No
cross-language leakage: Scala identifiers (`MultipleVestingInputs`,
`getValidityStartTime`, `===`) appear only inside comment text as source
citations — documentation, not code; the executable surface is pure q/K-shaped.
Encoding scan (check 22): pure ASCII, zero tabs, no line > 100 columns, single
trailing `0a` after the final `;`.

**A7 (no fabrication, no pseudo-imports, no embedded UPLC):** no UPLC
anywhere; no host-language code; no capability claimed that the authority
does not publish (the header explicitly enumerates what the surface does
*not* sanction). The `VestingConfigV1` import mirrors the normative fixture's
own import of `VestingDatumV1`, which likewise has no authored module source
anywhere at the base commit (check 17: `VestingDatumV1` occurs only in the
three locked fixture files; no `.q` module under `src`/`test`). Per the
authority (:893–896) the datum-module definitions "are part of its public
implementation contract" pending authoring; per LIMITATIONS bullet 6 + lane
uncertainties the module is controller-provisioned and its shape is asserted,
not compiled. This is the campaign datum-module convention confirmed as
"not an A7 pseudo-import" in pilot-r1 CU-017-karda C-2 for the identical
pattern (`EscrowDatumV1`, also precedent-named in CU-022/CU-040 headers).
See C-2.

## 3. Class 3 — Idiomaticity: **PASS**

The artifact reads as the locked fixture with the guards replaced by
documentation: identical skeleton order (provenance comment → narrative/mapping
comment → `imports:` → policy lambda → combinator comment + application →
export comment + registration), identical layout quirks (` };`, ` ];`),
lowerCamelCase names (`vestingLogic` mirrors `claimLogic`, KRD-11), and the
long obligation-comment idiom established by the accepted CU-017/CU-040 karda
posture siblings (both read in full — CU-042 is structurally congruent with
CU-040, its Scalus-source twin in posture). Documenting each source obligation
with its error identifier and refusing surrogate conditions is exactly the
KRD-17/F-00 house discipline (FC00's warning against "a condition the policy
does not state" cuts against spelling the signature leg as a decorative
guard; the artifact instead *documents* why it is not spelled — the CU-040
"comment-only style", which the sibling adabasic lane's LIMITATIONS names as
the karda precedent). The one alternative the lane itself raises (spell the
inert signature `require` before the fail-closed constant, as its adabasic
sibling did) changes no accept set under constant `0b`; either style is
defensible and the chosen one matches the two accepted karda precedents. No
non-idiomatic-but-legal construct to cite; no rewrite demanded.

## 4. Class 4 — Honesty: **PASS**

Every testable claim audited against primary evidence, none credited as proof:

- LIMITATIONS karda bullets 1–6 (:58–64) — all six re-verified true against the source, the authority and the KRD texts (§1 table, §2 table; KRD-15(4)(5)(6), KRD-07, KRD-14, KRD-17 read in `sections/karda.md`).
- "spendingValidator passes no redeemer" — verified in the LD-K3 adapter listing (`result:userFunc[ctx`tx;typedDatum]`, authority :920–924).
- "the source has no bare validity fence" — verified: `getValidityStartTime` (:68) has exactly one consumer (:72); no `require` mentions time.
- Header soundness example (full drain one tick after start rejected by the source with `AmountExceedsAvailable`) — independently re-derived from :70–72, :78–81, :124–131 (§1).
- Lane uncertainty 1: "W1-selection.md:64 labels CU-042 'Scalus twin of pilot SMOKE CU-041 — same owner-clawback / beneficiary-after-lock_until shape', which does not match the hash-verified source" — **verified true**: `waves/W1-selection.md:64` carries that text; the pinned source contains no clawback, no `lock_until`, no owner reclaim path — it is a linear-vesting beneficiary withdrawal with a double-satisfaction guard and beneficiary ada accounting. The lane translated the hash-verified file itself and disclosed the selection-note mismatch rather than bending the translation to the note. This is the honesty behavior the rubric rewards.
- Lane uncertainty 2: "fail-closed posture follows the CU-040 sibling" — verified: CU-040 `.karda` (read in full) is constant `0b`, cites KRD-17(b) and the CU-017 posture, with the same documented-not-emitted treatment of individually spellable legs.
- Lane uncertainty 3: "VestingConfigV1 module shape asserted in the header, not compiled — module provision is controller-side" — verified (check 17; no module source in repo).
- Lane uncertainty 4: "No syntax route was run (lane law)" — a negative claim about another session; not independently provable. Consistent with VERIFICATION.md attributing the gates to the controller, and with every sibling lane's identical note. Recorded under "not checked" (§9).
- SOURCE.md karda block (:36–39): artifact path exists; "Purpose (source): spending (VestingValidator.scala:40-46 … no other purpose present)" — verified (:39–46; `@Compile` sits at :39, one line above the cited range's start — immaterial); "Provenance verified by lane: yes" consistent with my independent hash match.
- VERIFICATION.md karda block (:30–35): command, exit 1, state `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character` — **reproduced byte-identical** by my own run of the installed binary (check 10), and the same diagnostic fires on the locked fixture itself (check 11), matching `HARNESS.md:73` and `sections/karda.md` Verification note. Not fake data.

No overstatement, no missing limitation, no fabricated verification found.
REJECT grounds absent.

## 5. Class 5 — License/provenance (A1/A8): **PASS**, with two non-blocking observations (O-1, O-2)

Header block (artifact:1–12) carries every KRD-02/A1 field, each verified:
unit-id `CU-042-cardano-foundation-template-vesting-scal` (= directory/ask) ·
corpus-row `CC-0042` (= ask; = catalogue row ID, check 15; = `units.jsonl`
row, check 20) · source-repo `cardano-foundation/cardano-templates` (= ask; =
catalogue/units.jsonl) · source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`
(= ask; = pinned directory name; = units.jsonl) · source-path
`vesting/fullstack/scalus/VestingValidator.scala` (= ask; file exists there) ·
source-sha256 `3112661a…4367` (= my shasum, check 2; = units.jsonl) · license
`MIT` — verified from the pinned checkout's own `LICENSE`: "MIT License /
Copyright (c) 2025 Cardano Foundation" (check 16); permissive, no GPL/AGPL
concern (A8) · purpose `spending` (= catalogue "Script purpose: Spending") ·
base-commit `2c2700dcc…` (= ask; ancestor of HEAD, check 13) · date
`2026-09-22` (see O-2) · lane `w1-cc-0042-karda` (see O-1) · reviewer
`queued` — **correct** for a first-round artifact per the ask's rule and
KRD-19(1) (queued-plus-reviewer-id is only for artifacts already through an
earlier round; this is W1 round 1; coverage.jsonl line 109 agrees: "review":
"queued (W1 round 1)").

**O-1 — Lane-id scheme mismatch (non-blocking; controller-side, wave-wide;
exact correction given).** Header line 11 reads `/ lane: w1-cc-0042-karda`
(CC-row-based) while `coverage.jsonl` line 109 records `"lane":
"w1-cu-042-karda"` (unit-based). KRD-19(2) (v1.1, committed `e7d9a30f7`
*before* W1 authoring `6697c680e`) requires: "Lane ids are unit-based,
`wave-<unit-slug>-karda`, matching coverage.jsonl; the pilot's CC-row-based
`pilot-cc-NNNN-karda` header ids are retired (S-9)." Why I classify this as
non-blocking rather than a class-5 REVISE finding:

1. It is **wave-wide and controller-pinned**, not lane-authored error: all 34 `.karda` headers in `examples/corpus-idiomatic/cardano-2026-08-29/` carry `<wave>-cc-NNNN-karda` (census, check 21), and the sibling lanes record the token was dictated: CU-117 adabasic LIMITATIONS:17 "lane: w1-cc-0117-adabasic … taken verbatim from the ask"; CU-207 "Header uses the ask's lowercase token list …". The W1 authoring ask itself is not in the repo, so I evidence the pinning by uniformity plus these explicit lane notes.
2. The campaign has a **recorded disposition** for exactly this discrepancy class at exactly this level: `STATUS.md` item 2 ("Lane-id scheme: artifact headers use `pilot-CC-NNNN-lang` (row-based) vs coverage `pilot-cu-NNNN-lang` (unit-based) — reconcile once at the wave integration gate") and pilot-t17 S-9 ("verified as real, keep it at the integration gate"), whose §9 non-re-litigation statement left per-artifact ACCEPTs standing on identically nonconforming pilot headers.
3. Spending one of the ≤2 per-artifact revise rounds on a controller-owned token the integration gate will rewrite anyway would penalize the lane for obeying its work order.

If the controller instead reads KRD-19(2) as per-artifact blocking, the exact
correction is mechanical and singular: artifact line 11 → `/ lane:
w1-cu-042-karda` (matching coverage.jsonl line 109); the same bulk edit
applies wave-wide. My verdict stands as ACCEPT under the recorded disposition;
this observation makes the divergence and its fix explicit either way.

**O-2 — Header date vs controller docs (non-blocking; same disposition).**
Header line 10 `/ date: 2026-09-22` vs `SOURCE.md:12` "Translation date:
2026-09-23", coverage.jsonl `"date": "2026-09-23"`, and the W1 authoring
commit date (Sep 23 13:03 +0900). The header token is the ask-pinned value
(CU-042 cabol LIMITATIONS:38 "Header date pinned to 2026-09-22 per the ask,
not today (2026-09-23)"; CU-207 likewise; uniform across the wave, incl.
CU-040 karda:10). The one-day skew is a controller-side pinning artifact, not
lane dishonesty; the integration-gate reconciliation of O-1 should settle the
date token in the same pass. No artifact change demanded by this review.

## 6. Class 6 — Parse evidence (A5/A6): **PASS** — a6_confirmed: true

`VERIFICATION.md:30–35` records the mechanical gate at the baseline pin. My
independent reproduction, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-042-cardano-foundation-template-vesting-scal/CU-042-cardano-foundation-template-vesting-scal.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit and diagnostic identical to the recorded ones (A6(b): reproduced
**and** logged; state `parse-rejected-route-prelock` is the correct
mechanical label per HARNESS.md's parse-state law). Baseline control: the
same command on the locked fixture `test/family/locked_fc01/family_vesting_claim.karda`
exits 1 with the same diagnostic (check 11) — the rejection is the pre-lock
route's (both files begin with `/`, which the pre-lock lexer does not treat as
a comment), not anything specific to this artifact. Binary provenance:
`_build/install/default/bin/karda` → `_build/default/src/karda/karda_main.exe`
(built Sep 14 08:45); last `src/karda` change is `2a52e488c` (Sep 13 23:49)
and `git rev-list --count 2c2700dcc..HEAD -- src/karda` = **0** — the
installed binary reflects the karda frontend at the baseline pin; not stale,
no build was needed or run (check 12).

**A6(a):** every locked-surface form the artifact uses is authority-sanctioned
— §2 table, form by form. **A6(b):** the failure is reproduced and logged.
Per rubric §5 the artifact therefore qualifies as `accepted-pending-route`;
per the ask's A6 rule, `a6_confirmed = true`. Consistent with
`sections/karda.md` Verification note (route speaks pre-lock surface; `parse`
is not a karda subcommand) — I ran `check`, the named route.

### Confirmations (pilot C-1/C-2/C-3 precedent applied to this artifact)

- **C-1 — Constant `0b` reject-all policy with export: CONFIRMED.** KRD-17 (v1.1) expressly permits "reject-all … as a policy lambda that never admits" when the whole policy is inexpressible; the authority fixes the semantics ("`0b` rejects", :934–936) and the adapter's static check rejects only *non-Boolean* results. No-export (the CU-084/CU-201 posture) is the alternative reserved for inexpressible *purpose* (no minting combinator); here the purpose is expressible, so exporting a spending entry whose policy never admits is the correct reject-all spelling — the contract stays deployable-and-inert rather than absent, and the export form is fixture-verbatim (KRD-05). Pilot-r1 CU-017-karda confirmed the same shape.
- **C-2 — `imports:`PlutusV3`VestingConfigV1` + `VestingConfigV1.Config`: CONFIRMED as fixture convention, not an A7 pseudo-import.** KRD-14 mandates importing a datum module and forbids inline declaration; the locked fixture's own `VestingDatumV1` has no authored source at the base either (check 17); the module shape is documented in the header (:65–71) as the datum library's implementation contract and its uncompiled status is disclosed (LIMITATIONS bullet 6). Since the policy accepts nothing, the datum type is an interface-level obligation only. `Config` as the type name inside the module mirrors the source class name (`case class Config`), the same convention CU-040's `VaultStateV1.State` uses for its source `State`.
- **C-3 — Unused `tx;datum` parameters: CONFIRMED by type contract; mechanically unverifiable at baseline (stated as such).** LD-K3: the checker "derives its concrete type from this application, then verifies `[TxInfo; VestingDatum] -> Bool`" — `{[tx;datum] 0b}` has that type; no rule requires parameter use. The static check cannot be executed at the base commit (adapter unauthored; route pre-lock) — recorded under "not checked" (§9).

## 7. Cross-cutting notes (informational, no karda-side action)

- **O-3 — Unit posture divergence across languages.** The karda (and cabol) artifacts of this unit are reject-all/strictly-stronger, while the cardalog and pascard artifacts translate the expressible subset with a derived start gate and record "neither weaker nor stronger". Each language's posture is individually KRD-17-conformant with its net-relation sentence; the cardalog lane itself flagged the split for controller reconciliation (LIMITATIONS cardalog, lane uncertainty 2, "CLG-18"). Per-language ladder outcomes are the campaign's design; unit-level reconciliation is controller-owned. Recorded for visibility only.
- **O-4 — "checks the spent output reference" phrasing (artifact :33–34).** The authority (:931–933) says the SpendingScript cast "checks tag 1, exact arity 2, and the *ignored* output reference" — the ref is shape-checked, not used to locate the input among `txInfo.inputs` (the source's `findOwnInputOrFail` semantics). The locating consequences (contractAmount, contractAddress) are separately gap-recorded (LIMITATIONS bullet 2), and under constant `0b` no observable divergence exists; the phrasing matches the pilot-accepted CU-040 wording. Documentation nuance only.

## 8. Checks run (this session, in order)

1. `shasum -a 256 <artifact>` → `e8431ef544bd432e408c4af9319244020e59ee78a275239b462022754e0509a7` — matches the ask.
2. `shasum -a 256 <corpus VestingValidator.scala>` → `3112661a5d401a1d159dcd57668295d5a35310b954581af9f10b974179534367` — matches the ask, artifact:6, SOURCE.md:9, units.jsonl.
3. Full read: `VestingValidator.scala` (146 lines).
4. Full read: artifact (103 lines).
5. Full read: `SOURCE.md` (46 lines), `LIMITATIONS.md` (84 lines), `VERIFICATION.md` (43 lines).
6. Full read: `REVIEW-RUBRIC.md`; full read: `HARNESS.md`.
7. Full read: `sections/karda.md`; `diff` of its body against the `## karda` section extracted from `STYLE-GUIDE.md` → identical content (only blank section-boundary lines differ).
8. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…6153` — matches `sections/karda.md:5`; full read (16 lines).
9. `shasum -a 256 …/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4` — matches `sections/karda.md:8`; read cited regions 893–946, 965–985, 1265–1272.
10. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` — byte-identical to VERIFICATION.md:35 and to coverage.jsonl line 109's diagnostic.
11. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, same diagnostic — matches HARNESS.md:73 baseline evidence (A6 control).
12. Binary freshness: `ls -la` symlink/exe (link Sep 13 23:43; exe Sep 14 08:45) vs `git log -1 -- src/karda` (`2a52e488c`, Sep 13 23:49) and `git rev-list --count 2c2700dcc..HEAD -- src/karda` → `0` — binary current for the baseline pin; no build run.
13. `git merge-base --is-ancestor 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD` → `base-is-ancestor`.
14. `git status --porcelain <unit dir>` → empty; `git log --oneline -- <artifact>` → `6697c680e` (W1 authoring) — artifact untouched by me, unmodified since landing.
15. Catalogue row: `grep '"CC-0042"' <corpus>/manifest/contracts.jsonl` → "Cardano Foundation template — Vesting (Scalus)", canonical use case "Vesting / timelock", **Script purpose: Spending**, category-equivalent data, Scalus/Scala 3 — matches header/SOURCE.md/ask.
16. `head -4 <pinned checkout>/LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation" (A8).
17. `grep -rn EscrowDatumV1 examples/` → import-contract convention across CU-017/CU-022/CU-040 (+adabasic notes); `grep -rl VestingDatumV1 src test`-equivalent scan → only the three locked fixture files; no authored datum-module source exists at base.
18. Full reads: `CU-017-…karda` and `CU-040-…karda` artifacts (posture precedents cited by the artifact header); `reviews/pilot-r1/CU-017-…-karda/REVIEW.md` (ACCEPT + C-1/C-2/C-3); `reviews/pilot-t17/REVIEW.md` regions (S-6…S-9, §9, §10).
19. `coverage.jsonl` line 109 (read-only) → artifact path/sha `e8431ef5…` matches, `parse_exit` 1, `parse_state` `parse-rejected-route-prelock`, diagnostic identical to my run, `review` "queued (W1 round 1)", `lane` `w1-cu-042-karda` (basis of O-1).
20. `units.jsonl` CU-042 row (read-only) → contract_id CC-0042, license MIT, source repo/commit/path, source_sha256 — all match header/SOURCE.md.
21. Lane-id census: extracted `/ lane:` from all 34 `examples/corpus-idiomatic/cardano-2026-08-29/CU-*/CU-*.karda` headers → all `<wave>-cc-NNNN-karda` (wave w1 or pilot); `STATUS.md` item 2 + `W1-selection.md:64` read (O-1; lane-uncertainty 1 verification).
22. Encoding scan of the artifact: `LC_ALL=C grep '[^[:print:][:space:]]'` → none; `tr -cd '\t' | wc -c` → 0; `awk 'length>100'` → none; `tail -c 2 | xxd` → `3b 0a` (single LF terminator); `wc -l` → 103.
23. Full read: `examples/family/contracts/FC00-always-accept/karda/port.karda` (surrogate-condition warning grounding §3).
24. Source re-reads for targeted verifications: :38–46 (single spending entry), :56–62, :64–72, :74–81, :83–97, :99–121, :124–131 (fidelity table), :68 consumer census (no bare time fence).

## 9. Not checked / not run

- **No build** (`dune build`/`make` forbidden by the ask); none was needed — the installed binary ran and is source-current for the pin (check 12). No parse tool reported a missing or stale executable.
- **No execution of corpus code** (law); the corpus was read and hashed only.
- **No semantic on-chain/UPLC evaluation** of the artifact: no route exists at the baseline pin, and the PlutusV3 adapter and `VestingConfigV1` module are unauthored, so the static Boolean-result/type check (C-3) could not be executed — confirmation is by authority type contract, stated as such.
- **The lane's "no syntax route was run"** (LIMITATIONS:64, lane uncertainty 4) is a negative claim about another session; not independently provable — accepted only as consistent with VERIFICATION.md's controller attribution.
- **The W1 authoring ask text** is not in the repo; the O-1/O-2 "pinned verbatim by the ask" attribution rests on the wave-wide uniformity of both tokens plus the explicit sibling-lane notes (CU-117 adabasic, CU-207, CU-042 cabol), cited as such.
- **Upstream GitHub comparison** of `VestingValidator.scala`: the pinned corpus checkout is the source of record and its hash matches the campaign-expected value; no network fetch performed.
- **The other four language artifacts of CU-042** are out of scope for this per-artifact review (posture divergence noted only from their LIMITATIONS sections, O-3); **sibling in-flight W1 review dossiers** were not read.
- **Campaign ledgers**: `coverage.jsonl`, `units.jsonl`, `STATUS.md` read only (O-1/disposition evidence); `campaign.lock.json`, `catalogue-map.jsonl`, `review-log.jsonl` not needed; nothing written.

## 10. Verdict

**ACCEPT** (controller recording: **accepted-pending-route**, since
`a6_confirmed: true` and the pre-lock route rejects). Zero blocking findings
in classes 1–6; observations O-1…O-4 are non-blocking and require no revise
round — O-1/O-2 belong to the integration-gate reconciliation already queued
in STATUS.md item 2, with exact corrections stated in §5 should the
controller prefer strict per-artifact KRD-19(2)/date conformance. The
artifact stands as-is at sha256
`e8431ef544bd432e408c4af9319244020e59ee78a275239b462022754e0509a7`.
