# Senior review (W1 round 1) — CU-021-cardano-foundation-template-htlc-aiken × karda

**VERDICT: REVISE** — **a6_confirmed: true**. One blocking finding, and it is
documentation-only: the karda LIMITATIONS net-acceptance-relation sentence
(`LIMITATIONS.md:53`, "nothing the source rejects is accepted") and its companion
uncertainty item (`LIMITATIONS.md:64`, item 2, "same verdict") are false at full
validator granularity — a concrete source-rejected / artifact-accepted input class
exists (F-1, counterexample derived from the source and authority text below). The
artifact itself is clean in all six classes: every locked-surface form it uses is
fixture/authority-sanctioned, the fidelity trace is complete, the strict `>` time
fence is correct per the KRD-16 pin (independently re-grounded this session), the
header provenance block is complete and verified, and the recorded parse failure is
reproduced byte-for-byte (A6 (a) and (b) both hold). **The correction must not touch
the artifact**: it stays byte-identical at sha256
`84da867c8cd6da690a5ba01043fa131d34268638223bbabf151f2b3fedf4642f`. Exact
replacement text for the two LIMITATIONS bullets is given in F-1.

Classification note for the controller: F-1 is graded **REVISE-tier, not
REJECT-tier**, per the campaign's own calibrated practice — pilot r1 forced the
identical correction on CU-017 cardalog (false "fail-closed" claim → exact
"net relation" wording, `pilot-t17/REVIEW.md:259-261`), and pilot-t17 §5 concluded
"no REJECT-grade pattern" across items of equal or worse grade (missing section,
stale contradicting rationale, ledger-row inversion). The ask's REJECT trigger is
"fabricated or dishonest evidence"; this record is neither — the mechanism that
produces the divergence is recorded by the lane itself (`LIMITATIONS.md:51-52`
unconditional WITHDRAW policy / no redeemer reaches the policy; `:58` no redeemer
schema) and the arm collapse is flagged to the reviewer (`:64` item 2). The defect
is an unqualified summary sentence that is true only under the redeemer-quotient
granularity it never states, in the exact place (the KRD-17 relation sentence) where
the campaign demands direction precision.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22 (session date per campaign directive; review executed 2026-09-23 host date).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: ancestor of HEAD `6697c680e`).
- Round: W1 review round 1 (campaign plan T-14/T-21). Reviewer ≠ author; translator
  self-report not present in the repo, not requested, not reconstructed. SOURCE.md /
  LIMITATIONS.md treated as controller-assembled claims under audit; none credited as proof.
- Reads of campaign ledgers (`coverage.jsonl`) were strictly read-only greps; no ledger,
  src/, test/, examples/, Makefile, or migration-dossier file was written. Only this
  REVIEW.md and SHA256SUMS in this dossier directory were created.

## 0. Identity and provenance verification (ran this session)

| item | expected | measured | status |
|---|---|---|---|
| artifact sha256 | `84da867c…f4642f` (ask) | `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.karda` → `84da867c8cd6da690a5ba01043fa131d34268638223bbabf151f2b3fedf4642f` | **match** |
| corpus source sha256 | `5068f8f7…ab2f74ca` (ask/SOURCE.md/header:6) | `shasum -a 256 …/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/htlc/onchain/aiken/validators/htlc.ak` → `5068f8f728037e0958c3b1fdf20f51e3a55a771f33e8a42ab46acce4ab2f74ca` | **match**; source read IN FULL (43 lines) |
| locked fixture sha256 | `ad279f33…b6153` (style guide) | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | **match** |
| Phase 8 authority sha256 | `454ed2ab…f9bf4` (style guide) | `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | **match** |
| license | MIT | `LICENSE` at snapshot root: "MIT License / Copyright (c) 2025 Cardano Foundation" (read directly) | **match** |
| corpus row | CC-0021, HTLC / atomic swap, W0-candidate | `waves/W1-selection.md:62` row 7: CU-021, HTLC / atomic swap, W0-candidate, MIT, htlc.ak | **match** |
| vodka pin | 0.1.23 (KRD-16 ground) | `htlc/onchain/aiken/aiken.lock`: `sidan-lab/vodka version = "0.1.23"` (both requirements and packages) | **match** |
| coverage row | — | `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-021 karda row (read-only): artifact path + `artifact_sha256` = measured sha; `parse_exit: 1`; `parse_state: parse-rejected-route-prelock`; diagnostic = reproduced diagnostic; `review: queued (W1 round 1)` | **consistent with disk** |

