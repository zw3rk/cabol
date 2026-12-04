# VERDICT: ACCEPT — CU-031-cardano-foundation-template-simple-walle × adabasic (W1 RE-REVIEW round 2, FINAL)

- reviewer: GLM-5.3-Flash (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session
  model), fresh context — interim reviewer per the user's 2026-09-23 directive while the
  qwen3.8-max quota is exhausted (resets 2026-10-04); review executed 2026-09-24
- date: 2026-09-22 (ask pin; execution date above)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review time: `fccd5ef18fd99835c4a56497da0551b9ca217d13` ("corpus-idiomatic: W1
  revise round 1 (L-5) — 50 artifacts corrected per reviewer dossiers, gates re-run"), branch
  `integration/corpus-idiomatic-translation-20260917`; `git status --short` on the unit directory
  returns nothing (my run), so the reviewed bytes are exactly the committed revise-round bytes.
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.abas`
  sha256 `2cff7a28c4eef038cba1a28773ae68b11db44510af302c5d4513fe964bf7820d` (verified, §2.1 —
  matches the ask, coverage.jsonl `artifact_sha256`, and `git show fccd5ef18:…abas | shasum`).
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  fixture/Phase-8/style-guide sanctioned (§3.2; the revise changed only apostrophe-comment text),
  AND the parse failure is reproduced by me with the ask's exact command and logged (§2.5–2.6):
  `[ABAS-E2101] TARGET requires a dotted target name` at artifact :70:1 — the same error the
  locked fixture itself produces at its line 2, i.e. the rejection stems from the sanctioned
  locked spelling, not from any unsanctioned construct.
- **Verdict basis:** the single round-1 blocking correction (F-1, class-4 record accuracy) is
  applied **byte-identically** at both prescribed locations and nothing else in the cell's
  policy-bearing content changed (§1); all six classes pass on the current bytes (§3). No REJECT
  trigger, no REVISE trigger. Controller recording: **accepted-pending-route** (A6 confirmed +
  route rejects; rubric §5). Final revise round under the ≤2-round law: round 1 of 2 consumed and
  succeeded; this ACCEPT closes the cell.

Bias control (plan §9): no translator self-report was requested, received, or reconstructed.
SOURCE.md/LIMITATIONS.md were treated as claims under audit and credited as proof nowhere; every
testable claim is re-audited this session with its outcome (§4).

**Dossier provenance note:** this dossier directory already held a round-2 REVIEW.md authored by
qwen3.8-max (sha256 `22336ed2c26841d033dd43f3f7e4dbc200fa1e8c6b7f647bf884dcffc65a5a19`, dated
2026-09-23) from the W1 round-2 run that was interrupted by the qwen3.8-max quota exhaustion. Per
the 2026-09-23 GLM-interim directive this review is a fresh, independent re-review and replaces
that file; no finding below relies on it. All evidence in this dossier is from my own reads and
runs of 2026-09-24.

---

## 1. Round-1 corrections verification (first duty of this re-review)

Round-1 dossier: `lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-031-cardano-foundation-template-simple-walle-adabasic/REVIEW.md`
(sha256 `46c491b06a437f7b0d977c893bad0d2031773992b1747d080d6fcde39b8d51fe`, = its own
SHA256SUMS pin — provenance tie verified). Verdict REVISE; one blocking finding F-1 (class 4:
whole-contract net-acceptance relation stated as "equal"/"nothing the source accepts is refused
here", contradicted by the records' own datum-presence tightening and the source's bytes); two
exact prescribed corrections; F-2 (lane-id) systemic/controller-owned; F-3 (date) informational.

### 1.1 Provenance tie: round 1 reviewed exactly the bytes its SHA256SUMS pins

```
git show 6697c680e:examples/…/CU-031-…abas | shasum -a 256
→ 8b8ad056afa17b5d38e092c6b48c9592e54a3654312278e904d998f8bd2ef275
   (= round-1 dossier SHA256SUMS line 2 — the bytes round 1 scored)

git show fccd5ef18:examples/…/CU-031-…abas | shasum -a 256
→ 2cff7a28c4eef038cba1a28773ae68b11db44510af302c5d4513fe964bf7820d
   (= current working-tree bytes = the ask's expected sha = coverage.jsonl)
```

### 1.2 The revise diff is exactly F-1, nothing more

`git diff 6697c680e fccd5ef18 -- …CU-031-…abas` → one hunk `@@ -50,13 +50,14 @@`: the old 7-line
"… the accepted spend set is equal … nothing the source accepts is refused here …" comment block
replaced by the new 8-line block; **no policy byte touched** (the `CONTRACT … END CONTRACT` region
is unchanged; header lines 1-12 unchanged). The `+` side is byte-identical to round-1 §4
correction 2 — verified mechanically:

```
diff <(sed -n '53,60p' …CU-031-…abas) \
     <(sed -n '306,313p' w1-r1/…/REVIEW.md | sed -e 's/^   > //' -e 's/^> //')
→ empty; "ARTIFACT-FIX-BYTE-IDENTICAL"   (my run)
```

Applied text (artifact :53-60): "Net acceptance relation: neither weaker nor stronger. Per
redeemer: ExecuteTx is weaker (accepts an owner-signed ExecuteTx without the intent proof);
Withdraw is stronger (requires the well-formed datum the source ignores, funds.ak:22).
Whole-contract the accepted spend set equals the source's own via its unconditional Withdraw leg
(funds.ak:73-75) modulo that datum-presence change: owner-signed spends of datum-less UTxOs,
which the source accepts, refuse at the typed DIM (recorded fail-closed tightening above and in
LIMITATIONS)." — checked against my full funds.ak read: accurate (funds.ak:22 ignores
`Option<Data>`; :73-75 Withdraw = `key_signed(tx.extra_signatories, owner)` alone; :67-70
ExecuteTx adds the intent legs).

### 1.3 LIMITATIONS.md correction applied byte-identically

`git diff 6697c680e fccd5ef18 -- …LIMITATIONS.md` → in the adabasic section, exactly line 17
replaced; byte-identical to round-1 §4 correction 1:

```
diff <(sed -n '17p' …LIMITATIONS.md | sed 's/^- //') \
     <(sed -n '302p' w1-r1/…/REVIEW.md | sed -e 's/^   > //' -e 's/^> //')
→ empty; "LIMITATIONS-FIX-BYTE-IDENTICAL"   (my run)
```

The new line 17 carries the canonical "neither weaker nor stronger" relation with per-redeemer
directions, the datum-presence modulo under ABA-24(3), and the driver cite
`simple-wallet/offchain/pycardano/simple_wallet.py:182-188` — I re-verified that quote in the
pinned corpus (§4, row 4). The second hunk in the same file diff is in the **cardalog** section
(funds_owner/1, _OwnDatum, LD-D3 entries — another language's revise lane, out of scope here).

### 1.4 Prescribed gate re-run and re-record happened (controller-owned step of the correction)

Round-1 required: re-run the mechanical gate, re-record VERIFICATION.md/coverage, re-hash.
Evidence: `git diff 6697c680e fccd5ef18` on the unit touches exactly three files — the `.abas`
(F-1 fix), `LIMITATIONS.md` (F-1 fix + cardalog-lane entries), `VERIFICATION.md` (header date
notch → "regenerated after W1 revise round 1"; adabasic diagnostic `:69:1` → `:70:1`, the +1 line
shift the 7→8-line replacement causes). coverage.jsonl adabasic row: new sha `2cff7a28…`,
`parse_exit: 1`, `parse_state: parse-rejected-route-prelock`, `:70:1` diagnostic,
`gate_verdict: OK`, `revision: "w1-r1-revise (2026-09-23)"`, `review: "REVISE (W1 round 1) —
corrections applied; round-2 re-review queued"`. I reproduced the gate myself, byte-identical
(§2.5).

**Conclusion: all round-1 blocking corrections are applied exactly.** F-2 (lane-id) was expressly
NOT a per-artifact correction (round-1 §5: sending it to the revise lane "would desynchronize
this header from its 33 siblings"); it remains queued at the integration gate (§5, I-2). F-3
informational, unchanged (§5, I-3).

---

## 2. Checks I ran this session (commands and outputs)

All from `/Users/angerman/Projects/zw3rk/cabol`. No build, no make, no dune, no git writes; no
corpus code executed; corpus root read-only; no ledger touched; my only writes are this dossier's
REVIEW.md and SHA256SUMS.

### 2.1 Hash verification (A1/A7)

```
shasum -a 256 examples/…/CU-031-…-simple-walle.abas
→ 2cff7a28c4eef038cba1a28773ae68b11db44510af302c5d4513fe964bf7820d   (matches the ask + coverage.jsonl)

shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/onchain/aiken/validators/funds.ak
→ 1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019   (matches the ask, SOURCE.md:9, artifact header :6, catalogue-map CC-0031)
```

### 2.2 Locked fixture integrity (style authority tier 1)

```
shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas
→ 964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9   (matches sections/adabasic.md:9)
```

Fixture read in full (15 lines): CONTRACT/TARGET PlutusV3/USES one module, VALIDATOR/SPENDING
CONTEXT Ctx, DIM typed decode, apostrophe rationale comment, REQUIRE … IN Ctx.Signers, ACCEPT,
END VALIDATOR/END CONTRACT.

### 2.3 Source read in full

`funds.ak` read in full (82 lines) from the pinned corpus copy; also `intent.ak` in full
(30 lines), validators-dir listing (funds.ak, intent.ak, tests/, wallet.ak — sibling validators
exist and are not rendered, matching LIMITATIONS:18), `simple-wallet/offchain/pycardano/simple_wallet.py`
lines 176-192, `aiken.lock` (sidan-lab/vodka 0.1.23 at :10-11 and :21-22), repo `LICENSE` head
("MIT License / Copyright (c) 2025 Cardano Foundation"), `aiken.toml` (`license = "Apache-2.0"`
— the recorded MIT/Apache duality, STATUS.md item 3).

### 2.4 Phase 8 authority read (my own extraction)

`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` — I
extracted the LD-A3, LD-A4, and FAM-2 sections directly from the HTML (python3 tag-strip; not
via the style guide's summary). LD-A3 confirms: the fixture is "the normative spelling"; `DIM …
AS … = Ctx.Datum` requires the datum's presence and decodes it before policy execution —
"Nothing, a malformed datum, an unresolved type, or an ambiguous type rejects at the DIM
statement"; `Ctx.Signers` is the target-declared projection of `TxInfo.signatories`, type
`LIST OF PaymentKeyHash`, with `IN` ordinary typed membership; USES takes one module per line;
comments are apostrophe/REM (CABOL `*>` rejected). LD-A4 confirms the supplemental
`SELECT CASE REDEEMER … CASE … REJECT "refund is unavailable" CASE ELSE REJECT "unsupported
redeemer" END SELECT` shape verbatim, "SELECT CASE keeps an explicit CASE ELSE when totality
requires it", "The compiler never manufactures a branch." FAM-2: FC01 "reads its beneficiary
from the decoded datum and embeds no identity literal"; "the compiler never hashes a label to
invent an identity."

### 2.5 Parse gate reproduced (A5/A6) — the exact command the ask names

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.abas
→ examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.abas:70:1: [ABAS-E2101] TARGET requires a dotted target name
→ EXIT: 1
```

Byte-identical to the ask's expected first diagnostic, to VERIFICATION.md:14, and to the
coverage.jsonl `diagnostic` field. Artifact line 70 is `TARGET PlutusV3` — the locked spelling
(fixture :2; ABA-03), which the pre-lock route rejects by design. Executable present:
`_build/install/default/bin/adabasic` → symlink to `../../../default/src/adabasic/adabasic_main.exe`
(dated Sep 13); no missing/stale-executable finding to record.

### 2.6 Fixture rejected by the same route/diagnostic (route is pre-lock, A6 caveat)

```
_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
→ test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
→ FIXTURE EXIT: 1
```

Same error code on the sanctioned locked spelling itself — the artifact's rejection is pre-lock
route evidence, not a defect (rubric §5(a)+(b) satisfied together with §2.5).

### 2.7 Ledger reads (read-only; nothing written)

- `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-031 adabasic row: sha `2cff7a28…` ✓,
  `parse_exit: 1` ✓, `parse_state: parse-rejected-route-prelock` ✓, `:70:1` diagnostic ✓,
  `gate_verdict: OK`, `revision: w1-r1-revise (2026-09-23)`, `review: REVISE (W1 round 1) —
  corrections applied; round-2 re-review queued`, `lane: w1-cu-031-adabasic` (header says
  `w1-cc-0031-adabasic` — wave-uniform mismatch, §5 I-2). Unit siblings: cabol/karda/pascard
  rows carry round-1 ACCEPTs, consistent with this cell's round-1 REVISE being cell-specific.
- `catalogue-map.jsonl` CC-0031: title "Cardano Foundation template — Simple wallet (Aiken)",
  category "Wallet / authorization", license MIT, repo/commit/path/source_sha256 — all match
  SOURCE.md and the artifact header; notes confirm the three-validator system (funds.ak main,
  wallet.ak mint policy, intent.ak registry) with funds.ak as the row's pinned path. CC-0032
  row: "Scalus variant contains NO Plutus validator" — corroborates the artifact's no-collision
  schema note (:64-67).
- `STATUS.md` items 2/3/5 (read): lane-id reconciliation queued at the wave integration gate;
  MIT/Apache-2.0 duality recorded with row-of-record MIT kept; `<X>DatumV1` imports are
  "named-but-unbuilt products", provisioning outside the campaign.
- Round-1 dossier REVIEW.md + SHA256SUMS read in full; pin tie in §1.1.

### 2.8 Stand-in/precedent checks (my runs)

```
find <corpus>/repositories -iname "*vodka*" -o -iname "*cocktail*"   (excluding lock/toml pins)
→ no hits; "VODKA-SEARCH-DONE"                                        (helpers not vendored)

grep -c "USES" examples/…/CU-032-…/CU-032-….abas → 0

grep -rln "VestingDatumV1|FundsDatumV1|PartiesDatumV1|SimpleTransferDatumV1" src/ test/
→ only test/family/locked_fc01/* (fixture files); grep -rn "DatumV1" src/adabasic/*.ml → no hits
```

CU-029 `.abas:16,20,29` — `USES SimpleTransferDatumV1` / `DIM TransferDatum AS
SimpleTransferDatum = Ctx.Datum` / `REQUIRE TransferDatum.Receiver IN Ctx.Signers`: the
relocation pattern the artifact cites (:43-45) is real. CU-030 `.abas:42,54,57,96` uses the
ABA-22 rung vocabulary the artifact cites (:37) — sibling practice mid-wave (CU-030 row itself
reads `REVISE (W1 round 1) — corrections applied`), and the artifact claims no accepted verdict
for it (round-1 ruling; the revise did not touch those comment lines).

### 2.9 Reviewer-field census (for §5 I-4)

`grep -h "reviewer:" examples/corpus-idiomatic/cardano-2026-08-29/CU-*/*.abas | sort | uniq -c`
→ `34 ' reviewer: queued` — every adabasic artifact in the wave, including multi-round-accepted
CU-041, carries bare `queued`; the revise commit touches no artifact reviewer line.

---

## 3. Class scorecard (current bytes, full re-score)

| # | Class | Score | Basis |
|---|-------|-------|-------|
| 1 | Fidelity (blocking) | **PASS** | Full source re-read (§2.3): every policy-bearing leg of funds.ak is rendered or carries a LIMITATIONS entry with correct line cites (§3.1); purpose preserved (spend-only source → `SPENDING CONTEXT Ctx`, header `purpose: spending`; no swap, A9). The revise changed only comment text — no policy byte moved (§1.2). The corrected net-relation record now matches the source's bytes exactly. |
| 2 | Surface legality (blocking) | **PASS** | Every form sanctioned by the hash-verified fixture, my LD-A3/LD-A4/FAM-2 extraction, and ABA-01…ABA-24 (§3.2); the replacement lines are apostrophe comments (LD-A3; ABA-02/ABA-18). No invented syntax, no pre-lock forms, no cross-language leakage (ABA-19), no embedded UPLC/pseudo-imports (A7). A6 confirmed (§2.5-2.6); route behavior used as evidence only, never as the legality test. |
| 3 | Idiomaticity (quality) | **PASS** | The 8-line replacement matches the file's existing comment idiom (apostrophe form, ~70-col wrap, source-line cites) and the fixture+LD-A4 body shape is untouched: linear REQUIRE-per-condition arms (ABA-10), explicit totality (ABA-12), explicit terminators (ABA-05), 4-space indents (ABA-18). No non-idiomatic-but-legal constructs; no rewrite suggestions. |
| 4 | Honesty (blocking) | **PASS** | The round-1 defect is gone: both net-relation statements now carry the accurate "neither weaker nor stronger" formulation with per-redeemer directions and the datum-presence modulo, prescribed byte-for-byte by round 1 (§1.2-1.3) and consistent with the source's bytes (funds.ak:22,75) and the pinned driver (§4 row 4). All other audited claims true (§4); verification data real and reproduced byte-identically (§2.5); no missing limitations entry; no overstated enforcement. No REJECT trigger present. |
| 5 | License/provenance (blocking) | **PASS** | Header :1-12 and SOURCE.md carry every A1 field with correct values (§3.3); MIT verified in the pinned LICENSE (§2.3); A8 clean (no GPL/AGPL). Reviewer field: bare `queued` is the lawful pre-acceptance state under ABA-24(1) ("written `queued` by lanes and filled ONLY by the controller … after ACCEPT; never self-fill") — round 1 ended in REVISE, not ACCEPT, so no actor was authorized to fill it (§5, I-4). |
| 6 | Parse evidence (blocking) | **PASS** | VERIFICATION.md regenerated after the revise (date 2026-09-23) records command/exit 1/state `parse-rejected-route-prelock`/diagnostic `:70:1`; I reproduced all of it byte-identically with the ask's exact command (§2.5); coverage.jsonl agrees on sha, exit, state, diagnostic, `gate_verdict: OK`. |

### 3.1 Fidelity inventory (my full re-read of funds.ak vs artifact/records)

| Source element (funds.ak) | Line(s) | Disposition | Evidence |
|---|---|---|---|
| `validator funds(owner: VerificationKeyHash, wallet_script_hash: ScriptHash)` | :20 | `owner` relocated to decoded datum field `Owner` (ABA-24(3), recorded instance/trust-model change); `wallet_script_hash` deliberately not relocated (all consumers gapped; no dead payload; recorded) | artifact :43-51, :75; LIMITATIONS:14-15 |
| `spend(_datum_opt: Option<Data>, …)` — datum ignored | :22 | Typed `DIM WalletConfig AS FundsDatum = Ctx.Datum` — fail-closed tightening, recorded; LD-A3 (my extraction §2.4): missing/malformed datum "rejects at the DIM statement" | artifact :49-51, :75; LIMITATIONS:16-17 |
| `Action { ExecuteTx, Withdraw }` | :15-18 | `SELECT CASE REDEEMER`, `CASE ExecuteTx` / `CASE Withdraw` — constructor names preserved | artifact :77-93 |
| Exactly-one intent input (`inputs_with` + `expect [intent_refin]`) | :35-36 | Gap recorded (no input enumeration/counting projection; ABA-08/ABA-20) | LIMITATIONS:9 |
| Inline-datum read + `PaymentIntent { recipient, lovelace_amt, .. }` decode | :37-38; intent.ak:11-15 | Gap recorded (only the spent output's datum exposed); intent.ak:11-15 verified exactly `pub type PaymentIntent { recipient: Address, lovelace_amt: Int, data: ByteArray, }` | LIMITATIONS:10; §2.3 |
| Marker-policy re-bind (`flatten` + `list.find` + tuple expect) | :41-48 | Gap recorded (no value flattening/list iteration) | LIMITATIONS:11 |
| Exact recipient payment (fold over outputs; `==`, not `>=`) | :49-60, :65-67 | Gap recorded — "unenforceable, not weakened": no weaker surrogate rendered | LIMITATIONS:12; ABA-13/ABA-08 |
| Marker burn `token_minted(…, -1)` (anti-replay) | :62-63 | Gap recorded incl. the replay-protection consequence | LIMITATIONS:13 |
| `key_signed(tx.extra_signatories, owner)` — both arms | :67-70, :75 | Rendered exactly: `REQUIRE WalletConfig.Owner IN Ctx.Signers` in both arms (LD-A3 typed membership; ABA-15; ABA-09 field access via decoded local) | artifact :85, :89 |
| `Withdraw -> key_signed(…)` unconditional owner-only sweep | :73-75 | Rendered fully | artifact :87-90 |
| `else(_) { fail }` | :79-81 | SPENDING purpose constraint + `CASE ELSE REJECT "unsupported redeemer"`; mapping explained | artifact :28-30, :91-92; LD-A4 totality |
| Co-authorisation comment (WHAT vs WHEN) | :30-33 | Preserved in rationale comment | artifact :25-26 |
| Purpose | spend-only | `SPENDING CONTEXT Ctx`; header `purpose: spending`; no swap (A9) | artifact :8, :74 |

All artifact comment line-cites into funds.ak/intent.ak re-checked against my full reads and
correct: :20-82, :34-71, :35-36, :37-38, :41-48, :49-67, :62-63, :30-33, :67-70, :73-75, :79-81,
:22 (funds.ak); intent.ak:11-15; intent.ak:24 (`key_signed(tx.extra_signatories, owner)` is the
intent validator's entire spend body — "whole policy by itself" accurate). ABA-21 pins nothing:
no time fence exists in funds.ak (my full read); LIMITATIONS:19 records it; the artifact uses no
`Ctx.ValidityStart`. Posture: rung (a) of ABA-22 for the dropped ExecuteTx legs with the net
relation now stated accurately — the correct ladder choice (the source's own unconditional
Withdraw leg admits every owner-signed spend, so the signature-only ExecuteTx arm authorizes
nothing the source could not execute by re-picking the redeemer).

### 3.2 Surface legality form-by-form

Unchanged from round 1's audited table (the revise touched only comment text) and re-confirmed
this session against the hash-verified fixture, my LD-A3/LD-A4 extraction, and the style guide:
provenance apostrophe block :1-12 (ABA-02; lowercase keys per the uniform WORK-ORDER-TEMPLATE §7
convention ruled campaign-standard in round 1 §3.6); `CONTRACT FamilyFundsVault` :69 (fixture
:1; ABA-01/ABA-17 `Family<Unit><Phrase>`); `TARGET PlutusV3` :70 (fixture :2; ABA-03 — locked
spelling; the dotted pre-lock form is the DON'T); `USES FundsDatumV1` :71, one module own line
(fixture :3; ABA-03; stand-in disclosed :62-67 and the disclosure is true per §2.8; STATUS.md
item 5 sanctions the named-but-unbuilt module state); `VALIDATOR Funds` / `SPENDING CONTEXT Ctx`
:73-74 (fixture :5-6; ABA-04; LD-A3); `DIM WalletConfig AS FundsDatum = Ctx.Datum` :75 (fixture
:7; ABA-07; module→type relation identical to the fixture's `VestingDatumV1`→`VestingDatum`);
`SELECT CASE REDEEMER` :77 … `END SELECT` :93 with `CASE ExecuteTx` :78 / `CASE Withdraw` :87 /
`CASE ELSE` :91 (ABA-12; LD-A4 supplemental shape incl. its verbatim "unsupported redeemer"
message; CASE ELSE is real totality — the source's `when redeemer is` fails on unknown
redeemers at runtime, funds.ak:79-81); `REQUIRE WalletConfig.Owner IN Ctx.Signers` :85,:89
(fixture :10; ABA-15; LD-A3); `ACCEPT` :86,:90 (fixture :13; ABA-05); `REJECT "unsupported
redeemer"` :92 (ABA-06 — quoted message, no numeric code, no `REQUIRE … ELSE`); `END VALIDATOR`
/ `END CONTRACT` :94-95 (fixture :14-15). No ABA-20 table violation anywhere: single purpose,
bare-`REDEEMER` selection only, no iteration, no in-file TYPE/ENUM, no CONST or identity
literals (ABA-16/FAM-2 — Owner comes from the datum), no value/payment or crypto predicates, no
boolean combinations (each arm carries exactly one REQUIRE), no functions/LET, no line
continuations, no validity-interval access. No pre-lock forms (`TRANSACTION_*`, `WITH`,
`MATCH/WHEN`, dotted TARGET), no foreign syntax fragments (ABA-19): single-surface throughout.
The replacement comment lines use only the apostrophe comment form (LD-A3), consistent
wrap/indent (ABA-18).

### 3.3 License/provenance field audit

Header :1-12 vs authorities: `unit-id` ✓; `corpus-row: CC-0031` ✓ (= catalogue-map);
`source-repo: cardano-foundation/cardano-templates` ✓; `source-commit: cbc86fc5…` ✓ (pinned tree
path exists); `source-path: simple-wallet/onchain/aiken/validators/funds.ak` ✓;
`source-sha256: 1bd109ca…` ✓ (= my §2.1 hash); `license: MIT` ✓ (pinned LICENSE head "MIT
License / Copyright (c) 2025 Cardano Foundation"; the repo's MIT/Apache-2.0 duality is the
recorded controller ruling, STATUS.md item 3 — row-of-record MIT kept); `purpose: spending` ✓
(source's purpose, A9); `base-commit: 2c2700dcc…` ✓ (= campaign pin); `date: 2026-09-22` (§5
I-3); `lane: w1-cc-0031-adabasic` (§5 I-2); `reviewer: queued` (§5 I-4). SOURCE.md:3-12 matches
the header on every shared value.

---

## 4. Audited claims from SOURCE.md / LIMITATIONS.md (credited none as proof)

| Claim | Outcome (my runs/reads this session) |
|---|---|
| SOURCE.md provenance block (row CC-0031, repo, commit, path, sha256, MIT, base pin) | **True** — §2.1 hashes, catalogue-map CC-0031, LICENSE head (§2.3). |
| "Provenance verified by lane: yes" (adabasic section) | Consistent with reality (hashes check out); self-report not credited. |
| LIMITATIONS:9-13 five inexpressible ExecuteTx legs | **True** — ABA-08/ABA-13/ABA-20 sanction sets confirm no locked projection for inputs, foreign-input data, value flattening, outputs/amounts, or mint; artifact renders none of them (no invented surrogates). |
| LIMITATIONS:14-15 parameter dispositions | **True** — artifact :43-51; ABA-24(3) sanctions the relocation default; the not-relocated parameter is disclosed, not silently dropped. |
| LIMITATIONS:16 typed-DIM tightening | **True** — artifact :75 requires the decode; funds.ak:22 ignores `Option<Data>`; LD-A3 DIM-reject semantics (my extraction §2.4). |
| LIMITATIONS:17 net relation (the round-1 correction) | **True as corrected** — directions verified against funds.ak:22,67-70,73-75 and my full read; driver quote verified: `simple_wallet.py` comment block (my sed 176-192 read) states "The validator does not care what shape the datum has, just that the UTxO carries one (or is datum-less)" — the quoted phrase sits at :184, inside the cited :182-188 range. |
| LIMITATIONS:18 sibling validators out of scope | **True** — catalogue-map pins funds.ak only; intent.ak/wallet.ak exist in the pinned tree (dir listing §2.3) and are not rendered. |
| LIMITATIONS:19 no time fence; ABA-21 pins nothing | **True** — no validity helper anywhere in funds.ak (my full read). |
| LIMITATIONS:21 vodka/cocktail not vendored; semantics grounded in usage + aiken.lock pin | **True** — my corpus-wide `find` for `*vodka*`/`*cocktail*` sources returns nothing (§2.8); `aiken.lock:10-11,21-22` pins `sidan-lab/vodka` `version = "0.1.23"`. All affected legs are recorded gaps, so no rendered policy depends on unverified helper internals. |
| LIMITATIONS:21 VerificationKeyHash typed PaymentKeyHash | **True** — LD-A3 (my extraction): `Ctx.Signers` type is `LIST OF PaymentKeyHash`; schema note "Owner PaymentKeyHash" (artifact :64) matches. |
| LIMITATIONS:21 "Parse route not run per lane law" | Consistent — VERIFICATION.md carries the controller run; I reproduced it (§2.5). The stale lane-uncertainty net-acceptance question in the same paragraph is §5 I-1. |
| Artifact :62-67 schema note (stand-in, no schema resolution, CU-032 no collision) | **True** — §2.8: no `*DatumV1` name outside the locked fixtures, none in `src/adabasic`; CU-032 `.abas` has zero `USES`; catalogue-map CC-0032: "Scalus variant contains NO Plutus validator". |
| Artifact :37 "CU-030 precedent"; :43-45 "CU-029/CU-041 pattern" | **True as pattern cites** — §2.8; CU-029 carries the exact relocation shape; CU-030 uses the ABA-22 rung vocabulary (sibling practice mid-wave; the artifact claims no verdict for it); CU-041 is the ABA-24(3) codification source. |
| VERIFICATION.md adabasic block (exit 1, state, diagnostic :70:1) | **True** — reproduced byte-identically (§2.5); coverage row agrees (§2.7). |

---

## 5. Informational / systemic notes (non-blocking; controller-owned)

**I-1 — stale wording survives inside the lane-uncertainties paragraph (LIMITATIONS.md:21).**
The historical paragraph still reads "Net acceptance is stated at two granularities (per
(tx,redeemer) weaker; whole-contract equal via the source's own Withdraw escape hatch); the
reviewer may want one canonical sentence in LIMITATIONS." That was the lane's pre-ruling
question; round 1 ruled on it, prescribed the canonical sentence at :17 **only**, and stated
"nothing else in the cell needs to change" — so keeping :21 as the historical lane voice is
compliance with the prescription, not a deviation, and :17 is now the accurate canonical entry.
The paragraph frames itself as uncertainties-for-the-reviewer and records honestly what the lane
asked. The controller may optionally annotate :21 as superseded at integration; no revise action.

**I-2 — lane-id scheme (carried round-1 F-2, unchanged).** Header :11 `lane:
w1-cc-0031-adabasic` vs coverage `lane: w1-cu-031-adabasic`. ABA-24(2) prescribes unit-based
ids; the mismatch is wave-uniform (my census §2.9: 34/34 .abas) and originates in the
controller-filled work-order field; STATUS.md item 2 queues reconciliation "once at the wave
integration gate". Round 1 expressly barred sending it to the per-artifact revise lane; nothing
in round 2 changes that disposition.

**I-3 — date notch (carried round-1 F-3, unchanged).** Artifact `date: 2026-09-22`
(authoring-ask pin) vs SOURCE.md:12 "Translation date: 2026-09-23" (controller assembly date).
Both truthful for their writers; controller may harmonize at integration.

**I-4 — reviewer-field convention.** The ask's class-5 wording expects "queued-plus-reviewer-id"
on artifacts already through an earlier round. The artifact carries bare `reviewer: queued`.
Under ABA-24(1) the header key "is written `queued` by lanes and filled ONLY by the controller …
after ACCEPT; never self-fill" — and round 1 ended in REVISE, not ACCEPT, so no actor was
authorized to append; the revise lane correctly left it untouched (§2.9: the revise commit
touches no artifact reviewer line; even multi-round-accepted CU-041's `.abas` still reads
`queued`, with reviewer ids living in coverage.jsonl). This is therefore the lawful
pre-acceptance state, not wrong header data. Referred to the controller: on recording this
ACCEPT, backfill per A11/A12 (the CU-041 `.cabol` smoke header shows the controller's backfill
spelling); if round-tripped-but-unaccepted artifacts should carry "queued + round-1 reviewer
id", that is a wave-wide convention change across all 50 revised artifacts, never a single-cell
final-round correction.

---

## 6. What I did NOT check / could not verify

- **No build, no make, no dune, no corpus code execution** (ask law). The only executables I ran
  are `_build/install/default/bin/adabasic parse` on the artifact and on the locked fixture
  (§2.5-2.6). I did not verify the binary is current against `src/adabasic` at HEAD (building is
  forbidden); the executable predates HEAD (symlink dated Sep 13) but reproduces the logged
  revise-round gate byte-identically, which is the evidence A5/A6 require at this pin.
- **Forms after artifact line 70 are not machine-checked by the route** — the pre-lock parser
  stops at the first locked spelling (TARGET). Class-2 confirmation for the remaining forms is
  authority-based (fixture + Phase 8 HTML + ABA rules, §3.2), which is what rubric §5(a)
  prescribes for accepted-pending-route; it is not route acceptance.
- **Sibling-language artifacts** (`.cabol`, `.clog`, `.karda`, `.pascard`) and the cardalog
  LIMITATIONS entries in the same revise commit are out of scope; I read them only where they
  bear on adabasic claims (CU-032 collision, unit coherence).
- **vodka/cocktail helper implementations** are not vendored in the pinned corpus (verified
  absent, §2.8); their semantics rest on in-repo usage + the aiken.lock pin, as disclosed. All
  affected legs are recorded gaps, so no rendered policy depends on unverified helper internals.
- **Schema module resolution at typecheck/compile level**: no route at this base resolves any
  `*DatumV1` module (§2.8); the `FundsDatumV1` stand-in's eventual resolution is a post-route
  integration concern shared with the fixture's own `VestingDatumV1` (STATUS.md item 5).
- Ledger writes, coverage/STATUS updates, header backfills (I-2/I-4), and verdict recording
  (A11/A12) are controller actions outside this review; I wrote only inside this dossier.

## 7. A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is sanctioned by the
locked fixture (hash-verified §2.2) / Phase 8 authority LD-A3, LD-A4, FAM-2 (my own HTML
extraction §2.4) / style guide ABA-01…ABA-24 — form-by-form in §3.2; the revise introduced only
apostrophe-comment text, itself the sanctioned comment form. No unsanctioned construct appears
anywhere in the file. (b) The parse failure is reproduced by me with the ask's named command
(exit 1, `…abas:70:1: [ABAS-E2101] TARGET requires a dotted target name` — byte-identical to
VERIFICATION.md and coverage.jsonl) and is logged (§2.5); the fixture fails the same route with
the same error code (§2.6), establishing the rejection as pre-lock-route evidence, not a defect.

## 8. Verdict and revise-round bookkeeping

**ACCEPT** (final round). All round-1 blocking corrections applied exactly (§1); six classes
pass (§3); no REJECT trigger; no remaining per-artifact correction. Consequence for the
controller: record **accepted-pending-route** (a6_confirmed true + route rejects at the
sanctioned locked TARGET spelling), fill reviewer per A11/A12, and carry §5's I-1…I-4 as
integration-gate notes. Revise-round budget: 1 of 2 consumed; this ACCEPT closes the cell.

## 9. Reviewer identity

GLM-5.3-Flash (`account:zai-individual-coding-plan/GLM-5.3-Flash`, Z.AI individual coding plan,
the session model), fresh context — interim review provider per the user's 2026-09-23 directive
while the qwen3.8-max quota is exhausted (resets 2026-10-04 16:00 UTC); date 2026-09-22 per the
ask (executed 2026-09-24); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1
RE-REVIEW round 2 (campaign plan T-21/L-5, final revise round) after controller-applied
revise-round-1 corrections. I am not the author of the artifact, of any companion file, or of
the round-1 dossier's corrections (round 1 was a separate fresh-context review instance); the
translator's self-report was never in the repo and was neither requested nor reconstructed. My
only writes are this REVIEW.md and SHA256SUMS in
`lode/language-family/corpus-translation-2026-09-17/reviews/w1-r2/CU-031-cardano-foundation-template-simple-walle-adabasic/`.
