# VERDICT: ACCEPT — CU-040-cardano-foundation-template-vault-scalus × adabasic (W1 RE-REVIEW round 2, FINAL)

- reviewer: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session model),
  fresh context — **interim reviewer per the user's 2026-09-23 directive** while the qwen3.8-max quota is
  exhausted (resets 2026-10-04). Review-round label per the ask: W1-r2, date 2026-09-22 (campaign plan
  T-21/L-5, final revise round); checks executed and dossier written 2026-09-24.
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified this session:
  `git cat-file -t 2c2700dcc…` → `commit`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
  equal to `campaign.lock.json` `campaign_base_commit` (my python3 read)
- repo HEAD at review: `fccd5ef18` ("corpus-idiomatic: W1 revise round 1 (L-5) — 50 artifacts corrected
  per reviewer dossiers, gates re-run"), branch `integration/corpus-idiomatic-translation-20260917`;
  no branch switch, git read-only only
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.abas`
  sha256 `d650fe3982ce764bb0f70a05808c1a3aa78d14865b2bf4426bf91bb6e2631639` — **verified by my own
  `shasum -a 256`**, equal to the ask's pin and to `coverage.jsonl` `artifact_sha256`
- **a6_confirmed: true** (§5); recommended controller recording: **accepted-pending-route** (a6 true +
  the pre-lock route rejects with a reproduced, logged diagnostic)
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory
  (`reviews/w1-r2/CU-040-cardano-foundation-template-vault-scalus-adabasic/`, created with `mkdir -p`).
  No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md`) was modified — all read only. No `src/`, `test/`, `Makefile`,
  `examples/` (beyond reading), `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, or
  locked-surface-migration file was created, modified, or staged. The artifact and its unit companions
  were not modified. No corpus code was executed (corpus files read and hashed only). No `dune build` /
  `make` was run; the parse check used the pre-existing `_build/install/default/bin/adabasic` exactly as
  the ask prescribed.
- bias control: the translator's self-report was not requested, not reconstructed, and is not in the
  repo. `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were treated as controller-assembled claims to
  audit; **none was credited as proof** — every claim below was re-derived this session from the artifact
  bytes, the corpus source (read in full), the pinned library copies, the authorities, the locked
  fixture, or the ledgers. The round-1 dossier was used only to identify the correction to verify and
  the pinned pre-revision bytes; its conclusions were re-derived independently, not inherited.

## 0. Dossier provenance note (superseded stale draft)

