# VERDICT: ACCEPT — CU-106-opshin-example-micropayments × karda (W2 round 1)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-22 per the dispatch's reviewer-identity block; session executed 2026-09-26 host time
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified to
  exist this session (`git cat-file -e` OK; `git log -1` shows commit date 2026-09-18)
- repo HEAD at review time: `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2
  authoring (T-19/T-12) — 120 artifacts across 24 units, …", 2026-09-26), branch
  `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.karda`
  sha256 `ff9271705e1c45a2b700ef23aafc650bbbc83f4c6bb98ef0ee8679d8a9573ccd` — verified by my own
  `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row
  (`artifact_sha256`, sha-pinned to the bytes I reviewed)
- recommended recording: **accepted-pending-route** (a6_confirmed = **true** — every locked-surface
  form the artifact uses is fixture/Phase-8/style-guide sanctioned (§2), and the parse failure is
  reproduced by me byte-identically and logged in VERIFICATION.md (§6))
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w2-r1/CU-106-opshin-example-micropayments-karda/`, created with `mkdir -p`).
  No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`), `src/`, `test/`, `Makefile`, `examples/`
  file, or locked-surface-migration file was created, modified, or staged; the artifact was not
  modified; no corpus code executed (corpus files read and hashed only); git used read-only
  (`log`, `cat-file`, `branch --show-current`); no builds run (the pre-existing
  `_build/install/default/bin/karda` binary was invoked for the prescribed parse gate only).
  Campaign ledgers were **read** only, to audit header↔ledger consistency per the W1/pilot
  precedent.

## 0. Verdict in one paragraph

The artifact is a correct, honest, fully sanctioned locked-surface translation of the OpShin
micropayment-channel validator's spending policy into the only posture this surface can bear:
reject-all. The Phase 8 authority's own adapter listing proves the load-bearing premise — the
`spendingValidator` combinator calls the policy as `userFunc[ctx`tx;typedDatum]` (LD-K3 adapter,
PHASE8-DESIGN-ACTIONS.html LD-K3 section, read this session): the policy receives the checked
TxInfo and the decoded datum and **no redeemer**. The source's entire decision core is
redeemer-driven (`ChannelAction = Micropayments | TearDown` dispatch at micropayments.py:85/108,
per-payment `MicropaymentAlice/MicropaymentBob` discrimination at :122/:130), so no conjunct of
either accept condition is reachable; the one redeemer-independent guard (either party's key hash
in `tx`signatories`, individually spellable per KRD-10/fixture:4) is correctly refused, because
enforcing it alone would admit source-rejected TearDown spends that pay a party nothing while
rejecting every source-accepted Micropayments spend (that path requires no signatory,
micropayments.py:108-173) — the artifact's own argument (artifact:48-53), independently
re-derived by me in §1. Reject-all (a constant `0b` policy lambda with the export registered) is
KRD-17(b) rung (b) and the exact accepted CU-017/CU-040 karda posture (both read in full this
session; both ACCEPTED with a6_confirmed true in pilot-r1 / w1-r1). Every owed source check is
enumerated in the policy comments (artifact:74-93) and again in the karda LIMITATIONS section
with claims I re-verified line-by-line against the pinned source. The net acceptance relation
(reject-all, strictly stronger) is stated in the header (artifact:55-57) and LIMITATIONS per
KRD-17's mandatory sentence. Every testable claim in SOURCE.md, LIMITATIONS.md and
VERIFICATION.md re-derived true this session, including the parse diagnostic (reproduced
byte-identically, and the route rejects the locked fixture itself with the identical diagnostic)
and both sha256 pins. A6 holds; the artifact should be recorded accepted-pending-route.

## 1. Fidelity (blocking) — PASS

