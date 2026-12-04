# PasCard idiomatic style guide (corpus-idiomatic campaign)

Task: campaign plan T-06 (`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` §10 T-06).
Rules are numbered **PAS-nn** so work orders and reviews can cite them.

**Evidence registers.** Two sanctioned source registers exist; never mix forms from
outside them:

1. **Locked register** — `test/family/locked_fc01/family_vesting_claim.pascard`
   (sha256 `3a8ae2ce…`, plan §5), the primary style exemplar. Sanctioned by the
   locked fixture + Phase 8 authority, but **rejected by today's route** (see
   parse-gate note).
2. **Route register** — the 12 canonical examples
   `examples/family/contracts/FC00-always-accept … FC07-gift-simple/pascard/*.pascard`
   (FC00 port; FC01 port/claim/refund; FC02 port; FC03 port; FC04 port; FC05
   vault/claim/cancel; FC06 port; FC07 port). These parse on today's route.

`lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md` is design authority
for *intent*, but its §5–§13 surface (`unit … interface … implementation`,
`validator … on …`, `data variant`, `otherwise reject`, loops, functions) appears
in **no** fixture or example (grep-verified 2026-09-22) — it is a capability-gap
list, not syntax (PAS-15).

**Golden law** (plan §3, checklist A3/A7): if a construct is not in one of the
two registers above, the translation records it as a capability gap in
`LIMITATIONS.md` and translates the expressible subset. **Never invent syntax,
never import another family language's forms.**

---

## PAS-01 — File shell: one `program` per file, fixed clause order

**DO** — the whole file is a `program … params … begin … accept end.` shell.
Minimal (route register), `examples/family/contracts/FC00-always-accept/pascard/port.pascard:1-5`:

```pascard
program FamilyAlwaysAccept;
params Context
begin
  accept
end.
```

Locked register adds the `uses` / `plutus v3` / typed-`params` header,
`test/family/locked_fc01/family_vesting_claim.pascard:1-4`:

```pascard
program FamilyVestingClaim;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
```

**DON'T** — module scaffolding that exists in no fixture/example: `unit
Examples.Vesting; target Cardano.PlutusV3; interface … implementation … end.`
(dossier §5 only). Foreign entry points (`validator spend(datum, redeemer, ctx)
{ … }` Aiken-style, `spend :: Datum -> Redeemer -> ScriptContext -> Bool`
PlutusTx-style) are forbidden. Never put two `program` blocks in one file; split
validators into role-named sibling files exactly as FC01 (`port/claim/refund`)
and FC05 (`vault/claim/cancel`) do.

## PAS-02 — Provenance header block comment

**DO** — a leading `(** … *)` block comment naming the contract, the artifact
strategy, and the datum ABI, as in
`examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard:1-4`:

```pascard
(** Family FC06 HTLC: one artifact, Constr Claim(preimage)/Refund redeemer
    dispatch, operands from Spending Just-datum
    [Constr 0 [seller, buyer, hashlock, deadline]]. Refund requires
    validity lower strictly after the datum deadline. *)
```

Campaign artifacts must carry the plan §8-A1 fields (unit id, corpus row, repo +
pinned commit + path, source sha256, license, purpose, campaign base commit,
translation date, author lane, reviewer id) in this same `(** … *)` form.

**DON'T** — foreign comment forms (`--`, `#`, `///`, Javadoc `/** … */`), and
don't omit the header because FC00–FC04/FC07 have none: those examples predate
the campaign header convention; FC05/FC06 set the form.

## PAS-03 — `plutus v3` and `purpose` clauses

**DO** — declare the era and purpose when the fixture does:
`plutus v3;` (`test/family/locked_fc01/family_vesting_claim.pascard:3`),
`purpose minting`
(`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:3`),
`purpose spending`
(`examples/family/contracts/FC07-gift-simple/pascard/port.pascard:3`). State the
purpose in the provenance header too (checklist A9).

**DON'T** — `target Cardano.PlutusV3;` (dossier-only, no example), compiler
pragmas, or changing the source purpose: a Spending validator stays
`spending`, a Minting policy stays `minting`. Purposes other than
`spending`/`minting` are unexercised — see PAS-15(13).

## PAS-04 — Type declarations: records, action enums, bounded sets

**DO** — datum records (`examples/family/contracts/FC01-vesting/pascard/claim.pascard:3-6`):

```pascard
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
```

redeemer action enums (`examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard:13`,
`FC06-htlc-hashlock/pascard/port.pascard:14` — `type HashlockAction = (Claim, Refund);`),
and bounded signer sets (`examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard:3`):

```pascard
type AuthorizerSet = set of PaymentKeyHash max 3;
```

**DON'T** — dossier-only type forms: `data record` / `data variant` with
constructor payloads (dossier §8.4–8.5), subranges `1..16`, `list of T max N`,
`Option` types, generics. Field types in evidence are `PaymentKeyHash` and
`Integer` only; do not introduce `PosixTime` (PAS-15(10)).

## PAS-05 — Datum and script-context access

**DO**, locked register — bind the context and datum explicitly through a `var`
section and `as` downcasts, `test/family/locked_fc01/family_vesting_claim.pascard:6-15`:

```pascard
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
```

**DO**, route register — read the implicit single datum
(`examples/family/contracts/FC01-vesting/pascard/claim.pascard:8`:
`require Context.Tx.SignedBy(Datum.beneficiary);`) or the typed-context datum
(`examples/family/contracts/FC07-gift-simple/pascard/port.pascard:5,8`:
`params Context: ScriptContext of GiftDatum` …
`require Context.Tx.SignedBy(Context.Datum.beneficiary);`).

**DON'T** — destructuring or snake_case plumbing: Aiken
`expect VestingDatum { beneficiary, .. } = datum`, Haskell `txInfoSignatories`,
`ctx.datum.content`. Never invent `uses` module names: the only sanctioned
modules are the fixture's `PlutusV3, VestingDatumV1`
(locked fixture:2) — the dossier's `Cardano.Contexts, Cardano.Time` names
(dossier §5) appear nowhere else and are not sanctioned.

## PAS-06 — Redeemer dispatch: exhaustive `case` with bare labels

**DO** — one `case` over `Context.Redeemer`, one branch per action, labels bare
constructors, `begin … end` per branch,
`examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard:15-26`:

```pascard
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(Datum.beneficiary);
    require Context.Validity.StartsAtOrAfter(Datum.deadline);
    require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(Datum.custodian);
    accept
  end
  end
```

Punctuation is exactly: every non-final branch closes `end;`, the final branch
closes bare `end`, the `case` closes with a bare `end`, then the program's
`end.`. Dispatch on an enum declared per PAS-04 (FC05:13, FC06:14).

**DON'T** — Aiken `when Reducer is { Claim -> … }`, `match`/`switch` keywords,
`if Context.Redeemer = Claim then` equality dispatch, a default/`otherwise`
branch (no example has one), or a non-exhaustive case (every example covers all
declared actions).

## PAS-07 — Control flow: `require` guards, final bare `accept`

**DO** — policy = a sequence of `require` guards, one condition per line, each
ending `;`, followed by a final bare `accept` with **no** semicolon
(`examples/family/contracts/FC01-vesting/pascard/claim.pascard:8-10`):

```pascard
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
```

The locked fixture's parenthesized form `require(…);` (fixture:17-18) is the
locked-register equivalent; pick the file's register and stay consistent.

**DON'T** — `reject(<code>, '<msg>')` anywhere: grep-verified, `reject` appears
in **no** PasCard fixture or example (dossier §10.5 only; a failed `require`
aborts). No `if/then/else` (dossier §10.2 only — if a translation seems to need
it, record PAS-15(5)), no loops (PAS-15(6)), no compound conditions
`require a and b` (no `and`/`or` in any fixture/example — split into two
`require` lines), no C-style `{ }` blocks or early returns.

## PAS-08 — Signer checks

**DO** — `SignedBy` against a datum field or a typed hex `const`.
Locked register, `test/family/locked_fc01/family_vesting_claim.pascard:17`:

```pascard
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
```

Route register, `examples/family/contracts/FC01-vesting/pascard/claim.pascard:8`
and FC02:3,5 / FC01-refund:3 for the const form:

```pascard
const owner: PaymentKeyHash = "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898";
```
```pascard
  require Context.Tx.SignedBy(owner);
```

**DON'T** — foreign signer plumbing: `ctx.tx.signatories.includes(hash)`,
`checkSignature(pk, sig)`, a singular invented `Context.Tx.Signer`. Also do not
imitate the FC05 stage-0 residual files
(`FC05-vault-claim-cancel/pascard/claim.pascard:4`, `cancel.pascard:4`), which
use free identifiers (`ben`, `cust`) declared nowhere — corpus artifacts name
every signer via a datum field or a declared `const`.

## PAS-09 — Multisig thresholds: sets + `CountUnique`

**DO** — the FC03 idiom,
`examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard:3-6`:

```pascard
type AuthorizerSet = set of PaymentKeyHash max 3;
const Authorizers: AuthorizerSet = set("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3", "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15", "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb");
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
```

The `max N` bound and the `bounded 8 in` window are part of the form — keep
them, sized from the source contract.

**DON'T** — manual signer counting (`for` loops don't exist, PAS-15(6)),
`authorizers.length >= n` style, a `set(…)` literal without a declared
`set of … max N` type, or threshold logic that counts duplicates.

## PAS-10 — Deadlines and validity intervals

**DO** — deadlines are `Integer` datum fields (PAS-04) compared against
validity-interval endpoints: lower-bound claim,
`test/family/locked_fc01/family_vesting_claim.pascard:18`:

```pascard
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
```

route-register equivalents, FC01-claim:9 / FC05:18 `StartsAtOrAfter`, and
**strict** refund, `examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard:23`:

```pascard
    require Context.Validity.StartsAfter(Datum.deadline);
```

Preserve the source's strictness exactly (`StartsAtOrAfter` vs `StartsAfter`);
FC06's header comment records the strict-refund intent — do the same in
provenance when the distinction matters.

**DON'T** — a fictitious current clock (`now()`, `currentTime`, invented
`Context.Time`; dossier design goal 4: intervals, never a clock), `PosixTime`
fields (PAS-15(10)), or interval arithmetic (`deadline + grace` — no arithmetic
operator appears in any fixture/example).

## PAS-11 — Minting policies

**DO** — the FC04 idiom,
`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:5-6`:

```pascard
  require Context.Tx.AuthoritySpent("1111111111111111111111111111111111111111111111111111111111111111", 0);
  require Context.Tx.MintsExactlyOne();
```

`AuthoritySpent` takes the full 64-hex policy/credential literal and the output
index from the source; the one-shot guard is `MintsExactlyOne()`.

**DON'T** — dossier §15's unexercised forms `Context.OwnPolicyId`,
`Value.Singleton(AssetId(…), 1)`, `Context.Tx.Mint = Expected` value
construction/comparison, or invented helpers (`MintsToken(…)`,
`mint_quantity(…)`).

## PAS-12 — Continuing-output payment checks

**DO** — `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard:19`:

```pascard
    require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);
```

Recipient and minimum come from the datum; `AtLeast` semantics exactly as the
source states (do not silently tighten to exact-equality).

**DON'T** — manual output scans (`for Output in Context.Tx.Outputs`, dossier
§10.6 — PAS-15(6)), Aiken `get_own_output`/`output_datum`, or invented
`ValuePaidToExactly`.

## PAS-13 — Redeemer predicates and hash preimages

**DO** — redeemer payload predicates are method checks on `Context.Redeemer`:
HTLC preimage via SHA-256,
`examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard:18`:

```pascard
    require Context.Redeemer.Sha256(Datum.hashlock);
```

message payload, `examples/family/contracts/FC02-hello-owner/pascard/port.pascard:5`:

```pascard
  require Context.Redeemer.Message("Hello, World!");
```

