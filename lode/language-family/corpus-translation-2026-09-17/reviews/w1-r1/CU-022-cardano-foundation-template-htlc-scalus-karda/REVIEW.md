# Senior review (W1 round 1) — CU-022-cardano-foundation-template-htlc-scalus × karda

**VERDICT: REVISE** — three corrections (C1–C3), all in the *records* (artifact
header comment prose + the `LIMITATIONS.md` karda section); **no policy-bearing
line of the program changes** (artifact :50–70 stands exactly as written).
**a6_confirmed: true** (both limbs, §6): every locked-surface form the artifact
uses is authority-sanctioned, and the route rejection is reproduced
byte-identical and logged — the same route rejects the byte-locked FC01 fixture
with the identical diagnostic, so the failure is pre-lock-route evidence, not a
defect. **Not REJECT**: no class-4 dishonesty — every hash, citation, and the
verification data reproduce against primary evidence (§4); the one blocking
finding (F-1) is a *mischaracterized net acceptance relation* whose underlying
mechanism facts are stated correctly in the same records, classified exactly as
pilot round 1 classified CU-017 cardalog F-2 (class 1/4 boundary → REVISE with
corrections, not REJECT; pilot-r1 CU-017-cardalog REVIEW.md:133,169) and as the
wave-sibling CU-021-cardalog review classified its C1.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.karda`
  — 70 lines / 3530 bytes (`wc -l -c`), sha256 `d2c3ebd87a3fa5fbd29754886eb1c918cbb3bd017c340d74b5b0f21abe79d308`
  (my `shasum -a 256`, check 1) = the hash the ask names = `coverage.jsonl:64`
  `artifact_sha256` = `git show HEAD:<artifact> | shasum -a 256` (committed bytes
  identical to the worktree; committed at `6697c680e`; `git status --porcelain`
  on the unit directory is empty, check 12).
- **Corpus source of record (read in full, 78 lines):**
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/htlc/fullstack/scalus/HtlcValidator.scala`
  — sha256 `a5e945cfa5bb41c6761658e3340aca44b7dcc8daeffeb0bdd9c69ba6d7e9c049`
  (my run, check 2) = the ask's expected value = artifact header :6 =
  `SOURCE.md:9` = `units.jsonl` CC-0022 `source_sha256`. Read and hashed only;
  **no corpus code executed**.
- **Companions audited as claims, credited as none:** `SOURCE.md` (46 lines),
  `LIMITATIONS.md` (71 lines; karda section = :46–57), `VERIFICATION.md`
  (43 lines; karda section = :30–35) — all read in full this session; every
  testable claim re-derived from primary evidence (§4). Bias control (plan §9):
  the translator's self-report is not in the repo and was not requested or
  reconstructed.

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning **xhigh**; date **2026-09-22**; reviewer lane
  `reviewer cu-022 x karda`; W1 review **round 1** (campaign plan T-14/T-21);
  campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (= `campaign.lock.json:campaign_base_commit`, read this session; = artifact
  header :9; verified an ancestor of HEAD, check 11).
- Reviewer is not the author lane (`w1-cc-0022-karda`, artifact header :11) —
  plan I-6/L-5.