Source of record read IN FULL this session (176 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/micropayments.py`,
sha256 `907fc4eaa2c6dddf2410822436b8d069106fa9253521dd06b191fe59a39983e3` — matches the dispatch,
the artifact header (`:6`), SOURCE.md (`:9`) and units.jsonl (`source_sha256`).

Policy inventory and its disposition:

| Source element | Where | Disposition in artifact |
|---|---|---|
| Datum `PaymentChannel{balance_alice, pubkeyhash_alice, balance_bob, pubkeyhash_bob, nonce}`, CONSTR_ID 0 | micropayments.py:14-21 | imported datum module `PaymentChannelV1` (artifact:70), referenced qualified `PaymentChannelV1.PaymentChannel` (artifact:100); field order/tag/types documented in the header contract (artifact:59-65) — tag 0 and field order verified against :16-21 |
| Redeemer `ChannelAction = Union[Micropayments, TearDown]` (CONSTR_ID 0/1); `Micropayments.payments: List[Micropayment]`; `MicropaymentAlice/Bob{amount,nonce,sig}` (CONSTR_ID 0/1) | :24-54, :65 | inexpressible — the combinator passes no redeemer (LD-K3 adapter `result:userFunc[ctx`tx;typedDatum]`; KRD-15(4) dispatch is pre-lock-only, KRD-15(6) redeemer inspection pre-lock-only); recorded artifact:29-31,66-68 and LIMITATIONS karda bullets 1,10 |
| `check_integrity(redeemer)` | :71 | boundary integrity work absorbed by the combinator's checked decodes (artifact:24-28); redeemer integrity moot — no redeemer reaches the policy |
| `assert isinstance(purpose, Spending)` | :73 | purpose preserved, never swapped: `PlutusV3.spendingValidator[…]` (artifact:99-102) states Spending at the call site (LD-K3; artifact:8,97-98) |
| `own_spent_utxo(inputs, purpose)` + `resolve_datum_unsafe(own_utxo, tx)` + `check_integrity(datum)` | :74-76 | combinator-owned boundary work — the adapter's `cast[SpendingScript;…]` (tag 1, arity 2, output reference) and `unwrapJust[spending`maybeDatum;datumType]` required-Just checked decode (LD-K3 adapter listing, read this session); stated artifact:24-28,97-98 |
| TearDown: `pkh_alice in signatories or pkh_bob in signatories` | :85-90 | the only redeemer-independent guard; each membership individually spellable (`(datum`beneficiary) in tx`signatories`, fixture:4, KRD-10) but **intentionally not enforced** — alone it admits source-rejected TearDown spends (signed, payout floors unmet) and rejects every source-accepted Micropayments spend (no signatory needed); artifact:33-35,48-53, LIMITATIONS bullet 7. Re-derived independently: correct (§0) |
| TearDown: per-output scan summing lovelace (`o.value.get(b"",{b"":0}).get(b"",0)`) by `payment_credential.credential_hash`; `amount_alice >= balance_alice_datum`, `amount_bob >= balance_bob_datum` | :91-106 | inexpressible — no output/value/address views on the locked surface (KRD-15(5)); owed policy stated artifact:76-79; recorded LIMITATIONS bullet 2. Source's stake-credential remark (:95) is commentary, not policy — correctly not translated |
| Micropayments fold: `payment.nonce > nonce` (replay guard), `payment.amount > 0`, running nonce update | :114-121 | inexpressible — needs redeemer contents; owed policy stated artifact:80-84 ("strictly increasing nonce, strictly positive amount"); recorded LIMITATIONS bullet 3 |
| Per-payment `verify_ed25519_signature(pubkeyhash_{alice,bob}, (str(amount)+str(nonce)).encode(), sig)`; balance updates (`alice -= amount; bob += amount` / reverse) | :122-137 | inexpressible — no crypto or decimal-string-formatting constructs on this surface (not in the KRD-15 sanctioned list; no `verifyEd25519` view is documented); owed policy stated artifact:38-41,82-84 ("ed25519 signature over the decimal message str(amount)+str(nonce) checked against the payer's datum key hash; Alice payments move the amount from Alice's balance to Bob's, Bob payments the reverse" — direction-faithful to :128-129/:136-137); recorded LIMITATIONS bullet 4 |
| `assert False, "Invalid type of micropayment!"` | :138-139 | unreachable payload-discrimination inside the reject-all posture; subsumed |
| Continuation: first output at the spent input's address (`own_tx_out_ref` lookup :141-148, `cont_tx_out` :149-151), per-token value non-decrease (:152-157), `SomeOutputDatum` inline-datum requirement (:158-161), `check_integrity(cont_datum_content)` (:165), exact `PaymentChannel(rolled balances, unchanged key hashes, final nonce)` equality (:167-173) | :141-173 | inexpressible — no continuation output/datum view, no value traversal (KRD-15(5)/(6)); owed policy stated artifact:41-45,85-88 ("first continuation output at the spent input's address must carry an inline datum and keep every token amount of the spent input value, and its datum must equal PaymentChannel(rolled balances, unchanged key hashes, final nonce) exactly" — verified faithful to :149-173); recorded LIMITATIONS bullets 5,6 |
| `else: assert False, "Wrong redeemer passed!"` | :174-176 | part of the inexpressible dispatch; the reject-all policy rejects every redeemer, subsuming this arm exactly (its obligation is rejection, which the artifact implements universally) |
| Implicit setup comment ("send a UTxO to the channel address with the correct datum & amounts") | :64 | off-chain setup; no validator leg — nothing to translate |

