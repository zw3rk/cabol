# Senior review (W1 round 1) — CU-040-cardano-foundation-template-vault-scalus × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes; seven non-blocking observations (§8) recorded for the
controller, none requiring an artifact change. The pre-lock route rejects the
artifact at the base commit (exit 1, diagnostic reproduced byte-identical to
`VERIFICATION.md:35`, `coverage.jsonl:104`, and the locked fixture's own
baseline rejection), so the controller-side recording is
**accepted-pending-route** per rubric §5 and the ask's verdict law. The
artifact is a fail-closed (constant `0b`) translation of the four-redeemer
Scalus vault whose entire policy obligation set is unexpressible on the locked
Karda surface; every obligation is documented in the artifact's comments and
in `LIMITATIONS.md` with source-line citations, and I verified every one of
those citations against a full read of the source. The expressible-and-sound
subset is provably empty (§1), the degenerate constant policy is
authority-sanctioned and precedent-accepted (§6 C-1), and the lane's flagged
uncertainties are all resolved in the artifact's favor (§6).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.karda`
  — 101 lines / 5434 bytes (`wc -l -c`), sha256
  `99ad1126f11ea59be8701df92438127ea4ab0377e501bc5580a2b8a25f15383d`
  (my `shasum -a 256`, check 1) = the hash the ask names = `coverage.jsonl:104`
  `artifact_sha256` = `git show HEAD:<artifact> | shasum -a 256` (check 11 —
  committed bytes identical to worktree; landed at `6697c680e`, W1 authoring;
  `git status --porcelain` on the unit directory is empty).
