# VERDICT: ACCEPT (accepted-pending-route) — CU-146-plutus-apps-use-case-ping-pong × cardalog (W4 review round 1)

- reviewer: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  date 2026-09-28; W4 review round 1 (campaign plan T-21).
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (artifact header `:9`, SOURCE.md:11, VERIFICATION.md:4).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.clog`
  sha256 `147052105f3e3dfe494f74a5b2e274cbffeb5883f08074ee13919fbfa61284fc` — **verified by
  my own `shasum -a 256` this session**, equals the dispatch value.
- corpus source of record: `plutus-use-cases/src/Plutus/Contracts/PingPong.hs` at
  IntersectMBO/plutus-apps `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, sha256
  `8e4dc21900f0a9330cec32e487582032ef195f7f1868d379ccd6c07972176f6f` — read **in full** by
  me and hash-verified by my own run. Row CC-0146, category State-machine tutorial,
  license Apache-2.0.
- verdict: **ACCEPT**, coverage **accepted-pending-route** — zero findings in all six rubric
  classes (§1–§6); the parse route rejects the sanctioned locked `module/2` export-list form
  and the failure is reproduced by me and byte-identical to VERIFICATION.md (§6) →
  a6_confirmed **true**.
- bias control: I never saw the translator's self-report (none requested, none reconstructed).
  SOURCE.md/LIMITATIONS.md are controller-assembled from it; every testable claim in them was
  audited against the source, the pinned library files, and the repository; none credited as
  proof.

---

## 1. Fidelity (class 1, blocking) — PASS

The whole on-chain policy of PingPong.hs is the transition table (`PingPong.hs:88-94`),
`isFinal` (99-100) and the framework wrapper `SM.mkValidator machine` (102-104). I traced
every cell:

| Source | Artifact | Disposition |
|---|---|---|
| `(_, Stop) -> Stopped, stateValue=mempty` (90-91) | three Stop clauses, heads `just(ping_pong_state_pinged)` / `…ponged` / `…stopped` + `selected_stop` (`.clog:241-273`) | expressible; final branch checks hold by construction (verified, §1.1) |
| `(Pinged, Pong) -> Ponged, value carried` (92) | Pong clause, head Pinged + `selected_pong` + carrier `ponged_state_relocked(TxInfo)` (`.clog:212-220`) | fail-closed rung (b); S5 continuation check rides no-clause carrier |
| `(Ponged, Ping) -> Pinged, value carried` (93) | Ping clause, head Ponged + `selected_ping` + carrier `pinged_state_relocked(TxInfo)` (`.clog:226-234`) | fail-closed rung (b) |
| `_ -> Nothing` (94, S6 fail) | structural: invalid state/input pairs fail every head or tag | faithful (my own case analysis below) |

Catch-all analysis (my own, from the artifact text): Pong-from-Ponged fails the Pong clause's
Pinged head and every other tag; Ping-from-Pinged fails the Ping clause's Ponged head; any
input from a Stopped datum fails both turn clauses' heads and the Stop clauses' tag — each
class the source rejects at S6 is rejected here. Wire discriminants verified against the
source's declaration order: `data Input = Ping | Pong | Stop` (:62, `unstableMakeIsData` :185)
⇒ `ping_tag(0). pong_tag(1). stop_tag(2).` (`.clog:189-191`); `data PingPongState = Pinged |
Ponged | Stopped` (:53, :183) ⇒ datum module constructors Constr 0/1/2 (`.clog:114-124`) —
exact.

The Stop legs' "head+tag is the whole source condition" claim is **verified against the
pinned framework sources, not credited from the header**:
- `smCheck = \_ _ _ -> True` — `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs:94`
  (my `sed -n '85,145p'`; line 94 exact) ⇒ S1 (OnChain.hs:120) never rejects.
- `checkThreadToken Nothing _ _ _ = True` — `…/StateMachine/ThreadToken.hs:99` (my
  `sed -n '90,102p'`; line 99 exact); `SM.mkStateMachine Nothing` (PingPong.hs:98) ⇒ S2
  (OnChain.hs:121) trivially true.