Policy-bearing literals: the source hard-codes **no** amounts, key hashes, or signers — every
party and balance is datum-carried (verified by full read). Nothing to alter; nothing invented
(no identity literal embedded — KRD-12 respected, the open-decision literal spelling never
guessed).

Fail-closed rung check (KRD-17): rung (b) is the correct rung and the artifact's justification is
sound — I re-derived it, not just read it: the policy is redeemer-blind (LD-K3 adapter), so its
decision cannot depend on which `ChannelAction` a spend carries; any additional spellable
condition C(tx, datum) that admits at least one transaction thereby admits that same transaction
carrying a redeemer whose source leg would reject it (a signed TearDown with unmet floors, or a
Micropayments spend with no valid continuation), because the spellable set contains none of the
floor/continuation/value conjuncts. Hence every non-empty redeemer-blind policy has acceptance
⊄ source acceptance; the empty policy (reject-all) is the unique sound posture. The artifact's
header argument (artifact:48-53) says exactly this in compressed form. The no-export alternative
(KRD-17) is sanctioned for the missing-combinator case (CU-084/CU-201 karda DO); here the
spending combinator and datum type are spellable and the accepted CU-017/CU-040 karda precedents
chose reject-all-with-export in this exact situation — precedent-consistent.

Net acceptance relation: stated twice — header artifact:55-57 ("strictly stronger - this artifact
rejects every transaction; it accepts nothing the source accepts and nothing it rejects") and
LIMITATIONS bullet 8 ("strictly stronger — the artifact rejects every transaction"). Accurate by
construction: the policy body is the constant `0b` (artifact:94), and `0b` rejects (LD-K3:
"Thus 0b rejects and 1b becomes the required V3 Unit success"). Empty acceptance set ⊆ source
acceptance set, strictly. The KRD-17-mandatory sentence is present. No silent simplification
found: every inexpressible check I inventoried appears in an artifact comment AND a LIMITATIONS
bullet.

## 2. Surface legality (blocking) — PASS

Full form inventory of the artifact (read in full; 105 lines) against sanction:

| Form | Artifact line | Sanction |
|---|---|---|
| `/` slash comments (12-key provenance header + prose) — every comment slash at line start or after whitespace | 1-68, 72, 74-93, 97-98, 104 | KRD-02; fixture:1,9,15; authority (LD-K3: "Canonical comments follow q slash-comment rules … A slash starts a comment at the beginning of a line or after whitespace", read this session); CU-017/CU-040 karda header shape identical |
| `imports:`PlutusV3`PaymentChannelV1;` (two-symbol import vector) | 70 | fixture:2 (`imports:`PlutusV3`VestingDatumV1;`); KRD-03(1), KRD-14; campaign `<SourceDatumName>V1` datum-module convention — accepted CU-017 `.karda:30` `EscrowDatumV1`, CU-040 `.karda:62` `VaultStateV1` (both read this session) |
| `channelLogic:{[tx;datum] … 0b };` — named pure policy lambda, two symbol params, Boolean atom result | 73-95 | fixture:3-7; KRD-03(2), KRD-04 (policy purity: no `cast`/`constrTag`/`unwrapJust` in artifact code — none present); KRD-07 ending atom; `0b` per KRD-12 and LD-K3 ("0b rejects"); reject-all lambda expressly permitted by KRD-17 ("reject-all as a policy lambda that never admits"); constant-`0b` body is the accepted CU-017 `.karda:57` / CU-040 `.karda:90` shape |
| `compiledValidator:PlutusV3.spendingValidator[ PaymentChannelV1.PaymentChannel; channelLogic ];` | 99-102 | fixture:10-13; KRD-03(3), KRD-14 qualified type reference (`VestingDatumV1.VestingDatum` pattern); purpose stated at call site (LD-K3) |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | 105 | fixture:16; KRD-05 (explicit, name-blind two-arg registration) |

Absent (checked by full read): no pre-lock forms (no `plutus: v3` preamble, no percent comments,
no `on Tag:` dispatch, no `ctx: ScriptContext` boundary shape, no `credential'`/`lovelace'`/
`where` masks, no `tx`mint`), no dossier/retired syntax (no `select`/`join`/`align`/`lookup[...]`/
`covers`/`0v`, no tables, no glyph/Unicode syntax — KRD-13), no identity literals (KRD-12), no
dot-path field reads and no guessed keys (KRD-06 — the policy body reads no keys at all), no
invented syntax, no pseudo-imports, no embedded UPLC, no cross-language leakage (no COBOL/BASIC/
Pascal/Prolog vocabulary anywhere). KRD-01 single-layer discipline holds: the artifact states its
layer in the header ("translated onto the locked Karda surface", artifact:15) and never mixes.

The one form class the pre-lock route rejects — the locked surface as a whole (route halts at
line 1, column 1) — is the fixture's own spelling layer: the route rejects the locked fixture
with the byte-identical diagnostic (reproduced, §6). Per the ask and rubric §5, A3 is judged by
sanction, not by route acceptance.

## 3. Idiomaticity (quality) — PASS

- KRD-01/KRD-03 skeleton: comment → `imports:` → named policy lambda → combinator → export,
  exactly the fixture's four locked parts in the fixture's order and layout (fixture:1-16).
- KRD-11 naming: `channelLogic` lowerCamelCase (the `claimLogic`/`escrowLogic`/`vaultLogic`
  idiom), `compiledValidator` — fixture:3,10.
- KRD-02 comments: one `/` per line; the owed-policy comment block inside the lambda
  (artifact:74-93) follows the accepted CU-017 `.karda:33-56` / CU-040 `.karda:66-89`
  fail-closed idiom — each leg names the source location (`examples/smart_contracts/
  micropayments.py:85-176`), the owed checks, and the missing capabilities, ending "Fail closed."
- KRD-17 record discipline: the header states the mapping, the rung, the precedent
  ("KRD-17(b); the CU-017/CU-040 karda posture", artifact:54-55), and the mandatory net-relation
  sentence (artifact:55-57).
- Datum-module contract documented in the header (artifact:58-68) in the EscrowDatumV1/VaultStateV1
  pattern — constructor tag, ordered fields, types, and the recorded gap for the unrepresentable
  source union types ("no constrType or other surface spelling - recorded as a gap",
  artifact:66-68; KRD-14's constrType builds single-tag nominal types).
- Layout: two-space lambda-body indent, blank-line separation of the four parts — matches the
  fixture and the accepted precedents.

No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every claim I could test, tested (bias control honored: no translator self-report was requested
or reconstructed; SOURCE.md/LIMITATIONS.md were audited against reality, credited as nothing):

- SOURCE.md row metadata (CC-0106, OpShin/opshin @ 87081774…, examples/smart_contracts/
  micropayments.py, sha256 907fc4ea…, MIT, "Micropayment channel / repeated payment", W2) —
  matches units.jsonl CC-0106 row (read this session: `license MIT`, `wave W2`,
  `source_sha256 907fc4ea…`) and W2-selection.md:13,79 (row 14, MIT, same repo/path). Source
  sha256 re-derived by me (§7 check 2). The karda section lists the correct artifact path and
  purpose (SOURCE.md:35-39).
- LIMITATIONS karda section — all eleven bullets verified against the source and authorities this
  session: bullet 1 (no redeemer to the policy — LD-K3 adapter listing `userFunc[ctx`tx;
  typedDatum]`, verified in the authority text; KRD-15(4) citation accurate for dispatch) true;
  bullet 2 (TearDown payout legs need output/value/address views — :91-106 vs KRD-15(5)) true;
  bullet 3 (per-payment nonce/amount/balance legs need redeemer contents — :114-137) true;
  bullet 4 (ed25519 over decimal str(amount)+str(nonce); no crypto or string-formatting
  constructs — :123-135 vs the KRD-15 sanctioned list) true; bullet 5 (continuation output,
  inline-datum, exact equality — :141-173 vs KRD-15(5)/(6)) true; bullet 6 (token-by-token value
  conservation — :152-157) true; bullet 7 (signer guard intentionally not enforced; would admit
  source-rejected TearDowns and reject all source-accepted Micropayments — :85-90 has the OR,
  :108-173 has no signatory requirement) re-derived true; bullet 8 (net relation strictly
  stronger) true by construction (`0b` body, artifact:94); bullet 9 (PaymentChannelV1 documented,
  not written by the lane; product datum library dependency) true — no `PaymentChannelV1` file or
  symbol exists anywhere in the repo outside this unit (grep this session), same posture as the
  fixture's own `VestingDatumV1` and accepted CU-017/CU-040 imports; bullet 10 (source redeemer
  unions have no constrType spelling — recorded gap) true: `constrType` takes one explicit tag
  (authority: "Constructor tag 0 and field order are explicit"), a two-constructor union has no
  single-tag spelling; bullet 11 (route not run, forbidden; karda.md:239-252 citation) — that
  style-guide range is exactly the Verification note recording the route's rejection of the
  locked fixture with the same diagnostic; line-accurate, and I reproduced the behavior (§6).
- Lane uncertainties (LIMITATIONS:71): "PaymentChannelV1 is not a file I read or wrote … following
  CU-040's VaultStateV1 precedent" — verified (CU-040 `.karda:62` imports `VaultStateV1`, no such
  module file exists at the base commit; accepted w1-r1). "the base-commit route rejects locked
  forms regardless" — reproduced by me against the locked fixture (§6).
