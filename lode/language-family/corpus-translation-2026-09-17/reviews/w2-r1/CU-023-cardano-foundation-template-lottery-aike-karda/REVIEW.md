# REVIEW — CU-023-cardano-foundation-template-lottery-aike × karda (W2 round 1)

**Verdict: ACCEPT** (accepted-pending-route — a6_confirmed: true)

- unit_id: CU-023-cardano-foundation-template-lottery-aike
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.karda
- artifact sha256: 89fbb2845dc1e1df27fb48a5e90854d4c248fb621aa2ae743e6013800aeab9d0 (recomputed, matches the ask)
- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-26; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present: `git cat-file -t` → `commit`)
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes)

Zero findings in all six classes. Evidence per class below.

---

## Class 1 — Fidelity (blocking): PASS

Source read IN FULL: lottery.ak (150 lines), sha256
06d9d366c89441dde18dd5e5773b904853b7d339bb3b25d1a9dbb62b8454720a recomputed and
matching the artifact header (.karda:6), SOURCE.md:9, and the ask.

Every policy-bearing element of the source is either translated or recorded at its
source position; nothing is silently simplified:

| Source element (lottery.ak) | Treatment in artifact | Evidence |
|---|---|---|
| `validator lottery(policy_id, _game_index)` params (line 42) | policy_id relocated to datum module's leading `policyId` field per KRD-19(3), disclosed as instance/trust-model change; `_game_index` stays at boundary | .karda:68-80; LIMITATIONS.md karda bullets 8-9. Verified by grep: `_game_index` occurs only at lottery.ak:42 (unused claim accurate); `policy_id` at 53, 102, 116, 139 — exactly the "two consumers" (inputs_with_policy + burn) the artifact names |
| inputs_with_policy + find_input (52-53) | recorded gap; combinator owns find_input recovery | .karda:54-56, 125-127; LIMITATIONS bullet 7 |
| `expect InlineDatum(datum)` (54) | combinator's required-Just datum claimed to match — accurate for Plutus V3 (`SpendingScript`'s `Maybe Datum` is Just exactly for inline datums; adapter `unwrapJust[spending\`maybeDatum;…]`, PHASE8 line 921) | .karda:78-80; PHASE8-DESIGN-ACTIONS.html:916-924 |
| datum destructure, 8 fields in source order (56-65) | LotteryDatumV1 module described: relocated policyId first, then player1, player2 (PubKeyHash), commit1, commit2, n1, n2 (byte strings), endReveal, delta (POSIXTime), snake_case→lowerCamelCase disclosed | .karda:82-99; matches source field order at lottery.ak:18-32 |
| script_utxo_consumed output-closure test (71-76) | recorded gap — no sanctioned outputs view (KRD-15(5)) | .karda:54-56, 117-121; LIMITATIONS bullet 5 |
| Reveal1 arm (81-84) | dropped — blake2b_256 equality and redeemer payload binding inexpressible (KRD-15(4)/(5)); recorded | .karda:46-49; LIMITATIONS bullet 2 |
| Reveal2 arm (89-92) | dropped — same grounds; recorded | .karda:46-49; LIMITATIONS bullet 2 |
| Timeout1 arm (96-105) | **expressible subset translated**: `valid_after(validity_range, end_reveal)` → `require["too early";tx[\`validity;\`from]>datum\`endReveal];` (STRICT `>` per KRD-16's pinned vodka 0.1.23 mapping — pin verified in aiken.toml and aiken.lock, both `sidan-lab/vodka 0.1.23`); `key_signed(extra_signatories, player2)` → `require["unauthorized";(datum\`player2) in tx\`signatories];` (KRD-10). Sentinel conjunct `n1 == ""` (97) recorded as gap (KRD-12); closure (100) and burn (100-105) recorded as gaps | .karda:108-122; guards mirror source conjunct order (disclosed .karda:36-37) |
| Timeout2 arm (110-119) | dropped — fence needs `end_reveal + delta` arithmetic, signer is player1; recorded; lane's choice of Timeout1 over symmetric Timeout2 disclosed as uncertainty #1 | .karda:32-35; LIMITATIONS uncertainties item 1 |
| Settle arm (124-143) | dropped — `int.from_utf8` decode + `(v1+v2) mod 2` winner computation inexpressible; recorded | .karda:49-51; LIMITATIONS bullet 3 |
| sentinel comparisons `n1==""`/`n1!=""`/`n2==""` (82, 90, 97, 111, 125) | recorded gap — empty-ByteArray literal spelling is an open decision (KRD-12) | .karda:51-54, 109-111; LIMITATIONS bullet 4. Line refs verified against source |
| only_minted_token burn `"LOTTERY_TOKEN"` -1 (100-105, 114-119, 137-142) | recorded gap — tx.mint inspection pre-lock only (KRD-15(6)) | .karda:55-57, 117-121; LIMITATIONS bullet 6. `LOTTERY_TOKEN` grep-verified at 103, 117, 140 |
| `else(_) { fail }` non-spend rejection (147-149) | purpose pinning by the combinator — adapter `require["Not a spending script";1=constrTag scriptInfo]` (PHASE8 line 919); spending purpose stated at call site (LD-K3) | .karda:127-129. **Purpose never swapped**: source spend handler → spending artifact; non-spend rejected at both boundaries |

Net acceptance relation: the artifact claims "neither weaker nor stronger"
(.karda:58-66; LIMITATIONS bullet 11). I re-derived it independently from the
source arms: (a) artifact accepts P2-signed after-fence spends the source rejects
(e.g. after P1 revealed a player1-winning number — source rejects under every arm)
→ weaker dimension, as stated; (b) artifact rejects source-accepted at-or-before-
fence spends (both reveals, any Settle — the correct enumeration since source
Timeout1 requires after-fence) → stronger dimension, as stated; (c) after the
fence the artifact rejects the P1-signed arms (Reveal1, Timeout2, Settle won by
player1) → stronger dimension, as stated. The claim is accurate and complete.

One-artifact lane law (I-6) is cited for not splitting per-path siblings
(LIMITATIONS bullet 1); the "expressible guard set of one arm" convention is the
adjudicated CU-011 sibling pattern — verified at
CU-011-…/CU-011-….karda:38-40 ("this artifact states the expressible guard set of
the WITHDRAW settlement path, the arm whose signer and time legs are expressible
here").

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned by the locked fixture, the Phase 8
authority, or the style guide; one layer only (KRD-01):

- Slash comments throughout, every comment slash at line start (KRD-02; q rules,
  PHASE8 lines 983-987). No percent comments anywhere (grep-confirmed while
  reading).
- `imports:\`PlutusV3\`LotteryDatumV1;` (.karda:101) — sanctioned extension form,
  fixture:2 shape (KRD-03(1)/KRD-14).
- `lotteryLogic:{[tx;datum] … 1b };` (.karda:108-123) — named pure policy lambda,
  fixture:3-7 shape (KRD-03(2)); policy touches only checked values, Boolean
  result (KRD-04).
- Two `require["msg";cond];` guards with distinct messages ending `1b`
  (.karda:114, 116, 122) — KRD-07; scalar Boolean conditions (no vector handed to
  require, KRD-08 not triggered).
- `tx[\`validity;\`from]` documented checked view (KRD-06/KRD-09; PHASE8 lines
  978-981); strict `>` per KRD-16 pinned mapping.
- `(datum\`player2) in tx\`signatories` — parenthesized bracketless lookup left of
  infix `in`, exactly the fixture:4 idiom (KRD-06/KRD-10); `datum\`endReveal`
  bracketless single key right of `>` — legal.
- `compiledValidator:PlutusV3.spendingValidator[LotteryDatumV1.LotteryDatum;
  lotteryLogic];` (.karda:130-133) — fixture:10-13 shape (KRD-03(3)).
- `PlutusV3.exportValidator[\`compiledValidator;compiledValidator];` (.karda:136)
  — explicit entry registration (KRD-03(4)/KRD-05).
- No dot paths, no `tx\`validity\`from` two-key misread, no `plutus: v3` preamble,
  no `on Tag:` dispatch, no dossier-only algebra, no glyph/Unicode syntax, no
  embedded identity literals (KRD-12 respected — the sentinel gap is recorded,
  not spelled), no pseudo-imports, no embedded UPLC (A7).

Route behavior is not the legality test: reproduced (below) that the pre-lock
route rejects this artifact AND the locked fixture with the identical diagnostic —
evidence, not a defect (A6).

## Class 3 — Idiomaticity (quality): PASS — no findings

The artifact is modeled on the locked fixture's five-part shape (header comments,
imports, policy lambda, combinator, export — fixture:1-16). lowerCamelCase
throughout (`lotteryLogic`, `compiledValidator`, `endReveal`, `player2`) per
KRD-11; guard-clause require style with distinct messages per KRD-07; deadline
read from the datum, never hardcoded, per KRD-09; membership signer check per
KRD-10. Guard order follows the source conjunct order rather than the fixture's
order — disclosed in-artifact (.karda:36-37) and justified (mirrors lottery.ak
97-100); KRD-07 imposes no order. The extensive mapping/limitations header
comments match the accepted W1/W2 sibling disclosure convention (verified at
CU-011 and CU-041 karda artifacts). No non-idiomatic-but-legal constructs to cite.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header was
audited against reality; none are credited as proof — all were independently
verified:

- Source sha256 recomputed: `shasum -a 256 …/lottery.ak` →
  06d9d366c89441dde18dd5e5773b904853b7d339bb3b25d1a9dbb62b8454720a — matches
  SOURCE.md:9 and .karda:6.
- Artifact sha256 recomputed: 89fbb2845dc1e1df27fb48a5e90854d4c248fb621aa2ae743e6013800aeab9d0
  — matches the ask.
- License MIT: repo `LICENSE` reads "MIT License / Copyright (c) 2025 Cardano
  Foundation" (aiken.toml's `license = "Apache-2.0"` is the Aiken package
  manifest field; the repo license and corpus row say MIT — no conflict with the
  header).
