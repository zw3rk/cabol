# Senior review — CU-231-pluto-assembler-examples × adabasic (W6 round 1)

**Verdict: ACCEPT (accepted-pending-route)** — a6_confirmed: **true**

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); reviewer is not the author lane.
- Date: 2026-09-30. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.abas`
  (sha256 `7ccc6b5749329cf95342bd7ba3e7b44759ca28869ecd2c35dd941d5f51db0c71` —
  re-verified this session, matches the ask).
- Corpus source of record:
  `…/repositories/Plutonomicon/pluto/e0b326370232/examples/contracts/sample/validator.pluto`
  (sha256 `98ce993ea539a6fed24bfcdb8ffd7607de97e8b27c58d768468d403a6cf20b74` —
  re-verified this session; read in full, 63 lines).
- W6 scope note: the ask's Marlowe-yaml/Semantics.hs guidance applies to the
  Marlowe rows; per `waves/W6-selection.md:25-27` CC-0231 is one of the three
  **compiler-artifact** rows (Pluto assembler), whose source of record is the
  `.pluto` validator itself. Fidelity was therefore judged against
  `validator.pluto` plus the pinned repo's own drivers that fix its ABI — the
  correct standard for this row. The unit's declared subject (ABA-23) is the
  on-chain validator the path names; no contract-free subject selection was
  needed, and none is claimed.

## Checks run (all this session, from the cabol root)

1. `shasum -a 256` on artifact and corpus source — both match the ask and the
   artifact header (`source-sha256` line 6). PASS.
2. Read `validator.pluto` in full (63 lines) and the artifact in full (87 lines).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches
   the style-guide pin (adabasic.md:8-9). PASS.
4. Parse gate (ask's exact command):
   `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.abas`
   → exit **1**, first diagnostic
   `…/CU-231-pluto-assembler-examples.abas:73:1: [ABAS-E2101] TARGET requires a dotted target name`.
   Line 73 is `TARGET PlutusV3` — the fixture's own spelling. Reproduced.
5. Same route on the locked fixture:
   `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit **1**, `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`.
   The pre-lock route rejects the locked fixture itself, so the artifact's
   rejection is the documented route state (style guide adabasic.md:29-33), not
   unsanctioned syntax. A6 corroboration.
6. `grep` for tab characters in the artifact: 0 lines; non-ASCII bytes: 0. PASS
   (ABA-18).
7. Read the pinned repo drivers the header cites (read-only; no corpus code
   executed): `Sample/Validator/Pluto.hs` (12 lines), `Sample/Validator/Haskell.hs`
   (33 lines), `Sample/Offchain.hs` (73 lines).
8. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`) grep for the LD-A3 sentences
   the artifact leans on — all present verbatim (see Fidelity).
9. Precedent reads: `CU-148-plutus-apps-use-case-pubkey/CU-148-….abas` (accepted,
   cited by the artifact), `CU-204-vesting` header + LIMITATIONS, W5
   `CU-027-…-ai/CU-027-…-ai.abas` header.
10. `waves/W6-selection.md` read (CC-0231 license Apache-2.0 confirmed; row class
    confirmed). Pinned repo `LICENSE` head → Apache License 2.0. PASS.

## Class 1 — Fidelity (blocking): PASS

The source has exactly one policy leg: accept iff the beneficiary PubKeyHash
(first applied argument) is in `txInfoSignatories`, else trace
"beneficiary's sig missing" and `Error ()` (`validator.pluto:50-62`, trace :58,
Error :60; twin `Haskell.hs:27-29`). The artifact renders it as
`REQUIRE SpendDatum.Beneficiary IN Ctx.Signers` (artifact:83) + `ACCEPT` (:85) —
same acceptance set: LD-A3 fixes `Ctx.Signers` as "the target-declared projection
of TxInfo.signatories" whose "generated runtime checks validate the complete
list before membership is evaluated, including elements after a match"
(authority text, grep-verified), so the source's short-circuiting `hasElem` scan
and the artifact's typed `IN` admit the same set — the artifact's
extensional-equivalence argument (header :33-39) is correct.

- Datum-slot reading verified, not credited from the self-report: the pluto
  file's own comment `() -> PubKeyHash -> ScriptContext -> ()` (:49) contradicts
  its binder order `(\pkh _ ctx -> …)` (:50); the pinned twin settles it —
  `mkValidator` decodes argument 1 to pkh (`Haskell.hs:24`), ignores the
  redeemer (`:25`, `_`), checks `scriptContextTxInfo ctx \`txSignedBy\` pkh`
  (`:27`), errors on the else branch (`:29`); the driver locks
  `Datum $ PlutusTx.toBuiltinData beneficiary` (`Offchain.hs:47`) and spends with
  `Redeemer $ PlutusTx.toBuiltinData ()` (`Offchain.hs:61`). All five precise
  line citations check out exactly. Reading pkh from the decoded datum is
  therefore faithful, not a relocation.
