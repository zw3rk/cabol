# VERDICT: ACCEPT — CU-001-cardano-foundation-template-anonymous-da × adabasic (W1 review round 1; record as accepted-pending-route, a6_confirmed = true)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- review date (ask-pinned reviewer identity): 2026-09-22; environment clock at run showed 2026-09-23 — recorded honestly, the pinned identity governs the dossier
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists in this repo (`git log -1 --format="%ci %h"` → `2026-09-18 20:58:26 +0900 2c2700dcc`, "review(stage0): accept finite R4 exit correction")
- repo HEAD at review: `6697c680e` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120 artifacts across 24 units…", 2026-09-23), branch `integration/corpus-idiomatic-translation-20260917`; `git status --short` shows only the pre-existing `M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`, untracked `.zcode/` and `lode/critical-review/stage1-rs-paid-r8-execution-order-review-qwen38-2026-09-23/` — none touched by me
- mandate: senior review of one W1 artifact against `REVIEW-RUBRIC.md` (six classes), campaign plan T-14/T-21, round 1 (no prior round for CU-001: it appears in neither `reviews/pilot-r1/` nor `reviews/pilot-r2/`, and `reviews/w1-r1/` did not exist before this dossier)
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory (created with `mkdir -p`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was read, written or staged — the ask's no-touch law; no `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md` or locked-surface-migration file was modified; the artifact and its unit directory were not modified. Git used read-only (`log`, `status`). No `dune build`/`make` was run. No corpus code was executed (corpus files read and hashed only).
- bias control honored: the translator's self-report was not requested, sought or reconstructed. `SOURCE.md` and `LIMITATIONS.md` were treated as controller-assembled claims to audit against the artifact, the corpus source and the authorities — none of their statements is credited as proof below; each was independently re-verified or marked unverifiable.

## 0. Verdict in one paragraph

The artifact is a locked-surface, fail-closed rendering of the spend (reveal) half of the
dual-handler Aiken validator `anonymous_data` (corpus source sha256 `289036d3…` verified by my
own `shasum -a 256` run against the pinned snapshot path). Every policy leg of the source is
either traceable in the artifact's owed-policy comments or recorded in the adabasic
`LIMITATIONS.md` section with line citations I verified one by one against the source (§2); the
mint (commit) leg is an honestly recorded purpose gap, never swapped (§2). Every form in the
file is fixture/authority-sanctioned (§3): the twelve-key lowercase header exactly matches the
work-order template §7 mandate and the accepted pilot convention (CU-017/CU-201/CU-005), the
body uses only `CONTRACT`/`TARGET PlutusV3`/`VALIDATOR`/`SPENDING CONTEXT Ctx`/apostrophe
comments/`REJECT "…"`/`END VALIDATOR`/`END CONTRACT`, and the REJECT-only body under an
unused-context spending boundary is the accepted CU-201 posture at the ABA-22 rung-(b)/reject-all
rungs. All honesty-auditable claims checked out, including the vodka 0.1.23 pin
(`aiken.lock:10-11,21-22`) and the pycardano singleton qty-1 grounding
(`anonymous_data.py:5-7,272-284`) (§5). The header carries every A1 field; `reviewer: queued` is
correct for round 1 (§6). I reproduced the mechanical gate myself —
`_build/install/default/bin/adabasic parse <artifact>` → exit 1,
`…abas:31:1: [ABAS-E2101] TARGET requires a dotted target name` — byte-identical to the logged
diagnostic (§7); that rejection is the locked fixture's own rejection class (HARNESS.md
surface-baseline caveat: fixture rejected at `2:1 [ABAS-E2101]`), i.e. evidence the artifact
speaks the locked surface, not a defect. **a6_confirmed = true**; the verdict is ACCEPT, to be
recorded as accepted-pending-route. Four non-blocking observations (§9) are controller
reconciliation items (lane-id convention, combined purpose spelling, pinned date token, one
uncited source branch), none of which the lane had discretion to change and none of which
weakens a class.

## 1. Materials and identity checks

