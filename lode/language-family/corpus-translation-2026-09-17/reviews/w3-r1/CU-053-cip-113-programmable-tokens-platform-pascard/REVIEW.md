# Senior review — CU-053-cip-113-programmable-tokens-platform × pascard (W3 round 1)

**VERDICT: ACCEPT** — zero blocking findings in all six rubric classes;
**a6_confirmed: true** (every form the artifact uses is authority-sanctioned by the
style guide + FC00–FC07 route register + accepted campaign precedents; the A5 parse
gate was reproduced clean, exit 0). The artifact is a route-register PAS-17 shell-2
minting translation of the CIP-113 freeze-and-seize blacklist minting policy: the
source's three-branch `BlacklistRedeemer` dispatch is preserved as a PAS-06 `case`
over `Context.Redeemer` (wire ABI order Init/Insert/Remove kept, PAS-18), each branch
carrying exactly its expressible guards (Init: one-shot `AuthoritySpent` placeholder +
`MintsExactlyOne`; Insert: `SignedBy(manager)` + `MintsExactlyOne`; Remove:
`SignedBy(manager)` only), with every inexpressible leg recorded in LIMITATIONS.md
with source-line and PAS-rule citations and the net acceptance relation (strictly
weaker on all three branches; the one added strictness, tx-global `MintsExactlyOne`,
disclosed as not comparable to any dropped leg) stated in both header and
LIMITATIONS per PAS-19. The mechanical gate reproduces exactly: exit 0, first
diagnostic line `name: Cip113BlacklistMint`.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.pascard`
- Artifact sha256: `c7f4803514c7d186fc2857f0860e1987b5cd20df7954a3425b998f04d876cff9` (matches the ask's pin; verified with `shasum -a 256`)
- Corpus source of record: `…/cip113-programmable-tokens-platform/e63fa0af433e/src/substandards/freeze-and-seize/validators/blacklist_mint.ak`, sha256 `77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327` — re-verified this session, matches ask pin and header/SOURCE.md pin; **read in full (147 lines)**
- Supporting libs read in full from the pinned checkout to audit LIMITATIONS line cites: `lib/linked_list.ak` (211 lines), `lib/types.ak` (117), `lib/utils.ak` (131); `aiken.lock` (stdlib `v3.0.0` at line 6, as LIMITATIONS claims)
- Corpus row CC-0053 re-verified against `catalogue/tables/contract_catalogue.jsonl` ("CIP-113 programmable tokens — platform", category "Token / policy framework"); license Apache-2.0 re-verified from `licenses/cardano-foundation/cip113-programmable-tokens-platform/e63fa0af433e/LICENSE` ("Apache License / Version 2.0")
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`: `git log --oneline 2c2700dcc..HEAD -- src/pascard` → empty, `git status --porcelain -- src/pascard` → empty (both ran this session) — the parser I exercised is the baseline parser

## Reviewer identity

Model `account:zai-individual-coding-plan/GLM-5.3` (GLM-5.3), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution after the Kimi
allowance was exhausted (CLAUDE.md, packet §2 fallback law); date 2026-09-27; W3
review round 1 (campaign plan T-21). Reviewer is not the author lane; the
translator's self-report was never seen or requested (bias control, plan §9).
SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited against reality and
credited as proof of nothing — every claim tested below was re-derived from the
source, the registers, the compiler code, or a command I ran.

## Class 1 — Fidelity (blocking): PASS

Source policy inventory (`blacklist_mint.ak`, read in full) against the artifact and
the pascard section of LIMITATIONS.md:

| Source element (blacklist_mint.ak lines) | Disposition | Evidence |
|---|---|---|
| Purpose `mint(redeemer, policy_id, self)` (:22); `else(_) { fail }` (:143-145) | rendered `purpose minting` (artifact :57, header :9); never swapped; the else-fail pinned by the purpose clause, CU-019 precedent recorded | artifact :57; LIMITATIONS pascard (Aiken-else entry) |
| Redeemer ABI `BlacklistInit / BlacklistInsert{key} / BlacklistRemove{key}` (types.ak:99-105, order 0/1/2 — verified by reading types.ak) | enum `(BlacklistInit, BlacklistInsert, BlacklistRemove)` in source order — wire ABI preserved (PAS-18) | artifact :59; types.ak:99-105 |
| Init one-shot `list.any(self.inputs, .. == utxo_ref)` (:28-32) | `require Context.Tx.AuthoritySpent("<64-zero>", 0);` — CU-201 mapping precedent; the 64-hex/0 literal is a disclosed all-zero instantiation placeholder (utxo_ref is a validator parameter, no literal in source) | artifact :63; header :43-46; LIMITATIONS pascard (parameters entry); accepted placeholder precedent CU-137 `.pascard` (all-zero AuthoritySpent) |
| Init `validate_blacklist_init` (:34 → linked_list.ak:136-155: no node inputs, empty key, 30-byte 0xff next, ordered node, has_nft origin mint) | origin mint mapped to `MintsExactlyOne()`; datum/value structure dropped, recorded (PAS-15(6)/(12)) | artifact :64; LIMITATIONS pascard (init entry); sentinel measured this session: 60 hex = 30 bytes at linked_list.ak:151 |
| Insert `manager_signed` = `list.any(self.extra_signatories, .. == manager_pkh)` (:39-43) | `require Context.Tx.SignedBy(manager);` with typed 56-zero const placeholder (PAS-21.3, CU-019:40 exact form; 56 hex counted this session) | artifact :58, :68 |
| Insert `expect [covering_input] = node_inputs` + inline datum decode (:46-48) | dropped — no collection enumeration/reads; recorded at gap-class level (collect_node_ios entry + datum-reads entry + global net-relation). See finding F-1 (observation): the cardinality leg is not itemized with its own line cite | LIMITATIONS pascard (collect_node_ios, expect_inline_datum entries); utils.ak:12-15 verified as expect_inline_datum |
| Insert `has_nft(self.mint, policy_id, key)` (:51) | `require Context.Tx.MintsExactlyOne();` — tx-global, cannot pin token name; recorded deviation | artifact :69; LIMITATIONS pascard (per-key single mint entry) |
| Insert 28-byte key length `builtin.length_of_bytearray(key) == 28` (:77) | dropped, recorded (no bytearray length op) — line cite verified | LIMITATIONS pascard; source :77 |
| Insert ordering `bytearray_lt(covering.key, key)`, `bytearray_lt(key, covering.next)` (:81-82; utils.ak:103-105) | dropped, recorded (no bytearray comparison, PAS-15(11) family) | LIMITATIONS pascard; source :81-82 |
| Insert `list.length(output_nodes) == 2` (:84) + `is_updated`/`is_inserted_blacklist_node` (:62-74; linked_list.ak:195-210 — verified) | dropped, recorded (no output scans / datum reads / record equality) | LIMITATIONS pascard; linked_list.ak:195-210 |
| Remove `manager_signed` (:92-96) | `require Context.Tx.SignedBy(manager);` | artifact :73 |
| Remove burn `quantity_of == -1` (:116-117) | dropped, recorded — "Remove branch is fail-open on this leg" (PAS-11: no burn accessor may be invented) | LIMITATIONS pascard (burn entry) |
| Remove `expect [node_a, node_b]` (:108), `list.length(node_inputs) == 2` (:136), single merged output + merge if/else and the `fail @"Neither input matches…"` (:111-130) | dropped, recorded (:108/:136/:111-130 cites verified) | LIMITATIONS pascard (remove entries) |
| `collect_node_ios` prelude + address-uniformity expect (:24; linked_list.ak:77-108 — verified) | dropped, recorded (no collection iteration, PAS-15(6)) | LIMITATIONS pascard (collect_node_ios entry) |
| Parameters `utxo_ref: OutputReference`, `manager_pkh: ByteArray` (:21) | relocated to disclosed all-zero instantiation placeholders (64-hex tx id + index 0; 56-hex const) per PAS-21.3 — "placeholders, not source values" | header :43-46; LIMITATIONS pascard (parameters entry) |

