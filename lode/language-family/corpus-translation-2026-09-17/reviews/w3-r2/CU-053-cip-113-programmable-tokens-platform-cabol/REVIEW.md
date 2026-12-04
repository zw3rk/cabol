# REVIEW — CU-053-cip-113-programmable-tokens-platform x cabol (W3 review round 2 — FINAL, campaign plan T-21/L-5)

**VERDICT: ACCEPT** (accepted-pending-route; **a6_confirmed: true**). All four round-1
corrections applied exactly (two blocking findings F-1 and F-2, both cured); a fresh
six-class scoring of the revised bytes finds zero blocking findings and no defect
introduced by the revision. Per the verdict law this ACCEPT is FINAL at this round.

Reviewer identity: **model GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction after the Kimi allowance was exhausted (CLAUDE.md). Review date
2026-09-28. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
(`git merge-base --is-ancestor 2c2700dcc… HEAD` → exit 0, run this session; HEAD
`b91113cfa0e24ea13467ef08689266bebb3f5af8`). Reviewer is not the author lane
(`w3-cu-0053-cabol`). The translator's and reviser's self-reports are not in the repo
and were neither requested nor reconstructed (bias control, plan §9); SOURCE.md and
LIMITATIONS.md were audited as controller-assembled claims, never credited as proof.

