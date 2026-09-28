# REVIEW — CU-085-merkleized-validator x cabol (W4 round 1, campaign plan T-21)

**VERDICT: REVISE** — two findings, both with exact corrections: F-1
(class 1, fidelity — blocking: the Withdraw-purpose probe chain has a
spurious StakingHash level, so the rendered gate rejects every
well-formed withdrawal) and F-2 (class 2/3 — surface form with no
authority sanction, deviating from the accepted CU-011 precedent).
Honesty stands: every SOURCE.md/LIMITATIONS.md claim I could test
verified; the one false banner sentence is the honest consequence of
F-1, not fabrication. Parse evidence reproduced exactly. A6 is NOT
confirmed (a6_confirmed = false): the parse failure is reproduced and
logged, but the artifact uses one form (F-2) that no authority
sanctions, and F-1 means the artifact must not be recorded
accepted-pending-route on this round.

Reviewer identity: model **GLM-5.3**
(`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 direction
after the Kimi allowance was exhausted (fourth substitution,
CLAUDE.md). Date 2026-09-28. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to exist:
`git log --oneline -1 2c2700dcc` → "review(stage0): accept finite R4
exit correction"). Reviewer is not the author lane (plan I-6/L-5).
The translator's self-report was neither requested nor reconstructed;
SOURCE.md/LIMITATIONS.md claims were audited against reality and
credited only where verified below.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.cabol`
sha256 `797e6182c1f462abae5ece37ae65307d2ad12611066757f5944554bdef9d8f33`
(verified by `shasum -a 256`, matches the ask's pin; 300 lines, read
in full).
Source of record: `repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/merkelized-validator.ak`
sha256 `249ba161d14bf0645c5589e0b206d45331c5198868b78c05d1946d0c23d3b2e4`
(verified by `shasum -a 256`, matches the ask's pin; read in full,
122 lines). The corpus row CC-0085 was verified in
`catalogue/tables/contract_catalogue.csv:86` (Merkleized validator /
Merkleized validation / Script purpose **Spending** / MIT). The
dependency `utils.ak:18-26` and the instantiation file
`validators/examples/merkelized-validator.ak` (same repo, same
commit) were also read in full.

---

## F-1 (class 1 — fidelity, blocking): the Withdraw-purpose chain probes a StakingHash level that does not exist on the wire — the gate is unsatisfiable

Artifact lines 243-252 (procedure step 3):

```cobol
CALL "data-constr-field-data"
   USING PAIR-PURPOSE (WS-DELEGATED-INDEX) 0
      RETURNING WS-STAKE-CRED
CALL "data-constr-tag"
   USING WS-STAKE-CRED
      RETURNING WS-CRED-TAG
IF WS-CRED-TAG IS NOT EQUAL TO 0
    REJECT BECAUSE "STAKE CREDENTIAL IS NOT A HASH CREDENTIAL"
END-IF
```

with `WS-STAKE-CRED`/`WS-CRED-TAG` declared at artifact lines 143-144,
and the banner claiming (lines 69-73) "purpose tag 2 = Withdraw,
staking-credential tag 0 = StakingHash, credential tag 1 = Script,
hash = credential field 0 (aiken-lang/stdlib cardano/transaction +
cardano/address constructor order)". The artifact therefore demands
the wire shape `Constr 2 [Constr 0 [Constr 1 [hash]]]` for a
script-credential withdrawal purpose. Every authority says the
credential is the purpose's **direct** field — `Constr 2 [Constr 1
[hash]]` — with no StakingHash wrapper:

1. **The campaign's own ABI pin**
   `lode/language-family/locked-surface-migration-2026-09-14/plutus-v3-abi-pin.json`,
   `layout_constants`: `ScriptInfo.rewarding_tag = 2` and
   `ScriptInfo.Rewarding.credential_idx = 0` — field 0 of the
   rewarding/withdraw purpose IS the Credential; the pin contains no
   `StakingHash`/`StakingCredential` constant at any level.
2. **The aiken-lang/stdlib the banner itself cites**, at the version
   the pinned repo pins (`aiken.toml`/`aiken.lock`: stdlib **v3.1.0**,
   `plutus = "v3"`): `cardano/transaction.ak` defines
   `Withdraw(Credential)` (fetched from
   `raw.githubusercontent.com/aiken-lang/stdlib/v3.1.0/...`; the
   corpus's local vendored copies are v2.1.0/v2.2.0 and agree on this
   constructor), and `cardano/address.ak` defines
   `Credential { VerificationKey(VKH), Script(ScriptHash) }` — tags
   0/1, so Script = Constr 1 with the hash at field 0. The artifact's
   credential-level claims (tag 1, field 0) are right; the extra
   tag-0 level between purpose and credential is not in either file.
3. **Plutus V3 itself** (`PlutusLedgerApi/V3/Contexts.hs`):
   `Rewarding V2.Credential` — Rewarding carries a Credential
   directly (the V1/V2 `StakingCredential` wrapper was dropped in
   V3). The artifact's three-level chain is the **V1/V2** shape.

Consequence: on any well-formed script-credential withdrawal,
`WS-CRED-TAG` reads the Credential's own Script tag **1**, the
`IS NOT EQUAL TO 0` check fires, and the contract rejects
("STAKE CREDENTIAL IS NOT A HASH CREDENTIAL"). The delegated gate —
the entire policy this artifact renders — can never accept; the
artifact is vacuously stronger than the source's
`delegated_validation`. This contradicts the banner's net-acceptance
sentence (lines 109-119: "the artifact accepts exactly the source's
gate … neither weaker nor stronger on in-range well-shaped entries")
and is **not** recorded in LIMITATIONS.md (its corners are arity/tag/
index corners; none discloses the nesting error). The source leg
misspelled is `utils.ak:24`
`expect Withdraw(Script(withdraw_script_hash)) == rdmr_pair.1st`.

Judgment: repairable, not structural — one probe level must be
deleted. This is an honest wire-format error (the V1/V2 reading of
Rewarding), not fabrication; class 4 is therefore not triggered.

**Exact correction for the revise lane** (procedure step 3, artifact
lines 243-252 — delete the middle level; also delete the
`WS-STAKE-CRED`/`WS-CRED-TAG` declarations at lines 143-144):

```cobol
CALL "data-constr-field-data"
   USING PAIR-PURPOSE (WS-DELEGATED-INDEX) 0
      RETURNING WS-CREDENTIAL
