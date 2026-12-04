# Senior re-review (W1 round 2, FINAL) — CU-021-cardano-foundation-template-htlc-aiken × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. The single round-1 blocking finding
(F-1, documentation-only) is applied **byte-identically** to the prescribed replacement
text, in the prescribed scope only; the artifact stands byte-frozen at its round-1 pin
sha256 `84da867c8cd6da690a5ba01043fa131d34268638223bbabf151f2b3fedf4642f` (verified by
shasum this session). All six rubric classes pass on independent re-score. Controller
disposition: **accepted-pending-route** (the route rejects at the pre-lock baseline —
reproduced here, exit 1 — and every locked-surface form the artifact uses is
authority/fixture-sanctioned; A6 (a) and (b) both hold, re-confirmed this session).

## Reviewer identity

- Model: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`), fresh
  context — interim reviewer per the user's 2026-09-23 directive while the qwen3.8-max
  quota is exhausted (resets 2026-10-04 16:00 UTC); same review laws (fresh context,
  reviewer ≠ author, evidence-backed verdicts).
- Date: 2026-09-22 (campaign directive date; review executed 2026-09-24 host date).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — re-verified this
  session: `git merge-base --is-ancestor 2c2700dcc… HEAD` → true (HEAD = `fccd5ef18`).
- Round: W1 RE-REVIEW round 2 (campaign plan T-21/L-5, FINAL revise round) after
  controller-applied revise-round-1 corrections (commit `fccd5ef18`, "W1 revise round 1
  (L-5) — 50 artifacts corrected per reviewer dossiers, gates re-run").
- Provenance note: this dossier directory contained a REVIEW.md/SHA256SUMS pair from the
  interrupted qwen3.8-max round-2 run (quota exhaustion 2026-09-23). Per the interim
  provider directive, both files are **replaced by this independent GLM-5.3-Flash
  re-review**; nothing from the prior draft was copied into this verdict — every check
  below was re-executed in this session.
- Reviewer ≠ author. Translator self-report not in the repo; not requested, not
  reconstructed (bias control). SOURCE.md / LIMITATIONS.md / VERIFICATION.md treated as
  controller-assembled claims under audit; none credited as proof.
- Writes this session: ONLY this REVIEW.md and SHA256SUMS in this dossier directory. No
  ledger, src/, test/, examples/, Makefile, or migration-dossier file written; no dune
  build / make; no corpus code executed. `git status --porcelain
  examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/`
  → 0 lines (unit tree unmodified by me).

## 1. Round-1 correction verification (the FINAL-round gate) — **APPLIED EXACTLY**

Round-1 dossier (`reviews/w1-r1/CU-021-cardano-foundation-template-htlc-aiken-karda/`,
REVIEW.md sha256 `028264494676680e52e03a58ee2eca0ebbb0d98ecfcb0a18209f96f17a23f358`,
read in full this session) issued **REVISE** with exactly one blocking finding:

- **F-1** (class 4, honesty; documentation-only): the karda net-acceptance-relation
  sentence and its companion lane-uncertainty item 2 were false at full validator
  granularity (counterexample: post-expiry owner-signed spend carrying a GUESS redeemer
  with an invalid preimage — source rejects via `htlc.ak:29`/`:33`, artifact accepts
  because no redeemer reaches the policy). Two exact replacement texts were prescribed
  (round-1 REVIEW.md:186 and :188); the artifact itself was ordered byte-frozen.

Verification, all run this session:

1. **Round-1 pin integrity**: `git show f7948f224:<unit>/…` piped to `shasum -a 256` for
   all four unit files → artifact `84da867c…f4642f`, LIMITATIONS `1a6372b4…823fbb11`,
   VERIFICATION `46e3da95…16ffe7f`, SOURCE `95a28a85…17b05c1` — **exactly the four
   hashes pinned in the round-1 dossier's SHA256SUMS**. The pre-revise committed state is
   the state round 1 reviewed.
2. **Artifact frozen**: current worktree artifact sha256 `84da867c…f4642f` (shasum,
   this session) = round-1 pin; `git diff f7948f224..fccd5ef18` over the unit dir lists
   only `.clog`, `LIMITATIONS.md`, `VERIFICATION.md` — the `.karda` artifact is **not in
   the diff**; worktree clean vs HEAD (empty porcelain). ✔
3. **Replacement text 1 byte-exact**: prescribed (round-1 REVIEW.md:186, blockquote
   stripped) vs applied (`LIMITATIONS.md:74`, `- ` bullet prefix stripped) → `diff`
   reports **IDENTICAL**. The new bullet is in the karda section only, third bullet,
   with its internal cross-reference "bullet 2 above" correctly pointing at the
   WITHDRAW-unconditional bullet now at `LIMITATIONS.md:73`. ✔
4. **Replacement text 2 byte-exact**: prescribed (round-1 REVIEW.md:188) vs applied
   (the `2)` item inside `LIMITATIONS.md:85`, karda lane-uncertainties line) → `diff`
   reports **IDENTICAL**. ✔
5. **Scope respected**: the `fccd5ef18` diff touches the karda section in exactly the two
   prescribed cells; the remaining LIMITATIONS/`.clog`/VERIFICATION changes are the
   **cardalog lane's own round-1 corrections** (same shared files, different reviewer's
   cell) plus the honest VERIFICATION regeneration note (`VERIFICATION.md:3` "regenerated
   after W1 revise round 1") and the cardalog diagnostic line-number update (73→78,
   `:28`). No unexplained karda-section drift. ✔
6. **Counterexample re-derived independently** from my own full read of the source:
   `htlc.ak:25-37` is an exhaustive two-arm `when` (`GUESS { answer } ->
   sha2_256(answer) == secret` at :29; `WITHDRAW -> and { valid_after, key_signed }` at
   :33-36; no fallback arm) — a GUESS redeemer with an invalid preimage therefore
   evaluates False in the source, while the locked combinator never hands a redeemer to
   the policy (authority :922 `result:userFunc[ctx`tx;typedDatum]`, extracted and read
   this session), so both artifact guards (:83 time, :85 signature) pass → accept. The
   corrected `:74` text states exactly this, both granularities, with the no-capability-
   gain qualifier. The corrected record is **true**. ✔

