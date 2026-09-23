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
   DO (CU-019 `.pascard:37-44` with the typed `const owner`; CU-029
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
   `.pascard:40`) `const owner: PaymentKeyHash =
   "00000000000000000000000000000000000000000000000000000000";` with the
   header stating it is an instantiation placeholder, not a source value.
   DON'T: invent a key hash, or leave the parameter an undeclared free
   identifier (PAS-08 DON'T).
