# REVIEW — CU-207-gimbalabs-helios-faucet × pascard (W1 round 2, FINAL revise round)

**Verdict: REVISE** — `a6_confirmed: false`

- unit_id: `CU-207-gimbalabs-helios-faucet`
- language: `pascard`
- corpus row: CC-0207 (Gimbalabs Helios faucet, Faucet / controlled distribution, MIT)
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.pascard`
- artifact sha256: `eafb20392e3e234d927d9d6da27514c206f0c37a4c28698eb47bb164bdb2cd42` (verified, matches the ask, LIMITATIONS:86, and `coverage.jsonl`)
- review round: W1 r2 (campaign plan T-21/L-5, FINAL revise round); revise rounds consumed: 2 of 2 (rubric §4 — a further failure after this round's correction is terminal)
- repo HEAD at review: `fccd5ef18fd99835c4a56497da0551b9ca217d13`

## Reviewer identity

Model `GLM-5.3-Flash` (Z.AI individual coding plan, the session model), fresh
context — interim reviewer per the user's 2026-09-23 directive while the
qwen3.8-max quota is exhausted (resets 2026-10-04). Date 2026-09-22 (ask);
campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer is
not the author and never saw the translator's self-report (rubric §3);
`SOURCE.md`/`LIMITATIONS.md` were treated as claims under audit and credited
as proof for nothing. Every finding below rests on a file I read or a command
I ran in this session.

## Headline

All four round-1 blocking corrections were applied exactly as prescribed —
F-1 option A verbatim, F-3's three recording updates, F-4's lane id, and the
gate was honestly re-run. But the round-1 prescription itself was unmeasured,
and the measured truth is now on the record: **the revised artifact fails the
base-commit route with `[PASC-E2306] context parameter "Context" is declared
but never read`** (reproduced this session, EXIT=1, first line
character-identical to `VERIFICATION.md:42`). The round-1 sketch said
"CU-032-exact" — real CU-032's body is `[require-cardano; accept]` and reads
the context; the sketch's bare-accept body made the artifact a **shell 3/4
splice** (typed `params Context: ScriptContext of FaucetDatum` + bare
`accept`), a form attested nowhere and rejected by a tested usage law of the
route surface itself (`src/pascard/parser.mly:1107-1124`, `check_script_usage`
fired from `finish_program`). CU-207 is the **only** E2306 hit among all 34
corpus pascard artifacts and all FC00–FC07 canonicals. The rejected form is
unsanctioned, so A6 shelter is unavailable and `a6_confirmed` is **false** —
the same rubric §5 logic as round 1's F-1, one level down.

This is REVISE, not REJECT: nothing is fabricated or hidden (the controller's
gate re-run recorded the true diagnostic), every other round-1 correction
verifies applied, and a **measured, exact, one-line-plus-one-line correction**
exists — round-1's own option B, PAS-17 shell 4, CU-084-exact, whose exact
text I parsed at EXIT=0 this session.

---

## Round-1 correction verification (blocking items first)

| R1 finding | Required | Applied? | Evidence |
|---|---|---|---|
| F-1 (blocking) | Replace unary action type + case with CU-032-exact shell 3 (option A, recommended) or CU-084-exact shell 4 (option B) | **Yes — option A, verbatim** | artifact :64-72 is character-identical to the R1 sketch (`program GimbalabsHeliosFaucet;` / `plutus v3` / `purpose spending` / `type FaucetDatum record withdrawalAmount:Integer` / `params Context: ScriptContext of FaucetDatum` / `redeemer _` / `begin` / `accept` / `end.`); `type FaucetAction = (Withdraw)` and the case are gone |
| F-2 (blocking) | Re-run the gate after F-1; record the true state; never `gate_verdict: OK` against an unsanctioned construct | **Gate re-run and honestly recorded; classification defect recurs** | `VERIFICATION.md:3` "regenerated after W1 revise round 1"; :40-42 record exit 1 + the E2306 diagnostic (≡ my reproduction); but :41 still reads `parse-rejected-route-prelock` and `coverage.jsonl` still carries `"parse_state": "parse-rejected-route-prelock"`, `"gate_verdict": "OK"` — see R2-F-2 |
| F-3 (blocking) | SPV6 → dropped capability gap in header + LIMITATIONS; net relation becomes SPV1..SPV6 unconditionally strictly weaker; record PAS-19 posture (c) documented fail-open with reasons | **Yes, all three** | header :13-21 (SPV6 gap, `redeemer _` accepts every redeemer value, no reject statement, PAS-15(4)); header :44-49 ("unconditionally strictly weaker … every transaction the source rejects through SPV1..SPV6 is accepted too"); LIMITATIONS:79 (SPV6 line with `faucet.hl:59` ref), :82 (net relation), :83 (posture (c) with the no-higher-rung reasoning) |
| F-4 | `lane: w1-cu-207-pascard` | **Yes** | artifact :61; `coverage.jsonl` row `"lane": "w1-cu-207-pascard"` — now matching |
| F-5 (quality) | Keep the datum record under option A; keep unread disclosure verbatim | **Yes** | :67 record kept; header :10-12 unread disclosure kept |
| F-7 (obs.) | Do not cite CU-201 as shape precedent; use CU-084/CU-032 | **Yes** | LIMITATIONS:88 uncertainty 1 states exactly this |
| F-9 (obs.) | Disclose the dropped one-shot.hl companion | **Yes** | LIMITATIONS:84 |
| F-6 (controller-side) | Substantiate or soften `SOURCE.md:45` "Provenance verified by lane: yes" for pascard | **Not applied** | SOURCE.md hash unchanged from round 1 (`6eec9205…`, = R1 SHA256SUMS :7); pascard LIMITATIONS (:71-88) still records no hash check. Carried as R2-F-4; substantively true (I verified the hash myself), non-blocking |
| F-8 (controller-side) | Clarify SOURCE.md translation-date label | **Not applied** | SOURCE.md:12 still `2026-09-23` vs header :60 `2026-09-22` (wave convention; R1 scored no finding). Carried in R2-F-4 |

## Class-by-class scores

### 1. Fidelity — PASS

I re-read the pinned source in full
(`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl`,
61 lines; sha256 verified `aff230e8…9d4f2c03` by my own `shasum`) and re-traced
every policy-bearing element against the revised artifact and its recordings:

- `spending faucet` :1 → `purpose spending` :66 ✓ (purpose never swapped).
- Datum `withdrawalAmount: Int`, `faucetTokenName: ByteArray` :3-6 → header
  :5-6, :10-12, :23-25; LIMITATIONS:73 ✓.
- Redeemer `Withdraw {senderPkh, accessTokenName}` :8-13 (single constructor)
  → header :6-7, :13-17, :21-23; LIMITATIONS:74 ✓.
- `#` consts :15-16 (digitless — verified by reading; no hex fabricated
  anywhere in the artifact) → header :8-9; LIMITATIONS:80 ✓.
