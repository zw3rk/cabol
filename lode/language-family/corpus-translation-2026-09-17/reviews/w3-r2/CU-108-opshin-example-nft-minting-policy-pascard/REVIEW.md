# REVIEW — CU-108-opshin-example-nft-minting-policy x pascard (W3, dossier-completion round)

**VERDICT: ACCEPT** (coverage: **accepted**; **a6_confirmed: true**) — zero blocking
findings in all six rubric classes; two non-blocking advisory notes. The artifact
parses clean on the current route (reproduced, exit 0), so this is plain
`accepted`, not `accepted-pending-route`.

This is the definitive round-1/round-2 dossier: the round-1 reviewer returned
ACCEPT with one non-blocking advisory but wrote no dossier (the w3-r1 directory
`reviews/w3-r1/CU-108-opshin-example-nft-minting-policy-pascard/` is empty —
verified `ls -la`, 2026-09-28). I reviewed the current artifact bytes FRESH
under the full rubric; the advisory's subject (a stale LIMITATIONS shell
sentence) is confirmed fixed — see check 11 below.

corrections_verified: n/a — fresh dossier-completion review; no round-1 findings exist.

## Reviewer identity

- Model: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max. Review provider per the user's 2026-09-28 direction (fourth
  substitution, CLAUDE.md) after the Kimi allowance was exhausted.
- Date: 2026-09-28. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- W3 review round 2 (campaign plan T-21/L-5), dossier-completion review.
- Reviewer is not the author lane (`w3-cu-0108-pascard`); no translator or
  reviser self-report was read, requested, or reconstructed. SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md were audited as controller-assembled claims,
  none credited as proof — every load-bearing claim was re-verified against the
  artifact, the corpus source, the style authorities, the compiler sources, or a
  command I ran this session.

## Artifact of record

`examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.pascard`

- sha256 (mine, `shasum -a 256`):
  `85b10c920c4c42c6850ea3576896511f93deac29d7357ff7699fce29bfa5c1de` — matches the ask.
- Corpus source of record: `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/nft_minting_policy.py`,
  sha256 (mine): `32b859801c412cd70a4e19650948181233c24be78e51f0e025c3f61383f2e7a3` —
  matches the pin in the ask, the artifact header (:54), and SOURCE.md:9. Read in full (30 lines).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `nft_minting_policy.py` is either rendered or
recorded. Leg-by-leg map (source lines verified against the full source read):

| Source leg | Disposition |
|---|---|
| `derive_nft_name` idx<256 assert + `ref.id + bytes([ref.idx])` (:5-7) | Recorded gap — header :23-29, LIMITATIONS pascard ¶3 (PAS-15(7) no functions, PAS-15(11) no concat/arithmetic) — citations verified against the style guide |
| `own_symbol = purpose.policy_id` (:12-13) | Rendered inside the enrolled guard: `MintsExactlyOne` projects the script's own CurrencySymbol from ScriptInfo — verified verbatim at `src/backend/residual_sc_fragment.ml:1680-1694` ("The policy is projected from ScriptInfo, never supplied by the host"); header :14-21 says exactly this |
| `assert False, "Invalid purpose"` else-branch (:15) | Rendered structurally by `purpose minting` (a non-minting invocation never reaches a minting-purpose program); recorded header :11-13, LIMITATIONS pascard ¶7 |
| redeemer `initial_spend: TxOutRef` (:17) | Recorded gap (PAS-13 predicate-only redeemer; PAS-15(10) no TxOutRef nominal type); "acceptance identical for every redeemer value" is true — the artifact body references no redeemer |
| `mint[own_symbol].items()` census, `len == 1` (:18-19) + unpack (:20-21) + `amount == 1` (:23) | Rendered exactly by `require Context.Tx.MintsExactlyOne();` — backend doc verified: exactly one TokenName at quantity exactly one under the own symbol, unrelated policies skipped, second own-policy entry rejected. This is the same census the source performs on `mint[own_symbol]` |
| `minted_nft_name == derive_nft_name(initial_spend)` (:24-26) | Recorded gap — no computed-byte-string comparison form (LIMITATIONS pascard ¶4) |
| anchor membership `any(initial_spend == inp.out_ref …)` (:28-30) | Recorded gap with the correct objection: `AuthoritySpent` binds only frozen compile-time literals (verified `src/pascard/surface_bridge.ml:237-242` — `tx_id` via `v2_atom`, `index` via `v2_signed_integer`; `src/backend/residual_sc_fragment.ml:1905-1921` "frozen authority reference … among TxInfo.inputs exactly once"), so reusing it would pin a concrete anchor the source never pins and would reject source-valid mints anchored at any other UTxO — a policy fabrication, not a subset rendering. Dropping + recording is correct; adjudicated as such |
| all five failure messages (:15,:19,:23,:24-26,:28-30) | All dropped (no reject channel, PAS-15(4) — verified: `reject` appears in no fixture/example) and all five quoted verbatim in the header :43-46, with `[sic]` correctly marking the source's "Minted **ore** than one NFT name" typo (:19) |

