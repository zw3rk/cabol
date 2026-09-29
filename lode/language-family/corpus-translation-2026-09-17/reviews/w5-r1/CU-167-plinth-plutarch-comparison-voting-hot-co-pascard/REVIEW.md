# Senior review — CU-167-plinth-plutarch-comparison-voting-hot-co × pascard (W5 r1)

**VERDICT: ACCEPT** — zero findings in all six rubric classes; a6_confirmed = true
(every form authority-sanctioned; the clean parse itself reproduced and logged —
no route rejection exists to pend on, so this is a plain ACCEPT, not
accepted-pending-route).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.pascard`
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md) after the Kimi allowance was exhausted; date 2026-09-29;
  W5 review round 1 (campaign plan T-21).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (matches artifact header line 88).
- Bias control: no translator self-report was read, requested, or reconstructed;
  SOURCE.md/LIMITATIONS.md claims were audited against reality and credited as
  proof only where independently verified below.

---

## 1. Fidelity (blocking) — PASS

Source of record read in full (96 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Voting/Contracts/Voting.hs`.
Source policy: `mkVotingValidator` (:89-95) runs the body only under
`PVotingScript` (:93-94) and `perror`s every other ScriptInfo (:95);
`pvotingValidator` (:80-83) `pcheck`s (:22-23) `panyInputHasNFT cs tn inputs`
(:64-74): some input's resolved output value maps cs → tn with quantity exactly 1
(pfindCSEntry :34-44 symbol equality :39; pfindTNEntry :46-56 name :51,
`#== 1` :52). Every leg traced:

| Source leg | Disposition in artifact/records | Verified |
|---|---|---|
| PVotingScript narrowing (:93-95) | No voting `as`-downcast exists — only `PlutusV3.SpendingScript` is evidenced (locked fixture `test/family/locked_fc01/family_vesting_claim.pascard:11-12`); purpose carried in header only, never swapped to spending (artifact :87) | yes |
| Input-list walk (:64-74) | Gap 6 (no loops/collection iteration, PAS-15(6)) — LIMITATIONS pascard bullet 2 | yes |
| Value/map lookup + qty==1 (:29-56) | Gaps 12/11 (PAS-15(12)/(11); only `>=` evidenced) — LIMITATIONS bullet 3; census confirmed: `src/pascard/surface_bridge.ml:199-250` admits exactly tx.signedby / validity.startsatorafter / validity.startsafter / tx.valuepaidtoatleast / redeemer.message / redeemer.sha256 / tx.authorityspent / tx.mintsexactlyone, plus `countunique` at :267-292 — **no input-value accessor** | yes (read the matcher) |
| cs/tn byte-string params (:90) | No carrier: const/datum types are PaymentKeyHash 56-hex / Integer only (`surface_bridge.ml:445-477`, error strings "PaymentKeyHash constant requires a quoted 56-hex literal" / "Integer, PosixTime, or Lovelace constant requires an integer literal"); datum relocation not taken with rationale (no byte-string record spelling; buys no enforceable check — CU-162 rationale, CU-214 govActionId disposition, both read) | yes |
| Redeemer wire | Source dispatches no constructor; unit redeemer in the repo's own harness — PAS-18 raises no wire position (artifact :37-40, LIMITATIONS bullet 5) | yes |
| Posture | PAS-19(b) fail-closed on the PAS-21(3) 56-zero placeholder (artifact :95, verified 56 hex chars) — matches the CU-019 DO, CU-144, CU-143, CU-162 precedent line; net acceptance relation stated ("strictly stronger… rejects every transaction… disclosed liveness loss", artifact :72-76) | yes |