- `outputs_locked_by(vHash)` :21 + `length == 1` :38, `get_current_input().value`
  :22, `outputs_sent_to(red.senderPkh)` :37 + `length >= 1` :39 → header
  :27-34; LIMITATIONS:75-78 ✓.
- SPV1 :44, SPV2 :45, SPV3 :46, SPV4 :47-53, SPV5 :38-39/:54-57, SPV6 :59 →
  LIMITATIONS:75-79, each with correct line refs (SPV6's `faucet.hl:59` is
  exact) ✓.
- `.trace("SPV…")` :44-46,52,56,59 dropped → LIMITATIONS:81 ✓.
- "The source has no signer or validity-interval constraint; none is added"
  (header :40-41) — re-confirmed: no `SignedBy`/signatories/time-range use in
  :1-61, and the artifact adds none ✓.
- Net relation (header :44-49, LIMITATIONS:82): sound — the source rejects on
  every SPV failure path (all `else => false`), the artifact accepts
  everything, so "unconditionally strictly weaker, modulo the recorded
  1-field-vs-2-field datum-ABI deviation (still unknown, disclosed)" is
  exactly right, and the deviation stays disclosed (LIMITATIONS:82, :88 u.3) ✓.
- Posture (c) documented fail-open with the no-higher-rung reasoning
  (LIMITATIONS:83) — PAS-19's procedural demand, met ✓.
