# VERDICT: ACCEPT — CU-025-cardano-foundation-template-payment-spli × pascard (W1 review round 1)

- **unit_id:** `CU-025-cardano-foundation-template-payment-spli`
- **language:** `pascard`
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-025-cardano-foundation-template-payment-spli/CU-025-cardano-foundation-template-payment-spli.pascard`
- **artifact sha256 (recomputed by me):** `53ed1e3ad72b9c64e5d270dfca4a1d28fa5e919c509d7e5019ad999f0b3ccb2b` — matches the value in the ask and the `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` pascard cell
- **verdict:** `ACCEPT` (recordable coverage state `accepted`, **not** `accepted-pending-route`: the route accepts this artifact, exit 0, reproduced by me)
- **a6_confirmed:** `true` — both limbs hold: (a) every form the artifact uses is authority-sanctioned (Class 2 table; PAS-17 shell 4 with the CU-084/CU-201 precedents, FC00/FC07 route-register forms), and (b) there is no parse failure to reproduce — the gate exits 0 and the logged diagnostic matches my run exactly, so limb (b) is satisfied by exact reproduction rather than vacuously
- **PAS-19 posture ruling (the artifact and LIMITATIONS expressly leave this to review):** rung (c), **documented fail-open**, confirmed — reasoning in "Posture ruling" below
- **blocking findings:** 0 in all six classes
- **non-blocking observations routed to the controller:** 5 (O-1…O-5); none demands a change to this artifact, O-1/O-2/O-3 are campaign-wide registry/convention items with recorded adjudications
- **revise rounds consumed:** 0 of 2

## Reviewer identity

- Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context, reasoning `xhigh`.
- Date 2026-09-22 (session ran 2026-09-23; every command below was run in this session).
- Campaign base commit / surface-baseline pin `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified against `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` `campaign_base_commit`).
- W1 review round 1 (campaign plan T-14/T-21). Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
- I am not the author lane (`w1-cc-0025-pascard` per artifact header :58).
- Bias control (plan §9): the translator's self-report is not in the repo; I did not request or reconstruct it. `SOURCE.md` / `LIMITATIONS.md` / `VERIFICATION.md` were treated as **claims under audit**, credited as proof for nothing; every testable claim is re-derived below from the pinned source, the style authorities, the ledgers, or my own command runs.
- I read the pilot-r1 CU-084 pascard dossier and one prior w1-r1 pascard dossier (CU-001) **only** for recorded campaign-level adjudications (posture precedent, lane-id S-9 disposition, SHA256SUMS format) after my own analysis was complete; I did not read this unit's sibling-language reviews.

## What the artifact is

Code section (artifact :61-67, the whole program):

```pascard
program CardanoFoundationTemplatePaymentSplitter;
plutus v3
purpose spending
params Context
begin
  accept
end.
```

Lines 1–59 are a single `(** … *)` provenance/deviation banner carrying the 12 A1 tokens (:48-59) plus the fidelity narrative, the gap record, and the posture note. The artifact renders the pinned source as PAS-17 **shell 4** (bare era+purpose minimal) with an unconditional `accept`, byte-identical in shape to the pilot-accepted CU-084 pascard shell (`CU-084-transaction-level-minting.pascard:48-54`).

The pinned source of record (`…/cardano-foundation/cardano-templates/cbc86fc5d5a2/payment-splitter/onchain/aiken/validators/payment-splitter.ak`, 355 lines, sha256 re-verified, read in full, never executed) is one Aiken validator `split_payment(script_hashes: List<VerificationKeyHash>)` (:23) with a `spend` clause (:24-100) and `else(_) { fail }` (:102-104), plus two host-side tests (:107-355). The spend clause accepts iff **both** legs hold (:96-99 `and {…}`):

