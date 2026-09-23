# LIMITATIONS — CU-208-helios-time-lock

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- No in-file datum type declarations on the locked surface: struct Datum maps to USES VestingDatumV1 + typed DIM; members LockUntil/Owner/Beneficiary follow the accepted CU-041 schema precedent.
- traceIfFalse helper (validator.hl:9-16) inlined into REQUIREs (CU-112 precedent): FUNCTION and trace/print have no locked-surface spelling, so the source's four trace strings are dropped - failure diagnostics differ, acceptance unchanged.
- Time fence spelled strict (Ctx.ValidityStart > ClaimDatum.LockUntil), pinned to Helios 0.10.6 __helios__timerange__is_after (src/ir-defs.js:3103): same helper-driven strict mapping as ABA-21's vodka rule.
- Infinite validity-range lower bound: source's is_after returns false and routes to the owner branch; this surface rejects when Ctx.ValidityStart is evaluated (LD-A3). Net relation: translation is stronger than source - never accepts a tx the source rejects, but rejects owner-signed txs with a -inf lower bound the source would accept.
- Top-level consts TIME_LOCK/OWNER/BENEFICIARY/DATUM (validator.hl:31-41) not translated: off-chain datum parameters (validator.js:30-32 changeParam), no sanctioned CONST/literal spelling (FAM-2 open, ABA-16/ABA-20); instance configuration lives in the output datum.
- Parse verification not performed in this lane (work order prohibits parser runs); artifact is an accepted-pending-route candidate pending controller parse and the queued senior review.

Lane uncertainties for the reviewer: License: corpus row and work order say unknown; I observed repo package.json:16 "license": "ISC" (the npm manifest, not validator.hl) - controller may wish to recheck the row's license ruling. VestingDatumV1 member set: the locked fixture attests Beneficiary/Deadline; accepted CU-041 additionally used Owner/LockUntil on the same module, which I followed for the three-field Helios datum - if the real schema lacks those members, checking will flag it once the route accepts locked-surface artifacts. Helios is_after semantics were read from tag v0.10.6 of HeliosLang/compiler (the package-lock resolved version), never executed. Parse check not run: the work order prohibits parser/compiler runs in this lane; 'dune exec adabasic -- parse' remains the controller's verification. Lane id taken verbatim from the work order (w1-cc-0208-adabasic), superseding ABA-24(2)'s wave- shape for this wave.

## cabol

- traceIfFalse print() diagnostics have no attested cabol construct; both Helios trace labels preserved as banner/step comments — diagnostic-only, no acceptance effect in the source either (Plutus traces do not gate acceptance)
- Helios TimeRange.is_after was not yet in CBL-27's pinned-helper register; mapped to IS AFTER from the v0.10.15 IR (evidence cited in artifact banner); register update left to controller
- No SCRIPT-PURPOSE. sentence (CBL-04 locked-surface exception: TAG 1 SPENDING-INFO + banner purpose token carry it)
- Net acceptance relation (CBL-28): neither weaker nor stronger than the source — same datum requirement, same strict fence, same signer membership checks, redeemer ignored on both sides
- Header license token written 'unknown' per ask contract despite package.json declaring ISC (reported, not overridden)
- No capability gaps: every source policy leg is expressible on the locked surface (CBL-26: none)

Lane uncertainties for the reviewer: License: ask pinned 'unknown' but the repo's package.json:9 declares "license": "ISC" — header follows the ask; controller owns the license ledger and may promote ISC. Lane id: ask pinned w1-cc-0208-cabol (matches sibling CU-207's w1-cc-0207-cabol) though CBL-30(2) names unit-based ids — followed the ask. I pinned Helios is_after->IS AFTER from source evidence but could not add it to the CBL-27 register (one-artifact lane); the controller may want it recorded. Parse/build NOT run (ask forbids; controller verifies) — locked forms are expected to be rejected by today's pre-lock route per the style guide A6 caveat. ^0.10 assumed to resolve to newest 0.10.x (0.10.15 per npm registry); is_after not diffed across 0.10.x patches.

## cardalog