- Companion `one-shot.hl` disclosed out-of-scope (LIMITATIONS:84) ✓.

No silent simplification. **PASS.**

### 2. Surface legality — FAIL (blocking) → R2-F-1

Every individual form is sanctioned — the preamble is PAS-17 shell 3
(`sections/pascard.md:447-451`: era+purpose, single-line record, typed params,
`redeemer _`, DO CU-032 `.pascard:40-49`; CU-148) and `accept` is shell 4's
body — but the **assembly is a splice**, which PAS-17's DON'T forbids
("Every accepted pilot pascard artifact is exactly one of shells 1–4",
`sections/pascard.md:452-455`). The typed-but-never-read context param is
attested nowhere: the locked fixture reads its typed ctx
(`test/family/locked_fc01/family_vesting_claim.pascard:4` declared, :11-18
read); FC07 reads it (`examples/family/contracts/FC07-gift-simple/pascard/port.pascard:5,8`);
CU-032 reads it (parse decode: `body: [require-cardano; accept]`, EXIT=0 this
session); my sweep of all 34 corpus artifacts + all FC canonicals found
exactly two failures — CU-201 (known R1 F-7, E2001) and **CU-207 (E2306, the
only one)**. Full evidence in R2-F-1. A6 unavailable (rubric §5(a) fails).

### 3. Idiomaticity — the splice is the finding (folded into R2-F-1)

Otherwise idiomatic: PAS-14 naming (`GimbalabsHeliosFaucet`, record fields
lowercase per source), PAS-02 header block with the full A1 field set,
lowercase keywords, single-line record spelling per PAS-17(3). Under the
R2-F-1 correction the artifact becomes CU-084-exact — idiomatic by
construction.

### 4. Honesty — PASS (no REJECT trigger); two recording updates required

Nothing fabricated, nothing overstated, no fake verification data: the
controller's gate re-run is recorded with the **true** diagnostic (my
reproduction is character-identical, EXIT=1), and the revise lane expressly
did not claim a clean parse (LIMITATIONS:88 u.4 defers the re-run to the
controller). Two non-blocking recording defects: LIMITATIONS:88 u.4's
"expected `parsed-clean` EXIT=0 per the reviewer's CU-032/CU-084 control
parses" is a prediction **falsified by the gate now on record** and must be
updated with the actual E2306 outcome (R2-F-3); `SOURCE.md:45`'s
"Provenance verified by lane: yes" remains unsubstantiated by the pascard
lane's own record (R1 F-6, carried — substantively true, I re-verified the
hash myself).

### 5. License/provenance — PASS

Verified against my own runs and the ledgers (read-only): `corpus-row:
CC-0207`, `source-repo`/`source-commit`/`source-path` (:53-55) ≡
`catalogue-map.jsonl` CC-0207 row; `source-sha256` :56 ≡ my `shasum` output ≡
catalogue row; `license: MIT` (:57, A8 clean — no GPL/AGPL); `purpose:
spending` (:58); `base-commit` :59 ≡ ask; `date: 2026-09-22` :60 (wave
convention, R1 F-8 reconciled); `lane: w1-cu-207-pascard` :61 ≡ coverage.jsonl
(R1 F-4 applied). `reviewer: queued` :62 conforms to PAS-21(1)
(`sections/pascard.md:519-520`: written `queued` by lanes, filled ONLY by the
controller after ACCEPT); a wave-wide survey found **no** pascard artifact
carrying any queued-plus-reviewer form (34/34 read `queued`), so the ask's
queued-plus-reviewer-id convention has no wave exemplar to judge against —
nothing for a lane to self-fill, and the controller fills post-ACCEPT.

