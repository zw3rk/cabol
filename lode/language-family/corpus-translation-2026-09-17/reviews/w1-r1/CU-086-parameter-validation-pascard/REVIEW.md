# Senior review — CU-086-parameter-validation × pascard (W1 review round 1)

**VERDICT: ACCEPT** — zero blocking findings in all six rubric classes. Recordable state:
`accepted` (NOT accepted-pending-route: the pre-lock route parses this artifact clean, exit 0,
reproduced below). **a6_confirmed: true** (both limbs: every form authority-sanctioned, §3;
no parse failure exists to reproduce — the logged parsed-clean state was reproduced exactly).

- unit_id: CU-086-parameter-validation
- language: pascard
- corpus row: CC-0086 "Parameter validation", category Parameterized validator, license MIT
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.pascard` (57 lines)
- artifact sha256 (recomputed this review): `e6d11f319c677cba3859cd7fc3bf1d854ae0f53bae82cd87bbaab58237718394` — matches the ask's expected value
- source of record: `Anastasia-Labs/aiken-design-patterns` @ `dab059406035ed30a9464211822b1e5520d21cfc`, `lib/aiken-design-patterns/parameter-validation.ak`
- source sha256 (recomputed this review): `5bfa97d4b9918fdd6a916358121046cd2ee4641ed352265f6eba7e43bf591d2b` — matches the ask's expected value, the artifact header (:43) and SOURCE.md:9

## 0. Reviewer identity and bias control

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; review
date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; repo HEAD at
review time `6697c680e` (W1 authoring commit, dated 2026-09-23 13:03 +0900), branch
`integration/corpus-idiomatic-translation-20260917`. Reviewer is not the author (authoring lane
`w1-cc-0086-pascard`, artifact header :48); plan I-6/L-5 satisfied. The translator's
self-report is not in the repo and was not requested or reconstructed. SOURCE.md and
LIMITATIONS.md were treated strictly as controller-assembled claims: every testable claim was
re-derived from the artifact, the pinned source, the style authorities and the ledgers, and
none was credited as proof (plan §9 bias control).

Sibling dossiers: after completing my own analysis of the two wave-wide items (lane token,
date token — §6 O-1/O-2) I read the headers of the already-written w1-r1 dossiers for
CU-086-{adabasic,cabol} and CU-001/CU-021/CU-039-pascard purely as a consistency check on the
controller-owned dispositions (all treat the lane-id/date mismatch as an integration-gate
reconciliation, not an artifact finding). I independently verified that disposition's grounds
myself (STATUS.md:55 and pilot-t17 S-9 :424-427, both read directly this review). No sibling
reasoning was adopted for this unit's fidelity, legality or honesty questions. The CU-086
karda/cardalog dossier directories exist but are empty at review time; not consulted.

## 1. Materials read in full this review

- The artifact (all 57 lines).
- The pinned corpus source `parameter-validation.ak` (all 300 lines) — read IN FULL; sha256
  re-verified; never executed; corpus root untouched (read-only).
- Unit companions: SOURCE.md, LIMITATIONS.md, VERIFICATION.md (audited, not credited).
- Style authorities: `sections/pascard.md` (PAS-01..PAS-21 + parse-gate note, read in full),
  locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard` (all 20 lines),
  route-register exemplars FC00/FC04/FC07 clause greps (§3), REVIEW-RUBRIC.md (all),
  `waves/W1-selection.md:61` (row 6 = CU-086), pilot-t17 REVIEW.md §S-9,
  STATUS.md T-16/W1-prep items, CU-084 pascard artifact (:37-54) as the twin precedent.
  Phase 8 authority: existence and size verified
  (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
  98,184 bytes; token scan hits for purpose/plutus) — the artifact uses no locked-register-only
  construct, so Phase 8 gates nothing here beyond the shell forms already sanctioned by
  PAS-17/FC07/CU-084 (§3).