## 2. Class 1 — Fidelity: **PASS** (re-confirmed on the frozen artifact)

Source `htlc.ak` re-read IN FULL this session (43 lines; sha256
`5068f8f728037e0958c3b1fdf20f51e3a55a771f33e8a42ab46acce4ab2f74ca` — recomputed, matches
the ask, SOURCE.md:9, and artifact header :6). Full trace stands as round 1 recorded it;
my independent spot-verification of every policy-bearing element:

| source | element | artifact / record | my check |
|---|---|---|---|
| :1-4 | imports incl. `valid_before` imported-unused | header :66-68 "library plumbing"; LIMITATIONS :83 | confirmed: `valid_before` occurs only at :4 in the source; never in either arm |
| :6-10 | hash = validator parameter; per-instance script hash; secret never on-chain pre-reveal | header :24-26; LIMITATIONS :75 (property "does not survive" relocation) | confirmed against :8-10 |
| :12-15 | `Htlc { GUESS{answer} WITHDRAW }` | LIMITATIONS :79 (wire ABI unstated; no redeemer reaches policy) | confirmed by authority :916-923 |
| :17 | params `(secret, expiration, owner)` | header :48-56; LIMITATIONS :75-76 (relocation KRD-19(3); secret unrepresented — only `PubKeyHash`/`POSIXTime` attested constrType field types per authority :947-959, extracted this session) | confirmed |
| :19, :21 | `_datum: Option<Data>` ignored; `_utxo` unused | header :56-60, :66-67; LIMITATIONS :77 (required-Just forced) | confirmed: authority wrapper `typedDatum:unwrapJust[spending`maybeDatum;datumType]` |
| :25-29 | GUESS arm | dropped fail-closed; LIMITATIONS :72 (KRD-15(4)/(5) grounds) | confirmed: authority :922 (no redeemer to policy); `sha256'` pre-lock only (style guide KRD-15(5)); header :31 comment names the gap and never uses it as code |
| :30-36 | WITHDRAW arm `and{valid_after, key_signed}` | artifact :83 strict `>` time guard + :85 owner-membership guard, conjunct order mirrored | confirmed: KRD-16 pins vodka **0.1.23** STRICT (aiken.lock :11/:22 `version = "0.1.23"` verified); source's own comment :30-32 states "strictly after"; equivalence closed `b>t` ⇔ `F=b`, open `b>=t` ⇔ `F=b+1`, `F>t` per the view contract (authority :977-981, extracted); CU-041 karda :44 precedent re-read byte-for-byte this session |
| :40-42 | `else(_) { fail }` | purpose pinning at the combinator boundary; header :23-24, :88-91; LIMITATIONS :80 | confirmed: authority `require["Not a spending script";1=constrTag scriptInfo]` |

