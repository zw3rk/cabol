# VERDICT: ACCEPT — CU-021-cardano-foundation-template-htlc-aiken × adabasic (W1 review round 1; record as accepted-pending-route, a6_confirmed = true)

Zero findings in all six scored classes. Seven advisory observations (O-1…O-7), of which
O-1 is a **controller-side, wave-systemic** header reconciliation (lane id / date) that
imposes no change a revise lane could lawfully make (plan L-7) and is already parked at the
integration gate by the whole-pilot review's S-9. Observations impose no change on the
artifact.

- Campaign: corpus idiomatic translation (plan `lode/language-family/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`), wave **W1**, review **round 1** (T-14/T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes; verdict law §2; surface-baseline caveat §5).
- **Reviewer identity:** model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context, reasoning **xhigh**; mandate identity date **2026-09-22**; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: `git cat-file -t 2c2700dcc…` → `commit`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; HEAD at review `6697c680e`). Reviewer is a senior-reviewer spawn, never the author lane (plan I-6, L-5). Revise-round budget: **round 1 of ≤2** — `grep -c "CU-021" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → `0`, and no prior dossier for this unit×language existed (`reviews/` held only pilot-r1, pilot-r2, pilot-t17, smoke-cu041*, stage0-exit*, t17-r3, and w1-r1 siblings for other cells).
- **Bias control (plan §9):** the translator's self-report is not in the repo and was **not** requested, read, or reconstructed. `SOURCE.md` and `LIMITATIONS.md` were treated as controller-assembled claims derived from that self-report: every testable claim was audited against the artifact bytes, the corpus source, the corpus manifests, the style authorities and the route, and **none was credited as proof**.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.abas` — 76 lines, sha256 `01d579d115e0e7fb629be188d114ac3f507a9e53eba85613876af38b4463cce4` — **verified with my own `shasum -a 256`; equals the hash the ask names** (and the coverage-ledger row, and LIMITATIONS:21's authoring hash). Read in full.
- Corpus source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/htlc/onchain/aiken/validators/htlc.ak` — 43 lines, 1550 bytes, sha256 `5068f8f728037e0958c3b1fdf20f51e3a55a771f33e8a42ab46acce4ab2f74ca` — **verified with my own `shasum -a 256`; equals the expected pin** in the ask, the artifact header `:6`, and `SOURCE.md:9`. Read in full. Never executed.
- Locked exemplar: `test/family/locked_fc01/family_vesting_claim.abas` — 15 lines, sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — **my hash = the style-guide pin (`sections/adabasic.md:9`) = `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` `locked_fixture_digests.family_vesting_claim.abas`** ⇒ the sanction source I judged against is the pinned, unmodified fixture.

---

## 1. Checks run (all executed this session from `/Users/angerman/Projects/zw3rk/cabol`)

| # | Command / action | Result |
|---|---|---|
| C1 | `shasum -a 256 <artifact> <corpus htlc.ak>` | `01d579d1…` and `5068f8f7…` — both match the ask's stated hashes |
| C2 | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` + full read | `964b9604…`; also equals the `campaign.lock.json` fixture pin (read via python json) |
| C3 | `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.abas` | **exit 1**; stderr, full and untruncated: `examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.abas:43:1: [ABAS-E2101] TARGET requires a dotted target name` — byte-identical to `VERIFICATION.md:14` and to the diagnostic the ask states |
| C4 | `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` | exit 1; `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name` — the **same code at the fixture's own `TARGET PlutusV3`**; matches `HARNESS.md` "Baseline route evidence" |
| C5 | `_build/install/default/bin/adabasic parse examples/family/contracts/FC00-always-accept/adabasic/port.abas` | **exit 0** (`contract: FamilyAlwaysAccept / target: Cardano.PlutusV3 / validators: 1 …`) — the route demands the **pre-lock dotted** TARGET, so the artifact's rejection is caused by the ABA-03-mandated locked spelling, not by an artifact-specific defect |
| C6 | `git log --oneline 2c2700dcc..HEAD -- src/adabasic`; `git log -1 --format='%h %ad %s' -- src/adabasic`; `ls -la _build/default/src/adabasic/adabasic_main.exe` | base→HEAD log **empty** (route unchanged since the pin); last source change `a9e0cadcf Sun Sep 13 14:35:54 2026`; binary mtime `Sep 14 08:45` ⇒ binary post-dates its sources, **not stale**. No build was run (prohibited by the ask) |
| C7 | `git cat-file -t 2c2700dcc…`; `git merge-base --is-ancestor 2c2700dcc… HEAD` | `commit`; ancestor → true |
| C8 | Byte hygiene: `file`, `wc -l`, `wc -c`, python byte scan (non-ASCII / tabs / CRLF / final newline / indent set), `awk` max-line-length, trailing-space grep | `ASCII text`; 76 lines; non-ASCII bytes **0**; tabs **0**; CRLF **0**; ends with `\n`; indent units exactly `{4, 8, 12}`; no trailing whitespace; max line length **81** at line 6 (the `source-sha256` header key); every body line ≤ 72 |
| C9 | Token census of the executable body (`sed -n '42,76p'` + `grep -oE "\b[A-Z][A-Za-z_]*\b" \| sort -u`) and operator census (`grep -oE "[<>=]+"`) | keywords = {`CONTRACT TARGET USES VALIDATOR SPENDING CONTEXT DIM AS SELECT CASE REDEEMER ELSE END REJECT REQUIRE IN ACCEPT`}; operators in code = `=` and `>` only (`==` occurs solely inside the comment at `:52-53` quoting the Aiken source) |
| C10 | Pre-lock / foreign-leakage scan: `grep -n "TRANSACTION_\|Cardano\.PlutusV3\|CONST \|AS RECORD\|AS CONSTR\|MATCH\|WHEN \|FOR EACH\|NEXT\|SUM \|WHILE\|SHA2_256_EQ\|\*> \|IMPORT \|FUNCTION \|PARAMETER\|LET \|GOTO\|REM "` on the artifact | **zero matches** (grep exit 1) |
| C11 | Phase 8 authority read: `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` — "AdaBasic actions" keyword list, LD-A3 checked-meaning table, LD-A4 supplemental control-flow example, FAM-1, FAM-2 (text extracted this session) | quoted in §3 |
| C12 | Style authorities read in full: `sections/adabasic.md` (ABA-01…ABA-24 incl. the v1.1 additions), the locked fixture, `examples/family/contracts/FC00…FC07/adabasic/*.abas` (tier-3 — confirmed pre-lock: dotted TARGET, `TYPE … AS RECORD/CONSTR`, `MATCH/WHEN`, `TRANSACTION_*`, `CONST`, `_` continuation; **none** used by the artifact), `WORK-ORDER-TEMPLATE.md` §7 | — |
| C13 | `cat -n examples/family/contracts/FC06-htlc-hashlock/adabasic/port.abas` | the canonical HTLC example is **pre-lock** (`TARGET Cardano.PlutusV3`, `TYPE Claim AS CONSTR 0 (preimage AS ByteString)`, `MATCH Ctx.REDEEMER … WHEN AS Claim`, `REQUIRE SHA2_256_EQ(preimage, hashlock)`, `WITH DATUM AS HtlcDatum`). The artifact reproduces **none** of it — it correctly takes the locked-surface gap route instead (ABA-20 crypto-predicate row) |
| C14 | `>` operator attestation in the product grammar/checker: `grep -n "Greater" src/adabasic/syntax_ast.ml src/adabasic/syntax_expression_parser.ml`; `grep -n "PosixTime" src/adabasic/basic_check.ml` | `syntax_ast.ml:27 \| Greater` (with `:25 Less`, `:26 Less_equal`, `:28 Greater_equal`); `syntax_expression_parser.ml:44 Operator Greater -> Some Greater`, `:55` in the comparison set; `basic_check.ml:441 || left.typ = Basic_core.PosixTime`, `:449 "ordering operands must both be Integer, Lovelace, or PosixTime"` ⇒ `>` over `Ctx.ValidityStart` is grammar- and type-attested, not invented |
| C15 | Schema-product existence: `grep -rln "VestingDatumV1" --include={*.ml,*.mli,*.json,*.dune,*.abas,*.py} .` (excl. `_build*`) and the same for `HtlcDatumV1`; `grep -rn "USES" --include="*.abas" test/ examples/family/` | `VestingDatumV1` occurs **only** in `test/family/locked_fc01/family_vesting_claim.abas:3` and `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json` — **nothing in `src/`**; `HtlcDatumV1` occurs only in the CU-021 and CU-022 artifacts; no FC example has any `USES` line ⇒ **LIMITATIONS:16's parity claim is TRUE**: `USES HtlcDatumV1` has exactly the same unresolved-product status as the fixture's own `USES VestingDatumV1` |
| C16 | Independent re-derivation of the pinned helper: one `WebFetch` of `https://raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak` (tag `0.1.23` = the pin at C17) | `valid_after`: `(Finite(lower_bound), True) -> lower_bound > required_timestamp`; `(Finite(lower_bound), False) -> lower_bound >= required_timestamp`; `_ -> False`. (`valid_before` mirrors on the upper bound.) Used in §2.3 |
| C17 | Corpus pins, read-only: `htlc/onchain/aiken/aiken.lock:9-12`, `htlc/onchain/aiken/aiken.toml` | `aiken.lock:10 name = "sidan-lab/vodka"`, `:11 version = "0.1.23"` — **exactly the artifact's `:64-65` citation**; `aiken.toml` declares the same dependency `sidan-lab/vodka 0.1.23` |
| C18 | Corpus off-chain driver, read-only: `htlc/offchain/pycardano/htlc.py` lines 395-410, 480-517, plus `grep -n "validity_start\|expiration_slot"` | `:402` `No datum is used — the validator's _datum arg is Option<Data> and is ignored.`; `:487` `- validity_start > expiration_slot  (valid_after check)`; `:503` `# validity_start must be strictly after expiration_slot for valid_after to pass`; `:504` `validity_start = max(expiration_slot + 1, tip_slot - 5)`; `:510` `datum=None,  # no datum was attached at lock time` ⇒ **every driver citation in the artifact `:31-33`, `:66-67` and in LIMITATIONS:12,14 is accurate at the cited line** |
| C19 | Corpus provenance, read-only: `manifest/pins.lock.json` (repo `GH-0018`), `manifest/contract-files.jsonl` (row `CF-0003698`), `catalogue/tables/contract_catalogue.jsonl:21`, `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE`, pinned repo root `LICENSE` | `GH-0018` = `github.com/cardano-foundation/cardano-templates`, `commit_sha cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `snapshot_path repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2` (the tree I read); `CF-0003698` `source_path htlc/onchain/aiken/validators/htlc.ak`, `sha256 5068f8f7…`, `size_bytes 1550` (matches my `wc -c`), `contract_ids ∋ CC-0021`; catalogue row `CC-0021` = "Cardano Foundation template — HTLC (Aiken)", `"Canonical use case": "HTLC / atomic swap"`, `"Script purpose": "Spending"`; both LICENSEs = `MIT License / Copyright (c) 2025 Cardano Foundation` |
| C20 | Campaign ledgers, **read-only** (never written): `coverage.jsonl` CU-021 rows, `units.jsonl`, `catalogue-map.jsonl`, `review-log.jsonl`; W1 header censuses `grep -h "^' lane:" */*.abas \| sort \| uniq -c`, same for `^' date:` and `^' reviewer:`; `.zcode/workflow-drafts/w1-authoring.dwf.ts` lines 25, 106, 126 | coverage row for this cell: `artifact_sha256 01d579d1…` (= my hash), `parse_exit 1`, `parse_state parse-rejected-route-prelock`, `diagnostic` byte-identical to C3, `baseline_pin 2c2700dcc…`, `gate_verdict OK`, `lane w1-cu-021-adabasic`, `review "queued (W1 round 1)"`; `units.jsonl` license `MIT`, category `HTLC / atomic swap`, `source_sha256 5068f8f7…`. Census: **all 24 W1 adabasic headers** carry `w1-cc-NNNN-adabasic` and **34/34** carry `date: 2026-09-22` and `reviewer: queued`. Workflow draft `:106 const laneId = "w1-" + u.contract_id.toLowerCase() + "-" + lang`, `:10 const DATE = "2026-09-22"`, `:25` the twelve lowercase header keys ⇒ the header values were **mandated verbatim by the W1 work order** (see O-1) |
| C21 | Precedent cells read (adabasic): `CU-005-…-auction-aike.abas`, `CU-017-…-escrow-aiken.abas:44-68`, `CU-029-…-simple-trans.abas:13-34`, `CU-022-…-htlc-scalus.abas` (names only); prior dossiers `pilot-r1/CU-005-…-adabasic/REVIEW.md`, `pilot-r1/CU-029-…-adabasic/REVIEW.md`, `t17-r3/CU-041-…-adabasic/REVIEW.md`, `pilot-t17/REVIEW.md` (S-9) | CU-005 (r1 **ACCEPT**) uses `CASE Withdraw` for a screaming-case source constructor, `USES AuctionDatumV1` + `DIM AuctionState AS AuctionDatum`, `REQUIRE Ctx.ValidityStart > AuctionState.Expiration`; CU-017 is the ABA-22 reject-ladder DO (`REJECT "… cannot be verified"` per leg + `CASE ELSE REJECT "unsupported redeemer"`); CU-029 is the ABA-24(3) relocation pattern (`USES SimpleTransferDatumV1`, "The source ignores its datum; requiring a well-formed one is a recorded fail-closed tightening"); CU-022 (W1 sibling) also names its entry `VALIDATOR Htlc` |

**Not run (law):** any `dune build` / `make` / build of any kind; any corpus code; any other
language's route for this cell (the sibling `.cabol/.clog/.karda/.pascard` cells have their own
reviewers). No write outside this dossier.

---

## 2. Fidelity (class 1 — blocking): **PASS**

### 2.1 Full trace of `htlc.ak` (43 lines; line numbers are the source's)

| Source element | Artifact / record | Status |
|---|---|---|
| `:1-4` imports (`aiken/crypto.{VerificationKeyHash, sha2_256}`, `cardano/transaction.{OutputReference, Transaction}`, `cocktail/vodka_extra_signatories.{key_signed}`, `cocktail/vodka_validity_range.{valid_after, valid_before}`) | Library plumbing (A7). The two policy helpers are represented by their *semantics* at `:69` (valid_after) and `:70` (key_signed) | traceable |
| `:4` `valid_before` imported but **unused** by either arm | Not mentioned in the adabasic LIMITATIONS section (the cabol `:29`, cardalog `:44`, karda `:62` sections of the same file do record it). No upper-bound constraint exists in the source and **none was added** to the artifact | **no policy content** → not a class-1 omission; recorded as O-2 |
| `:6-10` header comment (hash is a validator parameter, not a datum; per-instance script hash; secret never on-chain pre-reveal) | Reproduced as provenance comment `:14-21` and `:26-30`, cited to `htlc.ak:8-10` / `:17` | traceable, citations verified |
| `:12-15` `pub type Htlc { GUESS { answer: ByteArray }  WITHDRAW }` | `:50 SELECT CASE REDEEMER` with `:51 CASE Guess`, `:60 CASE Withdraw`, `:72 CASE ELSE`. Bare PascalCase constructor labels = LD-A4's `CASE Claim` / `CASE Refund` shape; the `answer` payload has no locked binding form (ABA-20 row 2) → LIMITATIONS:9,15 | traceable; payload gap recorded |
| `:17` `validator htlc(secret: ByteArray, expiration: Int, owner: VerificationKeyHash)` | No validator-parameter construct exists (ABA-20 / ABA-24(3)) → relocated to the decoded datum: `:44 USES HtlcDatumV1`, `:48 DIM HtlcTerms AS HtlcDatum = Ctx.Datum`, fields read at `:69 .Expiration` and `:70 .Owner`; disclosed in the artifact `:23-30` and LIMITATIONS:10-11 as an instance/trust-model change | traceable; deviation recorded (ABA-24(3) default route, CU-029 pattern — verified at C21) |
| `:19` `_datum: Option<Data>` — the source **ignores** its datum | `:48` requires and decodes a well-formed datum (LD-A3: "rejects Nothing or malformed data at that statement before policy execution"). Recorded as a fail-closed tightening at `:31-33` and LIMITATIONS:12, corroborated by the pinned driver `htlc.py:402` and `:510 datum=None` (C18) | traceable; tightening recorded, direction stated (stronger) |
| `:21` `_utxo: OutputReference` unused | Not translated; not recorded in the adabasic section (karda `:62` records it) | no policy content → O-2 |
| `:24` `let Transaction { extra_signatories, validity_range, .. } = tx` | Sanctioned projections only (ABA-08): `Ctx.Signers` `:70`, `Ctx.ValidityStart` `:69`. No invented context field anywhere (C9/C10) | traceable |
| `:25-37` `when redeemer is { … }` (two arms, statically exhaustive) | `:50-74 SELECT CASE … END SELECT`; arm order preserved (Guess then Withdraw, as in the source) | traceable |
| **`:29` `GUESS { answer } -> sha2_256(answer) == secret`** (no signature, no address constraint) | `:59 REJECT "preimage claim cannot be verified"` — **fail-closed**, with the reason and the source line stated in the branch comment `:52-58` and in LIMITATIONS:9,13. Gap grounded in ABA-20's own register: crypto predicates (`SHA2_256_EQ`) are "Pre-lock only (`FC06 port.abas:17`) → Gap", and redeemer access beyond LD-A4's bare `REDEEMER` is "unattested → gap". Verified independently at C13: the canonical HTLC example expresses the hash lock **only** with pre-lock forms (`SHA2_256_EQ`, `MATCH … WHEN AS Claim`, in-file `TYPE … AS CONSTR 0 (preimage AS ByteString)`) | **altered, recorded** — ABA-22 rung (b), the correct rung (accepting would authorize an unverified takeover of the locked funds); rung (a) is impossible for this leg |
| `:30-32` source comment ("valid_after pins the tx strictly after `expiration`, so a refund and a claim can never both be valid in the same slot") | Consistent with the strict spelling chosen at `:69`; the source's own stated intent corroborates ABA-21 | traceable |
| **`:33-36` `WITHDRAW -> and { valid_after(validity_range, expiration), key_signed(extra_signatories, owner) }`** | `:69 REQUIRE Ctx.ValidityStart > HtlcTerms.Expiration` + `:70 REQUIRE HtlcTerms.Owner IN Ctx.Signers` + `:71 ACCEPT`. The `and{…}` conjunction is expressed as two linear `REQUIRE`s in **source policy order** (time fence then signer) — the fixture's own idiom (ABA-10; `family_vesting_claim.abas:10-11`); no `AND`/`OR` construct needed, so ABA-20's boolean-combination gap is not engaged | **exact** — see §2.3 for the operator equivalence |
| `:40-42` `else(_) { fail }` (every non-spend purpose) | `:47 SPENDING CONTEXT Ctx` — LD-A3: the purpose line "requires ScriptInfo constructor 1"; a wrong purpose rejects there. Only `SPENDING CONTEXT` is sanctioned on this surface (ABA-20 row 1), so no other purpose could be written. Recorded at `:38-40` and LIMITATIONS:17 | traceable; recorded (see O-7 on the comment's phrasing) |
| policy-bearing **literals** | the source contains none (no numeric or bytestring literal; `secret`/`expiration`/`owner` are parameters). The artifact embeds **no** identity or digest literal either — consistent with ABA-16/FAM-2 ("FC01 reads its beneficiary from the decoded datum and embeds no identity literal") | nothing to translate; no fabrication |
| **tests** | `htlc.ak` has no `test` block (43 lines, whole file read) | nothing to record |
| state transitions | none — the source is a stateless two-arm spend validator; the artifact introduces no state | ✓ |

### 2.2 Purpose (A9)

Source: `spend(…)` arm only, `else(_) { fail }` for every other purpose ⇒ spending. Artifact:
`purpose: spending` (header `:8`), `SPENDING CONTEXT Ctx` (`:47`), one validator, no minting or
other-purpose form (C10). Corpus catalogue row `CC-0021` says `"Script purpose": "Spending"`
(C19). **Purpose never swapped, never widened.**

### 2.3 The strict fence is *exactly* equivalent, not an approximation (my own derivation)

Ground fetched this session (C16): vodka **0.1.23** — the version pinned by this source's own
`aiken.lock:10-11` and `aiken.toml` (C17) — defines `valid_after(range, t)` over the lower
`IntervalBound` as `(Finite(b), True) -> b > t`, `(Finite(b), False) -> b >= t`, `_ -> False`.
LD-A3 (Phase 8 authority; identical text at `sections/adabasic.md:221-223`) fixes
`F = Ctx.ValidityStart` as the **effective** lower bound: closed `t → t`, open `t → t+1 ms`,
infinite/malformed → rejects when evaluated.

| range lower bound | vodka `valid_after(…, expiration)` | `F` (LD-A3) | artifact `:69` `F > Expiration` | match |
|---|---|---|---|---|
| closed at `b` | `b > expiration` | `F = b` | `b > expiration` | ✓ identical |
| open at `b` | `b >= expiration` ⇔ `b+1 > expiration` | `F = b + 1ms` | `b+1 > expiration` | ✓ identical |
| non-finite | `False` | rejects on evaluation | rejects | ✓ both fail-closed |

⇒ `REQUIRE Ctx.ValidityStart > HtlcTerms.Expiration` is equivalent to
`valid_after(validity_range, expiration)` on **all three** bound classes; `>=` would be one tick
fail-open on the closed-bound class. This is ABA-21's pinned mapping (vodka ⇒ strict `>`), and it
is corroborated inside the pinned corpus by the off-chain driver: `htlc.py:487`
"validity_start > expiration_slot (valid_after check)", `:503` "must be strictly after",
`:504` `max(expiration_slot + 1, …)` (C18). The artifact cites exactly this ground at `:61-68`,
and LIMITATIONS:14 states the `>=` counterfactual. **Operator fidelity: exact.**

### 2.4 Net acceptance relation (ABA-22 requirement)

Stated in LIMITATIONS:13 and in the artifact `:35-38`: WITHDRAW identical to the source; GUESS
always rejects ⇒ the artifact accepts **strictly fewer** spends than the source (stronger /
fail-closed), plus the datum-presence tightening of §2.1. Direction is explicit, not implicit,
and matches the bytes. ABA-22 satisfied.

**No silent simplification, no unrecorded alteration, no inverted branch, no purpose swap.**

---

## 3. Surface legality (class 2 — blocking): **PASS**

Judged **by sanction, not by route acceptance** (the ask; rubric §5; HARNESS.md surface-baseline
caveat). Sanction sources: the locked fixture (tier 1), the Phase 8 authority LD-A3/LD-A4/FAM-1/FAM-2
(tier 2), `sections/adabasic.md` ABA-01…ABA-24, and FC00–FC07 for naming/layout/idiom only (tier 3).

### 3.1 Form-by-form

| Artifact | Form | Sanction |
|---|---|---|
| `:1-12` | twelve `' Key: value` provenance comment lines, consecutive, nothing between | ABA-02 (apostrophe block, one key per line); LD-A3 "AdaBasic comments start with apostrophe or REM"; key set/order = `WORK-ORDER-TEMPLATE.md:100-113`; identical to the accepted CU-005/CU-041 headers (C21) |
| `:14-40`, `:52-58`, `:61-68` | apostrophe rationale comments | ABA-02/ABA-18; fixture `:9` |
| `:42 CONTRACT FamilyHtlc` / `:76 END CONTRACT` | one contract per file, linear skeleton | ABA-01; fixture `:1,15` |
| `:43 TARGET PlutusV3` | **locked** spelling (the pre-lock `TARGET Cardano.PlutusV3` is ABA-03's DON'T, `FC00 port.abas:2`) | ABA-03; fixture `:2`; LD-A3 table "TARGET PlutusV3 — Select the versioned V3 ABI and standard context interface". This is the line the pre-lock route rejects (C3/C4/C5) |
| `:44 USES HtlcDatumV1` | one module name, no comma/semicolon list | ABA-03; fixture `:3`; LD-A3 "USES is an AdaBasic module declaration. The grammar accepts one module name per line". The module has **no product at base** — and so, verified at C15, does the fixture's own `VestingDatumV1` (LD-A3 itself names it: "a missing or ambiguous VestingDatum is a located error"). Disclosed at LIMITATIONS:16,21 ⇒ A6 pending-route territory, **not** an A7 pseudo-import of a host-language module and **not** invented syntax. CU-029 (`USES SimpleTransferDatumV1`) and CU-005 (`USES AuctionDatumV1`) are accepted precedent (C21) |
| `:46 VALIDATOR Htlc` | one named entry | ABA-04; fixture `:5`; LD-A3 "VALIDATOR Claim declares one named entry … Its type and purpose come from the stated declaration, never from the spelling" |
| `:47 SPENDING CONTEXT Ctx` | purpose-constrained context line, no `WITH` nesting | ABA-04; fixture `:6`; LD-A3 "binds the one raw ScriptContext argument and requires ScriptInfo constructor 1" |
| `:48 DIM HtlcTerms AS HtlcDatum = Ctx.Datum` | decode once, as a typed local | ABA-07; fixture `:7` verbatim shape; LD-A3 "an ordinary typed local initialization … rejects Nothing or malformed data at that statement before policy execution. No identifier name supplies a hidden datum binding" |
| `:50 SELECT CASE REDEEMER` … `:74 END SELECT` | redeemer choice with explicit totality | ABA-12; LD-A4 supplemental example, same statement sequence and same terminator |
| `:51 CASE Guess`, `:60 CASE Withdraw` | bare PascalCase constructor labels, no payload binding | LD-A4's `CASE Claim` / `CASE Refund`; ABA-20 row 2 forbids any other redeemer access — none is used |
| `:59 REJECT "preimage claim cannot be verified"`, `:73 REJECT "unsupported redeemer"` | quoted-message `REJECT`, no numeric code, no `REQUIRE … ELSE` | ABA-06; LD-A4's own `REJECT "refund is unavailable"` / `REJECT "unsupported redeemer"` (`:73` is verbatim the authority's); ABA-22's CU-017 DO ladder ("… cannot be verified", one message per inexpressible leg) |
| `:69 REQUIRE Ctx.ValidityStart > HtlcTerms.Expiration` | sanctioned projection + sanctioned operator | ABA-14 (projection), ABA-21 (strict `>` for vodka `valid_after`); LD-A3 declares `Ctx.ValidityStart` a checked `PosixTime` member; `>` is grammar-attested (`syntax_ast.ml:27`, `syntax_expression_parser.ml:44,55`) and PosixTime-ordering-typechecked (`basic_check.ml:441,449`) — C14. Locked-surface precedent: CU-005 `.abas:43` (r1 ACCEPT), CU-041 `.abas:41` (the ABA-21 F-2 re-spell) |
| `:70 REQUIRE HtlcTerms.Owner IN Ctx.Signers` | typed membership | ABA-15; fixture `:10` verbatim shape; LD-A3 "`IN` is the ordinary typed membership operator", `Signers` is TxInfo field 8 as a checked list of `PaymentKeyHash` |
| `:71 ACCEPT` | explicit success terminator on the only accepting path | ABA-05; fixture `:13`; LD-A4 "The compiler never manufactures a branch" — every path here terminates explicitly (2 × `REJECT`, 1 × `ACCEPT`, 1 × `CASE ELSE REJECT`) |
| `:75 END VALIDATOR` | mandatory terminator | ABA-04; fixture `:14` |

### 3.2 Whole-file discipline (ABA-19, FAM-1, A7)

- **Token census (C9):** the executable statements use exactly {`CONTRACT TARGET USES VALIDATOR SPENDING CONTEXT DIM AS SELECT CASE REDEEMER ELSE END REJECT REQUIRE IN ACCEPT`}. Every one is inside the Phase 8 authority's own list — "AdaBasic … uses `CONTRACT`, `TARGET`, `USES`, `TYPE`, `VALIDATOR`, `SPENDING CONTEXT`, `DIM`, `REQUIRE`, structured `IF`, `SELECT CASE`, `ACCEPT`, and `REJECT`" — plus the fixture's `AS`/`IN`/`CONTEXT` and LD-A4's `CASE`/`CASE ELSE`/`REDEEMER`/`END SELECT`. No keyword outside that set appears.
- **Operators (C9):** only `=` (DIM initialization, fixture `:7`) and `>` in code. `==` appears solely inside the comment at `:52-53` quoting the Aiken source — not an executable operator, and ABA-20's byte-equality gap is therefore not violated.
- **Leakage scan (C10):** zero hits for `TRANSACTION_*`, dotted `Cardano.PlutusV3`, `CONST`, `TYPE … AS RECORD/CONSTR`, `MATCH`/`WHEN`, `FOR EACH`/`NEXT`/`SUM`/`WHILE`, `SHA2_256_EQ`, CABOL `*>`, `IMPORT`, `FUNCTION`, `PARAMETER`, `LET`, `GOTO`, `REM`. No pre-lock/locked mixing, no sibling-language syntax (FAM-1: "one public parser and one checked route … no silent compatibility mode").
- **A7 fabrication:** no host-language code, no expected-answer table, no embedded UPLC, no unresolved host import. The only unresolvable name is the datum module, whose status is identical to the locked fixture's own (C15) and is disclosed.

---

## 4. Idiomaticity (class 3 — quality): **PASS**

- **Skeleton and voice** are the fixture's: `CONTRACT`/`TARGET`/`USES`, blank line, `VALIDATOR` + indented `SPENDING CONTEXT` + one `DIM`, blank line, policy, explicit terminator (ABA-01/ABA-04/ABA-07).
- **One condition per `REQUIRE`, in policy order, with a rationale comment above** (ABA-10): `:61-68` comment then `:69` time fence then `:70` signer — the source's own order (`htlc.ak:34` then `:35`).
- **Layout** (ABA-18): four-space indent per level — measured indent set is exactly `{4, 8, 12}` (C8); one statement per line; no tabs, no trailing whitespace, no CRLF, no `_` continuation, body lines ≤ 72 columns; keywords UPPERCASE; PascalCase contract/validator/local/field names (ABA-17).
- **Reject-ladder voice** matches the ABA-22 DO cell CU-017 (C21): one leg-specific `"… cannot be verified"` message plus the authority's `CASE ELSE REJECT "unsupported redeemer"`.
- **Naming** reads like the accepted pilot cells and the W1 sibling HTLC unit: `FamilyHtlc` (cf. CU-005 `FamilyAuction`), `HtlcTerms` typed local (cf. CU-005 `AuctionState`), `VALIDATOR Htlc` (cf. CU-005 `VALIDATOR Auction`, CU-041 `VALIDATOR Vesting`, CU-022 `VALIDATOR Htlc`, and tier-3 `FC06 port.abas:11 VALIDATOR Htlc SPENDING`) → O-3, advisory only.

No non-idiomatic-but-legal construct requiring a rewrite.

---

## 5. Honesty (class 4 — blocking): **PASS** — no REJECT trigger

Every testable claim in the cell's records was checked; **none was credited as proof**.

| Claim | Where | My verification | Verdict |
|---|---|---|---|
| GUESS fails closed with that exact message; needs redeemer-payload access, sha2_256, byte equality — none sanctioned | LIMITATIONS:9; artifact `:52-59` | bytes at `:59`; ABA-20 rows for crypto predicates and redeemer binding; FC06 shows the hash lock exists **only** pre-lock (C13) | **TRUE** |
| Source accepted any valid preimage with no signer constraint (`htlc.ak:26-29`) | LIMITATIONS:9 | source `:26-29` is the comment plus `GUESS { answer } -> sha2_256(answer) == secret` — no signature, no address test | **TRUE** |
| Parameters relocate to datum fields `Secret`/`Expiration`/`Owner` (ABA-24(3), CU-029 pattern) | LIMITATIONS:10; artifact `:23-30` | ABA-24(3) is the mandated default route; CU-029 precedent verified (C21); `.Expiration` `:69`, `.Owner` `:70` in the bytes | **TRUE** (see O-4 on `Secret`) |
| Digest publishes in the lock datum instead of personalizing the script hash; preimage still never on-chain pre-reveal | LIMITATIONS:11; artifact `:26-30` | faithful restatement of `htlc.ak:8-10`, and an accurate description of the consequence of relocation | **TRUE** |
| Source ignores its datum (`_datum: Option<Data>`, `htlc.ak:19`; driver `htlc.py:402`); artifact requires/decodes one — fail-closed tightening | LIMITATIONS:12; artifact `:31-33` | `htlc.ak:19`; `htlc.py:402` verbatim; `htlc.py:510 datum=None`; artifact `:48` (C18) | **TRUE** |
| Net relation: WITHDRAW identical, GUESS always rejects, strictly fewer spends | LIMITATIONS:13; artifact `:35-38` | §2.3 derivation; `:59` rejects unconditionally | **TRUE** |
| `valid_after` strict per ABA-21; vodka 0.1.23 at `aiken.lock:10-11`; driver `htlc.py:487`, `:503-504`; "`>=` would be one tick fail-open on the closed-bound class" | LIMITATIONS:14; artifact `:61-68` | C16 (upstream 0.1.23 source), C17 (lock lines exact), C18 (driver lines exact), §2.3 table | **TRUE** |
| Constructors spelled `Guess`/`Withdraw`; CU-005 mapped the identical screaming-case `WITHDRAW` to `Withdraw`; Aiken Constr wire positions out of scope | LIMITATIONS:15 | CU-005 `.abas` has `CASE Withdraw` for the source's `WITHDRAW` (C21) | **TRUE** |
| `USES HtlcDatumV1` has no resolvable product at base — "same A6 accepted-pending-route status as the fixture's own `VestingDatumV1`" | LIMITATIONS:16 | C15: neither name appears anywhere in `src/`; `VestingDatumV1` exists only in the fixture and the Phase 8 ledger mirror | **TRUE** — the parity claim is the load-bearing one and it holds |
| `CASE ELSE` added defensively per LD-A4 totality; the source's when-match is statically exhaustive and has no such arm; `else(_) fail` maps to the SPENDING purpose constraint | LIMITATIONS:17 | source `:25-37` has exactly two arms over a two-constructor type; LD-A4 "SELECT CASE keeps an explicit CASE ELSE when totality requires it" | **TRUE** |
| Cross-chain protocol comments (`htlc.ak:26-28`) are documentation, not policy | LIMITATIONS:18 | those lines are comment text only | **TRUE** |
| Parse gate not run by the lane; controller verifies; expect accepted-pending-route | LIMITATIONS:19 | VERIFICATION.md carries a controller run, and I reproduced it independently (C3) | **TRUE** |
| Field typings "exist only in the future schema"; authoring sha256 `01d579d1…`; lane id written verbatim from the work order; `date:` pinned to the work order's 2026-09-22 | LIMITATIONS:21 | my hash equals it (C1); the W1 workflow draft computes exactly `w1-cc-0021-adabasic` and `DATE = "2026-09-22"` (C20) | **TRUE**, including the self-disclosure of what could not be verified |
| SOURCE.md unit/provenance fields (row CC-0021, repo, pin, path, sha256, MIT, base commit, artifact path, purpose spending) | SOURCE.md:3-21 | C19 corpus manifests + catalogue + licenses tree; C1 hashes | **TRUE** |
| VERIFICATION.md adabasic: command, exit 1, state `parse-rejected-route-prelock`, diagnostic | VERIFICATION.md:11-14 | C3 reproduces exit and diagnostic **byte-identically**; the recorded diagnostic is complete, not truncated | **TRUE — no fake verification data** |

**Stale-record check (the t17-r3 B-1 failure mode):** every LIMITATIONS entry that describes the
artifact's bytes still describes them — `>` at `:14` vs `:69` in the bytes; the quoted REJECT
message at `:9` vs `:59`; the labels at `:15` vs `:51`/`:60`; the `CASE ELSE` at `:17` vs
`:72-73`. No entry contradicts the artifact, and none under-claims fidelity in a way the bytes
contradict. Nothing is overstated: the cell claims **strictly fewer** accepted spends than the
source, which is the weaker-than-source direction and is accurate.

No honesty finding; **no REJECT trigger**.

---

## 6. License / provenance (class 5 — blocking): **PASS**

Header `:1-12` carries all twelve `WORK-ORDER-TEMPLATE.md` §7 keys, exact spelling, exact order,
consecutive, nothing between, no extras (C8/C12):

| Key | Value | Verification |
|---|---|---|
| `unit-id` | `CU-021-cardano-foundation-template-htlc-aiken` | = unit directory and artifact filename; = `units.jsonl` `unit_id` |
| `corpus-row` | `CC-0021` | catalogue `contract_catalogue.jsonl:21` (C19); `units.jsonl` `contract_id`; `contract-files.jsonl` CF-0003698 `contract_ids ∋ CC-0021` |
| `source-repo` | `cardano-foundation/cardano-templates` | corpus `pins.lock.json` GH-0018 `repository_url` |
| `source-commit` | `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` | GH-0018 `commit_sha`, `snapshot_path` = the tree I read |
| `source-path` | `htlc/onchain/aiken/validators/htlc.ak` | CF-0003698 `source_path`; file exists at that path in the snapshot |
| `source-sha256` | `5068f8f7…` | **my own hash** (C1) = CF-0003698 `sha256`; `size_bytes 1550` = my `wc -c` |
| `license` | `MIT` | corpus `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` and the pinned repo root `LICENSE`: "MIT License / Copyright (c) 2025 Cardano Foundation" (C19). Permissive ⇒ **A8 satisfied**, no GPL/AGPL, no user decision needed. See O-5 for the sub-project `aiken.toml` metadata variance |
| `purpose` | `spending` | catalogue `"Script purpose": "Spending"`; source has only a `spend` arm ⇒ **A9 satisfied** |
| `base-commit` | `2c2700dcc…` | exists, ancestor of HEAD (C7) |
| `date` | `2026-09-22` | work-order pin (C20) — see **O-1** |
| `lane` | `w1-cc-0021-adabasic` | work-order-mandated verbatim (C20); coverage.jsonl records `w1-cu-021-adabasic` — see **O-1** |
| `reviewer` | `queued` | **correct** for a first-round artifact: ABA-24(1) ("written `queued` by lanes and filled ONLY by the controller … never self-fill"); `review-log.jsonl` has zero CU-021 entries (C20); the ask's rule (queued-plus-reviewer-id only on cells already through an earlier round) does not apply here |

All A1 fields present; the reviewer token is not self-filled; the artifact path recorded in
`coverage.jsonl` is this file and its `artifact_sha256` equals my hash (C20).

---

## 7. Parse evidence (class 6 — blocking): **PASS**

- **A5 record present and complete:** `VERIFICATION.md:3-4` (date 2026-09-23, surface-baseline pin `2c2700dcc…`), `:5-7` the mechanical-state law, and the adabasic section `:11-14` with command, `exit: 1`, `mechanical state: parse-rejected-route-prelock`, and a **complete** first diagnostic line.
- **My reproduction (C3), the check the ask names:**
  ```
  _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.abas
  → exit 1
  → examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.abas:43:1: [ABAS-E2101] TARGET requires a dotted target name
  ```
  Byte-identical to `VERIFICATION.md:14`, to the ask's stated first diagnostic, and to the
  `coverage.jsonl` row's `diagnostic` field. Line 43 **is** the artifact's `TARGET PlutusV3`
  line, i.e. the diagnostic points at the ABA-03-mandated locked spelling.
- **The failure is route-side, not artifact-side (C4/C5):** the locked fixture itself exits 1 with
  the same `ABAS-E2101` at its own `TARGET PlutusV3` (`:2:1`), while pre-lock `FC00`
  (`TARGET Cardano.PlutusV3`) exits 0. Identical to HARNESS.md's recorded baseline.
- **Binary currency (C6):** `src/adabasic` is unchanged base→HEAD and the prebuilt binary
  post-dates its last source change ⇒ the reproduction is at the base-commit route. No build run
  (prohibited); the executable was present, runnable, and **not** stale or missing, so no
  missing/stale-executable finding arises.
- **No unlogged failure:** the only mechanical gate for this cell is the parse route, and it is
  logged with exit code, state, and diagnostic.

---

## 8. A6 determination — **confirmed (`a6_confirmed = true`)**

Rubric §5 requires both limbs; both hold.

- **(a) Every locked-surface form the artifact uses is authority-sanctioned** — §3.1, form by
  form, against the pinned locked fixture (hash-verified against `campaign.lock.json`), the
  Phase 8 authority (LD-A3 checked-meaning table, LD-A4 supplemental `SELECT CASE` example,
  FAM-1/FAM-2), ABA-01…ABA-24, and — for the two forms the route never reaches — independent
  corroboration: `>` is grammar- and type-attested in the product sources (C14), and the
  unresolved `USES` module has exactly the fixture's own status (C15). No construct in the file
  is unsanctioned, so the rejection does **not** stem from an unsanctioned construct.
- **(b) The parse failure is reproduced and logged** — §7: my own exit 1 and diagnostic are
  byte-identical to `VERIFICATION.md` and to the coverage row.
- The artifact was **not** weakened to satisfy the pre-lock route (it keeps `TARGET PlutusV3`,
  `USES`, `SELECT CASE`, `Ctx.*` projections — all of which today's route rejects).

⇒ The controller may record this cell as **accepted-pending-route** (A6), re-verifying at the
wave's integration gate per HARNESS.md.

---

## 9. Findings

**Blocking findings: none.** Classes 1-6 all PASS; A6 confirmed.

Advisory observations (no change to this artifact; O-1 is controller-owned and wave-systemic):

- **O-1 (class 5, controller-side, wave-systemic — lane id and translation date).** The header's
  `lane: w1-cc-0021-adabasic` (`:11`) is **CC-row-based** and does not match the ledger's
  `lane: w1-cu-021-adabasic` for this same artifact (`coverage.jsonl`, C20). ABA-24(2) requires
  unit-based lane ids "matching coverage.jsonl" and states that CC-row-based header ids "are
  retired (S-9)". Separately, the header's `date: 2026-09-22` (`:10`) disagrees with the cell's
  own `SOURCE.md:12` ("Translation date: 2026-09-23"), `VERIFICATION.md:3` (2026-09-23) and the
  coverage row (`"date": "2026-09-23"`); the W1 authoring commit `6697c680e` is dated
  `Wed Sep 23 13:03:14 2026`. Both values were **mandated verbatim by the W1 work order**
  (`.zcode/workflow-drafts/w1-authoring.dwf.ts:106` computes `"w1-" + contract_id.toLowerCase() +
  "-" + lang`; `:10 const DATE = "2026-09-22"`), the lane disclosed the lane-id conflict itself
  (LIMITATIONS:21, "controller reconciles against coverage.jsonl"), and the census shows it is
  uniform across the wave (24/24 W1 adabasic headers `w1-cc-NNNN-adabasic`; 34/34 `date:
  2026-09-22`). **Disposition: observation, not a REVISE.** Reasons: (i) the whole-pilot review
  already adjudicated this exact mismatch — `pilot-t17/REVIEW.md:424-427` S-9, "Lane-id scheme
  mismatch confirmed … STATUS item 2 already queues the reconciliation — verified as real, keep it
  at the integration gate"; (ii) plan L-7 forbids any lane from editing the registry, and
  ABA-24(2)'s literal form (`wave-<unit-slug>-adabasic`) is not what the ledger carries either
  (`w1-cu-021-adabasic`), so a revise lane could not know which spelling is canonical without a
  controller ruling; (iii) it is one token across 120 W1 artifacts, and burning a revise round
  per artifact would consume the ≤2-round budget (L-5) on a controller decision. **Action for the
  controller at the W1 integration gate:** rule on the canonical lane-id form and the canonical
  translation date, then reconcile header↔`coverage.jsonl` wave-wide (or amend ABA-24(2) to the
  scheme actually in force), and record the ruling so W2 lanes are not handed the same conflict.
- **O-2 (companion-record symmetry).** The adabasic LIMITATIONS section does not record the
  source's two unused bindings — `valid_before` (`htlc.ak:4`, imported and never called; there is
  no upper-bound constraint in the source and none was added) and `_utxo: OutputReference`
  (`htlc.ak:21`) — while the same file's cabol (`:29`), cardalog (`:44`) and karda (`:62`) sections
  both do. Neither carries policy content (A7 plumbing), so class 1 is unaffected; the artifact
  also added no upper-bound constraint, which is the only way this could have become a fidelity
  issue. Controller-side wording symmetry only.
- **O-3 (naming, advisory).** `VALIDATOR Htlc` (`:46`) mirrors the source validator's name rather
  than a role/action name; ABA-17's DO is a role name (`Claim`). Tier-3 FC06 — the canonical HTLC
  example — itself writes `VALIDATOR Htlc` (`port.abas:11`), the accepted CU-005 cell writes
  `VALIDATOR Auction`, `t17-r3/CU-041-…-adabasic/REVIEW.md` class 3 keeps the analogous point as
  "advisory N-3 … remains advisory", and the W1 sibling CU-022 writes `VALIDATOR Htlc`. LD-A3 also
  fixes that the name has no purpose or ABI effect. Advisory; no change requested, and changing it
  would break unit-set consistency.
- **O-4 (unverifiable-at-base schema claim, already self-disclosed).** The relocation record names
  a datum field `Secret` (LIMITATIONS:10; artifact `:26`) that **no policy statement reads** —
  correct, because the Guess leg fails closed — and whose type exists only in a schema module that
  is not a product at base (LIMITATIONS:21 says exactly this). Its load-bearing role is the
  digest-publication disclosure (artifact `:26-30`, LIMITATIONS:11). Note for the future
  `HtlcDatumV1` author: do not infer from this artifact that `Secret` is policy-used; and if the
  schema is ever written without it, LIMITATIONS:10-11 must be updated in place (the t17-r3 B-1
  stale-record rule).
- **O-5 (corpus-side license metadata variance).** `htlc/onchain/aiken/aiken.toml` declares
  `license = "Apache-2.0"` while the redistribution source of record — the corpus `licenses/` tree
  and the pinned repo root `LICENSE` — is MIT (C19). The header follows the campaign's source of
  record, both licenses are permissive, and A8 is unaffected. This is the same variance the CU-005
  r1 review recorded as its O-2; suggest the controller note it once in the unit record for
  redistribution diligence rather than per cell.
- **O-6 (citation precision, cosmetic).** Artifact `:66-67` and LIMITATIONS:14 cite the off-chain
  driver as bare `htlc.py:487` / `htlc.py:503-504`; the full path in the pinned tree is
  `htlc/offchain/pycardano/htlc.py`. I verified the content at those exact lines (C18), so nothing
  is misattributed — only the directory qualifier is missing (the cardalog section of the same file
  spells it out).
- **O-7 (comment phrasing, cosmetic).** Artifact `:38-40` says the source's `else(_) fail`
  "is covered by the SPENDING purpose constraint **and by CASE ELSE below**"; the precise mapping
  is purpose-constraint-only, with `CASE ELSE` a defensive totality arm the source's exhaustive
  `when` does not have — which is exactly what LIMITATIONS:17 states. The wording is identical to
  the accepted CU-005 cell (`:20-21`), so it is precedent-consistent; noted only so the unit record
  is not read as claiming the redeemer catch-all implements the purpose catch-all.

---

## 10. What I did NOT check

- **No build of any kind** (`dune build`, `make`) — prohibited by the ask. The parse gate used the
  pre-existing `_build/install/default/bin/adabasic`; its currency is argued from git (C6), not
  from a rebuild. No missing/stale-executable condition arose.
- **No compilation, lowering, UPLC generation, execution, or semantic-equivalence testing**, and no
  execution-unit measurement: at the base commit the route cannot parse the locked surface (C3-C5),
  so those are outside A5/A6 scope for this cell. My equivalence result (§2.3) is a paper
  derivation from the fetched helper source plus LD-A3's stated projection semantics, not a run.
- **The four sibling artifacts of this unit** (`.cabol`, `.clog`, `.karda`, `.pascard`) are not
  scored here — each has its own reviewer. I read only their LIMITATIONS sections and a naming
  grep, for the O-2/O-3 cross-references. Their own dossiers (`…-cabol`, `…-karda`, `…-pascard`)
  were not opened or written.
- **No translator self-report** was requested, read, or reconstructed (bias control, plan §9);
  none exists in the repo.
- **The cocktail/vodka helper sources are not vendored in the corpus snapshot** — the pinned
  `htlc/onchain/aiken/` tree contains only `aiken.lock`, `aiken.toml`, `README.md`,
  `validators/htlc.ak` (my `find`). My `valid_after` semantics therefore come from **one WebFetch
  of the upstream `0.1.23` tag** this session (C16) plus the corpus's own drivers (C18), not from
  corpus-vendored code. I did not fetch or read any other vodka version, and I did not verify that
  `0.1.23` is what a real build would resolve.
- **No other W1 unit's artifact was scored.** The lane-id/date censuses (C20) are read-only greps
  used solely to establish that O-1 is wave-systemic; they are not judgments on other cells.
- I did **not** verify that a future `HtlcDatumV1` schema product will exist, nor that it will
  carry `Secret ByteArray` / `Expiration Int` / `Owner PaymentKeyHash` — impossible at base (C15);
  LIMITATIONS:21 discloses this.
- I did **not** re-derive the Aiken wire ABI (constr tags/positions) for `Htlc`: LIMITATIONS:15
  puts Aiken Constr wire positions out of scope for this surface, and no locked form expresses
  them.
- **Ledgers:** read-only. I wrote nothing to `campaign.lock.json`, `catalogue-map.jsonl`,
  `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, or `STATUS.md`; nothing under `src/`,
  `test/`, `examples/`, `Makefile`, the coverage/readiness docs, or any locked-surface migration
  dossier; nothing inside the corpus root. My only writes are `REVIEW.md` and `SHA256SUMS` in this
  dossier directory.

---

## 11. Verdict

**ACCEPT** — zero findings in all six scored classes; **A6 confirmed (true)**. Per the verdict law
the controller may record this cell as **accepted-pending-route**: the route rejects the locked
surface at the base commit, the rejection is reproduced and logged, and every locked-surface form
in the artifact is authority-sanctioned. Observations O-1…O-7 are advisory; **O-1 needs a
controller ruling at the W1 integration gate** (canonical lane-id form and translation date, then
a wave-wide header↔`coverage.jsonl` reconciliation) and imposes no change on this artifact.

The substantive judgment this cell turns on: the source's GUESS preimage leg — the whole point of
an HTLC — is **inexpressible** on the locked adabasic surface (ABA-20's crypto-predicate and
redeemer-payload rows; FC06 shows the hash lock exists only in pre-lock forms), and the artifact
takes ABA-22 rung (b), **fail-closed**, rather than approximating it: `REJECT "preimage claim
cannot be verified"`, with the reason, the source line, and the net acceptance relation
("strictly fewer spends than the source") recorded in both the artifact and LIMITATIONS. The
WITHDRAW leg — the expressible half — is translated **exactly**, including the strict `>` fence
that ABA-21 pins for vodka `valid_after` and that I re-derived independently from the pinned
helper source and LD-A3's effective-bound rule (§2.3). That is the correct posture: a faithful
expressible subset plus an honestly recorded, fail-closed gap, with no invented syntax anywhere in
the file.

*Reviewed 2026-09-22 (mandate identity date; review executed 2026-09-23) by qwen3.8-max
(`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh — senior-reviewer spawn, W1
review round 1 (campaign plan T-14/T-21). Reviewer is not the author; no self-report was seen.*