**DON'T** — other hash families (`sha3_256`, `blake2b…` — none evidenced), or
constructor payload binding (`Claim: begin … Redeemer.preimage … end`): the
redeemer carries operands only through these predicate checks, per FC06's
header ("operands from Spending Just-datum").

## PAS-14 — Naming and literals

**DO** — the corpus conventions, all 12 examples + fixture: PascalCase program
names (`FamilyVestingClaim`, `VaultClaimCancelV2`); PascalCase type names
(`VestingDatum`, `AuthorizerSet`, `RecoveryAction`); lowercase record fields
(`beneficiary`, `custodian`, `deadline`, `minimum` — also the fixture's
`ClaimDatum.beneficiary`); lowercase typed scalar consts (`owner`, `cust` —
FC02:3, FC01-refund:3; note FC03's `Authorizers` is the PascalCase outlier, do
not copy it); PascalCase `var` bindings (fixture:7-8); lowercase keywords
throughout (`begin`, never `BEGIN`); role-named files (`port`, `claim`,
`refund`, `vault`, `cancel`). For corpus units, derive the program name from
the unit slug in PascalCase; the work order may pin it exactly.

**DON'T** — snake_case or kebab-case identifiers (`family_vesting_claim`),
Hungarian prefixes, `0x`-prefixed or bech32 hash literals (hashes are bare
lowercase hex strings: 56-hex key hashes FC02:3, 64-hex policy ids FC04:5),
untyped `const` declarations.

## PAS-15 — Locked-surface capability gaps: never write, always record

The following are described in dossier 07 but appear in **no** locked fixture
and **no** FC00–FC07 PasCard example (grep-verified 2026-09-22 against all 12
examples + the fixture). A translation that seems to need one records it in
`LIMITATIONS.md` as a capability gap (plan §3, A2/A10) and translates the
expressible subset — it never invents syntax:

1. `unit` / `target Cardano.PlutusV3;` / `interface` / `implementation` module scaffolding (dossier §5);
2. `validator <Name> on <Purpose>(…)` declarations (dossier §12);
3. `data record` / `data variant` with constructor payloads (dossier §8.4–8.5);
4. `require … otherwise reject(<code>, '<msg>')` and any `reject(…)` statement (dossier §10.4–10.5);
5. `if … then … else` (dossier §10.2);
6. `for … bounded by N do` / `while` loops and collection iteration (dossier §10.6);
7. `function` / `procedure` declarations, `return`, recursion (dossier §11);
8. `Option`/`Some`/`None` and `FindOutput`-style partial lookups (dossier §9.3);
9. subrange types `1..16` and `list of T max N` (dossier §8.6–8.7 — but `set of T max N` **is** evidenced, FC03:3);
10. `PosixTime` and the other nominal ledger field types (dossier §8.3) — evidenced field types are `PaymentKeyHash` and `Integer` only;
11. infix arithmetic/boolean operators `+ - * div mod and or xor not in` (dossier §9.1) — only comparison `>=` is evidenced (FC03:6);
12. `Value` operations (`covers`, `Value.Zero`, `Value.Singleton`) (dossier §9.1, §11.1);
13. purposes other than `spending`/`minting` — `certifying`, `rewarding`, `voting`, `proposing` are unexercised (dossier §12.3);
14. procedures-as-effects and any I/O — forbidden by dossier §11.2 outright.

When a gap is hit, say in `LIMITATIONS.md` which numbered item above (or which
new one) blocked fidelity, and what the translated subset covers instead.

---

## Parse-gate note (plan §8 A5/A6)

Mechanical gate: `dune exec pascard -- parse <file>` (HARNESS.md). At the
campaign base the route **rejects the locked fixture itself**
(`family_vesting_claim.pascard:2:5`, `[PASC-E2001]`, HARNESS.md baseline
evidence), so locked-register artifacts are expected to fail today's parse and
may be `accepted-pending-route` only with the reproduced diagnostic logged and
senior-review confirmation (A6) — never weaken the artifact to satisfy a
pre-lock route. Route-register artifacts (PAS-01 minimal shell + FC00–FC07
forms) are expected to parse.

---

## v1.1 additions (2026-09-23, post-pilot)

Added after the Stage 1 pilot and the T-17 whole-pilot review
(`reviews/pilot-t17/REVIEW.md`, verdict REVISE, all five blocking findings
applied). The round-1 systematic pascard failure was shell hybridization
(8 of 9 pascard REVISEs — T-16 retrospective, STATUS W1-prep item 1), which
PAS-17 now pins shut. Numbering continues PAS-01..PAS-15.

### PAS-16 — Pinned helper mappings (per helper, not per language)

The boundary reading of a source time-fence helper is pinned BY THE HELPER,
never re-judged per cell or per language: this surface can spell both readings
(`StartsAfter` vs `StartsAtOrAfter`), so the source helper decides. Ground
(T-17 F-1/F-2 and the thread-(a) adjudication, `reviews/pilot-t17/REVIEW.md`
§2 and §4a):

- vodka/cocktail `valid_after(t)` (sidan-lab/vodka **0.1.23**, the templates'
  aiken.lock pin) is **STRICT** on the effective lower bound F (closed `b`→`b`,
  open `b`→`b+1` ms): closed arm `b > t`, open arm `b >= t` ⇔ `b+1 > t`,
  non-finite → False — every finite arm reduces to `F > t`. Spell it
  **`StartsAfter`**. DO (CU-005 `.pascard:55`, r1 ACCEPT; CU-041 `.pascard:52`):
  `require Context.Validity.StartsAfter(Datum.lockUntil);` DON'T:
  `StartsAtOrAfter` for this helper — one tick fail-open on the closed-bound
  class wallets emit. `valid_before(t)` is the mirror image on the effective
  upper bound: `< t`.
- opshin `contains(make_from(d), r)` is **INCLUSIVE** — the whole validity
  range at or after `d`, `F >= d`. Spell the `>=` family: **`StartsAtOrAfter`**
  (CU-112 `.pascard:12`, r1 ACCEPT). Preserve the helper difference: the same
  datum deadline takes `StartsAfter` under vodka and `StartsAtOrAfter` under
  opshin.

Ground each mapping in the artifact's records with one citation: the pilot
review dossier (F-1/F-2), the CU-005 precedents, and the pinned corpus's own
off-chain drivers, which state the strict requirement in terms
(`vesting/offchain/meshjs/vesting.ts:217,219` "invalidBefore strictly after
lockShortSlot", `lockShortSlot + 1`;
`vesting/offchain/pycardano/vesting.py:452,474` "validity_start must be
strictly after lock_until_slot (valid_after check)").

### PAS-17 — Sanctioned file shells (exactly these four, no hybrids)

The pilot's accepted set carries exactly four shell arrangements. Pick ONE for
the whole file and keep its clause order exact; the pilot's round-1 systematic
failure (8 of 9 pascard REVISEs) was splicing shells. The pre-lock route's
`has_plutus` routing (`src/pascard/product_compile.ml:503,542`) sends any file
carrying an era clause down the FC07-shaped path, so a hybrid is unparseable.

1. **Clauseless route register** — `program N;` / `params Context` / optional
   `type … record … end;` and `type A = (…);` declarations / `begin … end.`;
   NO era clause, NO `purpose` clause — the purpose lives only in the
   provenance header (`purpose: spending`). DO (CU-005 `.pascard:37-46`;
   CU-017 `.pascard:33-42`): `program CardanoFoundationTemplateAuction;` /
   `params Context` / `type AuctionDatum record … end;` /
   `type AuctionAction = (Bid, Withdraw, Settle);` / `begin`.
2. **Params-before-purpose, no era clause** — `program N;` / `params Context` /
   `purpose spending` / optional `const` or `type` declarations / `begin … end.`
   DO (CU-019 `.pascard:52-60` with the typed `const owner`; CU-029
   `.pascard:39-45`, CU-041 `.pascard:42-50`, CU-112 `.pascard:45-52` with the
   datum record).
3. **Era+purpose-first (FC07-exact) with single-line record, typed params,
   unconstrained redeemer** — `program N;` / `plutus v3` / `purpose spending` /
   `type D record f:T` on a single line / `params Context: ScriptContext of D` /
   `redeemer _` / `begin … end.` DO (CU-032 `.pascard:40-49`; CU-148):
   `type SimpleWalletDatum record owner:PaymentKeyHash` /
   `params Context: ScriptContext of SimpleWalletDatum` / `redeemer _`.
4. **Bare era+purpose minimal** — `program N;` / `plutus v3` /
   `purpose spending` (or `minting`) / `params Context` / `begin … accept end.`
   DO (CU-084 `.pascard:48-54`; CU-201 `.pascard:31-35`, `purpose minting`).

**DON'T** — splice the FC07 preamble (`plutus v3` + `purpose`) onto an
FC01-style clauseless body, or mix clause orders within a file. Every accepted
pilot pascard artifact is exactly one of shells 1–4; W1 work orders pin the
shell per artifact.

### PAS-18 — Redeemer-ABI preservation: never drop or reorder constructors

On this surface the declared constructor order **is** the wire position
(`type A = (C0, C1, C2)` binds C0 to Constr 0 …; CU-005 pascard LIMITATIONS
:82: "enum order, not spelling, carries the wire position"). When the source
redeemer enum has constructors whose policy is inexpressible, KEEP them — as
dead branches in source order — so every later constructor keeps its wire
position. DO (CU-005 `.pascard:51-53`): the policy-less `Withdraw: begin
accept end` branch was kept in source order BID/WITHDRAW/END precisely to
preserve the ABI (LIMITATIONS :81 records the reasoning). DON'T: drop a source
constructor from the enum — CU-017 pascard is the recorded counterexample
(T-17 F-5): it declared `type EscrowAction = (Cancel, Complete);`
(`.pascard:41`) against the source order RecipientDeposit=0, CancelTrade=1,
CompleteTrade=2 (`escrow.ak:29-33`), so Cancel binds Constr 0 and Complete
Constr 1 — a source-ABI RecipientDeposit(0) tx binds the Cancel policy and
CancelTrade(1) binds the Complete policy (every mismatched binding happened to
land fail-closed; the consequence is recorded in the unit LIMITATIONS). If a
constructor must be dropped, the LIMITATIONS entry must record the
position-shift consequence and the fail-open/fail-closed direction of every
mismatched case.

### PAS-19 — Posture ladder for inexpressible legs

When a source policy leg cannot be expressed on this surface, take the highest
rung of the ladder and record the choice: (a) **expressible-subset faithful
translation** — the default, spelled as `require` guards (PAS-07); (b)
**fail-closed** — guard every accepting path with the evidence the source
demands, so an unmet `require` aborts — when the leg cannot be expressed and
accepting would authorize unverified state transitions; (c) **documented
fail-open** — the bare `accept` — ONLY when the source's own leg is a
no-op-ish accept this surface cannot constrain (the CU-084 pascard case:
`.pascard:52-53` bare accept against a source spend validator that rejects
when the mint check fails, recorded as "a recorded deviation, not a silence"
in the header). This surface has no reject statement (PAS-15(4)) and no
not-exported posture (a `program` is always the entry), so when the whole
policy is inexpressible the LIMITATIONS record must say so and review sets the
posture. Every LIMITATIONS language section must state the net acceptance
relation against the source — weaker / stronger / "neither weaker nor
stronger" (the CU-017 cardalog wording round-1 review forced in place of a
false "fail-closed" claim; pilot-t17 §5). DON'T: leave a leg's direction
implicit, or claim fail-closed without the net relation sentence.

### PAS-20 — Row-subject selection rule for contract-free rows

When the pinned source defines no on-chain validator (off-chain tx builders,
native scripts, wallet drivers), render the strongest on-chain policy the row
actually contains — a native m-of-n script outranks a plain wallet-signature
leg — disclose the subject choice in the provenance header and LIMITATIONS
together with the dropped alternative, and keep the choice consistent across
the unit's languages (the controller reconciles per unit). Recorded near-miss:
CU-032, where this language rendered the single-owner wallet leg while three
sibling languages rendered the MultiSigWallet `Timelock.MOf` m-of-n policy —
individually disclosed ("a reviewer could prefer the multisig half"), but the
unit told two policy stories (pilot-t17 §4b, thread (b)).

