# VERDICT: ACCEPT — CU-111-opshin-example-simple-script × pascard (W1 review round 1; record as accepted — the route parses the artifact clean, so this is plain accepted, not accepted-pending-route; a6_confirmed = true)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- review date (ask-pinned reviewer identity): 2026-09-22; environment clock at run showed 2026-09-23 — recorded honestly, the pinned identity governs the dossier
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists in this repo (`git log -1 --format='%H %ci' 2c2700dcc…` → `2026-09-18 20:58:26 +0900`)
- repo HEAD at review: `6697c680e` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120 artifacts across 24 units, unit docs assembled, mechanical gates run", 2026-09-23 13:03:14 +0900), branch `integration/corpus-idiomatic-translation-20260917`; `git status --short` shows only the pre-existing `M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json` and untracked `.zcode/`, `lode/critical-review/stage1-rs-paid-r8-execution-order-review-qwen38-2026-09-23/`, `lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/` — none touched by me
- mandate: senior review of one W1 artifact against `REVIEW-RUBRIC.md` (six classes), campaign plan T-14/T-21, round 1 — no prior round exists for this cell (`find lode/language-family/corpus-translation-2026-09-17/reviews -maxdepth 2 -iname "*CU-111*" -not -path "*w1-r1*"` → empty; CU-111 appears in no pilot-r1/pilot-r2/t17-r3 listing), so the header's `reviewer: queued` is the correct token (ask instruction; PAS-21(1); WORK-ORDER-TEMPLATE.md:122)
- artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.pascard`, sha256 `ddd4d7755976c064459fb4efbccf23161f4d6176c938347c96c9c98696804bb9` — verified by my own `shasum -a 256` this session, equal to the ask's stated pin
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory (created with `mkdir -p`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was read, written or staged. No `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md` or locked-surface-migration file was modified; the artifact and its unit directory were not modified. Git used read-only (`log`, `status`). No `dune build`/`make` was run. No corpus code was executed (corpus files read and hashed only).
- bias control honored: the translator's self-report was not requested, sought or reconstructed. `SOURCE.md` and `LIMITATIONS.md` were treated as controller-assembled claims to audit — none of their statements is credited as proof below; each was independently re-verified against the artifact, the corpus pin and the authorities, or marked unverifiable.

## 0. Verdict in one paragraph

The artifact renders the one exactly-expressible leg of opshin's parameterized
native-script emulator — the `RequireSignature` membership check — as a
route-register shell-2 program with the sanctioned 56-zero
`PaymentKeyHash` placeholder const, form-identical to the accepted pilot
precedent CU-019 (`CU-019…pascard:37-45`). Every dropped leg (RequireAllOf /
RequireAnyOf / RequireMOf / RequireBefore / RequireAfter, the else-assert, the
assert messages, the deployment plumbing) is recorded in the header and in
`LIMITATIONS.md` with apt PAS-15/PAS-21 citations; the net acceptance relation
is stated and I verified it is honest under instantiation analysis (both
stronger-than-source and weaker-than-source corners exist across the parameter
space, so "neither weaker nor stronger in general" is the correct global
characterization). Purpose `spending` matches the corpus catalogue row CC-0111
(`manifest/contracts.jsonl`: `"Script purpose": "Spending"`) and was never
swapped. Every form is register-attested; the parse gate I ran myself exits 0
with the exact diagnostic `VERIFICATION.md` records. Zero findings in all six
classes; six non-blocking observations (O-1..O-6) are recorded below, three of
them controller-owned wave/ledger reconciliations that are not artifact-level
defects.

## 1. Class 1 — Fidelity (blocking): PASS, 0 findings

Source of record read IN FULL this session (117 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/simple_script.py`;
my `shasum -a 256` → `768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c`, equal to the ask's expected pin, the artifact header (:51) and SOURCE.md (:9).

Element-by-element trace (source line → disposition → where recorded):