### 6. Parse evidence — logging PASS, disposition FAIL (blocking) → R2-F-2

The ask's named gate was reproduced exactly
(`_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.pascard`
→ EXIT=1, single diagnostic at `68:8` `[PASC-E2306]`, character-identical to
`VERIFICATION.md:42` and truncated-identical to the coverage.jsonl row).
Logging is therefore faithful. The **classification** is wrong again:
`parse-rejected-route-prelock` (VERIFICATION.md:41, coverage.jsonl) is defined
by `HARNESS.md:44-56` + the parse-gate note (`sections/pascard.md:377-384`)
for **locked-register** artifacts the pre-lock route rejects — signature
`2:5 [PASC-E2001]`, which I re-reproduced this session — while
"Route-register artifacts (PAS-01 minimal shell + FC00–FC07 forms) are
expected to parse." This artifact is route-register and fails its **own
register's usage law**. With the form unsanctioned, `accepted-pending-route`
is unavailable and `gate_verdict: OK` must not stand.

---

## Findings

### R2-F-1 — BLOCKING (class 2, surface legality): shell 3/4 splice — typed context param declared but never read; sole E2306 in the wave

**Location:** `.pascard:67-72` — `params Context: ScriptContext of FaucetDatum`
(:68, col 8 is where the law anchors) with body `accept` (:71).

**The rejection is reproduced and is not the pre-lock phenomenon.**

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.pascard
…pascard:68:8: error: [PASC-E2306] context parameter "Context" is declared but never read: require Context.Tx.SignedBy(…) / Context.Validity.StartsAtOrAfter(…) names it, or drop the script-argument binding
EXIT=1
```

**The route is the base-commit route.** `git diff --stat
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD -- src/` → empty;
`git log --oneline 6697c680e..HEAD -- src/` → empty (no src change since the
round-1 measurement); `git merge-base --is-ancestor <base> HEAD` → YES;
`find src/pascard -type f -newer _build/default/src/pascard/pascard_main.exe`
→ 0 files. The binary that produces E2306 is the same binary round 1 used —
so the divergence from round 1 is **the artifact**, not the route.

**The law is a tested usage rule of the route surface itself.**
`src/pascard/parser.mly:1107-1124` (`check_script_usage`, "Called from
[finish_program], after the whole body has parsed"): a script-record program
(typed `params X: ScriptContext of D` — what sets `current_script_record`)
whose body never reads the context fails E2306; the message itself prescribes
"or drop the script-argument binding". The sibling rules at :1240-1295
(E2308) show what a sanctioned "read" is — `Context.Tx.SignedBy(…)` /
`Context.Validity.StartsAtOrAfter(…)` over the datum or the redeemer binding,
with literal signers and fabricated operands explicitly rejected — and no
such read can be added here without fabricating policy the source does not
have (no signer, no time constraint in `faucet.hl:1-61`; R1 F-3's PAS-03
DON'T/A7 reasoning carries over unchanged).

**No authority sanctions the form.** Locked fixture declares typed ctx :4 and
reads it :11-18. FC07 declares :5 and reads :8. CU-032 declares :44 and reads
(`body: [require-cardano; accept]`, EXIT=0). CU-148 declares :42 and parses
clean. My sweep: all 34 corpus pascard artifacts + all FC canonicals parsed —
failures exactly CU-201 (E2001, known) and CU-207 (E2306, unique). PAS-17's
DON'T (`sections/pascard.md:452-455`) forbids exactly this kind of splice.

**Root cause (process note, not blame):** round 1's option-A sketch took
CU-032's *preamble* as "exact" but replaced its require-bearing body with
bare `accept`; round 1 disclosed the sketch was never parsed ("the exact
CU-207 text after substitution is unmeasured"). The revise lane applied it
faithfully; the controller's re-run caught the result. The measurement gap is
now closed — by me, this session.

**Exact correction (single path; this is round-1 option B, PAS-17 shell 4,
CU-084-exact — measured EXIT=0 this session at
`examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.pascard:48-54`):**

1. Delete `.pascard:67` (`type FaucetDatum record withdrawalAmount:Integer`).
2. Change `.pascard:68` to `params Context`.

Resulting program text (parsed by me via a stdin probe — no file written —
`name: GimbalabsHeliosFaucet / params: [Context] / body: [accept]`, **EXIT=0**):

```pascard
program GimbalabsHeliosFaucet;
plutus v3
purpose spending
params Context
begin
  accept