### PAS-21 — Campaign conventions (reviewer tokens, lane ids, parameter relocation)

1. The provenance header's `reviewer:` field is written `queued` by lanes and
   filled ONLY by the controller, per A11/A12, after ACCEPT (pilot census S-7:
   49/50 accepted artifacts correctly carried `queued`; never self-fill).
2. Lane ids are unit-based, `wave-<unit-slug>-pascard`, matching
   coverage.jsonl; the pilot's CC-row-based `pilot-cc-NNNN-pascard` header ids
   are retired (S-9).
3. A source validator parameter with no form on this surface relocates to the
   datum by default — disclosed in the header and LIMITATIONS as an
   instance/trust-model change ("moving owner selection from wallet
   configuration to output-datum configuration"; CU-032 `SimpleWalletDatum`,
   CU-148 `PubKeyDatum`). Where datum relocation would change the policy, the
   disclosed-placeholder alternative is the typed 56-zero const: DO (CU-019
   `.pascard:57`) `const owner: PaymentKeyHash =
   "00000000000000000000000000000000000000000000000000000000";` with the
   header stating it is an instantiation placeholder, not a source value.
   DON'T: invent a key hash, or leave the parameter an undeclared free
   identifier (PAS-08 DON'T).


---

## Gap-closure W1 stage additions (2026-10-03)

Applied verbatim from lane VP's REGISTER PROPOSAL (review-ACCEPTed;
full evidence in `lode/language-family/gap-closure-2026-10-03/lanes/VP-REPORT.md`).

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`.
PAS-15(12) is amended; a new positive rule is inserted after PAS-14.

---

### PAS-15(12) (amended — was "Value operations (`covers`, `Value.Zero`, `Value.Singleton`) — does not exist")

12. `Value` *constructor/comparison expressions* (`covers`, `Value.Zero`,
    `Value.Singleton`, `Context.Tx.Mint = Expected` value arithmetic)
    (dossier §9.1, §11.1) — still never written; the sanctioned value
    surface is the predicate family of PAS-22, not value expressions.

### PAS-22 — Value/token predicates (sanctioned forms, exact spellings)

**DO** — state asset quantities as `require` guards in the evidenced
`Context.Tx.<Name>(…)` family, one per line (PAS-07), operands a datum
field (`Datum.x`) or a literal (hex in quotes for byte operands, `Integer`
for quantities — PAS-14); `>=` bounds only (PAS-15(11)):

```pascard
  require Context.Tx.OutputPaysAssetAtLeast(Datum.buyer, "c0ffee00c0ffee00c0ffee00c0ffee00c0ffee00c0ffee00c0ffee00c0ffee00", "544f4b454e", Datum.one_token);
  require Context.Tx.AssetPaidToAtLeast(Datum.buyer, policy_id, token_name, Datum.price);
  require Context.Tx.OutputPaysLovelaceAtLeast(Datum.buyer, 2000000);
  require Context.Tx.MintsAssetAtLeast(policy_id, token_name, 1);
  require Context.Tx.SpendsAssetAtLeast(policy_id, token_name, Datum.reserve);
```

Semantics (fixed; do not re-negotiate per artifact): `OutputPaysAssetAtLeast`
= some single output paid to the party carries ≥ n; `AssetPaidToAtLeast` =
sum over DISTINCT outputs paid to the party (serialized-identical outputs
count once); `OutputPaysLovelaceAtLeast` = lovelace-only existence twin
(Ada is ("", "")); `MintsAssetAtLeast` = the TxInfo mint field;
`SpendsAssetAtLeast` = across spent inputs. Party matches a PubKey or
Script credential by raw bytes. Absent asset = 0; malformed ledger shapes
fail closed; duplicate matching map entries reject (either map level).
The guards are Spending-only: a program declaring another purpose refuses
(PASC-P5-E013).

**DON'T** — no value expressions or arithmetic (`Value.Singleton(…) + …`,
`mint = expected`, PAS-15(12)); no other comparison direction (`<`, `=`,
`<=` — split or restate the datum instead); no invented names
(`ValuePaidToAsset`, `TokenPresent`, `HasToken(…)`); no unquoted
hex-shaped identifiers as cs/tn (`MintsAssetAtLeast(c0ffee…, 544f…, 1)`
refuses — quote them); no loops or manual output scans to reimplement the
walks (PAS-15(6)); and do not place the guards inside `case` arms — value
predicates are flat-body guards (PAS-07); a program that also needs a
legacy predicate leg records the composition as a capability gap
(PAS-15) until the routes compose.

---

## 8. integration (V-P x R-P)

Merge of the sibling redeemer-fields lane into this branch, and the
type-level fallout it has in the V-P lowering.

**Merge.** `git merge --no-ff family/rp-gap01` →
`33af458dda9eedf286c2baa9728e7ca2d566e03a` ("Merge branch
'family/rp-gap01' into family/vp-gap01"). Clean text merge (ort strategy),
no conflicts — R-P's diff touches pascard files additively
(`pascore.{ml,mli}`, `surface_*`, `canonical_v2.ml`, `v2_teaching*.ml`,
`src/backend/residual_sc_fragment.{ml,mli}`, its lane test and reviews).

**What R-P added.** `Bytes_redeemer_field {index; index_span}` on
`P.bytes_operand`; `Int_redeemer_field {index; index_span}` and
`Int_redeemer_tag span` on `P.int_operand` (`src/pascard/pascore.ml`,
`src/pascard/pascore.mli`). The V-P operand matches in
`src/pascard/value_predicates.ml` did not cover the new variants.

**Sites fixed (6; the controller-merge count was 3 — this worktree
surfaced 6 via warning 8, all in `src/pascard/value_predicates.ml`):**

1. `value_predicates.ml:433` — `bytes_operand_term`: `Bytes_redeemer_field`
   arm → `Error (unsupported_redeemer ~field:(Some index))`.
2. `value_predicates.ml:450-452` — `int_operand_term`:
   `Int_redeemer_field` and `Int_redeemer_tag` arms, same channel.
3. `value_predicates.ml:1147` — `datum_needs.bytes_op`:
   `Bytes_redeemer_field _ -> ()`. This collector is unit-returning (it
   only accumulates datum-decode slots); a redeemer read consumes no datum
   slot, so `()` is the only type-correct arm — the refusal itself is
   `check_datum_operands`'s (site 5/6), which runs at check time.
4. `value_predicates.ml:1152` — `datum_needs.int_op`: same for
   `Int_redeemer_field _ | Int_redeemer_tag _`.
5. `value_predicates.ml:1195-1197` — `check_datum_operands.check_bytes`:
   located refusal, span = the operand's `index_span`.
6. `value_predicates.ml:1207-1212` — `check_datum_operands.check_int`:
   located refusals for field and tag, span = `index_span`.

Sites 1–4 share a new message helper `unsupported_redeemer`
(`value_predicates.ml:412`) so the refusal wording lives in one place.

**Refusal semantics.** A value predicate consuming a redeemer operand is
not yet supported — the lanes' recorded composition posture. No mixed
lowering is attempted (substrate composition is W2's S-C lane). The
refusal reuses each site's existing diagnostic channel:

- The operand builders' `Error` string, which `operand_bytes` /
  `operand_int` (`value_predicates.ml:799-811`) already wrap into a
  located diagnostic with the route's placement channel
  (`PASC-P5-E025`, `B.Diagnostic.Lowering`) — so a redeemer operand that
  somehow reaches lowering refuses located rather than failing
  pattern-match.
- `check_datum_operands`' `B.Diagnostic.t list`, surfaced at check before
  any CPS assembly (`compile_program` lowers only when purpose/placement/
  datum checks are all empty), located at the operand's `index_span` —
  R-P's located-at-the-read posture (the field exists to locate the read;
  R-P's own teaching-route arms refuse `Unsupported index_span`,
  `v2_teaching_core.ml:186-191`).

Message (both channels): `redeemer field <n> is unsupported in this
position: value predicates cannot consume redeemer operands (unsupported
teaching lowering)` / the `the redeemer tag …` twin — the documented
PASC-P5-E022 posture wording. Provenance note: through V-P's placement
channel the emitted *code* is `PASC-P5-E025` (the ask directed reusing the
builders' existing Error path); the literal `PASC-P5-E022` code is emitted
by R-P's canonical/teaching routes (`v2_teaching_core.ml:23`).

**Gate evidence** (all run in this worktree, serialized, `-j 1`,
`DUNE_CACHE=enabled`):

- `dune build -j 1` — green (was failing with 6 × warning 8
  [partial-match] before the fix).
- `dune test -j 1 test/pascard/ --force` — 56 runners; 53 OK. Exactly the
  three recorded pre-existing failures: `flagship-envelope:5`,
  `threshold-v2:15`, and `pascard-pc03-installed-api:0`, the last one
  failing as the expected `Cabol_pascard__Lower CMI digest must match
  PC-03` digest mismatch after R-P's `.mli` changes. The PC-03 pin was
  NOT touched here — re-pinning is the controller's job at merge.
- `dune exec -j 1 test/pascard/test_vp_value_predicates.exe` — 12 tests, OK.
- `dune exec -j 1 test/pascard/test_rp_redeemer_fields.exe` — 18 tests, OK.

---


---

## Gap-closure W1 stage additions (2026-10-03)

Applied verbatim from lane RP's REGISTER PROPOSAL (review-ACCEPTed;
full evidence in `lode/language-family/gap-closure-2026-10-03/lanes/RP-REPORT.md`).

(controller applies; pascard register currently ends at PAS-21)

---

### PAS-33 — Typed redeemer payload reads: `Context.Redeemer.Tag`, `IntField(n)`, `BytesField(n)`

*Renumbered from PAS-22 on 2026-10-14 (ruling 12).*

**DO** — read a Constr redeemer's typed payload as **operands of existing
predicates** through the dotted accessor family (amends PAS-13's
"operands only through these predicate checks" — the checks now accept
typed redeemer reads alongside literals and `Datum.<field>`). Zero-based
**field** index within the redeemer Constr; the tag needs no index
(PAS-18's wire-position law is untouched: declared constructor order
still binds tags).

DO (canonical v2 route, PAS-17 shell 2) — redeemer-carried pay leg:

```pascard
program RedeemerVault;
params Context
purpose spending;
type Act = (Pay, Close);
begin
  case Context.Redeemer of
  Pay: begin
    require Context.Tx.SignedBy(Context.Redeemer.BytesField(0));
    require Context.Tx.ValuePaidToAtLeast(Context.Redeemer.BytesField(1), Context.Redeemer.IntField(2));
    accept
  end;
  Close: begin
    require Context.Validity.StartsAtOrAfter(Context.Redeemer.IntField(0));
    accept
  end
  end
end.
```

Sanctioned accessor list and slots (types must fit the slot):
`Context.Redeemer.BytesField(n)` → signer slots (`SignedBy`) and paid
beneficiary; `Context.Redeemer.IntField(n)` and `Context.Redeemer.Tag` →
validity deadlines (`StartsAtOrAfter`/`StartsAfter`) and the paid
minimum. Reading fields pins the tag's exact Constr arity to the highest
index read + 1; reading **only `Tag`** (no fields) pins the arity to
exactly 0 — a fielded Constr for such a tag rejects. Extra and missing
fields reject (fail-closed), as do a non-Constr redeemer and a payload
of the wrong type.

**DON'T** — a bare read as a policy (`require Context.Redeemer.Tag;` — no
Boolean-typed read exists; wrap it in a predicate), a read in a
wrong-typed slot (`SignedBy(Context.Redeemer.IntField(0))` — located
type error), a read as a `Sha256` digest (the preimage hashed IS the
redeemer), reading field `n` while shipping a Constr with a different
field count for that tag, or shipping a fielded Constr for a tag an arm
reads only through `Tag` (that arm declares arity 0). CountUnique `>=`
thresholds and comparisons between two reads remain inexpressible
(PAS-15(11)) — record them as capability gaps, never spell them.

---

### PAS-13 amendment text (for the register row)

Replace the DON'T sentence "constructor payload binding
(`Claim: begin … Redeemer.preimage … end`): the redeemer carries operands
only through these predicate checks" with: "…the redeemer carries operands
through these predicate checks and, since PAS-33, through typed
`Context.Redeemer.Tag` / `IntField(n)` / `BytesField(n)` operand reads;
free `Redeemer.<field>` bindings remain unattested." The hash-family
DON'T is unchanged.


---

## Gap-closure W2 stage additions (2026-10-03)

Applied verbatim from lane I-P's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/IP-REPORT.md`).