- vodka 0.1.23 pin: `lottery/onchain/aiken/aiken.toml` and `aiken.lock` both pin
  `sidan-lab/vodka 0.1.23` — grounds the KRD-16 STRICT `>` mapping the artifact
  invokes (.karda:38-41).
- `_game_index` unused: grep of lottery.ak shows line 42 only. `policy_id`
  consumers: lines 53, 102, 116, 139 — exactly the two uses the artifact names
  (.karda:74-76).
- All lottery.ak line citations in the artifact and LIMITATIONS were checked
  against the source: 34-40 (redeemer type), 42-150 (validator span), 52-53,
  54, 71-76, 81-92, 96-105, 97-99, 100-105, 110-119, 124-143, 127-135, 147-149
  — all accurate.
- Sibling precedents cited by the lane were spot-verified: CU-041 strict `>`
  spelling exists (CU-041 .karda:43 `tx[\`validity;\`from]>datum\`lock_until`);
  CU-011 expressible-guard-set convention exists (CU-011 .karda:38-40).
- Net acceptance relation re-derived independently (class 1 above) — accurate.
- InlineDatum ↔ required-Just match claim (.karda:78-80) verified against the
  adapter code (PHASE8 lines 916-924) — accurate for V3.
- LIMITATIONS.md exists and is complete (A10): every dropped leg carries source
  line refs and rule ids; the net-relation sentence is present per KRD-17; lane
  uncertainties (Timeout1-vs-Timeout2 choice, relocation-vs-pure-gap reading,
  module described-not-written) are disclosed, not hidden.