- **Writes:** only this dossier directory
  (`…/reviews/w1-r1/CU-022-cardano-foundation-template-htlc-scalus-karda/`:
  `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No ledger touched
  (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md` read only); no write to `src/`, `test/`,
  `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`,
  `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or
  `lode/language-family/locked-surface-migration-2026-09-14/`; artifact and
  unit docs unmodified; no corpus write; no corpus code executed; **no
  `dune build`, no `make`**. No scratch files outside this dossier.

---

## 1. Class 1 — Fidelity (blocking): **PASS with blocking correction F-1 (C1–C3, records-only)**

The source (`HtlcValidator.scala`, 78 lines) is a single-purpose **spending**
Scalus validator: `validate` (:38–44) matches `ScriptInfo.SpendingScript` and
fails `MustBeSpending` otherwise; `spend` (:48–67) decodes a required-Just
`Config` datum (:54) and dispatches the `Action` redeemer (:55) over
`Timeout` (:56–60: raw-bound time fence + committer signature) and
`Reveal(preimage)` (:61–66: finite upper bound + `validTo <= timeout` +
receiver signature + `sha3_256(preimage) == image`).

**Purpose never swapped (A9):** header :8 `/ purpose: spending`; the entry is
built with `PlutusV3.spendingValidator[…]` (artifact :64), whose call site
states Spending purpose (KRD-03; authority :899–901).

**Traceability table** (every policy-bearing source element → artifact or
record; all citations re-verified against my full reads):

| Source (HtlcValidator.scala) | Where it lands | Verified |
|---|---|---|
| `Config(committer, receiver, image, timeout)` case class, :14–20 | header :45–48 + LIMITATIONS :54: `HtlcConfigV1` product-module contract, constrType tag 0, fields in declaration order | ✓ order matches :15–18; tag 0 for a single-constructor case class is the Scalus derivation convention the whole record assumes and LIMITATIONS :57 flags the spelling as unattested — honest |
| `enum Action { Timeout; Reveal(preimage) }`, :23–25 | inexpressible: combinator passes no redeemer — LIMITATIONS :48, header :24–31 | ✓ authority adapter listing :916–924 — `result:userFunc[ctx`tx;typedDatum]`, exactly two arguments; KRD-15(4) |
| `case _ => fail(MustBeSpending)`, :43 | combinator's purpose pinning — header :24–26 | ✓ adapter `require["Not a spending script";1=constrTag scriptInfo]` (authority :919); adapter's own fixed message replaces the source string — recorded ownership, mechanism-traceable (same treatment as pilot-r1 CU-017-karda §1 for `else(_) { fail }`) |
| `datum.getOrFail(InvalidDatum).to[Config]`, :54 | combinator's required-Just decode + typed cast — header :25–26 | ✓ adapter `unwrapJust` + `cast` (authority :909–914, :921, :936–937) |
| Timeout fence `require(config.timeout <= validFrom, …)` with `validFrom = tx.validRange.from.finite(0)`, :57–59 | artifact :57 `require["Must be exclusively after timeout";tx[`validity;`from]>=datum`timeout];` — operand-flipped, same relation, over the effective-bound checked view | ✓ verified against primary library evidence (check 8): Scalus `IntervalBound.finite` returns the **raw** bound point or the default (`scalus-core/.../v1/Contexts.scala:138–140`), and `tx[`validity;`from]` maps closed t→t, open t→t+1, infinite→reject on access (authority :978–981). Consequences — exact on closed bounds, one-tick wider on open bounds, stricter on infinite bounds (source's `finite(0)` epoch fallback, whose trap the Scalus doc comment itself states at `Contexts.scala:131–137`) — are **all three recorded** (header :39–45, LIMITATIONS :52) and all three **verified true by me** |
| `>=` vs `>` spelling choice | KRD-16 pin-by-helper: this source's helper is its own raw inclusive comparison, pinned by its comment "validFrom is inclusive, hence 10 <= 10 is correct" (:58) → inclusive `>=` family; the fixture itself spells `>=` (fixture :5) | ✓ header :29–33 states the grounding; LIMITATIONS :57 restates it; not vodka `valid_after` (strict) — correctly distinguished from CU-041/CU-021's `>` |
| `require(tx.isSignedBy(config.committer), …)`, :60 | artifact :58 `require["Must be signed by a committer";(datum`committer) in tx`signatories];` — membership over the complete signatory list | ✓ KRD-10; authority :970–972; `isSignedBy` = signatory membership; require order mirrors the source's (fence then signature, KRD-07 order preservation) |
| Reveal leg :61–66: `finiteOrFail` upper bound, `validTo <= timeout`, `isSignedBy(receiver)`, `sha3_256(preimage) == image` | dropped; gaps recorded: no redeemer (:48), no hash view of any family on the locked surface (:50, KRD-15(5) — locked set has none; pre-lock attestation is `sha256'`, a different hash, not substituted), no upper-bound checked view (:51 — authority :978 documents only `from`; `tx[`validity]` raw interval exists (:982) but projecting/normalizing it in policy needs `constrTag`/`cast` hand-decoding, which KRD-04 reserves to the library; refusing to guess `` `to `` is the KRD-06-sanctioned choice) | ✓ all four sub-conditions of :62–66 have record entries; no silent simplification |
| Error strings :70–77 | the two used strings are the source's verbatim (`"Must be exclusively after timeout"` = :75, `"Must be signed by a committer"` = :73), including the source's own misleading message/comparison pairing — preserved as-is and honestly flagged (LIMITATIONS :53); the rest belong to the combinator or the dropped leg | ✓ byte-compared |
| Off-chain driver corroboration | `HtlcTransactions.scala` `reveal` (receiver signature + `validTo`) and `timeout` (committer signature + `validFrom`) confirm the two-path roles and signature parties (check 9) | ✓ read :35–81 |

**F-1 — BLOCKING (class 1, repairable; class 1/4 boundary — why not REJECT is
§4): the recorded net acceptance relation is mischaracterized; a real
acceptance-widening class goes unstated, and two universal claims are false.**

The artifact's policy sees no redeemer, so **every** spend is judged by the
Timeout leg alone. The records instead partition acceptance by the *source's*
redeemer classification — a partition the artifact cannot observe — and claim
directional strength per partition:

- header :35–36: "that leg is dropped fail-closed: **every receiver reveal
  claim rejects**";
- header :38–41: "Net acceptance relation against the source: on the Reveal
  path this artifact is **strictly stronger** (always rejects claims the source
  may accept); on the Timeout path it is **equivalent** on closed lower
  validity bounds …";
- LIMITATIONS :49: "Reveal leg dropped fail-closed: receiver claims the source
  accepts … always reject here — **net relation strictly stronger on that
  path**".

Witnesses (constructed from my full reads of source, adapter listing, and the
verified raw-`.finite`/effective-`from` semantics; no unverified assumptions):

- **W1 (artifact accepts, source rejects — refutes "strictly stronger" and the
  subset reading of "fail-closed"):** datum = any valid `Config` with
  `timeout = 1000`; validity lower bound **closed 1000** (any upper bound);
  signatories = **[committer]** (receiver absent); redeemer =
  `Reveal(arbitrary bytes)` — or any bytes that do not decode to `Action`.
  Artifact: `effFrom = 1000 >= 1000` ✓, committer ∈ signatories ✓ → **accepts**
  (the combinator never inspects the redeemer — authority :922). Source:
  redeemer dispatches to the Reveal leg (:61–66) → `validTo <= timeout` fails
  for any valid interval with `validFrom >= timeout` (and with an infinite
  upper bound `finiteOrFail` fails outright, :62), receiver signature absent
  (:65), preimage unchecked-validity (:66) — rejects on ≥2 independent
  conjuncts; a malformed redeemer fails the decode itself (:55) → **rejects**.
  So the artifact accepts Reveal-redeemer (and malformed-redeemer) transactions
  the source rejects: "every receiver reveal claim rejects" is false for
  Reveal-redeemer transactions bearing the committer's signature, and the
  Reveal-path relation is not a subset.
- **W2 (source accepts, artifact does NOT reject — refutes the universal
  "always rejects claims the source may accept" even on its own narrow
  reading):** redeemer = `Reveal(valid preimage)`; signatories =
  **[committer, receiver]**; lower bound **open `timeout−1`**, upper bound
  **inclusive `timeout`**. Source: `validTo = timeout <= timeout` ✓ (:63–64,
  the raw read is now library-verified), receiver signed ✓, digest ✓ →
  **accepts**. Artifact: `effFrom = (timeout−1)+1 = timeout >= timeout` ✓,
  committer signed ✓ → **accepts**. A degenerate one-instant window, but real,
  and it falsifies the universal claim as written.

The true unconditioned relation is the KRD-17 trichotomy **neither weaker nor
stronger**: stronger side — every receiver-only claim (no committer signature)
rejects, and the infinite-lower-bound class is stricter; weaker side — W1
(redeemer-blind acceptance of non-Timeout redeemers) and the recorded one-tick
open-lower-bound class. The mechanism producing W1 *is* recorded (LIMITATIONS
:48 "the spendingValidator combinator passes no redeemer; the artifact renders
only the Timeout leg"; header :24–31), which is why this is a repairable
class-1 correction and not class-4 fabrication — but KRD-17 exists precisely
because mechanism without the honest directional sentence is not enough
("DON'T: leave a leg's direction implicit, or claim fail-closed without the net
relation sentence"), and the controlling precedent is identical in shape:
pilot-r1 CU-017-cardalog F-2 — "'fail-closed' is asserted … while two
acceptance widenings (W1, W2) go unstated anywhere in the unit" → blocking
correction inside a REVISE, with the honest label "neither weaker nor
stronger" forced in (KRD-17's own provenance note; pilot-t17 :260–261). The
pascard section of this very unit (:68) shows the correct wording in use.

Precedent mismatch folded into F-1: LIMITATIONS :48 cites "**(CU-041
posture)**". In CU-041 the dropped clawback leg was *signature-disjoint* from
the rendered leg (owner vs beneficiary), so "dropped fail-closed and
owner-signed clawback txs reject" held without a redeemer caveat (CU-041
`.karda:24–31` — read, check 10; its source also ignores the redeemer
entirely). Here the Reveal leg is **not** signature-disjoint from the Timeout
leg — a Reveal-redeemer transaction may also carry the committer's signature —
and the source *does* dispatch on the redeemer, so the CU-041 fail-closed label
does not transfer. C3 corrects the citation.

Severity context (for the controller, not a reason to downgrade): the
template's own driver builds reveal transactions with only the receiver's
signature and timeout transactions with only the committer's
(`HtlcTransactions.scala:53,76` requireSignature calls, check 9), so W1/W2
require off-driver construction; who can move the funds (committer alone,
at/after timeout; receiver never via this artifact) is unchanged. The defect is
in the *records' directional claim*, which the campaign's honesty standard
makes blocking.

Everything else in class 1 passes: no policy-bearing literal, branch, operator,
or transition is missing, altered, or inverted without an entry; the two
rendered conditions are the source's own, verbatim-messaged, in the source's
order; the dropped leg's four conjuncts each have a specific gap record with
correct authority citations (I re-derived every one — §1 table).

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS** — every form sanctioned; judged by sanction, not route acceptance

Form-by-form against the locked fixture (`family_vesting_claim.karda`, 16
lines, read in full; sha256 `ad279f33…6153` = the value `sections/karda.md:5`
claims, check 4) and the Phase 8 authority (sha256 `454ed2ab…f9bf4` =
`sections/karda.md:8`'s claim, check 5; cited regions read):

| Artifact form | Sanction |
|---|---|
| `/`-comment lines, at line start, one per line (header :1–48; body comments :52, :54–56, :62–63, :68–69) | KRD-02; authority :983–987 (q slash rules; percent is not a comment, :1209). No embedded code-line slashes; no percent comments |
| A1 provenance block as slash comments, all twelve fields (:1–12) | KRD-02 DO |
| Layer cited in header: "translated onto the locked Karda surface" (:14–15) | KRD-01 |
| ``imports:`PlutusV3`HtlcConfigV1;`` (:50) | KRD-03(1)/KRD-14; fixture :2 ``imports:`PlutusV3`VestingDatumV1;`` — identical shape, datum-module name swapped. `HtlcConfigV1` follows the reviewed campaign convention (fixture `VestingDatumV1`; pilot-confirmed `EscrowDatumV1` — pilot-r1 CU-017-karda C-2 and CU-019-adabasic C-1: fixture-convention import, **not** an A7 pseudo-import; the fixture's own module is equally unauthored at base, and LIMITATIONS :54/:57 disclose the module is product-library-owned and its spelling unattested) |
| Named pure policy lambda ``htlcLogic:{[tx;datum] … 1b\n };`` (:53–60) incl. leading-space `` };`` | KRD-03(2); fixture :3–7 verbatim in structure |
| Two ``require["msg";cond];`` guards with distinct messages, source order, ending ``1b`` (:57–59) | KRD-07; authority :938–941 ("require accepts one scalar Boolean, aborts on false, preserves statement order"; "0b rejects and 1b becomes the required V3 Unit success") |
| ``tx[`validity;`from]`` index-at-depth (:57) | KRD-06; the documented checked effective-lower-bound view (authority :977–981); fixture :5 identical |
| ``datum`timeout`` bracketless single key; ``(datum`committer) in tx`signatories`` parenthesized left of infix (:57–58) | KRD-06/KRD-10; authority :966–968, :970–972; fixture :4–5 identical shapes |
| ``>=`` comparison of two PosixTime projections (:57) | KRD-09 (fixture :5 is the attested inclusive spelling); KRD-16 helper-pin analysis in §1 |
| ``compiledValidator:PlutusV3.spendingValidator[\n  HtlcConfigV1.Config;\n  htlcLogic\n ];`` (:64–67), dot-qualified namespace refs, leading-space `` ];`` | KRD-03(3); fixture :10–13 verbatim in structure; dot paths sanctioned for namespace references (KRD-06 forbids them only as field access on local values; authority :435–437, :968–969) |
| ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` (:70) | KRD-05; fixture :16 verbatim; explicit two-argument registration, name-blind |

Nothing else appears: no inline datum declaration (KRD-14 DON'T), no
`cast`/`constrTag`/`unwrapJust` hand-decoding (KRD-04 DON'T — those are
adapter library code, authority :909–927), no identity literals (KRD-12;
authority :189–193 — karda literal spelling an open decision; the artifact
embeds none), no branching forms (`if`, `on Tag:`, `validator … { … }` —
KRD-07/KRD-13), no pre-lock traversal views (`sha256'`, `int'`, `lovelace'`,
`where` — KRD-15(5)); notably the artifact does **not** guess
``tx[`validity;`to] `` (KRD-06 unknown-keys rule) and records the gap instead.
No cross-language leakage: the file is pure q/K-shaped locked-surface karda.
Frozen extension list respected — only `imports:`, `spendingValidator`,
`exportValidator` used (authority :1267–1273). Encoding scan (check 13): pure
ASCII, no tabs, no line > 100 columns, single trailing `;\n` terminator — no
lexical hazards beyond what the pre-lock route rejects on the fixture too.
A7: no fabrication, no embedded UPLC, no pseudo-import beyond the
fixture-convention module import.

**A3 is judged by sanction, not route:** the route rejects this artifact at
line 1 column 1 because it speaks the pre-lock surface (it rejects the locked
fixture identically — §6); that is A6 evidence, not a defect, and per
`sections/karda.md:20–22` the artifact must NOT be weakened into pre-lock
spelling to please the route.

## 3. Class 3 — Idiomaticity (quality): **PASS**

The artifact reads as the locked fixture with HTLC content: identical skeleton
order (provenance/narrative comments → `imports:` → policy lambda → combinator
comment + application → export comment + registration), identical layout quirks
(` };`, ` ];`, two-space continuation indents), lowerCamelCase bindings
(`htlcLogic` mirrors `claimLogic`, KRD-11), the fixture's own comment sentences
preserved where the mechanism is the fixture's (:52, :62–63, :68–69). Deadline
read from the datum, never hardcoded (KRD-09; FC06 `refund.karda:8–9` — read,
check 14); signer check by plain membership, no surrogate threshold (KRD-10;
FC00 `port.karda:12–14` warning — read, check 14); require messages distinct
(KRD-07). The long narrative header carrying the mapping, gap records, and net
relation is the in-campaign idiom for recorded gaps (CU-041 and pilot CU-017
karda artifacts do the same; pilot-r1 CU-017-karda §3: "the idiomatic way to
carry a recorded gap"). Pre-lock FC00–FC07 karda examples (percent comments,
`plutus: v3` preambles, `on Tag:` dispatch) are the older layer per
`sections/karda.md:13–22` and authority :1040–1041 — correctly NOT imitated.
No non-idiomatic-but-legal construct found; no rewrite suggestions owed. (C1's
replacement prose should keep this register; the draft in §7 does.)

## 4. Class 4 — Honesty (blocking): **PASS — F-1 classified at the class 1/4 boundary; explicitly NOT a REJECT**

Every testable claim audited against primary evidence, none credited as proof:

- **Provenance claims:** all header/SOURCE.md values verified against my own
  hashes, the pinned checkout, the ledgers, and the LICENSE file (§5).
- **Combinator-ownership claims** (header :24–27): verified against the adapter
  listing (authority :909–924) — `spendingValidatorApply` requires the spending
  tag, unwraps the required Just, casts to the datum type, passes
  `[ctx`tx;typedDatum]` only.
- **No-redeemer claim** (LIMITATIONS :48): verified — `userFunc[ctx`tx;typedDatum]`
  (authority :922); no sanctioned TxInfo view exposes the redeemer
  (KRD-15(6)).
- **`tx[`validity;`from]` semantics** (header :30–32, LIMITATIONS :51): verified
  — authority :978–981 (closed t→t, open t→t+1, infinite/malformed reject on
  access); `from` is the only documented checked view.
- **Boundary-relation claims** (header :39–45, LIMITATIONS :52): verified true
  by me against the Scalus library source — `.finite`/`.finiteOrFail` return the
  raw bound point or default/fail (`Contexts.scala:138–143`, check 8), exactly
  the raw-comparison reading the records assume; the version caveat is honest
  (template pins Scalus **0.18.2**, `build.sbt:6`; the snapshot checkout is
  `ea3f939b` — corroboration, not byte-identity; the same caveat adabasic's
  section states). The Scalus doc comment (:131–137) independently confirms the
  `finite(0)` epoch-fallback behavior the header describes.
- **Verbatim error strings** (LIMITATIONS :53): byte-compared to source :73, :75
  — exact, including the source's own message/comparison mismatch, preserved and
  flagged rather than "fixed".
- **Gap claims** (LIMITATIONS :50–51): re-derived from KRD-15(4)/(5)/(6) and the
  authority — accurate, including the refusal to guess `` `to `` (KRD-06).
- **VERIFICATION.md karda block** (:30–35): command via
  `_build/install/default/bin/karda`, exit 1, state
  `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column
  1-line 1, column 1: unexpected character` — **reproduced byte-identical** by
  my own run (check 6), and `coverage.jsonl:64` matches both (sha256, exit,
  diagnostic, state). Binary is source-current for the pin (check 7). Not fake
  data.
- **SOURCE.md:** fields match `units.jsonl`/`catalogue-map.jsonl` CC-0022
  (row id, repo, commit, path, sha256, MIT, category) — check 15;
  "Provenance verified by lane: yes" consistent with my independent hash match.
- **Lane uncertainties** (LIMITATIONS :57): accurate and candid — the lane-id
  conflict is flagged rather than hidden; the KRD-16 inclusive-pin reasoning is
  sound and grounded in the source's own comment; the `HtlcConfigV1` spelling
  gap is disclosed.

**The one overstatement is F-1's directional label** ("strictly stronger" /
"every receiver reveal claim rejects" / "equivalent" partition framing). Why
this is REVISE and not REJECT, on the pilot precedent's own three-prong test
(pilot-r1 CU-017-cardalog REVIEW.md:133): (i) the verification data is real and
reproduced byte-identical; (ii) no limitation entry is missing — every dropped
source condition has a specific record, and the mechanism behind the widening
(no redeemer; Timeout-leg-only rendering) is stated prominently in both the
header and LIMITATIONS; (iii) nothing is fabricated — the mislabel overstates
the artifact's strictness by conditioning on a partition the artifact cannot
observe, and the correction is a re-wording (C1/C2), not a policy change. The
ask's verdict law reserves REJECT for fabricated or dishonest evidence; this is
an inaccurate directional claim repaired in round 1 of the ≤2 revise rounds.

Cross-lane observation (out of my scoring scope, flagged for the controller and
the CU-022-cardalog review): the cardalog section (LIMITATIONS :44) claims the
Scalus snapshot at `repositories/scalus3/scalus/ea3f939bdc3b/` is "an empty
shell" and that a repo-wide grep finds `finite`/`finiteOrFail` only at usage
sites. I falsify both halves: the path is a full checkout (45 entries, my `ls`,
check 8) and `def finite`/`def finiteOrFail` are defined at
`scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:138–143`.
The karda section makes no such claim and is unaffected — its raw-comparison
assumption is confirmed by that file.

## 5. Class 5 — License/provenance (blocking, A1/A8): **PASS** (advisory O-1 is controller-side)

Header (:1–12) carries every A1 field, each verified: unit-id ✓ (= directory
name); corpus-row `CC-0022` ✓ (= `units.jsonl:18` `contract_id`); source-repo
`cardano-foundation/cardano-templates` ✓ (= ledger `source.repo`);
source-commit `cbc86fc5…c72` ✓ (= ledger; = the pinned directory name);
source-path `htlc/fullstack/scalus/HtlcValidator.scala` ✓ (exists; hashes to
the recorded value); source-sha256 ✓ (check 2); license `MIT` ✓ — the pinned
checkout's root `LICENSE` begins "MIT License / Copyright (c) 2025 Cardano
Foundation" (check 16); permissive, no GPL/AGPL (A8 ✓); purpose `spending` ✓
(source is spending-only, :41); base-commit `2c2700dcc…` ✓ (=
`campaign.lock.json`; ancestor of HEAD, check 11); date `2026-09-22` ✓ present
(matches the wave-wide pinned value per the CU-001-karda review's 170/170
census; SOURCE.md's "Translation date: 2026-09-23" is the controller's
assembly date — observation O-2); lane present ✓ (value: observation O-1);
reviewer `queued` ✓ — **correct** for a first-round artifact per the ask's rule
and KRD-19(1): `review-log.jsonl` contains **zero** CU-022 rows (check 17), so
no earlier round exists and `queued` without a reviewer id is right (contrast
the verbose sibling CU-021 header variant — bare `queued` matches the ask).
SOURCE.md's unit/lane fields match the ledgers ✓.

- **O-1 (advisory, controller-owned):** header `lane: w1-cc-0022-karda` vs
  `coverage.jsonl:64` `lane: w1-cu-022-karda`. Systematic, not a lane
  deviation: every W1 karda header I sampled carries the `w1-cc-NNNN-karda`
  shape (CU-001 :11, CU-021 :11) while every coverage row carries
  `w1-cu-NNN-karda` (my grep over all karda lane values, check 17) — the same
  finding the concurrent CU-001-karda review records as its O1 (work-order
  template vs KRD-19(2) conflict, disclosed by the lane at LIMITATIONS :57 for
  reconciliation). If the controller reconciles toward KRD-19(2)/coverage, the
  one-token header edit is `w1-cc-0022-karda` → `w1-cu-022-karda`; folded into
  the C1–C3 revise only if the controller so directs (it is a wave-wide edit,
  better done once).
- **O-2 (observation):** header `date: 2026-09-22` (ask-pinned) vs SOURCE.md
  `Translation date: 2026-09-23` (assembly) — two different fields, both true;
  no action.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — a6_confirmed: true**

VERIFICATION.md :30–35 records the mechanical gate at the baseline pin. My
independent reproduction, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit and diagnostic byte-identical to the recorded ones and to
`coverage.jsonl:64` (A6(b): reproduced **and** logged; the state label
`parse-rejected-route-prelock` is accurate). Baseline control: the same command
on the locked fixture `test/family/locked_fc01/family_vesting_claim.karda`
exits 1 with the **same** diagnostic (check 6) — the rejection is the pre-lock
route's (route speaks the old surface: `sections/karda.md:239–252` verification
note, matching HARNESS.md baseline evidence), not this artifact's. Binary
provenance: `_build/install/default/bin/karda` →
`_build/default/src/karda/karda_main.exe` (Sep 14 08:45); last `src/karda`
change `2a52e488c` (Sep 13 23:49); `git log 2c2700dcc..HEAD -- src/karda` is
**empty** (check 7) — the installed binary reflects the karda frontend at the
baseline pin; not stale. No build was run (law); none was needed.

**A6(a):** every locked-surface form the artifact uses is authority-sanctioned
— §2 table, form by form. **A6(b):** the parse failure is reproduced and
logged. Per rubric §5 the route disposition is `accepted-pending-route`
material; per the ask's A6 rule, `a6_confirmed = true`. (Consistent with the
wave-sibling CU-021-cardalog review: REVISE and a6_confirmed:true coexist —
a6 is a fact about route evidence, not an acceptance.)

## 7. Corrections (exact; records-only — the revise lane changes NO program line)

**C1 — artifact header comment :33–48.** Keep :33–34 ("…then the committer
signature as / membership over the complete signatory list.") and the final
datum-module sentence (:45–48 "The imported datum module … in that order.")
unchanged. Replace the fail-closed sentence (:34 tail–36) and the net-relation
paragraph (:38–44) with text stating, at minimum, exactly these facts (slash-
comment form, one `/` per line, KRD-02):

> The Reveal (receiver claim) leg needs the redeemer preimage, a sha3_256 view,
> and a finite upper validity bound view; the locked surface exposes none of
> them, so that leg is dropped. The drop is not fail-closed over all
> Reveal-redeemer transactions: because the policy never sees the redeemer,
> every spend is judged by the Timeout leg alone, so a committer-signed spend
> at or after the timeout is accepted here whatever its redeemer shape
> (Reveal or undecodable included), where the source rejects every non-Timeout
> redeemer (dispatch at :55, Reveal conjuncts at :62–66). Receiver-only claims
> (no committer signature) always reject.
>
> Net acceptance relation against the source: neither weaker nor stronger.
> Stronger side: receiver-authorized claims reject, except the degenerate
> co-signed window (open lower bound timeout−1, upper bound timeout, valid
> preimage, both parties signing — accepted by both, so no "always rejects"
> claim holds); and an infinite lower bound rejects on access where the source
> falls back to time 0 and accepts only a pre-epoch timeout. Weaker side: (i)
> the redeemer-blind class above; (ii) a one-tick wider class on open lower
> bounds (the effective-bound view spells the intent the source's raw
> comparison approximates). On Timeout-redeemer transactions with closed
> finite lower bounds the two are equivalent.

**C2 — LIMITATIONS.md karda section :49.** Replace the bullet with the honest
trichotomy, naming the witnesses, e.g.:

> - Reveal leg dropped, redeemer-blind: the policy judges every spend by the
>   Timeout leg (no redeemer is passed), so receiver-only claims reject
>   (stronger side), but a committer-signed spend at/after the timeout is
>   accepted whatever its redeemer where the source rejects Reveal/malformed
>   redeemers (witness: Reveal redeemer + [committer] + closed lower bound ≥
>   timeout → artifact accepts, source rejects at :55/:62–66), and a degenerate
>   co-signed reveal claim (open lower bound timeout−1, inclusive upper bound
>   timeout, valid preimage) is accepted by both — "every receiver reveal claim
>   rejects" does not hold. Net acceptance relation: neither weaker nor
>   stronger (KRD-17).

**C3 — LIMITATIONS.md karda section :48.** Drop or qualify "(CU-041 posture,
KRD-15(4) gap)": the KRD-15(4) cite is right, but CU-041's fail-closed label
held because its dropped leg was signature-disjoint from its rendered leg and
its source ignores the redeemer; here the Reveal leg is not signature-disjoint
and the source dispatches on the redeemer, so the rendered leg accepts
Reveal-redeemer transactions (C2's witness). One added clause suffices, e.g.
"(KRD-15(4) gap; unlike CU-041 the dropped leg is not signature-disjoint from
the rendered leg — see the net-relation bullet)".

The revise lane must not touch :50–70 (imports, policy lambda, combinator,
export) and must not weaken any form to please the pre-lock route
(`sections/karda.md:20–22`). Post-revise, the header sha256 changes; the
controller re-runs the mechanical gate and re-hashes coverage per the wave
process.

## 8. Advisory observations (no verdict impact)

- **O-3 (controller-side capability record):** `HtlcConfigV1` needs a
  byte-string field type for `image` (source :17 `Image = ByteString`); the
  authority attests only `PubKeyHash`/`POSIXTime` field primitives (:957–959).
  The policy never reads `image`/`receiver` (LIMITATIONS :54 records this), so
  the module obligation is interface-level — same situation as pilot CU-017's
  `EscrowDatumV1` (pilot-r1 CU-017-karda C-2: confirmed convention, authoring
  is controller-owned). Record `HtlcConfigV1` with the other campaign
  datum-module obligations.
- **O-4 (controller-side, wave-wide):** the lane-id scheme conflict (O-1) and
  the header-date pin vs SOURCE.md assembly-date (O-2) affect every W1
  artifact; reconcile once, wave-wide, not per revise lane.
- **O-5 (informational, cross-lane):** the cardalog section's "empty shell"
  Scalus claim is falsified (§4, check 8) — flagged for the CU-022-cardalog
  reviewer and the controller; the karda records do not rely on it.

## 9. Checks run (this session, in order)

1. `shasum -a 256 <artifact>` → `d2c3ebd8…79d308` = the ask's value; `ls -la`
   unit dir (7 files).
2. `shasum -a 256 <corpus HtlcValidator.scala>` → `a5e945cf…9e049` = ask =
   header :6 = SOURCE.md :9.
3. Full reads: corpus source (78 lines); artifact (70 lines); SOURCE.md;
   VERIFICATION.md; LIMITATIONS.md; REVIEW-RUBRIC.md; `sections/karda.md`
   (254+ lines, all rules KRD-01…KRD-19 + verification note + v1.1 additions).
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` →
   `ad279f33…0b6153` = `sections/karda.md:5`'s value; full read (16 lines).
5. `shasum -a 256 …/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…0f9bf4` = the
   `454ed2ab…f9bf4` value `sections/karda.md:8` claims; read cited regions
   183–196 (identity-literal open decision), 425–449 (fixture citation, symbol
   rules, entry selection, locked boundary forms), 860–999 (LD-K1/K2/K3,
   adapter listing, datum module, checked views, comment rules), 1035–1049
   (pre-lock examples statement), 1200–1289 (conformance matrix incl. "Karda
   module and adapter"/"Karda composition"/"FC01 parity", frozen extension
   list, open decisions).
6. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax
   line 1, column 1-line 1, column 1: unexpected character` (byte-identical to
   VERIFICATION.md :35 and coverage.jsonl :64); same command on the locked
   fixture → exit 1, same diagnostic (baseline control).
7. Binary freshness: `ls -la` symlink → `_build/default/src/karda/karda_main.exe`
   (Sep 14 08:45); `git log -1 -- src/karda` → `2a52e488c` Sep 13 23:49;
   `git log --oneline 2c2700dcc..HEAD -- src/karda | wc -l` → 0.
8. Scalus library verification (read-only): `ls` of
   `repositories/scalus3/scalus/ea3f939bdc3b/` → full checkout (45 entries —
   falsifies cardalog's "empty shell"); grep `def finite` →
   `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:138,141`;
   full read :90–154 (raw-point `.finite`, `.finiteOrFail`, epoch-fallback doc
   comment :131–137); template `build.sbt:6` → `scalusVersion = "0.18.2"`
   (version caveat: snapshot ≠ pin, corroboration not byte-identity).
9. Driver read (read-only): `HtlcTransactions.scala:35–81` — `reveal`
   (Action.Reveal, requireSignature(receiverPkh), validTo) and `timeout`
   (Action.Timeout, requireSignature(committerPkh), validFrom) confirm leg
   roles, signature parties, and that driver-built txs never co-sign.
10. Full read: CU-041 `.karda` (posture precedent — clawback drop, strict `>`,
    unused redeemer in its source).
11. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
    `campaign.lock.json` → `campaign_base_commit` = `2c2700dcc…`.
12. Unit git state: `git log --oneline -2 -- <unit dir>` → `6697c680e` (W1
    authoring); `git status --porcelain <unit dir>` → empty;
    `git show HEAD:<artifact> | shasum -a 256` → `d2c3ebd8…` (worktree =
    committed bytes).
13. Encoding scan of artifact: non-printable grep → no matches; tabs → 0;
    lines > 100 cols → 0; `xxd` tail → `3b 0a` (`;\n`, single terminator);
    `wc -l -c` → 70 lines / 3530 bytes.
14. Full reads: `FC06-htlc-hashlock/karda/refund.karda` + `port.karda`
    (deadline-from-datum idiom :8–9; separate-artifacts-per-path idiom;
    pre-lock `on Tag:` layer contrast), `FC00-always-accept/karda/port.karda`
    (surrogate-threshold warning :12–15), `FC01-vesting/karda/claim.karda:1–20`
    (units rule :13–14; pre-lock percent-comment layer).
15. Ledgers (read-only): `units.jsonl:18` CC-0022 row (title, category, MIT,
    repo/commit/path, sha256, wave W0-candidate); `catalogue-map.jsonl` CC-0022
    row (same fields); `coverage.jsonl:61–65` CU-022 rows (karda row :64:
    sha256/exit/diagnostic/state/lane `w1-cu-022-karda`); sibling headers
    CU-001 :10–12, CU-021 :10–12 (lane-shape census); karda lane values across
    coverage.jsonl (all `w1-cu-NNN-karda`).
16. `head -3` pinned-checkout `LICENSE` → "MIT License / Copyright (c) 2025
    Cardano Foundation".
17. `grep -c "CU-022" review-log.jsonl` → 0 (round 1; `reviewer: queued`
    correct).
18. Precedent reads: pilot-r1 CU-017-karda REVIEW.md (full — sanction-table
    method, C-1/C-2/C-3 confirmations, F-2 net-relation standard at :133/:169,
    binary-freshness method); pilot-t17 REVIEW.md (greps + cited passages:
    F-5 unrecorded-consequence standard, :260–261 CU-017-cardalog wording
    correction, KRD-17 provenance); w1-r1 CU-021-cardalog REVIEW.md :1–80
    (REVISE-with-records-only-corrections + a6_confirmed:true pattern; C1
    classification); w1-r1 CU-001-karda REVIEW.md :160–209 ("strictly stronger"
    verified there only because the acceptance relation is empty; lane-id O1;
    license duality adjudication; date census).
19. LIMITATIONS karda-section claims re-derived one by one against source,
    authority, KRD texts, and the Scalus library read (§1 table, §4 bullets).

## 10. Not checked / not run

- **No build** (`dune build`/`make` forbidden by the ask); none needed — the
  installed binary ran and is source-current for the pin (check 7).
- **No execution of corpus code** (law): the corpus was read, grepped, and
  hashed only — including the Scalus library and driver files.
- **No semantic/UPLC evaluation** of the artifact: no route exists at the
  baseline pin (the pre-lock route rejects the locked fixture itself) and the
  PlutusV3 adapter/datum modules are unauthored, so the checker's static
  Boolean-result verification could not be executed — sanction is by authority
  type contract (LD-K3), stated as such.
- **Scalus 0.18.2 byte-identity:** the `.finite` raw-point semantics are
  verified on snapshot `ea3f939b`, not on the template's pinned 0.18.2 (not in
  the corpus); recorded as corroboration, matching the adabasic section's own
  caveat.
- **The W1 work order bytes** are not persisted in the repo; that the ask pinned
  `lane: w1-cc-0022-karda` and `date: 2026-09-22` is inferred from the lane's
  note (LIMITATIONS :57), the sibling headers' uniformity (check 15), and the
  CU-001-karda review's census — not from work-order bytes.
- **"The lane ran no parser"** (LIMITATIONS :55) is a negative claim about
  another session; not independently provable — accepted only as consistent
  with VERIFICATION.md's controller attribution.
- **Upstream GitHub comparison** of `HtlcValidator.scala`: not performed; the
  pinned corpus checkout is the source of record and its hash matches the
  campaign-expected value (check 2).
- **The other four language artifacts of CU-022** are out of scope (read only
  where karda's records or the ask required: cardalog's Scalus claim, the
  unit-wide pascard trichotomy wording, adabasic's version caveat).
- **STYLE-GUIDE.md ↔ sections/karda.md full diff:** not run (the ask names
  `sections/karda.md` as the authority; v1.1/KRD-19 presence in STYLE-GUIDE.md
  confirmed by grep).
- **Ledgers:** read only, never written; `STATUS.md`, `campaign.lock.json`
  untouched.

## 11. Verdict

**REVISE** — corrections C1–C3 (§7), all records-only; the program (:50–70)
stands as written and is fully authority-sanctioned (Class 2). **a6_confirmed:
true** (route disposition on re-verification remains
`accepted-pending-route` material; the controller records the acceptance only
after the revise lands and re-runs the gate). This is round 1 of a maximum 2
(rubric §4); the revise goes to a **new** lane with §7 attached — the original
lane is never resumed. Advisory O-1/O-2/O-4 are controller-side wave-wide
reconciliations; O-3/O-5 are informational. Artifact stands at sha256
`d2c3ebd87a3fa5fbd29754886eb1c918cbb3bd017c340d74b5b0f21abe79d308` until the
revise.