Verbatim-ready amendments for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`.
PAS-11's DON'T is amended (the own-identity form leaves the unexercised
list); a new positive rule is inserted after PAS-22.

---

### PAS-11 (amended — DON'T clause)

**DON'T** — dossier §15's unexercised forms `Value.Singleton(AssetId(…),
1)`, `Context.Tx.Mint = Expected` value construction/comparison, or
invented helpers (`MintsToken(…)`, `mint_quantity(…)`). (`Context.
OwnPolicyId` was never a sanctioned spelling; the sanctioned own-identity
surface is PAS-23.)

### PAS-23 — Own-script identity and credential equality (sanctioned forms, exact spellings)

**DO** — read the running script's own credential as the `Context.OwnHash`
bytes operand, and state credential equality as a `require` guard
(PAS-07), one per line:

```pascard
  require Context.OwnHashIs(Datum.roleCredential);
  require Context.Tx.OutputPaysAssetAtLeast(Context.OwnHash, Context.OwnHash, Datum.tokenName, 1);
  require Context.Tx.OutputPaysLovelaceAtLeast(Context.OwnHash, 2000000);
  require Context.Tx.MintsAssetAtLeast(Context.OwnHash, Datum.tokenName, 1);
```

`Context.OwnHash` derives the running script's own credential payload from
the transaction context ONLY — the spending ScriptInfo's TxOutRef resolved
against TxInfo inputs; the resolved output's address credential must be
the Script variant, and its payload bytes are the own script hash (never a
literal, never a label hash). `OwnHashIs(<operand>)` is bytewise equality
against a datum field, a typed hex `const`, or a quoted 56-hex literal
(PAS-08 operand law). `Context.OwnHash` composes into the PAS-22 probes as
the party (outputs-at-own-script) and the symbol (own-policy role tokens).
An unresolved own reference, a PubKey credential where the script
credential belongs, a second identically-keyed input, and every malformed
ledger shape reject fail-closed. The identity family is Spending-only
(PASC-P5-E013, as PAS-22) and flat-body only (PAS-07; under `case` it
refuses, PASC-P5-E025).

**DON'T** — no `Context.OwnPolicyId` or other invented identity spellings
(`OwnScriptHash`, `SelfCredential`); no own-hash literals or label hashes
(identity is context-derived, FAM-2); no `Context.OwnHash` in a Sha256
digest slot (the digest operand is the expected preimage hash, not an
identity); no loops or manual input scans to re-derive the credential
(PAS-15(6)); and do not mix `OwnHashIs`/own-keyed probes with legacy
predicate legs (`SignedBy`…) in one program — record the composition as a
capability gap (PAS-15) until the routes compose, exactly as PAS-22
prescribes.

---

---

Applied verbatim from lane D-P's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/DP-REPORT.md`).
Renumbered PAS-23 (as drafted) → PAS-30 (controller, 2026-10-13: the
drafted number collided with I-P's PAS-23, which keeps it).

(controller applies; pascard register currently ends at PAS-22)

---

### PAS-30 — Typed output-datum reads: `Context.Tx.OutputDatum(<output>).Tag`, `.IntField(<field>)`, `.BytesField(<field>)`

**DO** — read a continuation output's **inline datum** as typed
**operands of existing predicates** through the dotted accessor family.
`<output>` is the zero-based index into `TxInfo.outputs` — a direct
indexed read; the FindOutput-style partial lookups stay closed. The
datum must be INLINE: a NoDatum or hash-only output is a policy failure
at the read, never a silent default. Zero-based **field** index within
the datum Constr.

DO (canonical v2 route, PAS-17 shell 2) — the escrow-ladder vesting
continuation:

```pascard
program ContinuationLadder;
params Context
purpose spending;
begin
  require Context.Tx.SignedBy(Context.Tx.OutputDatum(0).BytesField(0));
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(1));
  accept
end.
```

Sanctioned accessor list and slots (types must fit the slot):
`…OutputDatum(<output>).BytesField(<field>)` → signer slots (`SignedBy`);
`…OutputDatum(<output>).IntField(<field>)` and
`…OutputDatum(<output>).Tag` → validity deadlines
(`StartsAtOrAfter`/`StartsAfter`). Validity semantics keep the source's
strictness exactly (PAS-10/PAS-16): `StartsAfter` rejects equality.
Reading field `n` of an output's datum pins that output's datum Constr
arity to exactly the highest index read + 1; reading only `Tag` pins
arity 0. Extra and missing fields reject (fail-closed), as do a
non-Constr TxOut/datum and a payload of the wrong type.

**DON'T** — a bare read as a policy (`require Context.Tx.OutputDatum(0).Tag;`
— located type error), a read in a wrong-typed slot
(`SignedBy(…IntField(0))` — located type error), a read as a `Sha256`
digest, a read under `case` dispatch or mixed with the paid/redeemer
legs (located composition refusal — place the guards at the program's
top level), or shipping a hash-only continuation output and expecting
the read to resolve it (the read rejects; the off-chain side must carry
the datum inline). Named datum-module field access stays unattested
until the shared datum library lands — record it as a capability gap,
never spell it.

---

### PAS-15 amendment text (for the register row)

PAS-15(8) ("`Option`/`Some`/`None` and `FindOutput`-style partial
lookups") remains closed — searches stay unattested. Add to the row's
capability note: "since PAS-30, direct indexed output-datum reads
(`Context.Tx.OutputDatum(<output>)…`) are sanctioned; the
FindOutput-style partial lookups in this row are not." PAS-15(3) stays
closed (no `data variant` surface); the reads' inline type spellings
(`IntField`/`BytesField`/`Tag`) are the sanctioned alternative until the
datum library lands.

---

Applied verbatim from lane T-P's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/TP-REPORT.md`).

Verbatim-ready amendments for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`.
Controller applies; this lane does not edit register files.

---

### PAS-10 (amended) — Deadlines and validity intervals

**DO** — deadlines are `Integer` datum fields (PAS-04) compared against
validity-interval endpoints. Lower-bound fences (unchanged):
`StartsAtOrAfter` for the inclusive claim (`family_vesting_claim.pascard:18`),
`StartsAfter` for the strict refund (`FC06-htlc-hashlock/pascard/port.pascard:23`).
Upper-bound fences (T-P, 2026-10-03) — the mirror spellings, one bound
each:

```pascard
  require Context.Validity.EndsAtOrBefore(Datum.expiry);
  require Context.Validity.EndsBefore(1735689600000);
```

`EndsAtOrBefore(b)` accepts iff the interval's effective upper endpoint
is at or before `b`; `EndsBefore(b)` iff strictly before `b`. The
effective endpoint honors the on-chain closure flag: a closed bound `t`
means "valid through `t`"; an open (strict) bound `t` ends the interval
at `t-1` — the same tick the `Starts*` family shifts on the lower side.
**The infinite corner is fixed:** an interval whose upper bound is
infinite (the default open-ended transaction range) satisfies NEITHER
fence, at any `b` — the fence is false, fail-closed; there is no
clock read and no sentinel. Preserve the source's strictness exactly
(`EndsBefore` vs `EndsAtOrBefore`), one tick apart at the boundary.

**DON'T** — a fictitious current clock (`now()`, `currentTime`,
invented `Context.Time`; intervals, never a clock), `PosixTime` fields
(PAS-15(10)), or interval arithmetic (`expiry + grace` — no arithmetic
operator appears in any fixture/example). Do not drop the upper fence
because a transaction "usually" carries a finite range: an open-ended
tx silently satisfies nothing here — if the source policy demands an
expiry, the fence must stand. Do not place the fences inside `case`
arms (flat-body guards, PAS-07; the fence route refuses otherwise),
and do not mix them with legacy predicate legs in one program until
the fragment-seam composition lands (record the gap per PAS-15).

### PAS-16 (amendment, third bullet) — pinned `valid_before` mapping

- vodka/cocktail `valid_before(t)` (sidan-lab/vodka **0.1.23**) is
  **STRICT** on the effective upper bound: closed arm `t_eff < t`, open
  arm `t_eff - 1 < t` (equivalently `t_eff <= t - 1`), non-finite
  upper → False. Spell it **`EndsBefore`**. DON'T:
  `EndsAtOrBefore` for this helper — one tick fail-open on the
  open-bound class wallets emit (the mirror of the `valid_after`
  closed-bound case). The opshin `contains` upper side stays
  inclusive (`t_eff <= t`): spell **`EndsAtOrBefore`**. Grounding:
  the pinned corpus's own off-chain drivers state the strict
  requirement symmetric to the lower side (e.g.
  `vesting/offchain/meshjs/vesting.ts:217,219` "invalidBefore strictly
  after …", `+ 1`), and the T-P lane's boundary-tick evidence
  (`test/pascard/test_tp_validity_upper.ml`: closed-5000 vs open-5000
  disagree at exactly one bound per spelling) pins the semantics the
  mapping assumes.

---

---

Applied verbatim from lane M-P's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/MP-REPORT.md`).

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`.

**Amend PAS-15(11)** (the capability-gap list item) to read:

> 11. ~~infix arithmetic/boolean operators `+ - * div mod and or xor not
>     in` (dossier §9.1) — only comparison `>=` is evidenced (FC03:6)~~ —
>     **narrowed by gap-closure M-P (2026-10-03):** infix `*`, `div`,
>     `mod` are now sanctioned at the Integer operand slots of the
>     `>=`-comparison family (PAS-34). Still closed and still recorded as
>     a capability gap when hit: `+`, `-`, `and`, `or`, `xor`, `not`,
>     `in`, any comparison other than `>=`, parenthesized grouping, and
>     arithmetic in bytes slots, `CountUnique` thresholds,
>     `AuthoritySpent` indices, or `const`/set-member initializers.

**Add PAS-34 — Integer arithmetic in `>=` operand slots** (renumbered from PAS-22 on 2026-10-14, ruling 12) (new sanctioned
rule):

**DO** — write fee/price/bond math inline in an Integer operand slot of
the `>=` family: the `AtLeast` bounds (`ValuePaidToAtLeast` amount,
`OutputPaysLovelaceAtLeast` lovelace, `OutputPaysAssetAtLeast` quantity,
`AssetPaidToAtLeast`/`MintsAssetAtLeast`/`SpendsAssetAtLeast` bounds) and
the validity deadlines. Operators are `*`, `div`, `mod` (case-insensitive
words in operator position only), left-associative, integers only:

```pascard
program FeeSplit;
params Context
type D record
  beneficiary: PaymentKeyHash;
  price: Integer;
  quantity: Integer;
  fee: Integer;
end;
begin
  require Context.Tx.OutputPaysLovelaceAtLeast(Datum.beneficiary, Datum.fee div 2);
  require Context.Tx.OutputPaysAssetAtLeast(Datum.beneficiary, "706f6c69637941", "746f6b656e41", Datum.price * Datum.quantity);
  accept
