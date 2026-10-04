# REVIEW — CU-134-plutus-scaffold × karda (W7 round 1)

**VERDICT: ACCEPT** (accepted-pending-route; zero blocking findings across the six rubric
classes; two non-blocking observations recorded below for the controller).
**a6_confirmed = true** — every locked-surface form in the artifact is
fixture-/authority-/accepted-precedent-sanctioned, and the route rejection is reproduced
and logged (below), identical on the same binary to the locked fixture's own rejection.

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md) after the Kimi allowance was exhausted; review date
  2026-09-30 (ask-pinned); W7 review round 1 (campaign plan T-21).
- Campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified a commit object: `git cat-file -t` → `commit`).
- Write-set law honored: my only writes are `REVIEW.md` and `SHA256SUMS` inside this
  dossier. No campaign ledger, no `src/`, `test/`, `Makefile`, `examples/` file, no
  migration dossier, no corpus file was written. No `dune build`/`make` run. No corpus
  code executed (corpus files read and hashed only). Git read-only.
- Bias control honored: the translator's self-report was not in the repo and was not
  requested or reconstructed. `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were
  audited as controller-assembled claims; every testable statement was re-verified
  against the artifact, the hash-verified corpus source and the authorities, or marked
  unverified below. No claim from those files is credited as proof.

## 0. Verdict in one paragraph

The source module exports four scripts (`alwaysSucceeds` :17-18, `nftMp` :20-32,
`mkSimpleMP` :41-59 with the `PMintRedeemer` enum :34-39, `mkPasswordValidator` :66-85
with inner `pmkPasswordValidator` :66-78) plus five `pguardC` helper call sites. The
artifact renders the file's only policy-bearing spending entry (`mkPasswordValidator`)
as a fail-closed locked entry, records the two minting policies as parameter-kernels
with no entry (no minting combinator exists, KRD-15(2)), records `alwaysSucceeds` as a
prose contract with no entry, and relocates the `pwHash` parameter into a disclosed
fabricated datum module per KRD-19(3). Every policy-bearing literal, branch, operator
and guard direction of the source is traceable in the artifact or its LIMITATIONS; the
complete code surface (19 code lines, extracted below) uses only sanctioned forms; the
route rejection reproduces exactly. Two prose miscounts ("four source messages" where
the source has five — all five are in fact recorded) are recorded as non-blocking
observations.

## 1. Hashes and provenance (class 5 — PASS)

Ran myself (`shasum -a 256`):

- Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.karda`
  → `3d039b9d647fa3d7e0e10d77ecff027bf7e0e30394f4094861da73b62e7ba1f8` — matches the ask.
- Corpus source `…/repositories/mlabs-haskell/the-plutus-scaffold/26ff37dca7a5/onchain/src/Plutarch/ExampleContracts.hs`
  → `82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b` — matches the
  expected sha and the header/SOURCE.md value. Source read in full (104 lines).
- Locked fixture `test/family/locked_fc01/family_vesting_claim.karda`
  → `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` — matches the
  style guide's pin.