No policy-bearing literal of the source is missing, altered or inverted without a
limitations entry; no silent simplification found. The net acceptance relation
("strictly weaker than the source on all three branches … its only added strictness
(tx-global MintsExactlyOne) is not comparable to any dropped leg") is stated in the
header (:47-52) and LIMITATIONS — and is correct: every dropped leg was a mandatory
conjunct/expect in the source. The three-branch dispatch itself is
fidelity-necessary: a flat conjunction (the CU-020 shape) would misapply
`AuthoritySpent`/`MintsExactlyOne` to Remove burns — a liveness regression the source
does not have; no `or`/compound condition exists on this surface (PAS-07/PAS-15(11)).

## Class 2 — Surface legality (blocking): PASS

Every form is sanctioned (judged by authority, not route acceptance):

- `program Cip113BlacklistMint;` / `params Context` / `purpose minting` / `const …` /
  `type … = (…);` / `begin … end.` — PAS-17 shell 2 clause order exactly
  (params-before-purpose, no era clause); purpose-minting spelling per FC04:3 and
  PAS-03. The W3 composition rule is satisfied: **no `plutus v3` pragma anywhere**, so
  the known grammar failure (v3-pragma + FC04 mint forms) is not engaged; the shell is
  the canonical minting shell with the optional `const`/`type` declarations PAS-17.2
  sanctions in exactly that position — the same clause inventory as the accepted W3
  minting peers CU-051/CU-227/CU-203 (const) and the accepted W1/W3-r1 purpose+case
  peers CU-021/CU-048 (const + record + enum + case).
- `const manager: PaymentKeyHash = "<56 hex>";` — PAS-08/PAS-21(3) typed-const form,
  CU-019:40 exact; 56 hex verified this session.
- `type BlacklistAction = (BlacklistInit, BlacklistInsert, BlacklistRemove);` —
  PAS-04 redeemer action enum, FC05:13/FC06:14 form.
- `case Context.Redeemer of … end` with bare constructor labels, `begin … end`
  branches, non-final `end;`, final bare `end`, case bare `end`, program `end.` —
  PAS-06 punctuation exact (FC05:15-26). Accepted precedent for purpose-clause + case:
  CU-021 (W1, ACCEPT a6=true, review-log `w1-r1-CU-021-…-pascard`) and CU-048 pascard
  (W3-r1, ACCEPT a6=true, dossier read this session).
- `require Context.Tx.AuthoritySpent("<64 hex>", 0);` — FC04:5 verbatim form;
  64-hex literal verified this session; all-zero placeholder content sanctioned by
  PAS-21(3) and the accepted CU-137/CU-203 minting precedents (both use the identical
  all-zero AuthoritySpent literal).
- `require Context.Tx.MintsExactlyOne();` — FC04:6 verbatim; PAS-11 DO idiom.
- `require Context.Tx.SignedBy(manager);` — PAS-08 (FC01:8 form, const operand).
- Bare final `accept`, no semicolon — PAS-07; no `reject` (none exists, PAS-15(4)).
- No invented syntax, no locked-register forms (no `uses`, no `plutus v3`, no typed
  `params X: T`, no `var`/`as`), no cross-language leakage, no pseudo-imports, no
  embedded UPLC (A7). No compound conditions, no `if`, no loops.

Route-behavior note (evidence, not a defect — see F-2): `pascard check` on this
artifact fails with `[PASC-P5-E022]` at :61 (the `case`), because minting-purpose
programs route unconditionally to the teaching core
(`src/pascard/canonical_v2.ml:1450-1456`), whose `extract_legs` rejects `V2_case`
(`src/pascard/v2_teaching_core.ml:233`), while canonical case support is
Spending-only (`PASC-P5-E013`, canonical_v2.ml:1500-1503) and FC05-shape-gated
(canonical_v2.ml:1633-1641). This is beyond the campaign's A5 gate (`parse`, which
passes) and per the review law route behavior is not the legality test; the rubric
(§5) forbids demanding the artifact be weakened to satisfy a pre-lock route. The
accepted precedent CU-021 fails `check` identically (same E022 at its case line,
run this session), so this wall is not minting-specific in its effect on accepted
artifacts.

## Class 3 — Idiomaticity (quality): PASS — no findings