No silent simplification: nothing spellable was omitted — the canonical
requirement census (verified above) leaves an empty expressible subset for every
policy leg, and the strongest spellable posture (fail-closed placeholder
signature) is rendered with the net relation stated, as PAS-19 demands.
Purpose never swapped (dual-purpose rule satisfied; the voting purpose is the
source's own sole endpoint).

## 2. Surface legality (blocking) — PASS

The artifact (7 code lines, :93-99) is an exact structural member of the route
register: clauseless shell `program N;` / `params Context` / typed `const` /
`begin … require … accept end.` is precisely
`examples/family/contracts/FC01-vesting/pascard/refund.pascard:1-7`
(`const cust: PaymentKeyHash = "…";` + `require Context.Tx.SignedBy(cust);`) and
`examples/family/contracts/FC02-hello-owner/pascard/port.pascard:1-9`. PAS-17(1)
clauseless order respected: no era clause, no `purpose` clause (correct —
`purpose voting` is unsanctioned per PAS-15(13); the purpose lives in the header,
as PAS-17(1) prescribes). PAS-08 const form, PAS-07 guard punctuation
(`require …;` lines + final bare `accept`, no semicolon), PAS-02 `(** … *)`
header. No invented syntax, no cross-language leakage, no v3-pragma+mint-forms
composition (neither pragma nor mint forms present). Register consistency: pure
route register throughout — no locked-register forms (`uses`/`plutus v3`/`var`/
`as`) spliced in. Phase 8 authority respected: the signer is a declared typed
const (static type PaymentKeyHash), not a free identifier — the exact Phase 8
"never hashes a label to invent an identity" rule (PHASE8-DESIGN-ACTIONS.html,
LD-P3 row and value-form table, read).

Note (verified, non-finding): PAS-17(1)'s prose enumerates only `type`
declarations as optional, so the clauseless+const combination appears in just
three same-repo W5 units (grep across all corpus pascard files: CU-162, CU-166,
CU-167) while prior-wave accepted const artifacts (CU-019 pilot, CU-144 W1) used
shell 2 with `purpose spending`. The deviation is justified and recorded: a
purpose clause cannot spell `voting` (PAS-15(13)), and FC01-refund/FC02 —
members of the style guide's own route register, cited by PAS-08 itself — are
the exact clauseless+const shape. Not a finding.

## 3. Idiomaticity (quality) — PASS

Program name `PlinthPlutarchComparisonVotingHotCo` derived from the unit slug in
PascalCase per PAS-14 (parse output confirms). Lowercase typed scalar const
`signatory` (PAS-14; same name as same-repo sibling CU-162 — consistent).
Placeholder value is the campaign's standard 56-zero literal (CU-019/CU-143/
CU-144/CU-162 identical). Header is the campaign's established dense-disclosure
prose with the A1 block. No non-idiomatic-but-legal constructs found.

## 4. Honesty (blocking) — PASS

Every testable claim audited; none overstated, none false:

- Source line citations spot-checked against my full read: mkVotingValidator
  :89-95, pcheck :22-23, pvalueHasNFT :29-32, pfindCSEntry :34-44 (:39 equality),
  pfindTNEntry :46-56 (:51 name, :52 `#== 1`), pinputHasNFT :58-62,
  panyInputHasNFT :64-74, pvotingValidator :80-83 — all accurate.