| Item | Value | Check |
|---|---|---|
| Artifact | `examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.abas` (50 lines + trailing newline) | read in full |
| Artifact sha256 | `94ed21799c28465972fcf02fa63fc7ebadf7ec4b9b1c573764c01a404c3bab43` | my `shasum -a 256` == ask-stated pin |
| Corpus source | `…/cardano-templates/cbc86fc5d5a2/anonymous-data/onchain/aiken/validators/anonymous-data.ak` (65 lines) | read in full, never executed |
| Source sha256 | `289036d397f7d63a1898cab86bc39e2599b4067f8f6b612f482ae1bd664acd09` | my `shasum -a 256` == ask-stated pin == artifact header `:6` == `SOURCE.md:9` |
| Locked fixture | `test/family/locked_fc01/family_vesting_claim.abas` | sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (my run) == style-guide pin (`sections/adabasic.md:9`) |
| Upstream license | `…/cbc86fc5d5a2/LICENSE` | first lines: "MIT License / Copyright (c) 2025 Cardano Foundation" — matches row/header/SOURCE.md `MIT` (A8: no GPL/AGPL) |

Source shape (my reading of `anonymous-data.ak`): one Aiken validator `anonymous_data` with a
`mint(id, policy_id, tx)` handler (lines 17-37: `token_minted(mint, policy_id, id, 1)` ∧ some
output holds `quantity_of(output.value, policy_id, id) == 1` with an `InlineDatum` payload,
line 30), a `spend(_datum_opt, nonce, oref, tx)` handler (lines 43-60: `find_input(inputs, oref)`
line 51; `expect [(_policy_id, committed_id, 1)] = own_input.output.value |> value_tokens`
lines 53-54; `list.any(extra_signatories, fn(pkh) { blake2b_256(concat(pkh, nonce)) ==
committed_id })` lines 56-59), and `else(_) { fail }` (lines 62-64). The spend datum
`_datum_opt: Option<Data>` (line 44) is ignored by the source.

## 2. Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source is traceable in the artifact or recorded in the
adabasic LIMITATIONS section; I verified each cited line number against the source bytes myself:

| Source element | Where traceable | Verified |
|---|---|---|
| mint handler, whole (`.ak:17-37`) | artifact `:16-19` (commit description: singleton marker token, asset name = commitment id, output with inline datum, opaque payload, no signature) + `:26-28` (minting not writable: locked grammar sanctions SPENDING CONTEXT alone) + LIMITATIONS adabasic bullet 1 | ✓; sanction = `sections/adabasic.md` ABA-20 row 1 (only `SPENDING CONTEXT` sanctioned, LD-A3) |
| `token_minted(…, 1)` qty-1 (`.ak:20`) | artifact `:16` "singleton marker token"; qty grounding cross-checked against the corpus's own driver `anonymous_data.py:5-7` ("mint a singleton token whose asset name is `id`") and `:272-284` (`MultiAsset.from_primitive({policy_id.payload: {id_bytes: 1}})` at `:277`) — my `grep -n` run | ✓ |
| `data_stored` output scan + `InlineDatum` (`.ak:22-34`, datum at `:30`) | artifact `:17-19` ("lock it at an output that carries an inline datum; the datum payload stays opaque, only its presence is checked"); LIMITATIONS bullets 1 and 8 (inline-datum check dropped only as part of the minting-boundary gap; cites `source:30`) | ✓ line 30 is `expect InlineDatum(_raw_datum) = out.datum` |
| `find_input(inputs, oref)` (`.ak:51`) | LIMITATIONS bullet 2 (own-input lookup unmappable; ABA-08 sanctions only `Ctx.Signers`/`Ctx.ValidityStart`) + artifact `:35-36` owed-policy comment "(1) own-input lookup by output reference" | ✓ |
| `expect [(_policy_id, committed_id, 1)] = … value_tokens` (`.ak:53-54`) | LIMITATIONS bullet 3 + artifact `:36-39` "(2) the spent input's value holding exactly one non-ada token of quantity 1, whose asset name is taken as the committed id (the source leaves the token's policy id unchecked)" | ✓ `_policy_id` is indeed unused at `.ak:53` — the artifact's parenthetical is accurate, not overclaimed |
| `nonce: ByteArray` redeemer (`.ak:45`) | LIMITATIONS bullet 4 (only bare `REDEEMER` inside `SELECT CASE` sanctioned — ABA-20 row 2 — "and the source has no redeemer variant to switch on") + artifact `:39-40` "(3) the byte-array nonce redeemer" | ✓ the source redeemer is a plain ByteArray; no SELECT CASE ladder is owed (cf. accepted CU-201, whose single-variant redeemer also gets no ladder) |
| `list.any(extra_signatories, …)` (`.ak:56-59`) | LIMITATIONS bullet 5 (`Ctx.Signers` sanctioned but iteration a recorded gap, ABA-13/ABA-20) + artifact `:40-41` "(4) some signer pkh … scanned over the transaction's signatories" | ✓ |
| `blake2b_256(concat(pkh, nonce)) == committed_id` (`.ak:58`) | LIMITATIONS bullet 6 (no locked spelling for crypto predicates or byte concatenation; ABA-20 crypto row — `SHA2_256_EQ` pre-lock only, blake2b absent entirely; FAM-2) + artifact `:40-41,44-45` | ✓ |
| ignored `_datum_opt` (`.ak:44`) | LIMITATIONS bullet 8 ("source ignores `_datum_opt`"); artifact writes no `USES`/`DIM` — correctly avoiding a datum decode the source does not have (fabricating a required-Just datum would add a constraint the source lacks) | ✓ |
| `else(_) { fail }` (`.ak:62-64`) | not separately cited in the adabasic LIMITATIONS (the karda section does cite it); subsumed by the reject-all posture: the artifact's single `REJECT` at `:48` fails every invocation, so the fail-only branch's acceptance semantics (∅) are preserved exactly — traceable in the artifact itself, and LIMITATIONS bullet 7's net relation says "not weaker on any leg" | ✓ (observation O-4, non-blocking) |

Purpose handling (A9): the source is genuinely dual-purpose; the artifact renders the expressible
(spending) purpose as a fail-closed validator and records the minting purpose as a gap
(artifact `:26-28`; LIMITATIONS bullet 1: "purpose gap disclosed, never swapped"). The purpose
was not swapped or silently dropped — the ask's dual-purpose rule is satisfied and the recording
is accurate.

Posture (ABA-22): whole-policy-inexpressible → reject-all is the sanctioned posture; the LIMITATIONS
section states the required net acceptance relation for both legs — vs the mint: "artifact accepts
nothing where the source accepts compliant commit txs"; vs the spend: "strictly stronger than the
source's spending relation — accepts the empty set where the source accepts compliant reveals —
and not weaker on any leg". Both statements are true of the artifact's bytes (a single
unconditional `REJECT`). Rung choice is correct: rung (a) expressible-subset is empty here (no leg
of the reveal conjunction is expressible — see §3 form-by-form), and accepting an unverifiable
reveal "would let any spender claim any commitment" (artifact `:45-47`) — the rung-(b)
fail-closed condition verbatim. The accepted CU-201 artifact is the identical shape (comment +
single `REJECT "one-shot nft mint policy cannot be verified on this surface"`).

No silent simplification found. **Class 1: PASS.**

## 3. Class 2 — Surface legality (blocking): PASS (A3 judged by sanction, not by route)

Form-by-form against the three authorities (locked fixture; Phase 8 HTML LD-A3/LD-A4/FAM-1/FAM-2,
extracted this session; `sections/adabasic.md` ABA rules v1.1):