- VERIFICATION.md karda entry (exit 1, parse-rejected-route-prelock, diagnostic `karda syntax
  line 1, column 1-line 1, column 1: unexpected character`) — reproduced byte-identically by me
  (§6). No fake verification data.
- No overstated fidelity: the artifact claims reject-all and delivers reject-all (`0b`,
  artifact:94); nothing is claimed verified that was not; no missing limitation detected (every
  inexpressible source check I inventoried appears in an artifact comment and a LIMITATIONS
  bullet).
- Header date `2026-09-24` (artifact:10) vs SOURCE.md "Translation date: 2026-09-26" vs
  VERIFICATION.md/coverage.jsonl gate date 2026-09-26: the header date is the W2 work-order pin —
  my own census this session shows all 24 W2 `.karda` headers read `2026-09-24`; the two dates
  record different events (ask pin vs execution). No discrepancy.

Observation (non-blocking, no action on this artifact): the datum-contract parenthetical "the
source stores bytes but uses each only as a PubKeyHash" (artifact:62-63) understates the source's
usage — the pubkeyhash fields also serve as ed25519 verification keys in the batch path
(`verify_ed25519_signature(pubkeyhash_alice, …)` micropayments.py:123-125 and
`(pubkeyhash_bob, …)` :131-133), a dual use this unit's cabol and cardalog siblings recorded
explicitly. It is non-blocking here because: (i) the same artifact records the signature use of
the datum key hashes twice (artifact:38-40, 81-84) and LIMITATIONS bullet 4 records the ed25519
gap, so the substantive fact is on the record; (ii) the datum module is controller-owned and
unwritten — the header text is documentation of an implementation contract, not a verification
claim about this artifact; (iii) the clause is acceptance-neutral: the policy rejects everything
regardless of datum typing, so the net relation is untouched; (iv) the identical clause pattern
("the source stores ByteStrings but uses each only as a PubKeyHash") appears in the ACCEPTED
CU-040 `.karda:54-55` (where it is accurate). Flag for datum-library authoring time: if
`PaymentChannelV1` is ever written with strict 28-byte `PubKeyHash` fields, channel datums
carrying 32-byte ed25519 keys (the only kind under which the source's Micropayments leg can
accept) would fail the typed decode — the module author should pick the field type with the
source's dual use in view.