Artifact under review (442 lines, sha256
`c4d8f75398a62a69f4e285a549649f01f956e84e9adfe8ce59ef9a86a4853172`, re-verified this
session via `shasum -a 256`, matches the ask's pin — the bytes CHANGED from round 1's
`8a0fabe4…d3558`, i.e. a revision happened):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.cabol`

Source of record read IN FULL and hash-verified this session (sha256
`77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327`, matches the corpus
expectation): `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cip113-programmable-tokens-platform/e63fa0af433e/src/substandards/freeze-and-seize/validators/blacklist_mint.ak`
(146 lines; the on-disk checkout dir is the 12-char prefix `e63fa0af433e` of the pinned
commit). The source's real-specification dependencies were also read IN FULL and
hash-verified this session (hashes in SHA256SUMS): `lib/linked_list.ak` (211),
`lib/types.ak` (117), `lib/utils.ak` (131), `validators/blacklist_spend.ak` (31) — all
unchanged from round 1 (hashes match the round-1 dossier's records). All "blacklist_mint.ak:N
/ linked_list.ak:N / types.ak:N / utils.ak:N / blacklist_spend.ak:N" citations below are
from those reads.

---

## Round-1 corrections — verification on the current bytes

Round-1 dossier: `reviews/w3-r1/CU-053-cip-113-programmable-tokens-platform-cabol/REVIEW.md`
(verdict REVISE; F-1 class 1, F-2 class 3). One line per round-1 finding:

- **F-1(a) (banner misrecords the address proxy as one-sided strength) — applied-exactly.**
  Round-1 ordered the artifact's then-lines 66-69 ("subsumed, and strengthened, by
  construction") replaced by a payment-credential-only statement. Current
  artifact:66-72 reads: "The probes match the payment (script) credential only, so
  collect_node_ios's requirement that all node outputs share the first node input's full
  address (96-107: payment + staking credential) is neither subsumed nor strengthened:
  staking-credential divergence among node IOs is unverifiable (weaker)." — the exact
  ordered content. `grep -n "subsumed, and strengthened"` over the artifact and
  LIMITATIONS.md → no matches (old text gone). I independently re-grounded the
  statement's premise in the compiler: `src/cps/transform_v3_helpers.ml` doc comment
  "Find the FIRST spending input at [hash_data_term] (**matching payment credential**)"
  (~:2306-2308) and `access_field_at addr_flds 0` + `script_credential_equals` as the
  only address access (grep this session: occurrences at :1089, :1179, :1242, :1283,
  :1339, :1389, :1480, :1618, :1745, :1870 — field 0 only; the staking credential,
  field 1, is never read). The corrected banner sentence is therefore not just present
  but true.
- **F-1(b) (two gap bullets in the cabol section of LIMITATIONS.md) — applied-exactly.**
  LIMITATIONS.md:12 = staking-credential uniformity unverifiable, with the compiler
  grounding (`transform_v3_helpers.ml:2307-2308, access_field_at addr_flds 0` — both
  citations verified true this session) and the accept-where-source-rejects direction
  ("node IOs at the script address with differing staking credentials pass the
  artifact's census but fail the source: weaker"). LIMITATIONS.md:13 =
  census-invisible foreign-address node IOs, with BOTH concrete shapes round 1 demanded
  ("Insert spending the covering node at the script plus a second node UTxO at a foreign
  address, or two script-address outputs plus one node-token output at a foreign
  address, is source-reject / artifact-accept: weaker") and the source's exact-N
  destructurings cited (46, 84, 108, 111 — all verified against my own reads).
- **F-1(c) (net-relation made two-sided) — applied-exactly.** LIMITATIONS.md:20 carries
  the full two-sided sentence (weaker on seven named dimensions including the two new
  ones; stronger on payment-credential address pinning; exact on six named leg families;
  fail-closed on unresolved placeholders). The artifact banner (114-131) carries the
  same two-sided relation, and LIMITATIONS.md:11's round-1 overstatement ("stronger
  address pinning than source") was re-qualified to "stronger payment-credential pinning
  than source" — accurate for the Init case too (source Init pins no address at all:
  `collect_node_ios` skips the uniformity expect when node_inputs is [],
  linked_list.ak:96-107).
- **F-2 (missing CBL-28 net-acceptance-relation sentence in the cabol LIMITATIONS
  section) — applied-exactly.** LIMITATIONS.md:20 is the sentence round 1 ordered,
  in the ordered form (same weaker-list, stronger dimension, exact-list, and the
  fail-closed tail "with either placeholder unresolved it rejects every transaction").

Companion re-gate note: VERIFICATION.md's cabol row now records
`mechanical state: parse-rejected-route-prelock (re-gated post w3-r1-revise 2026-09-28)`
with first diagnostic `…cabol:186:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-053-c…`
— the ask's expected `179:36` was the ROUND-1 artifact's line number; the revision's
banner additions moved `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` from line 179 to line 186.
My own reproduction (below) lands exactly at 186:36, so the re-gated record is the honest
one for the current bytes; the ask's constant is stale, not the record.

---

## Checks run (this session, exact commands and outputs)

1. `shasum -a 256 <artifact>` → `c4d8f75398a62a69f4e285a549649f01f956e84e9adfe8ce59ef9a86a4853172`
   ✓ matches the ask's pin. `shasum -a 256 <blacklist_mint.ak>` →
   `77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327` ✓ matches the
   corpus expectation. Dependency and companion hashes: see SHA256SUMS (LIMITATIONS.md
   and VERIFICATION.md changed vs round 1 — the corrections and the re-gate; SOURCE.md
   and all five corpus sources byte-identical to round 1).
2. Parse gate, exactly as the ask names it, from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.cabol`
   → **exit 1**, first diagnostic line
   `…CU-053-…cabol:186:36: …CU-053-…cabol:186:36: Syntax error`, `Error: Unknown
   keyword '0'` on `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` (artifact:186). This
   reproduces VERIFICATION.md's recorded exit 1, state, and diagnostic, and is the
   LOCK-expected pre-lock rejection (style-guide §Surface-baseline caveat: LOCK itself
   parses exit 1, `Unknown keyword '0'` at 10:36 — LOCK's own line 10 is the identical
   `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` form; LOCK sha256 re-verified this session =
   `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`, matching the
   style guide's pin). A6 evidence, not a defect.
3. Compiler grounding of every CALL/FUNCTION spelling the artifact uses (read-only
   grep/sed in src/): builtin CALL table `src/cps/transform.ml` registers all seven
   names — `count-tx-inputs-at-script` (:1337, :2799), `count-tx-outputs-at-script`
   (:1397, :3082), `value-of-mint-asset` (:2715), `read-input-datum-field-bytes`
   (:2846), `read-output-datum-field-bytes` (:3370, :3627),
   `read-output-datum-field-data` (:3392, :3628), `data-equals` (:3011). `FUNCTION
   LT-BYTES` resolves in `src/cps/transform_expr.ml:1154` (`"LT-BYTES" | "LT_BYTES"`
   alongside `"LT-BYTESTRING"`, :1152); the `-BYTES` alias family is used by the repo's
   own contract corpus (`test/contracts/bank_12_free_pass_replay_defect.cabol:93`
   `FUNCTION EQ-BYTES`); `LENGTH-BYTES` is in GRAMMAR §6
   (`docs/CABOL - Formal Grammar Specification.md:209`).
4. At-script probe semantics: `src/cps/transform_v3_helpers.ml` — "Find the FIRST
   spending input at [hash_data_term] (**matching payment credential**)", "Aborts via
   TError … if the matched input carries no inline datum", "{b First-match semantics}:
   … returns the first one in [txInfo.inputs] order" (~:2305-2322); address access is
   always `access_field_at addr_flds 0` + `script_credential_equals` (ten occurrences,
   listed under F-1(a)) — payment credential only, staking credential never read. This
   grounds the corrected banner text AND the fail-closed/first-match companion claims.
5. Sentinel byte count: artifact:255 `x"ffff…"` contains exactly 60 `f` characters
   (`awk 'NR==255 … | grep -o 'f' | wc -l` → 60) = 30 bytes;
   `linked_list.ak:151` literal likewise 60 `f`'s → 30 bytes. ✓
6. Column layout (CBL-02): awk scan — zero lines with content starting before col 8,
   zero comment lines with `*` outside col 7, zero tab characters. Five lines exceed 72
   columns (3, 5, 6, 12 = banner comments; 255 = the 92-col sentinel continuation) —
   same profile as round 1, campaign-tolerated (Kimi-reviewed CU-016:197, CU-019:74,
   CU-035:138, CU-047:99, CU-061:126 likewise), cosmetic only.
7. Precedent survey (accepted artifacts + campaign conventions):
   - Minting shell: CU-201 (`.cabol:17` `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".`,
     `:89-90` `02 MINTING-INFO USAGE DATA TAG 0.` / `03 POLICY-SYMBOL USAGE DATA.`,
     grep-confirmed NO `SCRIPT-PURPOSE`) — the artifact's :17 and :211-212 are the same
     shell; FC04:5 sanctions `MINTING-POLICY-OF`; CBL-04 forbids SCRIPT-PURPOSE on a
     tagged-LINKAGE artifact (grep over the artifact: zero occurrences of SCRIPT-PURPOSE,
     COPY, or import).
   - `VALIDATE SIGNATURE OF WS-<item>` precedent: CU-031:154,160 (grep this session;
     round 1 also cited CU-007:231, CU-008:267, CU-014:204-205, CU-020:259, CU-024:321).
   - WS-level `USAGE DATA` scratch: CU-084:53 `05 WS-POLICY-TOKENS USAGE DATA.` — same
     form as the artifact's WS-ORG-KEY/WS-ORG-NEXT (:175-176).
   - `x""` empty hex literal + `value-of-mint-asset USING CURRENT-POLICY-ID x""`:
     CU-201:124-127, byte-similar to the artifact's :264-266.
   - `WHEN CONSTR n ()` empty binds: grammar-legal (`src/parser/parser.mly` `when_constr_arm:
     WHEN CONSTR tag LPAREN binds = separated_list(COMMA_DELIM, constr_bind) RPAREN`,
     read this session at :1638-1642) and campaign-wide.
8. LIMITATIONS.md:22 lane-uncertainty claims re-verified: purpose defaults to Spending
   without SCRIPT-PURPOSE (`src/parser/parser.mly:164-166` `| None -> Spending  (*
   Default to spending validator *)`, read this session); `transform_evaluate_matching`
   lowers `EVALUATE MATCHING … WHEN CONSTR <tag> (<bind>, …) … WHEN OTHER … END-EVALUATE.`
   (`src/cps/transform.ml` ~:3936+, doc comment read this session) with plain-identifier
   binds and no length check (parser.mly `constr_bind: IDENTIFIER | UNDERSCORE`).
9. Provenance: `git merge-base --is-ancestor 2c2700dcc… HEAD` → exit 0 ✓; corpus license
   record `licenses/cardano-foundation/cip113-programmable-tokens-platform/e63fa0af433e/LICENSE`
   begins "Apache License / Version 2.0, January 2004" ✓ (permissive — no A8 issue);
   SOURCE.md fields match the ask's corpus row (CC-0053, repo, pin, path, source sha256,
   Apache-2.0, base commit, date, W3); lane id `w3-cu-0053-cabol` matches the W3
   convention (sibling `w3-cu-0052-cabol` unit CU-052 present in the same tree).

