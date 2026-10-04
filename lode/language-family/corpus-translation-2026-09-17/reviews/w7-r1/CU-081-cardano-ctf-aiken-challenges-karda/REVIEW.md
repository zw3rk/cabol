# Senior review — CU-081-cardano-ctf-aiken-challenges × karda (W7 round 1)

**VERDICT: ACCEPT** — record as **accepted-pending-route** (rubric §5 / plan A6:
a6_confirmed true and the base-commit route rejects the locked surface).
**a6_confirmed: true** — every locked-surface form the artifact uses is
fixture/authority-sanctioned, and the parse failure was reproduced by this
reviewer byte-identically and is logged in VERIFICATION.md.

- Unit: `CU-081-cardano-ctf-aiken-challenges` (corpus row CC-0081, category
  Security challenge collection, license GPL-3.0)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-081-cardano-ctf-aiken-challenges/CU-081-cardano-ctf-aiken-challenges.karda`
  (sha256 `96aeb492653fe4c8f91164498386793c8a919dd43f80bace636e824d09c3766c` —
  verified by my own `shasum -a 256`, matches the ask's digest)
- Corpus source of record: `repositories/Invariant-0/cardano-ctf/43de1e418667/bank_10_transfer/validators/bank.ak`
  (sha256 `682a8305b27be887940bf44fc5f36f1623ffb4f92858f0d4af433ac0938dea76` —
  verified by my own run; read in full, 167 lines)
- Reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md), Kimi allowance exhausted; reviewer never the author;
  translator self-report not in the repo, not requested, not reconstructed.
- Review date: 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (campaign plan
  T-21). First review round for this artifact — header reviewer field `queued`
  is correct.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes). Style authority:
  `lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
  (KRD-01..KRD-19), locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda` (sha256 verified
  `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`, matches
  the style-guide pin), Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  §"Karda actions" (LD-K1/K2/K3, adapter + VestingDatumV1 module contract).

## Six-class scoring

### 1. Fidelity (blocking) — PASS

The source policy (`bank.ak:14-167`) is a spend-only bank validator whose every
leg needs machinery the locked surface does not sanction. I traced each leg to
its recording:

- Config fetch via reference input + CONFIG-token quantity==1 find +
  ConfigDatum inline decode (`bank.ak:23-24`; `lib/utils.ak:12-26`, read in
  full — the description "exactly one CONFIG token under config_policy_id"
  matches `quantity_of(...) == 1` at utils.ak:20) — recorded, header :21-24 and
  LIMITATIONS/karda bullet 2 (KRD-15(6)).
- Own-input lookup by OutputReference + `Script(own_credential)` unwrap
  (`bank.ak:25-27`) — recorded, header :24-25, LIMITATIONS bullet 3
  (KRD-15(5); CU-083 wrap disposition).
- Exactly-one bank input/output (`bank.ak:30-35`, `expect [_bank_input]` /
  `expect [bank_output]` singleton patterns) — recorded, LIMITATIONS bullet 4.
- Lovelace reads and `fund_difference` subtraction (`bank.ak:37-38,63`) —
  recorded, LIMITATIONS bullet 5.
- Account input/output filtering by script credential + other-output inline
  AccountDatum reads (`bank.ak:40-59`) — recorded, LIMITATIONS bullet 6;
  `AccountDatum{balance, owner}` matches `lib/types.ak:9-14` (read in full).
- Mint inspection `mint |> tokens(...) |> dict.to_pairs()` (`bank.ak:65-66`) —
  recorded, LIMITATIONS bullet 7 (KRD-15(6); CU-084 gap).
- Count dispatch over 2/1/0 account inputs with per-flow legs — transfer
  (`bank.ak:73-110`: exactly two outputs, no mint, token > 0 on all four UTxOs,
  summed balance conservation, fund_difference == 0), deposit/withdraw
  (`:111-133`: single output, no mint, token both sides,
  out == in + fund_difference), open (`:134-153`: exactly one minted pair, name
  == account_token_name, quantity == 1, token on output, fund_difference >= 0,
  balance == fund_difference), >2 fail (`:154`) — each leg listed in header
  :36-48 and :127-154 and LIMITATIONS bullets 8-9 (KRD-07 no branching).
- At-least-one account output (`bank.ak:50-58`, "We don't allow closing
  accounts" — the comment is at bank.ak:49, cited correctly) and final
  `balance >= 0` (`:157-161`) — recorded, header :145-147.
- Purpose: source is `spend(...)` plus `else(_) { fail }` (`bank.ak:15-20,164-166`)
  — the artifact is a `spendingValidator` and the header records the else-fail
  as purpose pinning (:50-52, :159-161). Purpose preserved, not swapped (A9).
- Source constants `account_token_name = "A"`, `config_token_name = "CONFIG"`
  at `lib/types.ak:22,25` (verified — exact lines) — not fabricated into
  checks, recorded with the KRD-12 open-spelling ground (header :114-123,
  LIMITATIONS bullet 11).
- Parameter `config_policy_id: PolicyId` (`bank.ak:14`) relocated to datum
  field `configPolicyId` per KRD-19(3), disclosed as an instance/trust-model
  change with the PolicyId byte-string field-type gap (KRD-12/KRD-15(1)) and
  the unread-field status (header :96-112, LIMITATIONS bullet 10).
- Datum-presence deviation (spend requires Just BankDatum where the source
  accepted any `Option<Data>` and ignored it, `bank.ak:16`) — disclosed, header
  :110-112, LIMITATIONS bullet 11 (KRD-15(3)).

No policy-bearing literal, branch, operator, or state transition of the source
is silently dropped: every one is either traced above or recorded in
LIMITATIONS.md. The whole-policy posture is KRD-17(b) fail-closed (`0b`), the
correct rung — the bank holds all bank funds, so accepting would authorize
unverified bank accounting — with the mandatory net-acceptance-relation
sentence present and correct ("strictly stronger — this artifact rejects every
transaction; it accepts nothing the source accepts and nothing it rejects",
header :92-94; a `0b` policy trivially satisfies this). The sibling-language
posture divergence inside the unit (pascard fail-open vs karda fail-closed) is
a controller reconciliation item per the W7 review instruction, not a per-cell
defect; the karda cell's rung is the defensible one.

### 2. Surface legality (blocking) — PASS

The artifact's entire executable surface is exactly nine non-comment lines
(verified mechanically with awk, see Checks):

- :125 `imports:`PlutusV3`BankDatumV1;` ↔ fixture :2
- :155-157 `bankLogic:{[tx;datum]` / `  0b` / ` };` ↔ fixture :3-7
- :162-165 `compiledValidator:PlutusV3.spendingValidator[` /
  `  BankDatumV1.BankDatum;` / `  bankLogic` / ` ];` ↔ fixture :10-13
- :168 `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` ↔
  fixture :16

`0b` as the final Boolean atom is sanctioned: the Phase 8 adapter contract
states "0b rejects and 1b becomes the required V3 Unit success" (§Karda
actions, LD-K3), and KRD-17(b) sanctions a never-admitting policy lambda for a
whole-policy gap. All other lines are slash comments (KRD-02); no percent
comments, no `plutus:`/`ctx:` preamble, no `on Tag:` dispatch, no dossier
algebra, no retired vector-leg route (KRD-01/KRD-13 — grepped). One layer only,
and the layer is cited in the header (:15-16 "locked FC01 fixture layer: slash
comments and q-shaped bindings", KRD-01).

`BankDatumV1` is a stand-in datum module: it exists nowhere else in the repo
(grep over `*.karda`/`*.ml`/`*.q` found zero other references), and at the base
commit src/karda contains no locked `imports:`/PlutusV3 resolution at all
(greps empty). This is the campaign convention accepted verbatim in CU-152
karda (W2-r2 ACCEPT, `AccountDatumV1` — same phrasing, verified by reading that
artifact and its w2-r2 REVIEW.md) and CU-207 (`FaucetDatumV1`, verified); the
artifact never claims the route resolves it, declares nothing inline (KRD-14
DO), and LIMITATIONS discloses "stand-in datum module … constrType contents are
described in comments … never declared inline". No fabricated syntax, no
pseudo-import beyond the precedent-sanctioned module form, no embedded UPLC
(A7). A6 route note: the artifact's trailing comment (:170-173) correctly
records accepted-pending-route.

### 3. Idiomaticity (quality) — PASS, no findings

Reads like the fixture and like the accepted CU-152/CU-207 karda artifacts:
same skeleton and comment placement, `bankLogic`/`compiledValidator`
lowerCamelCase (KRD-11), explicit entry registration (KRD-05), policy purity
with checked `[tx;datum]` args (KRD-04), guard-posture choice recorded with the
net relation (KRD-17), parameter relocation per KRD-19(3). No deviations from
accepted precedent found.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md (karda section) and the
artifact header was audited; none overstated, none missing:

- Both sha256s verified by my own runs (artifact, corpus source).
- All ~20 bank.ak line citations in the header spot-checked against my full
  read — all correct (e.g. :14 validator head, :16 Option<Data>, :17 Void,
  :23-24, :25-27, :30-35, :37-38, :49-58, :59, :63, :65-66, :71-155 with
  :73-110/:111-133/:134-153/:154, :157-161, :164-166).
- utils.ak:12-26 / :6-10 and types.ak:3-6 / :9-14 / :16-19 / :22,25 citations
  verified by reading `lib/utils.ak` and `lib/types.ak` in full (the files are
  under `lib/`, not `validators/` — the header's "lib/utils.ak and lib/types.ak
  … cited for facts only, off-surface" :122-123 names the right paths).
- "The source has no signers and no deadlines; none is added" — verified:
  `grep -n "signator|validity|deadline|time_range" bank.ak` exits 1 (no hits).
- LIMITATIONS/karda lane-uncertainty claim "bank_10_transfer/aiken.toml
  carries license = \"GPL-3.0\"" — verified: aiken.toml:5 `license = "GPL-3.0"`;
  repo LICENSE is GNU GPL v3 text.
- "Syntax route NOT run by this lane" — disclosed; the controller-owned
  VERIFICATION.md run matches my independent reproduction exactly.
- Precedent citations CU-152/CU-207 verified in the artifacts; CU-083/CU-149/
  CU-021/CU-084 verified to exist as units (not deep-read — see NOT-checked).

### 5. License/provenance (blocking) — PASS

Header (:1-12) carries all required fields: unit id, corpus row CC-0081, repo,
pin `43de1e4186674f10563f30b29cc2bc1f743cf30d`, source path, source sha256
(verified), license GPL-3.0, purpose spending, base commit, date 2026-09-30,
lane `w7-cu-0081-karda` (matches coverage.jsonl:679 and the accepted
`w2-cu-152-karda` lane-id shape). Reviewer field `queued` — correct for a
round-1 artifact never through an earlier review. SOURCE.md carries the same
block plus per-language artifact paths (all five sibling artifacts exist in the
unit directory — ls). W7 license context: this is a user-ruling promotion row;
the disclosure (GPL-3.0 recorded verbatim, promotion caveat in LIMITATIONS,
independent grounding in aiken.toml + LICENSE) is complete — the underlying
license question was settled by the user on 2026-09-30 and is not re-judged
here (rubric A8; disclosure judged, per the ask).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (:35-40) records the command (`dune exec karda -- check`,
executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, and first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`. I
reproduced the gate myself (see Checks): exit 1, byte-identical diagnostic —
the same rejection the locked fixture itself receives at this commit (style
guide §Verification note, HARNESS.md baseline evidence). Recorded, not a
defect.