- Header date 2026-09-24 vs SOURCE.md translation date 2026-09-26: checked
  against W2 siblings — CU-006 and CU-007 karda headers also carry 2026-09-24;
  this is the wave's consistent header convention (lane dispatch date), not a
  fabrication.
- VERIFICATION.md karda entry reproduced exactly (class 6) — no fake
  verification data.

No overstated fidelity, no missing limitations, no fabricated evidence.

## Class 5 — License/provenance (blocking): PASS

Header block (.karda:1-12) carries every A1 field: unit-id, corpus-row CC-0023,
source-repo cardano-foundation/cardano-templates, source-commit
cbc86fc5d5a25daece94666a9e6f1c48368c1c72, source-path
lottery/onchain/aiken/validators/lottery.ak, source-sha256 (verified), license
MIT (verified against repo LICENSE), purpose spending (correct — no swap),
base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present in repo),
date 2026-09-24 (wave-consistent), lane w2-cu-0023-karda (matches W2 sibling
convention w2-cu-NNNN-karda: CU-006, CU-007), reviewer `queued` (correct for a
round-1 artifact — never self-filled). SOURCE.md matches on all fields; W2
membership confirmed in waves/W2-selection.md (row 7: Lottery / MIT /
lottery.ak). No GPL/AGPL issue (A8).

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed: true

