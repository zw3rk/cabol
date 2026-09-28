# REVIEW — CU-053-cip-113-programmable-tokens-platform x cardalog (W3 round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6 — the base-commit check route rejects
the locked surface, rejection reproduced and logged below).
**a6_confirmed: true** — every locked-surface form the artifact uses is
fixture/authority/style-sanctioned, and the parse failure is reproduced and logged.
**Blocking findings: none.** Two non-blocking observations recorded in §7.

Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 direction after the
Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2). Date 2026-09-27.
Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 1
(campaign plan T-21). Reviewer is not the author lane; the translator self-report was
neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against
reality and credited only where independently verified.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.clog`
(sha256 `430e2ebb7f75b810458e5798e4a67ce2e0f0106c8679a9c16538349d7f8aebbb`, verified this session).
Corpus source of record: `repositories/cardano-foundation/cip113-programmable-tokens-platform/e63fa0af433e/src/substandards/freeze-and-seize/validators/blacklist_mint.ak`
(sha256 `77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327`, verified this session).

---

## 1. Fidelity (blocking) — PASS

Source read in full (147 lines); artifact read in full (122 lines); supporting corpus
files `lib/linked_list.ak`, `lib/utils.ak`, `lib/types.ak` read in full. Every
policy-bearing literal, branch, operator, and state transition of the source is either
traced in the artifact record or recorded as a gap in LIMITATIONS.md. No silent
simplification found; purpose never swapped.

Verified traces (source = `blacklist_mint.ak`):

- One-shot gate — some tx input spends `utxo_ref` (source:28-32): recorded gap
  (LIMITATIONS cardalog bullet "One-shot gate … source:28-32"; artifact header lines
  ~56-57 "the one-shot input scan for utxo_ref"). Citation checked against source lines
  28-32 (`expect list.any(self.inputs, fn(input) { input.output_reference == utxo_ref })`).
- Init branch (source:27-35): header describes `validate_blacklist_init` completely —
  no node inputs (linked_list.ak:148), exactly one node output (143), node-output shape
  via `validate_blacklist_node_output` = exactly two unique tokens (linked_list.ak:55),
  exactly one node token of this policy (58-59), inline BlacklistNode datum (62),
  key < next (65), token name == key or origin name (71), quantity 1 (70), empty origin
  key (linked_list.ak:150), 30-byte all-ff next bound (151 — literal is 60 hex chars,
  counted this session), mint exactly one origin token (153). Every citation verified
  against `lib/linked_list.ak`.
- Insert branch (source:37-88): manager must sign (39-43), exactly one covering node
  input with inline datum (46-48), exactly one token minted under the redeemer key
  (`assets.has_nft`, 51), 28-byte key (77), strict `bytearray_lt` ordering between
  covering.key and covering.next (81-82; `utils.ak:103-105`), exactly two node outputs
  (84) split into updated covering node (key unchanged, next -> key;
  linked_list.ak:204-210) and inserted node (key -> key, next = old next;
  linked_list.ak:195-201). All verified.
- Remove branch (source:90-139): manager must sign (92-96), exactly two node inputs
  with inline datums (98-108, 136), exactly one node output (111-113), burn exactly one
  (`quantity_of == -1`, 116-117), merge logic incl. the else-fail
  "Neither input matches the key to remove" (120-130, fail at 129). All verified.
- `else(_) { fail }` (source:143-145): recorded (header, "Any other script purpose
  fails (source lines 143-145)").
- Parameters `utxo_ref`/`manager_pkh` (source:21): CLG-19.3 treatment, no fabricated
  hex literal (CLG-10) — deployment-applied, every consuming leg gapped. Recorded in
  header and LIMITATIONS.
- Redeemer tags: `blacklist_init_tag(0). blacklist_insert_tag(1).
  blacklist_remove_tag(2).` verified against `lib/types.ak:99-106` declaration order
  (BlacklistInit, BlacklistInsert{key}, BlacklistRemove{key}) — Aiken constr-tag
  convention; LIMITATIONS honestly discloses this rests on declaration order read from
  source, not compiler-verified.
- Posture: whole policy inexpressible → CLG-17(b) reject-all (clauseless entry + tag
  ladder). This is the campaign-sanctioned rung (style guide CLG-17: "reject-all as the
  entry relation with a tag-fact ladder and no satisfying clause"), matching the
  accepted CU-061/CU-017 idiom (see §3). Net acceptance relation claim — "strictly
  stronger than the source … accepts nothing" — logically verified: with zero clauses
  for `blacklist_mint/1`, the entry has no solution in any context (LD-D1: no solution
  rejects), so nothing is accepted anywhere. The manager-signature leg
  (`tx_signer/2`-expressible in isolation) is correctly not encoded: any clause
  accepting on tag+signature alone would drop the mandatory mint/ordering/node-shape
  conjuncts — fail-open, barred by CLG-17(b) for exactly this "unverified mutation of
  the sanctioned-address list" case. Recorded in header and LIMITATIONS.

## 2. Surface legality (blocking) — PASS

Code-line inventory (artifact lines 99-121, i.e. all non-comment lines):

- `:- module(cu053_cip_113_programmable_tokens_platform, [blacklist_mint/1]).` —
  fixture:1 form (`test/family/locked_fc01/family_vesting_claim.clog:1`).
- `:- use_module(cardano_plutus_v3).` — fixture:2.
- `:- plutus(v3).` — fixture:5. `:- export_validator(blacklist_mint/1).` — fixture:6.
- Three `:- predicate/1` + `:- argument/3` (type `integer`, mode `in`) +
  `:- determinism/2` (`semidet`) triples — LD-D3 authority directive forms
  (`PHASE8-DESIGN-ACTIONS.html` §cardalog LD-D3), spelled identically in the accepted
  pilot CU-017 and accepted W1 CU-061.
- Three integer facts — the CLG-08 tag-fact idiom (FC05 `dispatch.clog:17-18`,
  CU-017, CU-061).
- Comments are `%`-only (CLG-01); no `/* */`, `#`, or q-style comments.