- Corpus-repo citations verified by grep/sed:
  `test/Voting/Test/Voting.hs:60` `someVoter = CommitteeVoter (HotCommitteeCredential …)`
  (header says :59-60 — :59 is the type signature, accurate); `:78`
  `withVotingScript (PlutusTx.toBuiltinData ()) voter`; `:170`/`:173`
  `applyArguments script [PlutusTx.toData cs, … tn, … ctx]`;
  `test/ProgrammableTokens/Test/ScriptContext/Builder.hs:491-492` `withVotingScript`
  builder (inserts `Redeemer redeemer`, sets `scbRedeemer`). Positive/negative
  test characterization accurate (positives are the four nft-present variants;
  negatives include wrong CS/TN; no quantity negative test exists — "quantity
  class absent" is true).
- Plinth twin `src/Voting/Contracts/VotingPlinth.hs` sha256 recomputed:
  `755961a8e7dd134442db73da457efc0d9432fddf8fcfcfce01bc7c9594f38bb7` — matches
  the header's `755961a8…` prefix; correctly recorded as unselected variant.
- `surface_bridge.ml` citations verified (see class 1).
- Net-relation claim verified by construction: a 56-zero PaymentKeyHash
  placeholder satisfies no real signature → the artifact accepts nothing;
  "strictly stronger… accepts nothing the source accepts" is exactly right, and
  the non-Voting-leg subsumption statement is correct.
- The lane disclosed its own uncertainties honestly (argument-slot ambiguity
  cs/tn params-vs-redeemer; parse gate not run under work-order prohibition) —
  and the controller's VERIFICATION.md records the actual gate outcome, which I
  reproduced exactly.

## 5. License/provenance (blocking) — PASS

Artifact header A1 block complete and correct (artifact :80-91): unit-id,
corpus-row CC-0167, repo, pin `e21532661107f5d4feb380f9b1dcdf3ddb3b023f`, path,
source-sha256 `ad18f089…` (recomputed, matches), license BSD-3-Clause (row
license; permissive — no GPL/AGPL hygiene issue), purpose, base-commit (matches
campaign pin), date 2026-09-29, lane `w5-cu-0167-pascard` (zero-padded W5 form,
consistent with CU-0143/CU-0162/CU-0214), reviewer `queued` — correct for a
round-1 artifact not yet through an earlier review round. SOURCE.md carries the
same fields (its purpose lines are controller-assembled truncations — cosmetic,
see observations).

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md records: exit 0, mechanical state parsed-clean, diagnostic
`name: PlinthPlutarchComparisonVotingHotCo`. Reproduced by me from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.pascard
name: PlinthPlutarchComparisonVotingHotCo
params: [Context]
body: [require; accept]
EXIT=0
```

Matches exactly. The VERIFICATION.md mechanical-state law correctly assigns A3
sanction of parsed-clean artifacts to the reviewer — made here (class 2).

## Controller gate fix audit (disclosed in the ask)

The disclosed fix — "unwrapped the wrapped purpose header value onto one line;
normalized the lane id to zero-padded form; purpose continuation joined" — is
corroborated by the coverage row's `controller_fix` field (read,
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, pascard row) and commit
`c0069de32` ("8 controller header-layout fixes (wrapped purpose values joined
…) — pins verified unchanged"). Audited independently on the final bytes: the
purpose value (artifact :87) is one coherent sentence carrying purpose voting +
the never-swapped disclosure, semantically intact; the policy-bearing body
(:93-99) is untouched by a header-layout edit; all pins re-verified against
reality (source sha recomputed, base commit matched, license matched). The parse
gate on the final bytes exits 0. No finding introduced or masked: the join
cannot alter policy (the header is a comment), and the zero-padded lane id
matches the W5 convention. Caveat recorded: the pre-fix bytes are not preserved
in git (single commit `c0069de32` introduced the fixed file), so the audit is of
final bytes only — which is what the ask instructs.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on corpus source + artifact — both match expected
   (`ad18f089…` / `1dc0366c…`).
2. `_build/install/default/bin/pascard parse <artifact>` — exit 0, output above.
3. Full read of corpus source `Voting.hs` (96 lines).
4. Full read of artifact + SOURCE.md + LIMITATIONS.md + VERIFICATION.md.
5. Read of style guide `sections/pascard.md` (all rules PAS-01..PAS-21), locked
   fixture `test/family/locked_fc01/family_vesting_claim.pascard`, all 12
   FC00-FC07 pascard canonical examples.
6. Corpus-repo verification greps: `test/Voting/Test/Voting.hs` (:60, :78, :170,
   :173, :218; positive/negative test groups :180-197),
   `test/ProgrammableTokens/Test/ScriptContext/Builder.hs:491-497`, Plinth-twin
   sha256 recomputation.
7. Read `src/pascard/surface_bridge.ml:190-320` (requirement census) and
   `:445-500` (const typing).
8. Precedent reads: CU-019, CU-143, CU-144, CU-162, CU-214 pascard artifacts in
   full; corpus-wide grep for clauseless+const pascard shapes.
9. Coverage row read (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`,
   CU-167 pascard row: sha/parse/controller_fix fields).
10. Git read-only: `git status` (unit dir clean vs HEAD), `git log`/`git show
    --stat c0069de32` (authoring+fix commit).
11. Phase 8 authority sections read (value-form table, LD-P2/P3 rows, locked
    pascard fixture section, `VotingScript = Constr 4 [Voter]` line 92).
12. Placeholder const length check — 56 hex chars.

## What I did NOT check

- The other four language artifacts of this unit (cabol/adabasic/karda/cardalog)
  — separate reviews; only their VERIFICATION.md rows and coverage entries were
  read as context.
- No corpus code was executed (prohibited); no dune build or make was run (the
  ask forbids it — the existing `_build/install/default/bin/pascard` binary was
  used as-is and worked).
- The pre-controller-fix header bytes (not preserved in git); final bytes
  audited per the ask's instruction.
- The Plinth twin `VotingPlinth.hs` was hashed and classified as variant only;
  its policy content was not translated-audited (it is outside the row pin).
- The repo's benchmark/conformance property sections beyond the cited lines.
- No claim rests on SOURCE.md/LIMITATIONS.md prose where I could not verify it
  independently; every credited claim above carries its own verification.

## Non-blocking observations (recorded, no action required)

1. SOURCE.md's per-language purpose lines are truncated mid-sentence
   (controller assembly artifact, mirrored across siblings); the artifact header
   carries the full purpose. Cosmetic.
2. LIMITATIONS pascard bullet 7 says "accepted-pending-route expectation per
   style guide" — written before the gate ran; the actual outcome (parsed-clean)
   is correctly recorded in VERIFICATION.md and matches my reproduction. The
   style guide expects route-register artifacts to parse, which they do.
3. PAS-17(1) prose gap noted in class 2 — the style guide's own canonical
   examples sanction what its shell-1 enumeration omits; worth a v1.2 clarifying
   word in a future style-guide revision, not an artifact defect.

Verdict: **ACCEPT** — the artifact may be recorded accepted (plain ACCEPT: the
route parses it clean; no pending-route caveat applies).