end.
```

3. Header recording updates forced by the edit: :3-4 "PAS-17 shell 3
   (CU-032-exact) with the redeemer declared unconstrained (`redeemer _`)"
   → "PAS-17 shell 4 (CU-084-exact)" and drop the `redeemer _` clause mention
   (no redeemer clause remains; the unconstrained-redeemer substance lives in
   the SPV6 gap entry :17-21 and LIMITATIONS:74/:79, which stay). The
   datum/redeemer source-description prose (:5-9) stays accurate as prose;
   :10-12's "typed Integer but unread" now describes the source field's
   treatment (declared nowhere on this surface, recorded in prose).
4. Do **not** use the keep-record variant (`params Context` bare with the
   record retained) — I probe-measured it EXIT=0, but it is a shell 4/2
   splice, unsanctioned by PAS-17's DON'T. Do not add a require to satisfy
   E2306 — that fabricates policy (PAS-03 DON'T, A7) and E2308 bars the
   literal operands anyway.
5. After the edit, re-run the gate; the corrected shape is measured EXIT=0.
   Record `parsed-clean` per VERIFICATION.md's own law (:6-7) — disposition
   becomes plain `accepted` (parse clean), **not** accepted-pending-route and
   not A6. Update LIMITATIONS:86's revision note and sha256s, and apply
   R2-F-3.

If this corrected artifact still fails the gate, rubric §4 makes the next
outcome terminal (REJECT + escalation) — but I measured the target shape, so
that should not occur.

### R2-F-2 — BLOCKING (class 6, parse-evidence disposition): `parse-rejected-route-prelock` / `gate_verdict: OK` misclassify a route-register usage failure, and A6 is unavailable

`VERIFICATION.md:41` and the coverage.jsonl row (`"parse_state":
"parse-rejected-route-prelock"`, `"gate_verdict": "OK"`,
`"state": "mechanical-gate-passed"`) repeat the round-1 F-2 classification
defect on the new rejection. Per `HARNESS.md:44-56` and
`sections/pascard.md:377-384`, that state is for **locked-register** artifacts
rejected by the pre-lock route (baseline signature `2:5 [PASC-E2001]` —
re-reproduced this session, EXIT=1). This artifact is route-register ("are
expected to parse", loc. cit.) and fails its own register's usage law on an
unsanctioned form; rubric §5 forbids crediting it, so `a6_confirmed = false`
and `accepted-pending-route` is unavailable. **Correction:** apply R2-F-1,
re-run the gate (expect EXIT=0), and record `parsed-clean` in VERIFICATION.md
and coverage.jsonl; `gate_verdict: OK` may stand only against the corrected,
parse-clean artifact. If a pre-correction rejection row is retained for
history, its state must not read `parse-rejected-route-prelock`.

### R2-F-3 — class 4 (recording, non-blocking): LIMITATIONS uncertainty 4 carries a prediction the recorded gate has falsified

LIMITATIONS:88 u.4: "expected `parsed-clean` EXIT=0 per the reviewer's
CU-032/CU-084 control parses". The controller's own re-run (VERIFICATION.md:40-42,
regenerated 2026-09-23) recorded EXIT=1 E2306, so the expectation is now known
false and the text reads as if the artifact parses clean. It was honest when
written (the lane ran no gate and deferred to the controller) and the
authoritative gate record is truthful, so this is not a class-4 REJECT — but
the correction must update u.4 to state the actual outcome (E2306 on the
post-r1 bytes; expected `parsed-clean` after R2-F-1) alongside the sha256
updates of R2-F-1(5).

### R2-F-4 — controller-side carry-overs from round 1 (non-blocking): SOURCE.md pascard row and date label

Round-1 F-6 (`SOURCE.md:45` "Provenance verified by lane: yes" for pascard,
unsubstantiated by the pascard lane's LIMITATIONS) and F-8 (SOURCE.md:12
"Translation date: 2026-09-23" vs header `date: 2026-09-22`) are unapplied —
SOURCE.md is byte-identical to round 1 (`6eec9205…`). Substantively sound (I
re-verified `aff230e8…` myself; the date split is wave convention per R1 F-8),
so they remain controller reconciliation items, not per-artifact blockers.

---

## Checks run (all executed in this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact → `eafb2039…2cd42` — **matches** the ask, LIMITATIONS:86, coverage.jsonl.
2. `shasum -a 256` on the pinned source `…/59037411336a/contracts/faucet.hl` → `aff230e8…f2c03` — **matches** the expected pin, header :56, SOURCE.md:9, catalogue-map.jsonl.
3. **The ask's named gate:** `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.pascard` → **EXIT=1**, single diagnostic `68:8 [PASC-E2306] context parameter "Context" is declared but never read: require Context.Tx.SignedBy(…) / Context.Validity.StartsAtOrAfter(…) names it, or drop the script-argument binding` — character-identical to VERIFICATION.md:42.
4. Control: locked fixture → EXIT=1, `2:5 [PASC-E2001]` (HARNESS.md baseline signature, re-reproduced).
5. Control: CU-032 pascard → **EXIT=0**, decode `body: [require-cardano; accept]` — the round-1 "CU-032-exact" control **reads its context**; the R1 sketch's bare-accept body was the unmeasured delta.
6. Control: CU-084 pascard → **EXIT=0**, decode `body: [accept]`, text :48-54 = the prescribed correction shape.
7. Whole-wave sweep: parsed all 34 `examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard` and all `examples/family/contracts/*/pascard/*.pascard` → failures exactly CU-201 (E2001 :36:39, known R1 F-7) and CU-207 (E2306, unique).
8. Typed-param survey: `grep -rln "params .*ScriptContext"` → CU-032:44, CU-148:42, CU-207:68 (+ FC07:5 `params Context: ScriptContext of GiftDatum`); FC07 body reads ctx at :8 (`require Context.Tx.SignedBy(Context.Datum.beneficiary); accept`).
9. Law location: `grep -rn "E2306" src/` → `src/pascard/parser.mly:1115`; read :1107-1124 (`check_script_usage`) and :1240-1295 (E2308 sanctioned-read rules); `grep -n script_ctx_used src/pascard/parser.mly` → set at :1253, :1286, :2011, :2641, :2985.
10. Route provenance: `git diff --stat 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD -- src/` → **empty**; `git log --oneline 6697c680e..HEAD -- src/` → **empty**; `git merge-base --is-ancestor <base> HEAD` → YES; `find src/pascard -type f -newer _build/default/src/pascard/pascard_main.exe` → 0 files; `git log --oneline --since=2026-09-14 -- src/pascard` → empty. Measured at the baseline pin (A5).
11. Correction measurement (no file written — `/dev/stdin` probes through the same binary): exact post-correction text (`program GimbalabsHeliosFaucet; plutus v3 purpose spending params Context begin accept end.`) → **EXIT=0**, `body: [accept]`; keep-record variant (`type FaucetDatum record withdrawalAmount:Integer` + bare `params Context`) → EXIT=0 but rejected as a splice per PAS-17 DON'T.
12. Read `faucet.hl` in full (61 lines); re-traced all policy elements (class-1 table); confirmed no signer/time constraint, digitless `#` consts, SPV line refs (SPV6=:59).
13. Authority reads: `REVIEW-RUBRIC.md` (80 lines, incl. §4 revise-round law, §5 A6), `sections/pascard.md` PAS-17 (:426-458 incl. DON'T), PAS-21 (:517-535), parse-gate note (:375-384), `HARNESS.md:38-80` (baseline evidence, A6 law), locked fixture (19 lines), FC07 `port.pascard`, CU-084/CU-032 texts.
14. Authority survey for an unread-typed-ctx sanction: `grep -io "E2306|never read|script-argument|params context"` over `PHASE8-DESIGN-ACTIONS.html` → only unrelated wall-clock "never read" hits; no Phase-8 write-up, and no fixture/FC/style-guide exemplar of the form.
15. Ledger reads (read-only, nothing written): coverage.jsonl CU-207-pascard row (sha/diagnostic/lane/`parse_state`/`gate_verdict` quoted above), catalogue-map.jsonl CC-0207 row, review-log.jsonl (round-1 pascard row present, `a6_confirmed: false`).
16. Wave reviewer-field survey: `grep -rh "reviewer:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard | sort | uniq -c` → 34/34 `queued` variants, no queued-plus form.
17. `git status --porcelain` on the unit directory → empty (artifact committed clean at review state).

## What I did NOT check

- **No build.** Per the ask I never ran `dune build` or `make`; the gate ran against the existing `_build` binary. Freshness is established by mtime + git-content reasoning (check 10), same method and same three non-pascard `src/parser` mtimes round 1 reported; not by a rebuild.
- **No execution/eval/compile of the artifact** — `parse` only. No UPLC, no execution units, no transaction-level behavior. The fail-open net relation is reasoned from the source and recorded text, not observed on-chain.
- **The stdin probes (checks 11) measured program text through the real binary but never produced a repo file**; the revise lane must still re-run the gate on the actual corrected file and record its own exit.
- **No corpus code executed, nothing written inside the corpus root**; the ledgers under `corpus-idiomatic/` were read only.
- **Route decode behavior for a source-shaped 2-field datum against the 1-field recorded ABI** — unknown, as the lane itself keeps disclosed (LIMITATIONS:88 u.3); under the correction the record is prose-only, and the caveat stays modulo-unknown.
- **The four sibling-language artifacts** — out of scope for this per-artifact verdict; their LIMITATIONS sections were read only where the pascard record cross-referenced them.
- **The other 33 W1 pascard artifacts** — swept only for the E2306/typed-param pattern (check 7-8) and the reviewer-field convention (check 16); none individually reviewed.
- **Ledgers untouched.** My only writes are `REVIEW.md` and `SHA256SUMS` in this dossier directory. No campaign ledger, no `src/`, `test/`, `Makefile`, `examples/` file — including the artifact under review — was modified.

## Verdict and disposition

**REVISE** — the second and final permitted revise round (rubric §4; the ask's
final-round law: REVISE only for a specific exact last-round correction, which
R2-F-1 provides and I measured at EXIT=0). Not REJECT: no class-4 break — the
controller's gate record is truthful, the revise lane applied every round-1
correction faithfully and hid nothing; the defect traces to an unmeasured
round-1 sketch, now measured.

The artifact may **not** be recorded `accepted` or `accepted-pending-route`
as it stands: `a6_confirmed = false` (rubric §5(a) — the rejected form is
unsanctioned; §5(b) is satisfied — reproduced and logged).

Must be fixed (exact): **R2-F-1** (shell 4, CU-084-exact: delete :67, `params
Context` at :68, header shell/redeemer wording, gate re-run → `parsed-clean`,
sha256 re-record) and **R2-F-2** (classification corrected accordingly).
Recording updates: **R2-F-3** (LIMITATIONS u.4 actual outcome). Controller
carry-overs: **R2-F-4** (SOURCE.md pascard row, date label). A fresh revise
lane takes this file; the original lanes are never resumed (rubric §4).