Mechanical sweep run this session: `grep -vE '^%' <artifact> | grep -nE ';|->|!|once\(|findall|forall|not\(|\\|\+|assert|retract|call\(|=\.\.|pred |is (semidet|nondet|det|multi)|import|include|uses\(|purpose\(|validator |succeeds_with|/\*'`
→ "CLEAN: no unsanctioned forms in code lines". No cut, disjunction, if-then-else,
negation, meta-call, Mercury declarations, pseudo-imports, or embedded UPLC. No
cross-language leakage. The W3-specific v3-pragma-plus-FC04-mint-forms hazard is
inapplicable: the artifact uses no `Context.Tx.*` forms at all.

Omissions with recorded justification, both precedented: no datum module (a minting
policy receives no spent datum — CU-201 accepted-pilot header states the same rule;
the source's BlacklistNode rides only in gapped output decodes); no `traversal_bound`
(no clause enumerates signatories — unused bounds are located errors, LD-D2/CLG-13;
same note in accepted CU-201/CU-084/CU-061).

Route behavior is not the legality test (rubric §2.2 / ask): the artifact exits
nonzero on today's pre-lock route at the module export list `[` (99:55) — the same
rejection class as the byte-locked fixture itself (1:33), reproduced below in §6. That
is A6 evidence, not a defect.

## 3. Idiomaticity (quality) — PASS

- The composition — clauseless `export_validator` entry + tag-fact ladder with LD-D3
  declarations + posture comment — is an exact match of the **accepted W1** artifact
  `CU-061-aiken-upgradable-multisig/CU-061-….clog` (module/datum/import skeleton,
  `sign_tag(0). update_tag(1). remove_tag(2).`, `integer,in`+`semidet`, CLG-17(b)
  comment, A6 note). The declaration spelling matches accepted pilot CU-017. Six
  accepted non-W3 units carry the clauseless shape (CU-024 w2, CU-025/026/061/207 w1,
  CU-033 w2 — surveyed this session), so the shape is established convention, not a
  W3 innovation.
- Naming per CLG-14: module name = unit slug (`cu053_…`, matching `cu052_…`, `cu137_…`,
  `cu017_…`); policy-descriptive tag predicates; entry named `blacklist_mint` after the
  source validator.
- Lane id `w3-cu-0053-cardalog` follows the accepted `w1-`/`w2-`/`pilot-` convention
  (surveyed; CLG-19.2's wave prefix realized as `wN-`).
- Deviation check vs accepted precedent: pilot CU-201 (minting-only, whole policy
  inexpressible) chose an accept-all widening head; CU-053 chooses reject-all. The
  deviation is **recorded and justified** (header: "accepting without those gates would
  authorize unverified mutation of the sanctioned-address list" — CLG-17(b)'s exact
  rationale), and CLG-17 was added 2026-09-23 post-pilot, after CU-201 was authored
  (2026-09-22). Not an idiomaticity finding.
- Header prose models the FC05/locked-fixture comment discipline (CLG-01); the
  explanatory posture paragraph sits above the directives like CU-017/CU-061.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md (cardalog) audited:

- Hashes: artifact and source sha256 both recomputed this session — match (commands in
  §6). SOURCE.md "Provenance verified by lane: yes" is consistent with the byte-for-byte
  match.
- Source-line and lib-file citations in the header: all verified against the corpus
  files (§1), with one trivial prose-citation drift (observation O-1, §7).
- "30-byte all-ff next bound (linked_list.ak:151)": literal
  `#"ffff…"` counted — 60 hex chars = 30 bytes. Correct.
- Tag order 0/1/2: verified against types.ak:99-106.
- "The locked fixture itself fails today's check route; HARNESS.md baseline
  2026-09-22": reproduced this session (fixture → exit 1, `invalid character '['` at
  1:33), and the style guide CLG read-first records exactly that baseline.
- CU-005/CU-084 disposition citations: verified in those accepted headers (CU-005:
  minting START leg recorded gap, "no attested purpose constructor in the head schema";
  CU-084: no minting constructor). `minting_script` appears 0 times in the Phase 8
  authority (grepped this session) — the unattestedness claim holds.
- Net acceptance relation "strictly stronger … accepts nothing": logically verified
  (§1). LIMITATIONS carries the required CLG-17 net-relation sentence.
- "Check was not run per work order — the controller owns verification" (LIMITATIONS,
  lane voice) vs VERIFICATION.md's recorded run: consistent — VERIFICATION.md is the
  controller-side mechanical gate record, and I reproduced its result exactly (§6).
- No overstated fidelity, no missing limitation, no fabricated verification data found.
  The artifact's "accepted-pending-route per A6" sentence is the campaign's standard
  status disclosure (same sentence in accepted CU-025/CU-061/CU-137/CU-201), with
  `reviewer: queued` correctly unfilled.

## 5. License / provenance (blocking) — PASS

Header carries all required fields, all verified: unit-id, corpus-row CC-0053,
source-repo `cardano-foundation/cip113-programmable-tokens-platform`, pin
`e63fa0af433ee39b2069521c2dd7579e1c919f89`, source-path, source-sha256 (byte-verified),
license Apache-2.0 (matches the corpus row; permissive — no GPL/AGPL hygiene issue),
base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (matches campaign base), date
2026-09-27, lane `w3-cu-0053-cardalog`, reviewer `queued` — correct for a first-round
artifact (the queued-plus-reviewer-id form is only for artifacts already through an
earlier round). SOURCE.md carries the same provenance block data.

## 6. Parse evidence (blocking) — PASS, reproduced

Commands run from `/Users/angerman/Projects/zw3rk/cabol` this session (no dune build /
make run; the existing `_build/install/default/bin/cardalog` binary was present and
executed):

1. `shasum -a 256 <artifact>` →
   `430e2ebb7f75b810458e5798e4a67ce2e0f0106c8679a9c16538349d7f8aebbb` (matches ask).
2. `shasum -a 256 <corpus source .ak>` →
   `77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327` (matches ask).
3. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.clog`
   → exit 1, diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.clog:99:55-99:55: invalid character '['`
   — matches VERIFICATION.md's recorded exit 1 / parse-rejected-route-prelock /
   diagnostic (its line is a faithful prefix ending "invalid charact"; the ask's
   expected first line is a shorter prefix of the same line). Column 55 of line 99 is
   the `[` of the module export list — the identical rejection form class as the locked
   fixture.
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `…family_vesting_claim.clog:1:33-1:33: invalid character '['` (fixture
   sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` verified —
   matches the style guide's locked hash).

A6 determination: every locked-surface form used (module export list,
`cardano_plutus_v3` import, `plutus(v3)`, `export_validator/1`, LD-D3 directive
triples, integer tag facts) is authority-sanctioned, and the parse failure is
reproduced and logged → **a6_confirmed = true**; verdict records as
accepted-pending-route.

## 7. Non-blocking observations (no correction required)

- **O-1 (citation nit):** header line citing "bytearray_lt, source lines 79-81" — the
  two `bytearray_lt` conjuncts sit at source lines 81-82 (79-81 spans
  `just_single_mint` through the first call). Prose-citation drift only; both ordering
  conjuncts are named and correctly described, and the gap record is unaffected.
- **O-2 (precedent weight):** the header cites "the CU-052 sibling disposition" — CU-052
  is a same-wave W3 unit also still `reviewer: queued`, so it is a recorded parallel
  disposition, not an accepted precedent. The acceptance case independently rests on
  CLG-17 plus accepted CU-017/CU-061/CU-201/CU-005/CU-084, so this weighs nothing on
  the verdict; noted for provenance cleanliness only.

## 8. What I did NOT check

- Did not run `dune build` or `make` (forbidden by the ask); used the pre-existing
  `_build/install/default/bin/cardalog` — present and functional, so no stale/missing
  executable finding arises.
- Did not verify the header's background parenthetical "TxInfo mint field 4" against an
  in-repo schema table (no TxInfo field table found under `src/cardalog/` by grep); it
  is consistent with the accepted CU-201 header ("TxInfo field 4") and Plutus V3 TxInfo
  field ordering, and is non-policy-bearing in this clauseless artifact.
- Did not read or write any campaign ledger (campaign.lock.json, catalogue-map.jsonl,
  units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md); acceptance status of
  precedent units is taken from the ask's own list (pilot CU-005/017/019/029/032/041/
  084/112/148/201 and W1/W2 waves accepted).
- Did not execute any corpus code; corpus files were read only.
- Did not verify Aiken stdlib `has_nft` semantics against vendored source — unnecessary
  here: this cardalog artifact records the mint-field checks as gaps rather than
  translating them.
- Cannot observe the post-lock route's handling of a clauseless exported entry (that
  route does not exist at the base commit); CLG-17's text and six accepted artifacts
  sanction the shape, and A6 covers it. This is the campaign's recorded posture, not an
  untested claim credited from the self-report.
