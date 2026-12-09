# Verification — CU-022-cardano-foundation-template-htlc-scalus

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-022, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 48-row wire battery PASS with the approved pluc (19 accept/accept, 29 reject/reject, 0 disclosed; Wave 3d-3 raw validity bounds and tag-agnostic positional decode)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-022-cardano-foundation-template-htlc-scalus --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 48-row wire battery PASS (19 accept/accept, 29 reject/reject, 0 disclosed) at default and -O1, 0 runner failures
- diagnostic: contract CU-022-HTLC compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: htlc_spend/1 | clauses: 4

## karda

- Wave 3d-3 (open-world re-expression): `PlutusV3.spending[Config; Action; htlc]` with the Config committer/receiver fields typed `bytes (the source holds them as an unconstrained ByteString, HtlcValidator.scala:14-17)`: the Timeout arm (inclusive lower fence plus the infinite-lower timeout-0 disjunct and committer signature, HtlcValidator.scala:57-60) and the Reveal arm (exclusive-upper fence, receiver signature and sha3_256 preimage, HtlcValidator.scala:62-66) dispatched on the Action variant tag.
- Net acceptance relation: the decision is the source's own, arm by arm. 34-row original-shaped battery, 14 original accepts, 20 original rejects, 34 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-3 battery: 34-row, 14 original accepts, 20 original rejects, 34 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-022-cardano-foundation-template-htlc-scalus.log).

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateHtlcScalus | params: [ctx] | body: [case]
- command: `dune exec pascard -- check <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- `pascard compile` default and `pascard compile -O 1` exit 0 with artifacts (DeepNesting/ExcessiveBuiltinApplications BE-UPLC-STRUCT-W warnings only)
- value battery T/l88-pascard/r26/b2/cu022_battery.py on source-shaped data (pinned pluc, default and -O1 agree): commit arm 4/4, reveal arm time/signature rows agree, sha3/sha256 cross-family rows follow the disclosed substitution. Its 7-tick open/closed boundary sweep used the wrong source model (it modelled the source as normalizing closure); the sweep is superseded by the r28 corner probes below.
- lane l88 r27 (PARTIAL, ADDENDUM 13(3)): r27 battery CU-022.json re-verifies on the fetched pinned original (HtlcValidator.scala spend 56-65): 9/9 rows match at default and -O1 (1 accept + 8 rejects; commit arm and reveal fence/nosig/badhash/unbounded/purpose/tag rejections on ledger-shaped bounds); the sha3/sha256 reveal-accept difference stays disclosed in the header/LIMITATIONS, outside the battery subset. Folded into the r31 rebuild below (same 9 rows).
- lane l88 r31 (PARTIAL, ADDENDUM 16, review r30 B3b): r31 battery r31-batteries/CU-022.json verifies 15/15 rows at default and -O1 (1 accept + 14 rejects): the 9 original-shaped r27 rows plus 6 strict-shape rows pinning the decided boundary — tag-1/trailing-field datums, payload Timeouts and trailing-field Reveals stated as source-accept/artifact-reject; no-field Reveal and Constr 5 reject on both sides. See unit header + LIMITATIONS.md pascard section (lane l88 r31).
- (retired probes, superseded r31) lane l88 r28 (PARTIAL, review r26 B1(c)): r28 corner probes corpus-idiomatic/cardano-2026-08-29/r28-batteries/cu022_corner.r28.log use the corrected source model (both bounds read raw, Contexts.scala:138-143): 6/6 rows at default and -O1 — ledger-shaped controls agree; the closed-upper-at-timeout corner (source accept, artifact reject), the open-lower corner (source reject, artifact accept), and the degenerate timeout <= 0 + unbounded-lower corner (source accept, artifact reject) are value-proven as the disclosed divergences.
- lane l88 r30 (PARTIAL, B3b): r30 strict-shape probes corpus-idiomatic/cardano-2026-08-29/r30-batteries/cu022_strictshape.r30.log — in-shape Timeout accepts at default and -O1; a 5-field Constr datum and a Constr-5 redeemer reject at both levels (decided behaviour; live battery rows div-datum-5field-timeout, div-datum-tag1-timeout, div-redeemer-timeout-payload, reject-bad-redeemer-tag). The old header "nowhere else" wording is withdrawn; the source's derived-reader acceptance of off-arity datums is undisclosed-by-design (Scalus internal, not re-run).

- lane w3d2 (PARTIAL, superseded w3d3): `pascard check` exit 0, `pascard compile` exit 0 at default and -O1; value battery r37-batteries/CU-022.json CLAIM-VERIFIED PARTIAL (23 rows, pinned pluc: 6 accepts, 13 rejects match the source; 4 strict-shape rows disclosed as source-accept/artifact-reject). The r26-r31 corner probes and the effective-fence batteries are superseded (raw validity bounds).
- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, `pascard compile` exit 0 at default and -O1 (frozen pascard_main.exe); value battery r37-batteries/CU-022.json CLAIM-VERIFIED FAITHFUL (32 rows, pinned pluc at default and -O1: 12 accepts, 20 rejects, all matching the source). Former strict-shape rows now accept/accept: accept-datum-tag1-timeout, accept-datum-5field-timeout, accept-redeemer-timeout-payload, accept-redeemer-reveal-extra; new corner rows e.g. accept-reveal-datum-tag2-extra-field, reject-datum-3field-timeout, reject-redeemer-reveal-int-preimage.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-022-cardano-foundation-template-htlc-scalus.abas: lane `w1-cu-0022-adabasic` -> `w1-cu-022-adabasic`; CU-022-cardano-foundation-template-htlc-scalus.cabol: lane `w1-cu-0022-cabol` -> `w1-cu-022-cabol`; CU-022-cardano-foundation-template-htlc-scalus.clog: lane `w1-cu-0022-cardalog` -> `w1-cu-022-cardalog`; CU-022-cardano-foundation-template-htlc-scalus.karda: lane `w1-cu-0022-karda` -> `w1-cu-022-karda`; CU-022-cardano-foundation-template-htlc-scalus.pascard: lane `w1-cu-0022-pascard` -> `w1-cu-022-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## Lane 88 r26 provenance