end.
```

`div` truncates toward zero and `mod` takes the sign of the dividend
(`7 div -2 = -3`, `7 mod -2 = 1`, `-7 mod 2 = -1`) — the pair satisfies
`(a div b) * b + (a mod b) = a`. A literal zero divisor (`x div 0`,
`x mod 0`) refuses at check time with a located `PASC-P5-E026`; a
computed zero divisor rejects the script at run time. Dynamic arithmetic
lowers on the value-predicate route; on a legacy predicate leg
(`StartsAtOrAfter`, `ValuePaidToAtLeast`, …) it refuses, located
(`PASC-P5-E027`), unless the whole tree is literal (then it folds).

**DON'T** — do not write `+`/`-`/`and`/`or`/comparisons other than `>=`
(still PAS-15(11) gaps — record, never invent); do not parenthesize
(no parens in this grammar — reorder the left-associative chain instead);
do not put arithmetic in a bytes slot (`SignedBy(Datum.a * Datum.b)` is a
parse error at the `*`), in a `CountUnique(...) >= N` threshold, or in a
`const` initializer; do not divide by a literal zero, and do not write
`x mod 2 = 1`-style comparisons (no `=`; restate as an `AtLeast` bound or
record the gap).

Controller note (recorded collision, 2026-10-13, not renumbered): the
register carries three entries numbered PAS-22: Value/token predicates
(lane VP, line 558); Typed redeemer payload reads (lane RP, line 691); Integer arithmetic in `>=` operand slots (lane M-P, line 976). Cite them by title or lane, not by number alone.

---

## Gap-closure Q-R stage additions (2026-10-04)

Applied verbatim from lane QR-pascard's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/QRpascard-REPORT.md`).

Controller note: placed in this stage section per the register's
amended-row convention (cf. PAS-11 (amended), W2) — it supersedes
PAS-05's DO block as of 2026-10-04.


Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`
(controller applies; the register currently ends at PAS-23). Insert after
PAS-05.

---

### PAS-05 (amended — locked register DO block, route-landed 2026-10-03)

The locked-register binding spellings now **parse on the shipped route**
(gap-closure QR lane); the parse-gate exception no longer applies to them.
Spell the context/datum bindings exactly:

```pascard
program FamilyVestingClaim;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.
```

Form law (route-landed surface): the `uses` clause names modules and is
provenance — the route does not compile their ABIs in, so a datum record
imported through `uses` **must also be declared in-file to compile**
(`type VestingDatum record beneficiary:PubKeyHash deadline:Integer`);
against the undeclared module import the parse accepts and the compile
refuses fail-closed (`PC-LOWER`, never a guessed field index). Field
spellings in an in-file declaration follow the route's builtin lattice
(`PubKeyHash`/`Integer`). The two assignments bind the spending script
from `ctx.ScriptInfo`, then the datum from `<spending>.Datum` — in that
order, exactly two bindings, `as` types matching the `var` section; the
vars have no runtime presence (parse-time bindings only). The parenthesized
predicates are the locked twins of PAS-07/PAS-08/PAS-10:
`require(SignedBy(ctx.TxInfo, <datum>.<field>));` and
`require(StartsAtOrAfter(ctx.TxInfo.Validity, <datum>.<field>));` — same
inclusive `>=` validity semantics, same fail-closed missing-data posture
as their route-register spellings.

**DON'T** — a trailing `;` on any header other than `uses` / `plutus vN` /
the dotted locked `params` line (`purpose spending;` and the plain
`params Context;` stay rejected — the semicolon spellings are the locked
register's, not a general mode); a dotted expression anywhere except the
locked assignment/require shapes; a second ScriptContext binding or extra
`params` items on the locked line; reading `ClaimDatum.<field>` before the
two assignments bound it; inventing `uses` module names (PAS-05's original
DON'T stands: the sanctioned modules are the fixture's
`PlutusV3, VestingDatumV1`).

---

## Gap-closure W3 stage additions (2026-10-05)

Applied verbatim from lane XR-pascard's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/XRpascard-REPORT.md`). Numbering as drafted: PAS-24
(both conditions of the report's own numbering hedge — renumber or
as-drafted — resolve to PAS-24 here).
Controller note (collision resolved, 2026-10-13): the register carried
two W2 rows numbered PAS-23. I-P's own-identity rule keeps PAS-23; D-P's
typed output-datum reads is renumbered PAS-30 (renumbered PAS-23 (as
drafted) → PAS-30). Cite each by its current number.


Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`
(controller applies; the register's applied tail currently reads
PAS-22/PAS-23 with two competing PAS-23 drafts (I-P own-identity and D-P
output-datum reads) — the number below assumes the controller
renumbers; if both PAS-23s land as drafted, take this as PAS-24).

---

### PAS-15(13) (amended — was "`certifying`, `rewarding`, `voting`, `proposing` are unexercised")

13. purposes other than `spending`/`minting` — `certifying`, `voting`,
    `proposing` are unexercised; **`rewarding` is sanctioned since
    PAS-24** (gap-closure XR, 2026-10-03).

### PAS-24 — Rewarding boundary (sanctioned forms, exact spellings)

**DO** — state the rewarding policy as flat-body `require` guards
(PAS-07) in a `purpose rewarding` program (PAS-17 shell 2), reading the
reward recipient — the stake credential the Rewarding ScriptInfo carries
(`RewardingScript = Constr 2 [Credential]`), i.e. the withdrawals view —
through the dotted family:

```pascard
program RewardGate;
params Context
purpose rewarding;
const target: PaymentKeyHash = "1111111111111111111111111111111111111111111111111111111111";
begin
  require Context.RewardCredIs(target);
  require Context.RewardCredIsPubKey();
  require Context.Tx.WithdrawsFrom(Context.RewardCred);
  require Context.Tx.WithdrawsAtLeast(Context.RewardCred, 1000);
  accept
end.
```

`Context.RewardCred` is the stake credential's payload bytes, derived
from the context only (FAM-2 — never a literal, never fabricated);
`RewardCredIs(x)` is bytewise equality against a quoted 56-hex literal,
a typed `const`, or the `RewardCred` read itself (PubKey and Script
stake credentials compare by payload bytes); `RewardCredIsPubKey()`
demands the PubKey (stake-key) variant — empty parens are part of the
form; `Context.Tx.WithdrawsFrom(x)` demands the transaction's
withdrawals map carry an entry for x; `Context.Tx.WithdrawsAtLeast(x, n)`
demands that entry's withdrawn lovelace be at least the non-negative
integer bound. A rewarding residual has **no spending datum**: a
`Datum.<field>` operand refuses, located, at check time — never a silent
default. Duplicate matching withdrawal entries reject (the value-lane
map law); a pointer staking credential never matches a hash operand;
wrong ScriptInfo/credential/withdrawals shapes reject; the residual
carries the runtime purpose gate, so a Spending fixture fed to a
rewarding residual rejects. The guards are flat-body only (PAS-07) and
Rewarding-only (`PASC-P5-E013` otherwise).

**DON'T** — no `Context.OwnPolicyId`-style invented identity spellings
(`StakeCred`, `RewardHash`, `WithdrawalOf`); no reward-credential
literals in the guard's subject position (the subject is
context-derived; only the EXPECTED credential may be a literal/const);
no datum or redeemer operand reads in the credential/minimum slots
(located refusals — record composition as a capability gap per PAS-15);
no `OwnHashIs`/identity legs mixed with rewarding guards in one program
(record the composition per PAS-15 until the fragment seam composes);
no `rewarding` guard inside `case` arms (flat-body, PAS-07; E025); and
do not spell the no-operand form without its parens
(`Context.RewardCredIsPubKey` alone is a parse error).

---

residual-closure R1 lane P1 (2026-10-07), reviewed ACCEPT, merged; existing PAS-11 row amended, no new number (as drafted).

### PAS-11 (amended — route split and TxId operand law)

**DO** — spell the FC04 mint idiom (`require
Context.Tx.AuthoritySpent(<64-hex>, <index>);` + `require
Context.Tx.MintsExactlyOne();`) only in files whose shell has **no era
clause** (PAS-17 shells 1–2, Canonical_v2 route, `purpose minting`).
A minting policy needs no `plutus v3` line: FC04 is the exemplar. The
era-clause (locked-grammar) route's require lattice has no mint-view
forms until the mint wave lands; a minting leg spelled there refuses at
parse.

**DON'T** — a mint-view require under an era clause; and never pad or
fabricate the `AuthoritySpent` TxId to satisfy the exactly-64-hex
decode: a source TxId that is not 32 bytes (a placeholder) has no
honest spelling on this surface — preserve it verbatim in the
provenance header, keep the leg spelled in the artifact, and record the
gap (the row stays refused rather than re-pointed at invented bytes).
The one-shot pinned-input leg is never dropped as "fail-open": it is a
real constraint, not a no-op-ish accept (PAS-19).

DO example (`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard`,
no era clause, parses):

```pascard
  require Context.Tx.AuthoritySpent("1111111111111111111111111111111111111111111111111111111111111111", 0);
  require Context.Tx.MintsExactlyOne();
```

DON'T counter-example: the same legs in an era-clause shell refuse
(`plutus v3` routes to the locked grammar → `[PASC-E2001]`), and
zero-padding a short source TxId
(`AuthoritySpent("000…000abc123", 0)`) fabricates a value the source
does not pin — both recorded, never written.

---

### PAS-11 (amended — mint views on both routes, purpose-gated; R3 lane MP, 2026-10-08, reviewed ACCEPT, merged)

residual-closure R3 lane MP (2026-10-08), reviewed ACCEPT, merged. Supersedes the 2026-10-07 route-split amendment's mint-view paragraph; the round-1 disclosure correction is part of this record (the base wrong-purpose acceptance hole the lane closed).

**DO** — spell the FC04 mint idiom (`require
Context.Tx.AuthoritySpent("<64-hex>", <index>);` +
`require Context.Tx.MintsExactlyOne();`) in a `purpose minting` shell
on EITHER route: the no-era Canonical_v2 shells (PAS-17 shells 1–2,
FC04's own shape), or the era-clause shell 4 (`plutus v3` /
`purpose minting` / `params Context`), where both legs now parse and
compile. On the era route `MintsExactlyOne()` is the ONLY no-operand
dotted require, and the quoted TxId decodes at parse (exactly 64 hex =
32 bytes, PASC-P5-E010 — same law as the Canonical_v2 route). Identity
is context-only (FAM-2): both legs read the own policy id from
ScriptInfo's Minting variant and the mint Value from TxInfo; an
artifact carries no policy bytes. A mint view under a declared
non-minting purpose, or with no declared purpose, refuses located
(`PASC-E2330`) at the leg; on the script-argument record surface
(`params <Name>: ScriptContext`) a mint view refuses located too —
shell 4 is the era route's minting shell. A minting program using
`SignedBy` stays lattice-sanctioned; compilability stays with the
plan-level purpose gates.

**DON'T** — a mint view under a foreign or absent `purpose` (E2330);
`Context.Tx.MintsAssetAtLeast(...)` on the era-clause route (recorded:
the era route carries the FC04 idiom only; the at-least family stays
Canonical_v2/PAS-23); and never pad or fabricate the `AuthoritySpent`
TxId to satisfy the exactly-64-hex decode — a source TxId that is not
32 bytes has no honest spelling: preserve it verbatim in the provenance
header, keep the leg spelled, record the gap (the row stays refused —
the refusal now names PASC-P5-E010 at the literal instead of the
PASC-E2001 syntax class).

DO example (era route, shell 4 — parses and compiles):

```pascard
  program FamilyOneShotMint;
  plutus v3
  purpose minting
  params Context
  begin
    require Context.Tx.AuthoritySpent("1111111111111111111111111111111111111111111111111111111111111111", 0);
    require Context.Tx.MintsExactlyOne();
    accept
  end.