- Final branch (OnChain.hs:129-131): S3 `isZero newValue` (:130) — Stop's own transition
  returns `stateValue=mempty` (PingPong.hs:91) so S3 holds by construction; S4
  `checkScriptContext mempty` (:131) vacuous. My reads of both files confirm.
- Non-final branch (OnChain.hs:134-139): `mustPayToTheScriptWithInlineDatum newData
  valueWithToken` (:137) checked at S5 (:139) — this is exactly what the two carriers stand
  for; no locked own-output/value relation exists (CLG-15 gap table; the CU-142/CU-145 record).
- Reachability disclosure for the Stop-from-Stopped clause: final branch imposes no
  continuation output (OnChain.hs:129-131) and the off-chain builder writes none on the final
  step (`…/StateMachine.hs:552` — my `sed -n '545,560p'`: `outputConstraints = if isFinal then
  mempty else …`, line 552 exact). The clause is nonetheless table-faithful — the source's
  `(_, Stop)` wildcard does match a Stopped oldData, and with no thread token anyone can seed
  any state datum at the address — and it is honestly disclosed as "normally unreachable"
  (LIMITATIONS.md cardalog section; header `.clog:61-72`). Keeping it rather than dropping the
  "dead" state is the higher-fidelity choice.

Off-chain scope (Eq instance 57-60, schema 66-71, PingPongError 73-86, client 113-117,
endpoints and run drivers 119-152, combined 154-163, simplePingPongAuto 165-174 with the
2-lovelace seed at :168, simplePingPong 176-181, makeLift 184/186) — every cited line range
matches my full source read; none of it is read by `mkValidator`, and the 1-/2-lovelace
initial values (120/168) are off-chain configuration the validator never reads. Purpose
**spending** is correct and not swapped: PingPong.hs defines exactly one on-chain script
(mkValidator/typedValidator, 102-111, ScriptContextV2) and **no minting policy** (my full
read; the header's contrast with CU-142's `forwardingMintingPolicy` is accurate).

## 2. Surface legality (class 2, blocking) — PASS

Every syntactic form in the artifact, checked one by one against fixture + authority + style
guide:

- `%` comments only, A1 provenance block first (`.clog:1-12`) — CLG-01; no `/* */`, `#`, or
  slash comments anywhere (my full read).
- Directive skeleton in fixture order (`.clog:149-154`): `module/2` (name = unit snake id,
  same pattern as accepted CU-138 `cu138_plutus_apps_use_case_escrow`), `use_module
  (cardano_plutus_v3)`, `use_module(ping_pong_state_v1)`, `plutus(v3)`,
  `export_validator(ping_pong_state_machine_spend/1)` — fixture `family_vesting_claim.clog:1-6`
  (sha256 `a806be07…` re-verified by me, equals cardalog.md:7).
- No `traversal_bound/2` — **correct**, not an omission: the artifact has no `tx_signer/2`
  goal and LD-D2 makes an unused bound a located error; my own `grep -n "signat\|mustBeSigned"
  PingPong.hs` → no output, exit 1 (the LIMITATIONS.md grep claim reproduced exactly).
- `:- predicate/1`, `:- argument/3`, `:- determinism/1` LD-D3 Prolog-shaped directives
  (`.clog:164-187`) — CLG-12 authority-sanctioned supplemental, noted as such in
  LIMITATIONS.md; same block shape as accepted CU-138 (`.clog:141-162`) and W4 sibling
  CU-142.