## 5. License/provenance (blocking) — PASS

Header block (artifact:1-12) carries all checklist-A1 fields: `unit-id:
CU-106-opshin-example-micropayments`, `corpus-row: CC-0106`, `source-repo: OpShin/opshin`,
`source-commit: 870817746fecf13ac7d0bdea99ff3f35702c38ae`, `source-path:
examples/smart_contracts/micropayments.py`, `source-sha256: 907fc4ea…` (verified == actual file
bytes), `license: MIT`, `purpose: spending`, `base-commit: 2c2700dcc…` (verified to exist),
`date: 2026-09-24` (W2 pin, uniform across all 24 W2 karda headers per my census), `lane:
w2-cu-0106-karda`, `reviewer: queued`. SOURCE.md carries the same data plus the per-language
artifact list.

- License hygiene: corpus license file at `repositories/OpShin/opshin/870817746fec/LICENSE.txt`
  reads the MIT text ("Permission is hereby granted, free of charge…", head -5 this session);
  SPDX id matches the catalogue row (units.jsonl `license: MIT`). No GPL/AGPL issue.
- `reviewer: queued` is correct — this artifact has not been through any earlier review round
  (this is W2 round 1; KRD-19(1): lanes write `queued`, the controller fills it only after
  ACCEPT; my census of all 58 campaign `.karda` headers shows 20 bare `queued` + 38 parenthetical
  variants, all carrying the `queued` token — never a self-filled reviewer id).