CALL "data-constr-tag"
   USING WS-CREDENTIAL
      RETURNING WS-CRED-KIND
IF WS-CRED-KIND IS NOT EQUAL TO 1
    REJECT BECAUSE "STAKE CREDENTIAL IS NOT A SCRIPT"
END-IF
```

(the subsequent `data-constr-field-data … 0 RETURNING WS-CREDENTIAL`
at lines 253-255 and the `WS-CRED-KIND` probe at 256-262 collapse
into this; keep `data-constr-field-bytes … 0 RETURNING
WS-DELEGATE-HASH` and the hash comparison unchanged). Update the
banner's wire sentence (lines 68-73) to "purpose tag 2 = Withdraw,
credential tag 1 = Script, hash = credential field 0 — the Credential
is the purpose's direct field (plutus-v3-abi-pin.json
ScriptInfo.Rewarding.credential_idx = 0; stdlib v3.1.0
Withdraw(Credential))", and restate the CBL-28 net-relation sentence
after the fix.

## F-2 (class 2/3 — surface legality + idiomaticity): the OCCURS DYNAMIC element is spelled as two untagged elementary children — a form no authority sanctions, deviating from the accepted CU-011 precedent

Artifact lines 172-175:

```cobol
03 DELEGATED-REDEEMERS
   OCCURS DYNAMIC. *> (purpose, redeemer) pairs
   04 PAIR-PURPOSE   USAGE DATA. *> pair field 0
   04 PAIR-REDEEMER  USAGE DATA. *> pair field 1
```

- LOCK sanctions `OCCURS DYNAMIC` only on an elementary item
  (`test/family/locked_fc01/family_vesting_claim.cabol:20-22`,
  SIGNATORY PIC X(28)); the migration work order
  `IMPLEMENTATION-WORK-ORDERS.md:153-157` pins "exact locked fixture"
  for `CABOL-SURFACE-R1`. A group OCCURS DYNAMIC whose element is a
  record **is** precedented — CU-011 (pilot wave, accepted)
  `CU-011-…-crowdfund-ai.cabol:184-191` spells it with a TAG-0
  wrapper child carrying the pair's fields:

  ```cobol
  04 WALLETS       OCCURS DYNAMIC.
     05 DONATION   USAGE DATA TAG 0. *> pair Constr 0
        06 DONOR   PIC X(28) USAGE PAYMENT-KEY-HASH.
        06 AMOUNT  USAGE INTEGER.
  ```

  CU-085's flat two-child spelling is attested by no fixture, no
  Phase 8 action, no style-guide rule, and no accepted artifact —
  LIMITATIONS.md itself concedes the decode semantics are "inferred
  from LD-C3's ordered-children law rather than a shipped fixture".
  Per the review ask, a W4 artifact deviating from an accepted
  precedent without recorded justification is a finding; the
  justification is not recorded (the adjacent fail-open corner is,
  the deviation's reason is not).
- The deviation also has policy content: the untagged spelling leaves
  the pair's Constr-0 tag unchecked (the compiler's element decode is
  `PUnConstrData` without tag verification — verified in
  `src/cps/transform_expr.ml:427-447`, `constr_subfield`), which is
  exactly the "non-Constr-0 pair element … slips the element decode"
  fail-open corner LIMITATIONS.md line 13 discloses. CU-011's TAG 0
  wrapper declares (and so pins) the element tag, closing that corner
  at zero cost.
- Mechanical note (why this is REVISE, not a deeper problem): I read
  the transform that would implement the flat spelling —
  `src/cps/transform_expr.ml:373-560`: sub-fields of an OCCURS group
  are reached by 1-based dynamic indexing with a runtime fault on
  overrun, and each element is destructured positionally — so both
  spellings are implementable and field-equivalent; the choice is
  purely which surface form the locked grammar will sanction. That is
  precisely what A3 exists to police.

**Exact correction for the revise lane** (artifact lines 172-175,
re-spell per CU-011):

```cobol
03 DELEGATED-REDEEMERS
   OCCURS DYNAMIC. *> (purpose, redeemer) pairs
   04 RDMR-PAIR     USAGE DATA TAG 0. *> pair Constr 0
      05 PAIR-PURPOSE   USAGE DATA. *> pair field 0
      05 PAIR-REDEEMER  USAGE DATA. *> pair field 1