```

DON'T counter-example: the same legs under `purpose spending` (or with
the purpose line dropped) refuse `PASC-E2330` at the leg; a short
source TxId (`AuthoritySpent("abc123", 0)`) refuses `PASC-P5-E010` at
the literal — both recorded, never written around.

### PAS-11 (amended — locked EP txid allow-list; lane 88 r21, user decision 2026-11-23 ADDENDUM 12 (8))

On the locked EP surface the `AuthoritySpent` TxId slot
(`src/pascard/ep_check.ml:2056`, `decode_authority_txid :808`) is an
allow-list by origin: only a quoted 64-hex literal (decoded to 32
bytes; upper/mixed case accepted) compiles — at runtime the baked
bytes are compared against the ledger inputs. A 32-byte declared
constant or parameter (ADDENDUM 12 (8) origin (ii)) has no PasCard
spelling today: the only byte constant is the 28-byte
`PaymentKeyHash('<56 hex digits>')`, and the r21 32-byte-const
accepting arm was unreachable, so lane 88 r23 deleted it (no behaviour
change). Any other compile-time-known byte value — a quoted literal of
another width, a 64-character non-hex string, a 28-byte
`PaymentKeyHash` key const — refuses located `PASC-EP-E015` (wording
modelled on Karda's KARD-E2823; the width count is post-''-unescaping),
through direct requires, routine substitution, `if` branches, `case`
arms and `not`/`and`/`or`, at default and `-O1`: a dead check can no
longer compile. Ledger reads (origin (iii)), script parameters,
integers, unbound names and calls keep the existing `PASC-EP-E008`
(the lowering bakes static bytes only).

**DO** — spell the pinned input with the source's 32-byte TxId as 64
hex (`require(AuthoritySpent(ctx.TxInfo, '<64-hex>', 0));`); a short
source TxId stays refused (CU-201 `'abc123'`), never padded. A 64-hex
literal that carries an escaped quote (`''`) counts post-unescaping:
62 hex digits plus `''` reads as 63 characters.

**DON'T** — pad or fabricate the TxId to satisfy the decode, and never
read a short literal as raw bytes: the pre-r21 raw passthrough is gone from
the installed library (lane 88 r26 moved the retired dispatch, txid handling
included, to the test-only pascard_legacy_regression library).

Real compiler output (exit 1, no artifact):

```
authority_txid_short.pascard:10:38: error: [PASC-EP-E015] quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes), got 6 characters after unescaping
authority_txid_keyconst.pascard:12:38: error: [PASC-EP-E015] authority TxId must be exactly 64 hexadecimal characters (32 bytes): declared constant 'ben' holds 28 bytes (a PaymentKeyHash key), not a 32-byte TxId
```

residual-closure R3 wave-2 lane XP (2026-10-08), reviewed ACCEPT, merged; PAS-25 as drafted, with the reviewer's application-time correction folded into the applied text: kind spellings resolve case-insensitively (both sides lowercased, `gov_boundary.ml:125-131`), so the "exact spellings" claims state the case-insensitive law.

### PAS-25 — Governance boundaries: certifying, voting, proposing (sanctioned forms; kind spellings resolve case-insensitively)

**DO** — state the certifying / voting / proposing policy as flat-body
`require` guards (PAS-07) in a `purpose certifying` / `purpose voting`
/ `purpose proposing` program (PAS-17 shells 1–2), one boundary per
program, reading the boundary subject — the certificate, the voter, or
the proposal procedure the purpose's ScriptInfo carries
(`CertifyingScript = Constr 3 [Integer, TxCert]`,
`VotingScript = Constr 4 [Voter]`,
`ProposingScript = Constr 5 [Integer, ProposalProcedure]`) — through
the dotted family:

```pascard
program CertGate;
params Context
purpose certifying;
const target: PaymentKeyHash = "1111111111111111111111111111111111111111111111111111";
begin
  require Context.CertKindIs(DelegStaking);
  require Context.CertCredIs(target);
  accept
end.
```

Kind spellings are the complete ledger constructor tables, resolved at
check time case-insensitively — both sides lowercased
(`gov_boundary.ml:125-131`); the mixed-case spellings below are the
sanctioned canonical names, not case-exact tokens: `CertKindIs` takes
RegStaking, UnRegStaking, DelegStaking, RegDeleg, RegDRep, UpdateDRep,
UnRegDRep, PoolRegister, PoolRetire, AuthHotCommittee, ResignCommittee;
`VoterKindIs` takes Committee, DRep, StakePool; `ProposalActionIs` takes
ParameterChange, HardForkInitiation, TreasuryWithdrawals, NoConfidence,
UpdateCommittee, NewConstitution, InfoAction. `CertCredIs(x)` /
`VoterCredIs(x)` compare the subject's governing-key payload bytes
against the EXPECTED key (a quoted 56-hex literal or a typed const)
under all three ledger encodings — wrapped pubkey credential, wrapped
script credential, or the raw pool pubkey; `ProposalDepositAtLeast(n)`
demands the proposal deposit be at least the non-negative integer
bound. The guards' subjects are read from the ScriptInfo at run time
(identity from context only — FAM-2, never a literal, never
fabricated); a residual carries the runtime purpose gate of its family,
so a foreign-purpose fixture rejects; a wrong, default, or
cross-boundary declared purpose refuses located (`PASC-P5-E013`);
mixing boundaries, case dispatch, or datum/redeemer/own-hash/
output-datum operands refuse located (`PASC-P5-E025`) — a governance
ScriptInfo carries no spending datum.

**DON'T** — no invented kind spellings (a name whose lowercased spelling
matches no sanctioned table entry refuses located at the identifier,
`PASC-P5-E005`, naming the sanctioned tables — never padded to a tag);
no expected-key literals in any other slot (the SUBJECT is
context-derived; only the EXPECTED key may be a literal/const); no
two-dot spelling of the one-dot forms (`Context.Cert.KindIs(...)` is
not the form and parse-refuses); no boundary mixing (CertKindIs +
VoterKindIs in one program refuses); negative deposit bounds refuse
(`PASC-P5-E009`); and the certificate / proposal INDEX fields stay
unread — do not spell an index leg (no carrier; recorded per PAS-15).

DON'T counter-example: the same guards under `purpose spending` (or
with the purpose line dropped) refuse `PASC-P5-E013` at the program
span; `CertKindIs(UnDeleg)` refuses `PASC-P5-E005` at the identifier —
both recorded, never written around.

---

residual-closure R4-P1 lane R4P1P (2026-10-13), reviewed ACCEPT, merged; PAS-26 as drafted.

**PAS-26 — Script parameters: the typed `params` header declares LEADING
binders; values come only from the deployment sidecar (SUB-PARAM-1).**

DO — declare script parameters after the locked context binding, one
typed item per parameter, each with its own trailing `;` — the context
first (it is the script's one V3 argument, never a sidecar entry), then
the parameters in declaration order:

```pascard
program FeeGate;
params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash; deadline: Integer;
plutus v3;
begin
  require(SignedBy(ctx.TxInfo, fee));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, deadline));
  accept
end.
```

Compile with the deployment sidecar — `pascard compile FILE --params
sidecar.json`, the sidecar JSON carrying `{"params":[{"name":"fee",
"data":"<plutus-data cbor hex>"}]}` in declaration order — and deploy the
emitted APPLIED INSTANCE by its own hash (hash-after-apply): `ctx` is the
only remaining binder; the sidecar values are substituted constants.
Parameter types are `PaymentKeyHash` (bytes — the `SignedBy` operand),
`Integer` (the `StartsAtOrAfter` operand), and raw `Data` (the (c)
config carrier; values apply, consuming legs arrive with R4-P2).
Parameter legs compose with each other only. Kind/type spellings resolve
case-insensitively. Without a sidecar the program compiles as the full
curried audit form (`BE-PARAM-AUDIT`), which is NOT deployable.

DON'T — put a value in the source (parameters are sidecar-only, never
inline, never comments — FAM-2); put the context binding in the sidecar
or a parameter before the context (`params fee: PaymentKeyHash; ctx:
PlutusV3.ScriptContext;` and `params ctx: M.ScriptContext; extra;` both
refuse); invent a parameter type outside `PaymentKeyHash`/`Integer`/
`Data` (`fee: Voltage;` refuses `PASC-E2322` naming the set); duplicate a
parameter name or reuse the context's name (`PASC-E2102`); consume an
unknown parameter, an `Integer` parameter through `SignedBy`, or a raw
`Data` parameter through any leg (`PASC-E2323`, located at the use); mix
a parameter leg with a datum-bound, literal, threshold, redeemer,
minting, or always-accept leg (lower refusal — one residual route per
plan); deploy or hash the curried audit form; or let a parameter stand in
for owning-policy identity — a sidecar can configure what a policy
checks, never what the script IS (SUB-PARAM-1).

DON'T counter-example: `params ctx: PlutusV3.ScriptContext; fee:
Voltage;` refuses `PASC-E2322` at the item; `require(SignedBy(ctx.TxInfo,
owner));` with no `owner` declared on the params line refuses
`PASC-E2323` at the operand — both recorded, never written around.

---

residual-closure R4-P2 lane R4P2P (2026-10-13), reviewed ACCEPT after fix
round (round-2 re-review), merged; PAS-26 amendment as drafted.

**PAS-26 amendment (measured scope): the parameter channel is
era-clause-route and Spending-only.**

Append to PAS-26's DO: the typed `params` items parse only after the
locked dotted context binding with a declared era — `params ctx:
PlutusV3.ScriptContext; fee: PaymentKeyHash;` plus a `plutus v1|v2|v3`
line — and only under a Spending purpose (a program declaring any other
purpose refuses `PASC-E2303` at the params line; a canonical-route
program — no era line — cannot carry typed parameters at all). The
sidecar `data` value is full Plutus-Data CBOR hex (a 28-byte key hash is
`581c` + 56 hex chars), not the `b(...)` print form.

DON'T counter-examples (both probe-measured on corpus-shaped files this
session): `params ctx: PlutusV3.ScriptContext; admin: PaymentKeyHash;` +
`purpose minting` + `plutus v3;` refuses `PASC-E2303` at 2:8 — a
minting policy cannot carry parameters on this surface, and per-instantiation
mint postures (CU-227-class) stay per-instantiation; `params Context;
owner: PaymentKeyHash;` (bare legacy context binding, no era) refuses at
parse — the legacy Canonical_v2 surface has no parameter channel.

---

residual-closure R4 census lane R4MV (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; PAS-27 as drafted (final id equals the draft id).

**PAS-27 — Exact-quantity mint reads: `Context.Tx.MintsAssetExactly(symbol, token, quantity)`.**
The PAS-22 value-predicate family gains the equality twin of
`MintsAssetAtLeast`: `require Context.Tx.MintsAssetExactly(symbol, token, quantity);`
— the TxInfo mint field carries EXACTLY `quantity` of the asset.
`quantity` is an Integer slot (datum field, quoted-integer literal, or
M-P arithmetic) of ANY sign — an exact `-1` is the burn census the
at-least family's non-negative bound law (trivially-true `>=`) cannot
state. Absent asset = 0 (so `MintsAssetExactly(p, t, 0)` is the
no-mint-of-asset leg); malformed mint shapes fail closed; duplicate
matching map entries reject (the PAS-22 walk law). The family's
Spending-only purpose law (PASC-P5-E013) and flat-body placement
(PASC-P5-E025) apply unchanged.

```pascard
  require Context.Tx.MintsAssetExactly("706f6c69637941", "737562736372697074696f6e", 1);
  require Context.Tx.MintsAssetExactly(Datum.policy, Datum.tokenName, -1);