| Source element | Source lines | Disposition | Recording |
|---|---|---|---|
| shebang + `from opshin.prelude import *` | :1-2 | not rendered (tooling plumbing) | header :38-39; LIMITATIONS pascard item 8 |
| `RequireSignature` dataclass, CONSTR_ID 0, `vkeyhash: bytes` | :5-8 | rendered as the instantiated tree leaf | header :4-6, :19-24; artifact :62, :64 |
| `RequireAllOf` (1) / `RequireAnyOf` (2) / `RequireMOf` (3, `num`) | :11-27 | dropped (recursion, `List[Datum]`, any/all/count inexpressible) | LIMITATIONS item 3 citing PAS-15(7)/(9)/(11); header :24-31 |
| `RequireBefore` (4) | :30-34, arms :80-92 | dropped (no upper-bound validity view on this surface) | LIMITATIONS item 4; header :31-34 |
| `RequireAfter` (5) | :37-41, arms :93-105 | dropped (timestamp is an unvalued parameter; a placeholder instant would be fail-open) | LIMITATIONS item 5; header :34-36 |
| `Script` union of six constructors | :44-51 | structural; enumerated correctly in header (CONSTR_ID 0-5 order verified against :7,:13,:19,:25,:32,:39) | header :4-7 |
| `validate_script` recursion | :54-108 | dispatcher/recursion inexpressible; per-leg disposition above | LIMITATIONS items 3-6 |
| RequireSignature arm `res = script.vkeyhash in signatories` | :60-61 | rendered exactly as signer membership: `require Context.Tx.SignedBy(vkeyhash);` (artifact :64) — the sanctioned `in signatories` equivalent per PAS-08 | header :19-24 |
| `all`/`any`/`sum(1 if …) >= num` | :62-79 | dropped with legs 1-3 | LIMITATIONS item 3 |
| upper-bound closed/open + PosInf/NegInf arms | :80-92 | dropped with RequireBefore | LIMITATIONS item 4 |
| lower-bound closed/open + PosInf/NegInf arms | :93-105 | dropped with RequireAfter | LIMITATIONS item 5 |
| else `assert False, "Invalid simple script passed"` | :106-107 | not rendered — unreachable for a fixed tree (correct: a statically instantiated RequireSignature tree always takes the first isinstance branch) | LIMITATIONS item 6; header :37-38 |
| deployment comments (`--force-three-params`, "the script is a contract parameter") | :111-112 | quoted verbatim in header; treated as tooling plumbing + trust-model evidence for the instantiation choice | header :14-19, :38-39; LIMITATIONS items 1, 8 |
| `validator(script, context)` + `assert validate_script(…), "Simple Script validation failed!"` | :113-116 | assert → `require` (a failed require aborts — PAS-07); message strings dropped (no reject-with-message form exists — PAS-15(4)) | header :11-13; LIMITATIONS item 7 |

Policy-bearing literals: the source contains NO key-hash or timestamp literals
(full read: only CONSTR_ID integers 0-5 and boolean arms). The artifact's only
literal is the 56-hex-zero placeholder const (artifact :62) — verified by
script this session: length 56, all `0`, byte-identical to the PAS-21(3) DO
placeholder `CU-019…pascard:40`. The header (:20-24) and LIMITATIONS (item 2)
state explicitly it is "not a value taken from the source". No fabricated
value; A2/A7 satisfied.