VERIFICATION.md karda entry records: command `dune exec karda -- check
<artifact>` (executed via _build/install/default/bin/karda), exit 1, mechanical
state parse-rejected-route-prelock, diagnostic `karda syntax line 1, column
1-line 1, column 1: unexpected character`.

Reproduced by this reviewer:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

Identical diagnostic, identical exit. Baseline comparison also reproduced:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

The artifact rejects exactly as the locked fixture rejects — the pre-lock route
behavior at the base pin, evidence rather than defect.

A6 determination: (a) every locked-surface form the artifact uses is
authority-sanctioned (class 2 audit — fixture forms, the six sanctioned
extensions, the documented checked view, KRD-16's pinned strict mapping); (b) the
parse failure is reproduced and logged in VERIFICATION.md and here.
**a6_confirmed = true** — the artifact stands as accepted-pending-route; no
weakening toward the pre-lock spelling is demanded or permitted.

---

## Checks run (this session)

1. `shasum -a 256 <artifact>` → 89fbb2845dc1e1df27fb48a5e90854d4c248fb621aa2ae743e6013800aeab9d0 (matches ask).
2. `shasum -a 256 <corpus lottery.ak>` → 06d9d366c89441dde18dd5e5773b904853b7d339bb3b25d1a9dbb62b8454720a (matches header/SOURCE.md/ask).
3. `_build/install/default/bin/karda check <artifact>` from /Users/angerman/Projects/zw3rk/cabol → exit 1, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic (baseline).
5. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit` (base commit exists; read-only).
6. Read lottery.ak in full (150 lines); grep `_game_index` (line 42 only), `policy_id` (53, 102, 116, 139), `LOTTERY_TOKEN` (103, 117, 140).
7. Read `lottery/onchain/aiken/aiken.toml` and `aiken.lock` — vodka 0.1.23 pinned in both.
8. Read repo `LICENSE` — MIT License, Copyright (c) 2025 Cardano Foundation.
9. Header-convention comparison across sibling artifacts (CU-001, CU-005, CU-006, CU-007 karda headers) — date/lane/reviewer conventions consistent with CU-023.
10. `grep` waves/W2-selection.md — CU-023 confirmed as W2 row 7 (Lottery, MIT, lottery.ak).
11. Spot-verified cited precedents: CU-041 .karda:43 (strict `>` validity spelling); CU-011 .karda:38-40 (expressible-guard-set convention).
12. Read in full: artifact (137 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, locked fixture test/family/locked_fc01/family_vesting_claim.karda, FC06-htlc-hashlock/karda/refund.karda (pre-lock comparison), PHASE8-DESIGN-ACTIONS.html Karda sections (locked fixture block lines 405-451; LD-K1/K2/K3 lines 865-988).

## Not checked

- coverage.jsonl lane-id cross-match: no coverage.jsonl/units.jsonl exists under
  lode/language-family/corpus-translation-2026-09-17/ (find returned none);
  lane-id consistency was established against W2 sibling artifacts instead
  (KRD-19(2) pattern check therefore partial — sibling-consistent, ledger
  unverifiable from this path).
- The other four languages' artifacts in the unit directory — out of scope (one
  artifact under review).
- LotteryDatumV1 module resolution — the datum module is described, not
  installed; resolution is controller-owned (accepted-pending-route convention,
  disclosed as lane uncertainty #3).
- vodka helper semantics from vendored sources — vodka is not vendored in the
  corpus snapshot (aiken.lock pin only); I relied on KRD-16's adjudicated pinned
  mapping plus the pin verification (check 7).
- Did not run `dune build` or `make` (forbidden); the installed binary was used
  directly. No corpus code was executed.

## Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review
date 2026-09-26. W2 review round 1 (campaign plan T-21). Not the author of this
artifact; no translator self-report was consulted — SOURCE.md and LIMITATIONS.md
were audited against reality, never credited as proof.