- **Corpus source of record (read in full, 257 lines):**
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vault/fullstack/VaultValidator.scala`
  — sha256 `95e48a9f8c63f2e09538e59eee4bb6e1b7faf3464dd3f5fd0987fe13da7994bc`
  (my run, check 2) = the ask's expected value = artifact header :6 =
  `SOURCE.md:9` = `units.jsonl:35` / `catalogue-map.jsonl:40` `source_sha256`.
  Read and hashed only; **no corpus code executed**.
- **Companions audited as claims, credited as none:** `SOURCE.md` (46 lines),
  `LIMITATIONS.md` (92 lines; karda section = :52–69), `VERIFICATION.md`
  (43 lines; karda section = :30–35) — all read in full this session; every
  testable claim re-derived from primary evidence (§4). Bias control (plan
  §9): the translator's self-report is not in the repo and was not requested
  or reconstructed.

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning **xhigh**; date **2026-09-22** (as pinned by the ask; review
  executed 2026-09-23); reviewer lane `reviewer cu-040 x karda`; W1 review
  **round 1** (campaign plan T-14/T-21); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= `campaign.lock.json`
  `campaign_base_commit`, read this session; = artifact header :9; verified an
  ancestor of HEAD, check 11).
- Reviewer is not the author lane (`w1-cc-0040-karda`, artifact header :11) —
  plan I-6/L-5.
- **Writes:** only this dossier directory
  (`…/reviews/w1-r1/CU-040-cardano-foundation-template-vault-scalus-karda/`:
  `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No ledger touched
  (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md` read only); no write to
  `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`,
  `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or
  `lode/language-family/locked-surface-migration-2026-09-14/`; artifact and
  unit docs unmodified; no corpus write; no corpus code executed; **no
  `dune build`, no `make`**. No scratch files outside this dossier.

---

## 1. Class 1 — Fidelity (blocking): **PASS**

The source (`VaultValidator.scala`, 257 lines) is a single-purpose
**spending** Scalus validator (`object VaultValidator extends Validator` with
a `spend` override, :64–79; corpus manifest `contracts.jsonl` CC-0040 "Script
purpose: Spending", check 14). `spend` decodes the required-Just `State` datum
(:72, `d.getOrFail(NoDatumExists).to[State]`) and dispatches the `Action`
redeemer (:73–78) over four paths: `Deposit` (:81–103), `InitiateWithdrawal`
(:105–144), `FinalizeWithdrawal` (`finalize`, :146–161), `Cancel`
(:163–184), plus helpers (:188–216) and ~30 error strings (:219–256).

**Purpose never swapped (A9):** header :8 `/ purpose: spending`; the entry is
built with `PlutusV3.spendingValidator[…]` (artifact :95), whose call site
states Spending purpose (KRD-03; authority :899–901). The source has no
minting/other-purpose face — no dual-purpose question arises.

**Traceability table** (every policy-bearing source element → artifact or
record; all citations re-verified against my full reads):

| Source (VaultValidator.scala) | Where it lands | Verified |
|---|---|---|
| `State(owner, recoveryKey, status, amount, waitTime, finalizationDeadline)`, :14–22 | header :51–57 + LIMITATIONS :62: `VaultStateV1` module contract, constrType tag 0, six fields in declaration order | ✓ order matches :15–20 exactly; tag 0 for the single case class is the derivation convention LIMITATIONS flags as module-owned — honest |
| `d.getOrFail(NoDatumExists).to[State]`, :72 | combinator's required-Just decode + typed cast — header :27–29 | ✓ adapter `unwrapJust`/`cast` (authority :909–914, :921, :936–937) |
| `ownRef` param + `findOwnInputOrFail`, :70, :82, :117, :149, :198 | combinator "checks the spent output reference" (header :28–29); no own-input view in policy — LIMITATIONS :59–60 | ✓ authority :934–935: `cast[SpendingScript;…]` "checks tag 1, exact arity 2, and the ignored output reference" — the header claim is the authority's own wording; the own-input *value* relation is correctly recorded as a gap |
| Redeemer dispatch over 4 `Action`s, :25–29, :73–78 | inexpressible: combinator passes no redeemer — header :29–31, :66, LIMITATIONS :54 | ✓ `result:userFunc[ctx`tx;typedDatum]` — exactly two arguments (authority :922); KRD-15(4) |
| Deposit: no signature; exactly-one vault output to own credential (:84→:197–202); owner+recoveryKey kept (:85→:209–216); output lovelace strictly above input (:91); ada-only (:89); entire vault spent (:92→:188–192); new-datum amount == output lovelace (:94); waitTime/deadline/status kept (:95–102) | artifact comment :67–72 enumerates every leg; gaps recorded LIMITATIONS :59–60 | ✓ leg-by-leg against source; comment says "strictly above" matching `>` at :91 |
| InitiateWithdrawal: status Idle (:106–109); owner signs (:112–115); exactly-one output, same owner (:117–124); lovelace conserved `>=` (:127–130); requestTime = **finite validity upper bound** (:132–136 `to.finiteOrFail`); deadline = requestTime + waitTime (:137); output datum Pending with that deadline (:138–143) | artifact comment :73–77; upper-bound gap recorded LIMITATIONS :61 (KRD-06/KRD-15(6)); arithmetic inside the dropped output-datum obligation | ✓ authority documents only `tx[`validity;`from]` (:978–981); no upper-bound view exists on the locked surface and the artifact does not guess `tx[`validity;`to]` (KRD-06 unknown-keys law) |
| FinalizeWithdrawal: status Pending (:147); `validRange.isEntirelyAfter(deadline)` (:148); entire vault spent (:149–150); nothing back to vault credential (:152–153); ≥1 owner-credential output (:154–157); owner total ≥ amount (:158–160) | artifact comment :78–82 (the ≥1-output leg at :157 is not separately named — obs. O-2; it sits inside LIMITATIONS :60's cited range 149–160 and bites only at amount = 0, a corner the unit's pascard section :81 names explicitly) | ✓ the parenthetical mapping "strict > over the effective finite lower-bound view" is correct: for closed lower bound c, entirely-after ⇔ c > d; for open o, ⇔ o+1 > d, and the checked view F maps o→o+1, so every finite arm reduces to F > d; infinite lower bound rejects on access (authority :978–981) where the source's `isEntirelyAfter(−∞)` is false — same verdict class |
| Cancel: recovery key signs, NOT owner (:167–170); status Pending (:172); exactly-one output, same owner **and recoveryKey** (:174–175→:209–216); datum amount kept (:177); output lovelace == datum.amount (:178–181); output datum Idle (:182); waitTime kept (:183) | artifact comment :83–85 ("keeping owner, amount and wait time … exactly the datum amount … Idle") — the recoveryKey-preservation leg of `requireSameOwner` is not named in this comment (obs. O-1) but is recorded in LIMITATIONS :59, which cites `requireSameOwner`, the cancel body 174–183, and names "owner/recovery-key/status/wait-time/deadline preservation" | ✓ leg-by-leg against source |
| `Status` enum Idle/Pending + isIdle/isPending (:31–48) | header :58–60 + LIMITATIONS :64: no single-tag `constrType` spelling for a two-constructor sum; module owns the field; policy never reads status | ✓ authority :948–956 — `constrType` takes one explicit tag; attested field primitives are `PubKeyHash`/`POSIXTime` (:957–959); same situation as pilot CU-017's two-constructor `EscrowDatum` (pilot-r1 C-2) |
| Error strings :219–256 | not carried — LIMITATIONS :66 (fail-closed policy emits no require guards, so no message surface exists) | ✓ artifact contains no `require`; nothing claims otherwise |

**The inexpressibility claim is verified, not credited.** Header :29–40 and
LIMITATIONS :54–61 claim: the combinator passes no redeemer (✓ authority
:922 — two arguments only); no sanctioned TxInfo view exposes outputs, output
data, values, or credentials (✓ the documented checked views are
`tx[`validity;`from]` and the raw `tx[`validity]` interval, authority
:978–982, plus fixture-attested `tx`signatories` membership — nothing else;
projecting the raw interval would need `constrTag`/`cast` hand-decoding, which
KRD-04 reserves to the library); no finite upper-bound view (✓ only `from` is
documented; KRD-15(6) makes any other view an unsanctioned guess); the frozen
extension list is exactly `module`/`imports:`/`constrType`/`cast`/
`spendingValidator`/`exportValidator` (✓ authority :1266–1273).

**The expressible-*and-sound* subset is provably empty — I re-derived the
artifact's own argument (header :31–43) and it holds.** Because the policy
never sees the redeemer, any transaction it accepts is accepted under **all
four** redeemer shapes (the tx author picks the redeemer after seeing the
policy). Soundness (no source-rejected acceptance) therefore requires the
acceptance set to lie in the intersection of the four paths' source
relations. That intersection is empty on the datum-status guards alone:
InitiateWithdrawal requires Idle (:106–109) while FinalizeWithdrawal (:147)
and Cancel (:172) require Pending — no datum satisfies both — before counting
the output/value/upper-bound obligations that have no sanctioned view at all.
Hence no nontrivial sound policy exists, and the individually spellable legs
(owner signature, recovery signature, time fence — KRD-10/KRD-09 views exist)
cannot be enforced without manufacturing false acceptances: the header's
witness (:48–50) — a recovery-key-signed spend with a `FinalizeWithdrawal`
redeemer that pays the owner nothing — is valid (the source's finalize path
never checks the recovery key and requires owner payout ≥ amount, :154–160;
an owner-signature-only or time-fence-only guard fails symmetrically, e.g. an
owner-signed pre-deadline Pending spend). KRD-17's ladder is correctly
climbed: rung (a) expressible-subset-faithful is unavailable (any spelled
subset is either unsound or unsatisfiable, and a deliberately unsatisfiable
guard conjunction would be a surrogate condition — the FC00 warning), so rung
(b) fail-closed applies ("accepting would authorize unverified state
transitions" — exactly the redeemer-blind hazard), and the choice + net
relation are recorded as KRD-17 requires. The family idiom of separate
artifacts per decision path (KRD-15(4); FC06 `refund.karda:10–13` — read,
check 16) does not rescue it: each per-path artifact would still need the
output/value/upper-bound views, so every one would be reject-all too, while
splitting one on-chain validator into four scripts would change contract
identity — the same reasoning the accepted pilot-r1 CU-017-karda review §1
applied, and the campaign unit structure lists exactly one `.karda`
(SOURCE.md:37).

**Net acceptance relation stated and correct (KRD-17):** header :44–46
("strictly stronger - this artifact rejects every transaction") and
LIMITATIONS :55 ("strictly stronger than the source - it rejects every
transaction the source may accept"). Set-theoretically: artifact acceptance
set = ∅ (constant `0b`; authority :938–941 "`0b` rejects") ⊊ source
acceptance set (non-empty — e.g. a conforming Deposit). This is the
same-round standard the CU-001-karda review applied ("'strictly stronger' …
set-theoretically correct for an empty acceptance relation", its §Class 4);
contrast CU-022-karda, whose REVISE rested on a *non-empty* acceptance set
with redeemer-blind false acceptances — no witness of that kind exists here,
and I searched for one (any accepted transaction at all would have to pass
the combinator's structural checks and then `0b`; there are none). The terse
tail clause "accepts nothing the source accepts and nothing it rejects"
(:45–46) is true under its natural parallel reading ("accepts nothing [that]
the source accepts and [accepts] nothing [that] it rejects"); see obs. O-3.

**Datum-handling equivalence under fail-closed:** missing datum → source
`getOrFail` fails, combinator `require["Expected Just";…]` rejects — same
verdict; malformed datum (incl. a non-28-byte owner under the module's PKH
typing, LIMITATIONS :63) → source's typed decode or later PKH use fails,
combinator `cast` fails — same verdict class (reject); well-formed datum →
source may accept, artifact rejects — exactly the recorded net deviation. No
unrecorded divergence.

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS** — every form sanctioned; judged by sanction, not route acceptance

Form-by-form against the locked fixture (`family_vesting_claim.karda`, 16
lines, read in full; sha256 `ad279f33…0b6153` = the value `sections/karda.md:5`
claims, check 4) and the Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`,
sha256 `454ed2ab…0f9bf4` = `sections/karda.md:8`'s claim, check 5; cited
regions read):

| Artifact form | Sanction |
|---|---|
| `/`-comment lines at line start or after leading whitespace, one `/` per line (header :1–60; in-lambda :64, :66–89; :93–94; :100) | KRD-02; authority :983–987 (q slash rules; a slash after whitespace starts a comment). No percent comments anywhere (my scan: `%` count 0, check 13); no attached-slash misuse — the only in-code tokens are identifiers, brackets, backticks, and `0b` |
| A1 provenance block as slash comments, all twelve fields (:1–12) | KRD-02 DO; same field order as the accepted CU-017/CU-022 headers |
| Layer cited in header: "translated onto the locked Karda surface" (:15–16) | KRD-01 |
| ``imports:`PlutusV3`VaultStateV1;`` (:62) | KRD-03(1)/KRD-14; fixture :2 ``imports:`PlutusV3`VestingDatumV1;`` — identical shape, datum-module name swapped. Fixture-convention import, **not** an A7 pseudo-import: KRD-14 *mandates* a module import and forbids inline declaration; the fixture's own `VestingDatumV1` has no authored source at base either (my grep over `src/`, `test/`, `examples/family/` finds it only in the three locked fixture files, check 12); the authority publishes datum modules as the adapter's "public implementation contract" (:895–896, :943–954); precedent pilot-r1 CU-017-karda C-2 confirmed the identical `EscrowDatumV1` case, which this artifact's header (:51–52) expressly invokes. LIMITATIONS :62/:64/:69(3) disclose the module is controller-owned and the Status/amount field spellings unattested — nothing smuggled |
| Named pure policy lambda ``vaultLogic:{[tx;datum] … 0b\n };`` (:65–91) incl. leading-space `` };`` | KRD-03(2); fixture :3–7 verbatim in structure |
| `0b` Boolean atom as the whole body (:90) | KRD-12 (Boolean atoms); authority :938–941: "The adapter statically rejects a policy function with a non-Boolean result. Thus `0b` rejects and `1b` becomes the required V3 Unit success" — a constant Boolean passes the static contract. KRD-15(8) flags the degenerate-constant *combination* as "confirm with review"; KRD-17 (v1.1) explicitly permits "reject-all … as a policy lambda that never admits" when the whole policy is inexpressible; precedent: pilot-r1 CU-017-karda C-1 confirmed the always-reject mirror, ACCEPT + a6_confirmed (review-log row read, check 15). This review confirms it here (§6 C-1) |
| ``compiledValidator:PlutusV3.spendingValidator[\n  VaultStateV1.State;\n  vaultLogic\n ];`` (:95–98) — dot-qualified namespace refs, leading-space `` ];`` | KRD-03(3); fixture :10–13 verbatim in structure. Dot paths are sanctioned for namespace references (KRD-06 forbids them only as field access on local values; authority :968–969). The qualified type `VaultStateV1.State` mirrors the source's own name for the datum (`case class State`, :14) |
| ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` (:101) | KRD-05; fixture :16 verbatim; explicit two-argument registration, name-blind |
| No datum declaration written in the artifact | KRD-14 DO (datum types come from imported modules, never inline) |

Nothing else appears: no `cast`/`constrTag`/`unwrapJust` hand-decoding
(KRD-04 DON'T — adapter library code, authority :909–927); no identity
literals (KRD-12; authority :1281–1282 open decision — the artifact embeds
none and relocates nothing, KRD-19(3) not triggered: the source has no
validator parameters beyond tx/redeemer/datum/ownRef); no branching forms
(`if`, `on Tag:`, `validator … { … }` — KRD-07/KRD-13); no pre-lock traversal
views (`credential'`, `lovelace'`, `where` masks, `int'` — KRD-15(5); the
FC05 vault example's pre-lock shapes, read for contrast, check 16, are
correctly NOT imitated); notably the artifact does **not** guess
``tx[`validity;`to]`` (KRD-06 unknown-keys rule) and records the gap instead;
no dossier/retired algebra or Unicode glyphs (KRD-13). No cross-language
leakage: the file is pure q/K-shaped locked-surface karda. Frozen extension
list respected — only `imports:`, `spendingValidator`, `exportValidator` used
(authority :1266–1273). Encoding scan (check 13): pure ASCII (non-printable
grep empty), 0 tabs, no line > 100 columns, single trailing `;\n` terminator
(`xxd` tail `…lidator];.` + `0a`) — no lexical hazards beyond what the
pre-lock route rejects on the fixture too. A7: no fabrication, no embedded
UPLC, no pseudo-import beyond the fixture-convention module import.

