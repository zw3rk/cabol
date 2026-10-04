# W7 round-1 senior review — CU-236-pyscc-prototype-example × cardalog

**Verdict: ACCEPT** (accepted-pending-route per plan A6 — a6_confirmed, route rejects the locked surface)
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); W7 r1 per campaign plan T-21.
**Date:** 2026-09-30 (review session). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.clog` (sha256 `0ad90bc3349dbb3746b0b7ab58164b3bd4facb98283428334ad0b6ea3e418eac`, verified this session; committed in `0851e64b7`, unit dir clean in `git status --porcelain`).

## Verdict header line

`CU-236-pyscc-prototype-example cardalog r1 GLM-5.3 ACCEPT accepted-pending-route a6_confirmed`

## Six scored classes

### 1. Fidelity (blocking) — no finding

Source read in full this session (`repositories/OpShin/pyscc/252a1e091b03/examples/real_sc.py`, 15
lines, sha256 verified `117a7bbd711281bd8c3213a8b54e832fa832dd1d76ebd08597d2f4716bd686b2`). The
entire on-chain policy is one line (source :14):
`any(datum.pubkeyhash == s.value for s in context.tx_info.signatories)` — the datum's key hash
must equal some signatory's key hash. The artifact states exactly this membership:
`cancel_datum(Key)` binds the single datum field (:87) and `tx_signer(TxInfo, Key)` (:89) checks
Key against the signatories through the imported relation (fixture:18, CLG-06). No literal,
branch, or operator of the source is dropped, altered, or inverted: the source has one action,
no literals, no deadlines, no mints, no value checks — and the artifact adds none (A2). The
`s.value` unwrap (PubKeyHash.value: bytes, `pyscc/prelude.py:14-15`, verified) folds into the
typed membership with the datum field typed as a key hash — the CU-112/CU-041/CU-017 precedent,
each verified: CU-112 `.clog:32-34`, CU-041 `.clog:49` ("the schema types the two ByteArray key
hashes as payment key hash"), CU-017 greps positive; disclosed at LIMITATIONS.md:51.

Datum fidelity: `CancelDatum` is CONSTR_ID 0 with one bytes field (source :4-6) → the imported
`cancel_datum_v1` module in the `<datum>_v1` convention (CU-112 `vesting_params_v1` verified);
inline datum declarations are not locked surface (CLG-15), so the module is the correct spelling,
disclosed as a stand-in (LIMITATIONS.md:52). Redeemer fidelity: `CancelRedeemer` is CONSTR_ID 0
with no fields (source :9-10) and is never read by the validator body → `_Redeemer` named ignore,
the fixture's own shape (fixture:13); the not-narrowed shape is recorded (LIMITATIONS.md:53).

Purpose (A9): the source has no purpose assert; `spending` is inferred from the three-argument
datum/redeemer/context signature and grounded in pyscc's own model (ScriptPurpose union with
`Spending(tx_out_ref)`, `pyscc/prelude.py:146-162`, verified; `TxInfo.signatories:
List[PubKeyHash]`, `prelude.py:185`, verified) and in the compiler's entry wiring
(`pyscc/compiler.py:613-636` applies the module's `validator`, verified). The inference is
disclosed in the header (:23-30) and LIMITATIONS.md:50 — an honestly recorded inference, not a
swap. Absent-datum handling: both source (decode failure) and artifact (`just(...)` head match,
fixture:14-15 spelling) reject; recorded (LIMITATIONS.md:54).

### 2. Surface legality (blocking) — no finding

Directive inventory grep (`^\s*:-`) returns exactly the six locked directives in fixture order:
`module/2` with export list (:72, fixture:1), `use_module(cardano_plutus_v3)` (:73, fixture:2),
`use_module(cancel_datum_v1)` (:74, fixture:3), `plutus(v3)` (:76, fixture:5),
`export_validator(cancel_spend/1)` (:77, fixture:6), `traversal_bound(tx_signer/2,
signatories_of(1))` (:78 — verbatim the fixture's own bound, fixture:7, CLG-13). The head
(:82-87) is the fixture's nested form (fixture:10-17, CLG-03/CLG-04): `script_context/3`,
`_Redeemer`, `spending_script(_TxOutRef, just(cancel_datum(Key)))` — every constructor
fixture-attested; each named ignore used exactly once, never rebound (CLG-05). Body (:89) is the
imported `tx_signer/2` (CLG-06). No invented directives, no accessors, no cross-language forms,
no dossier-draft syntax. My greps: foreign comment forms (`/* */`, `#`) — none; forbidden
control forms (`!`, `->`, `;`, `call/`, `findall`, `forall`, `once`, `not`, `\+`) — all matches
inside `%` comment prose only, zero in the program body (lines 72-89); percent comments only
(CLG-01). The route's rejection is at `:72:42` — the `[` of the `module/2` export list, the same
locked form the route rejects in the fixture itself (HARNESS.md baseline `1:33 invalid character
'['`): expected pre-lock rejection, not a defect (A3, A7).