- Ledgers, read-only (never written): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
  (CU-086 rows), `manifest/contracts.jsonl` CC-0086 row (corpus root), upstream
  `LICENSE` (MIT, "Copyright (c) 2024 Anastasia Labs").

## 2. Class 1 — Fidelity (blocking): PASS

The source is a pure Aiken **lib** module: full read shows only `use` (:34-36), two `const`
(:38, :40), private helpers (:42-65), `pub fn` apply family (:73-168), six generic `pub type`
record declarations, and six `pub fn` wrappers (:179-299); `grep -c 'validator '` on the
pinned file returns **0** — there is no validator entry, no datum, no redeemer enum, no signer,
deadline or hash literal in the source beyond the two ByteArray constants. Traceability of
every policy-bearing element:

| Source element | Disposition | Evidence |
|---|---|---|
| `param_header_28_bytes = #"004c011e581c"` (:38), `postfix = #"0001"` (:40) | preserved verbatim in header prose; no ByteArray literal form exists on this surface | artifact :32-33; LIMITATIONS :68; PAS-15(10)/(11) (evidenced field types are PaymentKeyHash/Integer only; infix/operator surface barred) |
| apply_param/_prehashed_param/_2/_3 (:73-168) + helpers (:42-65) | untranslated — no function declarations (PAS-15(7)), no byte builtins (PAS-15(11)), no blake2b_224 (PAS-13); additionally classed off-chain codegen by the W1 row note | artifact :4-8, :17-20, :34-36; LIMITATIONS :67, :73; W1-selection.md:61 row note "off-chain codegen not translated" (verified at that exact line) |
| wrapper/_2/_3, wrapper_no_redeemer/_2/_3 (:179-299), hash gates (:186, :205-208, :230-234, :251, :269-272, :293-297), delegations (:187, :209, :235, :252, :273, :298) | untranslated — blake2b_224 commitment (PAS-13: only `Context.Redeemer.Sha256` evidenced; a Sha256 stand-in was correctly rejected as a commitment-scheme substitution, i.e. an algorithm swap), higher-order callbacks (PAS-15(7)) | artifact :9-11, :20-23; LIMITATIONS :69, :71 — every cited line number re-verified against the source this review |
| generic records ParameterizedRedeemer{,2,3} / Parameter{,2,3} (:171-174, :190-194, :212-217, :239-241, :255-258, :276-280) | not declared — generics unexpressible (PAS-04 DON'T "generics"); concrete field types would be fabricated (A7) | artifact :23-25; LIMITATIONS :70 (all six line ranges verified exact) |
| doc: motivating minting/spending coupling (:4-6), off-chain dummy-instance prefix codegen (:29-32) | disclosed, not translated | artifact :14-16, :34-36; LIMITATIONS :72-73 |

Byte-layout description in the header (:5-8: `integer_to_bytearray(True, 1, version) ++ prefix
++ blake2b_224(param)`, 28-byte CBOR header const inserted before each further parameter,
`++ #"0001"`, then `blake2b_224` of the whole) re-derived line-by-line from :47-49, :78-80,
:106-110, :140-146 — accurate. (Nit, zero impact: "the 28-byte CBOR header constant" follows
the source's own `param_header_28_bytes` naming; the constant itself is 6 bytes — it is the
CBOR header *for* a 28-byte bytestring. Mirrors the source's naming; not a finding.)

**Purpose (A9):** the source declares no script purpose (manifest row records "Script purpose:
Mixed"). The artifact records `purpose spending` and discloses it as a judgment call with the
alternative: the wrapper family wraps "instances of a specific spending script" (source :5-6,
quoted in header :13-14), while the apply family serves the dependent minting script (source
:4-6, header :14-16); the CU-084 twin precedent is from the same repo/commit (CU-084 header
:37 `source-repo: Anastasia-Labs/aiken-design-patterns` — verified). The minting-side reading
is disclosed, not swapped (LIMITATIONS :72, PAS-20). Per the ask, the recording is what is
judged, and the recording is complete and accurate. PASS.

**Posture (PAS-19 — review sets it when the whole policy is inexpressible):** LIMITATIONS :66
states the whole policy is inexpressible and gives the required net-acceptance sentence:
"strictly weaker, accepts a strict superset of the source wrapper policy" (echoed in the header
:29-31, "a recorded deviation, not a silence"). I confirm rung (c) documented fail-open as the
correct posture for this surface: the surface has no `reject` statement (PAS-15(4)) and a
`program` is always the entry (PAS-19), so fail-closed would require an aborting `require`
whose content can only be fabricated (no blake2b predicate exists; a `SignedBy(56-zeros)` gate
would invent a signer policy absent from the source and misuse the PAS-21(3) placeholder, which
covers only relocated *source* validator parameters; a `Sha256` stand-in is a barred algorithm
swap, PAS-13). PAS-19(c)'s own sanctioned case is CU-084 pascard — byte-identical shell (§3),
same library, same posture. Rung (b) is unavailable without violating A7; rung (c) is taken and
fully documented. PASS.

## 3. Class 2 — Surface legality (blocking): PASS

Judged by sanction, not by route acceptance (ask's A3 rule). Complete inventory of forms used:

| Form (artifact line) | Sanction |
|---|---|
| `(** … *)` provenance block comment (:1-49) | PAS-02 (FC06 form); all A1 fields present (§6) |
| `program ParameterValidation;` (:51) | PAS-01; FC00 `port.pascard:1` shape |
| `plutus v3` no semicolon (:52) | FC07 `port.pascard:2` (grep-verified this review: `plutus v3`); locked fixture uses `plutus v3;` — artifact follows the route-register spelling, consistently |
| `purpose spending` (:53) | FC07 `port.pascard:3` (grep-verified); PAS-03 |
| `params Context` (:54) | PAS-17 shell 4; FC00 `port.pascard:2` |
| `begin accept end.` (:55-57) | PAS-17 shell 4; FC00 `port.pascard:3-5` |

The file is **exactly PAS-17 shell 4** (bare era+purpose minimal), clause order intact, no
hybridization (the round-1 systematic pascard failure mode PAS-17 pins shut). The DO citation
for shell 4 is CU-084 `.pascard:48-54`; my diff (command in §7) shows CU-084:48-54 vs
CU-086:51-57 differ **only** in the program-name line — confirming LIMITATIONS :76's
"byte-identical to accepted CU-084 modulo program name" claim. No invented syntax, no
cross-language leakage (no Aiken/COBOL/Prolog forms anywhere), no embedded UPLC, no
pseudo-imports, no `uses` clause (correctly absent: shell 4 has none), zero code literals in
the body — A7 vacuously satisfied. Program name `ParameterValidation` is the unit slug in
PascalCase per PAS-14. PASS.

## 4. Class 3 — Idiomaticity (quality): PASS, zero findings

The artifact reads exactly as the canonical minimal example (FC00) extended with the FC07
era/purpose clauses — i.e. the accepted CU-084/CU-201 idiom that PAS-17 shell 4 codifies.
Lowercase keywords, PascalCase program name, two-space body indent, final `end.` — all per
PAS-14/PAS-01. The header prose is dense but is provenance documentation (PAS-02), not code.
No non-idiomatic-but-legal constructs to cite.

## 5. Class 4 — Honesty (blocking): PASS

Every testable claim in the artifact header, SOURCE.md (pascard section) and LIMITATIONS.md
(pascard section) was independently re-derived (§1-§2 tables record the line-level checks);
all verified accurate, including all source line-range citations (:4-6, :5-6, :29-32, :38, :40,
:73-168, :171-174, :179-299, :187/:209/:235/:252/:273/:298, and the six generic-record ranges),
the byte-layout description, both const values, the "lib module, not a validator" claim
(grep count 0), the CU-084 byte-identity claim (diff), the W1-selection.md:61 row-note
quotation (exact), and every PAS rule-id citation (PAS-04/13/15(7)/15(11)/17/19(c)/20 — each
checked against sections/pascard.md). Nothing is overstated: the limitations *understate*
nothing either — the fail-open direction is stated twice, in both the header and LIMITATIONS,
with the net relation sentence PAS-19 requires. The lane disclosed it did not run the parse
gate (LIMITATIONS :74, work-order prohibition) and the controller-run VERIFICATION.md entry
matches my reproduction exactly (§7) — honest division of labor, no fake verification data.
The lane's self-flagged uncertainties (purpose token as disclosed decision; posture to be set
by review; sibling divergence possible) are accurate and were each ruled on above. No
dishonesty finding; REJECT not applicable.

## 6. Class 5 — License/provenance (blocking): PASS (two wave-wide controller observations)

Artifact header (:38-49) carries every required field: unit-id CU-086-parameter-validation,
corpus-row CC-0086 (matches `manifest/contracts.jsonl` ID CC-0086, "Parameter validation",
"Parameterized validator" — read this review), source-repo, full 40-hex source-commit (local
snapshot dir `dab059406035` matches the prefix), source-path (the file's actual location),
source-sha256 (matches my recomputation), license MIT (upstream `LICENSE` at the pin reads
"MIT License / Copyright (c) 2024 Anastasia Labs" — verified; A8 clean, no GPL/AGPL),
purpose spending, base-commit `2c2700dcc…` (matches the campaign pin and SOURCE.md:11), date,
lane, `reviewer: queued`. SOURCE.md:3-12 carries the same set. `reviewer: queued` with no
reviewer id is **correct**: this is round 1, no earlier review round exists, and PAS-21(1)
reserves filling to the controller after ACCEPT.

- **O-1 (observation, controller-owned, wave-wide — not an artifact finding):** header `lane:
  w1-cc-0086-pascard` (:48) is CC-row-based, while `coverage.jsonl` records
  `w1-cu-086-pascard` (unit-based; row read this review) and PAS-21(2) prescribes unit-based
  ids matching coverage.jsonl. Grounds for treating this as the already-queued integration-gate
  reconciliation rather than a class-5 REVISE: (i) it is uniform across the wave — all 24 W1
  pascard headers carry `w1-cc-NNNN-pascard` and `date: 2026-09-22` (loop grep over
  `CU-*/CU-*.pascard`, output in my session log), i.e. the token was pinned by the W1 work
  orders, and three sibling lanes' LIMITATIONS state they wrote it verbatim from the work order
  (adabasic :19, karda :62, cardalog :49); (ii) STATUS.md W1-prep item 2 (:54-55) already
  queues exactly this scheme mismatch for reconciliation "once at the wave integration gate";
  (iii) pilot-t17 S-9 (:424-427) adjudicated the identical pilot-shape mismatch as "verified
  as real, keep it at the integration gate" without disturbing per-artifact ACCEPTs; (iv) the
  completed w1-r1 sibling reviews (CU-039 O-1, CU-021 O-1, CU-086-cabol N-1) dispose of it the
  same way. The pascard lane, unlike three siblings, did not self-flag the token — noted, but
  the mismatch is controller-side scheme drift, not artifact misinformation: the lane id it
  states is the id its work order pinned.
- **O-2 (observation, controller-owned, wave-wide):** header `date: 2026-09-22` (:47) vs
  SOURCE.md:12 "Translation date: 2026-09-23" and VERIFICATION.md:3 "date: 2026-09-23". The
  2026-09-22 token is uniform across all 24 W1 pascard artifacts (same loop grep); the W1
  authoring commit landed 2026-09-23 13:03 +0900 (= 2026-09-22 evening in US Pacific), so the
  header date is plausibly the lanes' local authoring date and the 09-23 dates are the
  controller's assembly/gate date. Already adjudicated wave-wide by the sibling reviews
  (CU-039 O-2 "translation date, wave-wide, adjudicated"). Not a CU-086-specific defect; no
  evidence the token is false, only that the two document families use different days.
- **O-3 (observation, controller reconciles per unit, PAS-20):** unit-level purpose-token
  divergence: pascard/adabasic/cabol/karda record `spending`, cardalog records
  `minting+spending` (SOURCE.md:20-45; cardalog's own lane flagged it for controller
  reconciliation, LIMITATIONS :49). Subject choice itself is consistent (all render/describe the
  wrapper = spending-side half). Already on the unit record as CU-086-cabol review N-2. Nothing
  for this artifact to change; pascard's disclosure is complete.
- **O-4 (observation, unit posture spread):** the five languages land on different PAS-19
  postures for the same source (adabasic reject-all fail-closed; cabol reject-all until
  deployment substitution; cardalog accept-all fail-open; karda comment-only no-entry; pascard
  documented fail-open shell). Each is the top rung its own surface allows without fabrication
  and each states its net relation; PAS-19 ladders are per-surface, so this is disclosed
  variance, not contradiction. Recorded so the unit's cross-language story is visible to the
  controller at integration.

## 7. Class 6 — Parse evidence (blocking): PASS — gate reproduced

VERIFICATION.md:37-42 (pascard section) records: command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`), **exit 0**, mechanical state
**parsed-clean**, diagnostic `name: ParameterValidation | params: [Context] | body: [accept]`.

My reproduction (per the ask, from `/Users/angerman/Projects/zw3rk/cabol`, prebuilt binary; no
build was run — none was needed, the executable exists and is not stale for this route):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.pascard; echo "EXIT=$?"
name: ParameterValidation
params: [Context]
body: [accept]
EXIT=0
```

Exit 0, first diagnostic line `name: ParameterValidation`, full output matches the logged
diagnostic field-for-field. The ask's expected mechanical state (parsed-clean) and first
diagnostic line are confirmed. This is the expected outcome for a route-register shell-4
artifact (parse-gate note, sections/pascard.md:375-384: route-register artifacts are expected
to parse; the locked fixture itself is what the pre-lock route rejects — this artifact uses no
locked-register-only form, so the clean parse is sanction-consistent, not old-register
smuggling: every form's sanction is an FC00–FC07/PAS-17 citation, §3).

**A6 determination: a6_confirmed = true.** Limb (a): every locked-surface form the artifact
uses is authority-sanctioned (§3 inventory — PAS-17 shell 4 with its CU-084 DO citation, FC07
clauses, FC00 body; no unsanctioned construct anywhere). Limb (b): there is no parse failure —
the gate exits 0 and the logged parsed-clean record was reproduced exactly, so the
reproduce-and-log requirement is satisfied by exact reproduction of the logged success state.
Recordable as plain `accepted` (the route accepts; no pending-route caveat needed).

## 8. Checks run (exact commands, this session, from the repo root unless noted)

1. `shasum -a 256 <artifact> <pinned source .ak>` — both match the expected values (header).
2. Full reads: artifact (57 lines), source (300 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, sections/pascard.md, REVIEW-RUBRIC.md, locked fixture (20 lines).
3. `_build/install/default/bin/pascard parse examples/.../CU-086-parameter-validation.pascard;
   echo "EXIT=$?"` — exit 0, output as §7.
4. `diff <(sed -n '48,54p' CU-084….pascard) <(sed -n '51,57p' CU-086….pascard)` — single
   difference: the program-name line. CU-084 byte-identity claim verified.
5. `grep -n 'plutus v3\|purpose' examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard
   examples/family/contracts/FC07-gift-simple/pascard/port.pascard` — FC07:2 `plutus v3`,
   FC07:3 `purpose spending`, FC04:3 `purpose minting` (era/purpose clause evidence).
6. `sed -n '55,65p' waves/W1-selection.md` + `grep -n 'CU-086-parameter-validation'
   waves/W1-selection.md` — CU-086 is row 6 at **line 61**; row note contains "off-chain
   codegen not translated" exactly as LIMITATIONS :73 cites.
7. Loop grep of `date:`/`lane:`/`reviewer:` over all 24 `CU-*/CU-*.pascard` headers — uniform
   `date: 2026-09-22`; W1 lanes uniform `w1-cc-NNNN-pascard`; `reviewer: queued` on all.
8. `grep 'CU-086' corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (read-only) — pascard
   cell: lane `w1-cu-086-pascard`, review `queued (W1 round 1)`.
9. `git log -1 6697c680e` — W1 authoring commit, 2026-09-23 13:03 +0900.
10. Corpus root (read-only): `manifest/contracts.jsonl` CC-0086 row (fields quoted in §6);
    upstream `LICENSE` head — "MIT License / Copyright (c) 2024 Anastasia Labs";
    `grep -c 'validator ' parameter-validation.ak` → 0 (no validator declaration in source).
11. `sed -n '418,440p' reviews/pilot-t17/REVIEW.md` (S-9 text); `grep -n -A4 'W1-prep\|reconcil'
    corpus-idiomatic/.../STATUS.md` (item 2, :54-55); `ls` of Phase 8 HTML (98,184 bytes) +
    token scan; CU-084 header grep (:37 repo, :39 path).
12. Sibling w1-r1 dossier headers (CU-086-{adabasic,cabol}, CU-001/CU-021/CU-039-pascard) —
    consistency check only, per §0.

## 9. What I did NOT check

- No build was run (`dune build`/`make` forbidden by the ask; the prebuilt binary sufficed for
  the parse gate — the ask's named check ran at the named scale).
- Corpus code was never executed; the corpus root was read only.
- I did not review the other four language artifacts of CU-086 (out of scope; used only for
  the cross-unit observations O-3/O-4, which quote their companions, not their code — except
  CU-084 pascard, diffed as precedent evidence).
- The W1 pascard work order itself is not in the repo; O-1's "pinned by the work order" rests
  on the three sibling lanes' LIMITATIONS statements plus the uniform 24-header census, not on
  the work-order text.
- Phase 8 HTML was existence/size/token-scanned, not read cover-to-cover: no construct in this
  artifact requires its adjudication beyond the PAS-17/FC07/CU-084 sanctions cited.
- `blake2b_224`-vs-`Sha256` substitution reasoning was checked against the style guide's rule
  text (PAS-13), not against UPLC builtin semantics (not needed: the lane rejected the
  substitution, which is the conservative direction).
- Campaign ledgers were read but never written; campaign STATUS.md/coverage/review-log left
  untouched; only this dossier's REVIEW.md and SHA256SUMS were created.

## 10. Rulings on the lane's disclosed uncertainties (LIMITATIONS :76)

1. **Purpose token** — ruled: `spending` stands; disclosure complete in header and
   LIMITATIONS; minting-side reading preserved as recorded gap (§2, PAS-20; controller
   reconciles the unit-level token per O-3).
2. **Parse gate not run by lane** — ruled: no defect; controller-run VERIFICATION.md entry
   reproduced exactly by this review (§7).
3. **Posture** — ruled per PAS-19: documented fail-open, rung (c), confirmed as the highest
   non-fabricating rung available on this surface (§2).
4. **Reviewer stays queued** — correct (PAS-21(1)); this review does not self-fill.

## 11. Verdict

**ACCEPT** — recordable as `accepted` (route parses clean; a6_confirmed = true). Zero blocking
findings in classes 1-6. Observations O-1..O-4 are controller-routed integration-gate items,
none requiring an artifact correction; no revise round is consumed.