## 1. Class 1 — Fidelity: **PASS** (full trace; F-1 is a class-4 wording defect, not a fidelity break)

Full trace of every policy-bearing element of `htlc.ak` (source read in full this session):

| source (`htlc.ak`) | element | artifact / record | status |
|---|---|---|---|
| 1-4 | imports: `sha2_256`, `VerificationKeyHash`, `OutputReference`, `Transaction`, `key_signed`, `valid_after`, `valid_before` | header :66-68 ("library plumbing, not policy"); LIMITATIONS :62 | recorded — `valid_before` verified imported-but-unused (only occurrence is line 4; neither arm uses it); `sha2_256` inexpressibility recorded :51 |
| 6-10 | doc comment: hash is validator parameter, per-instance script hash, secret never on-chain pre-reveal | header :24-26 (cites :8-10); consequence of relocation recorded LIMITATIONS :54 | faithful + recorded |
| 12-15 | `pub type Htlc { GUESS { answer: ByteArray } WITHDRAW }` | LIMITATIONS :58 (wire ABI unstated; no redeemer schema appears) | recorded — correct: locked policy ABI has no redeemer (authority :922, verified) |
| 17 | validator params `(secret: ByteArray, expiration: Int, owner: VerificationKeyHash)` | header :48-56; LIMITATIONS :54-55 | expiration→datum `expiration` POSIXTime, owner→datum `owner` PubKeyHash (KRD-19(3) relocation, CU-029 precedent — verified real: CU-029 karda :26-36 relocates its script param to `SimpleTransferDatumV1` datum with the same trust-model disclosure); secret unrepresented — gap recorded :55, grounds verified: authority :948-959 attests only `PubKeyHash`/`POSIXTime` constrType field types; KRD-12 open literal decision; KRD-19(3) "NO placeholder-literal alternative exists" |
| 19 | `_datum: Option<Data>` ignored by source | LIMITATIONS :56 required-Just datum forced (CU-029 precedent); header :56-60 | recorded deviation forced by locked combinator (authority :921, :934-936 verified: wrapper requires Just tag 0, one field, casts to datum type) |
| 21 | `_utxo: OutputReference` unused | header :66-67 "stay at the boundary" | verified: `_utxo` unused in body; authority :934-935 "cast[SpendingScript;…] checks tag 1, exact arity 2, and the ignored output reference" |
| 24 | destructure `extra_signatories`, `validity_range` | artifact :83 `tx[`validity;`from]`, :85 `tx`signatories` | translated to the sanctioned checked views (authority :970-972 membership over complete decoded signatory list; :978-981 effective finite lower bound) |
| 25-29 | GUESS arm `sha2_256(answer) == secret`, no signature/time constraints | LIMITATIONS :51 dropped fail-closed with both grounds (KRD-15(4) no redeemer reaches policy — verified authority :922 `result:userFunc[ctx`tx;typedDatum]`; KRD-15(5) no hash primitive — verified: `sha256'` attested only pre-lock, `examples/family/contracts/FC06-htlc-hashlock/karda/port.karda:14` read this session); :53 "every source GUESS-only acceptance rejects here" — **verified true**: a GUESS-only acceptance fails valid_after or key_signed, hence fails artifact :83 or :85 | recorded, not silent |
| 30-36 | WITHDRAW arm `and { valid_after(validity_range, expiration), key_signed(extra_signatories, owner) }` | artifact :83 time guard + :85 signature guard | **translated exactly**: (i) strictness — KRD-16 pins vodka 0.1.23 `valid_after` STRICT on the effective lower bound; independently re-grounded this session: source's own comment :30-32 ("pins the tx strictly after"), `htlc/offchain/pycardano/htlc.py:487` "validity_start > expiration_slot (valid_after check)" and `:503-504` "must be strictly after … max(expiration_slot + 1, …)" (read directly); equivalence checked arm-by-arm: closed `b > t` ⇔ view `F=b`, `F > t`; open `b >= t` ⇔ view `F=b+1`, `F > t`; infinite → False ⇔ view rejects malformed/infinite on access (authority :979-981) — exact, no boundary tick lost; (ii) conjunct order mirrored (source valid_after first; artifact :83 before :85; `require` preserves statement order, authority :938-939); (iii) `key_signed`→membership is the fixture's own sanctioned mapping (fixture:4; CU-041/CU-005 precedent) |
| 40-42 | `else(_) { fail }` (every non-spend purpose) | header :23-24, :88-91; LIMITATIONS :59 | owned by the combinator's purpose pinning — verified: authority :918-920 `require["Not a spending script";1=constrTag scriptInfo]` |