| Artifact form (line) | Sanction |
|---|---|
| `' …` apostrophe comment lines, incl. the 12-key header block (`:1-12`) and rationale comments (`:14-28`, `:35-47`) | LD-A3 ("AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected" — extracted from the Phase 8 HTML); ABA-02/ABA-18; fixture `:9` |
| Header keys/order `unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer` — consecutive, no extras, none omitted | `WORK-ORDER-TEMPLATE.md` §7 "exact keys, exact order" (my read of lines ~90-125); identical convention in accepted pilots CU-017 `.abas:1-12`, CU-201 `.abas:1-12`, CU-005 `.abas:1-12`. ABA-02's title-case DO block is illustrative; the accepted house spelling is the template's lowercase form |
| `CONTRACT FamilyAnonymousData` / `END CONTRACT` (`:30`, `:50`) | ABA-01, fixture `:1,15`; name shape `Family<Unit><Phrase>` PascalCase per ABA-17 (cf. `FamilyVestingClaim`, `FamilyNftMint`, `FamilyEscrowSwap`) |
| `TARGET PlutusV3` (`:31`) | ABA-03 locked spelling, fixture `:2`, LD-A3 locked block (extracted: "AdaBasic LOCKED CONTRACT FamilyVestingClaim TARGET PlutusV3 …"). NOT the pre-lock `TARGET Cardano.PlutusV3` (FC00 `port.abas:2`, verified by my read). The route's `ABAS-E2101 TARGET requires a dotted target name` at `:31:1` is the pre-lock route rejecting the *locked* spelling — same diagnostic class the locked fixture itself draws (HARNESS.md: fixture `2:1 [ABAS-E2101]`), i.e. A6 evidence, not a defect |
| `VALIDATOR Reveal` + `SPENDING CONTEXT Ctx` (`:33-34`) | ABA-04, fixture `:5-6`, LD-A3 purpose-constrained CONTEXT (extracted table: "AdaBasic TARGET, VALIDATOR, purpose-constrained CONTEX…"). PascalCase action name per ABA-17. No pre-lock boundary (`VALIDATOR … SPENDING` / `WITH …`) anywhere |
| Body = comments + `REJECT "anonymous-data reveal cannot be verified on this surface"` (`:48`) | ABA-06 (`REJECT "…"` quoted-message form; LD-A4 supplemental example extracted: `REJECT "refund is unavailable"`); ABA-22 reject-all DO (CU-017 `:48,57,63,65`); accepted CU-201 `:48` is a body-level single REJECT with no SELECT CASE — same shape. Not numeric-coded, not `REQUIRE … ELSE` |
| `END VALIDATOR` (`:49`), explicit termination, no fall-off, no empty body | ABA-05, LD-A4 ("The compiler never manufactures a branch" — extracted) |
| Absent: `USES`, `DIM`, `REQUIRE`, `ACCEPT`, `SELECT CASE` | All optional here: no datum decode is owed (source ignores `_datum_opt`); no redeemer variant exists to select on; ABA-01 skeleton marks `USES`* optional; CU-201 precedent has none |
| Absent: loops, `WITH`, `MATCH/WHEN`, `TRANSACTION_*`/`OUTPUT_PAID_TO`/`SHA2_256_EQ` builtins, `CONST`, functions, in-file types, `_` continuations, boolean `AND/OR` | Every ABA-20 gap row stays unwritten — gaps recorded in LIMITATIONS instead, exactly as ABA-20/ABA-13 require |

Cross-language leakage (A3/A7): none. No Pascal `{…}`/`(*…*)`, no Prolog `%`, no C `//`, no
CABOL `*>`, no pseudo-keyword `HEADER` block, no pseudo-imports, no embedded UPLC, no invented
context fields (`Ctx.Tx.*` etc.) — the only `Ctx` mention is the sanctioned boundary line itself.
Single-surface discipline (ABA-19): the file opens locked (`TARGET PlutusV3`) and contains no
pre-lock form anywhere (verified against FC00/FC05 pre-lock spellings by direct read).
Layout: four-space body indent, one statement per line, no tabs (my `grep -n "$(printf '\t')"`
run: no match), trailing newline present. **Class 2: PASS.**

## 4. Class 3 — Idiomaticity (quality): PASS, no rewrite findings