## Fidelity audit (class 1, fresh) — leg-by-leg against blacklist_mint.ak + deps

Traceable and faithful (all verified this session against my own reads): redeemer
dispatch Constr 0/1/2 with `WHEN OTHER` reject (types.ak:99-106 declaration order;
foreign redeemer shape fails in the source's `when` → artifact:436-438); manager gates
on Insert and Remove (39-43, 92-96) via `VALIDATE SIGNATURE OF WS-MANAGER-PKH`
(:274, :368); 28-byte key check in Insert ONLY (77) via `FUNCTION LENGTH-BYTES` (:307-312)
— exactly where the source puts it, and the banner:152-156 note that the PIC X(28) bind
imposes no length (so Remove of a non-28-byte key is not decoded away) matches both the
parser facts (check 8) and the source; mint quantity 1 under (CURRENT-POLICY-ID, key)
(51, 79) and burn −1 under (CURRENT-POLICY-ID, key) (117) via `value-of-mint-asset`
(:315-321, :371-377); origin constants "" (150, types.ak:8) and 30×0xff (151)
byte-counted both sides (check 5); covering-order `covering.key < key < covering.next`
(81-82) via `FUNCTION LT-BYTES` (:325-334); the first-output updated-vs-inserted
disjunction (:341-358) reproduces `is_updated_blacklist_node` (key==cov.key &&
next==key, linked_list.ak:204-210) and `is_inserted_blacklist_node` (key==key &&
next==cov.next, :195-201) exactly, the two branches mutually exclusive under the
enforced `cov.key < key`; per-node ordering `out.key < out.next` (linked_list.ak:65)
in Insert (:361-365) and Remove (:431-435); Remove branch legs reachable through the
first input and the output (:411-428 vs 121-127 — the node_a-removed conjunct
`output.next == node_a.next` and the node_b-removed conjuncts `output.key == node_a.key`
&& `node_a.next == key` are exactly the expressible conjuncts of 123/127); Init counts
(148 → :223-228 zero inputs; 143 → :231-236 one output) and the origin mint (153 →
:264-270). The `else(_) { fail }` arm (143-145) is subsumed by construction: the
artifact is a minting policy (`MINTING-POLICY-OF` + `MINTING-INFO TAG 0`) and cannot be
invoked under another purpose.

Recorded gaps (all verified honest, none silenced): utxo_ref one-shot leg (28-32,
LIMITATIONS:9 — `SELECT UTXO-REFERENCE` needs a hash#index literal per FC04:21-22, and
the parameterized source carries none; refusing to fabricate is CBL-30(3)-correct);
manager_pkh and node-script hash as disclosed `VALUE SPACES` placeholders
(LIMITATIONS:10-11, CU-084 idiom; fail-closed reasoning verified: unpinned ⇒ census 0
⇒ every arm's count leg rejects, and the datum probes TError — check 4); the two
round-1-F-1 dimensions (LIMITATIONS:12-13); per-output Value legs of
`validate_blacklist_node_output` (linked_list.ak:55, 59, 70, 71 — LIMITATIONS:14);
Insert's second node output (LIMITATIONS:15); Remove's node_b legs and the else fail
(129 — LIMITATIONS:16); datum-arity tolerance (LIMITATIONS:17); Init key<next implied
by the pinned constants (LIMITATIONS:18 — "" < 0xff…30 is lexicographically certain,
acceptance-equivalent). The address-proxy direction is now recorded two-sided and
accurately (F-1 verification above). The has_nft → quantity==1 mapping rests on the
source's own comments (blacklist_mint.ak:50, linked_list.ak:152), the mirror-image
`quantity_of == -1` leg (117), and the accepted CU-201 mapping; the karda section of
LIMITATIONS (:74) honestly records that the source comment's stronger "and no other
tokens" reading is not enforced by the check alone. Purpose `minting` is the pinned
file's own purpose inside the multi-purpose CC-0053 row (minting + spending +
governance) — a purpose selection, not a swap (A9); the spending companion is disclosed
as the node-address source (banner:24-27, blacklist_spend.ak:14).

**Class 1: PASS.**

## Class 2 — surface legality: PASS

Every form sanctioned: four divisions in fixed order closed by
`END CONTRACT CU-053-BLACKLIST-MINT.` (CBL-01, :13-14/:133-138/:214/:442); CONTRACT-ID
derived from the unit id (CBL-20); `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER."`
(FC04:5, :17); no SCRIPT-PURPOSE on the tagged-LINKAGE surface (CBL-04, grep-confirmed
zero); locked tagged positional LINKAGE with 16 `03 FILLER USAGE DATA. *>`-commented
TxInfo slots (LOCK:10-29 shape and skip pattern, CBL-09), `02 REDEEMER USAGE DATA.`
(LOCK:31, :206), `02 MINTING-INFO USAGE DATA TAG 0.` + `03 POLICY-SYMBOL USAGE DATA.`
(CU-201:89-90 byte-similar, :211-212; Plutus V3 minting ScriptInfo = Constr 0);
`EVALUATE MATCHING … WHEN CONSTR n (binds)` with `WHEN OTHER` and `END-EVALUATE.`
(CBL-14/15, :217-439); word relationals `IS (NOT) EQUAL TO` inside IF/ELSE/END-IF
(CBL-13 — no C-family operators anywhere); `COMPUTE … FUNCTION LENGTH-BYTES(…)`
(GRAMMAR §6:209, :307-308); `FUNCTION LT-BYTES` (compiler-shipped alias family, check 3
— shipped-not-invented under "GRAMMAR is a floor, not the ceiling"); all seven CALL
spellings in the shipped builtin table (check 3, LD-C4); PIC conventions (CBL-21/22:
`PIC X(28)` hashes, `PIC S9(18) USAGE COMP-5` counters); 23 distinct `REJECT BECAUSE`
literals with `ACCEPT.` last after END-EVALUATE (CBL-07, :440); single self-contained
file, no imports/COPY/embedded UPLC (CBL-24, A7 — grep zero); fixed columns (check 6,
CBL-02). No cross-language leakage found (no `txInfo.`, `when … is`, snake_case, or
host-language paths). Route behavior was NOT used as the legality test (A6 caveat
honored): the exit-1 gate is on the LOCK-identical `USAGE DATA TAG 0` form, which is
authority-sanctioned and pre-lock rejected by design.

## Class 3 — idiomaticity: PASS

Reads like the canonical set: verb-shaped paragraph `VALIDATE-BLACKLIST-MINT` (CBL-20),
FC05-style datum-shape banner (CBL-03), numbered policy-step comments (CBL-23),
CALL/RETURNING per LD-C4, gate-early-ACCEPT-last shape (CBL-07). Round 1's single
class-3 finding (missing CBL-28 net-relation sentence) is cured at LIMITATIONS:20, and
the banner's own net-relation block (:114-131) is the two-sided form CBL-28 demands.
The revision introduced no new non-idiomatic-but-legal constructs.

## Class 4 — honesty: no findings

Every testable companion claim audited this session verified true: both sha256 pins
(check 1); every banner line-citation to blacklist_mint.ak / linked_list.ak / types.ak /
utils.ak / blacklist_spend.ak checked against my own full reads (21, 24, 26-35, 28-32,
37-88, 39-43, 46, 47-48, 50-51, 54-58, 62-74, 76-77, 79, 80-82, 84, 90-139, 92-96,
98-108, 110-113, 115-117, 119-130, 121-127, 129, 135-136, 143-145; linked_list 47-74,
55, 59, 65, 70-71, 77-108, 96-107, 118, 136-155, 143, 148, 150-153, 195-210; types 8,
36-41, 99-106, 103, 105; utils 12-15, 79-81, 103-105; blacklist_spend 14 — all
accurate); the payment-credential/first-match/fail-closed lowering claims grounded in
src/ (checks 3-4); the parser/transform claims in LIMITATIONS:22 (check 8); the
30-byte sentinel count (check 5); the fail-closed placeholder reasoning (audited by
following the census arithmetic: SPACES-pinned hash ⇒ census 0 ⇒ every count leg
rejects). VERIFICATION.md's cabol row matches my own gate reproduction exactly (exit 1,
186:36 — check 2), including the honest re-gate annotation. The round-1 overstatement
is not merely deleted: its replacement is independently true (F-1(a) verification).
No overstated fidelity, no missing limitation, no fabricated verification data.