**A3 is judged by sanction, not route:** the route rejects this artifact at
line 1 column 1 because it speaks the pre-lock surface (it rejects the locked
fixture identically — §7); that is A6 evidence, not a defect, and per
`sections/karda.md:20–22` the artifact must NOT be weakened into pre-lock
spelling to please the route.

## 3. Class 3 — Idiomaticity (quality): **PASS**

The artifact reads as the locked fixture with the guards replaced by
documentation: identical skeleton order (provenance/narrative comments →
`imports:` → policy lambda → combinator comment + application → export
comment + registration), identical layout quirks (`` };``, `` ];``, two-space
continuation indents), lowerCamelCase bindings (`vaultLogic` mirrors
`claimLogic`, KRD-11), and the fixture's own mechanism comments preserved
verbatim where the mechanism is the fixture's (:64, :93–94, :100 = fixture
:1, :9, :15). The long narrative header carrying the mapping, gap records,
soundness argument, and net relation is the in-campaign idiom for recorded
gaps — the accepted CU-017 karda artifact (read in full, check 15) has the
same shape, down to the per-path obligation comments inside the policy lambda
and the closing "Fail closed." line; the accepted CU-201/CU-084 disposition
records and the CU-001-karda review's Class-3 ruling ("canonical accepted
disposition-record for the language") are the same family. Deadline-style
agreement values are never hardcoded (KRD-09 — vacuously: no guard exists);
no surrogate threshold or surrogate condition anywhere (KRD-10 DON'T; the
FC00 warning cuts *in favor* of the bare constant here). Pre-lock FC00–FC07
karda examples (percent comments, `plutus: v3` preambles, `on Tag:` dispatch)
are the older layer per `sections/karda.md:13–22` — correctly not imitated.
No non-idiomatic-but-legal construct found; no rewrite suggestions owed.