```

DON'T: a non-negative-only reading (the negative literal is the point —
it is the exact burn), or an unquoted hex-shaped cs/tn (PAS-22's
quoting law).

---

residual-closure R4 census lane R4PI (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; renumbered PAS-27 (as drafted) → PAS-28. Posture entry: it records the positional-I/O posture and sanctions nothing new.

**PAS-28 — Positional I/O posture: flat forms only; indexed access is
a record.** DO: express presence/quantity policies through the flat
predicates (`ValuePaidToAtLeast`, `MintsExactlyOne`, `AuthoritySpent`)
and never address inputs/outputs by position — there is no list.at/!!
/indexed read on the locked surface (PAS-15(6)/(8)). DON'T: spell
`outputs[index]`, an `i`-th input probe, or an expect-Some positional
lookup — record the leg (PAS-19) naming the position it needed.

---

residual-closure R4 census lane R4BS (2026-10-13), reviewed ACCEPT by gpt-6.1-sol (round-4 review after fix rounds 1 to 3), merged; renumbered PAS-27 (as drafted) → PAS-29. Amends PAS-15(11) (the old entry is not edited). Application-time editorial corrections: the proposal title is rendered as a bold register title without the report's language label, and the report-local R4BS census-record pointer is expanded to lode/language-family/residual-closure-2026-10-05/lanes/R4BS-dispositions.json with sentence rewrapping.

**PAS-29 — amendment to PAS-15(11) (the byte-op class, named).**

**PAS-15(11) amendment (one capability-gap item, made explicit):** the
byte-operation class — ByteString/ByteArray concatenation, slicing
(take/drop/slice), length, indexing, big-endian decode, and any byte
construction — is recorded per-item exactly as PAS-15(11) already
requires; byte EQUALITY over datum-carried names is the landed exception
(the PAS-15(12) byte-typed name family). No byte-literal spelling arises
from this class (FAM-2 governs literals separately). The R4BS census record
(lode/language-family/residual-closure-2026-10-05/lanes/R4BS-dispositions.json) names the unblocking condition per row: a register decision
amending PAS-15(11) with a sanctioned byte-construction form.

DO (record the byte leg as a gap; the locked fixture plus a gap comment
checks green: `pascard check pas_do.pascard` prints `ok: pas_do.pascard`,
exit 0):

```
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  { GAP (PAS-29): the beneficiary key-length check is not spelled; byte length has no locked form. }
  accept
```

DON'T: invent a byte-length verb. `require(Length(ClaimDatum.beneficiary) =
28);` refuses: `pascard check pas_dont.pascard` prints `fail:
pas_dont.pascard` and `pas_dont.pascard:19:11: error: [PASC-EP-E008]
expected a value operand here`, exit 1. Do not read byte EQUALITY over
datum-carried names (landed) as a licence for length, slice or concatenation.

---

explicit-purpose follow-up (2026-10-13): user ruling of 2026-10-13 (lode/language-family/explicit-purpose-2026-10-12/DECISION.md, "PasCard rulings of 2026-10-13" and "Sidecar value rule in the other languages"); implemented by Claude Sonnet 5.5 agents, verified by the controller (Claude Opus 5.5) with value probes and the full test gate; PAS-26 amendment.

**PAS-26 amendment (sidecar value types; header order):**

A sidecar value must fit the declared type of its parameter. A value that
does not fit is a compile error with the code `BE-PARAM-TYPE`; the message
names the parameter and no artifact is written.

| Declared type | Sidecar value |
|---|---|
| `PaymentKeyHash` | a byte string of exactly 28 bytes |
| `Integer` | an integer |
| `Data` | any Data value |

Unknown names, a wrong count and a malformed sidecar keep their codes and
are reported first. The header also follows the ruling of the same day:
`uses PlutusV3;` is required (`PASC-EP-E003` without it), and after `uses`
the `plutus vN;` line and the `params` line stand in either order, with the
same meaning; each stands once. The locked fixture keeps `plutus` first.

DO: `fee: PaymentKeyHash` with a 28-byte value
(`"581c" + 56 hex digits`), `deadline: Integer` with an integer
(`"1903e8"`).

DON'T: give a short key or a value of another kind. The compiler answers,
located in the sidecar file:
`[BE-PARAM-TYPE] parameter 'fee' is declared PaymentKeyHash (28 bytes), but the sidecar value is a byte string of 3 bytes`
and
`[BE-PARAM-TYPE] parameter 'deadline' is declared Integer, but the sidecar value is a byte string`.

---

residual-closure strictness work, closure lane (ruling 16 of 2026-10-14), lane family/pascard-strict-closure, author grok-4.7, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/pascard-closure/REVIEW.md`: REVISE, shared decoders and full Bool shape; `REVIEW-R2.md`: REVISE, two narrow items, checked by the controller), merged; PAS-31 as proposed. Worked examples run with the fixed evaluator (pluc-private `d35af1cc`).

**PAS-31 — A validity-bound closure is a Bool.**

A closure flag is a Bool: Data of constructor kind, tag 0 (open, false)
or tag 1 (closed, true), and zero fields. A malformed kind, a non-empty
field list, or any other tag is the script's error term. On a lower
bound, open `t` has effective endpoint `t + 1` and closed `t` has
effective endpoint `t`. On the canonical upper-bound lane, open `t` has
effective endpoint `t - 1` and closed `t` has effective endpoint `t`.
The locked vesting fixture is
`require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));`.
The canonical upper fence below is
`require Context.Validity.EndsAtOrBefore(4999);`.

**DO** — deadline 1000, signer present. Both programs accept:

- Finite 1000, `Constr 1 []` (closed). Effective endpoint 1000.
- Finite 999, `Constr 0 []` (open). Effective endpoint 999 + 1 = 1000.

**DON'T** — the same programs reject with the error term:

- Finite 999, `Constr 1 []` (closed). Effective endpoint 999, too early.
- Finite 1000 with `Constr 2 []`, `Constr 3 []`, `Constr 7 []`, or
  `Constr 200 []`. These tags are not a Bool. Reading them as open is
  rejected.

**DO** — canonical upper bound, `EndsAtOrBefore(4999)`:

- Finite 5000, `Constr 0 []` (open). Effective endpoint 4999. Accept.
- Finite 4999, `Constr 1 []` (closed). Effective endpoint 4999. Accept.

**DON'T** — the same upper fence rejects with the error term:

- Finite 5000, `Constr 1 []` (closed). Effective endpoint 5000, too late.
- Finite 5001, `Constr 0 []` (open). Effective endpoint 5000, too late.
- Finite 5000 with `Constr 2 []`, `Constr 3 []`, `Constr 7 []`, or
  `Constr 200 []`. These tags are not a Bool. Reading them as open is
  rejected.

PasCard decodes a closure in these places. Each one requires a Bool: Data of constructor kind, tag 0 (open) or 1 (closed),
with zero fields. Anything else is the script error term.

- Locked lower bound: `src/pascard/ep_decode.ml`, `with_closure`.
  Kind, zero fields, and tag (already checked before PAS-31).
- Canonical upper-bound lane (`EndsBefore` / `EndsAtOrBefore`):
  `src/pascard/validity_upper.ml`, `decode_upper_value`. Kind test, then
  one `unConstrData` pair, then zero fields, then the existing
  `tag < 2` and `tag = 1` tests. Open stays `t - 1`. Closed stays `t`.
- Output-datum reader: `src/pascard/output_datum.ml`, `closure_join`.
  Same shape, then the existing tag equalities (1 closed, then 0 open).
  Open stays `t + 1`. Closed stays `t`.
- Shared fragment lower walk, `src/backend/residual_sc_fragment.ml`,
  `validity_starts_core`. PasCard reaches it from `canonical_v2.ml`
  (`StartsAtOrAfter`, `StartsAfter`, and the datum-deadline forms),
  `v2_teaching_core.ml` (the teaching `Validity` leg and
  `validity_lower_at_least_datum_deadline`), `script_record.ml` (a
  datum or redeemer deadline), plus `datum_bound.ml`,
  `datum_bound_core.ml`, and `family_fc_residual.ml`.
- Shared predicate lower walk, `src/backend/residual_sc_pred.ml`,
  `validity_lower_core`. PasCard reaches it from the legacy
  `require-tx-lower-bound` plan in `product_compile.ml`
  (`compile_residual_sc_legs_with`) and from the public aliases
  `eval_validity_lower_ok` and `eval_tx_lower_bound` in
  `src/pascard/residual_sc.ml`.

Both shared walks keep their endpoint law: tag 0 is open (`t + 1`) and
tag 1 is closed (`t`). A malformed kind, a non-empty field list, or any
other tag is the error term. The `tag < 2` test is the check for a
closure taken from a CBOR-decoded ledger context, where the alternative
is unsigned. It is not a claim about every Data value.

The shared walks are also used by AdaBasic, CardaLog and Karda; their registers record that result (ABA-42, CLG-36, KRD-37).

---