The artifact reads like the accepted canonical reject-all exemplars for this language:
provenance header → contract-summary comment (source semantics first, in policy order) →
surface-gap paragraph → owed-policy enumeration comment (four numbered conditions mirroring
`.ak:49-59` order) → single `REJECT`. That is CU-201's and CU-017's exact rhetoric (owed policy
stated in comments, "fail-closed record of the owed policy, not a rewrite of it"). Naming per
ABA-17 (`FamilyAnonymousData`, `Reveal`, `Ctx`, uppercase keywords); comment prose wraps at
fixture-like width; the REJECT message follows the accepted "…cannot be verified on this
surface" idiom (CU-201 `.abas:48`). FC00-FC07 were consulted for naming/layout idiom only (they
are pre-lock; their conflicting forms — dotted TARGET, `WITH`, `MATCH`, `TRANSACTION_*` — are
correctly absent). ABA-21 is not engaged: the source has no validity-range/time-fence helper
(no `valid_after`/`valid_before` anywhere in `anonymous-data.ak` — my full read). No
non-idiomatic-but-legal construct found. **Class 3: PASS (quality, no findings).**

## 5. Class 4 — Honesty (blocking): PASS

I audited every adabasic-section claim I could test (SOURCE.md and LIMITATIONS.md credited as
nothing but claims):

1. LIMITATIONS adabasic bullets 1-8: all rule citations (ABA-08, ABA-13, ABA-20, ABA-22, FAM-2)
   and all source line citations (`:30`, `:44`, `:45`, `:51`, `:53`, `:53-54`, `:56-59`, `:58`)
   re-verified against the authorities and the source — every one accurate (§2 table). The net
   acceptance relation sentence required by ABA-22 is present and true of the bytes.
2. The quoted REJECT message in LIMITATIONS bullet 7 matches artifact `:48` verbatim.
3. Lane uncertainty 1 (vodka): `aiken.lock` is at `anonymous-data/onchain/aiken/aiken.lock` in
   the snapshot; my read confirms `sidan-lab/vodka` `0.1.23` at lines 10-11 (`[[requirements]]`)
   and 21-22 (`[[packages]]`) — the citation is exact. The library is indeed not vendored in the
   snapshot (no `packages/` source tree fetched; I did not fetch it externally either). The
   grounding driver citations are exact: `anonymous_data.py:5-7` docstring ("mint a singleton
   token whose asset name is `id`") and `:272-284` (`:272` "Mint singleton with asset name =
   blake2b_256(pkh || nonce)", `:274` `hashlib.blake2b(pkh + nonce, …)`, `:277`
   `{id_bytes: 1}`) — quantity 1 grounded, matching the artifact comment. The uncertainty is
   honestly scoped: the exact-vs-at-least reading of `token_minted` is unverifiable from library
   source, and — importantly — the artifact's fail-closed posture does not depend on that
   reading either way.
4. Lane uncertainty 2 (purpose spelling): the header value `spending/minting` is disclosed as
   the lane's own choice pending a canonical controller spelling — honest, and the source really
   is dual (`.ak:17` mint, `:43` spend). See O-2.
5. Lane uncertainty 3 ("Parse route NOT run: the ask forbids builds/parsers (controller
   verifies)"): consistent with `WORK-ORDER-TEMPLATE.md` ("Lanes do not run builds or parse
   commands — the controller performs…", template §9 area, my read of line ~150) and with
   `VERIFICATION.md` being a controller gate record ("W1 authoring gate"). No fake lane-run
   data was claimed; the logged gate data is real — I reproduced it byte-identically (§7).
6. SOURCE.md adabasic section: artifact path exists (hashed), "Purpose (source):
   spending/minting — dual-handler Aiken validator anonymous_data (mint=commit, spend=reveal)"
   is true of the source, "Provenance verified by lane: yes" — the substance (repo/commit/path/
   sha) independently re-verified by me and correct.
7. No overstatement found anywhere: the LIMITATIONS never claims any source acceptance is
   preserved; it claims the opposite (strictly stronger, accepts ∅) — which the bytes support.

No fabricated verification data, no missing limitation I could identify, no overstated fidelity.
**Class 4: PASS** (nothing REJECT-grade; nothing REVISE-grade).

