# REVIEW — CU-053-cip-113-programmable-tokens-platform x cabol (W3 review round 1, campaign plan T-21)

**VERDICT: REVISE** (**a6_confirmed: true**; mechanical state `parse-rejected-route-prelock`
reproduced and logged this session; two blocking findings, both repairable with exact
corrections — F-1 class 1 fidelity/A2 recording, F-2 class 3 idiomaticity/CBL-28). This is
round 1 of the ≤2 revise-round law (plan L-5); the corrections below go to a fresh revise lane.

Reviewer identity: **model GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
direction after the Kimi allowance was exhausted (CLAUDE.md, DEFECT-REMEDIATION-PACKET §2
fallback law). Review date 2026-09-27. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified ancestor of HEAD:
`git merge-base --is-ancestor 2c2700dcc… HEAD` → exit 0). Reviewer is not the author lane
(`w3-cu-0053-cabol`). The translator's self-report was not requested, reconstructed, or
consulted (bias control, plan §9); SOURCE.md and LIMITATIONS.md were audited as claims,
never credited as proof.

Artifact under review (sha256 `8a0fabe45bef45e07c0e5e8b8e59d47eed77e806796eb889131c116da25d3558`,
re-verified this session, matches the ask's pin; 436 lines):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.cabol`

Source of record read IN FULL and hash-verified this session (sha256
`77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327`, matches the corpus
expectation): `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cip113-programmable-tokens-platform/e63fa0af433e/src/substandards/freeze-and-seize/validators/blacklist_mint.ak`
(146 lines; the on-disk checkout dir is the 12-char prefix `e63fa0af433e` of the pinned
commit — the ask's full-commit path spelling does not exist literally on disk, the file it
names does and matches the expected hash). The source's own dependencies
(`lib/linked_list.ak` 211 lines, `lib/types.ak` 117, `lib/utils.ak` 131,
`validators/blacklist_spend.ak` 31, same commit) were also read in full, because the
artifact's banner and LIMITATIONS cite them as the policy's real specification. All line
citations "blacklist_mint.ak:N / linked_list.ak:N / types.ak:N / utils.ak:N /
blacklist_spend.ak:N" below are from those reads.

---

## Checks run (this session, exact commands and outputs)

1. `shasum -a 256 <artifact>` → `8a0fabe4…d3558` ✓ matches the ask's pin.
   `shasum -a 256 <blacklist_mint.ak>` → `77bcafff…56327` ✓ matches the corpus expectation
   (corroborates LIMITATIONS.md:19's "Source sha256 re-verified this session" claim).
2. Parse gate, exactly as the ask names it, from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.cabol`
   → **exit 1**, diagnostic
   `…CU-053-….cabol:179:36: Syntax error … Error: Unknown keyword '0'` on
   `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` (artifact:179).
   This reproduces VERIFICATION.md's recorded exit 1, mechanical state
   `parse-rejected-route-prelock`, and its recorded first diagnostic (`…cabol:179:36: examples/corps…`,
   truncated in the file exactly where my reproduction's prefix ends). It is the
   LOCK-expected pre-lock rejection of the locked `USAGE DATA TAG 0` form (style-guide
   §Surface-baseline caveat: LOCK itself parses exit 1, `Unknown keyword '0'` at 10:36) —
   A6 evidence, not a defect.
3. Compiler grounding of every CALL/FUNCTION spelling used (read-only `grep`/`sed` in src/):
   builtin CALL table `src/cps/transform.ml:3611-3644` registers all six names the artifact
   uses — `value-of-mint-asset` (3611), `count-tx-inputs-at-script` (3616),
   `count-tx-outputs-at-script` (3618), `read-output-datum-field-data` (3628),
   `read-input-datum-field-bytes` (3633), `data-equals` (3644). `FUNCTION <name>` parses as
   an open identifier (`src/parser/parser.mly:1417`, `FUNCTION fname = IDENTIFIER`);
   `LT-BYTES` resolves to `PLessThanByteString` (`src/cps/transform_expr.ml:1152-1154`,
   both the `LT-BYTESTRING` and `LT-BYTES` spellings) and is exercised by the compiler's own
   suite (`test/test_call_cps.ml:986,1016`); `LENGTH-BYTES` is in GRAMMAR §6
   (`docs/CABOL - Formal Grammar Specification.md:209`).
4. At-script probe semantics grounded in the lowering: `src/cps/transform_v3_helpers.ml:2307-2308`
   ("Find the FIRST spending input at [hash_data_term] (**matching payment credential**)"),
   `:2313-2316` ("Aborts via TError … if the matched input carries no inline datum"),
   `:2319-2322` ("First-match semantics"), and the actual access path
   `access_field_at addr_flds 0 cred_d` + `script_credential_equals` (`:1169`, `:1284`) —
   Address field 0 (payment credential) only; the staking credential (field 1) is never read.
5. Banner citation audit against the corpus deps — every checked reference is accurate:
   `linked_list.ak:47-74` = `validate_blacklist_node_output` (Value legs at 55, 59, 70, 71;
   `bytearray_lt(node.key, node.next)` at 65); `:77-108` = `collect_node_ios` with the
   full-address uniformity expect at `:96-107`; `:136-155` = `validate_blacklist_init`
   (one output 143, no inputs 148, key `""` 150, sentinel 151, origin mint 153);
   `:195-210` = `is_inserted/is_updated_blacklist_node`; `types.ak:8` = `origin_node_tn = #""`;
   `types.ak:36-41` = `BlacklistNode{key,next}`; `types.ak:99-106` = `BlacklistRedeemer`
   (declaration order Init/Insert/Remove ⇒ Constr 0/1/2); `utils.ak:12-15` =
   `expect_inline_datum`; `:79-81` = `is_signed_by`; `:103-105` = `bytearray_lt`;
   `blacklist_spend.ak:14` = `validator blacklist_spend(blacklist_cs: PolicyId)`.
6. Sentinel byte count: artifact:248 `x"ffff…"` contains exactly 60 `f` characters
   (`awk 'NR==248 … | grep -o 'f' | wc -l` → 60) = 30 bytes; `linked_list.ak:151` literal
   likewise 60 `f`'s. ✓
7. Precedent survey (accepted artifacts + campaign conventions):
   - Minting shell identical to the accepted pilot CU-201 (`.cabol:82-86`):
     `02 MINTING-INFO USAGE DATA TAG 0.` / `03 POLICY-SYMBOL USAGE DATA.`, same banner
     explanation, `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (FC04:5 spelling, CBL-04),
     no `SCRIPT-PURPOSE` (grep count 0 in CU-053 — correct for a tagged-LINKAGE artifact, CBL-04).
   - `VALIDATE SIGNATURE OF WS-<item>` precedent: CU-007:231, CU-008:267, CU-014:204-205,
     CU-020:259, CU-024:321, CU-031:154 (CBL-17 family).
   - `WHEN CONSTR n ()` empty binds: campaign-wide (CU-005, CU-017, CU-020, …; grammar-legal
     per `src/parser/parser.mly:1638-1642` `separated_list(COMMA_DELIM, constr_bind)` —
     the LIMITATIONS.md:19 claim is true).
   - WS-level `USAGE DATA` scratch: accepted pilot CU-084:53 `05 WS-POLICY-TOKENS USAGE DATA.`
   - `x""` literals: campaign-wide incl. accepted CU-201.
   - Lane id `w3-cu-0053-cabol` matches the W3 convention (`w3-cu-0052-cabol`,
     `w3-cu-0137-cabol`; cf. w2-r2 review noting `w2-cu-0008-cabol` as work-order-pinned).
   - `CURRENT-POLICY-ID` used by CU-020/051/052/084/137/201/203/227.
8. LIMITATIONS.md:19 parser claims verified: purpose defaults to Spending without
   SCRIPT-PURPOSE (`src/parser/parser.mly:164-166` `| None -> Spending`); empty-bind list
   grammar-legal (parser.mly:1638-1642); the EVALUATE-MATCHING machinery with plain
   identifier binds sits at `src/cps/transform.ml:3936+` (`transform_evaluate_matching`) —
   no length check on bind targets exists anywhere in the bind grammar (parser.mly:1644-1645).
9. Fixed-column layout (CBL-02): awk column scan — all content starts at col ≥ 8, every
   full-line comment has `*` exactly at col 7, zero tab characters. Five lines exceed 72
   columns (3, 5, 6, 12 = banner comments; 248 = the 92-col sentinel continuation);
   >72-col code lines also occur in Kimi-reviewed units (CU-016:197, CU-019:74, CU-035:138,
   CU-047:99, CU-061:126), so this is campaign-tolerated, cosmetic only.
10. Provenance cross-checks: corpus catalogue row CC-0053 (corpus `catalogue/`) matches
    repo/category "Token / policy framework" and the platform repo URL; the corpus license
    record `licenses/cardano-foundation/cip113-programmable-tokens-platform/e63fa0af433e/LICENSE`
    begins "Apache License" ✓ (permissive — no A8 hygiene issue);
    `git merge-base --is-ancestor 2c2700dcc… HEAD` → exit 0 ✓.

## Fidelity audit (class 1) — leg-by-leg against blacklist_mint.ak + deps

Traceable and faithful (verified this session): redeemer dispatch Constr 0/1/2 with
`WHEN OTHER` reject (source `when redeemer is` on a foreign shape fails; types.ak:99-106
order); manager-signature gates on both Insert and Remove (39-43, 92-96) via
`VALIDATE SIGNATURE OF WS-MANAGER-PKH`; the 28-byte key check in Insert only (77) — the
artifact deliberately keeps it out of Remove, exactly where the source puts it; mint
quantity 1 under `(CURRENT-POLICY-ID, key)` (51, 79) and burn quantity −1 under
`(CURRENT-POLICY-ID, key)` (117) via `value-of-mint-asset`; the origin constants `""`
(150, types.ak:8) and 30×0xff (151) — byte-counted both sides; the covering-order legs
`covering.key < key < covering.next` (81-82) via `FUNCTION LT-BYTES`; the first-output
updated-vs-inserted disjunction (62-74) — the artifact's IF/ELSE reproduces
`is_updated_blacklist_node` (`key==cov.key && next==key`, linked_list.ak:204-210) and
`is_inserted_blacklist_node` (`key==key && next==cov.next`, 195-201) exactly, with the
two branches mutually exclusive given the enforced `cov.key < key`; per-node ordering
`out.key < out.next` (linked_list.ak:65); the Remove branch legs reachable through the
first input and the output (119-130); Init counts (148, 143) and the origin mint (153).
The `has_nft` → quantity==1 mapping matches the source's own comment
(blacklist_mint.ak:50 "Must mint exactly one node token", linked_list.ak:152) and the
accepted CU-201 mapping; the karda section of LIMITATIONS honestly notes the source
*comment's* stronger "and no other tokens" reading is not enforced by the check alone.

Recorded gaps (all verified honest, none silenced): utxo_ref one-shot leg (28-32 —
`SELECT UTXO-REFERENCE` needs a literal the parameterized source does not carry; refusing
to fabricate is CBL-30(3)/CBL-26-correct, cf. CU-201 where the source itself hardcoded
`#abc123`); manager_pkh and node-script hash as disclosed `VALUE SPACES` placeholders
(CU-084 idiom; fail-closed verified by reasoning over the checks: unpinned ⇒ census 0 ⇒
every arm's count leg rejects); per-output Value legs of
`validate_blacklist_node_output` (linked_list.ak:55, 59, 70, 71); Insert's second node
output; Remove's node_b legs and the `else` fail (129); datum-arity tolerance of the
positional probes; Init `key<next` implied by the pinned constants (acceptance-equivalent,
correct). The `else(_) { fail }` arm (143-145) is not separately recorded but is subsumed
by construction: the artifact is a minting policy (`MINTING-POLICY-OF` + `MINTING-INFO
TAG 0`) and cannot be invoked under another purpose. Not a gap.

**F-1 (class 1, fidelity/A2 — blocking):** the address-proxy *direction* is misrecorded
as one-sided strength, on two concrete dimensions:

- (a) Banner artifact:66-69 claims `collect_node_ios`'s uniformity leg
  ("all node outputs share the first node input's address", linked_list.ak:96-107,
  `output.address == expected_address` — **full** Address = payment + staking credential)
  is "subsumed, and strengthened, by construction" by pinning WS-NODE-SCRIPT. False: the
  at-script probes match the **payment credential only** (grounded in checks 4 above:
  transform_v3_helpers.ml:2307-2308 and `access_field_at addr_flds 0`). Node IOs at
  blacklist_spend with differing staking credentials pass the artifact's census but fail
  the source's uniformity expect — the artifact is *weaker* on that leg, not stronger.
- (b) Node-token-carrying IOs at any other payment credential are invisible to the census,
  while the source counts them by token presence and its exact-N destructurings
  (`expect [covering_input]` 46, `list.length == 2` 84, `expect [node_a, node_b]` 108,
  `expect [output_node_out]` 111) then reject: e.g. an Insert spending the covering node
  at the script plus a second node UTxO at a foreign address, or two script-address
  outputs plus one node-token output at a foreign address, is source-reject /
  artifact-accept. Neither dimension appears in the LIMITATIONS cabol gap list
  (LIMITATIONS.md:9-18), which instead asserts "stronger address pinning than source"
  (line 11); the banner net-relation likewise claims only "stronger on the address-pinning
  proxy" (artifact:115-117).

Precedent: CU-013-cabol W3-r1 F-1 (Kimi, REVISE) — the identical probe-granularity
mismatch (payment-credential probes vs a full-address source leg) without recording was
treated as a blocking class-1 finding there; consistency demands the same here.

Exact correction (revise lane): in the banner, replace artifact:66-69 with a statement
that the probes match the payment (script) credential only, so the linked_list.ak:96-107
full-address uniformity leg is neither subsumed nor strengthened (staking-credential
divergence among node IOs is unverifiable — weaker); add two gap bullets to the cabol
section of LIMITATIONS.md (staking-credential uniformity unverifiable;
census-invisible foreign-address node IOs — weaker, with the two concrete
accept-where-source-rejects shapes); and make the net-relation two-sided (stronger on
payment-credential pinning; weaker on the two recorded dimensions).

**F-2 (class 3, idiomaticity/CBL-28 — blocking):** the cabol section of LIMITATIONS.md has
no net-acceptance-relation sentence, which CBL-28 makes mandatory for every LIMITATIONS
language section. All four sibling sections carry one (LIMITATIONS.md:35 pascard, :47
adabasic, :55 karda, :75 cardalog); the cabol section (lines 9-19) ends at the A6 note and
lane uncertainties. The artifact banner contains the text (artifact:114-124) but the
LIMITATIONS section does not — the same defect CU-013-cabol W3-r1 F-2 (Kimi) returned
REVISE for. Exact correction: append to the cabol section a sentence of the form (updated
per F-1): "Net acceptance relation: weaker than the source on the utxo_ref one-shot leg,
the per-output Value legs, Insert's second output, Remove's node_b legs, datum arity,
staking-credential uniformity, and census-invisible foreign-address node IOs; stronger on
payment-credential address pinning; exact on redeemer dispatch, the manager gates, the
mint/burn quantities by token name, the key length, the origin constants, and the
covering-order legs; with either placeholder unresolved it rejects every transaction."

## Class 2 — surface legality: PASS

Every form is sanctioned: locked tagged positional LINKAGE (LOCK:10-29 shape; `FILLER
USAGE DATA` for unused slots per CBL-09 — replacing TIME-RANGE/SIGNATORY with commented
FILLERs is exactly the sanctioned skip pattern); `02 REDEEMER USAGE DATA.` (LOCK:31);
`MINTING-INFO … TAG 0` with `POLICY-SYMBOL` (accepted CU-201:82-86 byte-for-byte; Plutus
V3 ScriptInfo minting constructor is Constr 0); no `SCRIPT-PURPOSE` on the tagged-linkage
surface (CBL-04); `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (FC04:5); CALL spellings
all in the shipped builtin table (check 3); `EVALUATE MATCHING … WHEN CONSTR n (binds)`
with `WHEN OTHER` and `END-EVALUATE.` (CBL-14/15); word relationals inside IF/ELSE/END-IF
(CBL-13); `COMPUTE … FUNCTION LENGTH-BYTES(…)` (GRAMMAR §6:209); PIC conventions
(CBL-21/22); distinct REJECT BECAUSE literals per branch, `ACCEPT.` last (CBL-07);
single self-contained file, no imports/COPY/embedded UPLC (CBL-24, A7); fixed columns
(check 9). No cross-language leakage found. Route behavior was not used as the legality
test (A6 caveat honored).

## Class 4 — honesty: no REJECT grounds

Every testable companion claim audited this session verified true (sha256
re-verifications, every banner line citation to the corpus deps, the probe fail-closed and
first-match claims grounded in the compiler lowering, the parser.mly/transform.ml claims
in LIMITATIONS.md:19, the 30-byte sentinel count, the has_nft quantity reading). VERIFICATION.md's
cabol row matches my own gate reproduction exactly. The F-1 overstatement is a direction
error in recording a *disclosed* mechanism (the banner openly calls the census "an
address-keyed proxy for the token-keyed filter", artifact:61-63) — a repairable recording
defect, not fabricated or dishonest evidence; REJECT is reserved for the latter per rubric
§2 and the CU-013 precedent.

## Class 5 — license/provenance: PASS

All twelve A1 fields present and correct in the banner (unit-id, corpus-row CC-0053,
repo, pinned commit, path, source sha256, Apache-2.0 — verified against the corpus license
record, base commit — verified ancestor, date 2026-09-27, lane `w3-cu-0053-cabol` — W3
convention, reviewer `queued` — correct for a round-1 artifact, never self-filled per
CBL-30(1)). SOURCE.md fields match the catalogue row. Purpose `minting` is the pinned
file's own purpose inside the multi-purpose CC-0053 row (minting + spending + governance)
— a purpose selection, not a swap; the spending companion is even disclosed as the
node-address source (banner:25-27, blacklist_spend.ak:14).

## Class 6 — parse evidence: PASS

VERIFICATION.md records the exact command form, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line; my independent rerun
(check 2) reproduces exit 1 and the `179:36 … Unknown keyword '0'` diagnostic on the
locked `USAGE DATA TAG 0` form — the LOCK-expected pre-lock rejection (A6).

## A6 determination

`a6_confirmed: true`. Every locked-surface form the artifact uses is
authority-sanctioned (LOCK, CBL-01..CBL-30, FC04, accepted CU-201 minting shell, shipped
builtin CALL table; one form noted below), and the parse failure is reproduced and logged.
Observation O-1 (non-blocking, for the record): `FUNCTION LT-BYTES` (artifact:318, 323,
354, 424) has no LOCK/FC/accepted-corpus precedent and is absent from GRAMMAR §6's
function-name catalogue (which lists LENGTH-BYTES); it is nonetheless a compiler-shipped
spelling (transform_expr.ml:1154, test_call_cps.ml:986) of the documented comparison
family (`docs/Extended-Syntax-Summary.md:41` ships `LT-BYTESTRING`; the `-BYTES` alias
family is used across the repo's contract corpus, e.g. `FUNCTION EQ-BYTES` in
test/contracts/bank_12:93). Under the style guide's "GRAMMAR is a floor, not the ceiling"
I judge it shipped-not-invented; because the parse route dies at 179:36 before FUNCTION
resolution, the gate neither confirms nor denies it — semantic recognition rests on the
transform_expr.ml evidence. Observation O-2 (non-blocking): line 248 runs to column 92;
campaign-tolerated, cosmetic.

## What I did NOT check

- I did not run `dune build`/`make` (forbidden by the ask); the `cabol` binary was the
  existing `_build/install/default/bin/cabol` snapshot (symlink to
  `../../../default/src/cabol.exe`, dated Sep 28 11:03). I did not verify that snapshot
  was built at the base commit — the gate reproduction matches VERIFICATION.md's record,
  which is the A5/A6 requirement.
- I did not execute or semantically run the artifact (no UPLC execution, no `uplc`
  route); route acceptance was deliberately not used as a legality test.
- I did not review the sibling `.pascard/.abas/.karda/.clog` artifacts of this unit
  (separate review cells) beyond reading their LIMITATIONS sections for honesty
  cross-auditing of shared source facts (sentinel size, has_nft semantics, tag order —
  all consistent with my own reads).
- I did not verify the aiken-lang/stdlib v3.0.0 `has_nft` implementation source (not
  vendored in the corpus); its quantity==1 semantics rest on the source's own comments,
  the mirror-image `quantity_of == -1` leg at blacklist_mint.ak:117, and the accepted
  CU-201 mapping — recorded here as the evidentiary basis, not as direct verification.
- I did not touch any campaign ledger, STATUS.md, or the artifact itself; my only writes
  are REVIEW.md and SHA256SUMS in this dossier.