- traceIfFalse (validator.hl:9-16) elided: prints a message and returns its test unchanged — pure instrumentation; the locked surface has no trace construct; acceptance relation unchanged.
- Infinite/malformed validity lower bound: the source routes to an arm (NegInf -> owner arm, Helios ir-defs.js:3109-3111; PosInf -> beneficiary arm) while cardalog tx_validity_start/2 fails the checked view (Phase 8 FC01 profile), so both clauses reject. Net acceptance relation: neither weaker nor stronger than the source on all finite validity lower bounds (both arms exact at the boundary tick, closed and open); strictly stronger (rejects) only on infinite-lower-bound transactions.
- Trailing consts TIME_LOCK/OWNER/BENEFICIARY/DATUM (validator.hl:31-41) are deployment template placeholders substituted by validator.js changeParam (validator.js:29-32), not on-chain policy — untranslated and no hex literals fabricated for them (CLG-10, CLG-19.3).
- Datum schema module time_lock_datum_v1 is named per the <contract>_datum_v1 convention but is not a resolvable product at the base commit; the whole artifact is accepted-pending-route (A6, CLG-15; HARNESS.md baseline: today's checker rejects locked forms). No compile/check was run, per lane law.
- Source's else-arm negation is expressed positively as the exact integer complement (LockUntil >= From) rather than \+ — no negation construct used (CLG-15); behavior identical on integers.

Lane uncertainties for the reviewer: License: the ask fixes 'unknown'; the repo has no LICENSE file (.corpus-provenance.json:9 license_files: []) but package.json:11 declares "ISC" — controller may wish to reconcile the registry. Lane id: the ask's exact value w1-cc-0208-cardalog is used in the header; CLG-19.2's unit-based convention would spell wave-cu-208-helios-time-lock-cardalog — work order wins. is_after grounding used the HeliosLang/compiler v0.10.6 tag fetched this session, matching the repo's own package-lock.json:23 pin; the corpus checkout contains no Helios compiler source. No parser/checker/build was run (lane law; controller verifies) — all artifact checks were static, plus the sha256 verification.

## karda

- Branch gap: the source's if/else two-arm policy (beneficiary after lock / owner before lock) is inexpressible -- locked surface has no branching, dyadic or, or negation (KRD-07, KRD-15; CU-041 disjunction precedent); only the beneficiary arm is translated.
- Owner arm dropped fail-closed (KRD-17(a)): owner-signed spends before lockUntil reject; net acceptance relation vs source: strictly stronger -- the artifact accepts exactly the source's beneficiary arm and rejects every owner-reclaim spend the source accepts.
- Time guard message 'too early' is the fixture-attested stand-in; the source's time fence itself carries no trace message (only the two arm messages exist in validator.hl).
- traceIfFalse helper not ported as a function -- mapped to the combinator's require primitive (one scalar Boolean, aborts on false, keeps message, LD-K3).
- Template consts TIME_LOCK/OWNER/BENEFICIARY (validator.hl:31-41) untranslated: off-chain build-time placeholders injected by validator.js changeParam; no on-chain counterpart and no sanctioned identity-literal spelling exists (KRD-12).
- Datum module name TimeLockDatumV1/TimeLockDatum is synthesized (source struct is Datum inside script time_lock) and resolved from the installed module set per CU-207/CU-017 precedent; no module file exists in this repo.
- Syntax route check NOT run: lane law forbids parsers/compilers, and the karda route at this base commit rejects the locked surface (style guide verification note) -- artifact is accepted-pending-route; controller verifies at the integration gate.

Lane uncertainties for the reviewer: License: corpus row and ask say unknown; the repo's package.json declares ISC for the npm wrapper only -- header records unknown per the row. Helios semantics pinned to the exact library version the repo locks (@hyperionbt/helios 0.10.6, package-lock.json:17), read from GitHub tag v0.10.6 (src/ir-defs.js:3103-3130), not the npm tarball. TimeLockDatumV1 resolution follows the accepted CU-207/CU-017 convention (module referenced, no file in-repo, like the fixture's VestingDatumV1); the product datum library's exact module set is controller-owned. Keeping the beneficiary arm follows CU-041, the closest sibling with the same owner/beneficiary shape; the example/ driver scripts pin no boundary tick, so the helper source is the tick grounding.

## pascard

- Owner-before-lock arm dropped fail-closed: source accepts (NOT is_after(lockUntil) AND signed-by-owner); surface has no conditional branch (PAS-15(5)) and no negation/disjunction (PAS-15(11)); net acceptance relation strictly stronger than source (PAS-19 sentence recorded in header).
- Helios time_range.is_after mapped to Context.Validity.StartsAfter (strict), per pinned HeliosLang __helios__timerange__is_after (compiler/35440c890c12/src/codegen/makeRawFuncs.js:10813-10842); not StartsAtOrAfter.
- Datum field lockUntil: Time → Integer (PAS-15(10): no PosixTime nominal type); POSIX-millisecond convention kept, no unit conversion.
- PubKeyHash → PaymentKeyHash (the only evidenced key-hash field type on this surface).
- traceIfFalse helper and both trace messages dropped: no function declarations (PAS-15(7)), no trace/I/O on this surface; failed requires abort silently.
- Trailing TIME_LOCK/OWNER/BENEFICIARY consts and DATUM placeholder instantiation dropped as off-chain application scaffolding (validator.js changeParam placeholders with empty key hashes), not on-chain policy; no key values fabricated (PAS-21(3)).
- No redeemer dispatched: source main(datum, ctx) takes no redeemer parameter; left unconstrained rather than inventing a redeemer clause.
- Parse gate not executed by this lane (interlock: controller owns verification) — artifact is route-register shell 2, expected to parse per the style guide's parse-gate note.

Lane uncertainties for the reviewer: Parse gate NOT run by this lane (ask forbids parsers/builds; controller verifies): shell 2 is a route-register shell the style guide's parse-gate note expects to parse — reported as not run, not passed. The is_after→StartsAfter mapping was verified against the pinned HeliosLang implementation for both closed and open lower-bound representations; with a wallet-emitted closed invalidBefore, at exactly lockUntil the source demands the owner signature, which this artifact rejects (fail-closed direction; final posture is review's call per PAS-19). CU-041 (r1 ACCEPT) was read as the nearest precedent for arm-dropping in a one-artifact lane; only its .pascard was read, and its records were not modified. Boundary claims about ledger interval closedness use the inclusive-invalidBefore convention; the mapping is strict under both representations.
