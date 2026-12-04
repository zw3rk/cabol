# REVIEW — CU-152-plutus-apps-use-case-token-account × adabasic (W2 round 1)

**Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)

- Unit: CU-152-plutus-apps-use-case-token-account (corpus row CC-0152)
- Language: adabasic
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.abas`
- Reviewer: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); reviewer never the author; translator self-report never consulted (bias control, plan §9).
- Review date recorded for this round: 2026-09-22 (per ask header); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review round 1 (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).

Zero blocking findings in all six classes; one non-blocking observation (§5).

---

## Checks run (all executed by this reviewer in this session)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.abas`
   → `3826e6b093182b34519720d96262f4ddd1229b0fbf8fe3de7c7eb196139d17ce` — matches the ask's expected digest.
2. `shasum -a 256 <corpus>/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs`
   → `36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2` — matches SOURCE.md and the artifact header. Source read IN FULL (231 lines).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas`
   → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches the style guide's locked-fixture digest.
4. `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.abas` (from `/Users/angerman/Projects/zw3rk/cabol`)
   → exit `1`; diagnostic:
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.abas:58:1: [ABAS-E2101] TARGET requires a dotted target name`
   — byte-identical to VERIFICATION.md and to the ask's stated expectation. Artifact line 58 is `TARGET PlutusV3`.