- Every deviation is recorded, none silent: datum carrier wrap bare-pkh →
  one-field `BeneficiaryDatum` (artifact header :41-49; LIMITATIONS adabasic §1)
  — a carrier deviation whose fail-closed direction and net relation are stated
  (header :61-70: neither weaker nor stronger on the wrapped shape; strictly
  stronger against the source's bare encoding, rejecting at the DIM, which
  LD-A3 sanctions: "Nothing, a malformed datum, an unresolved type, or an
  ambiguous type rejects at the DIM statement… No partly decoded datum reaches
  the following policy statements" — grep-verified); trace drop (LIMITATIONS §2,
  CU-204 disposition; message quoted in the artifact comment :81-82); dead
  plumbing drop (LIMITATIONS §3 — verified from my own read: `compose` :3,
  `traceIfTrue` :7, `cons` :12, `nil` :13, `fst` :39, `snd` :40 are never
  referenced by the validator body); no redeemer CASE for the unit redeemer
  (LIMITATIONS §4 — the CU-148 precedent is real: `CU-148-….abas:32` "the unit
  redeemer needs no CASE"); off-chain give/grab untranslated (LIMITATIONS §5).
- Purpose `spending` preserved (`mustSpendScriptOutput` driver flow,
  `Offchain.hs:61`); not swapped. No policy literal, branch, or operator of the
  source is missing, altered, or inverted beyond the recorded carrier wrap.

## Class 2 — Surface legality (blocking): PASS

Every code-line form — `CONTRACT FamilyPlutoSignerCheck` / `TARGET PlutusV3` /
`USES BeneficiaryDatumV1` / `VALIDATOR Spend` + indented `SPENDING CONTEXT Ctx` /
`DIM SpendDatum AS BeneficiaryDatum = Ctx.Datum` / `REQUIRE … IN Ctx.Signers` /
`ACCEPT` / `END VALIDATOR` / `END CONTRACT`, apostrophe comments, four-space
indent (artifact:72-87) — is the locked fixture's own spelling
(`family_vesting_claim.abas:1-15`; the authority embeds the identical lock, and
its sha256 matches the style-guide pin). No `WITH`, no `MATCH`, no pre-lock
builtins, no cross-language leakage, no invented syntax; no tabs. `USES
BeneficiaryDatumV1` is the campaign datum-module stand-in pattern with accepted
precedent (CU-148 `USES PubKeyDatumV1`, `CU-148-….abas:15`), honestly recorded
in LIMITATIONS ("named stand-in, not a repo schema product"). The parse failure
is the pre-lock route rejecting the fixture's own `TARGET PlutusV3` (checks 4-5)
— evidence, not a defect, per the ask's A6 rule.

## Class 3 — Idiomaticity (quality): PASS

The body is the FC01/CU-148 idiom: one `REQUIRE` per condition with a rationale
comment quoting the source's failure message (ABA-10, artifact:80-83), typed
membership in `Ctx.Signers` (ABA-15), datum decoded once as a typed local
(ABA-07), names per ABA-17 (`FamilyPlutoSignerCheck`, `Spend`, `SpendDatum`,
field `Beneficiary`), identity from the datum with no literal (ABA-16/FAM-2),
explicit `ACCEPT` (ABA-05), linear skeleton (ABA-01). Header key spellings
(`unit-id:` … `reviewer:` lowercase), `purpose: spending` value, and lane id
`w6-cu-0231-adabasic` all match the accepted campaign convention byte-for-byte
(CU-148 `pilot-cu-0148-adabasic`, CU-204 `w1-cu-0204-adabasic`, CU-027
`w5-cu-027-adabasic`) — no unjustified deviation from precedent. The net-relation
sentence lives in the artifact header with LIMITATIONS pointing to it — a
deferral pattern present in accepted precedent (CU-204 LIMITATIONS:34 "stated in
header per CLG-17"), and the adabasic section characterizes it ("carrier
deviation, policy unchanged").

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md/LIMITATIONS.md was audited and held: hashes
verified independently; all precise citations verified exact (Pluto.hs:12;
Haskell.hs:24/25/27/29; Offchain.hs:47/61; validator.pluto :2,3,6-8,11-15,17-26,
28-36,39-40,45,47,53,55,58,60); SOURCE.md's "Purpose (header)" summary matches
the artifact bytes; the "provenance verified by lane" claim is corroborated (I
re-verified both hashes); the no-CASE and stand-in-datum precedents it cites
exist and say what is claimed. No overstated fidelity, no missing limitation, no
fake verification data. Two non-blocking accuracy blemishes (below) are
citation/recording sloppiness on disclosures whose substance is true.

## Class 5 — License/provenance (blocking): PASS

Artifact header carries row id (CC-0231), repo (Plutonomicon/pluto), pin
(e0b3263…), path, source sha256 (verified), license Apache-2.0 (verified against
the pinned repo's LICENSE), base commit 2c2700dc, date 2026-09-30, lane
w6-cu-0231-adabasic, reviewer `queued` — correct for a round-1 artifact (no
earlier review round; per the ask, `queued` is the right value here). SOURCE.md
carries the same block. Apache-2.0 is permissive (A8 clean).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic, date, and the baseline pin. I
reproduced the run myself with the ask's exact command: exit 1,
`…abas:73:1: [ABAS-E2101] TARGET requires a dotted target name` — same code,
file, and position as logged.

**A6 determination: confirmed.** (a) Every locked-surface form used is
sanctioned (fixture + authority; the artifact's code lines are shape-identical
to the fixture's own, and the route rejects the fixture itself with the same
diagnostic — check 5); (b) the parse failure is reproduced (check 4) and logged
in VERIFICATION.md. The artifact qualifies for accepted-pending-route; it must
not be weakened to satisfy the pre-lock route.

## Findings

**F-1 (non-blocking, accuracy):** the artifact header (:67) and LIMITATIONS.md
adabasic §5 cite "Offchain.hs:42-90" for the give/grab endpoints; the pinned
`Sample/Offchain.hs` is 73 lines and the endpoints span 42-72 (`give` :42,
`grab` :53, `endpoints` :67-72). The disclosure's substance (off-chain wallet/
PAB client code, not translated) is accurate and every other precise citation in
the unit is exact. Cosmetic; a future lane may correct the range in passing. Not
a class 1/4/5 defect: no policy content, no overstated fidelity, header data
block unaffected.

**F-2 (non-blocking, recording):** VERIFICATION.md:28 logs the adabasic
diagnostic truncated mid-word — "TARGET requires a dotted targe" — where the
route's full first line ends "dotted target name" (reproduced by me, check 4).
The failure is unambiguously identified (file, 73:1, ABAS-E2101) and matches my
reproduction; the cabol section shows the same truncation convention, so this
looks mechanical, not manufactured. Not "missing data" under class 6; noted for
the controller's logging hygiene.

Neither finding strikes a rubric-class trigger; verdict ACCEPT stands.

## What I did NOT check

- The four sibling-language artifacts of this unit (cabol/pascard/karda/cardalog)
  and their VERIFICATION entries — out of scope for this adabasic review; their
  routes were not run.
- Cross-language subject-consistency reconciliation for the unit (controller
  duty per ABA-23); I note only that all five SOURCE.md purpose statements tell
  the same policy story (signature-gated spend).
- The campaign ledgers (`review-log.jsonl`, `coverage.jsonl`, `units.jsonl`,
  `campaign.lock.json`, `catalogue-map.jsonl`) were not located under
  `lode/language-family/corpus-translation-2026-09-17/` (find returned nothing;
  presumably controller-held elsewhere) — precedent status was taken from the
  accepted artifacts on disk and the style guide's own citations, not from the
  ledger.
- The pluto toolchain itself (assembler/FFI semantics beyond the file text and
  drivers); no corpus code was executed (law).
- Whether `BeneficiaryDatumV1` resolves in any schema registry at the base
  commit (datum modules are not resolvable products at the base commit — the
  campaign-wide stand-in posture, honestly recorded in LIMITATIONS).