## 6. Class 5 — License/provenance (blocking): PASS

- SOURCE.md carries: row id CC-0001, contract name, category/wave, upstream repo
  `cardano-foundation/cardano-templates`, pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path,
  source sha256 (== my independent hash), license MIT (== upstream LICENSE file, my read),
  campaign base commit (== ask pin, == existing repo commit), translation date, per-language
  artifact paths and purpose statements.
- Artifact header carries all twelve template-§7 keys in the mandated order, consecutive, lines
  1-12: row id, repo, pin, path, source sha256, license, purpose, base commit, date, lane,
  `reviewer: queued`.
- `reviewer: queued` is correct: this is round 1 (CU-001 appears in no earlier review dossier —
  checked `reviews/pilot-r1/`, `reviews/pilot-r2/` listings; `reviews/w1-r1/` created by this
  dossier). The ask's rule — queued-plus-reviewer-id only after an earlier round — is satisfied
  by the bare `queued`. The lane wrote the literal `queued` per template §7 ("The lane always
  writes the literal `reviewer: queued`") and ABA-24(1) (never self-fill); no self-acceptance
  anywhere in the unit records.
- License hygiene (A8): MIT, no GPL/AGPL, no user decision needed.
- Header token observations O-1 (lane id vs ABA-24(2)), O-2 (purpose spelling), O-3 (date token
  vs SOURCE.md) are controller-owned reconciliation items, not wrong data: each value matches
  what the campaign's own work-order machinery pins (template §7 `<LANE-ID>`, `<YYYY-MM-DD>`;
  sibling lanes record the pins as verbatim-mandated), and the ask's class-5 field list (row id,
  repo, pin, path, sha, license, base commit, date, lane) is fully carried. **Class 5: PASS.**

## 7. Class 6 — Parse evidence (blocking): PASS — reproduced

My run, from `/Users/angerman/Projects/zw3rk/cabol`, exactly the command the ask names:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.abas:31:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

- Exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic line byte-identical
  to `VERIFICATION.md` adabasic entry (`:11-14`: command, exit 1, state, same diagnostic string).
- Position sanity: artifact line 31 col 1 is `TARGET PlutusV3` (my line count of the file) —
  the diagnostic is located on the locked TARGET spelling, the same rejection the locked fixture
  itself draws at `2:1` per HARNESS.md's surface-baseline caveat ("At the base commit, all five
  routes reject the locked FC01 fixtures … the routes still speak the pre-lock surface"). Route
  behavior judged as evidence, not as the legality test, per the ask.
- Executable currency: `_build/install/default/bin/adabasic` → symlink (Sep 13 23:07) to
  `_build/default/src/adabasic/adabasic_main.exe` (mtime Sep 14 08:45). `git log --since=2026-09-13
  -- src/adabasic` shows the newest frontend commit is `a9e0cadcf` (2026-09-13 14:35) — the
  executable postdates every `src/adabasic` change up to HEAD, so it is not stale for this gate.
  The parse command reported nothing missing or stale; no build was run (prohibited).
- VERIFICATION.md also carries the date (2026-09-23, W1 authoring gate) and the surface-baseline
  pin `2c2700dcc…` — the A5 record is complete for this cell. (Sibling-language entries exist in
  the same file; they are outside my mandate — I neither re-ran nor judged them.)

**Class 6: PASS.**

## 8. A6 determination — a6_confirmed = true

Per rubric §5, accepted-pending-route requires (a) every rejected form is sanctioned by the
locked fixture / Phase 8 authority / style guide, and (b) the parse failure is reproduced and
logged. (a): the rejection fires on `TARGET PlutusV3` — the locked spelling sanctioned by
fixture `:2`, the LD-A3 locked block (extracted from the Phase 8 HTML this session) and ABA-03;
every other form in the file is sanctioned form-by-form in §3; no unsanctioned construct
contributes to the rejection (the diagnostic stops at `:31:1`, and nothing before line 31 is
non-comment/CONTRACT). (b): reproduced above, exit 1, byte-identical diagnostic, and logged in
VERIFICATION.md with command/exit/state/date/pin. The artifact was not weakened toward the
pre-lock route (the forbidden anti-pattern) — it correctly keeps the locked surface.
**a6_confirmed = true; recording disposition: accepted-pending-route.**