1. **Closed payee set** (:38-41): `list.difference(list.unique(output_credentials), payees) == []` — every distinct output payment credential must be one of the payees (credentials mapped from outputs :35-36; payees mapped from the script parameter :30-31).
2. **Equal fee-corrected split** (:43-94): per payee, `payee_output_sum` (fold over that payee's outputs :51-62) minus, when the payee funded the tx (`payee_input_sum > 0`, :77), their `payee_input_sum - fee` (:80-81); every payee's net equal to the first (:87-94, via `option.or_else(list.head(output_values), 0)` :91).

Datum (`owner: VerificationKeyHash`, :15-17) and redeemer (`message: ByteArray`, :19-21) are declared but **never consulted** (`_datum: Option<Datum>`, `_redeemer`, :25-26 — verified: the body uses only `script_hashes` and the `Transaction { outputs, inputs, fee, .. }` destructure at :33; `_spent_output` :27 is likewise unused and carries no policy).

---

## Class 1 — Fidelity (blocking): PASS

Traceability map, source element → artifact header / LIMITATIONS.md §pascard entry (file `examples/corpus-idiomatic/cardano-2026-08-29/CU-025-cardano-foundation-template-payment-spli/LIMITATIONS.md`, §pascard :67-81):

| Source element (payment-splitter.ak line) | Where accounted for |
|---|---|
| purpose narrative: equal share to fixed payee set, any payee triggers (:10-13) | artifact header :4-6 — accurate paraphrase, verified clause by clause |
| `validator split_payment(script_hashes: List<VerificationKeyHash>)` (:23), per-group script hash (:12-13) | header :29-35; LIMITATIONS :74 (no validator-parameter construct; not instantiated; no hash fabricated; test instantiations :226-233/:335-342 stay source-side) — verified: `grep -nE '[0-9a-f]{20,}'` on the artifact matches **only** the provenance sha/commit tokens, no key-hash literal exists |
| `pub type Datum { owner }` (:15-17), `_datum: Option<Datum>` unconsulted (:25) | header :38-42; LIMITATIONS :75 (no decode added; accepts any datum including none, exactly as the source does) — verified against source |
| `pub type Redeemer { message }` (:19-21), `_redeemer` unconsulted (:26) | header :39-40; LIMITATIONS :75 |
| closed-set leg: `list.difference(list.unique(…))` over output credentials (:35-41) | LIMITATIONS :70 (PAS-12 forbids manual output scans — verified, PAS-12 DON'T; PAS-15(6) no collection iteration; no unique/difference combinators declared — verified, absent from the whole register) |
| per-payee `lovelace_of` output/input sums (folds :47-75) | LIMITATIONS :71 (PAS-15(12) no Value operations; no per-credential output/input accessor — verified against the register inventory below) |
| fee-payer change branch `if payee_input_sum > 0 { … - fee } else { … }` (:77-84) | LIMITATIONS :72 (PAS-15(5) no if/then/else; cond is inequality arithmetic, PAS-15(11)) |
| equal-net test `list.all(… == option.or_else(list.head(…), 0))` (:87-94) | LIMITATIONS :71 (no equality of computed values; "only `>=` evidenced" — verified by my own grep: the sole comparison in the entire register is `FC03-multisig-threshold/pascard/port.pascard:6 … >= 2`; no `=`/`==` in any code line), :73 (Option/list plumbing, PAS-15(8)) |
| conjunction `and { leg1, leg2 }` (:96-99) | covered by the header's "two legs" framing (:6-12) with both conjuncts individually recorded; PAS-07 independently bans compound conditions — nothing to conjoin once both legs are gaps |
| `else(_) { fail }` (:102-104) | realized by the sanctioned `purpose spending` clause (PAS-03/A9: purpose preserved, stated in header :55 and clause :63); the corpus row's purpose is `Spending` (`<CORPUS_ROOT>/manifest/contracts.jsonl` CC-0025 `"Script purpose": "Spending"`) — no purpose swap. Unlike the cabol/karda siblings, pascard needs no in-body boundary note: the purpose clause **is** the surface's realization, used identically by every FC spending example |
| tests `should_split_equally` / `payment_splitter_should_fail` (:107-355) | LIMITATIONS :77; header :45-46 (off-surface) |
| no signature/deadline/minimum-amount policy in the source | LIMITATIONS :76; header :42-45 — verified: `extra_signatories` appears only in test transaction construction (:221-223, :330-332), never read by the validator body (destructure at :33 takes `outputs, inputs, fee, ..` only); none added in the artifact |
| net acceptance relation | LIMITATIONS :69 "strictly WEAKER" + header :22-25 — accurate: the artifact accepts every spending context, a strict superset of the source's compliant-equal-split accepts |

No policy-bearing literal, branch, operator, or state transition is dropped **without** an entry — the rubric's test. The one inversion (fail-open vs conditional accept) is recorded twice with the PAS-19-required net-relation sentence.

**The fail-open outcome is surface-forced; I verified that rather than accepting the lane's word.** My own register inventory (`grep -rh 'require\|accept' examples/family/contracts/*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard | sed 's/^ *//' | sort -u`) yields exactly: bare `accept`, 19 `require` predicate shapes (`SignedBy`, `StartsAtOrAfter`, `StartsAfter`, `ValuePaidToAtLeast`, `AuthoritySpent`, `MintsExactlyOne`, `CountUnique(… Signatories bounded …) >= n`, `Redeemer.Sha256`, `Redeemer.Message`), and 2 locked-register parenthesized `require(…)` forms. `grep -rn 'reject' <register>` → **no output** (exit 1): this surface has no reject statement (PAS-15(4), PAS-07 DON'T), and no not-exported posture (a `program` is always the entry, PAS-19). Every sanctioned predicate needs an operand this source does not supply: no signer policy (any payee settles; signers never checked), no deadline, no minimum amount, no consulted datum field, no constrained redeemer content, no mint. Any fail-closed spelling would have to **fabricate** an operand (e.g. a zero-hash `SignedBy` gate), inventing a signature policy the source deliberately lacks — an A7/A2 violation and the exact fabrication all five lanes of this unit recorded refusing ("No signer check fabricated"). Shell-only is the sole fabrication-free rendering; see "Posture ruling".

## Class 2 — Surface legality (blocking): PASS

Every form in the code section is sanctioned; no invented syntax, no cross-language leakage, nothing fabricated. Judged by **sanction**, not by route acceptance (the ask's A3 law):

| Artifact line | Form | Sanction |
|---|---|---|
| 1-59 | `(** … *)` provenance banner | PAS-02 (`FC06-htlc-hashlock/pascard/port.pascard:1-4` model); carries all A1 fields per PAS-02's campaign rule |
| 61 | `program CardanoFoundationTemplatePaymentSplitter;` | PAS-01 minimal shell (`FC00-always-accept/pascard/port.pascard:1`); PAS-17 shell 4 |
| 62 | `plutus v3` (unsemicoloned) | route register `FC07-gift-simple/pascard/port.pascard:2`; PAS-03; PAS-17 shell 4 (CU-084 `.pascard:49`, CU-201) |
| 63 | `purpose spending` | PAS-03 (`FC07…/port.pascard:3`); PAS-17 shell 4; purpose also stated in header :55 per PAS-03/A9 |
| 64 | `params Context` | `FC00…/port.pascard:2`; PAS-17 shell 4 (CU-084 `.pascard:51`) |
| 65-67 | `begin` / bare `accept` (no `;`) / `end.` | PAS-07, `FC00…/port.pascard:3-5`; PAS-17 shell 4 (CU-084 `.pascard:52-54`) |

The file is exactly PAS-17 **shell 4** ("bare era+purpose minimal — `program N;` / `plutus v3` / `purpose spending` / `params Context` / `begin … accept end.`; DO (CU-084 `.pascard:48-54`; CU-201 `.pascard:31-35`)"), one shell throughout, clause order exact — no hybridization (the pilot's round-1 systematic failure mode PAS-17 pins shut). The CU-084 precedent is real and accepted: `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` records `pilot-r1-CU-084-transaction-level-minting-pascard` → `"verdict": "ACCEPT"`, `"a6_confirmed": true`, and I compared the shells directly — identical shape.

Foreign syntax appears **only inside the banner comment** as source citations (`list.unique/difference`, `_datum/_redeemer`, `if/then/else` mentions at :8, :14, :18-19, :40) — documentation of the dropped source behavior, which PAS-15 and A2 *require*; the code section contains no foreign token. No `uses` line → no pseudo-import (A7). No embedded UPLC, no host-language code, no expected-answer table (A7). No locked-register-only form appears (no `uses`, no typed `params`, no `var`/`as` casts, no parenthesized `require(…)`), so the pre-lock route's clean exit involves no unsanctioned old-register form either — the shell-4 forms are all attested in the canonical FC00/FC07 examples themselves.

Style-authority integrity (so my sanction citations rest on the pinned exemplars): locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` sha256 `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` = `campaign.lock.json` `locked_fixture_digests.family_vesting_claim.pascard`; Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = `campaign.lock.json` `phase8_authority_digest`. Phase 8 confirms the FC01 blocks as "the normative acceptance fixtures" and purpose as "the accepted Plutus ScriptInfo case"; the corpus-shell sanction comes from the style guide (PAS-17) + the accepted CU-084/CU-201 precedents, as the rubric permits ("locked fixture/authority/style guide").

Byte hygiene (my `python3` run): 3805 bytes, ASCII-only, no CR, no tabs, no trailing whitespace, terminates with newline, 67 lines. Lines over col 72: 52 (`source-path`, 78), 53 (`source-sha256`, 83), 59 (`reviewer` parenthetical, 75) — comment-only, no pascard width rule exists (PAS-02 sets none), and the sibling cabol artifact discloses the same class of overflow; see O-4.

I reviewed the committed artifact: `git status --porcelain <unit dir>` → empty; `git log --oneline -1 -- <artifact>` → `6697c680e` (W1 authoring commit).

## Class 3 — Idiomaticity (quality): PASS

- Program name `CardanoFoundationTemplatePaymentSplitter`: PascalCase per PAS-14, derived from the unit slug with the truncated final word expanded ("spli" → "Splitter") — the established campaign convention (CU-032 `CardanoFoundationTemplateSimpleWallet` from slug "simple-walle"), and exactly the name the controller's gate records (`coverage.jsonl` diagnostic; the ask's expected first diagnostic line). One `program` per file (PAS-01); single integration point, no role-sibling split needed.
- Lowercase keywords throughout, two-space body indent, bare final `accept`, `end.` (PAS-07/PAS-14).
- Reads exactly like the canonical comparator for an empty expressible subset: `FC00-always-accept` plus the FC07 era/purpose preamble — i.e. the pilot-accepted CU-084 shape.
- Banner prose is dense but carries the A2/A9/PAS-19 record with precise source-line citations, every one of which I verified (Class 1 table). At 59 header lines it is longer than CU-084's 46; no rule bounds it (PAS-02), and the content is record-keeping the rubric demands. Optional trim pointer in O-4 — no change demanded.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the companions, re-derived by me:

| Claim (location) | My check | Result |
|---|---|---|
| source sha256 `e6d38077…dcf7d2` (header :53; SOURCE.md :9) | `shasum -a 256 <pinned source>` | exact match; also matches `units.jsonl` `source_sha256` and the ask |
| "any payee can trigger settlement" (header :5-6, citing ak:10-13) | read source :10-13 | verbatim-accurate paraphrase of the source comment |
| "two legs: closed payee set (ak:38-41) … equal split with fee correction (ak:44-86) … every payee's net equal (ak:87-94)" (header :6-12) | read source :35-99 | semantics and every line citation accurate (the fee-corrected block starts at comment :43; :44-86 is inside it) |
| "both absent and present datums pass in the source" (header :41-42) | source :25 `_datum: Option<Datum>`, body never binds it | true — `None` and any `Some` pass |
| "the tests' extra_signatories is transaction construction, not policy" (header :43-44; LIMITATIONS :76) | `extra_signatories` only at :221-223, :330-332 inside test blocks; validator destructure :33 omits it | true |
| "the five-payee instantiation of the source's own test blocks, ak:226-233 and 335-342, stays source-side" (header :33-35) | read both ranges; artifact hex-grep | true — five hashes in each test block; artifact contains none |
| "Unlike sibling CU-032 the parameter is not relocated into the datum" (header :36-38) | read `CU-032…pascard` (declares `type SimpleWalletDatum record owner:PaymentKeyHash`, `params Context: ScriptContext of SimpleWalletDatum`) | true — CU-032 relocated; this artifact does not, and states why (nothing consults it; a typed datum would tighten accept-anything datum handling — accurate, since `params … of D` gates on a decodable datum the source never demands) |
| "the sibling cabol artifact's fail-closed rendering cannot be spelled here" (header :26-28) | read sibling `.cabol` (ends `REJECT BECAUSE "SPLIT POLICY NOT EXPRESSIBLE ON LOCKED SURFACE"`) | true — cabol fail-closed; pascard has no reject form (my register grep, exit 1) |
| PAS-rule citations PAS-12, PAS-15(4)(5)(6)(8)(11)(12), PAS-19, PAS-21.3, FAM-2 (header :14-28; LIMITATIONS :69-79) | read `sections/pascard.md` and `STYLE-GUIDE.md` (FAM-2 at :244 — never-fabricate-identity) | every citation accurate, including "only a >= comparison is evidenced" (PAS-15(11) + my independent grep) |
| "Parse gate … NOT run by this lane" (LIMITATIONS :79, :81) | `WORK-ORDER-TEMPLATE.md` §9: "Lanes do not run builds or parse commands" | consistent with lane law; the process claim itself is unverifiable from the repo and I credit it with nothing |
| VERIFICATION.md §pascard: command via `_build/install/default/bin/pascard`, `exit: 0`, `parsed-clean`, diagnostic `name: CardanoFoundationTemplatePaymentSplitter \| params: [Context] \| body: [accept]` (:37-42) | reproduced exactly (Class 6) | true — no fake, stale, or copied verification data |
| SOURCE.md §pascard: artifact path, "Purpose (source): spending", row/repo/pin/path/sha/license/base-commit (:3-13, :41-45) | `units.jsonl` CC-0025 row; manifest `contracts.jsonl` (`"Script purpose": "Spending"`); pinned-checkout `LICENSE:1` "MIT License / Copyright (c) 2025 Cardano Foundation"; my shasum | all values correct. "Provenance verified by lane: yes" is a process claim — values verified, the act itself not independently checkable |
| No semantic-equivalence claim anywhere | read artifact + all three companions | confirmed — header :22-25 and LIMITATIONS :69 explicitly disclaim ("strictly WEAKER … a recorded deviation, not a silence") |

No overstated fidelity, no missing limitation for a dropped behavior, no fabricated verification data → no class-4 ground for REJECT. The limitations entries are if anything unusually candid (they volunteer the fail-open direction and the sibling disagreement against the lane's own artifact).

## Class 5 — License / provenance (blocking): PASS

Header tokens (artifact :48-59) checked one by one:

| Token | Value in header | Authority | Result |
|---|---|---|---|
| `unit-id` | `CU-025-cardano-foundation-template-payment-spli` | `units.jsonl` `unit_id` | match |
| `corpus-row` | `CC-0025` | `units.jsonl` `contract_id`; ask | match |
| `source-repo` | `cardano-foundation/cardano-templates` | `units.jsonl` `source.repo`; ask | match |
| `source-commit` | `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` | `units.jsonl` `source.commit`; ask | match (40 hex, string-compared) |
| `source-path` | `payment-splitter/onchain/aiken/validators/payment-splitter.ak` | `units.jsonl` `source.path`; file exists at that path under the pinned snapshot | match |
| `source-sha256` | `e6d38077…dcf7d2` | my `shasum -a 256` | match |
| `license` | `MIT` | pinned-checkout `LICENSE:1` "MIT License", `:3` "Copyright (c) 2025 Cardano Foundation"; `units.jsonl` `license` | match; A8 clean — permissive, no GPL/AGPL, no user decision needed |
| `purpose` | `spending` | manifest `contracts.jsonl` CC-0025 `"Script purpose": "Spending"`; WORK-ORDER-TEMPLATE §7 "never changed" | match — no purpose swap, no CU-084-style conflict |
| `base-commit` | `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` | `campaign.lock.json` `campaign_base_commit` | match |
| `date` | `2026-09-22` | work-order-pinned campaign date (all five siblings identical); SOURCE.md's controller-side "Translation date: 2026-09-23" is the assembly date | see O-2 |
| `lane` | `w1-cc-0025-pascard` | `coverage.jsonl` cell reads `w1-cu-025-pascard` | present, unambiguous, work-order-pinned verbatim (LIMITATIONS :81; siblings' lane notes concur); campaign-wide mismatch, see O-1 |
| `reviewer` | `queued (a senior review is pending; you never self-accept)` | PAS-21.1 (lane writes `queued`, never self-fills); ask's rule (queued-plus-reviewer-id only after an earlier round); `review-log.jsonl` has **zero** CU-025 entries → this is round 1 | compliant — the field carries `queued` and **no** reviewer id; the parenthetical is the work-order-pinned annotation (identical on all five siblings; pilot artifacts carried bare `queued`). See O-3 |

Comment form is the sanctioned `(** … *)` (PAS-02). SOURCE.md carries row id, repo, pin, path, source sha256, license, base commit, and date (:3-13). Header :52/:53/:59 exceed col 72 — comment-only, no rule violated (O-4).

## Class 6 — Parse evidence (blocking): PASS

`VERIFICATION.md:37-42` records for pascard: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), `exit: 0`, mechanical state `parsed-clean`, diagnostic `name: CardanoFoundationTemplatePaymentSplitter | params: [Context] | body: [accept]`, baseline pin at :4.

My reproduction (run from `/Users/angerman/Projects/zw3rk/cabol`, no build, no `dune`, no `make`):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-025-cardano-foundation-template-payment-spli/CU-025-cardano-foundation-template-payment-spli.pascard
name: CardanoFoundationTemplatePaymentSplitter
params: [Context]
body: [accept]
EXIT=0
```

Exit 0 and all three diagnostic lines match the recorded data exactly (the ask's expected first diagnostic line matches too). The binary exists and is not stale for this run — it produced a correct located AST; per the ask's law I did not build. The clean exit is real evidence, not silent skipping: the parser handles these header clauses explicitly (`src/pascard/parser.mly:802-833` — `purpose_seen`/`plutus_seen` duplicate-checked refs; `Script_context.purpose_of_string` at :531), so `plutus v3` and `purpose spending` were parsed, and the echoed AST is what the file says.

**A6 determination: `a6_confirmed = true`.** Limb (a): every form is authority-sanctioned (Class 2 table — PAS-17 shell 4, PAS-01/03/07, FC00/FC07 attestations; no locked-register-only form present). Limb (b): there is no parse failure — the recorded clean parse is reproduced exactly. Because the route **accepts**, the recordable state is plain `accepted`, not `accepted-pending-route`. Consistent with the ask's caution, I judged A3 by sanction first: the clean exit did not carry the legality judgment, the sanction table did.

## Posture ruling (PAS-19 — expressly left to this review)

The artifact (header :28-29 "the PAS-19 posture is left for the queued senior review") and LIMITATIONS (:78 "PAS-19 leaves posture to review") delegate the posture decision here. **Ruling: rung (c), documented fail-open (bare `accept`), confirmed as the correct posture for this artifact.** Grounds, each verified in this session:

1. The whole policy is inexpressible (Class 1 table): both acceptance legs need output/input scans (PAS-12 DON'T, PAS-15(6)), Value sums (PAS-15(12)), arithmetic and equality (PAS-15(11) — only `>=` exists in the register, my grep), if/then/else (PAS-15(5)), and Option/head plumbing (PAS-15(8)). Rung (a) is empty.
2. Rung (b) fail-closed is **unspellable without fabrication**: `reject` exists nowhere in the register (my grep, exit 1); every sanctioned `require` predicate needs an operand the source does not supply (no signer, deadline, amount, consulted datum field, or redeemer constraint). The only fail-closed candidates are fabricated operands (e.g. a 56-zero `SignedBy` gate), which would invent a signature policy the source deliberately lacks ("any payee can trigger settlement", :10-13) — violating A7/A2 and the fidelity principle all five lanes recorded. PAS-21.3's zero-const placeholder serves *relocatable consumed parameters*, not artificial aborts.
3. Rung (c)'s conditions hold exactly: no reject statement (PAS-15(4)), no not-exported posture, LIMITATIONS states the whole-policy inexpressibility and the net acceptance relation ("strictly WEAKER", :69), and the deviation is recorded in the header (:22-25) — "a recorded deviation, not a silence".
4. Precedent: the identical shell and posture for the identical case shape (whole policy inexpressible, no operands) was reviewed and ACCEPTED at pilot-r1 (`review-log.jsonl` `pilot-r1-CU-084-transaction-level-minting-pascard` → ACCEPT; PAS-19(c) itself cites CU-084 as the exemplar).
5. The unit's cross-language posture split (cabol/karda/adabasic fail-closed via their reject spellings; pascard fail-open; cardalog clauseless) is surface-forced, disclosed on both sides (LIMITATIONS :78 sibling-posture note; the cabol artifact's own banner), and its unit-level reconciliation is the controller's (PAS-19/PAS-20) — not an artifact defect and not fixable from this side (O-5).

## Non-blocking observations (routed to the controller; no correction demanded of this artifact)

- **O-1 — lane-id spelling, header vs ledger (campaign-wide, recorded adjudication).** Header :58 `w1-cc-0025-pascard` (CC-row-based, the shape PAS-21(2)/S-9 retires) vs `coverage.jsonl` lane key `w1-cu-025-pascard`. The lane wrote its work-order pin verbatim (LIMITATIONS :81; the adabasic/karda sibling notes concur). Disposition follows the recorded adjudication pilot-t17 S-9 (`reviews/pilot-t17/REVIEW.md:424-427`: "verified as real, keep it at the integration gate") and the identical treatment in the prior w1-r1 pascard reviews (CU-001 dossier): **not scored as a class-5 artifact finding** — a lane cannot deviate from its work-order pin, and header-side normalization, if wanted, is a controller-owned wave-wide amendment, not a per-artifact revise round.
- **O-2 — date token.** Header :57 `date: 2026-09-22` is the work-order-pinned campaign date (all five siblings identical); SOURCE.md :12 carries the controller's assembly date 2026-09-23, and the W1 authoring commit `6697c680e` is dated 2026-09-23. Consistent with the campaign's treatment (CU-001 w1-r1 review O-3). No artifact change.
- **O-3 — reviewer token shape.** WORK-ORDER-TEMPLATE.md §7 says "The lane always writes the literal `reviewer: queued`"; W1 artifacts carry `queued (a senior review is pending; you never self-accept)` — the pin extended, unit-consistent, no self-fill, no reviewer id (PAS-21.1's actual law holds). Related to pilot-t17 S-7 (pin the convention); the controller may want the template and the W1 pin reconciled. No artifact change.
- **O-4 — banner metrics (optional).** 59-line header (CU-084: 46; the longest I measured among W1 pascard cells is not this one's concern to bound — PAS-02 sets no limit); lines :52 (78 cols), :53 (83), :59 (75) exceed col 72, comment-only with sibling precedent (cabol LIMITATIONS :32). If the controller wants a trim, the concrete edit is to keep :1-28 (contract + gap narrative + posture) and :48-59 (A1 tokens) and replace :29-46 with a one-line pointer to LIMITATIONS §pascard, which restates the same record.
- **O-5 — unit-level posture reconciliation.** PAS-19's "review sets the posture" is discharged per language by this ruling (pascard: documented fail-open). The unit still tells two acceptance stories across languages (stronger in cabol/karda/adabasic, weaker here), surface-forced and mutually disclosed; only the controller can reconcile at unit level (e.g. a coverage-note), and no pascard-side action exists — this surface cannot spell rejection.

## Checks run (all in this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 <artifact>` → `53ed1e3ad72b9c64e5d270dfca4a1d28fa5e919c509d7e5019ad999f0b3ccb2b` (matches ask + `coverage.jsonl`).
2. `shasum -a 256 <CORPUS_ROOT>/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/payment-splitter/onchain/aiken/validators/payment-splitter.ak` → `e6d3807780956d4efc491cf6961a0b1d12ef475d5cea5a487dd0752102dcf7d2` (matches ask, header :53, SOURCE.md :9, `units.jsonl`).
3. Read the pinned source **in full** (355 lines) — never executed.
4. Read the artifact in full; read all three companions in full.
5. `_build/install/default/bin/pascard parse <artifact>` → `name: CardanoFoundationTemplatePaymentSplitter` / `params: [Context]` / `body: [accept]`, `EXIT=0` — reproduces VERIFICATION.md :37-42 exactly. Binary present (`ls -la` → symlink to `../../../default/src/pascard/pascard_main.exe`); no build run.
6. Read the style authorities in full: `sections/pascard.md` (PAS-01…PAS-21 + parse-gate note), `test/family/locked_fc01/family_vesting_claim.pascard` (20 lines), `examples/family/contracts/FC00-always-accept/pascard/port.pascard`, `FC07-gift-simple/pascard/port.pascard`; plus `REVIEW-RUBRIC.md` and `WORK-ORDER-TEMPLATE.md:95-155`.
7. Register greps (my own runs): `grep -rn '>=' <register>` → sole hit FC03:6; `grep -rn 'require' <register> | grep -E '(=[^=]|==)'` → no equality; infix-arithmetic grep → prose-only hits; `grep -rn 'reject' <register>` → exit 1, no output; full `require|accept` statement inventory (19 predicate shapes + `accept`).
8. `shasum -a 256` on the locked fixture and Phase 8 authority → both match `campaign.lock.json` pinned digests; read `campaign.lock.json` (base commit, route-baseline note).
9. Phase 8 authority: keyword-context extraction (pascard/accept/purpose) — FC01 fixtures normative; purpose = accepted ScriptInfo case.
10. Read CU-084 pascard artifact (shell-4 precedent, :48-54) and its pilot-r1 REVIEW.md + `review-log.jsonl` CU-084 rows (ACCEPT, a6_confirmed true).
11. Read CU-032 pascard artifact (datum-relocation cross-reference) and sibling CU-025 `.cabol` artifact (fail-closed cross-reference).
12. `python3` byte-hygiene on the artifact (CR/tabs/trailing-ws/final-newline/ASCII/line-lengths) → results in Class 2.
13. `grep -nE '[0-9a-f]{20,}' <artifact>` (excluding sha/commit tokens) → no key-hash literal (no fabrication).
14. Read-only ledger cross-checks: `units.jsonl` CU-025 row, `coverage.jsonl` CU-025 cells (all five; pascard sha/exit/diagnostic/lane), `review-log.jsonl` (CU-084 rows; `grep -c 'CU-025'` → 0), `<CORPUS_ROOT>/manifest/contracts.jsonl` CC-0025 (`"Script purpose": "Spending"`), `waves/W1-selection.md:75` (unit row: W1, MIT, category), pinned-checkout `LICENSE:1-3` (MIT, Cardano Foundation). No ledger written.
15. `git status --porcelain <unit dir>` → empty; `git log --oneline -1 -- <artifact>` → `6697c680e`; `git rev-parse HEAD` / `branch --show-current` → `6697c680e…` / `integration/corpus-idiomatic-translation-20260917`.
16. `grep -n 'purpose_seen|plutus_seen|purpose_of_string' src/pascard/parser.mly` → :531, :802-833 (header clauses genuinely parsed; exit 0 is real evidence).
17. Prior w1-r1 pascard dossier (CU-001) lane-id/date disposition — read for campaign-consistency only, after my own analysis.

## What I did NOT check

- **No build, no `dune`, no `make`** (forbidden by the ask). I ran only the pre-existing installed binary `_build/install/default/bin/pascard`; I did not verify when or from which tree it was built — "not stale" rests on it producing a correct located AST for this file.
- **No compilation, no UPLC generation, no execution, no cost measurement.** Parse-level evidence only; the campaign makes no semantic-equivalence claim and I assert none.
- **No corpus code executed** (plan I-5) — corpus files were read and hashed only.
- The lane's internal process claims (that it re-verified provenance, ran no parser, took its pins from the work order) are unfalsifiable from the repo; my verdict rests on the recorded **values** being correct and unit-consistent.
- I did not review the four sibling artifacts (`.abas`, `.cabol`, `.clog`, `.karda`) — their verdicts belong to their own reviewers; I read the `.cabol` artifact only to verify this artifact's cross-reference claims about it.
- I did not re-derive the other languages' LIMITATIONS sections beyond the sentences this artifact's header cites.
- I did not resolve the pin over the network or audit the corpus bundle's own digests against `campaign.lock.json` (Stage 0 exit is recorded; outside this review).
- I did not check `FAMILY-CONTRACT-COVERAGE.md` / `LANGUAGE-READINESS.md` / locked-surface migration dossiers (outside scope), and I wrote nothing outside this dossier directory.