Purpose never swapped: source is spend-only; artifact is `spendingValidator` +
`purpose: spending` (:8). KRD-17 rung (a) (expressible-subset faithful) remains the
correct highest rung since the WITHDRAW leg is fully expressible. The round-1 F-1 defect
was a record-precision defect, now cured; no policy-bearing literal, branch, operator, or
state transition is missing without a record. **PASS.**

## 3. Class 2 — Surface legality: **PASS** (A3 by sanction; A7 clean; A6 (a) holds)

Form-by-form against the locked fixture (`test/family/locked_fc01/
family_vesting_claim.karda`, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`
recomputed this session; read in full) and the Phase 8 authority (sha256
`454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` recomputed; lines
905-990 extracted and read this session):

| artifact | form | sanction (re-verified) |
|---|---|---|
| :1-73 | slash comments, one `/` per line | KRD-02; authority :983-985 "A slash starts a comment at the beginning of a line or after whitespace" |
| :75 | ``imports:`PlutusV3`HtlcDatumV1;`` | byte-shape of fixture:2; KRD-03(1)/KRD-14 (datum type must come from an imported module — inline declaration forbidden, so "named but not written" is the only legal spelling; LIMITATIONS :81 records it; module resolution accepted-pending-route, same status as the fixture's own `VestingDatumV1`) |
| :81-87 | ``htlcLogic:{[tx;datum] … 1b };`` | KRD-03(2)/KRD-04 (policy purity: only `require`, lookups, `>`, `in`; no `cast`/`constrTag`/`unwrapJust` in artifact code); fixture:3-7 shape |
| :83 | ``require["too early";tx[`validity;`from]>datum`expiration];`` | KRD-06 index-at-depth (fixture:5); KRD-09/KRD-16 strict `>` for the pinned vodka helper (CU-041:44 re-read); PosixTime↔PosixTime, no cross-unit comparison |
| :85 | ``require["unauthorized";(datum`owner) in tx`signatories];`` | fixture:4 verbatim modulo field name; KRD-10 membership over the complete decoded list (authority :969-971 extracted) |
| :86 | `1b` | fixture:6; authority :936-941 "0b rejects and 1b becomes the required V3 Unit success"; KRD-07 distinct guard messages |
| :92-95 | ``compiledValidator:PlutusV3.spendingValidator[HtlcDatumV1.HtlcDatum; htlcLogic ];`` | fixture:10-13 shape incl. qualified datum reference (KRD-14); purpose stated at the call site (authority :918-920) |
| :98 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | byte-identical to fixture:16; KRD-05 |

Marker greps re-run this session on the artifact: `%` count **0**; no `on Tag:`/`other:`
dispatch (the single regex hit is English prose "(Cardano" at :14); `sha256'` appears
only inside the :31 comment naming the KRD-15(5) gap; dossier algebra (`select`/`join`/
`align`/`covers`/`0v`/`lookup[`) — only English-prose hits ("selection" :97, "selection"
:54), no syntax; `plutus: v3`/`ScriptContext`/`$ ctx` count 0; dot-path access
(`datum.`/`tx.`) count 0; `require_always_accept` count 0; non-ASCII scan (perl) clean.
**No unsanctioned construct. PASS.**

## 4. Class 3 — Idiomaticity: **PASS** (zero new findings; carried advisories only)

Reads as the fixture/CU-041 house shape: provenance slash block with per-claim source
cites, "Mapping:" and "Parameter relocation (KRD-19(3))" header paragraphs,
fixture-verbatim `require` messages ("too early"/"unauthorized"), fixture-verbatim
cominator/export comments, lowerCamelCase `htlcLogic` (KRD-11), two distinct guards
ending `1b` (KRD-07). Carried non-blocking advisories from round 1, re-adjudicated:
A-1 (header :32-33 "every GUESS claim rejects under this artifact" is leg-acceptance
wording; the audited companion now carries the two-granularity relation at
`LIMITATIONS.md:74`, so the nuance is on record — artifact stays frozen, no byte
change demanded); A-4 (bare `/` empty comment line :69 — legal under KRD-02, cosmetic).
**PASS.**

## 5. Class 4 — Honesty: **PASS** (F-1 cured; every audited claim now true)

- The two previously false cells are replaced byte-exactly (§1) and the replacements are
  **true**: re-derived the counterexample myself from the source (:25-37) and the
  authority (:922); both granularities are stated; the no-capability-gain qualifier and
  the `htlc.ak:29`/`:33` cites are accurate.
- Rest of the karda section re-audited against my own reads: :72 (GUESS fail-closed,
  KRD-15(4)/(5) grounds) ✓; :73 (unconditional WITHDRAW) ✓; :75-77 (relocation, secret
  gap, required-Just datum) ✓ — only `PubKeyHash`/`POSIXTime` appear as attested
  constrType field types in the authority text I extracted; :78 (strict `>`, KRD-16,
  deliberate divergence from the fixture's `>=` — the fixture's own source policy was
  inclusive, vodka's pin is strict) ✓; :79-83 ✓; lane-uncertainty items 1, 3, 4, 5
  unchanged and consistent with what I verified (item 5's "htlc.ak has no test blocks"
  confirmed by my full read).
- VERIFICATION.md karda block (:30-35): command, exit 1, state
  `parse-rejected-route-prelock`, diagnostic — **reproduced field-for-field** by my own
  run (§6). The post-revise regeneration note (`:3`) is honest. Not fake data.
- Header factual claims spot-verified against the full source read: :17-26 (arms, strict
  comment :30-32, else :40-42, hash-param :8-10) all accurate.
- SOURCE.md: unit-level facts (row CC-0021, repo, pin, path, sha, MIT, base commit) all
  independently verified this session; karda Purpose statement accurate. "Provenance
  verified by lane: yes" is self-report-derived and not credited — the underlying facts
  verify. **PASS.**

## 6. Class 5 — License/provenance: **PASS** (carried systemic observations, no cell defect)

Header block :1-12 complete (KRD-02/A1) and every value re-verified: unit-id ✓; corpus
row CC-0021 ✓; repo/commit/path ✓ (match the pinned snapshot on disk);
source-sha256 ✓ (recomputed); **license MIT ✓ — `LICENSE` in the pinned repo snapshot:
"MIT License / Copyright (c) 2025 Cardano Foundation"** (read directly this session);
purpose spending ✓; base-commit ✓ (ancestor of HEAD, re-verified); date 2026-09-22
(work-order pin; SOURCE.md says translation date 2026-09-23 — carried advisory A-3,
controller-side, no cell action); lane `w1-cc-0021-karda` vs coverage
`w1-cu-021-karda` (coverage row read-only-inspected this session) — carried systemic
advisory A-2 (pilot-t17 S-9 wave-wide pattern; controller integration-gate
reconciliation; the artifact is byte-frozen so it cannot be fixed in a revise lane).

**Reviewer-field adjudication for round 2:** the header reads `queued (a senior review is
pending; you never self-accept)` (:12). The ask's general rule would put
queued-plus-reviewer-id on an artifact already through a round; but round 1's correction
scope **explicitly froze artifact bytes** so the coverage `artifact_sha256` stays valid,
and KRD-19(1) reserves the reviewer-field fill to the **controller, after ACCEPT**
(A11/A12). This round's first gate — diff against the round-1 pinned bytes — is only
passable with the bytes frozen. `queued` is therefore the **correct** state of the frozen
bytes; the reviewer fill lands at the controller's post-ACCEPT annotation re-sha. No
defect.

A8 hygiene: MIT source; the corpus collection root `LICENSE` (Apache-2.0) governs the
corpus redistribution, not this row's license claim, which the repo's own LICENSE
grounds. No GPL/AGPL involvement. **PASS.**

## 7. Class 6 — Parse evidence: **PASS** (reproduced this session; A6 (b) holds)

Exact command the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

- First diagnostic line matches the ask's expected line and `VERIFICATION.md:30-35`
  (karda block: exit 1, state `parse-rejected-route-prelock`, same diagnostic)
  field-for-field; also matches the coverage.jsonl row (read-only inspection:
  `parse_exit: 1`, same diagnostic, `parse_state: parse-rejected-route-prelock`).
- **Baseline re-confirmed:** `_build/install/default/bin/karda check
  test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic —
  the rejection is the pre-lock route's whole-surface behavior, not an artifact defect.
- **Executable freshness:** `git diff --stat 2c2700dcc…..HEAD -- src/karda` → empty;
  last commit touching `src/karda` is `2a52e488c` (2026-09-13);
  `_build/default/src/karda/karda_main.exe` mtime Sep 14 08:45 (built after it); base
  commit (2026-09-18) is an ancestor of HEAD. No stale/missing-binary condition under
  the ask's clause. **PASS.**

## 8. A6 determination

- **(a) sanction:** every locked-surface form the artifact uses is sanctioned by the
  locked fixture, the Phase 8 authority, or the style guide (class-2 table; authority
  regions extracted and read this session). No unsanctioned construct; the route
  rejection stems from the pre-lock route, which rejects the locked fixture itself at
  line 1 column 1.
- **(b) reproduction:** the parse failure is reproduced by my own command above and
  logged in VERIFICATION.md and coverage.jsonl with identical fields.

**a6_confirmed: true** → controller records **accepted-pending-route**.

## 9. Checks run this session (evidence index)

1. `shasum -a 256` on the artifact → `84da867c…f4642f` (ask pin, round-1 pin, coverage row — all match).
2. `shasum -a 256` on corpus source `htlc.ak` → `5068f8f7…ab2f74ca`; read IN FULL (43 lines).
3. `shasum -a 256` on locked fixture → `ad279f33…b6153`; read in full (16 lines).
4. `shasum -a 256` on Phase 8 authority → `454ed2ab…f9bf4`; lines 905-990 extracted (tags stripped) and read: policy ABI (`result:userFunc[ctx`tx;typedDatum]`, purpose pin, required-Just unwrap, `cast[SpendingScript;…]` arity-2 + ignored output reference, require/0b/1b), constrType form + attested field types, frozen extension list, membership semantics, `tx[`validity;`from]` view contract, slash-comment rules.
5. Round-1 pin integrity: `git show f7948f224:<file> | shasum -a 256` for all four unit files → exactly the round-1 SHA256SUMS values.
6. `git diff f7948f224..fccd5ef18` over the unit dir → only the prescribed karda cells + cardalog-lane cells + VERIFICATION regeneration; artifact absent from the diff; `git status --porcelain <unit dir>` → empty.
7. Byte-exact prescribed-vs-applied diffs (mechanical, §1 items 3-4) → IDENTICAL, IDENTICAL.
8. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
9. Same command on the locked fixture → exit 1, identical diagnostic (baseline).
10. Freshness: `git diff --stat 2c2700dcc..HEAD -- src/karda` (empty); `git merge-base --is-ancestor` → true; binary mtime vs last src/karda commit.
11. Marker greps + perl non-ASCII scan on the artifact (§3) — all clean; every regex hit individually inspected and identified as prose.
12. `LICENSE` in the pinned cardano-templates snapshot → MIT, Cardano Foundation 2025 (class 5/A8); corpus-root LICENSE (Apache-2.0) noted as the collection's own license.
13. Read-only coverage.jsonl inspection: CU-021 karda row — sha/diagnostic/exit/state match my reproduction; `lane: w1-cu-021-karda`; `review: "REVISE (W1 round 1) — corrections applied; round-2 re-review queued"`. No ledger written.
14. `aiken.lock` :11/:22 → `sidan-lab/vodka` `version = "0.1.23"` (KRD-16 pin ground).
15. CU-041 karda :44 read directly → `require["too early";tx[`validity;`from]>datum`lock_until];` (strict-`>` precedent verified).
16. Read REVIEW-RUBRIC.md, sections/karda.md (KRD-01..KRD-19) in full; round-1 REVIEW.md + SHA256SUMS in full.

## 10. What I did NOT check

- **No builds, no dune, no make** (ask prohibition); the prebuilt install tree was used and freshness-verified against the base pin instead. No corpus code executed; no writes outside this dossier.
- **No semantic execution** of the artifact: no locked karda route exists at base; accept/reject semantics derive from the authority's combinator contract and the fixture, not from a run.
- **vodka 0.1.23 upstream source not re-fetched**: KRD-16 pins the mapping per helper; corroborated here by the aiken.lock pin and the source's own comment (:30-32). The pilot-t17 §4a verification stands as the campaign record.
- **Sibling language artifacts (.abas/.cabol/.clog/.pascard) and their round-1 dossiers not reviewed** — other reviewers own them; I read the cardalog section of the shared LIMITATIONS.md only where it borders the karda record (see O-1). Verdict independence preserved; I did not read any sibling w1-r2 dossier.
- **meshjs `htlc.ts:222`** (cardalog section's citation): not line-verified; the grounds I verified directly (aiken.lock pin, source comment :30-32, CU-041 precedent) are sufficient for the strict-fence claim.
- **Translator self-report**: not in the repo; not requested or reconstructed (bias control).
- **W1 work-order file**: not located; the lane-id observation rests on the coverage row and the wave-wide pattern (A-2), both inspected directly.

## 11. Findings summary

| id | class | grade | scope | disposition |
|---|---|---|---|---|
| R2-✓ | — | — | round-1 F-1 (LIMITATIONS karda :74 + :85 item 2) | **applied byte-exactly (mechanical diff); scope respected; artifact frozen at round-1 pin `84da867c…f4642f`** |
| A-1 (carried) | 3/4 (advisory) | non-blocking | artifact header :32-33 leg-acceptance wording | frozen bytes; the corrected LIMITATIONS :74 now carries the two-granularity relation; optional clarification at any controller post-ACCEPT re-sha |
| A-2 (carried) | 5 (advisory, systemic S-9) | non-blocking | header lane `w1-cc-0021-karda` vs coverage `w1-cu-021-karda` | controller integration-gate reconciliation; unfixable in a revise lane while bytes are frozen |
| A-3 (carried) | 5 (advisory) | non-blocking | header date 2026-09-22 vs SOURCE.md/coverage 2026-09-23 | controller-side; no cell action |
| A-4 (carried) | 3 (advisory) | non-blocking | bare `/` empty comment line :69 | cosmetic; legal under KRD-02 |
| O-1 (new, out of karda scope) | observation | non-blocking | `LIMITATIONS.md:41` (cardalog section, written by the cardalog revise lane) cites "**karda :53** 'strictly stronger'" — stale after the karda section renumbered; the net-relation bullet is now **:74** (the quoted phrase still exists there, so the citation resolves by content) | flagged to the controller / CU-021 × cardalog reviewer; no karda action, no byte change |

**VERDICT: ACCEPT** (FINAL round; the round-1 correction is applied exactly, the six
classes pass on independent re-score; artifact sha256
`84da867c8cd6da690a5ba01043fa131d34268638223bbabf151f2b3fedf4642f`;
**a6_confirmed: true** → controller records **accepted-pending-route**: route rejects at
the pre-lock baseline, rejection reproduced and logged, every locked-surface form
sanctioned).