- 2026-11-24 (lane 88 r26, review r23 B2): partial. The reveal arm gains the EndsBefore upper fence ("tick-exact" as then claimed; the r26 b2 battery's source model was wrong — corrected in r28, see the lane l88 r28 bullet above); only the disclosed sha3/sha256 hash-family substitution remains. Artifact bytes CHANGED (fence added): sha re-pinned to live bytes. Header, LIMITATIONS.md pascard section, and coverage.jsonl row updated; state stays accepted.
## lane 90 r36 provenance
- 2026-11-24 (lane 90 r36): artifact rewritten from the redeemer-blind spendingValidator form to the anyValidator + on[redeemer] dispatch form (Timeout Constr 0 [] with inclusive lower fence + committer signature; Reveal Constr 1 [preimage] with strict upper fence + receiver signature + sha256 preimage check against datum image; other arm rejects). Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; 12-row original-shaped battery via the pinned pluc (/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc): 11 MATCH, 1 source-accept/artifact-reject (sha256-for-sha3_256 hash deviation) at both levels, 0 wrong-accepts. LIMITATIONS.md karda section rewritten (fix bullets + disclosed deviations); header banner rewritten.
## lane 90 r37 provenance
- 2026-11-25 (lane 90 r37, review r36 B4): sha3_256 exposed on the locked surface, Reveal arm checks the source's own sha3_256 leg (sha3_256[preimage] = datum`image). Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; r37 12-row original-shaped battery via the pinned pluc: 12 MATCH (3 original-accept, 9 original-reject), 0 DIFFs, 0 wrong-accepts at both levels — class PARTIAL overturned to FAITHFUL. LIMITATIONS.md karda + karda-r37 battery sections rewritten; header banner rewritten.