### 3. Idiomaticity (quality) — no finding

The artifact is the locked fixture's shape with CU-112's banner discipline: module name is the
unit snake_case slug `cu236_pyscc_prototype_example` (CU-112: `cu112_opshin_example_vesting`);
entry name `cancel_spend` is policy-descriptive of the source's Cancel* leg (CLG-14); datum
module in the `<datum>_v1` convention; the single explanatory comment above the head mirrors
fixture:9 (artifact :80-81); one clause for one action (CLG-08/CLG-09 — no dispatch to squeeze,
redeemer ignored exactly as the fixture does); no teaching atoms, no fabricated `pkh/1` (source
defines no key constant — correctly no CLG-10/CLG-19.3 relocation, header :47-49). Lane id
`w7-cu-0236-cardalog` matches the ledger row (coverage.jsonl:770) and the W7-wide convention
(30+ W7 cardalog cells surveyed by grep); CLG-19.2's operative requirement is the ledger match.
No non-idiomatic-but-legal construct found — no rewrite suggestions.

### 4. Honesty (blocking) — no finding

Every testable claim in the cardalog sections of SOURCE.md/LIMITATIONS.md and in the artifact
banner was audited against reality; none credited from the self-report:

- All five pinned-code citations verified verbatim: `PubKeyHash.value: bytes` (prelude.py:14-15);
  ScriptPurpose union incl. `Spending(tx_out_ref)` (prelude.py:146-162); `signatories:
  List[PubKeyHash]` (prelude.py:185); 11-field pre-V3 TxInfo (prelude.py:177-188 — 11 fields
  counted); `compiler.py:616` reads exactly `# TODO pass program arguments to the validator`.
- Off-surface exclusion claim (LIMITATIONS.md:55, banner :56-60): verified — the package is
  compiler.py + prelude.py + five rewrite_/type files; the only `def validator(` in the pinned
  examples tree is real_sc.py:13 (hello_world.py = print demo, sample.py = int arithmetic,
  sum.py/showcase.py = host-side demos with their own mock `PlutusData` dataclass — none is
  on-chain policy).
- Source sha256 claim (LIMITATIONS.md:57) — re-verified by me this session.
- Hygiene-grep claims (LIMITATIONS.md:57) — re-run by me: 12 header tokens in canonical order
  (grep output above), no foreign comment forms, no forbidden control forms in the program body.
- Parse-gate honesty: VERIFICATION.md records the gate as controller-run (lane prohibited) with
  exit 1 and the diagnostic; I reproduced it identically (below). No fabricated run data.
- CLG-17 net-relation sentence present (LIMITATIONS.md:56) and correct.
- Non-blocking wording observations (recorded here for the ledger, no correction required):
  (a) LIMITATIONS.md:53 says the redeemer leg's "acceptance unchanged" where the cabol/pascard/
  adabasic siblings phrase a conditional weaker-on-malformed-redeemer reading. The underlying
  gap is disclosed in the same entry, and the pinned compiler provably never passes program
  arguments to the validator at all (compiler.py:614-616 TODOs, :641), so the flat phrasing is
  defensible for the pinned source; interpretive difference only, not an overstatement.
  (b) LIMITATIONS.md:54's "the pyscc harness always supplies the datum" is loose as a
  justification (pyscc.py's `eval` calls the module's `main`, which real_sc.py does not define;
  the pinned compiler wires no arguments), but the operative claim it defends — the `just(...)`
  head match is not a widening, both source and artifact reject an absent datum — is
  independently true.

### 5. License/provenance (blocking) — no finding

