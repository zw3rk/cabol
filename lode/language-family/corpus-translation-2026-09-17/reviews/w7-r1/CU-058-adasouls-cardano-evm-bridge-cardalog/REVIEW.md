# Senior review — W7 round 1 — CU-058-adasouls-cardano-evm-bridge × cardalog

**VERDICT: ACCEPT** — record as **`accepted-pending-route`** (A6; a6_confirmed = true).

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md) after the Kimi allowance was exhausted; review date
  2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7
  review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.clog`
  (102 lines; sha256 `6e1355f2e358f5ebb0205c6c7938e94b28d9f6d77723b83f2ed70d594365697c`,
  recomputed this session — matches the ask's pin, `coverage.jsonl:665`, and
  `SHA256SUMS` in this dossier).
- Corpus source: `repositories/AdaSouls/cardano-evm-bridge/ade81ee7a921/validators/bridge.ak`
  read IN FULL this session (30 lines); sha256 recomputed
  `866dd6153829c1b608ca96b30268579107555d754fcca2f6563b2362fdea0d80` — matches the pin.
- The companion `lib/bridge/types.ak` (BridgeDatum :3-5, SpendRedeemer :8-10) was also
  read in full; both structures match the artifact header's citations exactly.

## Parse-evidence reproduction (A5/A6) — reproduced

Command run from `/Users/angerman/Projects/zw3rk/cabol` (the ask's exact command,
existing binary `_build/install/default/bin/cardalog` — Mach-O arm64, symlink to
`src/cardalog/cardalog_main.exe`; no builds were run):

```
_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.clog
→ cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.clog:80:46-80:46: invalid character '['
→ EXIT=1
```

This matches VERIFICATION.md's cardalog section (exit 1, mechanical state
`parse-rejected-route-prelock`; the recorded diagnostic ending `…:80:46-80:` is a
prefix of the full `…:80:46-80:46: invalid character '['` — same location, same
error class; identical prefix form in `coverage.jsonl:665` and in the ask's own
expected string). The failure is at column 46 of line 80 — the `[` of the
`[bridge_spend/1]` export list of the locked `module/2` directive (verified by
character count: `:- module(cu058_adasouls_cardano_evm_bridge, ` is 45 columns).
I reproduced the locked fixture's own baseline rejection for comparison:

```
_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
→ cardalog check: CLOG-LC2-E-PARSE: …/family_vesting_claim.clog:1:33-1:33: invalid character '['
→ EXIT=1
```

(the fixture's sha256 recomputed `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`,
matching the style guide's lock pin; HARNESS.md:74 records this exact baseline).
Identical rejection class on the identical locked form — route evidence, not a defect.

## Six scored classes

### 1. Fidelity (blocking) — no blocking findings

The artifact is a single-clause CLG-17(a) expressible-subset rendering:
`bridge_spend(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(bridge_datum(Owner))))) :- tx_signer(TxInfo, Owner).`
(artifact:94-102). Every policy-bearing element of `bridge.ak` traced:

- `expect Some(BridgeDatum { owner }) = datum` (bridge.ak:13) → head pattern
  `spending_script(_TxOutRef, just(bridge_datum(Owner)))` (artifact:98-99): Some→just,
  one field → `bridge_datum/1`, matching `lib/bridge/types.ak:3-5` verified. A Nothing
  or foreign datum fails the head — the same reject posture as the failed `expect` ✓.
- `let SpendRedeemer { provided_owner_hash } = redeemer` (bridge.ak:14) → `_Redeemer`
  named ignore; `provided_owner_hash` feeds only the dropped equality, so nothing is
  silently lost (see the gap below) ✓.
- Conjunct 2, `must_be_signed_by(transaction, owner)` =
  `list.has(transaction.extra_signatories, owner)` (bridge.ak:17, :28-30) →
  `tx_signer(TxInfo, Owner)` (artifact:102) — the imported relation spelling (CLG-06),
  the pinned reading of Aiken `extra_signatories` membership per the accepted CU-021
  WITHDRAW ("key_signed is pure list membership and becomes the imported tx_signer/2",
  CU-021 .clog:48) and CU-063 (.clog:59-60) precedents; CU-148 .clog:86 verified to be
  `tx_signer(TxInfo, Key).` exactly as cited.
- Conjunct 1, `provided_owner_hash == owner` (bridge.ak:20) → dropped, WITH full
  disclosure. I verified the gap is real, not unforced: no `==` and no bare `=`
  anywhere in the canonical FC00–FC07 cardalog sources (grep this session; the only
  textual `=` hit is inside a `%` comment, FC06 dispatch.clog:4), and no accepted
  corpus `.clog` binds the redeemer payload in a head — CU-001 .clog:112-116 and
  CU-005 .clog:80-104 both use `_Redeemer` ignores; CU-021 .clog:27-28, CU-063
  .clog:57-59 and CU-019 .clog:43-44 all record the same CLG-15 redeemer-payload gap
  (each citation verified at the cited lines this session).
- `else(_) { fail }` (bridge.ak:23-25) → no clause for any non-Spending purpose; head
  non-match is the rejection path (CLG-03/LD-D1 — "ordinary clause failure" verified
  present in the Phase 8 authority). The corpus `plutus.json` was checked: the only
  compiled purposes are `bridge.bridge.spend` and `bridge.bridge.else`, so the
  header's purpose claim (artifact:14-16) is exact.
- The helper `must_be_signed_by` folds into the imported relation (CLG-06: "A
  contract does not repeat them"); the four Aiken imports fold into the two schema
  modules ✓. No policy literals exist in the source to carry, and none are fabricated
  (the owner is per-instance datum data — CLG-10/CLG-19.3 respected; no `pkh/1`
  invented) ✓.
- Purpose never swapped: spending-only source → `purpose: spending` +
  `spending_script/2` head ✓. The catalogue row's "Minting + spending"
  (contract_catalogue.csv:59) is row-level approximation: the pinned tree has exactly
  one validator file (`validators/` contains only `bridge.ak`; `src/` is off-chain
  JS; `plutus.json` shows spend+else only), so there is no second on-chain subject to
  select and no CLG-18 subject-selection disclosure is owed.
- Net acceptance relation: correctly stated as WEAKER than the source (header:52-60,
  LIMITATIONS.md:59), which is right: the artifact accepts exactly owner-signed spends
  of `just(bridge_datum(Owner))` outputs with any redeemer; the source additionally
  requires the redeemer to decode as `SpendRedeemer{provided_owner_hash = owner}`.
- Posture ruling (the lane explicitly posed it, LIMITATIONS.md:64): rung (a)
  expressible-subset with a live signer clause is CORRECT. The dropped conjunct is a
  redeemer echo of a public datum value — trivially satisfiable by any legitimately
  authorized spender — while the binding constraint (the owner signature) is fully
  preserved; "the live clause admits no spender the source excludes" (artifact:47-48)
  is accurate at party level. This follows the accepted CU-031 ExecuteTx precedent
  (verified: CU-031 .clog:55-61 records the same weaker-net-relation posture with a
  live owner-signed clause and gapped conjuncts). CU-021's rung-(b) GUESS fail-closed
  is correctly distinguished (that leg carried no signature at all). Rung (b) here
  would discard the one fully expressible authorization leg.
- Cross-language posture: no unit-level divergence to reconcile — cabol expresses
  both conjuncts (no gap, LIMITATIONS.md:9), and pascard/adabasic/karda/cardalog all
  keep the signer leg and drop only the redeemer echo (LIMITATIONS.md:20, :33, :45,
  :59): one policy story across the unit's five languages.

### 2. Surface legality (blocking) — no findings

- Directive skeleton matches the locked fixture order exactly (fixture:1-7 ↔
  artifact:80-86): `module/2` with export list → `use_module(cardano_plutus_v3)` →
  `use_module(bridge_datum_v1)` → `plutus(v3)` → `export_validator(bridge_spend/1)` →
  `traversal_bound(tx_signer/2, signatories_of(1))` (character-identical bound to
  fixture:7, correctly declared because the clause enumerates signatories, CLG-13).
- The clause head is the fixture's nested-head form (fixture:10-17 ↔ artifact:94-101):
  `script_context/3`, `spending_script/2`, `just/1`, datum constructor from the
  imported stand-in module; `_Redeemer`/`_TxOutRef` named ignores (CLG-05), each used
  once, never rebound. Body is one imported-relation literal plus the final period
  (CLG-06). Module name `cu058_adasouls_cardano_evm_bridge` follows the accepted
  unit-snake convention (CU-031: `cu031_cardano_foundation_template_simple_walle`).
- `bridge_datum_v1` as a named-not-resolvable schema import is exactly the CLG-15
  "product schema modules" row ("named as locked-surface imports but not yet
  resolvable product libraries at the campaign base commit → A6"); I confirmed no
  `bridge_datum*`/`*datum_v1*` module exists under `src/` — the claim holds.
- No invented syntax and no cross-language leakage: the code section (artifact:80-102)
  contains only the directives, comments and the one clause; sweeps for `;`, `->`,
  `!`, `not(`, `findall`, `once(`, `forall`, `bagof`, `setof`, `assert`, `retract`,
  `call(` hit only `%` comment lines; no `/*…*/`, `#` or other foreign comment forms
  (84 `%` lines; CLG-01). The Phase 8 authority's locked form-list fragments were
  verified present ("module/2", "underscore-prefixed ignored variables, a clause,
  conjunction", "ordinary clause failure").
- The route rejection is at the locked `module/2` export-list form itself — the same
  form the locked fixture uses and fails on — so per A6 and the ask's surface-baseline
  caveat this is evidence, not a defect. No old-register forms were used to appease
  the route.

### 3. Idiomaticity (quality) — no findings requiring correction

The artifact reads like the locked fixture and the accepted corpus models: provenance
block first (CLG-01, all 12 keys), locked skeleton (CLG-02), structural purpose in the
head (CLG-03/04), named ignores (CLG-05), imported signer relation (CLG-06), bound
declared (CLG-13), snake_case policy-named entry `bridge_spend/1` (CLG-14), posture
and net relation spelled out (CLG-17), reviewer token `queued (a senior review is
pending; you never self-accept)` — the identical accepted spelling appears in CU-021
(.clog:12). One note recorded for the record, not a deviation: the technical banner is
79 lines for a 30-line source; every audited claim in it held, and no CLG rule caps
banner length (the accepted CU-043 precedent runs to 266).

### 4. Honesty (blocking) — no blocking findings

Every testable claim in SOURCE.md / LIMITATIONS.md / the header that I could check,
held:

- Both sha256 pins recomputed ✓ (artifact and source). `coverage.jsonl:665` matches
  the artifact hash, lane `w7-cu-0058-cardalog`, and diagnostic.
- Every source line-cite audited: bridge.ak:6, :7-21, :13, :14, :17, :20, :23-25,
  :28-30 ✓; lib/bridge/types.ak:3-5 and :8-10 ✓; `plutus.json` purpose
  `bridge.bridge.spend` ✓; fixture:18 signer leg ✓ (fixture read in full).
- Every precedent cite audited at the cited lines: CU-021:27-28 (redeemer-payload
  gap) ✓, CU-021 WITHDRAW→tx_signer (.clog:48) ✓, CU-063:57-59 ✓, CU-063:92-94
  ("CU-084/CU-089 single-arm precedent" chain) ✓, CU-148:86 ✓, CU-019 note
  (.clog:43-44) ✓, CU-031 ExecuteTx expressible-subset posture (.clog:55-61) ✓,
  CU-017 datum-module convention — substantiated in CU-017's LIMITATIONS cardalog
  section ("Datum party fields narrowed from Address to payment key hashes"); the
  underscore spelling `payment_key_hash` is attested in CU-011/CU-019/CU-029/CU-031/
  CU-032 and the authority's LD-D3 example. No fabricated citation found.
- License disclosure: `.corpus-provenance.json` verified — `license_files: []`, commit
  `ade81ee…` matches; header records `license: unknown` verbatim; SOURCE.md
  ("empty corpus record — user promotion 2026-09-30") and LIMITATIONS.md:64 disclose
  the W7 user-ruling promotion. Per the ask, the disclosure is judged (correct and
  complete); the underlying license question was settled by the user on 2026-09-30.
- VERIFICATION.md's mechanical-state law and the cardalog gate record match my
  reproduction exactly.
- One precision note, non-blocking (same treatment as the sibling CU-043 review's
  commentary-imprecision note): the net-relation delta sentence — "the only extra
  accepts are owner-signed spends whose redeemer declares a different owner hash"
  (header:55-57, LIMITATIONS.md:59) — enumerates the delta slightly narrowly: a
  redeemer that does not decode as `SpendRedeemer` at all is also accepted here and
  rejected by the source's typed decode (the adabasic section of this same unit
  spells that subclass out, LIMITATIONS.md:35). The direction (weaker), the mechanism
  (no redeemer binding form) and the gap itself are all correctly disclosed, so this
  is commentary-level imprecision about a construct already recorded as gapped — no
  policy impact, no correction demanded.

### 5. License/provenance (blocking) — no findings

Header carries all required fields, verified against the ask, the corpus row and the
pinned tree: unit id, corpus row CC-0058, repo, pin `ade81ee…`, path
`validators/bridge.ak`, source sha256 (recomputed ✓), license `unknown` (verbatim;
W7 user-ruling promotion disclosed, corpus record empty — verified), base commit
`2c2700dcc…`, date 2026-09-30, lane `w7-cu-0058-cardalog` (matches `coverage.jsonl:665`
and the W7 convention `w7-cu-0NNN-cardalog`), reviewer `queued (…)` — correct for a
first-round artifact (no reviewer id, no self-acceptance). SOURCE.md mirrors the same
data with the per-language artifact/purpose/provenance table.

### 6. Parse evidence (blocking) — no findings

VERIFICATION.md records the command, exit 1, mechanical state
`parse-rejected-route-prelock`, the diagnostic, and the state-law preamble
(VERIFICATION.md:5-7). I reproduced the gate with the ask's exact command from the
repo root: exit 1, `CLOG-LC2-E-PARSE … :80:46-80:46: invalid character '['`
(recorded line is its prefix). The binary existed; nothing was built.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses — `module/2`
with export list, `use_module/1` (schema + datum stand-in), `plutus(v3)`,
`export_validator/1`, `traversal_bound/2` in the fixture's exact spelling, one clause
with the fixture's nested-head pattern over imported schema constructors, one
`tx_signer/2` body literal, `%` comments — is sanctioned by the locked fixture, the
Phase 8 authority (LD-D1 fragments verified present) and the style guide
(CLG-01..CLG-06, CLG-13, CLG-14), with accepted precedents CU-021/CU-031/CU-063/
CU-148; and (b) the parse failure is reproduced and logged above. Per the verdict
law, the artifact may be recorded **accepted-pending-route**.

## Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact and the corpus source → both match the pins
   (6e1355…697c, 866dd6…0d80).
2. Read `bridge.ak` in full (30 lines); read `lib/bridge/types.ak` in full (10 lines).
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1,
   `CLOG-LC2-E-PARSE … :80:46-80:46: invalid character '['` (matches VERIFICATION.md).
4. `shasum -a 256` on the locked fixture → matches the style-guide pin;
   `cardalog check` on the fixture → exit 1, `1:33-1:33: invalid character '['`
   (baseline reproduction, HARNESS.md:74).
5. Greps: `==` / bare `=` over `examples/family/contracts/FC0*/cardalog/*.clog`
   (none in code); redeemer binding in corpus `.clog` heads (none — CU-001/CU-005 use
   `_Redeemer`); foreign comments (`#`, `/*`, `*/` — none); control forms
   (`;`, `->`, `!`, `not(`, `findall`, `once(`, `forall`, `bagof`, `setof`, `assert`,
   `retract`, `call(` — comment lines only).
6. Corpus tree: `plutus.json` purpose list (`bridge.bridge.spend`, `bridge.bridge.else`);
   `.corpus-provenance.json` (`license_files: []`, commit match); `validators/` and
   `src/` inventory (one validator file; `src/` is off-chain JS); catalogue row
   CC-0058 read.
7. Precedent line-cites verified by reading the cited spans: CU-021 (:12, :27-28, :48),
   CU-063 (:57-59, :92-94), CU-148 (:86), CU-019 (:43-44), CU-031 (:55-61 + module
   skeleton), CU-017 (LIMITATIONS cardalog section).
8. Ledger read-only check: `coverage.jsonl:665` (hash, lane, diagnostic, state).
9. `find src/ -name '*bridge_datum*' -o -name '*datum_v1*'` → no product module
   (CLG-15 row confirmed).
10. Phase 8 authority greps: locked form list and "ordinary clause failure" fragments
    present.

## What I did NOT check

- The other four language artifacts of this unit (.cabol/.pascard/.abas/.karda) —
  separate cells with their own reviews; their VERIFICATION entries were read but not
  re-executed.
- The W7 makeup selection itself (`waves/W7-makeup-selection.md`) and the 2026-09-30
  user license rulings — taken as given by the ask; only the disclosure was judged.
- The translator's self-report — not in the repo, not requested, not reconstructed;
  SOURCE.md/LIMITATIONS.md were audited as controller-assembled records per the bias
  control law, and no claim in them was credited as proof without verification.
- The corpus repository archive bytes (relied on the pinned working tree, its
  `.corpus-provenance.json`, and the matching source sha256).
- No `dune build` / `make` (prohibited by the ask); the pre-existing
  `_build/install/default/bin/cardalog` binary was used as-is.
- CU-084/CU-089 were verified only through CU-063:92-94's explicit citation chain,
  not by reading those artifacts directly.
