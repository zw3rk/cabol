# Senior review — CU-033-cardano-foundation-template-storage-aike × karda (W2 round 1)

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. The pre-lock route rejects the artifact at the campaign base
commit with the same diagnostic it gives the locked fixture itself (both
reproduced by this reviewer, §6), so the controller-side recording is
**accepted-pending-route** per rubric §5 and the ask's verdict law.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.karda`
- **Reviewer:** moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); W2 review round 1 (campaign plan T-21)
- **Review date:** 2026-09-26
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present: `git cat-file -t` → `commit`, `git log --oneline -1` → `2c2700dcc review(stage0): accept finite R4 exit correction`)
- **Corpus source of record:** `storage/onchain/aiken/validators/storage.ak` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, sha256 `b48a15ade7616ae25db08147c2a1c034854dd65fff4a15fc2638587ac501b4f3` — **re-verified by this reviewer** (`shasum -a 256` on the local pinned checkout matches the expected value exactly).
- **Artifact sha256:** `6cd1ba22c6c8a3529e22b3f69380e0a516449ac951c8320c5e3e5184aee628b5` — matches the ask's expected value (`shasum -a 256`, same command line).

The source was read in full (18 lines). It is a deliberately policy-free
validator: the `spend` handler ignores all four parameters
(`_datum: Option<RegistryDatum>`, `_redeemer/_output_ref/_tx: Data`,
`storage.ak:11`) and unconditionally `fail @"Storage UTxOs are immutable and
cannot be spent"` (`storage.ak:12`); the `else(_)` arm fails every non-spending
purpose with `fail @"Invalid purpose for storage validator"`
(`storage.ak:15-17`). The design comments (`storage.ak:1-4, 9-10`) state that
immutability is the entire design and that validity gates live in the paired
`mint.ak` (outside this unit's pinned path).

## 1. Fidelity (blocking) — PASS

Every policy-bearing element of the source is traceable in the artifact or
recorded in `LIMITATIONS.md`:

- **Spend arm's unconditional fail → constant `0b`.** Artifact
  `…karda:47-49` (`storageLogic:{[tx;datum] 0b };`). Under the locked adapter
  "`0b` rejects" (Phase 8 authority, LD-K3 adapter text: "Thus 0b rejects and
  1b becomes the required V3 Unit success"). Both sides accept nothing on the
  spending purpose — the net acceptance relation is identical, as
  `LIMITATIONS.md:44` states ("on spending neither weaker nor stronger").
- **Else arm → recorded gap, honestly.** No non-spending combinator exists on
  the locked surface (style guide KRD-15(2); authority: the frozen extension
  list is exactly module/`imports:`/`constrType`/`cast`/`spendingValidator`/
  `exportValidator`). Recorded at `LIMITATIONS.md:40` and in the artifact
  header (`…karda:22-23, 35-37`); the artifact registers only the spending
  entry and the limitation states the non-spending difference explicitly
  rather than claiming full equivalence. This satisfies KRD-17's net-relation
  sentence law.
- **Purpose never swapped.** Source purpose is Spending (catalogue row CC-0033
  `"Script purpose": "Spending"`; the source's `spend` handler). The artifact
  states spending at the `spendingValidator` call site (`…karda:57-60`), per
  LD-K3 / KRD-03.
- **Both fail messages preserved verbatim.** `"Storage UTxOs are immutable and
  cannot be spent"` at `…karda:18`; `"Invalid purpose for storage validator"`
  at `…karda:23`. Compared token-for-token against `storage.ak:12,16` — exact.
- **`Option<RegistryDatum>` boundary deviation recorded.** The locked
  combinator always requires a Just datum (authority adapter: "The wrapper then
  requires Just tag 0 with exactly one field"); the source takes
  `Option<RegistryDatum>` and ignores it. Recorded at `LIMITATIONS.md:41` and
  `…karda:30-35, 51-56`; a datum-less spend rejects at the boundary instead of
  in-handler — a rejection either way, so the net relation is unchanged.
- **No silent simplification found.** The ignored source parameters
  (`_redeemer`, `_output_ref`, `_tx`) carry no policy readings, so nothing is
  lost by the combinator owning the raw ABI; the header narrative
  (`…karda:14-39`) restates the source's design comments faithfully, including
  the mint-side validation locus (`storage.ak:2`).

## 2. Surface legality (blocking) — PASS

Every form used is sanctioned by the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`), the Phase 8 authority,
or the style guide:

- Slash comments only, one `/` per line (fixture:1; KRD-02) — all 39 comment
  lines checked; no percent comments, no tab or non-ASCII bytes (perl scan:
  `perl -ne 'print if /[^\x00-\x7F]/'` and `/\t/` → no output).
- `imports:`PlutusV3`RegistryDatumV1;` (`…karda:40`) — fixture:2 pattern.
- Named pure lambda `{[tx;datum] … }` ending in a Boolean atom (`…karda:47-49`)
  — fixture:3-7 shape; KRD-04 purity respected (no `cast`/`constrTag`/
  `unwrapJust` in artifact code; constant Boolean result).
- `PlutusV3.spendingValidator[RegistryDatumV1.RegistryDatum; storageLogic];`
  (`…karda:57-60`) — fixture:10-13 shape; qualified datum-type reference per
  KRD-14; datum module library-side, exactly as the fixture's own
  `VestingDatumV1` (no datum-module file exists in-repo — `find . -name
  "*DatumV1*"` outside `_build`/`corpus-idiomatic` returns nothing).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
  (`…karda:63`) — fixture:16 verbatim shape (KRD-05).
- No pre-lock mixing (KRD-01): no `plutus: v3` preamble, no `on Tag:` dispatch,
  no percent headers. No dossier/retired/glyph syntax (KRD-13). No identity
  literals (KRD-12). No inline datum declaration (KRD-14).
- **Constant-result policy (KRD-15(8) confirmation).** KRD-15(8) says the
  unconditional constant-Boolean policy is "not attested in any locked source —
  confirm with review." This review confirms the spelling: it is the reviewed
  campaign idiom — CU-017 karda (pilot-r1 dossier: "VERDICT: ACCEPT … The
  artifact is a fail-closed (constant `0b`) translation"), CU-019 karda
  (pilot-r1 ACCEPT), CU-025/CU-026/CU-030 karda (w1-r1 dossiers, all
  "VERDICT: ACCEPT — a6_confirmed: true"), each using the same bare-`0b`
  lambda under `spendingValidator`. Verified by reading those dossiers and the
  sibling artifacts (`grep -n "0b"` shows the `0b` lambda body in each).
- Route behavior was not used as the legality test: the route rejects the
  artifact (§6) exactly as it rejects the locked fixture; A3 is judged by
  sanction, per the ask.

## 3. Idiomaticity (quality) — PASS, no findings

Reads like the locked fixture and the accepted fail-closed siblings: A1 header
block, narrative comment, `imports:`, `…Logic` lambda, combinator application
across four lines with ` ];`, explicit export. lowerCamelCase bindings
(`storageLogic`, `compiledValidator`) per KRD-11. The lambda's unused
parameters are inherent to a constant policy and are explained in place
(`…karda:42-46`: "a surrogate condition would state a rule the source does not
make") — the same treatment as accepted CU-017 (`CU-017…karda:54-56`), and
aligned with KRD-10's prohibition of surrogate conditions. No style-rule
citation to make.

## 4. Honesty (blocking) — PASS

Every testable claim in the controller-assembled companions was audited against
reality (none credited as proof; all independently re-derived):

- `SOURCE.md` — row id CC-0033, contract name, category "Data / state",
  purpose Spending: all match the corpus catalogue
  (`catalogue/tables/contract_catalogue.jsonl` row CC-0033). Repo, pin, path,
  and source sha256 match the pinned checkout and my own `shasum` run. License
  MIT confirmed against the pinned repo's `LICENSE` ("MIT License … Copyright
  (c) 2025 Cardano Foundation"). Base commit exists in this repository. The
  listed karda artifact path exists. "Provenance verified by lane: yes" is
  consistent with my independent re-verification.
- `LIMITATIONS.md` (karda section) — (a) else-arm inexpressibility claim is
  true per KRD-15(2) and the authority's frozen extension list; (b) the
  required-Just boundary claim matches the authority adapter text; (c) "both
  source messages preserved verbatim in header comments" is true (verified
  token-for-token, §1); (d) the RegistryDatum field-shape claim
  ("snapshot_id: ByteArray, snapshot_type: Daily|Monthly, commitment_hash:
  ByteArray, published_at: Int; lib/storage/types.ak:21-26") matches the
  pinned `storage/onchain/aiken/lib/storage/types.ak:21-26` exactly
  (`pub type RegistryDatum {` at line 21, closing `}` at line 26, four fields
  as stated; `Daily|Monthly` is the `SnapshotType` enum at lines 9-12);
  (e) the net-acceptance statement is present and precise — "neither weaker
  nor stronger" on spending, and an explicit difference on non-spending — not
  an overclaimed "identical"; (f) "Syntax route not run (forbidden for this
  lane)" is reported as not run, not passed — and the controller-recorded gate
  in `VERIFICATION.md` reproduces (§6).
- Lane uncertainties (`LIMITATIONS.md:47`) are candid disclosures (constant-0b
  spelling, module naming, message fidelity, integration-route behavior), each
  addressed in this review — no overstated fidelity, no missing limitation, no
  fake verification data found.
- `VERIFICATION.md` karda entry matches my own reproduction byte-for-byte (§6).

## 5. License/provenance (blocking) — PASS

- Header block (`…karda:1-12`) carries all twelve A1 fields: unit-id,
  corpus-row, source-repo, source-commit, source-path, source-sha256, license,
  purpose, base-commit, date, lane, reviewer. All values verified correct (§1,
  §4; sha256 and commit independently re-derived).
- `reviewer: queued` is correct for a round-1 artifact (KRD-19(1); the ask's
  provenance rule).
- Lane id `w2-cu-0033-karda` matches the W2 sibling convention
  (`w2-cu-NNNN-karda` across all 12 W2 karda headers inspected, e.g.
  CU-006/CU-047/CU-097) and KRD-19(2)'s unit-based rule.
- Header `date: 2026-09-24` is uniform across W2 karda siblings (lane authoring
  date); `SOURCE.md`'s "Translation date: 2026-09-26" is the controller
  assembly date — the same pattern as the other W2 units, not a discrepancy.
- License hygiene: MIT source, recorded; no GPL/AGPL issue (A8).

## 6. Parse evidence (blocking) — PASS (reproduced)

- `VERIFICATION.md:32-35` records: command `dune exec karda -- check
  <artifact>` (via `_build/install/default/bin/karda`), exit 1, mechanical
  state `parse-rejected-route-prelock`, diagnostic `karda syntax line 1,
  column 1-line 1, column 1: unexpected character`.
- **This reviewer's reproduction** (from `/Users/angerman/Projects/zw3rk/cabol`,
  exact command run):
  `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.karda`
  → stdout `karda syntax line 1, column 1-line 1, column 1: unexpected character`, **exit 1**.
- **Fixture baseline reproduced** for the A6 comparison:
  `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
  → same diagnostic, **exit 1**. The artifact's rejection is the identical
  failure class as the locked fixture's — the pre-lock route chokes on the
  first `/` comment character — not an artifact-specific defect.
- **A6 determination:** (a) every locked-surface form the artifact uses is
  fixture/authority/style-guide sanctioned (§2); (b) the parse failure is
  reproduced here and logged in `VERIFICATION.md`. → **a6_confirmed: true**
  (accepted-pending-route).

## 7. Non-blocking observations (records only — no artifact change requested)

1. The fail-closed posture cannot carry the source's fail strings on-chain;
   both are preserved verbatim in the header comments and the deviation is
   disclosed (`LIMITATIONS.md:42`). A `require["…";0b]` spelling could in
   principle carry one message, but it would deviate from the reviewed wave
   idiom (five accepted siblings) without changing net acceptance — not
   required.
2. Datum-module name `RegistryDatumV1` follows the sibling `<DatumType>V1`
   convention (fixture `VestingDatumV1`; siblings `EscrowDatumV1`,
   `FactoryDatumV1`) rather than mirroring the source path `storage/types`;
   disclosed as lane uncertainty 2. Acceptable as-is.
3. The paired mint policy `mint.ak` (referenced at `storage.ak:2`) is outside
   this unit's pinned path; the artifact references it as design narrative
   only (`…karda:19-21`). Correctly not translated here.
4. Lane uncertainty 4 (integration-route treatment of a policy ignoring both
   parameters) is unverifiable at the base commit — the route rejects the
   locked surface wholesale; left to the wave integration gate, as designed.

## 8. What this review did NOT check

- The four sibling-language artifacts in the unit directory (`.abas`, `.cabol`,
  `.clog`, `.pascard`) — out of scope; this review covers the karda artifact
  only.
- The translator's self-report — bias control (plan §9); not in the repo, not
  requested, not reconstructed.
- Any execution of corpus code; the corpus tree was read-only throughout.
- Behavior of the future post-lock route (§7.4) — cannot be checked at the
  campaign base commit.

## Checks run (all by this reviewer, this session, from the campaign checkout)

1. `shasum -a 256 <storage.ak> <artifact.karda>` → source
   `b48a15ad…01b4f3` (matches expected), artifact `6cd1ba22…e628b5` (matches
   expected).
2. `_build/install/default/bin/karda check <artifact.karda>` → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
3. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic.
4. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`;
   `git log --oneline -1 <pin>` → stage-0 exit-correction commit.
5. `grep` of `catalogue/tables/contract_catalogue.{csv,jsonl}` → CC-0033 row
   (Spending / Data / state / cardano-templates storage).
6. `head` of pinned `…/cbc86fc5d5a2/LICENSE` → MIT License, Cardano Foundation.
7. `cat`/`awk` of pinned `storage/onchain/aiken/lib/storage/types.ak` →
   RegistryDatum at lines 21-26 with the four claimed fields.
8. `grep -n "0b"` on sibling karda artifacts CU-017/CU-019/CU-025/CU-026/CU-030
   → bare-`0b` lambda present in each; dossier verdict lines read for CU-017,
   CU-019 (pilot-r1) and CU-025/CU-026/CU-030 (w1-r1): all ACCEPT,
   a6_confirmed true.
9. Perl scans of the artifact for non-ASCII bytes and tabs → none.
10. `find . -name "*DatumV1*"` (excluding `_build`, `corpus-idiomatic`) → no
    datum-module files in-repo; library-side module reference is fixture
    convention.
11. `grep` of W2 karda sibling headers → uniform `date: 2026-09-24`,
    `lane: w2-cu-NNNN-karda`, `reviewer: queued` pattern.