residual-closure follow-up, list limits (rulings 14, 21, 22 and 23 of 2026-10-14), lane family/limits, author grok-4.7, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/limits/REVIEW.md`: REVISE, five changes; `REVIEW-R2.md`: code accepted, two register-text corrections applied by the controller), merged. Renumbered at application: the lane proposed ABA-43, KRD-38 and CLG-37, which lane 10k had taken; they are ABA-44, KRD-39 and CLG-38. Worked examples: compiled with the lane's compilers and run with the fixed evaluator (pluc-private `d35af1cc`); rows in the lane's `probe-rows.tsv` (rulings 14, 21, 22), `probe-r23-rows.tsv` (ruling 23) and `probe-review-rows.tsv` / `probe-review-run.log` (the large author caps and the withdrawal walk added after review). Planning records (`karda plan`) are not evaluator verdicts.

**PAS-32 — `bounded N` is an optional author cap on `CountUnique` (extends PAS-09 and PAS-31).**

Grammar, in `src/pascard/surface_bridge.ml`:

```
CountUnique ( Context . Tx . Signatories [ bounded N ] in SetName ) >= T
```

`N` and `T` are integer literals. `SetName` is a configured `set of PaymentKeyHash max M`. The `max M` on that set type is the authorized-set capacity. It is not a cap on the signatory list.

- Without `bounded`, the signatory list is read in full. A long list is not a rejection.
- `bounded N` is the author's cap. `N` may be any positive integer. The magnitude is not narrowed to a host integer. More than `N` signers rejects by the script check.
- `PASC-P5-E010` is raised only when `N` is less than 1, when `N` is not an integer, or when the clause is malformed. The old requirement that `N` equal 8 is withdrawn. A positive integer is not `PASC-P5-E010` because of its magnitude.
- The family FC03 port drops the forced `bounded 8`:

```
require CountUnique(Context.Tx.Signatories in Authorizers) >= 2;
```

A program that still writes `bounded 8` (the flagship envelope, and the inline `fc03_source` in `test/pascard/test_threshold_v2.ml`) keeps that cap. A ninth signer on those sources still rejects.

Ruling 23 (2026-10-14) drops the forced `bounded 8` from the two examples that still wrote it:

- `examples/pascard/canonical_threshold_v2.pascard`
- `examples/pascard/shared_signer_count.pascard`

Both read the whole signatory list. Nine signers with two authorized keys last accept on each (CPU 66757597, memory 287457). Nine signers with one authorized key last reject by check on `canonical_threshold_v2.pascard`.

The same law covers the other three lists on the older PasCard routes. A paid-to walk, an authority-input walk, and a minting-policy walk with no author cap read the whole list. The overflow strings that callers still pass are not emitted as a length counter.

**DO** — `examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard`, no `bounded`. Two authorized signers accept (CPU 27550324, memory 115789). Nine signers with the two authorized keys first accept (CPU 47157898, memory 201623). Nine with those two keys last accept (CPU 66765472, memory 287457). Forty signers, pair first, accept (CPU 133991440, memory 581745). Forty, pair last, accept (CPU 240432556, memory 1047701).

**DO** — `examples/family/contracts/FC05-vault-claim-cancel/pascard/claim.pascard`, `ValuePaidToAtLeast(ben, 40)`, no output cap. Nine outputs, the payment in output 9, accept (CPU 215161393, memory 535239).

**DO** — `examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard`. Sixty-five inputs, the authority input last, accept (CPU 177453262, memory 717176). Sixty-five minting policies, the current policy last, accept (CPU 124873102, memory 521336).

**DO** — author cap, scratch `bounded12.pascard`:

```
require CountUnique(Context.Tx.Signatories bounded 12 in Authorizers) >= 2;
```

Nine signers accept (CPU 72547318, memory 311193). Twelve signers accept (CPU 91265092, memory 392577). Thirteen signers reject by check.

**DO** — the same source with `bounded 4611686018427387904`. It compiles. Two authorized signers accept (CPU 28872512, memory 121297). `bounded 0`, `bounded -1`, and `bounded wat` are `PASC-P5-E010`.

**DON'T** — one authorized signer on the unbounded FC03 port rejects by check. The same one-signer context rejects by check under `bounded 12`. Thirteen signers under `bounded 12` reject by check. The nine-output claim without the payment rejects by check. Sixty-five inputs with the authority absent reject by check. Sixty-five policies with the current policy absent reject by check. Nine signers with one authorized key last on `examples/pascard/canonical_threshold_v2.pascard` reject by check.

**PAS-35 — Run-time check classes can be turned off (rulings 17 to 20, 2026-10-14).** Three classes of run-time checks can be turned off; every class is on by default, and `-O` never changes a verdict. A class is off when the source or `--unchecked=CLASS[,CLASS...]` names it (`ledger-context`, `fault-guards`, `purpose`); `--checked=CLASS` or `--checked=all` turns classes back on and beats the source. An unknown class is an error that lists the three names. The compiler prints one warning per class that is off, with the directive's location or `command line`, and the uplc.map and the blueprint list the classes that are off; the UPLC carries no marker.

- `ledger-context` skips the shape checks of what the ledger builds: TxInfo and its fields, ScriptInfo fields, the validity range and its closure Bool, signatories, the spent output reference. The datum, the redeemer, parameters, other user Data and the program's own checks stay. The ScriptInfo purpose tag test belongs to `purpose`, not to this class.
Scope (user decision 2026-11-11): a no-purpose (R1) script ignores its argument and decodes nothing, so no `ledger-context` check is emitted for it — it accepts any argument under every flag.
- `fault-guards` drops a check only when a builtin that fails on the same inputs runs right after it on every path (a kind test before `unConstrData`/`unIData`/`unBData`/`unListData`/`unMapData`, an empty-list test before `headList`/`tailList`). The verdict stays; the reject kind may change from the error term to an evaluator fault. Exact-length checks, tag tests, checks on values read lazily or on some paths only, and checks whose failure selects another clause or alternative stay.
- `purpose` drops the check that the script runs under its declared purpose, including the ScriptInfo tag test.

The classes act on the locked route only (the route of `test/family/locked_fc01/`); every other route refuses a source or command line that leaves a class off with a located diagnostic that names the route.

In-source form, a Free Pascal long switch where a `{...}` comment would start: `{$LEDGERCHECKS OFF}`, `{$FAULTGUARDS OFF}`, `{$PURPOSECHECKS OFF}`. `ON` of a known name changes nothing; an unknown name is an error for `ON` and `OFF` alike. Plain `{...}` comments are unchanged. The `legacy`, `nongoal`, `menhir` and `canonical` routes refuse the classes (`PASC-CHECK-ROUTE`).

**DO** — `pascard compile --unchecked=ledger-context`: the accepting context accepts, and a validity closure `Constr 2 []` accepts (with the class on: rejects by check).

**DON'T** — with only `ledger-context` off, a bytes deadline in the datum still rejects by check, and a ScriptInfo retagged to another purpose still rejects.

### PAS-04 vs PAS-05-amended spelling note (lane 49 round 2, 2026-11-03)

PAS-04's evidenced `PaymentKeyHash` spelling names the source-ecosystem field type; in-file datum-record declarations follow the PAS-05-amended builtin lattice (`PubKeyHash`/`Integer`) — the amended row governs declarations (CU-032/148/231/235/236 re-spelled `PaymentKeyHash` → `PubKeyHash`, each now compiles; any other `PaymentKeyHash` declaration still refuses `PASC-E2504`). Older rows stand unchanged.

**PAS-36 — Sanctioned compositions of sanctioned legs (user decision 2026-11-03; lane 49 round 4, extended round 5).** A program whose only obstacle is one of the compositions below now compiles on the canonical route (shared composition path, `src/pascard/canonical_v2.ml`; no new teaching shortcuts). Older rows stand unchanged; a leg the register does not sanction keeps its existing refusal. Operand law (PAS-08): key-hash slots take a datum field or a declared const spelling a 28-byte key — no UTF-8 teaching atom remains (FAM-2, user decision 2026-11-03).

- Flat single and double `SignedBy` over datum/const operands under a spending purpose (PAS-07/08); round 5 adds flat signer-plus-validity compositions — one or two `SignedBy` legs plus up to two `StartsAfter`/`StartsAtOrAfter` legs over literal or datum operands, every flat body keeping at least one signer leg — and a `SignedBy` over a typed redeemer field (`Context.Redeemer.BytesField(n)`, PAS-33 operand).
- Case-dispatched minting arms under a minting purpose: the flat FC04 mint idiom (one-shot authority reference plus exactly-one mint, or exactly-one mint alone) and bare-accept arms (PAS-11/22); round 5 adds minting-case signer legs (PAS-11 amended keeps minting `SignedBy` sanctioned), so manager-signed minting arms compile.
- Declared const operands inside case arms wherever a datum operand is sanctioned (signer, deadline, digest) (PAS-08/10).
- Strict `StartsAfter` admitted everywhere its inclusive twin `StartsAtOrAfter` is sanctioned (same operand classes — datum field, integer literal, declared const), with the strict tick law: validity-lower equal to the bound rejects, bound-plus-one accepts (PAS-07/10).

**Round-6 fail-closed idiom (controller ruling; PAS-19 rung b).** PasCard has no reject statement (PAS-15(4), PAS-19). The fail-closed posture is a `SignedBy` of the all-zero 28-byte key hash: `const nobody: PaymentKeyHash = "0000…00"` (56-zero, PAS-21(3) placeholder) plus `require Context.Tx.SignedBy(nobody)` on every accepting path of the arm. Satisfying it needs a key whose blake2b-224 hash is all zeros, which is computationally infeasible, so no real-key transaction is accepted; synthetic contexts carrying that signer still accept (assumed infeasible signer preimage, not a literal "can never" guarantee). RULE for every arm of every unit that newly compiles in WP2: either every security-feeding source leg (signature, amount, recipient/address, token policy and name, deadline, state output) is expressed exactly, or the arm fails closed with this posture — never accept a subset. A wrong-but-well-formed value the arm ignores (wrong token name, wrong amount, missing state output) is not malformed unread data: the decoding-strictness decision covers only unread malformed data, never such values.

**DO** — flat single `SignedBy(Datum.x)`: CU-029, CU-046 compile; each carries a key-signs ACCEPT and a wrong-key REJECT by check on PasCard (fixed pluc, correctly-shaped single-field datums). CU-116 compiles with the arm fail-closed (round 5: expressed signer plus the unsatisfiable nobody signature — the output/successor legs need iteration the surface lacks). CU-058 compiles as a flat double sign (round 6: datum owner plus the nobody signature — the round-5 redeemer-field co-sign rendering is removed because requiring both keys to sign is not owner equality; the redeemer-owner = datum-owner equality has no sanctioned form, PAS-33 DON'T): every spend REJECTs including source-valid ones. The CABOL translations reject the same bytes: they carry a deployment-deferred disclosed placeholder receiver (CBL-30(3); compiles to empty) while PasCard reads the receiver from the datum — same authorized-key-signs policy, different parameter source.

**DO** — flat double `SignedBy`: CU-063 compiles (datum key plus the zero-key const); the 2-field family fixture cannot express its 3-field datum, so every standard vector fail-closes by evaluator fault on both sides.

**DO** — minting cases compile under purpose minting: CU-052 (round 5: both proof arms fail-closed via the unsatisfiable nobody signature — withdrawal scan, registry proof and custody are inexpressible; bad tag clean REJECT), CU-092 (round 6: Mint keeps authority-plus-exactly-one but is closed via the nobody signature — the asset_name == token_name pin is inexpressible in a case arm, PAS-22/PAS-36 DON'T, and token_name has no pinned source value; wrong-name and correctly-named mints alike REJECT; no-authority, two-token clean REJECTs; round 5: Burn fail-closed — a +1 own-policy mint passed on the bare accept), CU-095 (round 5: RMint keeps MintsExactlyOne but is closed — the oracle input/datum/name legs are inexpressible; RBurn fail-closed — the source demands own-policy-only burns; two-token and empty-mint clean REJECTs). The CABOL twins reject the mint arms (CU-052/CU-095 model unverifiable-proof rejection; CU-092 additionally gates an authorising input and a deployed card name — its Burn arm accepts the negative-one empty-name vector) — recorded per-unit findings, not PasCard defects.

**DO** — const-operand + strict arms: CU-011 compiles (const signer/validity in arms); round 5 closes every arm via the unsatisfiable nobody signature (PAS-19(b)) — Donate, Withdraw and Reclaim all REJECT including source-valid inputs (continuation/conservation, the spent-lovelace goal gate and donor-filtered arithmetic are inexpressible in case arms); bad tag clean REJECT. CU-057 compiles (Claim arm fail-closed by evaluator fault: its 28-byte digest const can never equal a 32-byte sha256; Cancel arm fail-closes on the family fixture whose 2-field vesting layout cannot express its integer-first datum order; invalid tag clean REJECT). CU-021 compiles (Withdraw needs the same integer-first datum order — fail-closed on standard fixtures; Guess arm fail-closed as instantiated). The CABOL twins of CU-011/CU-057/CU-021 reject throughout (fuller crowdfund accounting; real preimage/signature checks against placeholder hashes; datum arity), and CU-116's CABOL translation is a purpose-MINTING policy script, a different validator role from the spending unit. CU-233 agrees on both sides (ACCEPT/REJECT identical).

**DO** — round-5 flat signer-plus-validity compositions (fixed pluc, correctly-shaped datums): CU-041/CU-208 (strict `StartsAfter` over a datum deadline plus the datum/beneficiary signer) ACCEPT with the signer present and the lower bound met, REJECT at the bound and with the wrong key — the translated beneficiary path is exact, the dropped owner path rejects here; CU-050 (inclusive `StartsAtOrAfter`) ACCEPTs at the bound, REJECTs below it and with the wrong key — exact on the translated Unlocking + PKH-owner reading, other modes unmapped; CU-154 (one signer plus two inclusive legs) ACCEPTs with both tranches met, REJECTs otherwise — exact in the fully-vested region, stronger elsewhere. Round 6: CU-042/CU-164/CU-211 keep the signer-plus-validity legs but are closed via the nobody signature — the release/claim amount checks (positivity, declared == releasable, vested/unclaimed cap) are inexpressible (no > or = form; PAS-34 has no -; value predicates cannot consume redeemer operands), so every spend REJECTs including source-valid releases. Same-byte CABOL outcomes differ by schema/role (CABOL accepts CU-041/CU-154/CU-208, rejects the others on its own datum layouts) — recorded per-unit, not PasCard defects.

**DO** — round-5 minting-case signer legs: CU-053 compiles. Round 6: all three arms keep their expressed legs but are closed via the nobody signature — the origin/node state-output legs (origin-node datum/value structure, covering-node order, validated node outputs/inputs, merged datum, burn-exactly-one) are inexpressible in case arms (PAS-30 DON'T; PAS-15(6)/(12)) — so every mint REJECTs including source-valid ones.

**DON'T** — still refused with the reason named: CU-201 (placeholder TxId, PAS-11), CU-170/172/174/175/182/205 (value predicates in case arms, PAS-22 DON'T), and unspellable datum shapes (e.g. CU-024/141/142 — CU-022's digest arm compiles, lane 88 r26; its state rows are partial, not refused). The round-4 entries for flat signer-plus-validity pairs (CU-041/042/050/154/164/208/211) and signer legs under a minting purpose (CU-053) are admitted since round 5 — field spelling is not a new leg, and PAS-11 amended keeps minting SignedBy sanctioned. (Round-1 P6 had listed CU-021 as stay-refused for an undeclared preimage; it declares `secret` 56-zero and is shape-identical to CU-057, so the faithful (3)+(4) composition compiles it — recorded as an anticipated finding, and its vectors sit in the DO rows above.)