The file reads as the canonical composition its source demands: FC04's minting shell
carrying FC05's dispatch idiom, CU-019's typed-const placeholder, PAS-14 naming
throughout (PascalCase program/type/constructors — `Cip113BlacklistMint`,
`BlacklistAction`, `BlacklistInit/Insert/Remove`; lowercase typed const `manager`;
role-consistent with the CU-052 sibling's `Cip113ProgrammableTokensCore`). The
deviation from the flat W3 minting precedents (CU-020/CU-051/CU-137/CU-203/CU-227)
is (a) forced by the source's three differently-guarded branches and (b) recorded —
the LIMITATIONS "lane uncertainties" entry explicitly discloses keeping the shell-2
clause order with `purpose minting` per PAS-03 purpose preservation, citing the
FC04/CU-201 route evidence. Per the ask's precedent rule, a deviation with recorded
justification is not an idiomaticity finding.

## Class 4 — Honesty (blocking): PASS

Every companion claim I could test was tested; none overstated:

- VERIFICATION.md pascard: exit 0 / parsed-clean / first diagnostic
  `name: Cip113BlacklistMint` — reproduced byte-exactly this session (command and
  output under Class 6).
- Header placeholder disclosure ("the two literals below are therefore all-zero
  instantiation placeholders … not source values") — verified: no utxo_ref/manager_pkh
  literal exists anywhere in the source; both are validator parameters (:21).
- Constructor-order claim ("source types.ak order 0/1/2") — verified by reading
  types.ak:99-105.
- LIMITATIONS line cites sampled and verified: :28-32, :51, :77, :81-82, :84, :108,
  :111-130, :136, :117, :143-145 in blacklist_mint.ak; linked_list.ak:77-108, :136-155,
  :195-210; utils.ak:12-15, :103-105; aiken.lock:6 (`v3.0.0`). Sentinel length claim
  (60 hex = 30 bytes) measured, correct.
- `assets.has_nft` stdlib claim ("aiken-lang/stdlib v3.0.0 (aiken.lock:6); the corpus
  body vendors only stdlib <= 2.2.0 (no has_nft found via grep)") — aiken.lock
  verified; my grep across the corpus repositories found only `has_nft_strict`
  (cpt-rwa-ch global_state.ak:153; cardano-templates factory.ak:3,38) and a local
  `let has_nft` binding (cardano-templates mint.ak:52) — no vendored definition of
  the plain `assets.has_nft`. The claim's substance stands, and the mapping itself is
  recorded as a deviation regardless (F-3 notes the wording nuance).
- The lane honestly disclosed what it did not run ("The parse/decode route was not
  run (ask forbids it) … controller-verified") and left the reviewer field `queued`
  (PAS-21(1) — never self-accept).
- SOURCE.md "Provenance verified by lane: yes" — the hash chain holds (ask pin =
  header = SOURCE.md = my shasum).

## Class 5 — License / provenance (blocking): PASS

Header carries all A1 fields with correct values: unit-id, corpus-row CC-0053,
source-repo, pinned commit e63fa0af433e…, source-path, source-sha256 (verified),
license Apache-2.0 (verified against the corpus license snapshot), purpose minting,
base-commit 2c2700dcc…, date 2026-09-27, lane `w3-cu-0053-pascard` (unit-based
per PAS-21(2), matching the accepted CU-020 lane convention `w3-cu-0020-pascard`),
`reviewer: queued` — correct for a first-round artifact (the ask's rule: only
artifacts already through an earlier round carry queued-plus-reviewer-id). SOURCE.md
mirrors the provenance block. Apache-2.0 is permissive; no GPL/AGPL hygiene issue
(A8).

## Class 6 — Parse evidence (blocking): PASS

Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.pascard
name: Cip113BlacklistMint
params: [Context]
body: [case]
$ echo $?
0
```

Exit 0, parsed-clean; first diagnostic line `name: Cip113BlacklistMint` — matches
VERIFICATION.md exactly. The binary is a symlink to
`_build/install/default/src/pascard/pascard_main.exe` (prebuilt; I did not build).
`git log 2c2700dcc..HEAD -- src/pascard` is empty and `src/pascard` is clean in
`git status`, so this is base-commit evidence. A6: every form is authority-sanctioned
(Class 2) and there is no parse failure to log — a6_confirmed = true. Per the verdict
law the artifact may be recorded **accepted** (the parse route accepts; the deeper
`check`/compile limitation is F-2 below, a route gap shared with accepted
precedents, not an artifact defect).

## Findings

- **F-1 (observation, class 1, non-blocking).** The Insert-side exactly-one
  covering-node input (`expect [covering_input] = node_inputs`, blacklist_mint.ak:46)
  is recorded only at gap-class level — the collect_node_ios node-input-filtering
  entry (linked_list.ak:77-108) plus the global strictly-weaker net-relation sentence —
  not itemized with its own source-line cite as Remove's `:108/:136` legs are. The
  substance is recorded (the surface cannot enumerate node inputs at all), so this is
  coarser itemization, not a silence. No revise required.
- **F-2 (observation, classes 2/6, controller-relevant, not an artifact defect).**
  `pascard check` fails on this artifact with
  `…pascard:61:3: error: [PASC-P5-E022] unsupported teaching lowering…` (run this
  session; exit 1). Root cause, code-verified: minting-purpose programs route
  unconditionally to the teaching core (canonical_v2.ml:1450-1456), which rejects
  `V2_case` (v2_teaching_core.ml:233); the canonical case path is Spending-only
  (PASC-P5-E013, canonical_v2.ml:1500-1503) and FC05-shape-gated
  (canonical_v2.ml:1633-1641). Contrasts run this session: CU-048 (spending + case,
  family-shaped arms) checks **ok**; CU-021 (spending + case, const-operand Sha256
  arm) fails E022 exactly like CU-053; CU-051 (minting, flat) checks ok. The
  campaign's A5 gate is `parse`, which passes; route behavior is expressly not the
  legality test, and flattening the dispatch to satisfy the route would be the
  forbidden weakening (it would misapply Init/Insert guards to Remove burns). If
  deployability of the case-dispatch family matters, that is a substrate work item
  (a minting canonical case path), not a translation revise.
- **F-3 (observation, class 4 nuance, non-blocking).** LIMITATIONS' "no has_nft
  found via grep" is true for the exact symbol `assets.has_nft` but the corpus body
  does vendor the related `has_nft_strict` in two other repos (grep output above).
  Immaterial: the mapping is recorded as a deviation either way, and the semantics
  were taken from the source's own comments plus the accepted CU-201 mapping.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact and the corpus source — both match the ask pins.
2. Read blacklist_mint.ak in full (147 lines); lib/linked_list.ak, lib/types.ak,
   lib/utils.ak, aiken.lock in full; verified every LIMITATIONS line citation listed
   in Class 4.
3. Hex-length counts (awk/grep): const = 56 hex, AuthoritySpent tx id = 64 hex,
   linked_list.ak:151 sentinel = 60 hex (30 bytes).
4. `_build/install/default/bin/pascard parse <artifact>` → exit 0, output above.
5. `_build/install/default/bin/pascard check` on CU-053 (fail, E022 :61:3), CU-021
   (fail, E022 :66:3), CU-048 (ok), CU-051 (ok) — `check` is diagnostic-only
   (pascard_main.ml:475-489; no file writes); `compile`/`eval` were NOT run because
   they write artifacts into the unit directory (forbidden writes).
6. Compiler code reads: canonical_v2.ml:1446-1460, 1500-1503, 1544-1705;
   v2_teaching_core.ml:140-238, 620-670, 760-822; pascard_main.ml:96-147, 475-489,
   640-680; product_compile.ml:600-660, 730-781.
7. Precedent cross-tabs: purpose-clause × case-dispatch grep over all 12 FC00–FC07
   pascard examples and all corpus pascard artifacts; review-log.jsonl /
   w3-r1 dossier verdicts read for CU-021 (W1 ACCEPT a6=true), CU-020 pascard (W3-r1
   ACCEPT a6=true, Kimi), CU-048 pascard (W3-r1 ACCEPT a6=true, GLM-5.3), CU-051
   pascard (W3-r1 ACCEPT, GLM-5.3).
8. Corpus catalogue row CC-0053 and Apache-2.0 license snapshot read.
9. `git log --oneline 2c2700dcc..HEAD -- src/pascard` (empty) and
   `git status --porcelain -- src/pascard` (empty).
10. `grep -rn "has_nft"` across the corpus repositories (F-3 evidence).

## What I did NOT check

- The unit's other four languages (cabol/adabasic/karda/cardalog artifacts and their
  VERIFICATION entries) — out of scope for this pascard review; their entries were
  not audited.
- `dune build` / `make` (forbidden); I used the prebuilt `_build` binary only.
- `pascard compile` / `eval` on the artifact (would write .uplc/.map into the unit
  directory — forbidden); the compile-route conclusion in F-2 rests on the `check`
  runs plus compiler code reads.
- The vendored-stdlib semantics of `assets.has_nft` against upstream aiken v3.0.0
  source (not present in the corpus checkout); the artifact's mapping is recorded as
  a deviation regardless.
- The translator's self-report (bias control — never requested, never read).
- CU-052/CU-092/CU-095 (same-wave, same composition) were identified as unreviewed
  W3 cells (units.jsonl wave field; no review-log entries) and were therefore NOT
  treated as accepted precedent.