- Tag facts and `selected_*` dispatch over `tx_redeemer_constr/1` (`.clog:189-204`) — the
  FC05/FC06 idiom (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog`,
  my read: `claim_tag(0).` … `selected_claim(Action) :- tx_redeemer_constr(Action),
  claim_tag(Action).`); pre-lock attested, pending-route per style-guide read-first item 1.
- Carriers with no defining clauses (`.clog:182-187` declarations; no clauses anywhere in the
  body) — the accepted CU-138/CU-142 CLG-17(b) framing.
- Clause heads `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef,
  just(<datum constructor>)))` — CLG-04 fixture shape (fixture:10-17); named ignores per
  CLG-05; `Action` bound by the out-mode selector then consumed by the tag test, exactly the
  CU-142 body shape.
- No `->`, `;`, `!`, `once/1`, `findall/3`, `forall/2`, negation, aggregates, inline schema
  declarations, Mercury syntax, invented `:- purpose/1`, host imports, embedded UPLC, or
  cross-language spelling (my full read) — CLG-08/CLG-15/A7.
- **Nullary datum constructor matched in a head** (`just(ping_pong_state_pinged)`,
  `.clog:217` etc.): a first among cardalog corpus artifacts (my corpus-wide grep
  `just([a-z_]*)` matches only the W4 siblings CU-145/CU-146/CU-147 — none accepted yet).
  Judged **sanctioned**: it is the zero-ary degenerate of the fixture's datum-constructor-in-
  head mechanism (CLG-04: "The schemas check tags/arities (… vesting datum 0/2 …)"; the
  authority's ordinary-Prolog form list includes atoms); CU-142 already ships a `/0` datum
  constructor (`game_state_finished/0`) in its lane-declared module; and the entire datum-module
  import surface is itself CLG-15 pending-route (A6). Not a deviation requiring justification
  beyond what LIMITATIONS.md already records.
- Lane id `w4-cu-0146-cardalog` (`.clog:11`) matches the actual cross-wave convention — my
  grep of accepted W2 artifacts shows `w2-cu-135-cardalog` / `w2-cu-138-cardalog`, and W4
  sibling CU-142 `w4-cu-0142-cardalog`; CLG-19.2's intent (unit-based, retired pilot cc-row
  ids) is honored.

## 3. Idiomaticity (class 3, quality) — PASS

The artifact reads like the canonical dispatch idiom and the accepted corpus house style:
FC05/FC06 tag-fact + selector pattern; per-clause `%` comments citing exact source lines and
posture; multi-line heads with aligned arguments as the fixture lays them out; snake_case
policy-descriptive names (`ping_pong_state_machine_spend/1` mirrors CU-142's
`game_state_machine_spend/1`); carriers named for the policy they stand in for, with the
naming judgment (new-state vs input-based) disclosed in LIMITATIONS.md rather than left
implicit. No non-idiomatic-but-legal construct found; no rewrite suggestions.

## 4. Honesty (class 4, blocking) — PASS

Every testable claim audited; none overstated, none fabricated:

- Header's pinned library citations — **all verified at the exact lines by my own reads**:
  OnChain.hs:94 (`smCheck`), :118 (S0), :120 (S1), :121 (S2), :129-131 (final branch),
  :130 (S3), :131 (S4), :134-139 (non-final branch), :137
  (`mustPayToTheScriptWithInlineDatum`), :139 (S5), :140 (S6); ThreadToken.hs:99;
  StateMachine.hs:552. Source line references (53, 57-60, 62, 66-71, 73-86, 88-94, 96-104,
  106-117, 119-120, 122-152, 154-163, 165-174, 176-181, 183, 185, 184/186) — all match my
  full read.
- Signer grep claim ("grep … for signat/mustBeSigned matched nothing (exit 1)") — reproduced
  by me, exit 1. Validity claim ("no validity-range construct … valid/time hits are only
  Validator/typedValidator identifiers") — substance verified: my case-sensitive
  `grep -n "valid\|time"` over the source returns **zero** hits (which only strengthens the
  no-validity-construct conclusion); the described hit list reproduces under a
  case-insensitive grep. Non-blocking wording nit, not a finding.
- Net acceptance relation (LIMITATIONS.md + header `.clog:89-96`): "stronger than the source
  overall — the three Stop clauses accept exactly the source's Stop contexts … nothing is
  accepted where the source rejects; on the Stop legs alone it is neither weaker nor
  stronger" — I confirmed each limb by my own case analysis (§1): the artifact rejects the
  Ping/Pong-with-continuation contexts the source accepts, accepts no context the source
  rejects, and on Stop the acceptance classes coincide. The CLG-17 mandatory net-relation
  sentence is present and true.
- The lane's "no parser/build run per the work order — the controller verifies" posture is
  recorded, not papered over; the parse evidence comes from the controller's gate and is
  independently reproduced by me (§6).
- LIMITATIONS.md exists, is per-language, and includes lane uncertainties for the reviewer
  (carrier naming; the sibling pascard fail-open vs this artifact's stronger posture) —
  disclosed, not hidden.

## 5. License / provenance (class 5, blocking) — PASS

Twelve-field header complete and accurate (`.clog:1-12`): unit id, corpus row CC-0146, repo
IntersectMBO/plutus-apps, pin `dbafa0ffd…`, path, source sha256 (hash-verified by me), license
Apache-2.0 (permissive — no GPL/AGPL hygiene issue), purpose spending, base commit
`2c2700dd…`, date 2026-09-28, lane `w4-cu-0146-cardalog`, reviewer `queued` — correct for a
round-1 artifact (the ask's rule: queued-plus-reviewer-id only after an earlier round).
SOURCE.md carries the same data and the artifact path; dates agree across header / SOURCE.md /
VERIFICATION.md.

## 6. Parse evidence (class 6, blocking) — PASS — a6_confirmed true

- VERIFICATION.md cardalog section (:44-47) records command, exit 1, mechanical state
  `parse-rejected-route-prelock`, and the first diagnostic line in exactly the form the gate
  law prescribes.
- **Reproduced by me**: `_build/install/default/bin/cardalog check
  examples/corpus-idiomatic/cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.clog`
  (run from `/Users/angerman/Projects/zw3rk/cabol`; the binary exists — Mach-O arm64, symlink
  to `src/cardalog/cardalog_main.exe`, no build run by me) →
  **exit 1**, output `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/
  cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.clog:149:49-149:49:
  invalid character '['` — **byte-identical to VERIFICATION.md:47**.
- The rejected form is the `[` of the `module/2` export list at line 149 col 49 — the same
  locked-surface rejection class the HARNESS baseline records for the byte-locked fixture
  itself (`family_vesting_claim.clog:1:33: invalid character '['`, cardalog.md read-first
  item 1). The failure therefore stems from a sanctioned form, not an unsanctioned construct.
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned (§2) AND the parse failure is reproduced (my run above) and logged
  (VERIFICATION.md:47). Coverage: **accepted-pending-route**.

## 7. Checks run (all by me, this session)

1. `shasum -a 256` over the artifact and the corpus source — both equal the dispatch values
   (§ header above).
2. Full read of PingPong.hs (187 lines) and of the artifact (273 lines), companions
   SOURCE.md / LIMITATIONS.md / VERIFICATION.md, the rubric, the cardalog style guide, the
   locked fixture, FC05 and FC06 `dispatch.clog`, accepted W2 artifact CU-138 `.clog`, W4
   sibling CU-142 `.clog`, W2-r2 review dossiers for CU-135/CU-138 cardalog (both ACCEPT
   accepted-pending-route — precedent confirmation for the carrier/tag conventions).
3. `grep -n "signat\|mustBeSigned" PingPong.hs` → no output, exit 1; `grep -n "valid\|time"
   PingPong.hs` → no output (case-sensitive).
4. `sed -n '85,145p' OnChain.hs`, `sed -n '90,102p' ThreadToken.hs`, `sed -n '545,560p'
   StateMachine.hs` (pinned repo at `dbafa0ffd`) — every cited line verified at its exact
   number (§1/§4).
5. The cardalog check gate reproduced (§6).
6. Corpus-wide greps: nullary `just(` heads (CU-145/146/147 only), lane-field convention
   across waves.

## 8. What I did NOT check

- The four sibling-language artifacts in the unit (.cabol/.pascard/.abas/.karda) and their
  VERIFICATION/LIMITATIONS sections — outside this review's single-artifact scope (the
  pascard controller gate-fix history is recorded in VERIFICATION.md and left to that
  artifact's own reviewer).
- The controller process claim "90/90 provenance_ok" (SOURCE.md:15) — a process record not
  verifiable from artifact bytes; the hash-verifiable parts were verified.
- No dune/make builds (forbidden by the ask); no corpus code executed (corpus root read
  only); no campaign ledger read or touched.
- Prolog-level execution semantics of the artifact (no locked-surface engine exists at this
  base commit) — A6 covers this by design.

## 9. Result

Zero findings across all six classes. The artifact may be recorded
**ACCEPT (accepted-pending-route, a6_confirmed true)**; reviewer field on the artifact may be
filled by the controller per A11/A12.