## 4. Class 4 — Honesty (blocking): **PASS — no REJECT ground; two record nits are obs. O-3/O-6**

Every testable claim audited against primary evidence, none credited as proof:

- **Provenance claims:** all header/SOURCE.md values verified against my own
  hashes, the pinned checkout, the ledgers, the corpus manifest, and the
  LICENSE file (§5).
- **Combinator-ownership claims** (header :27–31): verified against the
  adapter listing (authority :906–941) — required-Just decode ✓
  (`unwrapJust` :909–914, :921, :936–937), "checks the spent output
  reference" ✓ (the authority's own phrase for `cast[SpendingScript;…]`,
  :934–935), "passes no redeemer" ✓ (`userFunc[ctx`tx;typedDatum]`, :922).
- **Status-contradiction claim** (header :32–36, LIMITATIONS :56): verified
  against source :106–109 (Idle) vs :147, :172 (Pending) — the guards are
  exactly as described.
- **Soundness witness** (header :47–50): verified valid (§1) — a
  recovery-key-signed FinalizeWithdrawal paying the owner nothing is
  source-rejected (:154–160) while satisfying a recovery-signature-only
  policy.
- **"KRD-17(b); the CU-017 karda posture"** (header :43, LIMITATIONS :55):
  KRD-17(b) text checked in `sections/karda.md:292–308`; CU-017 karda is
  indeed the accepted constant-`0b` precedent — `review-log.jsonl` row
  `pilot-r1-CU-017-…-karda`: verdict ACCEPT, a6_confirmed true, resolution
  "ACCEPT -> accepted-pending-route" (read-only grep, check 15); the CU-017
  artifact itself read in full — same posture, same skeleton.
- **"in the EscrowDatumV1 pattern"** (header :51–52): CU-017's import is
  `` imports:`PlutusV3`EscrowDatumV1; `` (CU-017 artifact :30) and pilot-r1
  C-2 confirmed the convention — accurate.
- **Module-contract claims** (header :51–60, LIMITATIONS :62–65): field order
  = source :15–20 ✓; owner/recoveryKey used only as PubKeyHash ✓ (:113, :154,
  :168 are the sole crypto uses; equality uses :213–214 compare the same
  values — the "faithful type-level narrowing" label in LIMITATIONS :63 is
  fair and its strictness consequence is recorded); waitTime/deadline as
  POSIX-ms ✓ (`PosixTime`, :8, :19–20); amount as arbitrary-precision
  lovelace integer ✓ (`BigInt`, :18); Status as a no-single-tag-spelling sum
  ✓ (:31–33 nullary cases; authority :948–959 single-tag `constrType`,
  attested primitives `PubKeyHash`/`POSIXTime` only). The "authority lines
  957–959" citation in LIMITATIONS :65 checks out (my Read numbering:
  :957–959 carry the PubKeyHash/POSIXTime/capitalization sentences).
- **Gap claims** (LIMITATIONS :54–61): re-derived one by one from KRD-15(4)/(5)/(6),
  KRD-06, and the authority — accurate, including the refusal to guess
  `` `to `` and the own-input-value gap.