- Observation (non-blocking, no action): header lane token `w2-cu-0106-karda` (4-digit pad) vs
  coverage.jsonl `"lane": "w2-cu-106-karda"` (unpadded). My census: the padded header form is
  uniform across the campaign — accepted pilot headers `pilot-cu-0112-karda`, accepted W1 headers
  `w1-cu-0111-karda`, and all 24 W2 `.karda` headers padded. Cosmetic, precedented on accepted
  artifacts, owned by integration normalization — not an artifact defect.

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

VERIFICATION.md karda entry records: command `dune exec karda -- check <artifact>` (executed via
`_build/install/default/bin/karda`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Reproduced by me this session, exactly the ask's prescribed command, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

Byte-identical to VERIFICATION.md (same diagnostic text, same exit 1) and to the coverage.jsonl
row (`parse_exit: 1`, `diagnostic: "karda syntax line 1, column 1-line 1, column 1: unexpected
character"`, `parse_state: parse-rejected-route-prelock`).

Cross-check (same route against the locked fixture itself):

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

The route rejects the normative fixture with the identical diagnostic — confirming the artifact's
rejection stems from the fixture-sanctioned locked spelling layer, exactly the A6/rubric-§5
situation (karda.md:241-248: "the route still speaks the pre-lock surface and rejects the locked
fixture", verified line-accurate this session).

A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned (§2
inventory: every form is fixture-attested verbatim-shape — comment/imports/lambda-with-`0b`/
combinator/export — plus LD-K3 for the combinator semantics and KRD-17 for the reject-all
posture); (b) the parse failure is reproduced and logged. The route halts at line 1, so no form
past the first byte was exercised by the route; sanction stands on the §2 authority audit, per
the ask's "judge A3 by sanction, not by route acceptance" law. **a6_confirmed = true.**

## 7. Checks run (every command, this session)

1. `shasum -a 256 <artifact>` → `ff9271705e1c45a2b700ef23aafc650bbbc83f4c6bb98ef0ee8679d8a9573ccd`
   — matches dispatch value and coverage.jsonl `artifact_sha256`. PASS.
2. `shasum -a 256 <corpus …/examples/smart_contracts/micropayments.py>` →
   `907fc4eaa2c6dddf2410822436b8d069106fa9253521dd06b191fe59a39983e3` — matches dispatch,
   header:6, SOURCE.md:9, units.jsonl. PASS.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` →
   `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` — matches the style
   guide's pinned fixture sha (karda.md:5-6). PASS.
4. `_build/install/default/bin/karda check <artifact>` (from repo root) → exit 1, diagnostic
   `karda syntax line 1, column 1-line 1, column 1: unexpected character` — byte-identical to
   VERIFICATION.md. PASS (the ask's named check, run at the named scale).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic — fixture rejected identically. PASS (A6 cross-check).
6. `git cat-file -e 2c2700dcc…` OK; `git log -1` on base (2026-09-18) and HEAD (`908fdbacc…`,
   2026-09-26); `git branch --show-current` → `integration/corpus-idiomatic-translation-20260917`.
   PASS.
7. Read in full: artifact (105 lines); corpus source `micropayments.py` (176 lines); unit
   companions SOURCE.md / LIMITATIONS.md / VERIFICATION.md; style authority `sections/karda.md`
   (all KRD-01..KRD-19); the locked fixture; REVIEW-RUBRIC.md; precedent artifacts CU-017
   `.karda` and CU-040 `.karda` (both in full); precedent dossier verdict headers
   (pilot-r1/CU-017-karda ACCEPT a6 true; w1-r1/CU-040-karda ACCEPT a6 true); sibling dossier
   w2-r1/CU-106-adabasic REVIEW.md + SHA256SUMS (dossier-format convention).
8. Read/extracted for authority audits (all read-only): Phase 8 authority LD-K1/LD-K2/LD-K3
   sections (html→text extraction; LD-K3 adapter listing `spendingValidatorApply` —
   `result:userFunc[ctx`tx;typedDatum]` proves the no-redeemer premise; `0b`/`1b` semantics;
   `constrType` single-tag contract; slash-comment rules); W2-selection.md:13,79 (CU-106 row);
   units.jsonl CC-0106 row; coverage.jsonl CU-106 karda row (lane, state
   `mechanical-gate-passed`, artifact_sha256/diagnostic/exit all match); corpus `LICENSE.txt`
   head (MIT text); FC example directory listing (FC00–FC07 present; no FC form is load-bearing
   for this artifact — every form it uses is fixture-attested).
9. Censuses (grep, read-only): `PaymentChannelV1` anywhere in the repo (no hits outside this
   unit — module unwritten, as claimed); `EscrowDatumV1`/`VaultStateV1` in `src/`/`test/`/
   `examples/` (only campaign artifact/LIMITATIONS mentions — datum-library convention is
   campaign-wide, not this lane's invention); `/ date:` across all campaign `.karda` headers
   (24 × 2026-09-24 for W2); `/ lane:` across W2 `.karda` headers (all 4-digit padded);
   `/ reviewer:` across all 58 `.karda` headers (all carry the `queued` token; none self-filled).

## 8. What I did NOT check

- No builds: `dune build`/`make` forbidden by the ask and not run; the check binary was
  pre-existing (`_build/install/default/bin/karda`). If that binary were stale relative to the
  base commit, the reproduced diagnostic could in principle differ from a fresh base-commit
  build — I did not test that; the diagnostic matches VERIFICATION.md, the coverage.jsonl row,
  the fixture cross-check, and the style guide's recorded base-pin behavior (karda.md:241-248).
- Corpus code never executed (read + hashed only), per law.
- The sibling artifacts of this unit (`.abas`/`.cabol`/`.clog`/`.pascard`) were not reviewed —
  one artifact per ask (their LIMITATIONS sections were read only for cross-lane consistency
  audits of shared unit facts, never credited as proof).
- The route's behavior past the first diagnostic is untested (the pre-lock parser halts at line
  1, column 1 on locked-surface input); all forms stand on the §2 authority audit, not on route
  acceptance.
- The locked-fixture drift gate was not re-run; I re-verified the fixture sha256 directly
  instead (check 3, matches the style-guide pin).
- `PaymentChannelV1` does not resolve at the base commit (no datum-library product exists — same
  posture as the fixture's own `VestingDatumV1` and accepted CU-017/CU-040); I did not verify any
  datum-library product because none is claimed to exist. The module's field types are the
  controller-owned contract documented in the header; §4's observation applies at authoring time.
- Reviewer-model pinning is asserted by my dispatch identity (moonshot-kimi/k3); I cannot
  independently verify the host's routing from inside the review.

## 9. Findings summary

No blocking findings in any of the six classes. Two non-blocking observations: (§4) the
datum-contract parenthetical "uses each only as a PubKeyHash" (artifact:62-63) understates the
source's dual use of the pubkeyhash fields as ed25519 verification keys (micropayments.py:123-125,
131-133) — substantive use recorded elsewhere in the same artifact and LIMITATIONS,
acceptance-neutral under reject-all, datum module controller-owned and unwritten, identical
clause pattern present in accepted CU-040 `.karda:54-55`; flagged for datum-library authoring
time. (§5) header lane token `w2-cu-0106-karda` vs coverage.jsonl `w2-cu-106-karda` zero-padding
difference — precedented by accepted pilot/W1 artifacts and uniform across all 24 W2 headers,
cosmetic, owned by integration normalization.

Verdict: **ACCEPT** — record **accepted-pending-route** (a6_confirmed = true).