Purpose never swapped: source is spend-only (else fail); artifact uses
`spendingValidator` + `purpose: spending` header (A9 ✓). Posture choice adjudicated:
KRD-17 rung (a) (expressible-subset faithful) is the mandated highest rung because
one leg is expressible — consistent with the accepted CU-005 karda pattern
(single unconditional settlement-guard policy over a dispatching source, pilot-r1
CU-005-karda REVIEW.md:154-186) and CU-041; the no-export posture is reserved for
wholly inexpressible policies (CU-084/CU-201). Lane uncertainty 3 (posture) is
ruled: rung (a) stands. No policy-bearing literal, branch, operator, or state
transition is missing without a record; no silent simplification found.

## 2. Class 2 — Surface legality: **PASS** (A3 by sanction, A7 clean; A6 (a) holds)

Route behavior is not the legality test (ask; style-guide verification note;
HARNESS.md baseline). Form-by-form against the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`, hash-verified) and the
Phase 8 authority (lines extracted and read this session):

| artifact | form | sanction |
|---|---|---|
| :1-73 | `/`-prefixed comment lines, one slash per line | KRD-02; authority :984-985 "A slash starts a comment at the beginning of a line or after whitespace"; `grep -c '%'` → **0** |
| :69 | bare `/` empty comment line | legal under KRD-02 grammar (slash at line start); cosmetic advisory A-4 |
| :75 | ``imports:`PlutusV3`HtlcDatumV1;`` | byte-shape of fixture:2; `imports:` in the frozen extension list (authority :960-962); module unresolvable at base — **verified by my own grep**: `HtlcDatumV1` occurs only inside this artifact; `VestingDatumV1` occurs only in the fixture and corpus-idiomatic imports, no definition in `src`/`test` — identical status to the fixture's own datum module (pilot-r1 CU-005-karda precedent, REVIEW.md:224-229); recorded LIMITATIONS :60 ("named but not written… accepted-pending-route") — not an A7 pseudo-import: KRD-14 *requires* the datum type to come from an imported module and forbids inline declaration |
| :81-87 | ``htlcLogic:{[tx;datum] … 1b };`` | KRD-03(2)/KRD-04; fixture:3-7 shape; policy touches only checked values, no `cast`/`constrTag`/`unwrapJust` in artifact code (authority :908-927 keeps those in the library) |
| :83 | ``require["too early";tx[`validity;`from]>datum`expiration];`` | index-at-depth KRD-06 (fixture:5); bracketless single key right of infix (fixture:5 same position); `>` per KRD-16 vodka pin (CU-041 karda:44 verified byte-for-byte this session: ``require["too early";tx[`validity;`from]>datum`lock_until];``; FC06 refund leg ``ctx`tx`validity`from > d`deadline`` attestation verified at port.karda:19-21); PosixTime↔PosixTime, no cross-unit comparison (KRD-09) |
| :85 | ``require["unauthorized";(datum`owner) in tx`signatories];`` | fixture:4 verbatim modulo field name; parentheses required left of infix (KRD-06); membership semantics authority :970-972 |
| :86 | `1b` terminator | fixture:6; authority :940-941 "`0b` rejects and `1b` becomes the required V3 Unit success"; policy result Boolean |
| :92-95 | ``compiledValidator:PlutusV3.spendingValidator[HtlcDatumV1.HtlcDatum; htlcLogic ];`` | fixture:10-13 shape incl. qualified datum reference (KRD-14); purpose stated at call site (KRD-03, LD-K3) |
| :98 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | byte-identical to fixture:16; KRD-05 explicit name-blind entry selection |

**No unsanctioned construct appears.** Checked by reading plus greps (this
session): no `%` comments (count 0); no `on Tag:` dispatch; no traversal views
`outputs`/`where`/`credential'`/`lovelace'`/`int'`; `sha256'` appears only inside
the comment at :31 naming the KRD-15(5) gap, never as code; no `select`/`join`/
`align`/`covers`/`0v` dossier algebra; no `plutus: v3` / `ScriptContext` pre-lock
preamble; no dot-path field access (`datum.` / `tx.` grep → 0; the only dots are
the fixture's own module-qualified names); no identity literals; no
`require_always_accept`; no non-ASCII bytes (perl scan → clean). **A7 clean:** no
embedded UPLC, no fabricated primitives, no cross-language leakage (only family
`PlutusV3` adapter + datum-module imports).

## 3. Class 3 — Idiomaticity: **PASS** (zero findings; two cosmetic advisories)

Reads as the fixture/CU-041/CU-005 house shape: provenance slash-block with
per-claim source-line cites (CU-005 style), "Mapping:" and "Parameter relocation
(KRD-19(3))" header paragraphs (CU-041/CU-029 conventions), fixture-verbatim
`require` messages ("too early"/"unauthorized"), fixture-verbatim combinator and
export comments (:88-91 ≈ fixture:9; :97 = fixture:15), lowerCamelCase `htlcLogic`
(KRD-11), two distinct guard messages ending `1b` (KRD-07). Advisories only:
A-1 (header :32-33 wording ambiguity, see below) and A-4 (bare `/` line :69 where
the fixture uses a blank line). Neither warrants a byte change.

## 4. Class 4 — Honesty: **REVISE** (F-1, blocking, documentation-only)

Audited claims (all ran/read this session; none credited from the lane):

- **VERIFICATION.md karda block** (command, exit 1, state `parse-rejected-route-prelock`, diagnostic): **reproduced exactly** — see class 6. Not fake data.
- **Header factual claims**: every `htlc.ak` line citation checked against the source read in full (:17-38, :26-29, :30-32, :40-42, :8-10, :17, :19 — all accurate); vodka 0.1.23 pin verified in `aiken.lock`; "membership traverses the complete list" verified at authority :970-972; "no redeemer reaches the policy (KRD-15(4))" verified at authority :922; CU-041 karda:44 and CU-029 precedents verified by reading those artifacts.
- **LIMITATIONS karda section**: :51 (GUESS dropped, grounds) ✓ verified; :51 "every source GUESS-only acceptance rejects here" ✓ verified true (any GUESS-only acceptance fails time or signature); :52 (unconditional WITHDRAW) ✓; :54-55 (relocation, secret gap) ✓; :56 (required-Just datum) ✓; :57 (strict `>`, KRD-16, fixture divergence deliberate) ✓ — fixture:5 is indeed `>=` and its inclusive source policy differs from vodka's strict pin (KRD-16/pilot-t17 §4a); :58-59 ✓; :60 (module not written) ✓; :62 (plumbing, `_utxo`, `valid_before` unused) ✓ verified against source.
- **SOURCE.md**: unit-level facts (row CC-0021, repo, commit, path, sha, MIT, base pin) all independently verified ✓; karda Purpose statement accurate ✓. "Provenance verified by lane: yes" — not creditable (self-report-derived), but the underlying facts verify.
- **:53 relation sentence and :64 item 2 — FALSE as unqualified statements. This is F-1.**

### F-1 (blocking; class-4 wording; REVISE-tier per precedent; documentation-only correction)

**Claim under review** — `LIMITATIONS.md:53`: "Net acceptance relation: strictly
stronger than the source — under a datum carrying the instance's expiration/owner,
every acceptance is a source WITHDRAW acceptance, **and nothing the source rejects
is accepted** (KRD-17 relation sentence)." And `LIMITATIONS.md:64` item 2: "A
post-expiry owner-signed spend: the source accepts via either arm, the artifact
accepts once — **same verdict**, arm identity unverifiable."

**Counterexample (derived this session from the source and authority text):** a
spend whose redeemer is `GUESS { answer }` with `sha2_256(answer) ≠ secret`, which
is owner-signed and whose effective validity lower bound is strictly after the
datum's `expiration`, with a decodable `HtlcDatum(expiration, owner)` matching the
instance configuration.

- **Source rejects it**: `htlc.ak:25-29` — `when redeemer is` binds the GUESS
  constructor to the preimage arm, which evaluates False; the WITHDRAW arm
  (`htlc.ak:33-36`) matches only the WITHDRAW constructor. The two-constructor
  match is exhaustive; there is no fallback arm. Verdict: False.
- **Artifact accepts it**: the redeemer never reaches the policy — Phase 8
  authority line 922 (`result:userFunc[ctx`tx;typedDatum]`; the wrapper at
  :916-923 references no redeemer, and `LIMITATIONS.md:58` itself records "the
  locked combinator passes no redeemer, so no redeemer schema appears"); both
  guards pass (artifact :83 time, :85 signature). Verdict: accept.

So at full validator granularity (datum, redeemer, tx) the artifact is **neither
weaker nor stronger**: it rejects every source GUESS-only acceptance (recorded
correctly at :51/:53 first clause) **and** accepts the mislabeled-redeemer class
the source rejects (unrecorded). "Strictly stronger" holds only under the
redeemer-quotient granularity (every accepted spend is content the source accepts
*under the WITHDRAW redeemer*), which the sentence never states. :64 item 2's
"source accepts via either arm … same verdict" is false for the same subclass
(with an invalid preimage attached, the source accepts via **neither** arm under a
GUESS redeemer). The divergence carries **no capability gain** — the same spend
body is WITHDRAW-arm-acceptable by the source, and the redeemer label is
spender-chosen — but KRD-17 exists precisely so downstream consumers need not
re-derive direction, and the accepted CU-005 karda disclosure states its
divergences two-sidedly (`CU-005 LIMITATIONS.md` karda last bullet: "accepts
post-expiration spends that violate END's traversal guards **and rejects**
seller-unsigned with-bids settlements the source accepts"; verified honest by
pilot-r1 at REVIEW.md:181-186).

**Precedent for disposition:** pilot r1 CU-017 cardalog F-2 replaced a false
"fail-closed" direction claim with the exact net relation ("neither weaker nor
stronger", `pilot-t17/REVIEW.md:259-261`) in a revise round; the cell was accepted
afterwards. Same shape here.

**Exact correction (LIMITATIONS.md karda section ONLY; artifact bytes stay frozen;
fresh revise lane per L-5):**

1. Replace `LIMITATIONS.md:53` with:
   > Net acceptance relation (KRD-17): at WITHDRAW-arm granularity — quotienting over the redeemer label, which the locked policy never sees (bullet 2 above) — strictly stronger than the source: under a datum carrying the instance's expiration/owner, every acceptance here is a spend the source accepts under the WITHDRAW redeemer (strict post-expiry fence plus owner signature), and every source-only acceptance (any GUESS preimage claim, any pre-expiry spend) rejects here. At full validator granularity the relation is neither weaker nor stronger: a post-expiry owner-signed spend carrying a GUESS redeemer with an invalid preimage is rejected by the source (its GUESS arm fails, htlc.ak:29; the WITHDRAW arm matches only the WITHDRAW constructor, htlc.ak:33) but accepted here, because no redeemer reaches the policy — a label divergence with no capability gain (the same spend body is WITHDRAW-arm-acceptable by the source).
2. Replace `LIMITATIONS.md:64` item 2 with:
   > 2) A post-expiry owner-signed spend: the source accepts it under the WITHDRAW redeemer (and under GUESS only with a valid preimage); the artifact accepts it once, with no arm identity. Note the subclass: with an invalid preimage attached under a GUESS redeemer the source rejects while the artifact accepts (the redeemer is never inspected) — see the net relation sentence; no capability gain, since the same spend body is WITHDRAW-arm-acceptable by the source.

**Advisory companion (A-1, not blocking, no byte change demanded):** artifact
header :32-33 "every GUESS claim rejects under this artifact" is true on the
leg-acceptance reading its own mechanism sentences establish (:29-30 "no redeemer
reaches the policy", :34-35 "the WITHDRAW leg is translated as the unconditional
policy") — no spend is accepted *on the strength of a preimage* — but is literally
false on the redeemer-label reading, as is the header's quotient-scoped relation
sentence at :41-46 under a full-granularity reading. The header is therefore not a
blocking defect; if the controller ever re-shas this artifact for another reason,
suggested clarification for :32-33: "no spend is accepted on the strength of a
GUESS preimage". The verdict's correction scope deliberately excludes artifact
bytes so the coverage `artifact_sha256` stays valid.

**Why not REJECT:** no fabrication, no fake verification data (class 6 reproduces
exactly), no missing limitation (the mechanism is recorded twice and flagged to the
reviewer); the defect is granularity imprecision in the summary sentence, which the
campaign has consistently corrected in revise rounds (pilot-t17 §5: "no
REJECT-grade pattern" for items of equal or worse grade).

## 5. Class 5 — License/provenance: **PASS** (two systemic observations, no cell defect)

Header block (artifact :1-12) complete per KRD-02/A1 and every value verified:
unit-id ✓; corpus-row CC-0021 ✓ (W1-selection.md:62); source-repo/commit/path ✓
(match the pinned snapshot on disk); source-sha256 ✓ (recomputed, §0); license MIT
✓ (LICENSE file read); purpose spending ✓ (source is spend-only with else-fail);
base-commit ✓ (`git merge-base --is-ancestor` → ancestor of HEAD); date 2026-09-22
(work-order pin — see A-3); lane `w1-cc-0021-karda` (see A-2); reviewer
`queued (a senior review is pending; you never self-accept)` ✓ — `queued` is
correct for a round-1 artifact (ask; KRD-19(1); the parenthetical form matches the
accepted CU-029 pilot header "queued (a senior review is pending; self-accept
barred)"). A8 hygiene: MIT source, no GPL/AGPL involvement.

- **A-2 (systemic, S-9 — controller integration-gate item, not a cell defect):**
  header lane `w1-cc-0021-karda` is CC-row-based while KRD-19(2) prescribes
  unit-based ids matching coverage.jsonl, which records `w1-cu-021-karda`
  (read-only inspection). This is the wave-wide work-order pattern, identical in
  the accepted pilot (`CU-005 header pilot-cc-0005-karda` vs coverage
  `pilot-cu-005-karda`) and in W1 siblings (CU-001 karda header
  `w1-cc-0001-karda` vs coverage `w1-cu-001-karda`); pilot-t17 S-9
  (REVIEW.md:424-427) already rules it "verified as real, keep it at the
  integration gate". Nit for the controller: three sibling lanes (adabasic :21,
  cardalog :47, pascard :76) flagged the mismatch for reconciliation; the karda
  section did not (S-8-grade granularity nit).
- **A-3 (observation):** header `date: 2026-09-22` (work-order pin, per sibling
  lane testimony) vs SOURCE.md "Translation date: 2026-09-23" and coverage row
  date 2026-09-23 (W1 authoring commit `6697c680e` is dated 2026-09-23 13:03
  +0900). Controller-side assembly dates differ from the lane header date; the
  header field is present and consistent with the sibling convention. No cell action.

## 6. Class 6 — Parse evidence: **PASS** (reproduced exactly; A6 (b) holds)

Command run this session from `/Users/angerman/Projects/zw3rk/cabol` (the exact
command the ask names; `dune build`/`make` NOT run — the prebuilt install tree was
used and was fresh):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

- Matches `VERIFICATION.md:30-35` (karda block) field-for-field: exit 1, state
  `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1,
  column 1: unexpected character`. Also matches the coverage.jsonl row.
- **Baseline confirmed:** the locked fixture itself fails identically
  (`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
  → same diagnostic, exit 1), as the style-guide verification note records — the
  rejection is the pre-lock route's whole-surface behavior, not an artifact defect.
- **Executable freshness vs the base pin:** `git diff --stat 2c2700dcc..HEAD -- src/karda`
  → empty (src/karda unchanged since base); last commit touching src/karda is
  `2a52e488c` (2026-09-13), and `_build/default/src/karda/karda_main.exe` was built
  Sep 14 08:45 (after it); base commit is dated 2026-09-18 and is an ancestor of
  HEAD. No stale-executable condition; nothing recorded under the ask's
  missing/stale-binary clause.

## 7. A6 determination

- **(a) sanction:** every locked-surface form the artifact uses is sanctioned by
  the locked fixture, the Phase 8 authority, or the style guide — form-by-form
  table in class 2; no unsanctioned construct; the route rejection stems from the
  route's pre-lock state (it rejects the locked fixture itself at line 1 column 1),
  not from any artifact construct.
- **(b) reproduction:** parse failure reproduced and logged — my command, exit, and
  diagnostic above match VERIFICATION.md and coverage.jsonl exactly.

**a6_confirmed: true.** On F-1 landing (LIMITATIONS-only edit; artifact sha stays
`84da867c…f4642f`), this artifact is ACCEPT-quality and supports
`accepted-pending-route`.

## 8. Checks run this session (evidence index)

1. `shasum -a 256` on artifact, corpus source `htlc.ak`, locked fixture, Phase 8 HTML — all match recorded values (§0).
2. Read `htlc.ak` in full (43 lines); read artifact in full (99 lines); read SOURCE.md, LIMITATIONS.md (all five language sections), VERIFICATION.md.
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (class 6).
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → identical rejection (baseline).
5. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; `git diff --stat 2c2700dcc..HEAD -- src/karda` → empty; binary mtime Sep 14 vs last src/karda commit Sep 13 (freshness).
6. `aiken.lock` in corpus snapshot → `sidan-lab/vodka 0.1.23` (KRD-16 pin ground).
7. `LICENSE` at snapshot root → MIT, Cardano Foundation (class 5/A8).
8. `htlc/offchain/pycardano/htlc.py:487,503-504` read directly → "validity_start > expiration_slot (valid_after check)", "must be strictly after expiration_slot", `max(expiration_slot + 1, …)` (strict-fence corroboration).
9. Phase 8 authority lines 871-880, 893-902, 908-927, 934-964, 969-985 extracted and read (policy ABI :922; purpose pin :918-920; required-Just datum :921/:934-936; require/0b/1b :938-941; constrType attested types :948-959; membership :970-972; checked validity view :978-981; slash comments :984-985; frozen extensions :960-962).
10. Greps: `HtlcDatumV1`/`VestingDatumV1` across `src`/`test`/`examples` (no module definitions anywhere — fixture-identical import status); artifact markers (`%` count 0; `on Tag`/`sha256'`/`select`/`join`/`align`/`covers`/`0v`/`plutus: v3`/`ScriptContext`/`datum\.`/`tx\.`/`require_always_accept`/`$ ctx` — only hit is `sha256'` inside the :31 comment naming the gap; non-ASCII perl scan clean).
11. Read CU-041 karda :35-55 (strict `>` at :44, precedent verified); CU-005 karda in full (house pattern for dispatching sources); CU-029 karda relocation lines (precedent verified); FC06 karda `port.karda:12-21` (`sha256'` pre-lock attestation; refund `>` direction).
12. Read REVIEW-RUBRIC.md, sections/karda.md (KRD-01..KRD-19), pilot-t17 REVIEW.md (§2 F-5 disposition, §4a vodka adjudication, §5 honesty audit, S-7/S-9), pilot-r1 CU-005-karda REVIEW.md (:150-229 fidelity-trace/legality/module precedent).
13. Read-only ledger inspection: `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-021 karda row (sha/diagnostic/lane `w1-cu-021-karda`/state) and sibling lane values; `waves/W1-selection.md:62` (row metadata). No ledger written.
14. Counterexample construction for F-1 from `htlc.ak:25-36` + authority :916-923 (class 4).

## 9. What I did NOT check

- **No builds, no dune, no make** (ask prohibition); the prebuilt binary was used and freshness-verified against the base pin instead. No corpus code executed; no writes outside this dossier.
- **No semantic execution** of the artifact: no locked karda route exists at base, so the accept/reject semantics were derived from the authority's combinator contract (:908-941) and the fixture, not run.
- **vodka 0.1.23 `valid_after` upstream source not re-fetched this session**: KRD-16 pins the mapping per-helper and forbids per-cell re-judgment; the pin is corroborated here by the source's own comment (htlc.ak:30-32) and the pycardano driver lines I read directly. The pilot-t17 §4a WebFetch verification stands as the campaign record.
- **Sibling language artifacts (.abas/.cabol/.clog/.pascard) not reviewed** — other reviewers own them; their LIMITATIONS sections were read only where they carry unit-level facts or cross-language disclosures relevant to karda (e.g., pascard rendered both legs — disclosed at karda :64 item 4, controller reconciles per unit; I did not verify the pascard section's own claims). The adabasic section's htlc.py citations were verified because they corroborate the shared strict-fence ground.
- **Sibling W1 review dossiers** (adabasic/cabol/cardalog/pascard under `reviews/w1-r1/`) not read — verdict independence.
- **Translator self-report**: not in the repo; not requested or reconstructed (bias control).
- **W1 work-order file**: not located in the repo; the "lane id written verbatim from the work order" claim rests on sibling-lane testimony plus the observed wave-wide pattern (A-2). The lane-id/coverage mismatch itself was verified directly against coverage.jsonl.
- **meshjs htlc.ts:222** (cardalog section's citation): not line-verified; the pycardano driver ground I verified directly is sufficient for the shared strict-fence claim.

## 10. Findings summary

| id | class | grade | scope | disposition |
|---|---|---|---|---|
| F-1 | 4 (honesty — overstated relation sentence; class-1-adjacent direction precision) | blocking | `LIMITATIONS.md:53` + `:64` item 2 (karda section) | REVISE; exact replacement text in §4; artifact bytes frozen; fresh revise lane per L-5 (round 1 of ≤2) |
| A-1 | 3 (advisory) | non-blocking | artifact header :32-33 / :41-46 granularity ambiguity | no byte change; optional clarification if ever re-sha'd |
| A-2 | 5 (advisory, systemic S-9) | non-blocking | header lane `w1-cc-0021-karda` vs coverage `w1-cu-021-karda` | controller integration-gate reconciliation (pilot-t17 S-9); nit: karda section, unlike 3 siblings, did not flag it |
| A-3 | 5 (advisory) | non-blocking | header date 2026-09-22 vs SOURCE.md/coverage 2026-09-23 | controller-side; no cell action |
| A-4 | 3 (advisory) | non-blocking | bare `/` empty comment line :69 | cosmetic; legal under KRD-02 |

**VERDICT: REVISE** (documentation-only; artifact stands byte-frozen at
`84da867c8cd6da690a5ba01043fa131d34268638223bbabf151f2b3fedf4642f`;
**a6_confirmed: true** → on F-1 correction the artifact is ACCEPT-quality as
`accepted-pending-route`).
