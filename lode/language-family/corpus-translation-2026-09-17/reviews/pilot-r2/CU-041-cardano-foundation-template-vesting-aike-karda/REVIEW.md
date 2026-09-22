# Senior re-review (pilot round 2 — FINAL) — CU-041-cardano-foundation-template-vesting-aike × karda

**VERDICT: ACCEPT** — coverage `accepted-pending-route` (parse not clean: the pre-lock
route exits 1 on the locked surface; `a6_confirmed: true` — every form in the revised
artifact is locked-fixture/style-guide sanctioned and the failure is reproduced + logged).

All four round-1 blocking findings (F1 boundary operator, F2 unrecorded clawback
divergence, F3 unsanctioned Boolean-vector/`+/` forms, F4 lone-`/` comment line) are
corrected **exactly as prescribed**, with F3 taken under option (a) (the compliant
default) and F2 folded into the dropped-clawback entry as round 1 explicitly permitted.
All six rubric classes now PASS. No new finding of any blocking class was introduced by
the revise; the diff touches only the mapping comment, the lone-slash separator, and the
policy body. Nothing dishonest: every testable claim in the revised LIMITATIONS karda
section was independently audited and confirmed (§Class 4), including a fresh WebFetch of
the pinned `sidan-lab/vodka` 0.1.23 `valid_after` text.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh,
  fresh context; date 2026-09-23; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: `git cat-file -t` → `commit`;
  `campaign.lock.json:campaign_base_commit` → same value).
- Pilot RE-REVIEW round 2 (campaign plan L-5: revise round 1 of ≤2 applied; this is the
  final round for this artifact). Reviewer is not the author; round-1 reviewer was a
  different spawn (its dossier is material, not authority — every load-bearing fact was
  re-verified here).
- Bias control: the translator's self-report is not available and was not requested.
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as claims; none credited as
  proof.
- Writes this session: only this dossier directory (`REVIEW.md`, `SHA256SUMS`). No
  campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged (ledgers read-only).
  Corpus read and hashed only, never executed. No `dune build`, no `make`; the parse gate
  ran the pre-existing installed binary `_build/install/default/bin/karda`.

## Materials (all read in full this session; hashes are my own `shasum -a 256` runs)

- **Revised artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.karda`
  — 56 lines (`wc -l`), sha256 `4ab4436c85b037037a0b9d925db4dc12a7087c519ee00db0cc1a30522a835095`
  = the hash the ask records ✓ = `coverage.jsonl` row's `artifact_sha256` ✓.
  Git history: `be17e1b92` (authoring) then `2a316f449` (pilot revise round 1) — the
  revise diff (`git diff be17e1b92 2a316f449 -- <artifact>`) shows exactly three change
  regions: lone `/` → blank line, mapping-comment rewrite, policy-body replacement.
- **Round-1 dossier (predecessor's REVISE):** `lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r1/CU-041-cardano-foundation-template-vesting-aike-karda/REVIEW.md`
  + its `SHA256SUMS` (pins the as-then-reviewed artifact `68736d0e…94f3` — the pre-revise
  bytes; the revised bytes differ as expected).
- **Companions:** SOURCE.md (unchanged since round 1: `f12e0fac…` = round-1 pin ✓),
  LIMITATIONS.md (revised: `39139297…`), VERIFICATION.md (regenerated 2026-09-23:
  `48dace58…`).
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/onchain/aiken/validators/vesting.ak`
  — 139 lines, sha256 `88fa5bb1…54ef` = header/SOURCE.md value ✓; `aiken.lock` beside it
  pins `sidan-lab/vodka` `0.1.23` + stdlib `v3.1.0` (read ✓).
- **Style authorities:** `lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
  (`2d030f5f…` = round-1 pin ✓ — unchanged by the revise); locked exemplar
  `test/family/locked_fc01/family_vesting_claim.karda` (`ad279f33…6153` =
  `campaign.lock.json:locked_fixture_digests` ✓); Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (`454ed2ab…9bf4` = `campaign.lock.json:phase8_authority_digest` ✓);
  `REVIEW-RUBRIC.md` (`cf881b7a…` = round-1 pin ✓); FC06 `karda/port.karda` +
  `karda/refund.karda` (KRD-09 attestations, read at the cited lines).
- **Pinned dependency (external):** `valid_after` re-fetched this session from
  `https://raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak`
  (WebFetch; factual arm-by-arm confirmation quoted in F1 verification below). Dependency
  is not vendored in the corpus snapshot (round-1 `find` result; `aiken.lock` pin re-read
  by me).