- **VERIFICATION.md karda block** (:30–35): command via
  `_build/install/default/bin/karda`, exit 1, state
  `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column
  1-line 1, column 1: unexpected character` — **reproduced byte-identical**
  by my own run (check 6), and `coverage.jsonl:104` matches (sha256, exit,
  diagnostic, state, baseline pin). Binary is source-current for the pin
  (check 7). Not fake data.
- **SOURCE.md:** fields match `units.jsonl:35`/`catalogue-map.jsonl:40`
  CC-0040 (row id, title, Wallet / custody, MIT, repo/commit/path, sha256,
  wave W1) and the corpus manifest row (check 14); "Provenance verified by
  lane: yes" consistent with my independent hash match.
- **Lane uncertainties** (LIMITATIONS :69): accurate and candid — all five
  resolved in §6; the lane-id conflict is flagged rather than hidden.
- **Net-relation sentence** (:44–46): "strictly stronger" correct for ∅
  acceptance (§1); the terse tail clause is true under its natural reading —
  obs. O-3 records the ambiguity, not a falsehood. LIMITATIONS :55's version
  ("it rejects every transaction the source may accept") is unambiguous.
- **One citation slip found in the controller-assembled record** (obs. O-6):
  LIMITATIONS :63 cites "(16-17)" for the owner/recoveryKey `ByteString`
  declarations; they are at source :15–16 (:17 is `status`). The substantive
  claim is true at the cited neighborhood; slip recorded, no artifact impact.

No overstated fidelity claim, no missing limitation for any dropped source
obligation (the two comment-enumeration nits, O-1/O-2, have correct LIMITATIONS
coverage), no fabricated verification. REJECT grounds absent.

## 5. Class 5 — License/provenance (blocking, A1/A8): **PASS** (advisories O-4/O-5 are controller-side)