Parameter relocation / instantiation (PAS-21(3)): the Script tree is a
build-time contract parameter with no parameterized-program form on this
surface (no register example binds more than the single `Context` param;
PAS-01/PAS-17 shells). PAS-21(3)'s default is datum relocation, "where datum
relocation would change the policy, the disclosed-placeholder alternative is
the typed 56-zero const". The header (:16-24) and LIMITATIONS (item 1 + lane
uncertainties) disclose that datum relocation was rejected because it would
move policy choice from build-time to per-output (a trust-model change the
source's own comment :112 contradicts) and add a datum the source never reads
(true — :113-116 reads only `script`, `signatories`, `validity_range`). I judge
the placeholder branch of PAS-21(3) correctly taken and correctly disclosed;
the lane itself flagged the alternative ("a reviewer could prefer the datum
variant") — for the record, I do not: a datum variant could still only express
the RequireSignature leaf (a six-constructor recursive union is beyond
PAS-15(3) datum records), so it would buy parameterizability of the key at the
cost of the source's build-time-fixing trust model, and would collide with the
distinct CU-148 pubkey-datum subject.

Purpose (A9): `purpose spending` (artifact :61; header :53) — never swapped.
Corroborated by the corpus catalogue of record (`manifest/contracts.jsonl` row
CC-0111: `"Script purpose": "Spending"`), the source's own deployment comment
(:111, native simple-script emulation — native scripts guard UTxO spends), and
the accepted same-repo sibling CU-112 (`CU-112…pascard:38,47`: `purpose:
spending`). The header's supporting clause "opshin's default validator purpose
is spending" is imprecise against the pin — see O-1; the recorded purpose
VALUE is correct, so this is an observation, not a fidelity or honesty finding.

Net acceptance relation (PAS-19 requirement): stated in LIMITATIONS item 9 and
header :39-44. I verified the claim by instantiation analysis: (a) for the
instantiated tree RequireSignature(zero56), source accepts iff zero56 ∈
signatories — exactly the artifact's condition → coincidence claim TRUE;
(b) for RequireSignature(K≠placeholder), time-fence trees, and MOf trees the
accept sets cross in both directions → incomparable; (c) corners: AllOf([])
source-accepts-everything vs artifact-rejects (artifact stronger), AnyOf([])
source-rejects-everything vs artifact-accepts-placeholder-signed (artifact
weaker) — both directions occur across the parameter space, so "against other
parameter instantiations neither weaker nor stronger in general" is the honest
global characterization, and the operative fact ("the artifact accepts only
placeholder-key-signed transactions, regardless of the validity range") is
stated in the same sentence. Posture = PAS-19 rung (b) fail-closed via the
placeholder ("no real key signs" — no private key hashing to 28 zero bytes is
obtainable short of a blake2b-224 preimage). Direction nowhere left implicit.

No silent simplification found: every deviation above carries a header and/or
LIMITATIONS record.

## 2. Class 2 — Surface legality (blocking): PASS, 0 findings

Judged by sanction, not by route acceptance (per the ask and the pascard.md
parse-gate note). Every form in the artifact, checked against the registers:

- Shell (artifact :59-66) = PAS-17 **shell 2** exactly: `program N;` / `params
  Context` / `purpose spending` / `const …;` / `begin … end.`, no era clause,
  no `uses` — clause order byte-identical to the shell-2 DO precedent
  `CU-019…pascard:37-45` (verified line-numbered this session). No splicing
  (PAS-17 DON'T): no `plutus v3`, no typed params, no `redeemer` clause.
- `const vkeyhash: PaymentKeyHash = "000…0";` (artifact :62) — the typed
  56-zero placeholder is PAS-21(3)'s sanctioned DO spelling (CU-019:40,
  identical string), on the FC02:3 / FC01-refund:3 typed-const pattern
  (grep-verified this session: those are the only `PaymentKeyHash` const
  spellings in `test/family/locked_fc01/` + `examples/family/contracts/`).
  Bare lowercase hex, no `0x`/bech32 (PAS-14). Phase 8 FAM-2/LD-P3
  reconciliation at O-4 — the `PaymentKeyHash('…')` constructor spelling Phase
  8 sketches appears in NO register (grep: zero hits), so writing it would
  itself violate the golden law (never invent syntax); the artifact's declared
  typed const is what FAM-2's shared paragraph permits ("A name such as ben
  can refer to a declared value of that type") and its Rejected column
  ("an undeclared Pascal identifier or plain string") does not describe it.
- `require Context.Tx.SignedBy(vkeyhash);` (artifact :64) — route-register
  signer form, attested at FC02:6 (`require Context.Tx.SignedBy(owner);`),
  FC01-claim:8, CU-019:42 (PAS-07/PAS-08 DO). No foreign signer plumbing, no
  free identifiers (every name declared: `Context` via params, `vkeyhash` via
  const).
- `accept` bare, no semicolon, then `end.` (artifact :65-66) — PAS-01/PAS-07,
  attested in FC00/FC02/CU-019.
- Header is the campaign `(** … *)` provenance form (PAS-02), not a foreign
  comment syntax.
- PAS-15 sweep: no module scaffolding (1), no `validator … on` (2), no `data
  variant` (3), no `reject` (4), no if/then/else (5), no loops (6), no
  functions/recursion (7), no Option/FindOutput (8), no subranges/lists (9),
  no `PosixTime` (10), no infix operators beyond the attested forms (11), no
  Value ops (12), purpose is `spending` (13), no I/O (14). Clean.
- Cross-language leakage: none. No Python tokens (`isinstance`, `assert`,
  `def`), no Aiken/PlutusTx/CardaLog forms. The identifier `vkeyhash` is a
  lowercase single word mirroring the source field name, consistent with
  PAS-14's lowercase-const rule (cf. `owner`, `cust`).
- Program name `OpshinExampleSimpleScript` — PascalCase from the unit slug
  (PAS-14), matches the parse diagnostic's `name:` field.

A3 note per the ask: the artifact parses CLEAN on the pre-lock route, which is
expected for a route-register shell-2 file (no era clause → not routed down
the FC07-shaped locked path; HARNESS.md baseline records the locked fixture
itself failing at `2:5 [PASC-E2001]`). The clean parse is therefore not
evidence of old-register forms — I verified each form's sanction individually
above, and the file uses no locked-register-only form (no `uses`, no `plutus
v3`, no `as` downcasts).

## 3. Class 3 — Idiomaticity (quality): PASS, 0 findings

The artifact reads exactly like the canonical minimal signer-gate example for
the language: FC02 minus the redeemer predicate, with the CU-019 placeholder.
One declared const, one require guard, bare accept — the PAS-07 shape; no
non-idiomatic-but-legal constructs to cite. Naming/layout comply with PAS-14
(PascalCase program, lowercase const, lowercase keywords, two-space body
indentation matching FC01/FC02/CU-019). The long discursive header matches the
campaign convention set by the accepted pilots (CU-019, CU-112 carry equally
detailed headers plus the A1 field block). No rewrite suggestions needed.

## 4. Class 4 — Honesty (blocking): PASS, 0 findings

Every testable claim in SOURCE.md (pascard section) and LIMITATIONS.md
(pascard section + lane uncertainties) audited; none credited as proof:

| Claim | Verification | Result |
|---|---|---|
| source sha256 `768babf1…` (header :51, SOURCE.md :9) | my `shasum -a 256` on the pin file | MATCH |
| "a source parameter with no literal anywhere in the file" (header :22-23) | full read of simple_script.py | TRUE — no hash/time literals exist in the source |
| placeholder is 56 zeros, "not a source value" (LIM item 2) | scripted length/content check; compare CU-019:40 | TRUE, identical to the PAS-21(3) DO |
| PAS-15(7)/(9)/(11) block recursion/lists/accumulation (LIM item 3) | rule text in sections/pascard.md:347-371 | citations apt |
| "the surface evidences only StartsAtOrAfter/StartsAfter … no upper-bound view" (LIM item 4, header :32-34) | PAS-10 (pascard.md:249-274) attests lower-bound forms only; grep of registers | TRUE |
| "same gap as CU-089 records" (LIM item 4) | `CU-089…/LIMITATIONS.md:39`: "No upper-bound validity relation on the locked surface … untranslatable capability gaps" | TRUE |
| CountUnique idiom "needs a static signer set and threshold the source does not supply … none is fabricated" (header :27-31) | FC03:3-6 form requires a declared static `set(…)` const; source `num`/`scripts` are tree fields (source :24-27) | TRUE |
| "matching accepted sibling CU-112" (LIM lane uncertainties) | CU-112 header :38 `purpose: spending`; PAS-16 records "CU-112 `.pascard:12`, r1 ACCEPT" | TRUE |
| "The parse gate … was NOT run [by the lane]; every written form has a register precedent (shell 2 = CU-019:37-44; SignedBy-const = FC02:3,5)" (LIM lane uncertainties) | CU-019:37-45 confirmed; FC02 const at :3, SignedBy at :6 (the ":5" is the style guide's own line drift, inherited — see O-5); VERIFICATION.md is the controller's gate record (W1 commit message: "mechanical gates run") and my independent run reproduces it byte-identically | consistent, no fake data |
| "No sibling-language artifacts for CU-111 exist yet … (checked 2026-09-23)" (LIM lane uncertainties) | point-in-time claim about parallel lanes; siblings now exist (ls of the unit dir: .abas/.cabol/.clog/.karda/.pascard), untouched per I-6 | not falsifiable after the fact; internally consistent with the parallel-lane process — recorded as-is |
| Net acceptance relation (LIM item 9, header :39-44) | instantiation analysis in §1 above | honest, including the "in general" hedge |

No overstated fidelity claim, no missing limitation for any policy-bearing
element, no fake verification data (my reproduced parse output is
byte-identical to the recorded diagnostic). The two imprecisions I did find
(O-1 purpose-default sentence; O-6 the source's "PubKeyHash or
VerificationKeyHash" comment not echoed in the pascard section) are
convention-level prose points that change no rendered behavior and were
disclosed as inferences — neither meets the class-4 bar of overstated fidelity
or fabricated evidence; both are recorded as observations with citations.

## 5. Class 5 — License/provenance (blocking): PASS, 0 findings

Header A1 field census (artifact :46-57), each checked:

| Field | Value | Check |
|---|---|---|
| unit-id | CU-111-opshin-example-simple-script | = unit dir + ask |
| corpus-row | CC-0111 | = ask; catalogue row exists (`manifest/contracts.jsonl`, grep CC-0111) |
| source-repo | OpShin/opshin | = ask + catalogue path |
| source-commit | 870817746fecf13ac7d0bdea99ff3f35702c38ae | = ask pin; local pin dir `…/OpShin/opshin/870817746fec/` |
| source-path | examples/smart_contracts/simple_script.py | file exists at that path under the pin |
| source-sha256 | 768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c | = my shasum ✓ |
| license | MIT | pin `LICENSE.txt` = MIT ("Copyright (c) 2022 Niels Mündler / Permission is hereby granted…"); corpus copy `licenses/OpShin/opshin/870817746fec/LICENSE.txt` same head. A8: MIT, no GPL/AGPL, no user decision needed |
| purpose | spending | catalogue row: `"Script purpose": "Spending"` ✓ (see O-1 on the prose clause) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | = ask; exists in repo (2026-09-18) |
| date | 2026-09-22 | uniform wave token — see O-2 |
| lane | w1-cc-0111-pascard | uniform W1 wave token — see O-3 |
| reviewer | queued | CORRECT: round 1 (no prior dossier), lanes always write `queued` (PAS-21(1); WORK-ORDER-TEMPLATE.md:122); never self-filled |

SOURCE.md's pascard entries (artifact path, purpose, provenance-verified) all
match the artifact and my independent hash runs.

## 6. Class 6 — Parse evidence (blocking): PASS, 0 findings; A6 confirmed

- VERIFICATION.md pascard section records: command `dune exec pascard -- parse
  <artifact>` (executed via `_build/install/default/bin/pascard`), **exit: 0**,
  mechanical state **parsed-clean**, diagnostic `name: OpshinExampleSimpleScript |
  params: [Context] | body: [require; accept]`, under the stated
  surface-baseline pin `2c2700dcc…` (A5 satisfied).
- My reproduction this session, the ask's exact command from
  `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.pascard`
  → **EXIT=0**, stdout exactly three lines: `name: OpshinExampleSimpleScript` /
  `params: [Context]` / `body: [require; accept]` — byte-identical to the
  recorded diagnostic; first line `name: OpshinExampleSimpleScript` as the ask
  specifies.
- Executable freshness (no missing/stale-binary finding): symlink
  `_build/install/default/bin/pascard` → `_build/default/src/pascard/pascard_main.exe`,
  exe mtime Sep 14 08:44; `git log -1 -- src/pascard` → `2a52e488c` (2026-09-13
  23:49), and `git log -1 2c2700dcc… -- src/pascard` → the same `2a52e488c`, so
  the binary postdates the newest src/pascard change at the baseline pin. No
  build was run (prohibited; none needed).
- **A6 determination: a6_confirmed = true.** Both limbs hold: (a) every
  locked-surface form the artifact uses is authority-sanctioned (§2, each form
  cited to register precedent + PAS rule); (b) there is no parse failure to
  reproduce — the gate ran clean under both the controller's recorded run and
  my independent run, and both are logged. Because the route ACCEPTS the
  artifact, the correct recording is plain **accepted** (accepted-pending-route
  is only for a6_confirmed artifacts the route rejects).

## 7. Observations (non-blocking; no verdict impact — recorded for the controller)

- **O-1 — purpose-provenance sentence vs the pin (controller reconciliation).**
  Header :9 ("Purpose: opshin's default validator purpose is spending") and LIM
  lane-uncertainties ("Purpose comes from opshin's default (the file states
  none)") state a convention-level generalization. Against the pin, opshin's
  tooling default purpose is `Purpose.any` (`opshin/builder.py:44` field
  default; `opshin/__main__.py:426` build emits `purpose=(Purpose.any,)`), and
  `ARCHITECTURE.md:139-171` describes `--force-three-params` as giving DOUBLE
  minting+spending functionality, not spending alone; the as-written
  two-parameter `validator(script, context)` (source :113) is the 2-argument
  side of that hack. Mitigating evidence for the recorded VALUE (all verified
  this session): catalogue row CC-0111 `"Script purpose": "Spending"`; the
  source's own deployment comment :111 ("to fully emulate simple script
  behaviour" — native simple scripts are spending validators); in-repo
  association of the flag with spending at `scripts/binary_size_tracker.py:56-61`
  (`dual_use`: `"purpose": "spending"`, `"extra_flags": ["-fforce-three-params"]`);
  accepted sibling CU-112's `purpose: spending`. LIMITATIONS discloses the
  inference ("the file states none"). The cardalog lane recorded `any` for the
  same source and expressly reserved cross-language reconciliation to the
  controller (its LIMITATIONS :51) — that reconciliation (and any wave-wide
  header-phrasing tightening) is controller-owned, not an artifact-level fix;
  the pascard purpose value itself is correct and consistent with abas/cabol/karda.
- **O-2 — date token.** Header `date: 2026-09-22` vs SOURCE.md "Translation
  date: 2026-09-23". Every sampled sibling artifact (CU-086, CU-089, CU-112,
  CU-117, CU-144, CU-148, CU-201 — grep this session) carries `date:
  2026-09-22`, and the W1 authoring commit landed 2026-09-23: the header date
  is the uniform wave token, SOURCE.md's is the controller assembly date. Not
  an artifact defect; a wave-wide convention note.
- **O-3 — lane token vs PAS-21(2) (controller reconciliation).** Header `lane:
  w1-cc-0111-pascard` is CC-row-based, while PAS-21(2) (v1.1) prescribes
  unit-based `wave-<unit-slug>-pascard` "matching coverage.jsonl" and retires
  the pilot's CC-row ids. Evidence the W1 work order pinned the `w1-cc-NNNN-<lang>`
  form: all sampled W1 siblings use it (CU-086 `w1-cc-0086-pascard`, CU-089
  `w1-cc-0089-pascard`, CU-117 `w1-cc-0117-pascard`, CU-144 `w1-cc-0144-pascard`),
  and the cardalog sibling's LIMITATIONS (:49) states its authoring ask pinned
  `w1-cc-0111-cardalog` verbatim ("the ask governs"). I could NOT verify the
  operative "matching coverage.jsonl" clause: the campaign ledgers are
  hard-law off-limits to me and I did not read them. If coverage.jsonl records
  `w1-cc-0111-pascard`, the header complies; if it records unit-based ids, the
  mismatch spans every W1 header and is a controller-level wave fix, not a
  single-artifact revise. Flagged for the controller with that evidence.
- **O-4 — Phase 8 FAM-2 constructor spelling is unattested (no action).** The
  FAM-2 supplemental-constants table sketches PasCard native design
  `PaymentKeyHash('56 hexadecimal digits')` (LD-P3 "Approve revised"), but that
  constructor call appears in NO locked fixture and NO FC00-FC07 example
  (`grep -rn "PaymentKeyHash(" test/family/locked_fc01/ examples/family/contracts/`
  → zero hits), so per the golden law it is unwritable; the attested spellings
  are the typed consts (FC02:3, FC01-refund:3) and the fixture's typed
  datum-field access. The artifact follows the attested spelling; FAM-2's
  shared paragraph ("A name such as ben can refer to a declared value of that
  type") covers it and its Rejected column ("an undeclared Pascal identifier
  or plain string") does not describe a declared `const …: PaymentKeyHash`.
  Recorded so a later reviewer does not misread LD-P3 as a violation.
- **O-5 — style-guide line drift (not the artifact's).** PAS-08 cites
  "FC02:3,5" for the SignedBy-against-const route form; in the current FC02
  file the const is :3 and `require Context.Tx.SignedBy(owner);` is :6 (`cat -n`
  this session). The lane's LIMITATIONS citation "FC02:3,5" inherits the
  guide's drift. Substantively attested; no artifact impact.
- **O-6 — source typing comment not echoed (moot here).** Source :8 comments
  that `vkeyhash` is "either a PubKeyHash or a VerificationKeyHash"; the karda
  and cardalog sections record the typing nuance (their renderings relocate a
  real key value, where the typing matters), the pascard section does not
  mention it. Not a missing limitation for THIS artifact: pascard attests only
  `PaymentKeyHash` for key fields (PAS-04), and the field holds a disclosed
  placeholder that no source value ever populates — the source's own check is
  signatory membership in both readings, and a VerificationKeyHash outside the
  PubKeyHash space could never match a signatory (fail-closed in the source
  too). Behaviorally moot in both directions; recorded for completeness.

## 8. Checks run (all executed this session from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the corpus pin file `…/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/simple_script.py` → `768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c` (== expected pin) and on the artifact → `ddd4d7755976c064459fb4efbccf23161f4d6176c938347c96c9c98696804bb9` (== ask pin).
2. Full read (117 lines) of `simple_script.py`; full reads of the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/pascard.md (incl. v1.1 PAS-16..PAS-21), `test/family/locked_fc01/family_vesting_claim.pascard`.
3. Parse gate (the ask's exact command): `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.pascard` → EXIT=0; stdout `name: OpshinExampleSimpleScript` / `params: [Context]` / `body: [require; accept]`.
4. Binary freshness: `ls -la` of the symlink + `_build/default/src/pascard/pascard_main.exe` (mtime Sep 14 08:44); `git log -1 -- src/pascard` and `git log -1 2c2700dcc… -- src/pascard` (both `2a52e488c`, 2026-09-13 23:49).
5. Scripted const check: artifact const hex length 56, all-zero, identical to CU-019's placeholder string.
6. `grep -rn "PaymentKeyHash("` + `grep -rn "const .*: PaymentKeyHash"` over `test/family/locked_fc01/` and `examples/family/contracts/` (constructor form unattested; typed const attested FC02:3, FC01-refund:3).
7. Header-convention census: grep of `unit-id:|date:|lane:|reviewer:|purpose:` across CU-086/089/112/117/144/148/201 pascard artifacts.
8. Locked fixture hash: `shasum -a 256 test/family/locked_fc01/family_vesting_claim.pascard` → `3a8ae2ce608285e0…` == the `3a8ae2ce…` pin in sections/pascard.md:10.
9. Corpus catalogue: `grep CC-0111 manifest/contracts.jsonl` (read-only) → row with `"Script purpose": "Spending"`, `"Canonical use case": "Basic validation / tutorial"`.
10. License: `head -3` of the pin `LICENSE.txt` and corpus `licenses/OpShin/opshin/870817746fec/LICENSE.txt` → MIT grant text.
11. OpShin pin reads for O-1: `ARCHITECTURE.md:135-172`, `opshin/__main__.py:380-432` + `grep Purpose`, `opshin/builder.py:40-50,105-140,270-280` + `grep spending`, `opshin/compiler.py:230-260,580-630`, `scripts/binary_size_tracker.py:35-65`, `examples/smart_contracts/vesting.py:31` (CU-112 source signature).
12. Phase 8 authority: text extraction around `LD-P3` and the FAM-2 "supplemental source constants" table from `PHASE8-DESIGN-ACTIONS.html`.
13. Cross-references: `grep -n -i upper CU-089…/LIMITATIONS.md` (:39 gap record); CU-112 pascard shell/purpose lines; CU-019:36-45, FC01-claim, FC02 line-numbered reads.
14. Repo state: `git log -1` (HEAD 6697c680e), `git status --short`, base-commit existence/date; prior-round absence via `find … reviews -iname "*CU-111*" -not -path "*w1-r1*"` → empty.
15. HARNESS.md parse-route table + baseline evidence (grep), WORK-ORDER-TEMPLATE.md lane/reviewer conventions (grep).

## 9. What I did NOT check

- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — NOT read at all (hard law). Consequence: PAS-21(2)'s "matching coverage.jsonl" clause is unverified (O-3), and A11/A12 recording stays with the controller.
- The filled W1 work order for this lane (no per-lane W1 work-order file found under the campaign dir; WORK-ORDER-TEMPLATE.md leaves `<LANE-ID>` and the shell pin as fill-ins). Lane-token and shell pinning inferred from wave-wide uniformity + the cardalog sibling's disclosure.
- `dune build`/`make` — prohibited; not run. The parse gate ran on the pre-existing binary (freshness verified against src/pascard history at the pin).
- Corpus code execution — prohibited; Python sources read and hashed only. No opshin toolchain was run, so O-1 rests on reading the pin's sources, not on observed compiler behavior.
- The other four language routes for this unit (adabasic/cabol/cardalog/karda parse entries in VERIFICATION.md) — outside this cell's mandate; not reproduced.
- Semantic/UPLC-level behavior, gas/EU costs, and datum-wire encodings — the mechanical gate is parse-only; no execution semantics were tested.
- `repositories.jsonl` licence cross-parse — my grep/python pipeline on that file returned empty (row key mismatch); licence was instead verified directly from the pin's `LICENSE.txt` and the corpus `licenses/` copy, which is stronger evidence anyway.
- The point-in-time claim "No sibling-language artifacts … exist yet (checked 2026-09-23)" — unfalsifiable after the fact; taken as recorded.

## 10. Rubric disposition

| Class | Result | Findings |
|---|---|---|
| 1 Fidelity (blocking) | PASS | 0 |
| 2 Surface legality (blocking) | PASS | 0 |
| 3 Idiomaticity (quality) | PASS | 0 |
| 4 Honesty (blocking) | PASS | 0 |
| 5 License/provenance (blocking) | PASS | 0 |
| 6 Parse evidence (blocking) | PASS | 0 |

**VERDICT: ACCEPT** (zero findings in all six classes; observations O-1..O-6 are
non-blocking, three of them controller-owned reconciliations). Record as
**accepted** — the route parses the artifact clean (exit 0 reproduced), so
accepted-pending-route does not apply. **a6_confirmed = true.**