Header audit (artifact :1-12): all twelve A1 keys present and correct — unit id
CU-134-plutus-scaffold, row CC-0134, repo, commit `26ff37dc…`, path, source sha256,
license `unknown`, purpose, base commit `2c2700dc…`, date 2026-09-30, lane
`w7-cu-0134-karda`, reviewer `queued`. Reviewer `queued` is correct for a round-1
artifact (never previously reviewed). Lane id follows the unit-based law (KRD-19(2)):
`w7-cu-0134-karda` matches the wave convention I surveyed across accepted artifacts
(`w7-cu-NNNN-karda` in W7; `wave-cu-NNN-karda` earlier; the pilot's cc-row ids retired).
SOURCE.md mirrors every field.

License disclosure (judged per the ask — the user settled the underlying question
2026-09-30; I judge only the disclosure): the header records `unknown` verbatim with a
caveat paragraph (:14-20). Its three factual sub-claims all verify against the
read-only corpus snapshot:
- `find … -iname "*li*ense*"` over `…/26ff37dca7a5/` returns nothing (no licence file);
- `.corpus-provenance.json` records `"license_files": []` (read it);
- no `*.cabal` in the snapshot declares a license field (`grep -in license|licence`
  over `onchain/mlabs-plutus-template-onchain.cabal` → exit 1; the only cabal present).
Nothing invented, upgraded, or omitted. PASS.

## 2. Fidelity (class 1 — PASS)

Every policy-bearing element of `ExampleContracts.hs`, audited line-by-line:

- `alwaysSucceeds` (:17-18, accept-all spending): no entry rendered; its contract stated
  in prose (artifact :26-27, :119-121, :234-235) and in LIMITATIONS (karda bullet 8,
  citing KRD-05 single entry, KRD-15(3) datum-less unattested, KRD-15(8)
  constant-Boolean unattested). No policy literal exists beyond the accept; nothing lost.
- `nftMp` (:20-32): guard 1 "UTxO not consumed" (:27-29) = `pany` of outRef equality
  over inputs → kernel `nftRefConsumed` (artifact :161-163) with membership `in` and the
  correct at-least-one reading ("at least one, not exactly once", :155-159 — same
  reading as accepted CU-201). Guard 2 "Wrong NFT mint amount" (:30-31) = valueOf ==
  1 → kernel `nftMintedOnce` `qty=1` (:171-173). Both trace messages quoted (:126, :129).
  Dead leading `PScriptHash` parameter bound `_` (:21) noted (:123-124). `ownSym` taken
  from the Minting purpose (:24-25) noted (:127-128). `ref`/`tn` have no literal
  spelling (KRD-12) and stay parameters — no fabricated literals anywhere.
- `mkSimpleMP` (:41-59): `PMintTokens`/`PBurnTokens` enum (:34-39, dispatch :48) —
  constructor dispatch inexpressible (KRD-15(4)), rendered as the family idiom of one
  kernel per arm: `mintQuantityPositive` `qty>0` (:180-182, strictness of the source's
  `#>` helper :101-103 correctly stated at :69-71 and :139) and `mintQuantityNegative`
  `qty<0` (:187-189). Both arm messages quoted verbatim (:139-140). The `ptryFrom`
  wrapper (:57-59) noted (:135-136).
- `mkPasswordValidator` (:66-85): the whole gate — sha3_256 of the redeemer-carried pw
  (decoded `pasByteStr`, :83) equals the parameterization hash (`psha3_256 # pfromData
  pwstr`, :82), tracing "Incorrect password" (:76-77) — is stated exactly (artifact
  :104-117, :191-200, :208-211). The wrapper's never-decoded datum and constructed
  `pcon PUnit` feed (:81, :85) are correctly described (:77-83). Because no redeemer
  reaches a locked policy (adapter `result:userFunc[ctx\`tx;typedDatum]`, PHASE8
  LD-K3 adapter text — read it) and no SHA3-256 intrinsic exists (KRD-15), the entry
  fails closed `0b` under KRD-17(b) with the net relation stated per entry (:226-237)
  and in LIMITATIONS ("strictly stronger than the source entry") — the CU-133
  math-bounty shape, which I verified is the accepted precedent (CU-133 `.karda:91`
  has the identical `{[tx;datum] 0b };` entry).
- Helpers (:87-103): `pguardC` semantics (abort with trace on false) and `#>` = `pnot`
  of `#<=` = strict greater-than are both stated correctly (:64-71); the TermCont
  helpers are correctly characterized as combinator-replaced plumbing (:68-69).

No silent simplification: every gap has a LIMITATIONS karda entry. Purpose never
swapped: the header purpose token preserves the module's four-export span (:8) and the
two minting policies register no entry with the gap recorded — the dual-purpose rule
handled per KRD-15(2). PASS.

Subject selection (KRD-18 disclosure discipline; multi-validator row): the choice of
`mkPasswordValidator` over `alwaysSucceeds` is disclosed in-artifact (:38-56) with
rule citations, and the per-surface split (cabol/pascard/cardalog render `nftMp`;
karda follows the adabasic spending disposition because only `spendingValidator` is
locked) is disclosed for controller reconciliation (:49-55, LIMITATIONS karda
uncertainties, SOURCE.md per-language purposes). Per the review ask, unit-level posture
divergence between a unit's languages is a reconciliation item, not a per-cell defect —
flagged for the controller, not scored here.

## 3. Surface legality (class 2 — PASS) and A6 determination

Extracted the artifact's complete code surface (every non-comment, non-blank line):

```
145:imports:`PlutusV3`PasswordDatumV1;
161:nftRefConsumed:{[inputRefs;pinnedRef]   162: found:pinnedRef in inputRefs;   163: found };
171:nftMintedOnce:{[qty]                    172: once:qty=1;                    173: once };
180:mintQuantityPositive:{[qty]             181: minted:qty>0;                  182: minted };
187:mintQuantityNegative:{[qty]             188: burnt:qty<0;                   189: burnt };
198:passwordDigestMatches:{[pwDigest;pwHash] 199: ok:pwDigest=pwHash;           200: ok };
207:passwordLogic:{[tx;datum]               211: 0b                             212: };
218:compiledValidator:PlutusV3.spendingValidator[  219: PasswordDatumV1.PasswordDatum;  220: passwordLogic  221: ];
224:PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

Each form checked against sanction:

- `imports:` line — fixture :2 shape (KRD-03). The per-unit datum module name is the
  campaign convention, not a pseudo-import: I surveyed every accepted corpus karda
  artifact — each imports a per-unit module (`AuctionDatumV1` CU-005, `EscrowDatumV1`
  CU-017, `MathBountyDatumV1` CU-133, …); none exists in `src/` at the base commit
  (`grep -rn PlutusV3 src/karda/*.ml` → no matches; the locked module surface is
  unimplemented pre-lock, so even the fixture's own `PlutusV3`/`VestingDatumV1` resolve
  nowhere in src). The artifact's import has exactly the same standing as the fixture's.
- Kernel lambdas — q bindings/lambdas/application, membership `in`, comparisons
  `=`/`>`/`<`, Boolean atoms: all on the KRD-15 sanctioned list; no `require` misuse
  (none used), no vector handed where a scalar is needed, no reductions needed.
- Unapplied top-level kernels ("contract records"): accepted precedent verified by my
  own scan — CU-052 `transferScopeCovers` and CU-084 `validateMintMinimal` appear only
  at their definition sites in accepted artifacts; CU-043 is the parameter-kernel
  device the artifact cites (its `sqrtInRange:{[product;loSquare;hiSquare]` verified).
- `passwordLogic` constant `0b` — KRD-17 sanctions reject-all "as a policy lambda that
  never admits" when the whole policy is inexpressible; CU-133 accepted precedent
  (identical shape). KRD-15(8)'s "confirm with review" caveat attaches to constant
  *accept* (`1b`) entries; this is the fail-closed direction, which KRD-17(b) names.
- `spendingValidator`/`exportValidator` applications — fixture :10-13 and :16 shapes
  verbatim (KRD-03/KRD-05).
- No pre-lock or invented syntax: scanned the file for `%`, `plutus: v3`, `on Tag`,
  dot paths, `select/join/covers/lookup[/0v`, `require_always`, `ctx\``, `s: Spending`
  — the only hits are inside slash comments quoting the authority (:62) or prose
  (:148). No cross-language leakage; no inline datum declaration (KRD-14 respected —
  the constrType spelling lives in the described module, not the artifact).
- Slash-comment legality (KRD-02): every comment line starts with `/` at line start or
  after whitespace (checked the in-lambda comments :208-210 and all 100+ header lines).

A6: condition (a) every locked-surface form sanctioned — satisfied above; condition (b)
parse failure reproduced and logged — see §5. **a6_confirmed = true.**

## 4. Honesty (class 4 — PASS) — claim-by-claim audit of the companions

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md (karda and
unit-level portions); none credited as proof, all re-verified or marked below:

- "Source hash verified … (match)" (LIMITATIONS karda): re-verified by my own shasum —
  true.
- "No minting combinator on the locked surface (KRD-15(2))": verified against the
  PHASE8 authority freeze list (read the five-lane plan region, sed 1260-1290: "Freeze
  `module`, top-level `imports:`, … `spendingValidator`, and `exportValidator`") — the
  artifact's citation "authority lines 1266-1270" lands in that window. True.
- "No redeemer reaches a locked policy (KRD-15(4), authority line 922)": read the
  LD-K3 PlutusV3 adapter in PHASE8 — `result:userFunc[ctx\`tx;typedDatum]`; the policy
  receives tx and typed datum only. True (exact line number 922 not independently
  counted; the quoted text is real).
- "no SHA3-256 intrinsic is sanctioned": KRD-15's sanctioned list has no crypto
  intrinsic (only pre-lock `sha256'` exists, KRD-15(5), and that is the sha2 family).
  True.
- "the fixture module form attests only the PubKeyHash and POSIXTime field types … no
  sanctioned byte-string constrType field spelling": the authority's only constrType
  example is `VestingDatum` with `PlutusV3.PubKeyHash; PlutusV3.POSIXTime`. True; the
  stretch is disclosed as module-owned with the gap recorded (:94-98).
- "Datum module PasswordDatumV1 is a fabricated stand-in: the source decodes no datum
  (KRD-15(3))": source :17-18 binds `\_ _ _`; :81 binds the datum `_` and feeds
  `pcon PUnit`. True, and honestly labeled fabricated.
- "pwHash parameter relocated into the datum record (KRD-19(3) …): instance/trust-model
  change; field unread": KRD-19(3) names datum-record relocation as the default with
  disclosure; the artifact's `passwordLogic` never reads `datum` — "unread" is
  accurate. The pwstr non-relocation rationale (:99-102) is stated, not hidden.
- Licence caveat facts: all three verified (§1). True.
- Net acceptance relations: "rejects every spend — strictly stronger than the source
  entry … accepts nothing the source accepts and nothing it rejects"; "the two minting
  policies deploy nothing: they accept nothing and reject nothing"; "alwaysSucceeds is
  not rendered" — each is accurate against the code surface (one fail-closed entry, no
  minting registrations). LIMITATIONS karda carries the same relations. KRD-17's
  mandatory net-relation sentence is present.
- VERIFICATION.md karda entry: reproduced exactly (§5).

No overstated fidelity, no missing limitation, no fabricated verification data. PASS.

## 5. Parse evidence (class 6 — PASS) — gate reproduced

Ran from `/Users/angerman/Projects/zw3rk/cabol` (no build; binary pre-exists):

```
$ _build/install/default/bin/karda check \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1

$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

- The artifact's rejection is byte-identical to VERIFICATION.md's karda record (exit 1,
  state parse-rejected-route-prelock, first diagnostic line
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`) and to the
  style guide's recorded baseline.
- The locked fixture rejects identically on the same binary — the route speaks the
  pre-lock surface; the rejection is A6 evidence, not a defect.
- Binary currency: `_build/install/default/bin/karda` → `karda_main.exe` (Sep 30 11:56);
  `find src/karda -name "*.ml" -newer <exe>` returns nothing — not stale for this gate.
  I did not build anything.

## 6. Idiomaticity (class 3 — PASS, two non-blocking observations)

- KRD-01 one layer: locked layer only, cited in the header (:24-25). KRD-11 naming:
  lowerCamelCase kernels/entries, short lowercase leg bindings (`found`, `once`,
  `minted`, `burnt`, `ok`) — fixture-conforming. The kernel-record layout with
  per-kernel contract comments reads like accepted CU-043/CU-052/CU-084 karda artifacts.
- **Observation O-1 (non-blocking, prose miscount):** artifact :65-66 says "its four
  source messages are recorded in the comments below" and LIMITATIONS karda says "Four
  source pguardC trace messages preserved" — the source has **five** `pguardC` call
  sites/messages (:27, :30, :50, :53, :76), and all five are in fact recorded in the
  artifact (:108, :126, :129, :139-140, :210). The recording is complete; only the
  count word is off by one (it understates the recording). No policy content is
  missing or misstated, so this is neither a class-1 nor class-4 finding; the
  controller may fix the word at integration or leave it.
- **Observation O-2 (non-blocking, reconciliation):** the unit's five languages split
  subjects (karda + adabasic render the password spending validator; cabol, pascard,
  cardalog render `nftMp`) — disclosed in-artifact and in LIMITATIONS/SOURCE for
  controller reconciliation per KRD-18's keep-consistent rule and the review ask's
  unit-level posture guidance. Not a per-cell defect.

## 7. Checks run

1. `shasum -a 256` on artifact, corpus source, locked fixture (all match; §1).
2. Full read of `onchain/src/Plutarch/ExampleContracts.hs` (104 lines).
3. Full reads of artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md,
   sections/karda.md, locked fixture, PHASE8-DESIGN-ACTIONS.html (Karda sections +
   five-lane freeze list region).
4. `_build/install/default/bin/karda check <artifact>` — exit 1, diagnostic reproduced
   (§5); same command on the locked fixture — identical rejection.
5. Licence-fact audit over the read-only corpus snapshot: `find` (no licence file),
   `.corpus-provenance.json` (`license_files: []`), cabal grep (no license field).
6. Legality scans: code-surface extraction; grep sweep for pre-lock/invented tokens;
   campaign convention surveys (imports lines across all corpus karda artifacts;
   unapplied-kernel precedent scan; lane-id survey; CU-133/CU-043/CU-084/CU-201/CU-052
   precedent reads).
7. Binary-currency check (`find src/karda -name '*.ml' -newer <exe>` → none); base
   commit object check (`git cat-file -t 2c2700dc…` → commit).

## 8. What I did NOT check

- I did not build anything (`dune build`/`make` forbidden); the parse gate ran on the
  pre-existing binary, whose behavior matched the recorded baseline on both the artifact
  and the locked fixture.
- I did not execute any corpus code; corpus files were read and hashed only.
- Exact authority line numbers cited by the artifact ("line 922", "lines 1266-1270"):
  the quoted authority *text* was verified by reading PHASE8; I did not count to those
  exact line numbers. The freeze-list citation lands inside the window I read
  (sed 1260-1290).
- The phrase "resolved from the installed module set" (artifact :74-75) is untestable
  at the base commit — no `PlutusV3`/datum modules exist in `src/karda` yet (grep, no
  matches); the fixture's own imports have the same standing, so I judged the import
  by convention and sanction, not by resolution.
- Sibling-language cells of CU-134 (cabol/pascard/abas/clog) were not reviewed beyond
  the subject-split disclosure in SOURCE.md/LIMITATIONS.md; the cardalog-specific
  provenance claim (`copyright: MLabs` at cabal :6) is outside this cell.
- The lane's in-session shasum run ("verified this session") cannot be re-run; the hash
  itself was independently re-verified by me.
- Whether the artifact's five unapplied kernels would survive a future locked-surface
  checker (dead-binding liveness) — no checker exists at the base commit; legality was
  judged by sanction and accepted precedent.

## 9. Conclusion

Six classes scored: fidelity PASS, surface legality PASS, idiomaticity PASS (two
non-blocking observations), honesty PASS, license/provenance PASS, parse evidence PASS.
**Verdict: ACCEPT**, recordable as **accepted-pending-route** (a6_confirmed = true —
sanctioned locked forms throughout; rejection reproduced and identical to the locked
fixture's own baseline rejection on the same binary).