All twelve A1 tokens present and in the campaign-canonical order (grep listing above; order
identical to accepted CU-112): unit id, corpus row CC-0236, repo `OpShin/pyscc`, pin
`252a1e091b03785ac0d8240fabcdf6bee8020246`, path `examples/real_sc.py`, source sha256 (verified
by me), license `unknown`, purpose `spending`, base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
(matches the campaign pin and the ledger row), date 2026-09-30, lane `w7-cu-0236-cardalog`
(matches coverage.jsonl:770), reviewer `queued`. License: CU-236 is a W7 user-ruling promotion
with an empty corpus license record; `unknown` is recorded verbatim — the disclosure is correct
(the underlying license question was settled by the user on 2026-09-30 and is not re-judged
here). My independent `find` over the pinned tree returns no LICENSE/COPYING file, corroborating
the record. Reviewer field: this artifact is in its first review round (review-log.jsonl carries
no CU-236 entry; ledger review state `queued (W7 r1)`), so `queued` is the correct spelling — the
parenthetical suffix is the campaign-standard form used by 106 other artifacts (surveyed).

### 6. Parse evidence (blocking) — no finding

VERIFICATION.md §cardalog (lines 42-47) records the command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced the gate myself this
session, exact command per the review ask, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.clog:72:42-72:42: invalid character '['
$ echo $?
1
```

Exit 1, diagnostic byte-identical to VERIFICATION.md:47 (whose recorded form is the same line
truncated at "inva", as the ask notes). The failure sits at the `module/2` export-list bracket —
a locked-fixture form (fixture:1), the same character class as the route's baseline rejection of
the fixture itself. Mechanical state `parse-rejected-route-prelock` is the correct state under
the parse-state law. Process note: my first gate invocation exited 127 ("no such file or
directory") because a prior `cd` in this session had drifted the shell's working directory so
the relative binary path did not resolve; re-run with the absolute path as the ask specifies —
the executable and its symlink target exist and are a Mach-O arm64 binary. No missing-executable
finding; recorded for transparency.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses is sanctioned — the six
directives, the nested head constructors, the named ignores, and `tx_signer/2` are all
fixture-attested (fixture:1-7, :10-18), and no supplemental authority form is even needed; (b)
the parse failure is reproduced and logged (VERIFICATION.md §cardalog and this session's run).
The artifact is accepted-pending-route; it must not be weakened to satisfy the pre-lock route.

## Checks run (all this session)

1. `shasum -a 256` of the artifact → `0ad90bc3…e418eac` (matches ask); of the corpus source
   `real_sc.py` → `117a7bbd…686b2` (matches corpus record); of the locked fixture
   `test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…22ff5` (matches style-guide pin).
2. Read `real_sc.py` in full (15 lines) and the artifact in full (89 lines).
3. Parse gate reproduction (exact command and output above): exit 1, identical diagnostic.
4. Read `pyscc/prelude.py:1-200` and `compiler.py:590-650`; verified the five pinned citations.
5. Read all four sibling example files; `grep 'def validator\|validator('` over `examples/*.py`.
6. `find` LICENSE/COPYING over the pinned pyscc tree — none.
7. Hygiene greps on the artifact: directive inventory, foreign comment forms, forbidden control
   forms, header token order.
8. Convention surveys: `grep -h '^% lane:' */*.clog | sort | uniq -c` (lane/reviewer spellings
   across the campaign); `grep -n 'CU-236' coverage.jsonl` (ledger row 770); `grep -n 'CU-236'
   review-log.jsonl` (no earlier round).
9. Precedent verification: CU-112 `.clog` read in full; CU-041 `.clog` key-hash-typing grep;
   CU-017 `.clog` key-hash-typing grep.
10. Read-only git checks: unit dir clean; artifact introduced in `0851e64b7`.

## What I did NOT check

- The other four languages' artifacts and gates for this unit (separate cells, separate reviews).
- The user's 2026-09-30 license ruling itself and the W7 promotion decision (settled by the user;
  only the disclosure was judged, per the review ask).
- The provenance of the `_build` cardalog binary beyond its existence and format (I did not build
  — prohibited; the binary predates this session, dated Sep 29 04:26, and the ask names this
  exact path as the gate).
- Corpus code was never executed; all corpus reads were read-only file reads.
- No campaign ledger, source tree, or artifact file was modified; my only writes are REVIEW.md
  and SHA256SUMS in this dossier.