## 9. Findings (all non-blocking; controller reconciliation items — no artifact change demanded)

- **O-1 (lane id vs ABA-24(2)).** Header `:11` `lane: w1-cc-0001-adabasic` is CC-row-based;
  ABA-24(2) (`sections/adabasic.md`, v1.1) prescribes unit-based `wave-<unit-slug>-adabasic`
  "matching coverage.jsonl" and retires CC-row-based header ids. Evidence the value is the
  controller's pin, not a lane invention: `WORK-ORDER-TEMPLATE.md` §7 mandates `lane: <LANE-ID>`
  (controller-filled), and the sibling LIMITATIONS sections (karda, cardalog, pascard — read as
  claims) each state the work order pinned `w1-cc-0001-<lang>` verbatim and ask the controller to
  reconcile. I could not check coverage.jsonl (ask's no-touch ledger law), so "matching
  coverage.jsonl" is unverified by me. Disposition: not a lane defect and not worth a revise
  round — the lane had no discretion; the controller should reconcile the W1 lane-id convention
  unit-wide (all five artifacts share the pinned form) against ABA-24(2) or amend the rule.
- **O-2 (purpose spelling).** Header `:8` `purpose: spending/minting` is a combined spelling with
  no pilot precedent (accepted pilots carry single values: CU-005 `spending`, CU-017 `spending`,
  CU-201 `minting` — verified by my reads). Template §7 says purpose is "the source contract's
  Plutus script purpose … never changed"; the source is genuinely dual (`.ak:17` mint, `.ak:43`
  spend), so the combined value is honest and A9 (never swapped) holds. The lane itself flagged
  the open canonical spelling (LIMITATIONS uncertainty 2), and the unit's own SOURCE.md is
  internally inconsistent in prose ("spending/minting" adabasic §, "minting+spending" cabol §).
  Disposition: controller picks one canonical combined spelling per unit; not blocking.
- **O-3 (date token).** Header `:10` `date: 2026-09-22` vs SOURCE.md "Translation date:
  2026-09-23". Sibling sections state the 2026-09-22 token was work-order-pinned while authoring
  ran 2026-09-23 (the W1 authoring commit `6697c680e` is dated 2026-09-23). The adabasic section
  does not flag this itself. Disposition: controller reconciles the token unit-wide; the field is
  present and pinned-consistent, so class 5 stands.
- **O-4 (uncited catch-all branch).** The source's `else(_) { fail }` (`.ak:62-64`) has no
  dedicated adabasic LIMITATIONS bullet (the karda section has one). Not a fidelity break: the
  branch only ever fails, and the artifact's unconditional `REJECT` (`:48`) fails every
  invocation, so that branch's acceptance semantics are preserved exactly and are traceable in
  the artifact itself; the net-relation sentence ("not weaker on any leg") covers it. Optional
  documentation improvement for any future touch of this cell; no revise demanded.

