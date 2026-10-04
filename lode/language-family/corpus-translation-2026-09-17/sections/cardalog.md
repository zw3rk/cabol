# STYLE-GUIDE — CardaLog (`.clog`) idiomatic translation rules

Campaign: `lode/language-family/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`
T-06 (per plan §2.1, §3, §8 checklist A3/A4). Distilled from:

- the byte-locked fixture `test/family/locked_fc01/family_vesting_claim.clog`
  (sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`,
  recomputed this session; matches `test/family/locked_fc01/manifest.json:21`);
- the Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (sections `fc01-cardalog`, `cardalog` LD-D1–LD-D4, `coverage`);
- the canonical FC00–FC07 examples `examples/family/contracts/FC0*/cardalog/*.clog`;
- dossier `lode/language-family/dossier/09-CARDALOG-LANGUAGE-PLAN.md` (design
  context only — its "working syntax" sections are NOT locked surface);
- route evidence `lode/language-family/corpus-translation-2026-09-17/HARNESS.md`.

Cite rules as `CLG-nn` in work orders and reviews.

## Read first — two surface strata (plan §2.2)

1. **Locked target style — author to this.** The forms of the byte-locked fixture,
   plus authority-sanctioned supplemental forms (LD-D3 directive declarations,
   LD-D4 `pkh/1` constants, `traversal_bound/2`). Today's
   `dune exec cardalog -- check <file>` route still speaks the pre-lock surface and
   rejects the locked fixture (HARNESS.md baseline 2026-09-22: exit 1 with
   `CLOG-LC2-E-PARSE: <path>:1:33-1:33: invalid character '['`). `parse` is not a
   cardalog subcommand (exits 1 with `unknown command "parse"` usage error, not a
   diagnostic). An artifact using locked forms that the route rejects is
   `accepted-pending-route` (checklist A6) — never downgrade it to the old surface
   to satisfy today's route. (Correction record: Qwen round-2 review R2-F1,
   2026-09-22 — this item originally recorded the nonexistent `parse` route.)
2. **Pre-lock exemplars — idiom only.** The FC00–FC07 `cardalog/` files use older
   "m8-narrowing" (`:- context(Ctx).` + `script/2`, `datum/2`, …) and typed-residual
   styles pending migration; the authority records "No current CardaLog fixture uses
   the complete locked module and nested-head form" (authority §coverage). Cite them
   for layout, literal discipline, dispatch, and naming — **not** for entry/boundary
   spelling.

## Rules

### CLG-01 — Header: percent comments only; campaign provenance block first

**DO** comment with `%` to end of line, one `%` line per comment (every canonical
source does). Start the file with a `%` provenance block per checklist A1 (unit id,
corpus row id, upstream repo + pinned commit + path, source sha256, license,
campaign base commit, translation date, author lane id, reviewer id, script purpose).
Model the technical part of the header on
`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:1-3`:

```prolog
% FC05 vault — one Constr claim/cancel Horn program (marker: selected_claim/selected_cancel).
% Redeemer: Constr 0 [] Claim, Constr 1 [] Cancel. Spending Just-datum:
% Constr 0 [beneficiary bytes, custodian bytes, deadline int, minimum int].
```

and the single explanatory comment on
`test/family/locked_fc01/family_vesting_claim.clog:9`
(`% The head exposes the complete outer V3 path used by this validator.`).
**DON'T** use `/* … */`, `#`, or q-style slash comments: the only comment form in
the CardaLog surface is the percent comment (authority §cardalog: "lowercase
predicates and atoms, uppercase variables, comma conjunction, `:-` rules and
directives, periods, percent comments, and compound terms"). A foreign marker is
not a style nuance but a surface-legality violation (rubric 2).

### CLG-02 — File skeleton: locked directive order, one module per file

**DO** open with the locked fixture's directive skeleton
(`test/family/locked_fc01/family_vesting_claim.clog:1-7`):

```prolog
:- module(family_vesting_claim, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).

:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).
```

`module/2` first (name = the unit's lowercase snake identifier), then the
schema/relations module `cardano_plutus_v3`, then the contract's datum module,
then `plutus(v3)`, the entry export, and any traversal bounds.
**DON'T** drop or invent directives: no `:- import/1`, `:- include/1`, `:- uses/1`,
`:- purpose/1`, no host-language `import` lines (A7), and no second module in one
file — the module name is a locked piece of evidence (authority: "Their public
spellings, declaration order where grammatical, module names … are locked").

### CLG-03 — Entry point: `export_validator/1` plus a schema-checked clause head; purpose lives in the head

**DO** select the on-chain entry with `:- export_validator(claim/1).` (fixture:6)
and state the spending purpose structurally in the clause head via the imported
schema constructors `spending_script(_TxOutRef, just(...))` (fixture:14-15). The
entry is one predicate of one ground V3 context argument, `semidet`: a solution
accepts, no solution rejects (LD-D1). A non-Spending purpose or a `Nothing` datum
fails the head match — "ordinary clause failure", which *is* the rejection path.
**DON'T** invent purpose declarations (`:- purpose(spending).`) or dossier-draft
validator headers (`validator spend_vault(D : vault_datum, …) succeeds_with Proof :-`,
dossier 09 §13) — that syntax is not locked. Don't rely on naming either: "Entry
selection remains independent of the atom `claim`" (authority CardaLog boundary
gate) — only `export_validator/1` makes an entry; the name is free but should
describe the policy.

### CLG-04 — Datum and script-context access: deep patterns in the clause head, nothing else

**DO** expose the exact context path the policy uses as nested compound terms in
the head, bound by the imported schema module (fixture:10-17):

```prolog
claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(vesting_datum(Beneficiary, Deadline)))
    )
) :-
```

The schemas check tags/arities (context 0/3, Spending 1/2, Just 0/1, vesting datum
0/2, TxInfo 0/16) and the datum fields bind directly as variables. The pre-lock
example shows the same idea in its older spelling:
`datum(D, gift_datum(Beneficiary))` (`examples/family/contracts/FC07-gift-simple/cardalog/port.clog:6`).
**DON'T** invent accessors — there is no `field/3`, `datum_field/3`, `D.beneficiary`,
or positional `nth0/3` decode anywhere in the locked surface; and don't treat an
ignored position as unchecked: the fixture's `_TxOutRef` "ignored output reference"
is checked completely by the schema (LD-D1).

### CLG-05 — Ignored positions: named underscore variables, never rebound

**DO** write semantically named ignores exactly like the fixture: `_Redeemer`,
`_TxOutRef` (fixture:13-14). LD-D1: "named variables whose singleton warnings are
suppressed… None of these forms bypasses validation of its enclosing schema."
**DON'T** reuse a `_Foo` name to mean "anonymous again" — repetition *shares* the
variable under Prolog semantics (LD-D1); bare `_` is fresh each occurrence but is
less self-documenting; and never bind policy-bearing data to an underscore.

### CLG-06 — Signer check: imported relations, membership by unification

**DO** use the imported checked relation (fixture:18):

```prolog
    tx_signer(TxInfo, Beneficiary),
```

"Relations imported from `cardano_plutus_v3`, including `tx_signer/2` and
`tx_validity_start/2`, already carry checked signatures, modes, and determinism in
that module. A contract does not repeat them" (LD-D3). The pre-lock example states
the same membership idea as `signatories(Tx, Signers), member(Beneficiary, Signers)`
(`examples/family/contracts/FC01-vesting/cardalog/claim.clog:8`); on the locked
surface the imported relation is the spelling.
**DON'T** re-declare imported relations locally, scan TxInfo positions by hand, or
accept an atom/label as a signer without the relation call (see CLG-10).

### CLG-07 — Timing and deadlines: validity relations plus one comparison, after grounding

**DO** read the validity bound through the imported relation and compare once,
with both sides ground (fixture:19-20):

```prolog
    tx_validity_start(TxInfo, From),
    From >= Deadline.
```

Numeric policy bounds compare the same way: `tx_validity_lower(Lower), Lower >= 2000`
(`examples/family/contracts/FC06-htlc-hashlock/cardalog/refund.clog:12`); strict
"after the deadline" is a distinct checked view:
`tx_validity_strict_after(Deadline)` (`examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog:24`).
**DON'T** invent clock reads (`now/1`, `current_time/1`, `deadline_passed/1` do not
exist — time comes only from the transaction's validity fields), and don't order
comparisons before their variables are ground: "arithmetic before variables are
ground" is a tested located checker error (authority CardaLog boundary gate).
Only `tx_validity_start/2` is attested on the locked surface; other validity views
are pre-lock spellings — see CLG-15.

### CLG-08 — Conditionals and control flow: one clause per case; tag facts for redeemer dispatch

**DO** branch with alternative clauses and tag facts
(`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`):

```prolog
claim_tag(0).
cancel_tag(1).

selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).
selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).
```

then one policy clause per action (`fc05_claim/2`, `fc05_cancel/1`, dispatch.clog:22-23).
Alternative clauses are ordinary Prolog; a failing clause lets the next try (LD-D1).
**DON'T** use Prolog if-then-else `->`, disjunction `;`, cut `!`, `once/1`,
`findall/3`, or `forall/2`: the locked surface's ordinary Prolog form list is
"`module/2`, `use_module/1`, predicate indicators, directives, compound terms,
underscore-prefixed ignored variables, a clause, conjunction, and the final period"
(authority §fc01-cardalog), CardaLog is "a bounded typed policy Horn subset of
Prolog. Do not claim unrestricted Prolog or general SLD search" (LD-D1), and the
dossier v1 non-goals exclude cut outright (dossier 09 §4). None of these forms is
attested in any canonical `.clog` source (repo-wide grep, this session).

### CLG-09 — Multi-leg policies: dispatch clauses for tag-only redeemers, separate programs for payload-bearing redeemers

**DO** follow the family's recorded rule of thumb
(`examples/family/contracts/FC06-htlc-hashlock/cardalog/refund.clog:2-4`):

```prolog
% Mirrors the FC01 family pattern: claim and refund are separate residual
% programs, not redeemer-dispatched branches, because the claim leg reads
% the redeemer as preimage bytes.
```

Dispatch clauses (CLG-08) when the redeemer is only a constructor tag; separate
programs when a leg must pattern-match redeemer payload. The locked fixture
ignores the redeemer (`_Redeemer`) — a redeemer-pattern head is not attested on
the locked surface yet (CLG-15).
**DON'T** squeeze both legs into one clause with extra mode arguments, or drop a
leg: every purpose/branch of the source must appear (checklist A2/A9).

### CLG-10 — Facts: exact hex literals; `pkh/1` for key constants; no placeholder atoms

**DO** state policy constants as exact-length hex string facts, one per clause, as
`examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog:8-10` does
(comment, :2: "Exact 56-hex PaymentKeyHash literals (28 bytes); no teaching
a1/a2/a3 atoms"):

```prolog
authorized_signer("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3").
```

and 64-hex TxIds with their index
(`examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog:3`,
quoted in full):

```prolog
authority_spent("1111111111111111111111111111111111111111111111111111111111111111", 0).
```

On the locked surface, a payment-key constant
takes the typed constructor in a typed predicate position (FAM-2, LD-D4):

```prolog
beneficiary(
  pkh('070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3')
).
```

**DON'T** use free or placeholder atoms as identities: `beneficiary(ben).`
(`examples/family/contracts/FC05-vault-claim-cancel/cardalog/claim.clog:8`) and
`custodian(cust).` are teaching simplifications — FAM-2 rejects "a free atom used
as a payment key hash". And never unify where you mean to call: LD-D4's explicit
wrong example is `allow(Tx, Key) :- Key = beneficiary, tx_signer(Tx, Key).` — "it
unifies `Key` with the atom `beneficiary`. It does not call `beneficiary/1`."

### CLG-11 — Aggregates: functional `count/2` and `sum/3`, bounded and compared to policy

**DO** count or sum over a finite helper relation, then compare to the policy
bound (`examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog:13`):

```prolog
threshold_met(Count) :- count(present(_), Count), 2 <= Count.
```

and (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:22`):
`…, sum(tx_output(Ben, Amount), Amount, Paid), Paid >= Minimum, …`.
**Caveat:** `count/2`/`sum/3` are attested only on the pre-lock example surface;
the locked fixture itself demonstrates no aggregate form — an aggregate-bearing
artifact notes its pending-route status in `LIMITATIONS.md` (A6).
**DON'T** write the dossier draft forms — `Count = count { Signer | … }`
comprehensions, `value_sum{}`, `min/max`, `all/any`, `collect_set/collect_bag`,
`set<payment_key_hash, max 16>`, `bag relation … max 64` (dossier 09 §8, §10).
They are design working syntax, not locked surface — a needed-but-missing
aggregate is a capability gap (CLG-15), and any enumeration needs an explicit
bound (LD-D3 rejects "an enumeration without an explicit bound").

### CLG-12 — Modes and determinism of user-defined relations: Prolog-shaped directives, never Mercury

**DO** declare local helper relations with the authority-sanctioned directive
forms (LD-D3):

```prolog
:- predicate(tx_signer_candidate/2).
:- argument(tx_signer_candidate/2, 1, tx_info, in).
:- argument(tx_signer_candidate/2, 2, payment_key_hash, out).
:- determinism(tx_signer_candidate/2, nondet).
```

Signer tests are `in`/`semidet`; enumerators are `out`/finite `nondet` with a
bound. Imported relations and the exported entry need no local repetition (LD-D3).
**DON'T** import Mercury declaration syntax — `pred tx_signatory(payment_key_hash::out)
is nondet.` lines (as in `examples/family/contracts/FC02-hello-owner/cardalog/port.clog:2-5`
and FC03/FC05/FC06) are pre-lock spelling; LD-D3: "Use Prolog-shaped directives.
Do not import Mercury declaration syntax", and invariant 4 requires "that no
Mercury declaration grammar remains". No canonical `.clog` uses the directive
forms yet (repo grep) — they are authority-sanctioned supplemental forms, not
fixture-attested; note that in `LIMITATIONS.md` when used.

### CLG-13 — Traversal bounds: declare them; a numeric bound is policy, not tuning

**DO** declare the bound a rule's enumeration walks, as the fixture does
(fixture:7): `:- traversal_bound(tx_signer/2, signatories_of(1)).` — the structural
"signer bound ends at the signatory collection in argument 1 and does not cap its
length" (LD-D1). The plan prints the resolved bound; unknown, duplicate, unused,
or contradictory bounds are located errors (LD-D2).
**DON'T** add numeric caps as optimization hints: "A numeric bound is a
source-visible policy maximum, not an optimization hint. Lists above it fail
closed before relation evaluation" (LD-D1); and don't write the dossier draft
closure forms `within 8` / `closure role_reachable max_depth 8 over delegates/2`
(dossier 09 §11) — general recursion and closure operators do not exist yet (CLG-15).

### CLG-14 — Naming: Prolog conventions, policy-descriptive, no name-driven semantics

**DO** use lowercase predicates, atoms, and module names in snake_case
(`family_vesting_claim`, `tx_validity_start/2`, `fc05_claim/2`,
`selected_claim/1`, `threshold_met/1`, `authorized_signer/1` — fixture:1-7,
FC03:3-13, FC05 dispatch:12-23), uppercase variables carrying meaning
(`Beneficiary`, `Deadline`, `TxInfo`), and `name/arity` predicate indicators in
exports and directives. Name predicates after the policy they express, prefixing
the unit when it clarifies (`fc05_claim`, `fc06_refund`).
**DON'T** CamelCase predicates, use uppercase atoms, or let any name carry
semantics: "Entry selection remains independent of the atom `claim`" (authority
CardaLog boundary gate) and "Prolog compound terms do not gain global wire
meaning from their functor names" (authority §fc01-cardalog) — meaning comes only
from `export_validator/1`, the resolved schema imports, and the checker.

### CLG-15 — Expressibility gaps of the locked surface: record them, never invent syntax

A translation that needs any construct below records the exact missing construct
in the unit's `LIMITATIONS.md` (plan §3, A2, A10) and translates the expressible
subset faithfully. None of these appears in the locked fixture, the canonical
FC00–FC07 sources (repo-wide grep, this session), or — where noted — is explicitly
excluded by the authority/dossier:

| Missing construct | Status / evidence |
|---|---|
| cut `!` | excluded (dossier 09 §4); unattested in canonical sources |
| if-then-else `->`, disjunction `;`, `once/1`, `findall/3`, `forall/2`, `bagof/3`, `setof/3` | outside the locked ordinary-Prolog form list (authority §fc01-cardalog); unattested |
| negation `not/1`, `\+` | unattested on locked surface; stratified negation is dossier §9 design only |
| `assert/1`, `retract/1`, dynamic predicates, meta-call `call/1`, `=..`, cyclic terms | excluded (dossier 09 §4) |
| unrestricted recursion; closure forms `within 8`, `closure … max_depth` | dossier §11 draft; only `traversal_bound/2` exists (LD-D1/LD-D2) |
| inline schema declarations: `data x = x{…} deriving plutus_data.`, `set<T, max N>`, `bag<T, max N>`, `range<a,b>` | dossier §6 draft; datum schemas come only from imported datum modules (fixture:3) |
| dossier validator headers `validator name(D : T, …) succeeds_with Proof :-`; proof/witness terms | dossier §12–§13 draft; the entry is `export_validator/1` + clause head |
| aggregates beyond `count/2`, `sum/3` (`value_sum`, `min/max`, `all/any`, `collect_set/bag`, comprehension form) | dossier §10 draft; `count/2`/`sum/3` attested only pre-lock (FC03:13, FC05 dispatch:22) |
| `sha256_eq/2` (hashlock preimage check) | pre-lock FC06 surface only (`examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog:12,23`) → pending-route; note in `LIMITATIONS.md` |
| redeemer-pattern clause heads (policy-bearing redeemer) | locked fixture ignores the redeemer (`_Redeemer`, fixture:13); only tag-dispatch over pre-lock relations is attested (FC05/FC06 dispatch) |
| product schema modules (`cardano_plutus_v3`, per-contract `*_datum_v1`) | named as locked-surface imports but not yet resolvable product libraries at the campaign base commit (plan §2.2; authority Definition-of-done: schema modules "compile as products rather than test-only host fixtures") → A6 `accepted-pending-route` applies |

Never introduce syntax to close a gap — not Prolog extras, not another family
language's spelling (PasCard `PaymentKeyHash('…')`, BASIC `DIM … AS …`, COBOL
`PIC … USAGE PAYMENT-KEY-HASH`, q `[`…`]` application are all foreign and
rejected at located spans), and not a dossier draft form. If the gap is
disqualifying, the unit's disposition record says so (plan §3, §4.4).

---

## v1.1 additions (2026-09-23, post-pilot)

Added after the Stage 1 pilot and the T-17 whole-pilot review
(`reviews/pilot-t17/REVIEW.md`, verdict REVISE, all five blocking findings
applied). Numbering continues CLG-01..CLG-15.

### CLG-16 — Pinned helper mappings (per helper, not per language)

The boundary reading of a source time-fence helper is pinned BY THE HELPER,
never re-judged per cell or per language: this surface can spell both readings
(`From > …` vs `From >= …`, plus the distinct strict view), so the source
helper decides. Ground (T-17 F-1/F-2 and the thread-(a) adjudication,
`reviews/pilot-t17/REVIEW.md` §2 and §4a):

- vodka/cocktail `valid_after(t)` (sidan-lab/vodka **0.1.23**, the templates'
  aiken.lock pin) is **STRICT** on the effective lower bound F (`tx_validity_start/2`
  yields the closed lower bound `t`, LD-D1; open bounds normalize to `t + 1` ms):
  closed arm `b > t`, open arm `b >= t` ⇔ `b+1 > t`, non-finite → False — every
  finite arm reduces to `F > t`. Spell it **`tx_validity_strict_after/1`
  (pending-route, pre-lock attested FC06 `dispatch.clog:24`) or `From > …`
  over `tx_validity_start/2`**. DO (CU-041 `.clog:92-93`, r1/r2 ACCEPT):
  `tx_validity_start(TxInfo, From),` / `From > LockUntil.` DON'T: `>=` for
  this helper — one tick fail-open on the closed-bound class. `valid_before(t)`
  is the mirror image on the effective upper bound: `< t`.
- opshin `contains(make_from(d), r)` is **INCLUSIVE** — the whole validity
  range at or after `d`, `F >= d`. Spell the `>=` family: **`From >= Deadline`
  over `tx_validity_start/2`** (CU-112 `.clog:92-93`, r1 ACCEPT). Preserve the
  helper difference: the same datum deadline takes `>` (or the strict view)
  under vodka and `>=` under opshin.

Ground each mapping in the artifact's records with one citation: the pilot
review dossier (F-1/F-2), the CU-005/CU-041 strict precedents, and the pinned
corpus's own off-chain drivers, which state the strict requirement in terms
(`vesting/offchain/meshjs/vesting.ts:217,219` "invalidBefore strictly after
lockShortSlot", `lockShortSlot + 1`;
`vesting/offchain/pycardano/vesting.py:452,474` "validity_start must be
strictly after lock_until_slot (valid_after check)").

### CLG-17 — Posture ladder for inexpressible legs

When a source policy leg cannot be expressed on this surface, take the highest
rung of the ladder and record the choice: (a) **expressible-subset faithful
translation** — the default, as guarded clauses; (b) **fail-closed** — a
clause head no admissible context matches (ordinary clause failure *is* the
rejection path, CLG-03/LD-D1) — when the leg cannot be expressed and accepting
would authorize unverified state transitions; (c) **documented fail-open**
ONLY when the source's own leg is a no-op-ish accept this surface cannot
constrain (the CU-084 pascard bare-accept case). When the whole policy is
inexpressible, reject-all and no-export are permitted postures: reject-all as
the entry relation with a tag-fact ladder and no satisfying clause (the
CU-017 cardalog RecipientDeposit leg: tag fact kept, no clause selects it);
no-export as omitting `:- export_validator/1.`. Every LIMITATIONS language
section must state the net acceptance relation against the source — weaker /
stronger / "neither weaker nor stronger" — this language's CU-017 entry is the
pilot's model sentence ("Net acceptance relation (review round 1, F-2/C3):
neither weaker nor stronger than the source — not 'fail-closed' as the prior
text claimed"), forced in by round-1 review after a false fail-closed claim
(pilot-t17 §5). DON'T: leave a leg's direction implicit, or claim fail-closed
without the net relation sentence.

### CLG-18 — Row-subject selection rule for contract-free rows

When the pinned source defines no on-chain validator (off-chain tx builders,
native scripts, wallet drivers), render the strongest on-chain policy the row
actually contains — a native m-of-n script outranks a plain wallet-signature
leg — disclose the subject choice in the `%` provenance block and LIMITATIONS
together with the dropped alternative, and keep the choice consistent across
the unit's languages (the controller reconciles per unit). Recorded near-miss:
CU-032, where this language rendered the MultiSigWallet `Timelock.MOf`
m-of-n policy while two sibling languages rendered the single-owner wallet
leg — individually disclosed, but the unit told two policy stories (pilot-t17
§4b, thread (b)).

### CLG-19 — Campaign conventions (reviewer tokens, lane ids, parameter relocation)

1. The provenance block's reviewer field is written `queued` by lanes and
   filled ONLY by the controller, per A11/A12, after ACCEPT (pilot census
   S-7: 49/50 accepted artifacts correctly carried `queued`; never self-fill).
2. Lane ids are unit-based, `wave-<unit-slug>-cardalog`, matching
   coverage.jsonl; the pilot's CC-row-based `pilot-cc-NNNN-cardalog` header
   ids are retired (S-9).
3. A source validator parameter with no locked construct relocates to the
   decoded datum by default — the clause-head schema pattern gains the field,
   disclosed in the provenance block and LIMITATIONS as an
   instance/trust-model change (parameter selection moves to output-datum
   configuration). Where datum relocation would change the policy, the
   disclosed-placeholder alternative is the clauseless deployment fact: DO
   (CU-019 cardalog) extend the deployment relation `factory_owner/1` (CLG-10
   constant-fact pattern) with the header noting values are fixed at
   deployment and no hex literal is fabricated. DON'T: invent a `pkh/1`
   literal for an unknown parameter, or leave the parameter an unbound free
   atom.


---

## Gap-closure W1 stage additions (2026-10-03)

Applied verbatim from lane VL's REGISTER PROPOSAL (review-ACCEPTed;
full evidence in `lode/language-family/gap-closure-2026-10-03/lanes/VL-REPORT.md`).

Amendment to the **CLG-15** row in
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(replacing the "aggregates beyond `count/2`, `sum/3`" gap row's value
half; controller applies — this lane does not edit register files):

> **CLG-15 amendment (V-L, 2026-10-03) — bounded value relations
> (pending-route, checked in the reference model).** The imported
> `cardano_plutus_v3` set carries six checked value relations with fixed
> modes and determinism: `tx_output_value(Party, Cs, Tn, Qty)` (nondet,
> per-output token-asset enumeration; lovelace excluded),
> `tx_output_lovelace(Party, Amount)` (nondet), `tx_input_value/4`
> (nondet, input mirror), `tx_mint(Cs, Tn, Qty)` (nondet; negative Qty is
> a burn), `sum_output_asset(Party, Cs, Tn, Total)` and
> `sum_input_asset/4` (det, summed per-asset totals; **absent assets
> total zero**). Party is `payment_key_hash` (a `script` party awaits
> own-identity substrate). `currency_symbol` literals are exactly 56 hex;
> `token_name` literals 0–64 even-length hex. Every enumeration needs the
> relation's finite bound entry (CLG-13); arithmetic only after the Total
> is bound (CLG-07). Status: checked and reference-executed; **not yet
> lowered by a public CLI route** — artifacts using them are
> `accepted-pending-route` (A6).

Minimal DO example (`.clog`, pre-lock checkable module shape):

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred tx_output_value(payment_key_hash::out, currency_symbol::out, token_name::out, integer::out) is nondet.
pred sum_output_asset(payment_key_hash::in, currency_symbol::in, token_name::in, integer::out) is det.
pred paid_min(integer::out) is semidet.
paid_min(Total) :- sum_output_asset(beneficiary, 'abab…(56 hex)', 'beef', Total), Total >= 2000000.
```

DON'T counter-example:

```prolog
% DON'T: unground key (sums need a ground Party/Cs/Tn), and DON'T:
% min/max or value_sum{} aggregates (still CLG-15 dossier drafts), and
% DON'T: sum over an already-summed relation.
over_paid(M) :- sum_output_asset(P, Cs, Tn, M).            % unbound key — CLOG-E2301
biggest(M) :- value_sum{tx_output_value(_, _, _, Q) => M}. % dossier draft — foreign
twice(X) :- sum(sum_output_asset(ben, Cs, Tn, T), T, X).   % double aggregation — CLOG-E2617
```


---

## Gap-closure W1 stage additions (2026-10-03)

Applied verbatim from lane RL's REGISTER PROPOSAL (review-ACCEPTed;
full evidence in `lode/language-family/gap-closure-2026-10-03/lanes/RL-REPORT.md`).

Amendment to `sections/cardalog.md` — CLG-15 row (controller applies;
verbatim ready to paste). Replace the row

> | redeemer-pattern clause heads (policy-bearing redeemer) | locked fixture ignores the redeemer (`_Redeemer`, fixture:13); only tag-dispatch over pre-lock relations is attested (FC05/FC06 dispatch) |

with:

> | redeemer-pattern clause heads (policy-bearing redeemer) | typed pre-lock route: `constr_redeemer(Tag, Field…)` (RL-1 below); locked-surface in-head form still pending route (CLG-04 head spelling) |

and append a new rule after CLG-08 (numbering as CLG-08a until the
controller renumbers; proposed id **CLG-20**). The paste block below is
fenced with four backticks so the inner ```prolog block stays verbatim
(round-1 review F7):

````markdown
### CLG-20 — Redeemer payload binding: `constr_redeemer(Tag, Field…)` (typed route; pending locked-surface route)

**DO** declare the payload schema as the relation's own declaration and open
each entry clause with the schema goal; the tag is a `integer::in` pattern
position (a non-negative literal), the payload fields are positional
`integer::out` / `payment_key_hash::out` variables, and `_`-prefixed fields
are the CLG-05 ignores (still schema-checked, LD-D1):

```prolog
pred constr_redeemer(integer::in, payment_key_hash::out, integer::out) is semidet.
pred claim(payment_key_hash::out) is semidet.

claim(Who) :- constr_redeemer(1, Who, Deadline), tx_signatory(Who),
              tx_validity_lower(L), L >= Deadline.
```

One clause per action (CLG-03); a tag mismatch fails the clause and lets the
next try; a redeemer with the wrong field count or a field that does not
decode at its declared schema type rejects fail-closed. Consume a bound
field only after it binds (CLG-07): the deadline of the validity comparison
and the key of `tx_signatory/1` are the sanctioned consumers.

**DON'T** put a variable in the tag position expecting it to bind (the tag
is a pattern; CLOG-E2902), enumerate a field whose schema term is not
`integer::out` or `payment_key_hash::out` (CLOG-E2900), mix pattern clauses
with plain heads on one entry predicate (CLOG-E2906), or keep the CLG-09
"separate programs for payload-bearing redeemers" rule of thumb as
mandatory — it is superseded AS AN OPTION by this form; the tag-fact ladder
(CLG-08/CLG-09) stays sanctioned for tag-only redeemers. On the locked
surface (module skeleton + `script_context(…)` heads) the in-head spelling
of this pattern is still CLG-15-pending-route; do not hand-write the locked
head form into typed-route artifacts.
````
