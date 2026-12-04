# W7 round-1 senior review — CU-133-plutus-cardano-samples × cabol

- **Verdict: ACCEPT** (accepted-pending-route per A6 — see a6_confirmed)
- **a6_confirmed: true**
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), reasoning max,
  fresh context — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-30 (review
  executed 2026-10-02). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.cabol`
  (sha256 `c63d56686f51d49a98ea72367ae22c10dccef72d10b88d712290a3fc65431b82`, verified below)
- Source of record: `ernius/plutus-cardano-samples` @ `3b5476e45725578622889114e1b36d9a6cf56535`,
  `src/MathBounty.hs` (read in full, 206 lines; sha256 verified below)

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source's entire active on-chain policy is one leg
(`MathBounty.hs:60-62`): `validateSolution (MathBountyDatum y) x ctx =
traceIfFalse "Wrong guess" $ x*x == y`. Traced in the artifact:

- Square check: `MOVE REDEEMER TO WS-GUESS` / `COMPUTE WS-SQUARE = WS-GUESS *
  WS-GUESS` / `IF WS-SQUARE IS NOT EQUAL TO M-TARGET OF BOUNTY-DATUM REJECT
  BECAUSE "WRONG GUESS"` (artifact:125-129). Operator (`*`), operands (redeemer
  x, datum target y), comparison (`==`) and the source's `traceIfFalse "Wrong
  guess"` literal all preserved.
- Datum shape: source `MathBountyDatum { mTarget :: Integer }` +
  `unstableMakeIsData` (MathBounty.hs:49-54) = `Constr 0 [target]` →
  `03 BOUNTY-DATUM USAGE DATA TAG 0 OPTIONAL.` / `04 M-TARGET USAGE INTEGER.`
  (artifact:110-111). The source's pattern-match failure on absent/wrong-shape
  datum → `IF BOUNTY-DATUM IS OMITTED REJECT BECAUSE "SPENDING DATUM IS
  REQUIRED"` (artifact:118-120), direction preserved (reject), same literal as
  LOCK:54.
- Redeemer: source `RedeemerType MathBounty = Integer` (MathBounty.hs:74-77) →
  `02 REDEEMER USAGE INTEGER.` (artifact:101), the accepted CU-107 posture
  (CU-107 `.cabol:110`).
- No strengthening (A2): the deadline leg is commented out in the source
  (MathBounty.hs:51, 63-66 — verified: line 51 `--   , mDeadline :: POSIXTime`,
  lines 63-66 the commented `deadlineReached`); no validity-range or signer
  check added. Source checks no signature and no output destination; artifact
  adds none. TxInfo stays fully opaque FILLER (artifact:82-97) — correct, since
  `ctx` is unused in the active source body.
- Dual-purpose subject selection honestly recorded: off-chain wallet endpoints
  (MathBounty.hs:126-133 bounty, 151-172 solution, 121-123 schema) and emulator
  trace (188-204; target 4, 10_000_000 lovelace, solution 2 at :197/:199/:202)
  disclosed as untranslated wallet-side code in banner (artifact:49-54) and
  LIMITATIONS cabol section (line 9). Purpose `spending` is the source's own
  naming (MathBounty.hs:56 "This method is the spending validator").
- Net acceptance relation (CBL-28) stated in the banner (artifact:56-64)
  "neither weaker nor stronger", with the one corner disclosed: the square runs
  in `PIC S9(18) COMP-5` vs the source's arbitrary-precision Integer
  (LIMITATIONS cabol line 4). This placement matches accepted precedent for
  fully-expressible policies: CU-005/041/112 (r1 ACCEPT) carry no net-relation
  bullet at all; the bullet appears in LIMITATIONS only where a leg is
  inexpressible (CU-017:3, CU-107:10, CU-124:18). CU-133 is at or above that
  baseline — no finding.

Every banner/LIMITATIONS line citation I checked against MathBounty.hs was
accurate (60-62, 49-54, 54, 74-77, 51, 63-66, 126-133, 151-172, 121-123,
188-204, 196-202 values).

### 2. Surface legality (blocking) — PASS

Judged by sanction (LOCK / Phase 8 authority / style guide), not route
acceptance. Every form used:

- `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` /
  16 × `03 FILLER USAGE DATA. *> …` — LOCK:10-29 verbatim shape; Phase 8 LD-C3
  ("One inline, tagged LINKAGE record", "FILLER consumes one unused position",
  "Plutus V3 TxInfo has sixteen fields. All sixteen positions appear above");
  all 16 TxInfo positions present in source order (CBL-09: no renumbering).
- `02 REDEEMER USAGE INTEGER.` — CU-107 `.cabol:110` (W3 accepted precedent);
  CBL-09 "type the fields you use".