This directory already contained a `REVIEW.md` + `SHA256SUMS` pair (mtimes 2026-09-24 00:07/00:09)
attributing itself to **qwen3.8-max** — i.e. written after the 2026-09-23 quota exhaustion and inside
the GLM-interim review window, which would misstate reviewer provenance (workspace law: "dossiers from
this window name GLM-5.3-Flash, not Qwen — never misstate reviewer provenance"). This ask assigns the
dossier to GLM-5.3-Flash; per the write-set law (only these two filenames in this directory) I
overwrote the stale pair with this dossier. For the record: the superseded draft's verdict was
**ACCEPT with a6_confirmed=true** — the same outcome I reached independently (all of my checks and the
verdict below were completed before I read that draft in full; its per-class evidence was not adopted).
I also verified two of its distinctive factual claims myself rather than crediting them: the
`w1-r1-CU-022-…-adabasic` review-log entry reads **ACCEPT, a6 true** (my grep), and the corpus's sole
non-`queued` reviewer header token is `CU-041…cabol:12` (my grep, §3.5).

## 1. Round-1 correction verification (the ask's FIRST duty) — APPLIED EXACTLY

Round-1 dossier (`reviews/w1-r1/CU-040-cardano-foundation-template-vault-scalus-adabasic/REVIEW.md`)
issued **REVISE** with exactly one blocking finding, **F-1**: the Deposit owe-comment traced
`VaultValidator.scala:94` as the new datum "carrying the **same Amount**", when :94 requires equality
with the **output's** lovelace (`require(newDatum.amount == value.getLovelace, VaultAmountChanged)`,
with `val value = out.value` at :88; :91 makes the output lovelace strictly greater than the spent
input's, and :92→:188-192 make the spent input equal the old Amount) — jointly unsatisfiable with the
owe-list's own neighboring items. §4 of that dossier prescribed a verbatim comment-only replacement of
`.abas:85-89`; §8 instructed a fresh revise lane, no other edit, no header/comment change.

Pre-revision bytes recovered read-only from git and hash-matched to the round-1 pin:

```
$ git show f7948f224:examples/corpus-idiomatic/…/CU-040-…-vault-scalus.abas | shasum -a 256
65534e43904544fc2dd176b3f2d4eb6ae3b3cada62aadfe18211835e0f89420e  -
$ git show 9b33b9e12:examples/corpus-idiomatic/…/CU-040-…-vault-scalus.abas | shasum -a 256
65534e43904544fc2dd176b3f2d4eb6ae3b3cada62aadfe18211835e0f89420e  -
```

(both the verdict-integration and the dossier commit carry identical bytes == the round-1 pin
`65534e43…`, reported in the round-1 REVIEW.md:12). Full-file diff against the revised artifact:

```
$ diff /tmp/cu040-r1.abas examples/corpus-idiomatic/…/CU-040-…-vault-scalus.abas
87,89c87,90
<             ' carrying the same Amount, WaitTime,
<             ' FinalizationDeadline and Status (:93-102 — a deposit
<             ' must not flip the withdrawal state machine). No
---
>             ' carrying Amount equal to the output lovelace (:94)
>             ' and the same WaitTime, FinalizationDeadline and
>             ' Status (:95-102 — a deposit must not flip the
>             ' withdrawal state machine). No
```

**One hunk; nothing else changed.** Line-by-line against the round-1 prescription: lines 85-86
(unchanged context) and the three corrected lines are verbatim; the prescription's last line
`' withdrawal state machine).` appears as `' withdrawal state machine). No` — the trailing `No` is the
first word of the *following, uncorrected* sentence (`:91 ' signature or time leg exists to anchor…`)
that already sat at the end of old line 89; a literal byte-paste would have deleted it and broken a
sentence the correction did not target. Retaining it applies the prescription without an extra edit
(round-1 §4: "No other edit is authorized"). Net effect: +1 line (152 → 153), all lines ≤72 columns
(my `awk`: only `:6`, the 81-char source-sha256 header line, exceeds 72), 12-space comment indent
preserved (`cat -A` check), em dash unchanged in kind.

**Correctness of the applied text against the source I re-read in full** (257 lines,
`95e48a9f…` == the ask's pin): `:94 require(newDatum.amount == value.getLovelace, VaultAmountChanged)`
with `:88 val value = out.value` is equality with the **output's** lovelace; with `:91`
(`value.getLovelace > ownInput.resolved.value.getLovelace`) and `:92`→`:188-192`
(`datum.amount == ownInput…getLovelace`) the new Amount is **strictly greater** than the old — the
corrected comment is exact and now consistent with its own neighbors ("lovelace strictly increased
(:91)", "the spent input equal to Amount (:92, :188-192)"). The remaining preservation cites are exact:
WaitTime `:95`, FinalizationDeadline `:96-99`, Status `:100-102` (whose :100-101 source comment is the
em-dash clause's paraphrase). The cite `:93-102` was correctly narrowed to `(:94)` + `(:95-102)`.

All mechanical consequences round 1 predicted hold: the edit sits after line 67, so the first parse
diagnostic is byte-identical (§3.6); mechanical state unchanged (`parse-rejected-route-prelock`);
**no LIMITATIONS change required** — my `git diff f7948f224 HEAD -- …/LIMITATIONS.md` shows the
`## adabasic` section untouched (the diff rewrites only the cabol/cardalog/karda/pascard sections —
other lanes' revise scope), and no "same Amount" residue exists anywhere in the unit docs. `SOURCE.md`
is unchanged (sha `03ff3ea9…`; the diff touches it nowhere — its cabol/pascard prose lives in
LIMITATIONS, and SOURCE.md itself was not modified by the revise lanes).

## 2. Class scores

| # | Class | Score | Basis |
|---|---|---|---|
| 1 | Fidelity (blocking) | **PASS** | F-1 applied and the corrected trace is exact against the full source re-read; every policy-bearing literal, branch, operator and state transition of `VaultValidator.spend`/four arms is either carried (DIM decode, purpose, `CASE ELSE` totality) or enumerated in an owe-comment with a line cite I verified (§3.1); no silent simplification; purpose not swapped; net acceptance relation stated |
| 2 | Surface legality (blocking) | **PASS** | 20/20 operational lines verbatim locked-fixture / LD-A3 checked-meaning table / LD-A4 supplemental example; zero pre-lock, invented, or sibling-language forms; the route rejection at `:67 TARGET PlutusV3` is the ABA-03-**mandated** locked spelling — evidence, not defect (§3.2) |
| 3 | Idiomaticity (quality) | **PASS** | ABA-22's sanctioned reject-all posture in the accepted CU-017 ladder shape; ABA-17 naming; ABA-18 layout; ABA-10 rationale comments; ABA-21 by-helper grounding landing on the strict `>` family; ABA-06 quoted messages; nothing non-idiomatic to cite (§3.3) |
| 4 | Honesty (blocking) | **PASS** | every testable SOURCE.md / adabasic-LIMITATIONS claim re-derived true this session; the single false statement round 1 found is gone and left no residue; "Not run" gate disclosure honest; verification data matches my own run byte-for-byte; no overstatement, no fabrication (§3.4) |
| 5 | License/provenance (blocking) | **PASS** | template §7's exact 12 keys in order (`.abas:1-12`); MIT verified in the pinned LICENSE; source sha == my own hash; base pin exists, is the campaign lock's pin, and is an ancestor of HEAD; `reviewer: queued` correct pre-ACCEPT (§3.5). Wave-wide header tokens (lane scheme, date) recorded as controller-owned carry-forwards, not cell defects (S-1/O-2, §4) |
| 6 | Parse evidence (blocking) | **PASS** | VERIFICATION.md adabasic section complete (command, exit 1, state `parse-rejected-route-prelock`, diagnostic); **reproduced byte-identically by my own run** of the ask's named command (§3.6); A6 → true |

Rubric §2: ACCEPT requires zero findings in all six classes — met. The items in §4 are systemic
controller-level convention notes (carried from round 1, expressly outside the revise lane's scope) and
non-blocking observations, none a demanded correction.

## 3. Per-class evidence

### 3.1 Fidelity (class 1) — PASS

Source read in full this session: `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vault/fullstack/VaultValidator.scala`
(257 lines, sha `95e48a9f8c63f2e09538e59eee4bb6e1b7faf3464dd3f5fd0987fe13da7994bc` == the ask's pin ==
artifact header `:6` == SOURCE.md:9 == `units.jsonl` `source_sha256`).

Purpose: the source overrides `spend` only (`:63-79`, `:66-79`) — the artifact declares
`SPENDING CONTEXT Ctx` (`.abas:71`): purpose preserved (A9), no swap. Datum `State` `:14-22`
(owner, recoveryKey, status, amount, waitTime, finalizationDeadline — field order traced in the
artifact header `:16-18`), redeemer `Action` `:25-29`, `Status` `:31-33`. The four `CASE` labels
(`Deposit`, `InitiateWithdrawal`, `FinalizeWithdrawal`, `Cancel`, `.abas:78/97/117/132`) match the
source constructor names exactly. No validator parameters (`:63-64` `@Compile object VaultValidator
extends Validator`; `spend`'s arguments are the fixed context tuple) — the artifact's ABA-24(3)
non-applicability note (`.abas:25-28`) is correct, and its CU-039 cross-reference is exact: pinned
`vault/onchain/aiken/validators/vault.ak:30` reads `validator vault(owner: VerificationKeyHash,
waitTime: Int)` (my grep).

Every owe-comment line cite resolved against my full source read — all exact:

- **Deposit** (`.abas:78-96`): arm `:81-103` ✓; exactly-one continuing vault output `:82-86`→`:197-202`
  (getVaultOutput: `scriptOutputs.size == BigInt(1)`) with inline-datum Owner/RecoveryKey preservation
  `:209-216` (requireSameOwner) ✓; output back to the vault's own address `:86`/`:194-195`
  (requireOutputToOwnAddress) ✓; ADA-only `:88-89` (`value.withoutLovelace.isZero`) ✓; lovelace
  strictly increased `:91` ✓; spent input == Amount `:92`/`:188-192` (requireEntireVaultIsSpent) ✓;
  **new datum Amount == output lovelace `:94` ✓ (the corrected line `.abas:87`)**; same
  WaitTime/FinalizationDeadline/Status `:95-102` ✓ — "a deposit must not flip the withdrawal state
  machine" paraphrases the source's own comment `:100-101`.
- **InitiateWithdrawal** (`.abas:97-116`): arm `:105-144` ✓; Status Idle `:106-109` ✓; owner signature
  `:112-115` with the `:113` `v1.PubKeyHash(datum.owner)` ByteString→PubKeyHash lift ✓ (the artifact
  documents `VaultState.Owner IN Ctx.Signers` in its boundary note, `.abas:31-33`, and the owe-list
  `:101-102`); one continuing output, same Owner/RecoveryKey `:117-124`/`:197-202` ✓; value conserved
  `:127-130` (the source's own `>=` with its "Value must be conserved" string) ✓; requestTime from the
  validity-range **upper** bound `:136` (`tx.validRange.to.finiteOrFail(NoFinalizationUpperBound)`) ✓;
  deadline = requestTime + waitTime `:137` ✓; new datum Pending + deadline equality `:139-143` ✓; and
  the source's own backdating rationale `:132-135` ✓ — the artifact's refusal to substitute the exposed
  lower bound `Ctx.ValidityStart` is correct (it would reintroduce exactly the attack `:132-135` rules
  out), corroborated by ABA-20's row "Full validity interval access | LD-A3 names it but fixes no
  spelling | Gap until spelled".
- **FinalizeWithdrawal** (`.abas:117-131`): arm `:146-161` ✓; Status Pending `:147` ✓; range entirely
  after FinalizationDeadline `:148` ✓; whole vault spent `:149-150`/`:188-192` ✓; nothing back to the
  vault `:152-153` (`scriptOutputs.size == BigInt(0)`) ✓; ≥1 owner output totalling ≥ Amount
  `:154-160` ✓. "The source arm has no signer check" (`.abas:127-129`) — verified: no `isSignedBy`
  occurs in `:146-161` (my read); the payout legs are the only owner binding, so the fail-closed
  rationale (deadline alone would let anyone drain post-deadline) is sound.
- **Cancel** (`.abas:132-145`): arm `:163-184` ✓; recovery-key signature `:167-170` with the `:168`
  lift ✓; Status Pending `:172` ✓; one continuing output, same Owner/RecoveryKey `:174-175`/`:209-216`
  ✓; Amount unchanged `:176-177` ✓; output lovelace == Amount `:178-181` ✓; new datum Idle `:182` ✓;
  WaitTime unchanged `:183` ✓.
- **Entry legs**: `:72 d.getOrFail(NoDatumExists).to[State]` — carried by `DIM VaultState AS State =
  Ctx.Datum` per LD-A3's checked meaning ("Nothing, a malformed datum, an unresolved type … rejects at
  the DIM statement"); traced at `.abas:53-54` and `:72-74`. `:73 redeemer.to[Action] match` totality →
  `CASE ELSE REJECT "unsupported redeemer"` (`.abas:146-150`); non-spend purposes reject at
  `SPENDING CONTEXT` (LD-A3).

No silent simplification: every leg the artifact does not spell is enumerated in an owe-comment or
LIMITATIONS. Posture (ABA-22): the expressible legs are exactly the two signature legs (`IN
Ctx.Signers`, ABA-15/LD-A3) and the Finalize deadline leg (`Ctx.ValidityStart > …`, ABA-14/ABA-21
strict family) — I found no sanctioned construct covering any other leg (no output/address/value
inspection, no output-datum decode, no iteration, no arithmetic, no enum equality in the fixture, the
LD-A3 checked-meaning table, LD-A4, or ABA-20's gap table), so reject-all is the sanctioned posture for
a wholly inexpressible policy, one quoted message per arm, with the fail-closed rationale sound per arm
(stolen owner key / recovery key / anyone-post-deadline / state-machine corruption). The net acceptance
relation is stated as ABA-22 requires — artifact `.abas:50-52` ("the artifact accepts no spends at
all … strictly stronger than the source") and LIMITATIONS adabasic bullet 2 ("strictly stronger").
Error strings: 29 `inline val`s at `:219-256` (my count of the block I read) ≈ LIMITATIONS' "~30",
collapsed to 5 `REJECT` messages — recorded.

Boundary groundings re-verified at the pinned scalus copy (`repositories/scalus3/scalus/ea3f939bdc3b`,
read-only): `isSignedBy` = `self.signatories.contains(pubKeyHash)` (v3 `Contexts.scala:1093-1094`) —
so the signature legs are exactly `IN Ctx.Signers`; `isEntirelyAfter` (v1 `Contexts.scala:253-260`):
inclusive `time < fromTime` (:256), exclusive `time <= fromTime` (:257), `case _ => false` (:259);
`finiteOrFail` (v1 `:141-145`). I re-derived the artifact's header claim (`.abas:35-40`) by hand:
`Ctx.ValidityStart > deadline` with LD-A3's semantics (closed bound `t` → `t`; open `t` → `t+1` ms) is
equivalent to the source in **every** bound class — closed: both accept ⟺ `deadline < b`; open: both
accept ⟺ `deadline ≤ b`; non-finite: source `case _ => false` vs LD-A3 "Infinite and malformed lower
bounds reject when the property is evaluated" — both reject. The header's "schema note" presentation
"Amount Lovelace" is alias-faithful (v3 `Contexts.scala:80 type Lovelace = BigInt`; source `:18
amount: BigInt`).

### 3.2 Surface legality (class 2) — PASS

Complete operational inventory (my run: `grep -nvE "^\s*'"`, blanks removed — **20 lines**, identical
to round 1's inventory shifted +1 after the inserted comment line):

```
66:CONTRACT FamilyVault            67:TARGET PlutusV3          68:USES StateV1
70:VALIDATOR Vault                 71:    SPENDING CONTEXT Ctx
75:    DIM VaultState AS State = Ctx.Datum
77:    SELECT CASE REDEEMER
78/97/117/132:        CASE Deposit|InitiateWithdrawal|FinalizeWithdrawal|Cancel
96/116/131/145/150:            REJECT "…"
146:        CASE ELSE
151:    END SELECT                 152:END VALIDATOR           153:END CONTRACT
```

Sanction per form (authorities re-read this session): `CONTRACT` / `TARGET PlutusV3` / `USES <Module>`
/ `VALIDATOR <Name>` / `SPENDING CONTEXT Ctx` / `DIM … AS … = Ctx.Datum` / `END VALIDATOR` /
`END CONTRACT` — locked fixture verbatim (`test/family/locked_fc01/family_vesting_claim.abas:1-3,5-7,14-15`;
sha `964b9604…` == the `sections/adabasic.md:9` pin, re-verified by my `shasum`) and the LD-A3
checked-meaning table (read from the ledger mirror `phase8-action-ledger.json` via python3 and
spot-checked in the HTML authority: `id="ld-a3"` present). `SELECT CASE REDEEMER / CASE <Name> / CASE
ELSE / END SELECT` and `REJECT "…"` — LD-A4 verbatim (acceptance_rule: "SELECT CASE REDEEMER CASE
Claim ACCEPT CASE Refund REJECT \"refund is unavailable\" CASE ELSE REJECT \"unsupported redeemer\"
END SELECT"; the HTML contains `REJECT "refund is unavailable"` — my grep). `State` as the type
exported by `USES StateV1` mirrors the fixture's `VestingDatum`/`VestingDatumV1` pattern (LD-A3:
"Resolve one module and its exported types").

Negative checks (all mine, all empty): no `REM`, no CABOL `*>` comment marker (grep → none); no
`ACCEPT`, `REQUIRE`, `IF`, `CONST`, `TYPE`, `FUNCTION`, `MATCH`, `WITH` statement anywhere (only `DIM`
at `:75`); no dotted `TARGET`; no `TRANSACTION_*` builtin; no `FOR EACH`/`SUM … INTO`/loop; no
`PARAMETER`; no `REQUIRE … ELSE`, no numeric `REJECT` code; no identity literal (ABA-16); no invented
`Ctx.*` field in an operational line — `Ctx.Signers`/`Ctx.ValidityStart` appear only inside apostrophe
comments, `Ctx.Datum` only in the fixture-sanctioned `DIM` (ABA-08); no embedded UPLC, no
pseudo-import (A7); no cross-language leakage (ABA-19: one surface throughout). Layout (ABA-18):
4/8/12-space indent per level, one statement per line, **0 tabs** (awk scan), single >72-column line is
`:6` at 81 chars — the campaign-uniform sha256 header line (round-1 precedent, accepted siblings).

Route behavior is not the legality test (ask §2): the rejection at `:67` targets the spelling ABA-03
**mandates** (`TARGET PlutusV3`; its DON'T is the pre-lock dotted `TARGET Cardano.PlutusV3`), so the
nonzero exit is evidence of locked-surface use, not a defect. Conversely nothing in the artifact is an
old-register form, so the clean-parse/old-register trap does not apply.

`USES StateV1` stand-in: `grep -rn "StateV1" src/` → no hits; `grep -rln "VestingDatumV1" src test
examples/family docs` → only the three `test/family/locked_fc01/` fixture files — even the fixture's
own module has no schema product at this base, so LIMITATIONS' "no schema products resolve at this
base" is true and `StateV1` stands exactly where the fixture's `VestingDatumV1` stands. Unresolved
names are a *checking* failure (LD-A3), unreachable here because the route rejects at parse. Honestly
disclosed in the artifact's schema note (`.abas:57-64`) and LIMITATIONS bullet 6, including the
deliberate distinctness from CU-039 — verified: `CU-039….abas:46 USES WithdrawDatumV1` (my grep).

### 3.3 Idiomaticity (class 3) — PASS

Reads as ABA-22's sanctioned reject-all posture in the accepted CU-017 exemplar shape (owe-comment
blocks; one `REJECT "… cannot be verified"` per arm; `CASE ELSE` → `REJECT "unsupported redeemer"`).
Rule-by-rule: ABA-17 naming — `CONTRACT Family<Unit><Phrase>` = `FamilyVault`, PascalCase validator
`Vault`, short `Ctx`, PascalCase typed local `VaultState`, PascalCase case labels matching the source
constructors, keywords UPPERCASE. ABA-18 — apostrophe comments, one statement per line, four-space
indent per level, no tabs. ABA-10 — rationale comments carrying the A2 trace with line cites where
intent is not obvious. ABA-12 — redeemer choice via `SELECT CASE … END SELECT` with explicit `CASE
ELSE`, not `MATCH/WHEN`. ABA-06 — one quoted message per `REJECT`, no numeric codes. ABA-21 — the
time-fence mapping is grounded *by helper* from the pinned library (`.abas:30-40`) rather than by
language default, and lands on the strict `>` family, consistent with ABA-21's principle and LD-A3's
semantics. ABA-22 — posture recorded with the net acceptance relation sentence in both the artifact and
LIMITATIONS. No non-idiomatic-but-legal construct requiring a rewrite suggestion; nothing to cite under
class 3.

### 3.4 Honesty (class 4) — PASS

Every testable claim in SOURCE.md and the adabasic LIMITATIONS section, re-derived by me this session
(the section is byte-identical to round 1's — my git diff — so the same claim set was re-audited, not
inherited):

| Claim | My verification this session |
|---|---|
| SOURCE.md: row CC-0040, repo, pin `cbc86fc5…`, path, sha `95e48a9f…`, MIT, base `2c2700dcc…`, purpose spending, "Provenance verified by lane: yes" | all match `units.jsonl`'s CU-040 row (python3 read) and my own `shasum -a 256` of the real corpus file; pinned `LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation"; `git cat-file -t 2c2700dcc…` → `commit` |
| "All four arms fail closed (REJECT)" | artifact bytes: 5 `REJECT` messages, zero `ACCEPT`/`REQUIRE` (inventory §3.2) |
| "Net acceptance relation: accepts no spends — strictly stronger than the source" | all four `CASE` arms + `CASE ELSE` terminate in `REJECT`; missing/malformed datum rejects at `DIM` (LD-A3); non-spend purposes reject at `SPENDING CONTEXT` (LD-A3) |
| Expressible legs "documented in owe-comments, not spelled" | `VaultState.Owner IN Ctx.Signers` (`.abas:101-102` comment), `VaultState.RecoveryKey IN Ctx.Signers` (`.abas:134-135` comment), `Ctx.ValidityStart > VaultState.FinalizationDeadline` (`.abas:124-126` comment) — comments only; no `REQUIRE` exists in the file |
| "a spelled REQUIRE could not lead to ACCEPT and would not change the net relation (CU-022 Reveal-arm precedent)" | trivially true (each arm ends in unconditional `REJECT`). The cited precedent is now an **accepted** cell: `review-log.jsonl` → `w1-r1-CU-022-cardano-foundation-template-htlc-scalus-adabasic` → **ACCEPT, a6 true** (my grep) — round-1's O-1 forward-reference concern is resolved |
| upper-bound gap + backdating rationale | source `:132-137` read in full; ABA-20 row "Full validity interval access … Gap until spelled" |
| `requestTime + waitTime` arithmetic has no spelling | no arithmetic construct in fixture/LD-A3 table/LD-A4/ABA-20's sanctioned set |
| Status comparisons have "no enum-equality or constructor-literal spelling (ABA-16/ABA-20)" | ABA-20 rows: in-file type declarations (`ENUM` …) pre-lock only → gap; constants/literal spellings → open decision (FAM-2) |
| ByteString→PubKeyHash at `:113`/`:168`; stand-in presents key hashes | source `:15-16` (`owner: ByteString`, `recoveryKey: ByteString`), `:113`/`:168` (`v1.PubKeyHash(...)`) read; arms REJECT regardless so no behavioral difference arises |
| "USES StateV1 … no schema products resolve at this base … distinct from CU-039's WithdrawDatumV1" | greps §3.2; `CU-039….abas:46` |
| "~30 inline error strings collapse to one REJECT message per arm plus owe-comments" | 29 `inline val`s at `:219-256`; 5 `REJECT` messages |
| "Not run: dune exec adabasic -- parse (lane forbids compiler runs …) — controller owns verification" | honest; consistent with the template's lane laws; VERIFICATION.md records the controller-run gate (regenerated `date: 2026-09-23` after the revise round) whose exit/diagnostic match my own run byte-for-byte |
| scalus groundings (`isSignedBy` v3:1093-1094; `isEntirelyAfter` v1:253-260 incl. `case _ => false`; `finiteOrFail` v1:141-145; pin `ea3f939bdc3b`) | all read at the cited lines in the corpus-pinned copy this session — exact |
| "`Ctx.ValidityStart > deadline` exact on both finite bound classes; both sides reject unbounded (LD-A3: closed t → t, open t → t+1 ms)" | re-derived by hand (§3.1): identical acceptance in all three bound classes |
| "The validator takes no parameters … CU-039 differs: bakes owner and waitTime into validator parameters" | `:63-64` no-parameter object; pinned `vault.ak:30` exact |
| schema note "Amount Lovelace" | v3 `Contexts.scala:80` `type Lovelace = BigInt` — alias-faithful |

No overstated fidelity claim, no missing limitation for a dropped leg, no fake verification data. The
single false statement round 1 identified (the `:94` "same Amount" trace) is removed by the applied
correction and left no residue (git diff + grep: the adabasic LIMITATIONS section is unchanged and
never contained it).

### 3.5 License/provenance (class 5) — PASS

`WORK-ORDER-TEMPLATE.md` §7 pins twelve keys, fixed order, consecutive, language comment prefix (`'`).
Artifact `.abas:1-12` matches key-for-key: `unit-id` (== units.jsonl `unit_id`), `corpus-row: CC-0040`
(== `contract_id`), `source-repo` / `source-commit` (== units pin), `source-path` (== units path),
`source-sha256` (== my own hash of the pinned corpus file), `license: MIT` (== units; pinned LICENSE
"MIT License / Copyright (c) 2025 Cardano Foundation" — A8 clean, no GPL/AGPL), `purpose: spending`
(the source's own purpose — `spend` override only — A9), `base-commit: 2c2700dcc…` (==
`campaign.lock.json` `campaign_base_commit`, my python3 read; exists; ancestor of HEAD), `date:
2026-09-22` (see O-2), `lane: w1-cc-0040-adabasic` (see S-1), `reviewer: queued`. SOURCE.md carries the
same provenance set.

`reviewer: queued` determination (the ask's class-5 sentence: "queued-plus-reviewer-id only on
artifacts already through an earlier review round — otherwise `queued` is correct"). Evidence: (a)
template §7 — the lane always writes the literal `reviewer: queued`; the field is filled by the
controller after senior review; (b) ABA-24(1) — "written `queued` by lanes and filled ONLY by the
controller, per A11/A12, after ACCEPT … never self-fill"; (c) my corpus census: every artifact header
in `examples/corpus-idiomatic/cardano-2026-08-29/` reads `queued` (34/34 of the apostrophe-prefixed
`.abas` headers; all other languages' headers likewise, modulo a fixed parenthetical "(a senior review
is pending…)") with exactly **one** exception — `CU-041…cabol:12 ' * reviewer:
qwen3.8-max/smoke-cu041-r2-review-qwen38-2026-09-22 (ACCEPT, a6 confirmed)'`, i.e. a controller fill
**after** that cell's ACCEPT. No "queued+<id>" pre-review marker exists anywhere: the plus-form is the
controller's acceptance-time fill, which has not happened for this cell (round 1 = REVISE; round 2 in
flight). (d) Round 1 §8 expressly forbade the revise lane to touch any header line — it did not. So
`queued` is the correct literal here; a controller-owned fill at acceptance is the expected follow-up
and is not mine to make.

### 3.6 Parse evidence (class 6) — PASS

VERIFICATION.md (regenerated after revise round 1; `date: 2026-09-23`) adabasic section, lines 9-14:
command `dune exec adabasic -- parse <artifact>` (executed via `_build/install/default/bin/adabasic`),
`exit: 1`, `mechanical state: parse-rejected-route-prelock`, diagnostic
`…CU-040….abas:67:1: [ABAS-E2101] TARGET requires a dotted target name` — exactly the state and first
diagnostic the ask expected. **My own run of the ask's named command** from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.abas:67:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to the ask's expected line, to VERIFICATION.md:14, and to `coverage.jsonl`'s
`diagnostic`; exit matches (`parse_exit: 1`); state matches (`parse_state:
parse-rejected-route-prelock`); coverage's `artifact_sha256` `d650fe39…` == my hash == the ask's pin;
coverage's `review` field reads "REVISE (W1 round 1) — corrections applied; round-2 re-review queued"
with `revision: w1-r1-revise (2026-09-23)` and `gate_verdict: OK`. Line 67 col 1 is `TARGET PlutusV3`
— the locked spelling ABA-03 mandates. The executable was present and ran (no missing/stale-binary
finding to record under the ask's contingency). A5 satisfied; failure reproduced and logged → A6
precondition (b) holds. The gate was re-run by the controller after the revision with an unchanged
result, exactly as round 1 §8 predicted.

## 4. Findings

**Blocking findings: none.** Round-1's only blocking finding (F-1) is applied exactly (§1); all six
classes pass (§2-3).

### S-1 (systemic, carried forward from round 1 — for the controller; NOT a cell correction)

Header `lane:` token scheme still conflicts across controller-owned sources: artifact `.abas:11`
`lane: w1-cc-0040-adabasic` (CC-row-based) vs `coverage.jsonl` for this cell `"lane":
"w1-cu-040-adabasic"` (unit-based) vs ABA-24(2) ("Lane ids are unit-based, `wave-<unit-slug>-adabasic`
… the pilot's CC-row-based … header ids are retired"). I verified the conflict myself this session (the
three values above); the wave is internally inconsistent and no cell can fix it alone. Round 1 §8
expressly instructed the revise lane not to touch the lane token (it did not), and already-ACCEPTED
cells carry the identical scheme (e.g. CU-022 `.abas:11 lane: w1-cc-0022-adabasic`, w1-r1 ACCEPT per
review-log). Spending the final revise round on a per-unit header edit that would desynchronize this
artifact from its wave siblings would be worse than recording it. Recommendation unchanged: the
controller reconciles wave-wide (ratify the W1 tokens in ABA-24(2), or re-token uniformly as one
controller pass).

### Non-blocking observations (no correction required, none demanded)

- **O-1 (resolved since round 1):** LIMITATIONS adabasic bullet 3's "CU-022 Reveal-arm precedent" was
  a forward reference in round 1; `review-log.jsonl` now records `w1-r1-CU-022-…-adabasic` → ACCEPT,
  a6 true (my grep), so the citation now points at an accepted cell. No action.
- **O-2 (carried, controller-level):** header `date: 2026-09-22` (`.abas:10`) vs SOURCE.md:12
  "Translation date: 2026-09-23" and coverage `date: 2026-09-23`. The token is the wave's ask-pinned
  round label; round 1 §8 forbade the revise lane to touch it (it did not). Whether a revised
  artifact's header date should move to the revision date is a wave-wide convention question for the
  controller; not a cell defect.
- **O-3 (scope):** the cabol/cardalog/karda/pascard artifacts and their LIMITATIONS/VERIFICATION
  sections changed in the revise round (my `git diff f7948f224 HEAD` on the unit directory touches only
  those languages' doc sections plus the sibling artifacts); they are other reviewers' scope. I read
  them only to confirm nothing in them alters adabasic claims (none does).
- **O-4 (process, recorded honestly):** I did not verify that the round-1 correction was applied by a
  *fresh* lane rather than the original author (L-5 process law) — lane identity is not recorded in the
  repo beyond the unchanged header token. The byte evidence shows the correction itself is exactly as
  prescribed; the process claim is the controller's integration record to make.

## 5. A6 determination — **a6_confirmed = true**

Per rubric §5 and the ask: (a) every locked-surface form the artifact uses is authority-sanctioned —
the complete 20-line operational inventory (§3.2) is verbatim locked fixture / LD-A3 checked-meaning
table / LD-A4 supplemental example, re-read this session in both the ledger mirror and the HTML
authority; the form the route rejects (`TARGET PlutusV3`, `.abas:67`) is the spelling ABA-03 and LD-A3
*mandate*; no unsanctioned construct appears anywhere in the file; (b) the parse failure is reproduced
by my own run (exit 1, byte-identical diagnostic, §3.6) and logged in VERIFICATION.md with the correct
mechanical state (`parse-rejected-route-prelock`). The rejection stems exclusively from locked-surface
usage against the pre-lock route — evidence, not defect. Recommended recording:
**accepted-pending-route**.

## 6. Checks run (this session, exact commands)

1. `shasum -a 256 <artifact>` → `d650fe39…` == the ask's pin; `grep -c ''` → 153 lines; trailing byte
   `0a` (xxd), same as round-1 bytes.
2. `shasum -a 256 <corpus source VaultValidator.scala>` → `95e48a9f…` == the ask's pin; then **full
   read** of all 257 lines.
3. Round-1 byte recovery + diff (the ask's FIRST duty): `git show f7948f224:<artifact> > /tmp/cu040-r1.abas`;
   `shasum -a 256 /tmp/cu040-r1.abas` → `65534e43…` == the round-1 pin; same for `git show 9b33b9e12:…`;
   `diff /tmp/cu040-r1.abas <artifact>` → single hunk `87,89c87,90` (§1); `grep -c ''` → 152 lines;
   `cat -A` on revised `:85-91` → 12-space indent, em dash, no stray whitespace.
4. **Parse gate (the ask's named check, run as named):**
   `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.abas`
   from `/Users/angerman/Projects/zw3rk/cabol` → exit **1**, diagnostic
   `….abas:67:1: [ABAS-E2101] TARGET requires a dotted target name` — byte-identical to the ask's
   expected line, VERIFICATION.md:14, and coverage.jsonl.
5. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git merge-base --is-ancestor
   2c2700dcc… HEAD` → true; `git rev-parse --short HEAD` → `fccd5ef18`.
6. Full reads: revised artifact (153 ln), SOURCE.md (46 ln), LIMITATIONS.md (100 ln), VERIFICATION.md
   (43 ln), round-1 REVIEW.md (424 ln) + its SHA256SUMS, `sections/adabasic.md` (413 ln),
   `REVIEW-RUBRIC.md` (81 ln), `WORK-ORDER-TEMPLATE.md` §7 header-key block, locked fixture, FC05
   `port.abas:23-27` (canonical `REJECT "unknown vault action"` form).
7. Authority reads: `phase8-action-ledger.json` LD-A3/LD-A4 `acceptance_rule` texts via python3 walk;
   `PHASE8-DESIGN-ACTIONS.html` — `grep -c 'id="ld-a3"'` → 1, `REJECT "refund is unavailable"` → 1,
   `TARGET PlutusV3` → 4 hits, `SELECT CASE REDEEMER` → 1.
8. Pinned-library re-verification (corpus root, read-only, never executed): `grep -n -A2 'def
   isSignedBy'` v3 `Contexts.scala` → :1093-1094 `signatories.contains`; `sed -n '250,262p'` v1 →
   isEntirelyAfter arms + `case _ => false`; `sed -n '139,146p'` v1 → finiteOrFail; `grep -n 'type
   Lovelace'` v3 → :80; `grep -n 'validator vault'` pinned `vault.ak` → :30; `head -3` pinned LICENSE
   → MIT.
9. Surface/capability greps: `grep -rn "StateV1" src/` → no hits; `grep -rln "VestingDatumV1" src test
   examples/family docs` → only the 3 `test/family/locked_fc01/` files; operational inventory
   `grep -nvE "^\s*'"` (20 lines); `grep -cn 'REM\b|\*>'` → 0; tab scan via awk → none;
   `awk 'length>72'` → only `:6` (81).
10. Ledger reads (READ ONLY, python3): `coverage.jsonl` CU-040-adabasic row (sha, lane, exit 1,
    diagnostic, state, review/revision fields); `units.jsonl` CU-040 row (MIT, category, pin, sha,
    path note); `review-log.jsonl` (200 rows; `w1-r1-CU-040-…-adabasic` → REVISE, a6 true, reviewer
    qwen3.8-max; `w1-r1-CU-022-…-adabasic` → ACCEPT, a6 true); `campaign.lock.json`
    `campaign_base_commit` == the artifact's base-commit.
11. Header-convention evidence: `grep -rn "reviewer:"` over all artifact headers → every header
    `queued` except `CU-041…cabol:12` (controller post-ACCEPT fill, quoted §3.5); `grep -n 'USES'`
    CU-039 `.abas` → :46 `WithdrawDatumV1`.
12. Companion-change audit: `git diff f7948f224 HEAD -- <unit dir>` → only sibling-language artifact
    and LIMITATIONS sections changed; the adabasic LIMITATIONS section and SOURCE.md untouched;
    `shasum -a 256` SOURCE.md/LIMITATIONS.md/VERIFICATION.md pinned in SHA256SUMS.
13. Dossier `mkdir -p`; writes limited to this dossier's `REVIEW.md` + `SHA256SUMS` (which replaced a
    stale misattributed draft — §0).

## 7. Not checked / not run (honest scope)

- **No build** (`dune build`/`make` forbidden by the ask): the parse check used the pre-existing
  `_build/install/default/bin/adabasic`. I did not verify which commit that binary was built from; its
  byte-identical diagnostic match with the controller's post-revision gate run (VERIFICATION.md,
  coverage.jsonl) corroborates same-route behavior. It was present and ran — no missing/stale finding.
- The pre-lock route stops at the **first** diagnostic (`:67`); forms after line 67 are sanctioned by
  fixture/LD-A3/LD-A4 verbatim match, **not** by parser acceptance (the parser never reached them).
- **No corpus code executed**; no Scala/scalus/aiken toolchain run. `isEntirelyAfter`/`isSignedBy`/
  `finiteOrFail` semantics and the closed/open/non-finite bound equivalence were re-derived by hand
  from the pinned sources plus LD-A3's text, not executed.
- The W1 authoring and revise ask texts are not in the repo; the attribution of the wave-pinned
  `lane:`/`date:` header tokens is inferred from byte-uniformity across siblings plus the template and
  ABA-24, not from an ask I read.
- Sibling-language artifacts (`.cabol/.clog/.karda/.pascard`) were not reviewed (out of scope); their
  LIMITATIONS/VERIFICATION sections were read only to confirm they do not alter adabasic claims.
- CC-0040's catalogue attribution metadata (`catalogue-map.jsonl`) was not re-derived beyond
  `units.jsonl` plus the pinned LICENSE bytes.
- The Phase 8 HTML was not read end to end — anchor/phrase spot-checks plus the full ledger-mirror text
  of LD-A3/LD-A4.
- I could not verify the identity of the lane that applied the round-1 correction (L-5 fresh-lane law);
  see O-4.
- I did not independently re-hash every file the stale draft's SHA256SUMS pinned (e.g. the sibling
  `.abas` precedents); where its facts mattered to my verdict I re-derived them myself (CU-022 verdict,
  CU-041 reviewer token) and say so; the rest of that draft was discarded, not relied on.
- No campaign ledger, artifact, unit companion, source, `src/`, `test/`, or migration-dossier file was
  written (write-set = this dossier's two files).

## 8. Controller recording recommendation

Record `w1-r2-CU-040-cardano-foundation-template-vault-scalus-adabasic` → **ACCEPT**,
`a6_confirmed: true`, reviewer **GLM-5.3-Flash** (interim provider per the 2026-09-23 directive),
cell state **accepted-pending-route** (route exit 1, diagnostic `.abas:67:1 [ABAS-E2101]`, mechanical
state `parse-rejected-route-prelock`, reproduced by this reviewer). Artifact sha256 of record:
`d650fe3982ce764bb0f70a05808c1a3aa78d14865b2bf4426bf91bb6e2631639`. No further revise round for this
cell (L-5 budget untouched in round 2 — this was the final round and it passed). Carry S-1 (lane-token
scheme) and O-2 (header date token) to the controller's wave-wide reconciliation list; O-1/O-3/O-4 need
no action. Per ABA-24(1)/template §7 the controller may now fill `.abas:12 reviewer:` with the reviewer
id at acceptance (the CU-041 `.cabol:12` fill is the in-corpus precedent) — that edit is
controller-owned and was not made by me.