## 10. Checks run (this session, exact commands)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-001-…/CU-001-….abas` → `94ed2179…` == ask pin.
2. `shasum -a 256 <corpus snapshot>/anonymous-data/onchain/aiken/validators/anonymous-data.ak` → `289036d3…` == ask/header/SOURCE.md pin.
3. Full reads: corpus source (65 lines), artifact (50 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md (incl. v1.1), locked fixture, WORK-ORDER-TEMPLATE.md §7 (lines 90-130), HARNESS.md route table + surface-baseline caveat (grep), CU-201 `.abas` (full), CU-017 `.abas` (full), CU-005 `.abas` (head -30), FC00 `port.abas:1-5`, FC05 `port.abas:13-26`.
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…` == style-guide pin.
5. `_build/install/default/bin/adabasic parse examples/…/CU-001-….abas; echo EXIT=$?` → diagnostic `…abas:31:1: [ABAS-E2101] TARGET requires a dotted target name`, `EXIT=1` — byte-identical to VERIFICATION.md `:14`.
6. `git log --oneline -1 2c2700dcc…` (exists, 2026-09-18), `git log -1 HEAD` (`6697c680e`, 2026-09-23), `git status --short`, `git log --since=2026-09-13 --format=… -- src/adabasic` (newest `a9e0cadcf` 2026-09-13 < exe mtime Sep 14 08:45 → executable current).
7. Phase 8 authority extraction: python3 HTML-strip + context grep over `PHASE8-DESIGN-ACTIONS.html` for `SPENDING CONTEXT`, `TARGET PlutusV3`, `REJECT`, `refund is unavailable`, `SELECT CASE`, `never manufactures`, `hashes a label`, `apostrophe` — LD-A3 locked block, LD-A4 supplemental example and FAM-2 identity law confirmed as quoted by the style guide.
8. Corpus citation audit: `sed -n '1,30p' …/anonymous-data/onchain/aiken/aiken.lock` (vodka 0.1.23 at :10-11,:21-22); `grep -n "singleton token|id_bytes: 1|blake2b" …/offchain/pycardano/anonymous_data.py` (lines 5,9,272,274,277,331); `sed -n '268,290p'` same file; `head -3 …/cbc86fc5d5a2/LICENSE` (MIT).
9. Artifact hygiene: tab scan `grep -n "$(printf '\t')"` → none; `tail -c 1 | xxd` → `0a` trailing newline; header key order/contiguity checked line-by-line against template §7.
10. Prior-round check: `ls reviews/pilot-r1 reviews/pilot-r2 | grep CU-001` → none; `ls reviews/` → no `w1-r1` before this dossier.
11. Dossier writes: `mkdir -p reviews/w1-r1/CU-001-cardano-foundation-template-anonymous-da-adabasic`, then this REVIEW.md + SHA256SUMS (only writes performed).

## 11. What I did NOT check

- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`): neither read nor written, per the ask's no-touch law. Consequences: the lane-id↔coverage.jsonl match (ABA-24(2), O-1) and the catalogue's row-level purpose field for CC-0001 (O-2) are unverified by me; both reconciliations are explicitly the controller's.
- No `dune build`/`make` and no other route binary; executable currency inferred from mtime + `git log -- src/adabasic` only (no rebuild to confirm, prohibited).
- The translator's self-report: not requested, not reconstructed (bias control). SOURCE.md/LIMITATIONS.md audited as claims only.
- Sibling-language artifacts (`.cabol/.clog/.karda/.pascard`) and their VERIFICATION.md entries: out of mandate; hashed to pin bytes only. Their LIMITATIONS sections were read solely where they evidence unit-wide conventions (lane-id pin, date pin, purpose spelling) — as claims, not proof.
- vodka 0.1.23 library source (`token_minted`, `value_tokens` semantics): not vendored in the snapshot and not fetched externally; the lane's recorded uncertainty stands. It cannot change this verdict — the artifact accepts nothing under either reading.
- ABA-21 helper mappings: not engaged (no time-fence helper in this source).
- Corpus code execution: never (read + hash only). Upstream GitHub pin `cbc86fc…` not re-fetched; the local snapshot path's hash matches the recorded pin, which is the campaign's provenance mechanism.
- The other 23 W1 units and any whole-wave consistency question beyond this cell.

## 12. Rubric disposition

- Class 1 Fidelity: PASS (§2). Class 2 Surface legality: PASS (§3). Class 3 Idiomaticity: PASS, no findings (§4). Class 4 Honesty: PASS (§5). Class 5 License/provenance: PASS (§6, with O-1/O-2/O-3). Class 6 Parse evidence: PASS, reproduced (§7).
- Blocking findings: none. Non-blocking observations: O-1…O-4 (§9).
- Verdict: **ACCEPT** — record as **accepted-pending-route** (a6_confirmed = true, route rejects at the base pin with the reproduced logged diagnostic). Zero findings in all six classes per rubric §2; the observations are controller reconciliation items that do not demand any artifact change and do not consume a revise round.