5. Style authorities read: `sections/adabasic.md` (ABA-01..ABA-24), the locked fixture (15 lines), Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (LD-A3/LD-A4/FAM-1/FAM-2 detail sections extracted and read), `HARNESS.md` §"Surface-baseline caveat" (lines 45-66: at the base commit all five routes reject the locked FC01 fixtures — pre-lock surface).
6. Precedent artifacts read in-tree and confirmed real: CU-084 (`.abas` full — zero-USES fail-closed REJECT-all shell), CU-094 (`.abas` full — owner/fee non-relocation + REJECT-per-arm), CU-031 (`.abas:43-50` — wallet_script_hash deliberately NOT relocated, dead-payload reasoning), CU-148 (`.abas` full — unit-redeemer no-CASE at line 32), CU-017 (`.abas:44-66` — four-REJECT ladder matching ABA-22's citation of lines 48,57,63,65).
7. `head -5 examples/family/contracts/FC00-always-accept/adabasic/port.abas` → line 2 `TARGET Cardano.PlutusV3` — confirms the dotted spelling the current route demands is the pre-lock form; the artifact's `TARGET PlutusV3` is the locked form (fixture :2, LD-A3).
8. `waves/W2-selection.md:86` — CU-152 row: "plutus-apps use case — Token account", "Token account / custody", Apache-2.0, `IntersectMBO/plutus-apps :: plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs`. Matches SOURCE.md and header.
9. `head -3 <corpus>/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` → "Apache License / Version 2.0, January 2004" — license claim verified against the pinned repo.
10. Pascard sibling (`….pascard`) spot-checked for the LIMITATIONS divergence claim: line 57 bare `accept`, lines 30-33 self-described "fails OPEN … strictly weaker than the source's (PAS-19)" — claim accurate.
11. `git log --follow` on the artifact → added in `908fdbacc` (2026-09-26, "W2 authoring (T-19/T-12) — 120 artifacts across 24 units").

Not checked: `coverage.jsonl`/`units.jsonl` lane-id cross-reference — no `.jsonl` ledger files exist under `lode/language-family/corpus-translation-2026-09-17/` (`find … -name "*.jsonl"` empty); lane-id convention verified instead against the in-wave sibling CU-094 (`w2-cu-0094-adabasic`). No builds or `dune`/`make` run (prohibited); parse reproduced via the installed executable only. Corpus code never executed.

---

## Class 1 — Fidelity (blocking): PASS

The source's whole on-chain policy is one custody check. Every policy-bearing
element is traceable in the artifact's provenance comments or recorded in
LIMITATIONS.md; nothing is silently simplified.

Source facts (read in full, `TokenAccount.hs`):

- `:128-129` `validate account _ _ ptx = V2.valueSpent (V2.scriptContextTxInfo ptx) `Value.geq` accountToken account` — the sole policy branch; operator `Value.geq`, literal quantity `1` via `accountToken (Account currency) = Value.assetClassValue currency 1` (`:123-125`).
- `:76-78` `RedeemerType/DatumType TokenAccount = ()` — unit redeemer and datum, both ignored by `validate` (`_ _` at `:129`).
- `:69-72` `newtype Account = Account { accountOwner :: AssetClass }`; lifted `PlutusTx.makeLift ''Account` `:230`, compiled via `V2.mkTypedValidatorParam` `:131-134` — a deployment-time parameter.
- Off-chain, no on-chain counterpart: `payTx :144-149`, `pay :151-167`, `redeTx/redeem :169-203` (destination payment of the custody token at `:187`), `balance :205-214`, `newAccount :216-228` (mint delegated to `Currency.mintContract` at `:226`), `address :138-139`, `validatorHash :141-142`.

Artifact treatment:

- Custody check quoted verbatim with exact citations (artifact `:22-25`: "valueSpent txInfo `geq` accountToken account, :129; accountToken = assetClassValue currency 1, :123-125") and recorded inexpressible in LIMITATIONS adabasic entry 1, citing ABA-08 (only `Ctx.Signers`/`Ctx.ValidityStart` sanctioned context reads) and ABA-20's value/payment-predicates gap row. Verified against the style guide: both citations are accurate (`adabasic.md:145-153, 293`).
- Fail-closed rung (b) of ABA-22 is the correct ladder choice: the expressible subset of this policy is empty, so rung (a) would be a bare ACCEPT authorizing a spend without the token — exactly the "accepting would authorize unverified state transitions" case (`adabasic.md:371-374`). ABA-22 explicitly permits reject-all when the whole policy is inexpressible (`adabasic.md:374-379`, DO CU-017 — ladder read and confirmed at `CU-017…abas:48,57,63,65`).
- Net acceptance relation stated in both places as required by ABA-22: artifact `:44-47` and LIMITATIONS entry 2, "strictly stronger than the source". Accurate: the artifact accepts nothing; the source accepts any tx whose spent inputs carry ≥1 account token.
- Parameter NOT relocated into the datum, against the ABA-24(3) default, with reasons: its only consumer is the inexpressible leg; a datum field would be dead payload. Disclosed in artifact `:49-55` and LIMITATIONS entry 3 with precedent (CU-031 wallet_script_hash, CU-094 owner/fee — both read and confirmed, `CU-031…abas:46-50`, `CU-094…abas:44-49`). ABA-24(3) itself licenses this ("where datum relocation would change the policy, record the gap", `adabasic.md:408-412`); the judgment is sound and fully disclosed.
- Unit datum/redeemer: no DIM, no SELECT CASE — matches the source's `()`/`()` (`:76-78`) and the CU-148 precedent (`CU-148…abas:32` "the unit redeemer needs no CASE", read).
- Purpose preserved as SPENDING, never swapped: `newAccount`'s mint explicitly routed to the separate Currency contract and not rendered (LIMITATIONS entry 6; source `:226`).
- Off-chain endpoints disclosed as untranslated client tx-builder code with accurate line ranges (artifact `:27-35`; LIMITATIONS entry 5, `:138-228` — every endpoint line range verified above).

No missing, altered, or inverted literal/branch/operator; no undisclosed simplification.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned by the locked fixture or the Phase 8
authority; nothing invented, nothing foreign, no pre-lock mixing.

| Artifact line | Form | Sanction |
|---|---|---|
| 57 `CONTRACT FamilyTokenAccount` | fixture `:1` | ABA-01/ABA-17 |
| 58 `TARGET PlutusV3` | fixture `:2`; LD-A3 table ("Select the versioned V3 ABI") | ABA-03 |
| (no `USES`) | ABA-01 skeleton `USES*` (zero-or-more, `adabasic.md:57-58`) | CU-084 accepted precedent (read: zero-USES fail-closed shell) |
| 60 `VALIDATOR Account` / 61 `SPENDING CONTEXT Ctx` | fixture `:5-6`; LD-A3 (name has no ABI effect) | ABA-04 |
| 1-55, 63-66 apostrophe comments | fixture `:9`; LD-A3 ("comments start with apostrophe or REM; the CABOL `*>` marker is rejected") | ABA-02/ABA-18 |
| 67 `REJECT "token custody cannot be verified"` | LD-A4 supplemental example `REJECT "refund is unavailable"` | ABA-06 |
| 68-69 `END VALIDATOR` / `END CONTRACT` | fixture `:14-15` | ABA-01 |

No `WITH`/`MATCH`/pre-lock builtins (ABA-19 clean — one surface throughout), no
pseudo-imports, no embedded UPLC, no cross-language syntax (no `*>`, `{…}`,
`%`, `//`). The route's rejection (`TARGET requires a dotted target name`)
demands the pre-lock spelling `TARGET Cardano.PlutusV3` (FC00 `port.abas:2`,
read) — the documented base-commit gap (HARNESS.md:45-66), evidence not defect.

## Class 3 — Idiomaticity (quality): PASS, no findings

- Naming per ABA-17: `CONTRACT FamilyTokenAccount` (Family + Unit "Token" + Phrase "Account", PascalCase), validator `Account` (one PascalCase role name), context `Ctx`, keywords UPPERCASE.
- Layout per ABA-18: apostrophe comments, one statement per line, four-space body indent.
- Rationale comment immediately precedes the `REJECT` statement it justifies (fixture `:9` / ABA-10 pattern); the message names the unverifiable leg, matching CU-017/CU-084 message style ("… cannot be verified").
- Skeleton is byte-shaped after the accepted CU-084 shell (both read; same CONTRACT/TARGET/VALIDATOR/SPENDING CONTEXT/comment/REJECT/END structure).

No non-idiomatic-but-legal constructs to rewrite.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md, LIMITATIONS.md, and the artifact comments
was audited against reality; none failed.

- SOURCE.md fields all verified: row CC-0152, repo, pin, path, sha256 (re-computed), license (pinned repo LICENSE is Apache-2.0), base commit, W2 category ("Token account / custody", `W2-selection.md:86`).
- Every source line citation in the artifact comments and LIMITATIONS checked against the pinned file: `:13-16` module doc, `:69-72` Account newtype, `:76-78` unit types, `:123-125` accountToken, `:127-129` validate, `:131-134` mkTypedValidatorParam, `:138-228` off-chain span, `:144-149`/`:151-167`/`:169-190` (`:187` destination)/`:192-203`/`:205-214`/`:216-228` endpoints, `:226` Currency.mintContract, `:230` makeLift, `:149` datum paid as `()`. All accurate.
- All five precedent citations read and confirmed real (CU-084, CU-094, CU-031, CU-148, CU-017 — see Checks run §6).
- Lane-uncertainty claims tested: the pascard sibling's fail-open divergence is real (its `:57` bare `accept`, "strictly weaker", read); the "parse route not run by this lane … rests with the controller" statement is consistent with VERIFICATION.md being dated at the wave gate (2026-09-26) and the artifact entering git in the 2026-09-26 wave-authoring commit `908fdbacc`.
- VERIFICATION.md data reproduced byte-for-byte by this reviewer (class 6).
- No overstated fidelity (the artifact claims the *opposite* of fidelity where the surface fails, and says so), no missing limitations (each deviation has an entry), no fake verification data.

## Class 5 — License/provenance (blocking): PASS

Header block (artifact `:1-12`) carries all A1 fields: `unit-id`, `corpus-row`
(CC-0152), `source-repo`, `source-commit`, `source-path`, `source-sha256`
(matches re-computed digest), `license` (Apache-2.0 — verified against the
pinned repo LICENSE), `purpose` (spending — matches source and SOURCE.md),
`base-commit` (campaign pin), `date`, `lane` (`w2-cu-0152-adabasic` — matches
the in-wave convention, cf. sibling CU-094's `w2-cu-0094-adabasic`),
`reviewer: queued` — correct for a first-round artifact (ABA-24(1); the ask's
own rule). SOURCE.md mirrors the fields.

Observation (non-blocking, no action required): the header `date: 2026-09-24`
predates SOURCE.md's `Translation date: 2026-09-26` and the wave commit
`908fdbacc` (2026-09-26). The same 2026-09-24 header date appears on the W2
sibling CU-094, so this reads as the wave's lane-authoring date vs the
controller's assembly/commit date, not a misstatement. A1 requires the field;
it is present and consistent within the wave.

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed = true

VERIFICATION.md records command (`dune exec adabasic -- parse <artifact>`,
executed via `_build/install/default/bin/adabasic`), exit `1`, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. This reviewer reproduced it
independently from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.abas:58:1: [ABAS-E2101] TARGET requires a dotted target name
exit: 1
```

A6 determination (rubric §5): (a) every locked-surface form the artifact uses
is fixture/authority-sanctioned (class 2 table); (b) the parse failure is
reproduced and logged here and in VERIFICATION.md, and is exactly the
documented base-commit pre-lock-route gap (HARNESS.md:45-66; the demanded
dotted spelling is the FC00 pre-lock form). → **a6_confirmed = true**; the row
may stand accepted-pending-route, re-verified at the wave integration gate.

---

## Verdict

**ACCEPT** — zero findings in all six classes. The artifact fails closed by the
binding ABA-22(b) ladder over a wholly inexpressible policy, discloses the
tightening and the net acceptance relation in both the header comments and
LIMITATIONS.md, keeps purpose (spending), and carries complete provenance.
The parse rejection is reproduced, logged, and stems solely from the
base-commit route speaking the pre-lock surface (a6_confirmed).