## Checks run (all by this reviewer, 2026-09-30 session)

1. `shasum -a 256 <artifact> <bank.ak>` → `96aeb492…76c6`, `682a8305…ea76`
   (both match the ask's digests).
2. Read `bank.ak` in full (167 lines), `lib/utils.ak` (26), `lib/types.ak`
   (25), artifact in full (173), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
3. `_build/install/default/bin/karda check <artifact>` (from repo root, as the
   ask instructs) → stdout `karda syntax line 1, column 1-line 1, column 1:
   unexpected character`, `exit=1` — matches VERIFICATION.md byte-for-byte.
4. `awk` non-comment line extraction on the artifact → exactly the nine code
   lines listed in class 2; every other line blank or `/`-comment.
5. `grep -nE "%|plutus:|ctx:|on Tag|require"` on the artifact → only the words
   "require(d)" inside slash comments; no pre-lock forms.
6. `grep -n "signator|validity|deadline|time_range" bank.ak` → no hits
   (exit 1) — no-signers/no-deadlines claim confirmed.
7. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` →
   `ad279f33…6153` — matches the style-guide pin.
8. Greps for `VestingDatumV1` / `BankDatumV1` / module-resolution in src/ and
   test/ → fixture references only; `BankDatumV1` nowhere else in the repo;
   src/karda has no locked `imports:` handling at the base commit.
9. Read CU-152 karda artifact + its w2-r2 REVIEW.md (ACCEPT,
   accepted-pending-route, a6_confirmed true) and grepped CU-207 karda —
   stand-in-module and `0b` conventions identical to this artifact.
10. Read coverage.jsonl:679 (read-only) — corroborates artifact sha256, lane,
    parse exit/diagnostic, `authored-pending-review`, reviewer `queued`.
11. Phase 8 authority §"Karda actions" read (LD-K1/K2/K3, adapter,
    VestingDatumV1 module contract, `0b`/`1b` semantics).

## What I did NOT check

- The four sibling artifacts in this unit (cabol/pascard/adabasic/cardalog)
  and their LIMITATIONS sections — out of scope for this per-artifact review;
  the unit-level posture divergence (pascard fail-open) is flagged above as a
  controller reconciliation item.
- Deep reads of CU-083, CU-149, CU-021, CU-084 precedent artifacts (verified
  to exist and be cited accurately at the convention level only).
- `units.jsonl` / `catalogue-map.jsonl` / campaign lock files — not consulted
  beyond the coverage row corroboration (read-only); ledger writes prohibited
  and none made.
- No dune build / make was run (per the ask); the karda binary used is the
  pre-existing `_build/install/default/bin/karda`.
- The upstream GitHub repo was not fetched; provenance was verified against
  the local pinned corpus checkout and its recorded sha256 only.
- The GPL-3.0 license ruling itself is the user's settled 2026-09-30 decision;
  only the disclosure was judged, per the ask.

## Notes for the controller (non-blocking)

1. The phrase "resolved from the installed module set" (header :96-97) is
   aspirational at the base commit — nothing in the toolchain resolves
   `BankDatumV1`. It is the exact phrasing already accepted in CU-152/CU-207
   and the stand-in status is disclosed in LIMITATIONS, so I treat it as
   precedent-consistent convention, not a finding.
2. Unit-level posture reconciliation (pascard fail-open vs karda/cabol/
   adabasic/cardalog fail-closed family) remains open for the controller, as
   the pascard and cardalog LIMITATIONS themselves request.