## Class 5 — license/provenance: PASS

All twelve A1 fields present and correct in the banner (:1-12): unit-id, corpus-row
CC-0053, repo, pinned commit, path, source sha256 (verified), license Apache-2.0
(verified against the corpus license record), base commit (verified ancestor), date
2026-09-27, lane `w3-cu-0053-cabol` (W3 convention), reviewer `queued` + prose —
correct for an unaccepted artifact, never self-filled (CBL-30(1)). SOURCE.md fields
match the catalogue row. The ledger recording of this review (A12) is controller-owned
and was not touched by me.

## Class 6 — parse evidence: PASS

VERIFICATION.md records the command form, exit 1, mechanical state
`parse-rejected-route-prelock` with the honest re-gate annotation, and the first
diagnostic line; my independent rerun (check 2) reproduces exit 1 and the `186:36 …
Unknown keyword '0'` diagnostic on the locked `USAGE DATA TAG 0` form — the
LOCK-expected pre-lock rejection (A6). The recorded diagnostic is an exact prefix of my
reproduced first line, truncated mid-path as recorded.

## A6 determination

`a6_confirmed: true`. (a) Every locked-surface form the artifact uses is
authority-sanctioned: LOCK (tagged LINKAGE, FILLER skips, REDEEMER group), CBL-01..CBL-30
(incl. CBL-04 no-SCRIPT-PURPOSE on tagged LINKAGE, CBL-30(3) disclosed placeholders),
FC04 (MINTING-POLICY-OF), accepted CU-201 (MINTING-INFO/POLICY-SYMBOL shell, x""
literal, CURRENT-POLICY-ID), CU-084 (WS USAGE DATA scratch, VALUE SPACES placeholder),
the shipped builtin CALL table, and the compiler-shipped `-BYTES` FUNCTION alias family.
(b) The parse failure is reproduced (exit 1, 186:36) and logged in VERIFICATION.md.
Verdict recorded ACCEPT as **accepted-pending-route** per the rubric §5 / plan A6.