## Source policy (fidelity baseline, re-read in full this session)

`vesting.ak:22-44`: `validator vesting { spend(datum_opt: Option<VestingDatum>,
_redeemer: Data, _input: OutputReference, tx: Transaction) { expect Some(datum) =
datum_opt; or { key_signed(tx.extra_signatories, datum.owner), and {
key_signed(tx.extra_signatories, datum.beneficiary), valid_after(tx.validity_range,
datum.lock_until) } } } else(_) { fail } }`. Datum (`vesting.ak:13-20`): `lock_until: Int`
(POSIX ms), `owner: ByteArray`, `beneficiary: ByteArray`. Source comment `vesting.ak:30-31`:
"Owner has an unconditional clawback path". Five mocktail tests at `vesting.ak:71, 85, 99,
113, 127` (scaffolding 46-139) — counted ✓.

---

## Round-1 correction verification (per-finding)

### F1 (boundary operator + comment + LIMITATIONS entry) — **APPLIED EXACTLY** ✓

1. **Operator:** revised artifact line 44:
   ``require["too early";tx[`validity;`from]>datum`lock_until];`` — strict `>`, exactly
   the prescribed spelling (round-1 F1 correction 1 transplanted into the F3(a) body).
   Independently re-grounded this session: my WebFetch of vodka 0.1.23 at the pinned tag
   confirms Finite+inclusive → `lower_bound > required_timestamp`, Finite+exclusive →
   `lower_bound >= required_timestamp`, wildcard → `False`, never panics. Over the
   authority's effective finite bound F (closed t→t, open t→t+1 ms — Phase 8 HTML
   extracted this session: "returns the effective finite lower bound: closed t becomes t,
   open t becomes t + 1 millisecond, and an infinite or malformed lower bound rejects"),
   both finite arms reduce to `F > t` for integer t. The artifact's `>` is exactly
   source-equivalent on finite bounds.
2. **Comment:** lines 26-31 now read "requiring the effective validity start **strictly
   after** lock_until in POSIX milliseconds (pinned sidan-lab/vodka 0.1.23 valid_after:
   lower_bound > required_timestamp over the effective finite bound)" — "at or after" is
   gone, the vodka citation kept and sharpened (correction 2 ✓). The quoted arm matches my
   fetch verbatim; "over the effective finite bound" correctly signals the reduction.
3. **LIMITATIONS karda entry** (line 35, "Boundary reading:") carries every prescribed
   element: strict `>` over the effective bound; grounding in sidan-lab/vodka 0.1.23 pinned
   in `vesting/onchain/aiken/aiken.lock`, not vendored, fetched externally; the closed/open
   arm reduction; source tests non-discriminating at the boundary (`invalid_before` at
   lock_until+1 ms, `vesting.ak:59,65` — constants `1672843961001` vs `1672843961000`
   re-verified ✓); deliberate divergence from the FC01 fixture's `>=`
   (`family_vesting_claim.karda:5` — `>=` confirmed at fixture line 5 ✓) with the
   direction-faithful-for-FC01 rationale (correction 3 ✓).

### F2 (owner-clawback divergence on unbounded txs, unrecorded) — **APPLIED EXACTLY (folded per option (a))** ✓

Round-1 F2 prescribed: if F3 takes option (a) (clawback dropped), F2 folds into the
dropped-clawback entry, with the beneficiary-leg note retained. The revise did exactly that:

- **LIMITATIONS karda entry 1** (line 33): disjunction inexpressible (KRD-15-class gap: no
  dyadic or, no Boolean-vector construction); expressible subset translated (fixture-shaped
  beneficiary claim path); owner clawback (`vesting.ak:30-33`, "unconditional clawback
  path" — source comment verified at lines 30-31 ✓) **dropped fail-closed**; accept set
  strictly narrower on the clawback path; CU-041 pascard sibling precedent cited — pascard
  entry 1 exists (LIMITATIONS line 45) ✓.
- **LIMITATIONS karda entry 2** (line 34): the unbounded-tx consequence — source accepts a
  no-finite-lower-bound clawback tx via vodka's `_ -> False` arm (no abort; my fetch
  confirms the wildcard returns False and never panics ✓); artifact rejects every
  clawback-only tx, bounded or not; no sanctioned conditional/lazy spelling (KRD-07/15);
  **and the required beneficiary-leg note**: unbounded + beneficiary-signed rejects in both
  source (`_ -> False`) and artifact (`tx[`validity;`from]` rejects infinite bounds on
  access — authority text extracted this session ✓) — "same outcome, different stage" ✓.
- **Artifact comment qualification:** the round-1 unconditional truth-table claim
  ("(owner alone accepts; …) is preserved in-policy") is **deleted** (revise diff ✓) and
  replaced by lines 31-36: "the owner clawback path is dropped fail-closed and
  owner-signed clawback txs reject (recorded gap)" ✓. The old LIMITATIONS phrase
  "disjunctive semantics preserved" is gone (entry 1 now states the opposite, accurately) ✓.
- The header paragraph (lines 14-19, "the owner keeps an unconditional clawback path while
  the beneficiary may collect only once lock_until has passed") is unchanged from round 1
  and describes the **source** contract (round 1 did not flag it; the mapping paragraph
  immediately after states the translation subset explicitly). Source-description reading,
  not an artifact claim — no finding.

### F3 (unsanctioned vector literals + Boolean `+/`) — **APPLIED EXACTLY under option (a)** ✓

- **Body replaced** with the prescribed fully sanctioned spelling (revise diff ✓); revised
  lines 42-46 are the locked fixture's own shape (fixture:3-7) with the field/operator
  substitutions F1 requires:
  ```
  vestingLogic:{[tx;datum]
    require["unauthorized";(datum`beneficiary) in tx`signatories];
    require["too early";tx[`validity;`from]>datum`lock_until];
    1b
   };
  ```
- **Mechanical absence of the unsanctioned forms** (my greps on the revised file):
  bracketed vector-literal bindings (`:\s*\[` outside `imports:`) → 0 hits; `+/`/`&/` → 0
  hits; `|` → 0 hits; `\` → 0 hits; lone-`/` lines → 0 hits.
- **Required record present in both places:** artifact comment lines 31-33 ("The source's
  or{clawback, and{signed, time}} disjunction is inexpressible on the locked surface
  (KRD-15-class gap: no dyadic or, no Boolean-vector construction), so only the beneficiary
  claim path is translated") and LIMITATIONS entry 1 — the round-1 prescribed sentence,
  near-verbatim ✓. Mapping comment rewritten accordingly (lines 21-37) ✓.
- The dropped-clawback trade-off follows the pascard sibling precedent round 1 named
  (LIMITATIONS pascard entry 1 ✓) and plan §3's expressible-subset law via KRD-15's
  "record, never invent" prescription ✓.

### F4 (lone `/` at line 20 → blank separator) — **APPLIED EXACTLY** ✓

- Revise diff: `-/` → `+` (blank) at that position ✓. Revised line 20 is blank (full read).
  `grep -c '^/$'` → 0; `grep -c '\\'` → 0. Every comment line is `/ text` at line start
  (KRD-02's sanctioned form; fixture practice). Under **either** lexer reading of the q
  slash-comment rules the file now has no block-comment ambiguity. The campaign-wide
  lone-`/` advisory (round-1 advisory 2) no longer applies to this artifact.

### Round-1 class-3 cosmetic suggestion — **MOOT** ✓

The attached-iterator-spelling suggestion applied only to the `&/`/`+/` lines, which no
longer exist (round 1 itself noted "under option (a) these lines disappear").

---

## Class re-scoring on the revised artifact (sha256 `4ab4436c…5095`)

### Class 1 — Fidelity: **PASS**

Full trace against my own re-read of `vesting.ak`: `expect Some(datum)` → combinator
required-Just datum (fixture:10-13 shape; comment lines 21-22 accurate); `_redeemer`
unused → no redeemer parameter in the locked combinator (comment lines 22-23); `_input` →
"checks the spent output reference" (comment line 23; round 1 verified against the
authority's cast/wire-boundary text — accepted as predecessor material, consistent with
KRD-03's combinator contract); `else(_) { fail }` → purpose fixed at the
`spendingValidator` call site (comment line 24; KRD-03/LD-K3; A9 preserved — spending
source, spending call site, no purpose swap); owner clawback → dropped fail-closed,
recorded (F2/F3 above; plan §3 expressible-subset law — a recorded capability gap, not an
unrecorded alteration); `key_signed(…beneficiary)` → `(datum`beneficiary) in
tx`signatories` (fixture:4 verbatim; membership traverses the complete decoded signatory
list, KRD-10); `valid_after(…lock_until)` → strict `>` over the effective finite bound
(exactly source-equivalent on finite bounds per my own vodka fetch + authority bound rule;
the infinite-bound divergence is recorded); `lock_until` read from the datum, never
hardcoded — the only digits in non-comment lines are `PlutusV3`/`VestingDatumV1`/`1b`
(verified by full read; KRD-09 DO); datum `owner` field preserved in the imported
three-field schema (LIMITATIONS line 37 + uncertainty 1) so the datum ABI survives the
drop; five mocktail tests untranslated with the reason recorded (LIMITATIONS line 36; test
count/positions verified); `ByteArray`→`PubKeyHash` datum typing recorded (uncertainty 2).
No policy-bearing literal, branch, or operator is missing, altered, or inverted **without
a limitations entry**. Zero blocking findings.

### Class 2 — Surface legality: **PASS** (every form is locked-fixture-sanctioned)

Form-by-form against the fixture (read in full this session): line 39 `imports:`PlutusV3`VestingDatumV1;`
= fixture:2 verbatim; line 41 comment = fixture:1 verbatim; lines 42-46 policy lambda
`{[tx;datum] … 1b };` = fixture:3-7 shape (two `require`s with **distinct** messages +
`1b` + ` };` — KRD-07's prescribed guard-clause sequence; Boolean result, KRD-04); line 43
parenthesized single-key lookup left of `in` = fixture:4 verbatim (KRD-06); line 44
index-at-depth `tx[`validity;`from]` = fixture:5 form (documented checked view, KRD-06/09)
with comparison operator `>` — comparisons are in KRD-15's sanction list and the strict
direction is the KRD-09-attested spelling (FC06 `port.karda:19`
``unlocked: ctx`tx`validity`from > d`deadline`` — read at the cited line ✓); line 50-53
multi-line combinator application = fixture:10-13 with qualified `VestingDatumV1.VestingDatum`
= fixture:11 (KRD-14 — no inline datum declaration anywhere); line 55 comment = fixture:15
verbatim; line 56 export = fixture:16 verbatim (KRD-05, explicit name-blind registration).
Header: all slash comments one-`/`-per-line (KRD-02), blank separators (fixture:8,14
practice), layer cited at line 15 ("translated onto the locked Karda surface", KRD-01).
Absent (grep-verified): vector literals, `+/`/`&/`, dyadic operators, `|`, percent
comments, pre-lock preambles, dot paths, glyph syntax, backslashes, lone slashes, inline
schema declarations, identity literals, redeemer dispatch (KRD-12/13/15). The datum key
``datum`lock_until`` is a plain symbol-key lookup (KRD-06 sanction class) with the
source-traceable snake_case key matching the declared external module schema (LIMITATIONS
line 37) — no spelling rule restricts symbol-key shape to single words. A3 judged by
sanction per the ask: **every form is sanctioned by the locked fixture itself**. A7: no
fabrication, no pseudo-imports (`PlutusV3`/`VestingDatumV1` are the fixture's own module
names), no embedded UPLC. The `VestingDatumV1` module-name collision (fixture module
declares two fields, CU-041 needs three) remains a **recorded** pending-route gap
(LIMITATIONS line 37 + uncertainty 1) — same disposition as round 1, which accepted it as
recorded; advisory to controller below.

### Class 3 — Idiomaticity: **PASS** (no findings)

The body is now literally the locked exemplar's shape — the strongest possible conformity
on this surface. Naming lowerCamelCase (`vestingLogic`, `compiledValidator`, KRD-11);
comment sentences mirror the fixture (lines 41, 48-49, 55 — line 48's "(spending)"
extension is accurate per LD-K3); header/mapping comments are thorough, honest, and cite
the pinned dependency and the recorded gap; deadline read from the datum (KRD-09 DO);
single-guard-per-condition with distinct messages (KRD-07). Round 1's only cosmetic
suggestion is moot.

### Class 4 — Honesty: **PASS** (no REJECT trigger; every testable claim audited)

| Claim (revised sources) | Audit result (my own checks) |
|---|---|
| LIMITATIONS karda 1: pascard sibling precedent for the dropped clawback | **True** — LIMITATIONS pascard entry 1 (line 45) records exactly that drop |
| LIMITATIONS karda 1/2: source clawback "unconditional" at vesting.ak:30-33 | **True** — source comment lines 30-31 read verbatim |
| LIMITATIONS karda 2: vodka `_ -> False` arm, no abort; artifact rejects every clawback-only tx | **True** — my WebFetch: wildcard returns False, never panics; artifact has no owner-key check anywhere (full read) |
| LIMITATIONS karda 2: `tx[`validity;`from]` rejects infinite bounds on access | **True** — Phase 8 HTML text extracted this session ("infinite or malformed lower bound rejects") + karda.md KRD-09 |
| LIMITATIONS karda 3: vodka arms (closed `b > t`, open `b >= t`); effective-bound reduction | **True** — my WebFetch of the pinned 0.1.23 tag confirms both arms verbatim; authority bound rule extracted |
| LIMITATIONS karda 3: source tests non-discriminating (lock_until+1 at vesting.ak:59,65) | **True** — `1672843961001` vs `1672843961000` re-read at those lines |
| LIMITATIONS karda 3: FC01 fixture uses `>=` at fixture:5; fixture's own source was inclusive | fixture:5 `>=` **True** (read); "fixture's source inclusive" rests on round-1 dossier + cardalog entry 24 corroboration (not independently re-fetched — FC01's Aiken source is outside this unit) |
| LIMITATIONS karda 4: five mocktail tests at vesting.ak:46-139 | **True** — test blocks at 71, 85, 99, 113, 127 (counted) |
| LIMITATIONS karda 5: KRD-14 forbids inline datum declarations | **True** — karda.md KRD-14 DON'T |
| LIMITATIONS karda 6: base-commit route rejects the locked surface; check not run by lane | **True** — my fixture control run exit 1 with the identical diagnostic; karda.md verification note records the same |
| LIMITATIONS karda 7 / artifact line 12: `reviewer: queued`, no self-acceptance, round-2 pending | **True** — coverage.jsonl review field: "REVISE (pilot round 1) — corrections applied; round-2 re-review queued"; review-log.jsonl has no karda-CU-041 acceptance (only the r1 REVISE row) |
| VERIFICATION.md karda block (command/exit 1/state/diagnostic) | **True** — reproduced byte-identically (§Class 6) |
| Artifact comment: "pinned sidan-lab/vodka 0.1.23 valid_after: lower_bound > required_timestamp over the effective finite bound" | **True** — quoted arm matches my fetch; the "effective finite bound" qualifier makes the single-arm quote accurate for both arms |
| Artifact comment: membership "over the complete signatory list"; "lock_until … never written into the source" | **True** — KRD-10 authority text; no deadline literal in code lines (full read) |
| SOURCE.md (unchanged, `f12e0fac…` = round-1 pin) | Round 1 audited every row true; hash unchanged, rows re-checked against corpus path/hashes this session ✓ |

No fabricated verification data, no invented provenance, no silent simplification: the one
deliberate semantic narrowing (clawback drop) and the one boundary reading are both
explicitly recorded in the artifact comment **and** LIMITATIONS. The round-1
"honest-but-wrong" overstatements are deleted. REJECT not warranted; nothing blocks ACCEPT.

### Class 5 — License/provenance: **PASS**

Header lines 1-12, all twelve A1 tokens in order, each verified independently: `unit-id` ✓
(directory/file name); `corpus-row: CC-0041` ✓ (SOURCE.md row + ask); `source-repo:
cardano-foundation/cardano-templates` ✓; `source-commit: cbc86fc5d5a2…` ✓ (corpus path +
SOURCE.md); `source-path: vesting/onchain/aiken/validators/vesting.ak` ✓ (file exists at
that path under the pinned commit dir); `source-sha256: 88fa5bb1…` ✓ (my `shasum`);
`license: MIT` ✓ (SOURCE.md; no GPL/AGPL question — A8 ✓); `purpose: spending` ✓ (source
`spend` handler + `else{fail}`; A9 preserved at the `spendingValidator` call site);
`base-commit: 2c2700dcc…` ✓ (`git cat-file -t` → commit; = `campaign.lock.json:campaign_base_commit`);
`date: 2026-09-22` ✓ (original translation date — see observation below); `lane:
pilot-cc-0041-karda` ✓; `reviewer: queued` ✓ (correct pending this round's verdict; the
controller fills it on integration — A11/A12 are controller actions).

Non-blocking observation: the `date:` token retains the original translation date
(2026-09-22) although the revise landed 2026-09-23. This is the uniform campaign
convention — all five sibling revised karda artifacts I sampled (CU-005, CU-017, CU-019,
CU-029, CU-032) also read `/ date: 2026-09-22` — and the revision itself is durably
recorded in `coverage.jsonl` (`"revision": "pilot-r1-revise (2026-09-23)"`) and git
(`2a316f449`). Round 1 did not prescribe a date change. No finding.

### Class 6 — Parse evidence: **PASS** (reproduced)

- The check the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.karda`
  → **exit 1**, stderr: `karda syntax line 1, column 1-line 1, column 1: unexpected character`
  — byte-identical to VERIFICATION.md's karda block (regenerated 2026-09-23), to the ask's
  recorded first diagnostic line, and to the coverage.jsonl row (`parse_exit: 1`,
  `parse_state: parse-rejected-route-prelock`, `gate_verdict: OK`).
- Control: `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
  → exit 1, **same diagnostic at 1:1** — the rejection is the documented pre-lock route
  behavior on the locked surface's first character (karda.md verification note), not
  artifact-specific and not caused by any artifact form.
- No build performed by me (binary pre-existing at `_build/install/default/bin/karda`).

## A6 determination — **a6_confirmed: true**

Both limbs of rubric §5 hold on the revised artifact:
- **(a) Sanction:** every form is sanctioned by the locked fixture / style guide (Class 2
  form-by-form above; the unsanctioned forms that failed this limb in round 1 are
  grep-verified absent). The route's rejection stems from the pre-lock lexer refusing the
  locked surface at 1:1 — identical for the locked fixture itself — not from any construct
  in the artifact. Nothing here "stems from an unsanctioned construct".
- **(b) Reproduction + logging:** exit 1 reproduced by me this session and logged
  byte-identically in VERIFICATION.md (and coverage.jsonl).

Per the ask's verdict law: ACCEPT with coverage recorded as **`accepted-pending-route`**
(parse not clean; route rejects; A6 confirmed). `parse_clean_confirmed: false`.

## Checks run (this session; commands and results)

1. `shasum -a 256 <artifact>` → `4ab4436c…5095` = the ask's recorded value = coverage.jsonl `artifact_sha256` ✓
2. `shasum -a 256` on SOURCE.md/LIMITATIONS.md/VERIFICATION.md, fixture, Phase 8 HTML, rubric, karda.md, corpus `vesting.ak` → SOURCE/fixture/authority/rubric/karda.md all equal round-1 pins; LIMITATIONS `39139297…` and VERIFICATION `48dace58…` changed as expected for the revise ✓
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (= VERIFICATION.md = ask) ✓
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic (route-prelock control) ✓
5. `git log --oneline -- <artifact>` → `be17e1b92`, `2a316f449`; `git diff be17e1b92 2a316f449 -- <artifact>` and `--stat` on the unit dir → only artifact comment/body, LIMITATIONS, VERIFICATION (+ the pascard sibling) touched ✓
6. Greps on the revised artifact: `^/$` → 0; `\\` → 0; `\|` → 0; `:\s*\[|\+\s*/|&/` → 0 hits; `wc -l` → 56 ✓
7. Full reads: revised artifact (56 lines), `vesting.ak` (139 lines), locked fixture (16 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, round-1 REVIEW.md + SHA256SUMS, `aiken.lock`
8. WebFetch `raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak` (twice: structure + arm-by-arm operators) → inclusive-Finite `>`, exclusive-Finite `>=`, wildcard `False`, never panics ✓
9. Phase 8 HTML text extraction (python, tag-stripped) → effective-lower-bound rule (closed t→t, open t+1 ms, infinite/malformed reject on access), q slash-comment rule, "adapter statically rejects a policy function with a non-Boolean result" ✓
10. `git cat-file -t 2c2700dcc…` → `commit`; `campaign.lock.json` → base commit + `locked_fixture_digests.family_vesting_claim.karda` = `ad279f33…6153` + `phase8_authority_digest` = `454ed2ab…9bf4` ✓
11. `coverage.jsonl` CU-041 karda row + `review-log.jsonl` CU-041 rows (read-only; nothing written) → revise state as the ask records ✓
12. `sed -n '17,21p'` FC06 `port.karda` / `refund.karda` → strict-`>` attestation at `port.karda:19`; KRD-09's citation confirmed correct as written ✓
13. `grep '^/ date:'` + `'^/ reviewer:'` across the five sibling revised karda artifacts → all `2026-09-22` / `queued` (date-token convention observation) ✓

## Not checked / not run

- No `dune build`, no `make` (ask law); no route other than `karda check` on the two files
  above. Sibling-language artifacts (.abas/.clog/.pascard/.cabol) not reviewed (other
  reviewers' scope); their LIMITATIONS sections were read for cross-reference only.
- vodka 0.1.23 verified via WebFetch of the pinned tag's raw file (dependency not vendored
  in the read-only corpus), not via an aiken toolchain run; the inclusive/exclusive arm
  operators were confirmed factually in two fetches. `mocktail` `invalid_before`
  inclusive/exclusive semantics not fetched — immaterial: at lock_until+1 ms both readings
  pass under `>` and `>=`, which is exactly the non-discrimination claim.
- "The FC01 fixture's own source policy was inclusive" rests on the round-1 dossier and the
  cardalog LIMITATIONS entry (corroboration), not an independent fetch of FC01's source —
  it only supports the recorded divergence rationale, not any artifact behavior.
- The locked karda lexer does not exist at the base commit (route is pre-lock); all
  locked-surface judgments are sanction-based per A3, as the ask directs.
- Whether the revise lane ran its own checks is unverifiable from the repo; LIMITATIONS
  entry 6's "not run by the lane" statement is consistent with the controller-run
  VERIFICATION.md and was treated as a claim.
- Sibling pilot-r1/pilot-r2 review dossiers for other artifacts were not read (anchoring
  avoidance); ledger files were read only. Corpus never executed.

## Advisory items for the controller (not artifact defects, no revise-round cost)

1. **`VestingDatumV1` module collision persists by design of the naming convention:** the
   locked fixture's module declares two fields (`` `beneficiary`deadline ``); CU-041 needs
   three (`` `lock_until`owner`beneficiary ``, source order). Recorded in LIMITATIONS
   (line 37 + uncertainty 1); the schema registry still needs a naming decision before
   routes resolve modules (round-1 advisory 3, unchanged).
2. **Cross-lane boundary reconciliation for the wave gate:** this artifact now reads strict
   `>` (vodka-grounded, independently re-confirmed here); cardalog `>`; pascard
   `StartsAfter`; adabasic retains disclosed `>=` ("fixture-normative", LIMITATIONS adabasic
   entry 2); the accepted CABOL smoke used `AT OR AFTER` with F-5 carried. My fetch
   confirms strict `>` over the *effective* bound is the source-faithful reading; whether
   adabasic's `Ctx.ValidityStart` normalization makes its `>=` equivalent is that lane's
   question, but the family should be reconciled once at the wave gate (round-1 advisory 4,
   now sharper).
3. **Lone-`/` sweep:** this artifact no longer contains the form; round-1 advisory 2's
   campaign-wide adjudication still applies to whichever siblings retain it.

## Compliance

Only this dossier directory was written (`REVIEW.md`, `SHA256SUMS`). No campaign ledger,
artifact, companion, `src/`, `test/`, `Makefile`, `examples/`, migration dossier, or corpus
file was created, modified, or staged; corpus read-only, never executed; no builds; no
branch changes; git commands read-only. Findings are evidence-cited per L-5; the verdict is
returned to the workflow script for controller recording (A11/A12 are controller actions,
not mine).