```

keeping the existing subscripted accesses
(`PAIR-PURPOSE (WS-DELEGATED-INDEX)` — subscripted CALL operands are
precedented, CU-138 `.cabol:296-314`; CU-145 `.cabol:455`). After the
re-spell, delete the "non-Constr-0 pair element" clause from
LIMITATIONS.md line 13 (the corner closes) and record the
element-tag check the wrapper adds.

---

## Class-by-class score

1. **Fidelity — FAIL (F-1).** Everything else traces precisely:
   index bounds (negative-index REJECT at lines 220-224 mirrors
   `list.at` None → expect fail; the +1 conversion and the PIC 9(4)
   cap are disclosed); purpose tag 2, credential Script tag 1, hash
   at credential field 0 (right in themselves); redeemer Constr-0
   tag gate; input identity `data-equals` (with the disclosed
   fail-closed coercer corner); datum `IS OMITTED` ↔ the example's
   `expect Some(x)`; the instantiation (ExampleSpendRedeemer =
   Constr 0 [index, second_integer]; Option<Int> datum) matches
   `validators/examples/merkelized-validator.ak:12-15,24,29`
   verbatim; SECOND-INTEGER declared-unused follows the LOCK TX-ID
   precedent (LOCK:35-37). The subject choice (consumer-side
   spending gate; withdrawal wrappers dropped as uninstantiated
   generics) is CBL-29-compliant, disclosed in banner and
   LIMITATIONS, and consistent with the row's recorded Spending
   purpose. Only the StakingHash level is wrong.
2. **Surface legality — FAIL (F-2).** All other forms are
   sanctioned: TAG'd inline LINKAGE with positional FILLERs (LOCK:10-
   29 — the 16-child TxInfo order also matches the campaign ABI pin's
   `TxInfo.redeemers = 9` and stdlib v3.1.0's field order); OPTIONAL +
   IS OMITTED (LOCK:40,47); the four CALL spellings are registered
   with matching arities (`src/cps/transform.ml:3640-3644`, argument
   conventions read at 2893-3027); COMPUTE, WS- probes, word
   relationals, `OF` qualification all campaign-precedented.
3. **Idiomaticity — F-2 (the precedent deviation).** Otherwise
   exemplary: numbered policy steps (CBL-23), distinct REJECT reasons
   (CBL-07), verb-noun paragraph (CBL-20), banner discipline, the
   CU-084 `PIC X(28) VALUE SPACES` placeholder spelling reproduced
   exactly (CBL-30(3), CU-084 `.cabol:50`), and the purpose token
   matches the accepted same-repo CU-087 spelling.
4. **Honesty — PASS.** Audited: all source line cites (53-77, 81-99,
   104-121, 37-40, 45-47, 73, 98; utils.ak 18-26) verified against
   the files; the instantiation cites verified; the mechanism claims
   (CALL registry, subscript overrun fault, untagged-element decode,
   #151 VALUE-width / CU-084 placeholder) verified in code and
   precedent; FC03:27 is indeed PIC 9(2); the "not parsed by the lane"
   disclosure matches the lane law. The one false claim (the
   net-relation sentence) is F-1's honest consequence — no
   overstated-by-intent fidelity, no missing limitation entered in
   bad faith, no fake verification data. Not REJECT-grade.
5. **License/provenance — PASS.** Header and SOURCE.md carry row id
   (CC-0085 ✓ catalogue), repo/pin/path ✓, source sha256 ✓
   (recomputed), license MIT ✓ (repo `aiken.toml` license = "MIT"),
   base commit ✓ (exists), date 2026-09-28 ✓, lane
   `w4-cu-0085-cabol` ✓ (unit-based, CBL-30(2)), reviewer `queued` ✓
   — correct for a round-1 artifact not yet through an earlier
   review.
6. **Parse evidence — PASS on evidence, A6 false.** Reproduced
   myself, exactly as the ask names it:
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.cabol`
   → exit **1**, diagnostic `CU-085-merkleized-validator.cabol:156:36:
   … Syntax error / Error: Unknown keyword '0'` at the first locked
   form (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`), identical in kind to
   LOCK's own documented rejection (style guide §A6: LOCK fails at
   10:36 with the same error). VERIFICATION.md's record (exit 1,
   parse-rejected-route-prelock, 156:36 diagnostic prefix) matches my
   run. A6 is nevertheless **not** confirmed: the reproduced failure
   is on sanctioned forms, but F-2's element spelling is not
   authority-sanctioned, and F-1's gate cannot be accepted-pending-
   route material while it rejects every well-formed withdrawal.

## Checks run

1. `shasum -a 256` on the artifact (797e6182…f33 ✓), the pinned
   source (249ba161…2e4 ✓), LOCK (e04afa5e…e3c ✓ per style-guide
   pin), the Phase 8 HTML (454ed2ab…f4 ✓ per pin).
2. Read in full: artifact, pinned source, `utils.ak`,
   `validators/examples/merkelized-validator.ak`, LOCK, style guide
   `sections/cabol.md`, REVIEW-RUBRIC.md, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md.
3. `_build/install/default/bin/cabol parse <artifact>` from
   /Users/angerman/Projects/zw3rk/cabol → exit 1, 156:36
   `Unknown keyword '0'` (reproduced; VERIFICATION.md matches).
4. Corpus row: `catalogue/tables/contract_catalogue.csv:86` (CC-0085,
   Spending, MIT).
5. Wire-format authorities: campaign
   `plutus-v3-abi-pin.json` layout_constants (ScriptInfo.Rewarding.
   credential_idx = 0; TxInfo.redeemers = 9); aiken-lang/stdlib
   **v3.1.0** `cardano/transaction.ak` (`Withdraw(Credential)`) and
   `cardano/address.ak` (`Credential { VerificationKey, Script }`)
   via raw.githubusercontent.com (the pinned repo's `aiken.toml` +
   `aiken.lock` pin stdlib v3.1.0 / plutus v3); Plutus V3 Contexts
   (`Rewarding V2.Credential`). Local corpus stdlib copies (v2.1.0 /
   v2.2.0) cross-checked.
6. Compiler mechanics read (not run): `src/cps/transform.ml:2893-3027,
   3640-3644` (CALL registry and arities);
   `src/cps/transform_expr.ml:92-127, 373-560` (OCCURS group
   classification, 1-based dynamic subscript, overrun fault,
   untagged-element UnConstrData decode).
7. Precedents read: CU-084 header/placeholder (`.cabol:1-60`),
   CU-011 WALLETS (`.cabol:184-191`), CU-138 subscripts (`.cabol:169-
   185, 275-314`), CU-145 (`.cabol:234-240, 449-455`), CU-087 purpose
   token (`.cabol:8`), FC03 index PIC (ref.cabol:26-27). Greps over
   all 60+ corpus-idiomatic cabol artifacts for purpose-tag probes
   (none before CU-085), stake-credential claims, dynamic-list
   subscripts (none on LINKAGE groups before CU-085), typed REDEEMER
   levels (CU-107/110/141), COMPUTE usage (campaign-wide).

## What I did NOT check

- I did not build anything (`dune`/`make` barred by the ask); the
  parse used the existing `_build/install/default/bin/cabol` binary
  as instructed.
- I did not execute the artifact or any corpus code, and did not
  verify the artifact's runtime behavior on a real ScriptContext
  (no UPLC execution); F-1's unsatisfiability rests on the three
  wire-format authorities cited, not on an executed counterexample.
- I did not audit the sibling languages' artifacts in this unit
  (pascard/adabasic/karda/cardalog are out of scope for this
  review); the divergent purpose tokens across the unit's SOURCE.md
  sections are controller reconciliation business per CBL-29, noted
  here only as an observation.
- I did not verify SOURCE.md's wave-level "90/90 provenance_ok"
  claim (controller process claim about all of W4, not testable from
  this cell).
- The V1/V2-vs-V3 history of `Rewarding` was established from the
  Plutus V3 Contexts source and the stdlib constructor definitions;
  I did not diff plutus-ledger-api V2 against V3 line by line.