Header (:1–12) carries every A1 field in the sibling-standard order, each
verified: unit-id ✓ (= directory name); corpus-row `CC-0040` ✓ (=
`units.jsonl:35` `contract_id`); source-repo `cardano-foundation/cardano-templates`
✓ (= ledger `source.repo`); source-commit `cbc86fc5…c72` ✓ (= ledger; = the
pinned directory name); source-path `vault/fullstack/VaultValidator.scala` ✓
(exists; hashes to the recorded value; note the units.jsonl row itself flags
the path quirk "vault/fullstack/, not fullstack/scalus" — the header follows
the file's real location); source-sha256 ✓ (check 2); license `MIT` ✓ — the
pinned checkout's root `LICENSE` begins "MIT License / Copyright (c) 2025
Cardano Foundation" (check 17); permissive, no GPL/AGPL (A8 ✓); purpose
`spending` ✓ (= manifest "Script purpose: Spending", check 14; source is
spending-only); base-commit `2c2700dcc…` ✓ (= `campaign.lock.json`; ancestor
of HEAD, check 11); date `2026-09-22` ✓ present (wave-pinned value; obs.
O-5); lane present ✓ (value: obs. O-4); reviewer `queued` ✓ — **correct** for
a first-round artifact per the ask's rule and KRD-19(1): `review-log.jsonl`
contains **zero** CU-040 rows (check 15), so no earlier round exists and bare
`queued` without a reviewer id is right. SOURCE.md's unit/lane fields match
the ledgers ✓.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — a6_confirmed: true**; lane confirmations C-1/C-2/C-3 granted

VERIFICATION.md :30–35 records the mechanical gate at the baseline pin
(mechanical state `parse-rejected-route-prelock`). My independent
reproduction, from `/Users/angerman/Projects/zw3rk/cabol`, with the exact
command the ask names:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit and diagnostic byte-identical to the recorded ones and to
`coverage.jsonl:104` (A6(b): reproduced **and** logged; the state label is
accurate). Baseline control: the same command on the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` exits 1 with the **same**
diagnostic (check 6) — the rejection is the pre-lock route's (route speaks
the old surface: `sections/karda.md:239–252` verification note), not this
artifact's. Binary provenance: `_build/install/default/bin/karda` →
`_build/default/src/karda/karda_main.exe` (Sep 14 08:45); last `src/karda`
change `2a52e488c` (Sep 13 23:49); `git log 2c2700dcc..HEAD -- src/karda` is
**empty** (check 7) — the installed binary reflects the karda frontend at the
baseline pin; not stale. No build was run (law); none was needed — no
missing/stale-executable finding arises.

**A6(a):** every locked-surface form the artifact uses is authority-sanctioned
— §2 table, form by form. **A6(b):** the parse failure is reproduced and
logged. Per rubric §5 the route disposition is `accepted-pending-route`
material; per the ask's A6 rule, `a6_confirmed = true`. (Consistent with the
wave-sibling CU-022-karda review: REVISE and a6_confirmed:true coexist there;
here both hold with ACCEPT — a6 is a fact about route evidence, not an
acceptance.)

### The lane's flagged uncertainties (LIMITATIONS :69) — all resolved

- **C-1 — Constant `0b` fail-closed policy: CONFIRMED** (KRD-15(8)'s
  "confirm with review" item). The authority specifies the semantics directly
  ("Thus `0b` rejects and `1b` becomes the required V3 Unit success",
  :938–941), the static check rejects only *non-Boolean* results, and KRD-17
  (v1.1) expressly permits "reject-all … as a policy lambda that never
  admits" when the whole policy is inexpressible. The sound posture is forced
  here, not merely permitted: §1's intersection argument shows any accepting
  redeemer-blind policy would admit source-rejected spends. The artifact
  manufactures no acceptance, states no surrogate condition (the FC00
  warning), and matches the accepted CU-017 karda mirror (pilot-r1 C-1;
  review-log ACCEPT + a6_confirmed).
- **C-2 — `imports:`PlutusV3`VaultStateV1` + unused `tx;datum`: CONFIRMED**
  as fixture convention and type contract (pilot-r1 C-2/C-3 pattern). KRD-14
  mandates the module import; the fixture's own `VestingDatumV1` is equally
  unauthored at base (check 12); the checker "derives [the policy's] concrete
  type from this application, then verifies `[TxInfo; VestingDatum] -> Bool`"
  (authority :897–899) — here `[TxInfo; State] -> Bool`; a q lambda binds its
  parameters whether or not the body uses them, and no rule requires
  parameter use. The static check itself is not executable at the baseline
  pin (route pre-lock, adapter unauthored) — recorded under "not run", §10.
  The module's faithful authoring is a controller-owned interface obligation
  (obs. O-7): it needs a Status sum-type field and an arbitrary-precision
  amount field beyond the attested `PubKeyHash`/`POSIXTime` primitives — both
  gaps already recorded (LIMITATIONS :64–65), and with constant `0b` the
  policy never reads either field, so the obligation is interface-level only.
  The amount question the lane routes to the reviewer: CONFIRMED as recorded
  — the authority attests "POSIXTime is an arbitrary-precision integer"
  (:957–959); a distinct lovelace/Integer primitive is product-library
  authoring, same status as CU-022's `image` byte-string obligation (its
  review O-3).
- **C-3 — Lane token `w1-cc-0040-karda`: controller-side** (obs. O-4) — the
  work-order shape conflicts with KRD-19(2)/coverage (`w1-cu-040-karda`)
  wave-wide, exactly as the CU-022 (O-1) and CU-001 (O1) reviews found; the
  lane disclosed the conflict itself (LIMITATIONS :69(4)). One-token edit if
  the controller reconciles; better done once, wave-wide, not per revise lane.
- **"No parse/check route was run [by the lane]"** (LIMITATIONS :67): a
  negative claim about another session; not independently provable — accepted
  only as consistent with VERIFICATION.md's controller attribution and plan
  L-4. Recorded under "not checked", §10.

## 7. Checks run (this session, in order)

1. `shasum -a 256 <artifact>` → `99ad1126f11ea59be8701df92438127ea4ab0377e501bc5580a2b8a25f15383d`
   = the ask's value; `ls -la` unit dir (8 files: 5 artifacts + 3 companions).
2. `shasum -a 256 <corpus VaultValidator.scala>` → `95e48a9f8c63f2e09538e59eee4bb6e1b7faf3464dd3f5fd0987fe13da7994bc`
   = ask = artifact header :6 = SOURCE.md :9 = units.jsonl/catalogue-map row.
3. Full reads: corpus source (257 lines); artifact (101 lines); SOURCE.md;
   VERIFICATION.md; LIMITATIONS.md; REVIEW-RUBRIC.md (70 lines, all six
   classes + verdict rules + §5 A6 caveat); `sections/karda.md` (337 lines,
   KRD-01…KRD-19 + verification note + v1.1 additions).
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` →
   `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` =
   `sections/karda.md:5`'s value; full read (16 lines).
5. `shasum -a 256 …/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`
   = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims; `wc -l` = 1337;
   read cited regions 885–989 (LD-K3: adapter listing, require/0b/1b,
   constrType, PubKeyHash/POSIXTime, extensions, membership, validity views,
   comment rules) and 1255–1289 (conformance "Karda" row, frozen extension
   list, open decisions incl. the 28-byte-literal one).
6. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda
   syntax line 1, column 1-line 1, column 1: unexpected character`
   (byte-identical to VERIFICATION.md :35 and coverage.jsonl :104); same
   command on the locked fixture → exit 1, same diagnostic (baseline control).
7. Binary freshness: `ls -la` symlink → `_build/default/src/karda/karda_main.exe`
   (Sep 14 08:45); `git log -1 -- src/karda` → `2a52e488c` Sep 13 23:49;
   `git log --oneline 2c2700dcc..HEAD -- src/karda | wc -l` → 0.
8. Full reads of companions' cross-referenced sibling sections: LIMITATIONS
   pascard :71–91 (amount=0 corner :81) — karda-relevant corroboration only.
9. LIMITATIONS karda-section source-line citations re-derived line-by-line
   against the full `VaultValidator.scala` read (§1 table): :73–78, :106–109,
   :112–115, :148, :167–170, :84–99, :117–124, :174–183, :197–216, :88–94,
   :127–130, :149–160, :177–181, :136, :14–22, :18, :31–33, :219–256 — all
   correct except the off-by-one at :63 ("(16-17)" for the ByteString fields,
   actually :15–16; obs. O-6).
10. `grep -c "CU-040" review-log.jsonl` → **0** (round 1; `reviewer: queued`
    correct); `grep "CU-017" review-log.jsonl | grep karda` → pilot-r1 row:
    verdict ACCEPT, a6_confirmed true, "ACCEPT -> accepted-pending-route".
11. Git corroboration: `git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
    `campaign.lock.json` → `campaign_base_commit` = `2c2700dcc…`;
    `git show HEAD:<artifact> | shasum -a 256` → `99ad1126…` (worktree =
    committed bytes); `git status --porcelain <unit dir>` → empty;
    `git log --oneline -2 -- <unit dir>` → `6697c680e` (W1 authoring).
12. `grep -rn "VaultStateV1\|VestingDatumV1" src test examples/family`
    (corpus-idiomatic excluded) → `VestingDatumV1` only in the three locked
    fixture files; `VaultStateV1` nowhere — neither module has an authored
    repo source; the import convention is symmetric with the fixture.
13. Encoding scan of artifact: `wc -l -c` → 101 lines / 5434 bytes;
    non-printable grep (`LC_ALL=C`) → no matches; tabs → 0; lines > 100 cols
    → 0; `%` count → 0; `xxd` tail → `];` + single `0a` terminator.
14. Corpus manifest (read-only): `grep '"CC-0040"' manifest/contracts.jsonl`
    → "Script purpose: Spending", "Category: Wallet / custody", Scalus /
    Scala 3, title "Cardano Foundation template — Vault (Scalus)" — matches
    header :8 purpose, the ask's category, SOURCE.md.
15. Precedent reads (full): pilot-r1 CU-017-karda REVIEW.md (160 lines —
    C-1/C-2/C-3 confirmations, empty-expressible-subset standard, per-regime
    datum-equivalence method) and the CU-017 karda artifact (68 lines —
    identical fail-closed skeleton); w1-r1 CU-001-karda REVIEW.md :140–224
    ("strictly stronger … set-theoretically correct for an empty acceptance
    relation"; KRD-17 disposition-record sanction via CU-201/CU-084; O1/O2
    lane-id and date advisories); w1-r1 CU-022-karda REVIEW.md (full — F-1
    net-relation standard distinguished: non-empty acceptance set with
    redeemer-blind witnesses; O-1 lane-token advisory; fixture-convention
    import ruling).
16. FC-example contrast reads: `FC06-htlc-hashlock/karda/refund.karda:1–20`
    (separate-artifacts-per-path design note :10–13 as KRD-15(4) cites;
    deadline-from-datum :7–8; pre-lock percent layer) and
    `FC05-vault-claim-cancel/karda/port.karda:1–30` (pre-lock `plutus: v3`
    preamble, inline datum declaration, `on Claim:`/`other:` dispatch,
    `credential'`/`where`/`lovelace'`/`+/` traversal — none imitated by the
    artifact).
17. `head -3` pinned-checkout `LICENSE` → "MIT License / Copyright (c) 2025
    Cardano Foundation".
18. Ledgers (read-only): `units.jsonl:35` + `catalogue-map.jsonl:40` CC-0040
    rows (title, Wallet / custody, MIT, repo/commit/path, sha256, wave W1,
    Scalus-twin-of-CC-0039 note); `coverage.jsonl:104` CU-040 karda row
    (sha256 `99ad1126…`, baseline pin `2c2700dcc…`, exit 1, diagnostic
    byte-identical, state `parse-rejected-route-prelock`, lane
    `w1-cu-040-karda`, review "queued (W1 round 1)", gate_verdict OK);
    `campaign.lock.json` (base commit, corpus root).
19. `grep -n "KRD-16\|KRD-17\|KRD-19" STYLE-GUIDE.md` → present at
    :1511/:1543/:1574 — the workspace style guide carries the v1.1 rules the
    review relies on (KRD-17 ladder, KRD-19 conventions).
20. LIMITATIONS karda-section claims re-derived one by one against source,
    authority, KRD texts, ledgers, and the precedent reviews (§1 table, §4
    bullets, §6 confirmations).

## 8. Non-blocking observations (no artifact change required; controller-side where noted)

- **O-1 — Comment enumeration nit (artifact :83–85).** The Cancel obligation
  comment lists "keeping owner, amount and wait time" but not the
  recovery-key-preservation leg of `requireSameOwner` (source :175 → :213–214
  checks owner **and** recoveryKey). Documentation-only under the constant
  `0b` policy; LIMITATIONS :59 records the underlying check correctly
  (cites `requireSameOwner`, range 174–183, names recovery-key preservation).
  Same treatment as pilot-r1 CU-017-karda O-1 — non-blocking.
- **O-2 — Comment enumeration nit (artifact :78–82).** The Finalize comment
  names the payout total (:158–160) but not the ≥1-owner-output leg (:157),
  which bites only at `amount = 0`; it sits inside LIMITATIONS :60's cited
  range 149–160, and the unit's pascard section (:81) names the corner
  explicitly. Documentation-only; non-blocking.
- **O-3 — Wording (artifact :45–46).** "it accepts nothing the source accepts
  and nothing it rejects" is true under the natural parallel-ellipsis reading
  ("accepts … nothing [that] it rejects"); read with "rejects" as the main
  verb it would be false. The governing clause "this artifact rejects every
  transaction" (:44–45) and the KRD-17 label "strictly stronger" pin the
  behavior unambiguously, and LIMITATIONS :55 states the relation without the
  ambiguity. No correction required.
- **O-4 (controller-side, wave-wide):** header `lane: w1-cc-0040-karda` vs
  `coverage.jsonl:104` `lane: w1-cu-040-karda` / KRD-19(2) unit-based
  convention — the systematic work-order-template conflict the CU-022 (O-1)
  and CU-001 (O1) reviews record, disclosed by the lane (LIMITATIONS :69(4)).
  Reconcile once, wave-wide; the one-token edit would be
  `w1-cc-0040-karda` → `w1-cu-040-karda`.
- **O-5 (observation):** header `date: 2026-09-22` (wave-pinned value,
  uniform across the W1 karda headers I saw) vs SOURCE.md "Translation date:
  2026-09-23" (controller assembly date) and coverage `date: 2026-09-23`
  (gate-run date) — different fields, all true; no action (CU-022 O-2
  pattern).
- **O-6 (record slip):** LIMITATIONS :63 cites "(16-17)" for the
  owner/recoveryKey `ByteString` declarations; they are at source :15–16.
  Substance true, citation off by one line; controller-side note only.
- **O-7 (controller-side capability record):** `VaultStateV1` module
  obligation — fields owner/recoveryKey (`PubKeyHash`, attested), waitTime/
  finalizationDeadline (`POSIXTime`, attested), `status` (two-constructor
  sum: no single-tag `constrType` spelling — recorded LIMITATIONS :64), and
  `amount` (arbitrary-precision lovelace integer: no attested primitive
  beyond POSIXTime-as-integer — recorded LIMITATIONS :65, confirmed here as
  an interface-level authoring obligation, §6 C-2). Record `VaultStateV1`
  with the other campaign datum-module obligations (`VestingDatumV1`,
  `EscrowDatumV1`, `HtlcConfigV1`).

## 9. Not checked / not run

- **No build** (`dune build`/`make` forbidden by the ask); none needed — the
  installed binary ran and is source-current for the pin (check 7). No
  missing/stale-executable finding arose.
- **No execution of corpus code** (law): the corpus was read, grepped, and
  hashed only.
- **No semantic/UPLC evaluation** of the artifact: no route exists at the
  baseline pin (the pre-lock route rejects the locked fixture itself) and the
  PlutusV3 adapter/`VaultStateV1` module are unauthored, so the checker's
  static Boolean-result verification could not be executed — sanction is by
  authority type contract (LD-K3), stated as such.
- **Scalus library internals** (`isEntirelyAfter`, `finiteOrFail`, enum
  derive encodings): not needed for this artifact — it renders no boundary
  helper in code, and the documented mappings it *describes* were verified
  against the source text and the authority's checked-view semantics; no
  library snapshot was read for this review (contrast CU-022, whose rendered
  `>=` guard required it).
- **"The lane ran no parser"** (LIMITATIONS :67): negative claim about another
  session; not independently provable — accepted only as consistent with
  VERIFICATION.md's controller attribution and plan L-4.
- **Upstream GitHub comparison** of `VaultValidator.scala`: not performed; the
  pinned corpus checkout is the source of record and its hash matches the
  campaign-expected value (check 2).
- **The other four language artifacts of CU-040** are out of scope (the
  pascard LIMITATIONS section was read only where karda's records
  cross-reference it — the amount=0 corner, O-2).
- **The W1 work-order bytes** are not persisted in the repo; that the ask
  pinned `lane: w1-cc-0040-karda` and `date: 2026-09-22` is inferred from the
  lane's note (LIMITATIONS :69(4)), the sibling headers' uniformity, and the
  CU-001/CU-022 review censuses — not from work-order bytes.
- **STYLE-GUIDE.md ↔ sections/karda.md full diff:** not run (the ask names
  `sections/karda.md` as the authority; v1.1 KRD-16/17/19 presence in
  STYLE-GUIDE.md confirmed by grep, check 19).
- **Ledgers:** read only, never written; `STATUS.md`, `campaign.lock.json`
  untouched.

## 10. Verdict

**ACCEPT** (controller recording: **accepted-pending-route**, since
`a6_confirmed: true` and the pre-lock route rejects with a reproduced, logged
diagnostic). Zero blocking findings in classes 1–6; observations O-1…O-7 are
non-blocking and require no revise round — O-4/O-5/O-7 are controller-side
wave-wide reconciliations/records. The artifact stands as-is at sha256
`99ad1126f11ea59be8701df92438127ea4ab0377e501bc5580a2b8a25f15383d`.