Non-blocking observations for the record:
- **O-1:** `FUNCTION LT-BYTES` (:325, :330, :361, :431) has no LOCK/FC/canonical-example
  precedent and GRAMMAR §6 lists only LENGTH-BYTES among the byte functions shown; it is
  nonetheless compiler-shipped (transform_expr.ml:1154) and the `-BYTES` alias family is
  exercised across the repo's own contracts — shipped-not-invented. Because the parse
  route dies at 186:36 before FUNCTION resolution, semantic recognition rests on the
  transform_expr.ml evidence, exactly as in round 1.
- **O-2:** five lines exceed 72 columns (3, 5, 6, 12, 255) — banner comments and the
  sentinel continuation; campaign-tolerated, cosmetic.
- **O-3:** the ask's expected first-diagnostic line number (179:36) is the round-1
  artifact's; the revised artifact's gate lands at 186:36 and VERIFICATION.md records
  that with a re-gate annotation — the record, not the ask's constant, matches the
  current bytes (my reproduction decides).

## What I did NOT check

- I did not run `dune build`/`make` (forbidden by the ask); the gate used the existing
  `_build/install/default/bin/cabol` snapshot (symlink to `../../../default/src/cabol.exe`,
  dated Sep 28 14:17 this session's `ls`). I did not verify that snapshot was built at
  the base commit — my gate reproduction matches VERIFICATION.md's record, which is the
  A5/A6 requirement.
- I did not execute or semantically run the artifact (no UPLC execution); route
  acceptance was deliberately not used as a legality test.
- I did not review the sibling `.pascard/.abas/.karda/.clog` artifacts (separate review
  cells) beyond reading their LIMITATIONS sections for shared-fact cross-auditing
  (sentinel size, has_nft semantics, tag order — consistent with my own reads).
- I did not verify the aiken-lang/stdlib v3.0.0 `has_nft` implementation source (not
  vendored in the corpus); its quantity==1 semantics rest on the source's own comments,
  the mirror-image `quantity_of == -1` leg (blacklist_mint.ak:117), and the accepted
  CU-201 mapping — recorded as the evidentiary basis, not direct verification.
- I did not read or touch any campaign ledger (campaign.lock.json, catalogue-map.jsonl,
  units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — the ledger's A12 recording
  of this verdict is controller-owned; the lane-id/convention cross-checks in check 9
  used the artifact tree and SOURCE.md only.
- My only writes are REVIEW.md and SHA256SUMS in this dossier; I did not modify the
  artifact, the companions, or any file under examples/corpus-idiomatic/.