Net acceptance relation: the header (:39-44) and LIMITATIONS (¶6) state
**weaker** — every source-accepted mint passes, source-rejected mints whose
name is not the derived anchor name or whose anchor UTxO is not spent also
pass, no leg stronger. I verified the direction myself: the rendered guard
checks a strict subset of the source's conditions (own-symbol single-name
qty-1 census), so source-accepted ⊆ artifact-accepted and no artifact leg
exceeds a source leg. PAS-19's mandatory net-relation sentence is present in
both records. Posture is ladder rung (a), expressible-subset faithful, spelled
as a `require` guard — same posture as same-round ACCEPTed CU-020 pascard for
the same gap classes. No silent simplification found. Purpose never swapped:
source is a Minting policy, header `purpose: minting`, clause `purpose minting`.

## Class 2 — Surface legality (blocking): PASS

The artifact body (:62-68) is `program OpshinExampleNftMintingPolicy; /
params Context / purpose minting / begin / require Context.Tx.MintsExactlyOne(); /
accept / end.` — character-shape-identical to the FC04 canonical minting example
(`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:1-8`,
minus FC04's AuthoritySpent line, whose omission is recorded) and to the
same-round ACCEPTed CU-020 body (verified by direct diff of the tails).

- Shell: the canonical minting shell **without** the `plutus v3` pragma — the
  exact condition the campaign sets for the minting teaching forms. PAS-17
  params-before-purpose, no era clause. No hybridization.
- `require Context.Tx.MintsExactlyOne();` — FC04:6 verbatim, PAS-11 DO form;
  no invented helper. `AuthoritySpent` (the other minting form) correctly NOT used.
- Header `(** … *)` per PAS-02; guard style `require …;` + final bare `accept`
  per PAS-07 (route register, consistent within the file).
- No `reject`, no `if/then/else`, no loops, no arithmetic, no cross-language
  leakage, no `uses` invention, no embedded UPLC, no pseudo-imports — grep-clean
  by inspection of the full 68-line artifact.
- Route behavior: the artifact uses route-register forms, which the style guide
  says parse on today's route — and it does (exit 0, reproduced below). Judged
  by sanction per the ask, not by route acceptance; every form is sanctioned.

## Class 3 — Idiomaticity (quality): PASS

Reads exactly like the canonical FC04 minting policy restricted to the
expressible guard: PascalCase program name derived from the unit slug (PAS-14:
CU-108-opshin-example-nft-minting-policy → `OpshinExampleNftMintingPolicy`),
canonical guard idiom, bare `accept`, `end.`. No non-idiomatic-but-legal
constructs found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every claim I could test, tested true:

1. Both sha256 pins (artifact, source) — reproduced by me.
2. Backend-semantics citations: `residual_sc_fragment.ml:1680-1694` (own-symbol
   projection, exactly-one name, qty exactly one, skip unrelated, reject second
   own entry) and `:1905-1921` (frozen literal, exactly-once input membership) —
   both verified verbatim.
3. Parser citations: `v2_teaching_core.ml:209`
   (`P.V2_authority_spent { tx_id; index; _ } -> Ok (Authority (tx_id, index))`)
   and the literal binding at `surface_bridge.ml:237-242` — verified.
4. All source line-number citations in the header (:5-7, :12-13, :15, :17,
   :18-23, :24-26, :28-30) — checked against the full source read, all accurate.
5. All five failure-message quotes verbatim, `[sic]` warranted.
6. "The source has no signers, deadlines, outputs, or datum; none is added"
   (header :46-47) — true from the full source read.
7. VERIFICATION.md pascard section (exit 0, parsed-clean, diagnostic
   `name: OpshinExampleNftMintingPolicy`) — reproduced exactly by me.
8. Controller r1 gate-fix disclosure (dropped `plutus v3`, params-before-purpose,
   require line unchanged) — verified in git: commit `fca30f675` (authoring +
   "Two controller shell normalizations (CU-108/CU-213 pascard: dropped plutus
   v3 pragma, params-before-purpose … bodies now match the accepted CU-020/CU-137
   shapes verbatim)") and commit `89ffe287c` ("post-fix re-parse evidence for
   CU-108/CU-213 pascard … exit 0, parsed-clean"). Working tree clean for the
   unit (`git status` empty, `git diff HEAD` empty). The CU-020/CU-137
   shape-match claim verified by direct comparison.
9. Contrast claims: "not bare-accept like sibling CU-104" — verified, CU-104
   `.pascard:61-63` is `begin accept end.`; CU-084 "non-reuses the same guards
   where source semantics diverge" — verified, CU-084 `.pascard` renders a
   spending bare-accept and its header declines the minting guards.
10. Lane claim "parse gate not run (forbidden for this lane)" + controller ran
    it — consistent with the gate-evidence commits and my reproduction.
11. The formerly stale LIMITATIONS shell sentence (round-1 advisory subject) now
    reads current and matches reality: "the controller r1 gate normalized it to
    the canonical minting shell … which now route-parses clean" — matches git
    history and my own re-parse. Fixed as the task stated.

No overstated fidelity, no missing limitation, no fake verification data.

## Class 5 — License / provenance (blocking): PASS

Header carries the complete A1 block, all fields verified against the ask and
the repo: unit-id :49, corpus-row CC-0108 :50 (matches
`waves/W3-selection.md:76` — same row description, category NFT minting,
license MIT, repo :: path), source-repo :51, source-commit :52, source-path :53,
source-sha256 :54 (hash reproduced by me), license MIT :55, purpose minting :56,
base-commit 2c2700dcc… :57 (= campaign base), date 2026-09-27 :58, lane
`w3-cu-0108-pascard` :59 — identical convention to same-round ACCEPTed
CU-020 (`w3-cu-0020-pascard`) and CU-104 (`w3-cu-0104-pascard`). Reviewer
field :60 reads `queued (a senior review is pending; you never self-accept)` —
correct for an unaccepted artifact in this round (PAS-21(1); never self-filled).
SOURCE.md agrees with the header on every field. MIT is permissive; no
GPL/AGPL hygiene issue. The ledger recording (A12) is the controller's
post-verdict step.

## Class 6 — Parse evidence (blocking): PASS — reproduced

Command I ran from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.pascard
```

Output:

```
name: OpshinExampleNftMintingPolicy
params: [Context]
body: [require; accept]
```

`exit=0`. This reproduces VERIFICATION.md's pascard record exactly (exit 0,
parsed-clean, first diagnostic `name: OpshinExampleNftMintingPolicy`), which is
the state the campaign's parse-evidence law requires for a parsed-clean
route-register artifact. No unlogged failure exists.

**A6 determination (a6_confirmed = true):** every form the artifact uses is
authority-sanctioned — shell and guard from the FC04 canonical route-register
example, header form PAS-02, guard/accept form PAS-07, minting idiom PAS-11,
naming PAS-14, shell family PAS-17, corroborated by the locked exemplar's
distinct register (not used here) and by same-round ACCEPTed precedents
CU-020/CU-137 — and there is no parse failure to log (parsed clean, exit 0,
reproduced above and recorded in VERIFICATION.md). Since the route accepts, the
artifact is recorded **accepted** (the accepted-pending-route branch does not
arise).

## Findings

Blocking findings: **none** (all six classes pass).

Advisory (non-blocking, no action required for acceptance):

1. **Header citation nit — AuthoritySpent literal site.** Header :33-34 cites
   "parsed as a literal at v2_teaching_core.ml:209". Line 209 is the leg
   extraction (`Authority (tx_id, index)`); the in-file literal binding is
   `src/pascard/surface_bridge.ml:237-242` (`tx_id` via `v2_atom`,
   `index` via `v2_signed_integer`). The claim's substance — AuthoritySpent
   accepts only compile-time (tx_id, index) literals — is TRUE and verified;
   the citation is one hop off. Provenance-comment precision only; zero policy
   impact.
2. **LIMITATIONS pascard ¶7 wording.** "message-less, since no reject channel
   exists (PAS-15(4))" is accurate for the else-branch rendering; a reader may
   briefly conflate it with the five dropped source messages, which are
   separately and fully recorded in ¶8 and header :43-46. Recording is complete;
   no change needed.

## Checks run (this session, by me)

1. `shasum -a 256` artifact → `85b10c92…fa5c1de` (matches ask).
2. `shasum -a 256` corpus source → `32b85980…f2e7a3` (matches pin; source read in full, 30 lines).
3. Parse gate reproduction (Class 6 command above) → exit 0, `name: OpshinExampleNftMintingPolicy`.
4. Read `src/backend/residual_sc_fragment.ml:1680-1694` (MintsExactlyOne semantics) — matches header claim.
5. Read `src/backend/residual_sc_fragment.ml:1905-1921` (AuthoritySpent frozen-literal/exactly-once) — matches header/LIMITATIONS claim.
6. Read `src/pascard/v2_teaching_core.ml:209-210` and `src/pascard/surface_bridge.ml:225-252` — AuthoritySpent literal binding and MintsExactlyOne operand-free parse confirmed.
7. Read `examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard` and `FC00-always-accept/pascard/port.pascard`; diffed artifact body shape against FC04, CU-020, CU-137, CU-104, CU-084 pascard artifacts.
8. Read style guide `sections/pascard.md` in full; read locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard` (its sha256 `3a8ae2ce…36196` matches the guide's pin — confirms the true exemplar).
9. `git log`/`git show` for the unit dir: `fca30f675` (authoring + disclosed CU-108 shell normalization), `89ffe287c` (post-fix re-parse evidence, VERIFICATION.md updated), `026e09730` (r1 round); `git status`/`git diff HEAD` clean for the unit.
10. `waves/W3-selection.md:49,76,105` — CU-108 row, category, license, repo/path confirmed.
11. `ls -la reviews/w3-r1/CU-108-…-pascard/` — empty (round-1 dossier absent, per task statement); precedent dossiers w3-r1 CU-020/CU-104/CU-137 pascard all read `VERDICT: ACCEPT`, `a6_confirmed: true`.
12. Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full; audited every testable claim (Class 4 list above).

## What I did NOT check

- Campaign ledgers (`coverage.jsonl`, `review-log.jsonl`, `units.jsonl`,
  `campaign.lock.json`, `STATUS.md`): not present at the campaign root in this
  working tree (only HARNESS.md, WORK-ORDER-TEMPLATE.md, REVIEW-RUBRIC.md,
  STYLE-GUIDE.md, `reviews/`, `waves/`); they exist only inside git history for
  some files. No ledger row contents were verified; A12 recording is the
  controller's step after this verdict.
- SOURCE.md's campaign-wide "120/120 provenance_ok" count — a controller-level
  statement not testable per-artifact; this unit's own provenance was
  independently re-verified (checks 1-2, 10).
- No semantic execution of the compiled policy (no route beyond `parse` was
  run; full compile/execution was not asked). No `dune build`/`make` run
  (forbidden by the ask); the existing `_build/install/default/bin/pascard`
  binary was present and used as-is.
- The original text of the round-1 Kimi-window advisory — not in the repo; I
  verified its subject (the LIMITATIONS shell sentence) only through the current
  file state and git history.
- opshin prelude typing (`TxOutRef` wire form) — unnecessary: the artifact
  renders no TxOutRef.