- `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` /
  `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` —
  LOCK:34-37 verbatim.
- `03 … USAGE DATA TAG 0 OPTIONAL.` + typed 04 subordinate — LOCK:40-43 shape;
  boundary profile per Phase 8 ("Missing, extra, wrong-tag, and wrong-type
  shapes reject"; "IS OMITTED selects the explicit REJECT branch" for CABOL).
- No `SCRIPT-PURPOSE.` on the tagged LINKAGE — CBL-04/LD-C3 mandate; purpose
  declared in the header banner (`* purpose: spending`, artifact:8).
- `WORKING-STORAGE SECTION.` + `01 WS-SOLUTION-CHECK.` + `05 … PIC S9(18) USAGE
  COMP-5 VALUE 0.` — CBL-21/CBL-22, FC03:24-27 (same section order
  WORKING-STORAGE → LINKAGE, same column layout).
- `MOVE … TO …` — GRAMMAR §5 line 140; FC04:57. `COMPUTE id = a * b` — GRAMMAR
  §5 lines 143/196 (`<term> ::= <factor> { ( * | / ) <factor> }`); accepted
  campaign precedent CU-007 `.cabol` (w2), CU-023 (w2), CU-039 (w1), e.g.
  `COMPUTE WS-DOUBLE = WS-IN-LOVELACE * 2`.
- `IF … IS OMITTED` / `IS NOT EQUAL TO` word relationals — CBL-13 (LOCK:47,
  FC04:52); qualified `M-TARGET OF BOUNTY-DATUM` — CBL-12/GRAMMAR line 191.
- `REJECT BECAUSE "…"` with distinct literals + final `ACCEPT.` — CBL-07.
  Sentence = statement sequence with final period — GRAMMAR line 109; LOCK's
  minimal-period style (LOCK:52 `ACCEPT` bare inside IF).
- No invented syntax, no COPY/pseudo-imports, no embedded UPLC, no
  cross-language leakage in code (banner quotes `x*x == y` only as source
  citation inside comments, standard campaign practice per CU-107's python
  quotes). CBL-02 columns verified: no tabs (grep exit 1); `*` comments at
  col 7; divisions/01/paragraph names at col 8; sentences at col 12.

### 3. Idiomaticity (quality) — PASS

Reads like the canonical set: verb-noun paragraph `VALIDATE-SOLUTION.`
(traces to source `validateSolution`, CBL-20), policy-narrating numbered
comments (CBL-23), WS- scratch (CBL-21), word relationals, distinct reject
literals, `ACCEPT.` last. The MOVE-then-COMPUTE two-step through WS-GUESS is
idiomatic COBOL (no computing directly on LINKAGE). CONTRACT-ID derived from
the unit id (CBL-20). Lane id `w7-cu-0133-cabol` follows the wave-unit
convention (CU-107 uses `w3-cu-0107-cabol`). No non-idiomatic-but-legal
constructs found.

### 4. Honesty (blocking) — PASS

Every testable SOURCE.md/LIMITATIONS.md claim audited against reality (see
class 1): all source line citations accurate; the S9(18) carrier corner
disclosed in both banner and LIMITATIONS with no overstatement ("behavior
carrier-defined on this surface, unverified"); no semantic-equivalence claim
made; LIMITATIONS.md exists with real content; no fabricated verification
data (VERIFICATION.md's parse record reproduced exactly by me, below). The
lane's own uncertainties paragraph honestly flags what it did not verify.
The five sibling artifacts exist (.abas/.cabol/.clog/.karda/.pascard),
consistent with SOURCE.md's 5-lane record.

### 5. License/provenance (blocking) — PASS

Header (artifact:1-12) carries all twelve A1 fields: unit-id, corpus-row
CC-0133, repo, pin, path, source-sha256, license Apache-2.0, purpose
spending, base-commit, date 2026-09-30, lane, reviewer. SOURCE.md carries the
same block. Source sha256 verified by me (below) and matches. License
Apache-2.0 matches the corpus row as given in the review ask; the LIMITATIONS
hedging language about W7 user-ruling promotions is a disclosure and judged
as such (CC-0133's record is already Apache-2.0, so the hedge is moot but
harmless). Reviewer field reads `queued (a senior review is pending; you
never self-accept)` — the dominant campaign convention (105 of 154 cabol
artifacts by my census) and correct for a first-round artifact: this is W7
round 1, no earlier review round, so no reviewer id is owed.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line. I reproduced it
myself:

```
$ _build/install/default/bin/cabol parse \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.cabol:80:36
…
Error: Unknown keyword '0'
EXIT=1
```

Exit 1, first diagnostic `[CABOL-SYNTAX-ERROR] …cabol:80:36` — identical to
VERIFICATION.md line 14. Line 80 is the locked `01 SCRIPT-CONTEXT USAGE DATA
TAG 0.` form; the failure is the same class the locked fixture itself produces
(style-guide A6 caveat, verified 2026-09-22 at the base pin: LOCK → exit 1 at
10:36, `Error: Unknown keyword '0'`). This is pre-lock route rejection of a
sanctioned locked form — evidence, not a defect. Note: the installed binary
symlink (`_build/install/default/bin/cabol → default/src/cabol.exe`, mtime
2026-10-02) post-dates the base pin (working tree carries the 2026-10-02
lexer fix); the reproduced diagnostic is nonetheless character-identical to
the recorded one, so reproduction is faithful.

## a6_confirmed determination

TRUE. (a) Every locked-surface form the artifact uses is authority-sanctioned
(enumerated under class 2: LOCK verbatim shapes, LD-C3, CBL-04/07/09/12/13/21/22,
CU-107 redeemer precedent, GRAMMAR-sanctioned COMPUTE with campaign precedent).
(b) The parse failure is reproduced and logged (class 6). Since the route
rejects, the recording posture is accepted-pending-route (plan §8 A6).

## Checks run (all executed in this review session)

1. `shasum -a 256` on source MathBounty.hs → `b653bfd9f2cbc3f189321f9aff183c8c643292294e0e16bb2fc57ac0b9ff0f78` (matches expected; read the file in full, 206 lines).
2. `shasum -a 256` on the artifact → `c63d56686f51d49a98ea72367ae22c10dccef72d10b88d712290a3fc65431b82` (matches the ask).
3. `_build/install/default/bin/cabol parse <artifact>` from the repo root → exit 1, `[CABOL-SYNTAX-ERROR] …:80:36`, `Error: Unknown keyword '0'` (reproduces VERIFICATION.md exactly).
4. `shasum -a 256` on `test/family/locked_fc01/family_vesting_claim.cabol` → `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` (matches style-guide pin).
5. Read in full: the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK, FC03 ref.cabol, CU-107 `.cabol`; grepped the FC00-FC07 set and the corpus-idiomatic tree for MOVE/COMPUTE/MULTIPLY precedent and reviewer-field conventions.
6. Grammar checks: `docs/CABOL - Formal Grammar Specification.md` lines 107-209 (sentence/statement structure, MOVE line 140, COMPUTE line 143, `*`/`/` in `<term>` line 196, qualified-reference line 191).
7. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`): extracted LD-C3 text, the sixteen-TxInfo-fields law, the OPTIONAL/IS OMITTED native-failure table, and the "Missing, extra, wrong-tag, and wrong-type shapes reject" boundary profile.
8. Source line-citation audit: every banner/LIMITATIONS citation checked against MathBounty.hs (all accurate; details under class 1).
9. Census greps: reviewer-field forms across all 154 cabol artifacts; net-acceptance placement across accepted pilot units (CU-005/017/041/112) and CU-107/CU-124; W7 LIMITATIONS cabol sections (6/27 carry a net bullet; none is owed for a fully-expressible policy per accepted precedent).
10. Tab/column audit of the artifact (no tabs; CBL-02 columns hold).

## What I did NOT check

- The four sibling-language cells (.pascard/.abas/.karda/.clog) are out of
  scope for this review; their VERIFICATION.md entries were not re-run.
- No dune/make build was run (per instructions); the installed `cabol` binary
  used for the parse reproduction is a post-base working-tree build (see class
  6 note) — a base-pinned binary rerun was not possible without building.
- No execution/compilation of the artifact (corpus execution forbidden; CABOL
  compile would require a build). The carrier behavior at |x*x| >= 10^18
  remains unverified, as LIMITATIONS honestly states.
- The corpus row's license record in campaign ledgers was not independently
  read; Apache-2.0 is taken from the review ask (which also gives it as the
  corpus row's license) and judged as disclosure only.
- The controller's "5/5 provenance_ok" claim was verified for the cabol cell
  end-to-end (repo/pin/path/sha) and for sibling file existence only.

## Non-blocking observations for the controller

1. Unit-level posture divergence (reconciliation item per the W7 review law,
   not a per-cell defect): cabol expresses the full x*x == y policy;
   pascard is documented fail-open (no arithmetic); adabasic/karda/cardalog
   are fail-closed/reject-all. Each is honestly recorded with its net
   acceptance relation in LIMITATIONS.md.
2. The net-relation sentence lives in the artifact banner; the LIMITATIONS
   cabol section carries the carrier-corner bullet only. This matches or
   exceeds accepted precedent for fully-expressible policies (CU-005/041/112
   carry neither), so it is recorded here as an observation, not a finding.
