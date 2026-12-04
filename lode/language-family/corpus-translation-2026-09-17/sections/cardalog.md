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

Lane 94 r28 (ADDENDUM 12(8)/12(1)) generalizes the width law beyond
keys: a txid position takes only a 64-hex literal (32 bytes), a
currency-symbol / script-hash / datum-hash position only a 56-hex
literal (28 bytes), a token-name position only an even-length hex
literal (0-32 bytes). A valid spelling decodes to the same bytes on
every route (facts, heads, joins, `=`, library relations, helper
chains, aggregates, negation); anything else compile-time-known —
wrong-width literals, integers, atoms, `pkh/1` of another width —
refuses at check time (`CLOG-E3014`). Payment-key slots keep
FAM-2/`CLOG-E3011`/`CLOG-E3012`; integers at typed positions keep
the `CLOG-E3010` nominal law.

### CLG-11 — Aggregates: functional `count/2` and `sum/3`, bounded and compared to policy

**DO** count or sum over a finite helper relation, then compare to the policy
bound (`examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog:13`):

```prolog
threshold_met(Count) :- count(present(_), Count), 2 <= Count.
```

and (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:22`):
`…, sum(tx_output(Ben, Amount), Amount, Paid), Paid >= Minimum, …`.
**Route status (L2a, residual-closure 2026-10-05):** the base
`cardalog check` route carries the bounded aggregates on the locked
module surface. The locked fixture itself still demonstrates no aggregate
form; lowering remains accepted-pending-route (A6) — `cardalog compile`
still refuses locked modules.
**DON'T** write the dossier draft forms — `Count = count { Signer | … }`
comprehensions, `value_sum{}`, `min/max`, `all/any`, `collect_set/collect_bag`,
`set<payment_key_hash, max 16>`, `bag relation … max 64` (dossier 09 §8, §10).
They are design working syntax, not locked surface — a needed-but-missing
aggregate is a capability gap (CLG-15), and any enumeration needs an explicit
bound (LD-D3 rejects "an enumeration without an explicit bound").

**Amendment to CLG-11 (residual-closure R1 lane L2A, 2026-10-07).**
**Check-route aggregate law (L2a).** The counted goal of
`count(G, Total)` / `sum(G, Value, Total)` is an ordinary relation call in
an aggregate-local scope: outer bindings flow in as filters, and G's own
Out bindings never leak outward. `Total` (and the sum total) is a fresh
named integer variable — never `_`, never already bound (`CLOG-E3019`) —
except that it may be produced by the clause's own declared Out head
variable (the FC03 producer shape). The exemption is **single-produce**:
each declared Out head variable may be the result of at most one
aggregate goal in the clause; a second aggregate producing into the same
head variable is NOT sanctioned by this law. (Recorded laxity, R1 review:
the current checker exempts head Out variables unconditionally
(`src/cardalog/locked_surface.ml:1360`), so
`twice(N) :- count(item(_), N), count(item(_), N).` checks clean today;
nothing executes on this well-formedness route — compile still refuses
locked modules (A6) — and the checker tightening to first-producer-only
is routed to the lowering stage.) The `sum` value is a fresh variable
occurring exactly once in G at an integer Out column (`CLOG-E3020`); an
In or non-integer column refuses. Empty enumerations count zero and sum
zero — each aggregate goal yields exactly one result (det). Aggregating
over a relation defined by another aggregate rule refuses
(`CLOG-E3021`); counted goals count as call edges for the acyclicity and
traversal-bound gates; `count`/`sum` stay reserved against user
definitions (`CLOG-E3006`), and the check manifest records every
aggregate's goal, relation, and position.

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
   disclosed-placeholder alternative is the deployment-parameter fact
   `:- param(p/n)` (CLG-28; user decision ADDENDUM 6(4), 2026-11-17): DO
   (CU-019 cardalog) declare the deployment relation `:- param(factory_owner/1)`
   (CLG-10 constant-fact pattern) with the header noting values are fixed at
   deployment and no hex literal is fabricated; the value itself arrives only
   from the deployment sidecar (`--params`, SUB-PARAM-1). A called relation
   with no clauses is the located
   `CLOG-E3013` error, which names the sanctioned `:- param(p/n)` form.
   DON'T: invent a `pkh/1` literal for an unknown parameter, leave the
   parameter an unbound free atom, or spell a deployment value as a dummy
   clause (e.g. `1 = 0`): the dummy prunes the guarded legs at compile
   time instead of checking the deployed value. Exception: CU-125's
   arity-2 unported-logic helpers (`claim_increment/2`, `recover_outputs/1`)
   are not deployment values and stay explicit-empty (lane 91 r9).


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
> `token_name` literals 0–64 even-length hex; the empty spelling `""`
> decodes to the empty byte string (the ledger allows an empty token
> name — DEBT-CLG-EMPTY-TOKEN-NAME, closed 2026-10-24). Every enumeration needs the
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


---

## Gap-closure W2 stage additions (2026-10-03)

Applied verbatim from lane I-L's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/IL-REPORT.md`).
Renumbered CLG-20 (as drafted) → CLG-32 (controller, 2026-10-13: the
drafted number collided with RL's CLG-20, which keeps it).

Amendment to the **CLG-15** gap table in
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
plus a new sanctioned rule **CLG-32** (numbering continues CLG-19;
controller applies — this lane does not edit register files):

> **CLG-15 amendment (I-L, 2026-10-03) — own-script identity row closed.**
> The "self-identity" expressibility gap is closed at the checked relation
> level: the imported `cardano_plutus_v3` set now carries
> `own_script_hash/1` and the script-party at-script relations. Status:
> checked and reference-executed; **not yet lowered by a public CLI route**
> — artifacts using them are `accepted-pending-route` (A6).

> **CLG-32 — Own-script identity and credential equality (checked
> relations, pending-route).** The running validator's own Plutus V3
> script credential is a typed value, never a literal and never a label
> hash: `pred own_script_hash(script_hash::out) is semidet.` binds it from
> the transaction context. `script_hash` quoted literals are exactly 56
> hex (28 bytes) and decode to the payload, so a datum-declared credential
> (a ground fact over a user-declared `(script_hash::in)` relation, or the
> literal itself as a ground In key) joins a context-derived credential
> bytewise by value — uppercase and lowercase hex spellings are the same
> credential. "Outputs at MY script" are the script-party probes
> `tx_output_at_script(S, A)`, `tx_output_lovelace_at_script(S, A)`,
> `tx_output_value_at_script(S, Cs, Tn, Q)`, `tx_input_value_at_script/4`
> (nondet; `S` is the ground credential key), and the summed det views
> `sum_output_asset_at_script(S, Cs, Tn, Total)` /
> `sum_input_asset_at_script/4` (absent assets total zero). Declared
> signatures are exact (CLOG-E2590..E2594, E2620..E2657); an In credential
> nothing bound is a located scheduling error (CLOG-E2301); a `script_hash`
> never equals a `payment_key_hash` (CLOG-E2004).

Minimal DO example (`.clog`, pre-lock checkable module shape):

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred own_script_hash(script_hash::out) is semidet.
pred tx_output_value_at_script(script_hash::in, currency_symbol::out, token_name::out, integer::out) is nondet.
pred role_script(script_hash::in) is semidet.
role_script("aa11…(56 hex)").            % datum-declared credential constant
claim(Own, Q) :- own_script_hash(Own), role_script(Own),
                 tx_output_value_at_script(Own, Cs, Tn, Q), Q >= 1.
```

DON'T counter-examples:

```prolog
% DON'T: invent the identity as a literal or a label-derived hash (FAM-2).
own_script_hash("aa11…").                          % source fact over a reserved relation — CLOG-E2508
% DON'T: enumerate where you mean to join (Out columns need fresh variables).
at_mine(A) :- tx_output_at_script(Own, A).         % Own unbound In key — CLOG-E2301
% DON'T: span one variable across credential types.
bad(X) :- own_script_hash(X), tx_signatory(X).     % script_hash ≠ payment_key_hash — CLOG-E2004
% DON'T: a wrongly-widthed credential literal.
role_script("aa11").                               % 2 bytes, not 28 — CLOG-E2013
```

## 8. Full-tree run record and after-pin

Final verification runs at the committed lane HEAD (all serialized, shared
dune cache):

```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1     # exit 0
$ DUNE_CACHE=enabled direnv exec . dune exec test/cardalog/test_own_script_identity.exe
Ran: 24 tests in: 0.15 seconds.
OK
$ DUNE_CACHE=enabled direnv exec . dune runtest test/cardalog -j 1   # exit 0; zero FAILED lines
$ DUNE_CACHE=enabled direnv exec . dune exec test/cardalog/test_ox_h11_installed_client.exe
Ran: 2 tests in: 5.75 seconds.
OK
$ DUNE_CACHE=enabled direnv exec . dune test -j 1      # exit 1 — five suites, all pre-existing
```

**Full-tree `dune test -j 1` is red at HEAD — and identically red at the
pristine branch base `ac04a625e`; the failures are pre-existing and outside
the lane's ACL.** The five failing suites live in `test/backend`,
`test/pascard`, and the Blaster tree. Dependency check: `test/backend`
suites link `cabol.backend cabol.cps cabol.uplc cabol.common
cabol.parser` (no `cabol.cardalog`); `test/blaster_theorem_keywords` links
`cabol_parser cabol.blaster`; the pascard suites link the pascard package.
Demonstrated on a clean detached checkout of the branch base `ac04a625e`
(serialized base build, `DUNE_CACHE=enabled … -j 1`), running the same
five executables with `OUNIT_RUNNER=sequential`:

| Suite | Lane HEAD | Base `ac04a625e` (clean) |
|---|---|---|
| `test/backend/test_constant_provenance` | FAILED (2 failures / 10) | FAILED (4 errors / 10) |
| `test/backend/test_cps_producer_seams` | FAILED (6 errors / 18) | FAILED (11 errors / 18) |
| `test/pascard/test_threshold_v2` | FAILED (1 failure / 19) | FAILED (4 failures / 19) |
| `test/pascard/test_flagship_envelope` | FAILED (1 failure / 16) | FAILED (1 failure / 16) |
| `test/blaster_theorem_keywords` | FAILED (1 failure / 7) | FAILED (1 failure / 7) |

Failure counts vary between runs of these suites without any code change
(2 vs 4, 6 vs 11, 1 vs 4 — the same variance V-L recorded at its W1 base,
where this identical failing set was first documented), so per the
scheduling law they are recorded as pre-existing and environment-sensitive,
not chased inside this lane. `test/cardalog` — the lane's ACL — is fully
green at HEAD, and the prescribed `dune build -j 1` is green tree-wide.

---

Applied verbatim from lane D-L's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/DL-REPORT.md`).

Amendment to the **CLG-15** gap table in
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(adding the datum-read row beside the value-relation amendment; controller
applies — this lane does not edit register files):

> **CLG-15 amendment (D-L, 2026-10-03) — output-datum / continuation
> reads (pending-route, checked in the reference model).** The imported
> `cardano_plutus_v3` set carries three checked datum-read relations over
> the raw Constr datum a tx output carries:
> `tx_output_datum(Party, Tag)` (nondet; one row per datum-bearing
> output), `tx_output_datum_integer(Party, Tag, Index, Value)` and
> `tx_output_datum_bytes(Party, Tag, Index, Value)` (semidet keyed reads;
> the inline declared field type is the relation's own spelling — the
> stand-in until the shared `*_datum_v1` schema products resolve, per the
> pending-route row above). **Fail-closed law:** a read demanding a datum
> shape the output does not carry — missing (Nothing) datum, wrong tag,
> out-of-arity index, wrong field type — has no row, so the goal fails and
> the policy fails closed at the read, never a silent default. The
> fixture law is order-insensitive: a party's datum rows are totaled
> across the whole outputs-datum fixture list, at most one datum per
> output (violations are located `CLOG-E2632`). Tag/index
> must be non-negative literals or bound variables (negative literals are
> located check errors, in rule bodies and top-level query goals alike). Equality joins over read values go through an
> `In` position of a second relation (the CLG-10 fact pattern); Out
> columns are fresh-only. Party is `payment_key_hash`; every enumeration
> needs the relation's finite bound entry (CLG-13); comparisons only after
> the field variable is bound (CLG-07). Status: checked and
> reference-executed; **not yet lowered by a public CLI route** —
> artifacts using them are `accepted-pending-route` (A6).

Minimal DO example (`.clog`, pre-lock checkable module shape; the
escrow-ladder vesting continuation):

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred tx_output(payment_key_hash::out, integer::out) is nondet.
pred tx_output_datum(payment_key_hash::out, integer::out) is nondet.
pred tx_output_datum_integer(payment_key_hash::in, integer::in, integer::in, integer::out) is semidet.
pred advance(integer::out) is semidet.
advance(NextDeadline) :-
  tx_output_datum(Continuation, Tag),
  tx_output_datum_integer(Continuation, Tag, 1, NextDeadline),
  NextDeadline >= 2000.
```

DON'T counter-examples:

```prolog
% DON'T: demand a datum shape without checking it exists — the read fails
% closed (policy failure), it never defaults:
assume_advanced(D) :- tx_output_datum_integer(nobody, 0, 0, D).   % no datum ⇒ no solution
% DON'T: negative tag/index literals (malformed read, located error):
bad(V) :- tx_output_datum_integer(contract, -1, 0, V).            % CLOG-E2633
% DON'T: rebind an Out column to join two reads (non-fresh output, CLOG-E2301):
pays_to(A, B) :- tx_output_datum_bytes(A, 0, 0, O),
                 tx_output_datum_bytes(B, 0, 0, O).               % state it through an In-position fact instead
```

---

Applied verbatim from lane T-L's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/TL-REPORT.md`).
Renumbered CLG-20 (as drafted) → CLG-33 (controller, 2026-10-13: the
drafted number collided with RL's CLG-20, which keeps it).

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(controller-owned file; the lane does not edit registers). Numbering
continues CLG-01..CLG-19 as a v1.2 addition.

---

### v1.2 additions (2026-10-04, gap-closure W2)

Numbering continues CLG-01..CLG-19; cite the new rule as CLG-33.

**CLG-33 — Validity upper bound: the readable finite end and the
strict/inclusive fences.** The interval's UPPER half is read through the
imported checked views after grounding, mirroring CLG-07; the closed bound
`t` means "valid through t" (bounds are POSIX ms; reject-on-malformed, no
defaults). Ground (WO-T-L semantics; the CLG-16 helper-mapping law extended
to the upper half):

- **Inclusive upper fence** — `tx_validity_end(E), E <= Deadline` (the
  opshin-`contains`-family reading: accepts at the tick `u = t`). DO
  (T-L route semantics, `E <= 500` with `u = 500` accepts):

  ```prolog
  pred tx_validity_end(integer::out) is semidet.
  pred inclusive(integer::out) is semidet.
  inclusive(E) :- tx_validity_end(E), E <= 500.
  ```

- **Strict upper fence** — `tx_validity_strict_before(t)` (the vodka
  `valid_before(t)` reading, strict `< t` on the effective upper bound):
  accepts exactly when `u < t`; at `u = t` it rejects. Preserve the helper
  difference (CLG-16 law on the upper half): the same datum deadline takes
  `E <= t` under the inclusive helpers and `tx_validity_strict_before(t)`
  under the strict helpers.

  ```prolog
  pred tx_validity_strict_before(integer::in) is semidet.
  pred strict() is semidet.
  strict() :- tx_validity_strict_before(500).
  ```

- **The infinite-upper-bound corner is fail-closed**: when the interval's
  upper bound is infinite, `tx_validity_end` binds nothing (exactly zero
  rows — never a sentinel value, never a clock read) and
  `tx_validity_strict_before(t)` is FALSE for every `t`. A fence demanding
  a finite bound never passes on missing data.

DON'T: hand-roll the strict reading as `E <= t` for a strict helper — at
`u = t` that is the recorded one-tick fail-open class (CU-112 family); the
same deadline takes `E <= t` only under an inclusive helper. DON'T compare
before grounding (the planner refuses with a located no-mode-safe-schedule
error naming the unbound variable). DON'T negate the computed fence —
`not tx_validity_strict_before(D)` is a located scheduling refusal
(CLOG-E2301 "negative goal over a computed relation"; round-2 review F2: a
computed relation materializes no rows, so its negation has no inspectable
absence — before the refusal it evaluated vacuously TRUE for every bound).
Spell the complement positively instead: "the deadline has not passed" is
the inclusive reading `tx_validity_end(E), E >= t`. DON'T default a missing
or malformed bound — an upper-bound fixture with no exact
`tx_validity_end` / `tx_validity_strict_before` declaration is a located
CLOG-E2512, and the locked-surface corpus spelling is the arity-2
`tx_validity_end(TxInfo, End)` (CL-07 shape), which corresponds 1:1 to the
route's unary `tx_validity_end`.

**CLG-15 amendment**: the register row "no validity upper bound" (and the
`strict-upper-infinite-fences` entries it fed) is retired for this surface —
the constructs above are the sanctioned spellings; remaining CLG-15 rows are
unchanged.

---

---

Applied verbatim from lane M-L's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/ML-REPORT.md`).

Amendment to the **CLG-15** table in
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(amending the arithmetic half of the expressibility-gap list; controller
applies — this lane does not edit register files):

> **CLG-15 amendment (M-L, 2026-10-04) — integer arithmetic evaluation
> builtins (pending-route, checked in the reference model).** Rule bodies
> may evaluate integer arithmetic with the reserved builtins
> `mul(Left, Right, Product)`, `div(Left, Right, Quotient)`, and
> `mod(Left, Right, Remainder)`. Both operands are ground before the goal
> (CLG-07: bound variables or integer literals); the result is a fresh,
> unbound Integer variable the goal binds, which a later `>=`/`<=`
> comparison consumes. `div` truncates toward zero and `mod` is the
> remainder of that truncating division — the sign of the remainder
> follows the dividend, and `(A div B)·B + (A mod B) = A` always holds
> (the `quotientInteger`/`remainderInteger` pair; the floor pair is not
> cardalog's `div`/`mod`). A literal zero divisor is refused at check
> time; a zero divisor that only appears at runtime rejects fail-closed
> with a located diagnostic — never a default value. The names
> `mul`/`div`/`mod` are reserved (no user declarations or facts under
> them). Arithmetic is integers only (CBL-25). Status: checked, planned,
> and reference-executed; **not yet lowered to residual UPLC by a public
> CLI route** — artifacts using them are `accepted-pending-route` (A6).

Minimal DO example (`.clog`, pre-lock checkable module shape):

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred price(integer::out) is nondet.
pred qty(integer::out) is nondet.
pred fee_paid(integer::out) is semidet.
price(500).
qty(3).
fee_paid(Fee) :- price(P), qty(Q), mul(P, Q, Fee), Fee >= 1000.
```

DON'T counter-examples:

```prolog
% DON'T: arithmetic before grounding (CLG-07), negated arithmetic,
% reused results, literal-zero divisors, or reserved-name declarations.
bad(Qty, F) :- mul(P, Qty, F).            % P unbound — CLOG-E2911
no(Q) :- not div(10, 2, Q).               % negated — CLOG-E2910
twice(P) :- mul(2, 3, P), mul(4, 5, P).   % P not fresh — CLOG-E2912
blowup(Q) :- div(10, 0, Q).               % literal zero — CLOG-E2913
pred mul(integer::in, integer::in, integer::out) is det.  % reserved — CLOG-E2915
ratio(X) :- ?- div(X, 2, Y).              % queries defer — CLOG-E2916
% DON'T: floats or exponentiation (CBL-25; no pow builtin exists), and
% DON'T: import Prolog is/2 (X is P * Q is not cardalog).
```

---

## Gap-closure Q-R stage additions (2026-10-04)

Applied verbatim from lane QR-cardalog's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/QRcardalog-REPORT.md`).


Verbatim-ready for
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(controller applies; this lane does not edit register files).

````markdown
### CLG-21 — The base `check` route accepts the locked module surface (route landing, 2026-10-04)

**DO** author locked-form artifacts against the fixture skeleton and run
`cardalog check FILE`: the base route accepts the locked module surface —
`:- module/2` first, `:- use_module(cardano_plutus_v3).` (+ optional datum
module), `:- plutus(v3).`, `:- export_validator(name/1).`,
`:- traversal_bound(rel/arity, signatories_of(k)).` (LD-D2: unknown,
duplicate, contradictory, and unused bounds are located `CLOG-E3005`
errors), LD-D3 declaration directives, schema-checked nested compound heads
(`CLOG-E3007`), the imported `cardano_plutus_v3` relation set with
mode-flow grounding (`CLOG-E3009`), strict `From > t` (CLG-16),
`pkh('…')` constants, ground facts, and the CLG-17(b) no-clause
reject-all entry posture. Acceptance renders a
`cardalog.locked.manifest.v1` manifest; `compile` still refuses locked
modules (`CLOG-LOCKED-ROUTE`) — artifacts remain `accepted-pending-route`
(A6) for lowering. DO treat a datum constructor's field types as pinned by
their checked uses across the file; a conflicting use is a located
`CLOG-E3010`.

Minimal DO example (checks clean, exit 0):

```prolog
:- module(family_vesting_claim, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).

:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(vesting_datum(Beneficiary, Deadline)))
    )
) :-
    tx_signer(TxInfo, Beneficiary),
    tx_validity_start(TxInfo, From),
    From >= Deadline.
```

**DON'T** read this as lowering: `cardalog compile` on a locked module is a
final `CLOG-LOCKED-ROUTE` refusal (A6), so never claim a locked-form
artifact "compiled" until the lowering route lands. DON'T call a declared
`::in` deployment relation with a fresh variable to produce its value
(the CU-136/CU-212 class — `CLOG-E3009`; declare the producer `::out`,
LD-D3 — or bind the variable from the context head before the goal; both
sanctioned fixes and their mode law are CLG-24), and DON'T expect `not/1`, `count`/`sum`, `mul`/`div`/`mod`,
expression arithmetic (`a + b`), `<`, or non-spending purposes — compound
constructors (`minting_script(…)`) or bare atoms (`minting`, `certifying`,…; both are located `CLOG-E3007` on the purpose position) — to check; each
is still a located refusal on this route (pending-route, CLG-15), most
notably the CLG-16 `< t` strict-upper mirror, which 11 corpus rows
(Marlowe family, CU-204) currently cannot spell through the route because
the typed route's `<` contract is pinned by an existing test — routing `<`
is a queued controller decision, not a lane omission. DON'T (yet) rely on
bare or quoted atoms as relation arguments: they are currently accepted
unpinned on the check route (round-2 disclosure, report §6.9); a follow-up
register row should pin argument constants (integers, strings,
`pkh('…')`).
````

— QR-cardalog lane worker (GLM-5.3-Flash), 2026-10-04.

## Gap-closure W3 stage additions (2026-10-05)

Applied verbatim from lane XR-cardalog's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/XRcardalog-REPORT.md`). Numbering as drafted: CLG-22
(continues the Q-R row's CLG-21 above). Controller note
(collision resolved, 2026-10-13): the register carried three entries
numbered CLG-20. Lane RL's redeemer-payload binding keeps CLG-20; lane
I-L's own-script identity is renumbered CLG-32 (renumbered CLG-20 (as
drafted) → CLG-32) and lane T-L's validity upper bound is renumbered
CLG-33 (renumbered CLG-20 (as drafted) → CLG-33). Cite each by its
current number.


Verbatim-ready for
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(controller applies; this lane does not edit register files).

Amendment to the **CLG-15** gap row (the cardalog bullet in the per-language
gap list):

> **CLG-15 amendment (X-R, 2026-10-05) — rewarding purpose boundary
> (pending-route, checked in the reference model).** The "no non-spending
> purpose constructors" gap no longer holds for the REWARDING half at the
> checked relation level: the imported `cardano_plutus_v3` set carries the
> reserved rewarding family `reward_pubkey_credential/1`,
> `reward_script_credential/1`, `tx_pubkey_withdrawal/2`,
> `tx_script_withdrawal/2`, and `withdrawal_count/1` (rule CLG-22 below).
> The locked-surface in-head spelling (`rewarding_script(...)` beside
> `spending_script(...)` in a `script_context` head) is still the QR-banked
> located refusal — pending-route, unchanged.

New rule (numbering continues the register's CLG-21):

````markdown
### CLG-22 — The rewarding purpose boundary: the stake credential and the
withdrawals view (checked relations, pending-route)

**DO** state a REWARDING policy with the reserved rewarding family — each
relation is an exact registry-enforced declaration, and the reward
credential comes from the transaction context only (FAM-2), never a
literal:

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred reward_pubkey_credential(payment_key_hash::out) is semidet.
pred tx_pubkey_withdrawal(payment_key_hash::in, integer::out) is semidet.
pred beneficiary(payment_key_hash::in) is semidet.
beneficiary("3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c").
pred claim(integer::out) is semidet.
claim(A) :- reward_pubkey_credential(P), beneficiary(P),
            tx_pubkey_withdrawal(P, A), A >= 2000.
```

- The purpose head is **per credential kind**:
  `reward_pubkey_credential(P)` binds the stake credential the REWARDING
  ScriptInfo pays when it is a pubkey credential;
  `reward_script_credential(S)` (`script_hash::out`, semidet) is the
  script twin. The wrong kind has **no row** — the policy fails closed, it
  never re-types a credential.
- Equality against a datum-declared credential is the CLG-10 fact join
  over a quoted typed constant; the join is **bytewise** on the decoded
  28-byte payload (uppercase and lowercase hex spellings are the same
  credential; `payment_key_hash` and `script_hash` never span one
  variable, CLOG-E2004).
- The withdrawals view is keyed, not enumerated:
  `tx_pubkey_withdrawal(P, A)` / `tx_script_withdrawal(S, A)` (In
  credential, Out integer lovelace, semidet — the withdrawals map holds at
  most one entry per stake credential) give the presence probe and the
  claimed lovelace in one goal; `withdrawal_count(N)` (`integer::out`,
  semidet) is the transaction-level count. An absent fixture (a
  non-rewarding context, or no withdrawals in the context model)
  materializes zero rows for every view — no default credential, amount,
  or count.

**DON'T** define any of the five relations in source (facts or rule heads
are the located `CLOG-E2508` reserved-definition refusal — the reward
identity is never fabricated), DON'T call a keyed withdrawal probe with an
unbound In credential (the `CLOG-E2301` scheduling refusal — bind it from
the reward head or a quoted constant first), DON'T expect a
`rewarding_script(...)` head constructor on the locked route (still the
located non-spending-purpose refusal there; the family is the checked
route's spelling), and DON'T demand a `det` count over the withdrawals
view — `withdrawal_count/1` is semidet and an absent context fails the
clause, it never reports a default 0. Status: checked and
reference-executed; **not yet lowered by a public CLI route** — artifacts
using the family are `accepted-pending-route` (A6).
````

— XR-cardalog lane worker (GLM-5.3-Flash), 2026-10-05.

residual-closure R1 lane L1 (2026-10-07), reviewed ACCEPT, merged; CLG-23 as drafted.

### CLG-23 — Derived-fence comparisons and the strict-upper mirror on the locked route (recorded pending-route postures, 2026-10-07)

**DO** state a time fence over a DERIVED value (a sum of datum fields or
deployment values) only as its faithful spelled comparison — e.g.
`From > EndReveal + Delta` — and record the row pending-route, exactly
like the strict-upper `<` mirror class: the locked route refuses infix
arithmetic at the lexer and takes `mul`/`div`/`mod` only as typed-route
goal-builtins, so a helper-fact decomposition is sanctioned ONLY when
every operand is a deployment constant (then state the precomputed fence
as a ground helper fact, one fact per fence, CLG-10 pattern). DO record
the unblocking stage in the unit's LIMITATIONS: the queued controller
arithmetic/`<`-routing decision for the locked route, plus the aggregate
landing where the same leg rides `count`/`sum`.

```prolog
    % DO (recorded pending-route): faithful sum fence, operands datum-bound
    tx_validity_start(TxInfo, From),
    From > WaitTime + LockTime.
    % DO (route-legal today): constant operands only — precompute the fence
    vault_fence(9600).                       % deployment constants summed at authoring time
    tx_validity_start(TxInfo, From),
    From > Fence,
    vault_fence(Fence).
```

**DON'T** drop a sum operand to make the route pass — `From > LockTime`
for `From > WaitTime + LockTime` is the recorded one-tick-plus fail-open
class (CLG-16's law on the upper half extended to derived fences), and a
leg whose check is load-bearing may not be failed open (CLG-17(c) is only
for no-op-ish source legs). DON'T fail the leg closed (CLG-17(b)) merely
to flip a coverage row green while the queued routing decision is pending
— a spelled faithful comparison stays the artifact's honest state.
**DON'T** mask the strict-upper mirror `From < t` as `From <= t` (the
CLG-16 one-tick fail-open); the mirror waits for the same queued decision
(see the CLG-21 `<` note), or for a `tx_validity_strict_before/1` twin of
the strict-after relation on this route.

Minimal DO example: the CU-039 FINALIZE clause as written today
(`examples/corpus-idiomatic/cardano-2026-08-29/CU-039-…/CU-039-….clog:173-178`,
route-rejected, recorded pending-route). DON'T counter-example: the same
clause with `From > LockTime.` — route-green, policy-weaker, refused by
this rule.

residual-closure R1 lane L2B (2026-10-07), reviewed ACCEPT, merged; renumbered CLG-23 (as drafted) → CLG-24.

### CLG-24 — Deployment-relation modes: filter `::in` vs producer `::out`, goal order decides

**DO** give each deployment-parameter relation `:- param(p/n)` (CLG-19.3,
CLG-28) the mode its use needs, and
order each clause so every `::in` argument is bound before its goal (`CLOG-E3009`):

- the relation **filters a context-derived value** (a deployed key among the tx's
  signers) — declare `::in` and let the context goal bind first:
  (CU-212 accept/refund/settle, route-verified exit 0; the CU-136 `campaign_owner/1`
  shape)

  ```prolog
  tx_signer(TxInfo, Seller),
  deployed_seller(Seller).
  ```

- the relation **produces a deployment value no context goal carries** (a deadline, a
  price) — declare `::out` and consume the bound variable downstream (the CLG-21
  producer fix; CU-136 `campaign_deadline/1` / `campaign_collection_deadline/1`,
  route-verified exit 0):

  ```prolog
  deployed_price(Price),
  tx_output(Seller, Paid),
  Paid >= Price.
  ```

A `:- param` `::out` producer with no sidecar value compiles only the curried
audit form, which is not deployable — the fail-closed posture is unchanged
by the mode declaration (SUB-PARAM-1: hash-after-apply or nothing).

**DON'T** call a `::in` deployment relation with a fresh variable to fetch its value
(located `CLOG-E3009` at the call span; route-verified:
`CLOG-E3009: ...:24:21-24:27: In argument 1 of `deployed_seller` is not bound before
this goal (variable `Seller`)`), **DON'T** consume a variable before the producer goal
that binds it (`CLOG-E3009: ...:26:5-26:9: comparison operand `Paid` is not bound
before this goal`; route-verified), and **DON'T** silence the first by flipping the
mode of a relation that genuinely filters a bound key — flip only what is genuinely
produced, reorder what is genuinely consumed (CLG-12/LD-D3: the declaration states the
relation's meaning, not the schedule's convenience).

Minimal complete DO module (route-verified: `dune exec cardalog -- check` exit 0,
manifest rendered):

```prolog
:- module(l2b_mode_law_example, [spend/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).

:- plutus(v3).
:- export_validator(spend/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% Filter: the deployed seller is a signer test over a context-bound key.
:- predicate(deployed_seller/1).
:- argument(deployed_seller/1, 1, payment_key_hash, in).
:- determinism(deployed_seller/1, semidet).
% Producer: the deployed price is a value no context goal carries.
:- predicate(deployed_price/1).
:- argument(deployed_price/1, 1, integer, out).
:- determinism(deployed_price/1, semidet).

spend(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(vesting_datum(Beneficiary, _Deadline))))
) :-
    tx_signer(TxInfo, Beneficiary),
    tx_signer(TxInfo, Seller),
    deployed_seller(Seller),
    deployed_price(Price),
    tx_output(Seller, Paid),
    Paid >= Price.
```

### CLG-25 — CLOG-LOCKED-ROUTE lowering posture (recorded-with-design)

residual-closure R2 lane CL (2026-10-08), reviewed ACCEPT, merged; renumbered CLG-24 (as drafted) → CLG-25 (bc4de9f39 moved the tail past the lane's fork). Appended to CLG-21's posture as drafted.

**Amendment to CLG-21 (the route landing row).**

**Lowering posture after R2 (residual-closure 2026-10-05, lane CL):**
`cardalog compile` still refuses locked modules (`CLOG-LOCKED-ROUTE`,
located at the skeleton line) — the gate closes recorded-with-design.
The refusal is honest, not incidental: the datum constructor tags are
not pinned by check (types only, CLOG-E3010; schema modules remain
non-resolvable per CLG-15), and the imported relation registry's
on-chain semantics exist only inside per-shape hand ports. The recorded
redesign is mode-directed walk generation over the registry, staged as:
(1) datum-module products pinning constructor tags + field types;
(2) the 22-relation semantics table pinned per relation (validity
infinite-bound rows, script-credential rows at pkh columns, OutputDatum
variants, redeemer-tag source, own-script-hash derivation, at-script
keying, traversal-bound lowering law); (3) the `locked_lowering`
stratum in `src/cardalog/` on the `Residual_sc_fragment` legs + the
`leaf_term` seam, with aggregates as folds (empty → 0/0) and the
single-produce tightening enforced at lowering; (4) the sanctioned flip
— locked fixtures compile (exit 1→0), the seven off-check pins flip for
lowered modules, COMMON-LAWS mirrored at stage exit. Until stage (4),
any claim that a locked-form artifact compiled is false (CLG-21 DON'T
unchanged).

Minimal DO example (the posture, unchanged — the fixture checks clean and
records A6):

```prolog
:- module(family_vesting_claim, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).
claim(script_context(TxInfo, _Redeemer,
      spending_script(_TxOutRef, just(vesting_datum(Beneficiary, Deadline))))) :-
    tx_signer(TxInfo, Beneficiary),
    tx_validity_start(TxInfo, From),
    From >= Deadline.
```

DON'T counter-examples (what this posture refuses):

```prolog
% DON'T: widen the compile route to locked modules without the schema
% products — a lowerer that hard-codes vesting_datum's on-chain tag invents
% a wire semantic no checker law or product pins (the accept-by-bypass
% class this row records).
% DON'T: read the recorded redesign as license to claim a locked module
% "compiles" before stage (4) — compile still refuses (CLOG-LOCKED-ROUTE),
% and artifacts remain accepted-pending-route (A6).
```

residual-closure R3 lane ML (2026-10-08), reviewed ACCEPT, merged; CLG-26 as
drafted, with its CLG-15 amendment block below.

Amendment to the **CLG-15** gap row (the cardalog bullet in the
per-language gap list):

> **CLG-15 amendment (M-L, 2026-10-08) — minting purpose boundary
> (pending-route, checked in the reference model).** The "no non-spending
> purpose constructors" gap no longer holds for the MINTING half at the
> checked relation level: the imported `cardano_plutus_v3` set carries
> the reserved minting family `mint_policy_id/1`, `tx_mint_asset/3`, and
> `mint_asset_count/1` (rule CLG-26 below). The locked-surface in-head
> spelling (`minting_script(...)` beside `spending_script(...)` in a
> `script_context` head) is still the QR-banked located refusal —
> pending-route, unchanged.

### CLG-26 — The minting purpose boundary: the policy id and the keyed
mint view (checked relations, pending-route)

**DO** state a MINTING policy with the reserved minting family — each
relation is an exact registry-enforced declaration, and the policy id
comes from the transaction context only (FAM-2), never a literal:

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred mint_policy_id(currency_symbol::out) is semidet.
pred tx_mint_asset(currency_symbol::in, token_name::out, integer::out) is nondet.
pred authority(currency_symbol::in) is semidet.
authority("abab…(56 hex)").                          % the deployment's own policy id
pred one_shot() is semidet.
one_shot :- mint_policy_id(P), authority(P),
            tx_mint_asset(P, Token, Q), Q >= 0.
```

- The purpose head is **the policy id**:
  `mint_policy_id(P)` binds the PolicyId the MINTING ScriptInfo carries
  (`currency_symbol::out`, semidet — one row for a minting context, zero
  rows for a non-minting or absent context: the policy fails closed, it
  never fabricates an identity). Equality against a deployment-declared
  policy id is the CLG-10 fact join over a quoted typed constant;
  the join is **bytewise** on the decoded payload (uppercase and
  lowercase hex spellings are the same policy; a `currency_symbol` and a
  `payment_key_hash` never span one variable, CLOG-E2004).
- The mint view is **keyed, not enumerated**: `tx_mint_asset(P, T, Q)`
  (In policy, Out token name + integer quantity, nondet — a mint map may
  carry many token names under one policy) gives the presence probe, the
  asset name, and the quantity in one goal; a negative quantity is a
  burn. It reads the same mint map `tx_mint/3` (V-L) enumerates; the
  In-keyed policy column is what lets the head's policy state the join
  (an Out column would demand a fresh variable and could not). Call it
  only with a bound key — the head variable or a quoted constant
  (otherwise the `CLOG-E2301` scheduling refusal).
- `mint_asset_count(N)` (`integer::out`, semidet) is the
  transaction-level count of distinct minted assets. An absent mint
  fixture materializes zero rows for every view — no default policy id,
  asset, or count; an explicitly empty map counts zero.

**DON'T** define any of the three relations in source (facts or rule
heads are the located `CLOG-E2508` reserved-definition refusal — the
policy identity is never fabricated), DON'T expect a
`minting_script(...)` head constructor on the locked route (still the
located non-spending-purpose refusal there; the family is the checked
route's spelling), DON'T demand a `det` count — `mint_asset_count/1` is
semidet and an absent context fails the clause, it never reports a
default 0 — and DON'T use a bare `_` in a typed-route goal (the located
`CLOG-E2011`; name the ignored token column `_Tn`, CLG-05's convention).
Status: checked and reference-executed; **not yet lowered by a public
CLI route** — artifacts using the family are `accepted-pending-route`
(A6).

Minimal DO example (verified in this lane through the library check
surface `Cardano_relations.analyze_source` — the CLG-22 evidence shape:
checks clean, and under a minting-policy + mint-map fixture the reference
executor yields exactly one `issued` solution):

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred mint_policy_id(currency_symbol::out) is semidet.
pred tx_mint_asset(currency_symbol::in, token_name::out, integer::out) is nondet.
pred mint_asset_count(integer::out) is semidet.
pred issued() is semidet.
issued :- mint_policy_id(P), tx_mint_asset(P, _T, Q), Q >= 0,
          mint_asset_count(N), N >= 1.
```

DON'T counter-example:

```prolog
% DON'T: fabricate the policy identity (FAM-2), key the view unbound,
% or cross the policy nominal with a signer nominal.
mint_policy_id("3c3c…").                              % reserved — CLOG-E2508
any_asset(T, Q) :- tx_mint_asset(Unbound, T, Q).      % unground In key — CLOG-E2301
clash :- mint_policy_id(P), tx_signatory(P).          % currency_symbol ≠ payment_key_hash — CLOG-E2004
```

residual-closure R3 wave-2 lane XL (2026-10-08), reviewed ACCEPT, merged; CLG-27 as drafted, with its CLG-15 amendment block below.

Amendment to the **CLG-15** gap row (the cardalog bullet in the
per-language gap list):

> **CLG-15 amendment (XL, 2026-10-08) — certifying/voting/proposing
> purpose boundaries (pending-route, checked in the reference model).**
> The "no non-spending purpose constructors" gap no longer holds for any
> purpose at the checked relation level: the imported `cardano_plutus_v3`
> set carries the reserved minting family (CLG-26) and now the reserved
> certifying, voting, and proposing families — `cert_kind/1`,
> `cert_pubkey_credential/1`, `cert_script_credential/1`,
> `voter_role/1`, `voter_pubkey_credential/1`,
> `voter_script_credential/1`, `proposal_action/1`, and
> `proposal_deposit/1` (rule CLG-27 below). The locked-surface in-head
> spellings (`certifying_script(...)` beside `spending_script(...)` in a
> `script_context` head) are still the QR-banked located refusal —
> pending-route, unchanged.

### CLG-27 — The certifying, voting, and proposing purpose boundaries:
the certificate, the voter, and the proposal (checked relations,
pending-route)

**DO** state a CERTIFYING, VOTING, or PROPOSING policy with the reserved
purpose-head family — each relation is an exact registry-enforced
declaration, and every identity comes from the transaction context only
(FAM-2), never a literal:

```prolog
pred cert_kind(integer::out) is semidet.
pred cert_pubkey_credential(payment_key_hash::out) is semidet.
pred authority(payment_key_hash::in) is semidet.
authority("3c3c…(56 hex)").                 % the deployment's own authorizer
pred delegate_registered() is semidet.
delegate_registered :- cert_kind(_K),
                      cert_pubkey_credential(P), authority(P).

pred voter_role(integer::out) is semidet.
pred voter_pubkey_credential(payment_key_hash::out) is semidet.
pred committee_voted() is semidet.
committee_voted :- voter_role(_R), voter_pubkey_credential(_P).

pred proposal_action(integer::out) is semidet.
pred proposal_deposit(integer::out) is semidet.
pred funded_proposal() is semidet.
funded_proposal :- proposal_action(_A), proposal_deposit(D), D >= 1.
```

- **Which certificate**: `cert_kind(K)` binds the TxCert constructor tag
  the CERTIFYING ScriptInfo carries; `cert_pubkey_credential(P)` /
  `cert_script_credential(S)` bind the certificate's credential payload
  under its kind (a V3 TxCert carries exactly one credential; the
  wrong-kind view has no row and the policy fails closed). Equality
  against a deployment-declared authority is the CLG-10 fact join over a
  quoted typed constant; the join is **bytewise** on the decoded 28-byte
  payload (uppercase and lowercase hex spellings are the same key).
- **Which voter**: `voter_role(R)` binds the Voter constructor tag
  (committee-hot / DRep / stake pool); `voter_pubkey_credential(P)` /
  `voter_script_credential(S)` bind the voter's key payload. A
  stake-pool voter's bare pool key hash rides the pubkey view (the same
  28-byte pubkey-domain bytestring at the ScriptInfo data level).
- **Which proposal**: `proposal_action(A)` binds the GovAction
  constructor tag; `proposal_deposit(D)` binds the deposit (a Coin —
  non-negative).
- Every view is **semidet** and identity-from-context only: a
  non-matching context materializes zero rows and the clause fails —
  no default certificate, voter, or proposal is ever fabricated.

**DON'T** define any of the eight relations in source (facts or rule
heads are the located `CLOG-E2508` reserved-definition refusal), DON'T
expect a `certifying_script(...)` / `voting_script(...)` /
`proposing_script(...)` head constructor on the locked route (still the
located non-spending-purpose refusal there; the families are the checked
route's spelling), DON'T demand a `det` head view — an absent context
fails the clause, it never reports a default tag — and DON'T span one
variable across an integer tag and a credential nominal (the located
`CLOG-E2004`).
Status: checked and reference-executed; **not yet lowered by a public
CLI route** — artifacts using the families are `accepted-pending-route`
(A6).

Minimal DO example (verified in this lane through the library check
surface `Cardano_relations.analyze_source` — the CLG-22/CLG-26 evidence
shape: checks clean, and under a certifying fixture the reference
executor yields exactly one `certified` solution):

```prolog
pred cert_kind(integer::out) is semidet.
pred cert_pubkey_credential(payment_key_hash::out) is semidet.
pred certified() is semidet.
certified :- cert_kind(K), K >= 0, cert_pubkey_credential(_P).
```

DON'T counter-example:

```prolog
% DON'T: fabricate the certificate identity (FAM-2) or cross the
% integer tag nominal with a signer nominal.
cert_kind(2).                              % reserved — CLOG-E2508
clash :- cert_kind(P), tx_signatory(P).    % integer ≠ payment_key_hash — CLOG-E2004
```

---

residual-closure R4-P1 lane R4P1L (2026-10-13), reviewed ACCEPT, merged; CLG-28 as drafted, with the reviewer's application-time correction applied: the `BE-PARAM-AUDIT` warning fires at the compile invocation — through the CLI a canonical PARAM-declaring source is refused earlier and finally (`CLOG-CANONICAL-PARAM`, fail-closed), not printed for sidecar-less param sources as the report's §1 wording had it.

### CLG-28 — Deployment parameters: `:- param(name/1).` facts and the
canonical `PARAM name/1.` carrier; values ride the sidecar, never source

**DO** declare a compile-time script parameter as a unary deployment
fact — in a locked module the directive `:- param(fee_pkh/1).` (the
CU-111 deployment-extended clauseless-relation pattern, CLG-19.3
lineage), in a canonical program the statement `PARAM min_total/1.`
The declaration carries the NAME ONLY: the value is deployment
configuration supplied at compile time from the sidecar referenced by
`cardalog compile FILE --params deployment.json`
(`{"params":[{"name":"…","data":"<plutus-data cbor hex>"}]}`,
SUB-PARAM-1), applied to the LEADING binder pre-optimize; the APPLIED
INSTANCE (leading binder removed, `ctx` last) is the only deployable
artifact and its hash is the deployment hash. A declaration without a
sidecar value compiles the curried audit form with a `BE-PARAM-AUDIT`
warning at the compile invocation — not deployable (hash-after-apply
or nothing); through the CLI a canonical PARAM-declaring source is
refused earlier and finally (`CLOG-CANONICAL-PARAM`), fail-closed.
Body calls type by use (`fee_pkh(Required)` binds `Required` to the
deployed value). On the canonical residual sum-threshold route the
declared parameter's value is the comparison bound; exactly one
parameter per program, and `PARAM` conflicts with `THRESHOLD`, `FORBID`,
`RULE`, `:- threshold(N).`, and `MODE HOST-FOLD`. Locked modules with
params check (`declared_params` in the manifest) and, since lane 91 r9
(user decision ADDENDUM 6(4)), compile on the locked route: with a
sidecar the applied instance is the deployable artifact, without one
the curried audit form (CLG-25 "does not lower" is superseded for
param modules). Every artifact at default and -O1 loads in the pinned
evaluator (lane 91 r9b depth guard). DON'T: spell a
parameter VALUE in source or comments (that fabricates a constant —
the CLOG-19.3 DON'T and the FAM-2 placeholder-mutation failure; a
source clause for a param relation is the located `CLOG-E3023`
refusal); declare a non-unary param (one parameter carries ONE Data
value); declare a reserved/imported relation as a param
(`CLOG-E3022`); pass a key hash, policy id, or script hash as a
parameter value (identity literals are unsanctioned in source AND
sidecars — FAM-2: identity still arrives only from the script context
at runtime, CU-225); deploy or hash the curried audit form; or bind
parameters in non-declaration order.

Minimal DO (locked module, `cardalog check`):

```prolog
:- module(cu111_opshin_example_simple_script, [validate_script/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(validate_script/1).
:- param(deployed_require_after/1).
validate_script(
    script_context(TxInfo, _Redeemer, _ScriptInfo)
) :-
    tx_validity_start(TxInfo, From),
    deployed_require_after(Before),
    From >= Before.
```

(= CU-111's artifact with its two clauseless deployment relations
declared as the param they already were; deployment supplies
`deployed_require_after`'s timestamp through the sidecar instead of an
out-of-band extension.)

DON'T counter-examples:

```prolog
:- param(fee/2).              % non-unary — one parameter carries one Data value (parse refusal)
:- param(fee_pkh/1).
fee_pkh('ba79...56hex').      % source clause for a deployment fact — CLOG-E3023 (SUB-PARAM-1)
                              % and a fabricated identity literal — FAM-2
```

```prolog
payment(10).
THRESHOLD 25.
PARAM min_total/1.            % two bounds — conflict refusal (drop THRESHOLD or drop PARAM)
```

---

residual-closure R4-P2 lane R4P2L (2026-10-13), reviewed ACCEPT, merged; CLG-28 amendment as drafted.

### CLG-28 (amendment, R4-P2 corpus re-expression) — sidecar files ride
next to the artifact; identity-valued parameters stay clauseless

**DO** name a corpus unit's deployment sidecar
`<unit-id>.deployment.json` beside the translated artifact (e.g.
`CU-039-…-vault-aiken.deployment.json` next to the `.clog`), content
exactly the SUB-PARAM-1 contract
`{"params":[{"name":"…","data":"<plutus-data cbor hex>"}]}` — names
matching the artifact's declared param list exactly (exact case); the
file is the compile-time deployment input, never read by the check
route, and its `data` values are configuration (integers, timestamps,
thresholds), never identity. **DO** keep a key-hash/policy-id-valued
parameter on the clauseless deployment-fact convention (CLG-19.3) even
where a `:- param(name/1).` declaration is spellable — SUB-PARAM-1
forbids identity literals in source AND sidecars, so such a parameter
can never be sidecar-bound; declaring it only produces a permanently
audit-form binder. Correction (lane 91 r9b, user decision ADDENDUM 6(4)):
that "stay clauseless" holds only for UNCALLED relations — a called
relation with no clauses is the located `CLOG-E3013` error, so a called
identity-valued deployment relation (e.g. CU-019 `factory_owner/1`)
is declared `:- param` like any other deployment value. **DO** re-express a recorded-gap artifact's
sidecar-bindable parameters as declared `:- param/1` facts even while
another census class blocks the route: the declaration checks clean
(manifest `declared_params`), and the refreshed note names the one
remaining blocker. DON'T: inline a sidecar value into the artifact or
its comments (the FAM-2 placeholder-mutation failure); bind a key hash,
policy id, or script hash through the sidecar; flip a row on a
declaration whose route still refuses for an unrelated recorded class —
the flip condition is route exit 0 on the applied instance, and a
pending-route blocker (the A+B arithmetic class, the strict-upper `<`
fence) keeps the row recorded-gap with its note naming exactly that.

Minimal DO (the CU-039 pattern this wave landed):

```prolog
:- param(vault_wait_time/1).        % declared deployment fact (CLG-28)
vault_owner(Owner).                 % identity-valued: stays the clauseless
                                    % deployment relation (SUB-PARAM-1)
From > WaitTime + LockTime          % still the recorded arithmetic blocker
```

with `CU-039-….deployment.json` =
`{"params":[{"name":"vault_wait_time","data":"190e10"}]}` beside it.

DON'T counter-example:

```prolog
:- param(vault_owner/1).            % legal declaration — but its value is a
                                    % key hash; the sidecar may never carry
                                    % it, so this binder can never leave
                                    % audit form. Keep vault_owner/1
                                    % clauseless (CLG-19.3) instead.
```

---

residual-closure R4 census lane R4MV (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; CLG-29 as drafted (final id equals the draft id). Application-time presentation correction: the proposal's bold title is rendered as a register heading, with a blank line before the body. Application-time semantic corrections: the checked/reference implementation counts mint-fixture rows without token-name deduplication, source definitions refuse CLOG-E2508, and the DO example binds a fresh output variable before comparing the count.

### CLG-29 — The per-policy mint census: `mint_policy_asset_count/2`.

The CLG-26 minting family gains the per-policy census at the checked
level: `pred mint_policy_asset_count(currency_symbol::in, integer::out)
is semidet.` — for a GROUND policy key, the number of DISTINCT decoded
token names under that decoded policy key (a burn entry counts; a policy
absent from the mint fixture has NO row — the clause fails closed, never
a default 0 row; an absent mint fixture materializes zero rows).
The In-keyed policy column follows the `tx_mint_asset` law (CLG-26:
call only with a bound key and a fresh output variable — `CLOG-E2301`
otherwise); the count is computed from the shared mint fixture (the same
rows `tx_mint/3` enumerates), deduplicated on the canonicalized
(policy, token) atoms exactly like `mint_asset_count/1` — repeated
spellings of one canonical key count once, never inflated. Reserved
definition (defining it in source is `CLOG-E2508`);
status: checked and reference-executed, accepted-pending-route (A6),
the family's standing status.

User decision 2026-10-24 (DEBT-RC-CLG-MINT-COUNT): the distinct-token
meaning is intended — on chain the mint map holds each (policy, token)
once, so model and chain agree on every mint fixture the checker accepts.
Empty token names are accepted (DEBT-CLG-EMPTY-TOKEN-NAME, closed
2026-10-24): `Checked.decode_hex_nominal_literal` maps the `token_name`
spelling `""` to the empty byte string, so mint/output/input fixture
rows, quoted `token_name` literals in rules and source facts, and ground
`token_name` keys in every keyed mint/value view model the ledger-legal
empty name; the shared `Hex.decode` contract is unchanged and still
refuses empty input for every other nominal (policy ids, hashes,
addresses), and odd-length, non-hex, and 33-byte token names still fail
with `CLOG-E2513`/`CLOG-E2013` exactly as before. The 2026-10-13
row-counting implementation is superseded; both counts share
one deduplication helper (`distinct_mint_asset_keys` in
`src/cardalog/cardano_relations.ml`) so they cannot drift again.

```prolog
pred mint_policy_asset_count(currency_symbol::in, integer::out) is semidet.
pred one_name() is semidet.
one_name :- mint_policy_asset_count("3c3c…(56 hex)", N), N >= 1, N <= 1.
```

DON'T: call with an unbound In key (CLOG-E2301), or expect a 0 row for
an absent policy (the absence IS the failure).

---

residual-closure R4 census lane R4PI (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; renumbered CLG-29 (as drafted) → CLG-30. Posture entry: it records the positional-I/O posture and sanctions nothing new. Application-time presentation correction: the proposal's bold title is rendered as a register heading and DO is placed in its own paragraph.

### CLG-30 — Positional I/O posture: no positional Horn spelling.

DO:
state positional source logic as fail-closed clause absence (CLG-17)
naming the positional form in the recorded gap; the locked relation
families expose no `nth0/3`, no `safe_list_at`, no indexed context
access (CLG-15). DON'T: introduce a positional relation
(`transaction_input_at/3` is unattested) or decode a redeemer-carried
index against a list — tag facts record the constructor, never the
position.

---

residual-closure R4 census lane R4BS (2026-10-13), reviewed ACCEPT by gpt-6.1-sol (round-4 review after fix rounds 1 to 3), merged; renumbered CLG-29 (as drafted) → CLG-31. Amends CLG-15 (the old entry is not edited). Application-time editorial corrections: the report's language label is removed from the proposal title, and the report-local R4BS census-record pointer is expanded to lode/language-family/residual-closure-2026-10-05/lanes/R4BS-dispositions.json with sentence rewrapping.

### CLG-31 — amendment to CLG-15 (the byte-op class, named).

**CLG-15 amendment (gap census entry):** the byte-operation class —
bytearray.concat, byte slicing/take/drop, byte length/index, big-endian
decode, byte ordering as a builtin relation — is recorded under CLG-15's
record-never-invent law; byte equality rides the bytewise decoded-payload
joins (landed). The R4BS census record
(lode/language-family/residual-closure-2026-10-05/lanes/R4BS-dispositions.json) names the unblocking condition per
row: a register decision adding byte builtins to the relation surface.

DO (record the byte leg as a gap; the locked fixture plus a gap comment
checks green: `cardalog check clg_do.clog` prints the locked manifest JSON,
exit 0):

```
) :-
    % GAP (CLG-31): the beneficiary key-length check is not spelled; byte length has no locked relation.
    tx_signer(TxInfo, Beneficiary),
```

DON'T: invent a byte relation. `bytes_length(Beneficiary, 28),` as a body
goal refuses: `cardalog check clg_dont.clog` prints `cardalog check:
CLOG-E3008: clg_dont.clog:19:5-19:34: unknown relation `bytes_length/2`: not
an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`,
not a declared deployment fact (`:- param/1`), and not defined by a clause in
this module`, exit 1.

---

explicit-purpose follow-up (2026-10-13): user ruling of 2026-10-13 (lode/language-family/explicit-purpose-2026-10-12/DECISION.md, "PasCard rulings of 2026-10-13" and "Sidecar value rule in the other languages"); implemented by Claude Sonnet 5.5 agents, verified by the controller (Claude Opus 5.5) with value probes and the full test gate; CLG-28 amendment.

### CLG-28 (amendment, sidecar value type) — a bound parameter value is an integer

Every CardaLog deployment parameter is read as an integer (the bound of
the policy, through `unIData`). A value bound to a parameter that is not
integer Data is now refused with the code `BE-PARAM-TYPE` where the library
route binds the values (`Surface.compile`); no artifact is produced. This
replaces the earlier reading that any Data "rides the channel" into the
integer slot: the channel still carries Plutus Data only, and the value in
it must be an integer. The diagnostic has no sidecar location at this
seam, because the seam receives bound values and not the sidecar text.
Nothing else changes: `cardalog compile` still refuses every canonical
`PARAM` source (`CLOG-CANONICAL-PARAM`), and locked modules still refuse
`:- param` at compile (`CLOG-LOCKED-ROUTE`).

DO: bind an integer, for example `{"params":[{"name":"min_total","data":"1819"}]}`.

DON'T: bind a byte string, a list or a map:
`[BE-PARAM-TYPE] parameter 'min_total' must be an integer (CardaLog reads every parameter as an integer), but the sidecar value is a byte string`.

---

cost research, strictness equalization (ruling 1 of 2026-10-13), lane family/eq-cardalog (2026-10-14), author grok-4.7, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/eq-cardalog/REVIEW.md`: REVISE; `REVIEW-R2.md`: ACCEPT), merged; CLG-34 (the lane proposed the text without a number). The second sentence group (ownership of the record) is added from the review: the first round's check could be changed or switched off by another imported module. The reviewer ran the DO and the DON'T on the fixed compiler.

### CLG-34 — The spending boundary validates the spent output reference

A locked spending clause checks the spent output reference as the library
record `tx_out_ref` (`src/cardalog/lib/cardano_plutus_v3.clog`): Plutus
constructor 0 with two fields, bytes then integer. The check runs when the
spending script info is decoded, also when the clause does not read the
fields. A different constructor tag, a different field count, or a field
of the wrong Data kind ends in the script error term. The byte length and
the integer value are not part of the check: an empty transaction id and a
negative index pass.

The record and the kinds of its fields come from the schema that owns the
matched library boundary. A scalar or a constructor with the same name in
another imported module does not change the check and does not switch it
off, in either import order. A program in which the ownership of the
record cannot be resolved is refused at compile time with the located
diagnostic `CLOG-E3103`; it never compiles to an unchecked boundary.

Scope: the locked route (`spending_script(...)` heads lowered by
`src/cardalog/locked_lower_common.ml`). The older canonical surface
(`script(Ctx, spending(_Ref, just(D)))`, `residual_sc_narrowing`) does not
share this lowering and has no such check; the FC00 to FC07 CardaLog ports
are on that surface. A head that never decodes the spending script info is
not checked.

DO: `go(script_context(_Tx, _R, spending_script(_Ref, _D))).` accepts
`Constr 0 [bytes, integer]`, including empty bytes with index -1.

DON'T: expect `Constr 1 [tx id, index]`, `Constr 0 [tx id, index, extra]`,
an integer in place of the record, an integer id or a bytes index to pass:
each ends in the error term.

---

residual-closure strictness work, round 2 (rulings 5, 9 and 16 of 2026-10-14), lane family/eq-cardalog, author grok-4.7, reviewed by gpt-6.1-sol in four rounds (`lode/critical-review/cost-autoresearch/eq-cardalog/REVIEW-ID.md`: REVISE, four changes; `REVIEW-ID-R2.md` and `REVIEW-ID-R3.md`: REVISE, unsound sharing across clause alternatives; `REVIEW-ID-R4.md`: ACCEPT), merged; CLG-35 (the proposal had no number). Application-time corrections: the closure-tag difference to PasCard is replaced by the ruled common law (two table rows removed; the negative-tag row stays as an observation under the old evaluator); the parity claim names both evaluators.

**CLG-35 — The locked boundary checks the records and scalars a clause matches.** Parity with PasCard is the fixture's 118 rows only. Beyond that fixture CardaLog keeps its own law.

> A locked spending clause (`:- module`, lowered by the locked route) checks Data on the paths it matches:
> 1. On a boolean clause, before every unwrap of a matched constructor, list, integer, or bytes value, the script tests the Data kind. A declared `bytes(N)` width is checked at that unwrap. A mismatch is the script's explicit error term, not a builtin fault.
> 2. A matched record is checked for its constructor tag and its exact field count. The end of the list is tested before every head or tail step.
> 3. This total check is the matched boolean constructor, the matched scalar, and a list whose element is `bytes(N)`. It is not a claim about every Data value in the context.
> 4. Closure admits only the declared tags: opened (0) and closed (1). A closed finite bound yields that instant. An opened finite bound yields the next instant. Any other closure tag is the error term. Since ruling 16 of 2026-10-14 this is the law of all five languages; PasCard and Karda were changed to it.
> 5. A named scalar field is decoded even when the clause does not read it. `_` does not decode that field.
> 6. An unmatched structural value stays opaque. A whole context left bound, and a transaction left bound, are not walked. The upper bound is decoded only by `tx_validity_end`.
> 7. The schema that owns a constructor keeps that constructor's record. An owner-declared record wins over a foreign scalar of the same name, in either import order, including a named binding. A scalar borrowed from two schemas, and not declared by the owner, is still a located refusal.
> 8. A literal pattern uses the resolved scalar kind and width. A literal that cannot have that kind, or a `bytes(N)` literal of the wrong length, is a located refusal. A matching literal is decoded with that kind and width, then compared. This is not a special case for a key hash or for a fixture name.
>
> On the locked vesting fixture the verdict matrix equals PasCard's on all 118 guard rows under the evaluator pinned before 2026-10-14 (EP, `/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc`) and, with PasCard's strict closure (PAS-31), under the fixed evaluator pinned since then (E, pluc-private `d35af1cc`). That is the parity claim. Both executables print `pluc version 0.2.0`; the path and the hash identify which one ran. Other programs are not claimed to equal PasCard.
>
> The shapes that this law reads are the records and scalars of `src/cardalog/lib/cardano_plutus_v3.clog`, when a clause matches them.

Known differences from PasCard, each measured by the independent review:

| Program / context | CardaLog | PasCard | Law |
|---|---|---|---|
| Fixture closure tag `C(-1)`, historical pinned EP only (`/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc`, SHA256 `3e9abb12f8c881f26a7b81e861958710078a6a01118fc8c18dbbc7b7a04d968f`) | reject/check | accept | EP executes this input and CardaLog stops with the error term. Fixed E refuses the argument while parsing (`Parse error: Constr tag must be non-negative`) and does not produce a script verdict. |
| `deadline_named`: `owner_int`, `owner_27`, `owner_29`, `blob_bytes` | reject/check | accept | A named unused scalar field is decoded. PasCard skips an unread datum scalar. |
| `datum_named_only`: `quota_bytes`, `owner_int`, `owner_27`, `owner_29`, `blob_bytes` | reject/check | accept | Same named-unused scalar law. |
| `auth_new`: the unused count is bytes | reject/check | accept | Same law on that two-field datum. |
| `datum_named_only`, `datum_ignored_only`, `bound_context`, `bound_info`: `tx_int`, `tx_extra` | accept | reject/check | An unmatched structural transaction stays opaque. PasCard checks the outer transaction shape. |
| `bound_context`: `root_int` | accept | reject/check | An unmatched whole context stays opaque. |

Surfaces that have this law: a locked module on the default compile route, for a boolean clause (`src/cardalog/locked_lower_common.ml`, `src/cardalog/locked_lower.ml`, and the library text).

Surfaces and paths that do not have this law:

- `data_constr_field` and `data_constr_tag`. Both unwrap with bare `unConstrData` (`lower_data_constr_tag`, `lower_data_constr_field`). `data_constr_tag` accepts a constructor redeemer and faults on integer `9` and on `List []`.
- Fold and aggregate walks. Their failure term is the accumulator, so they keep the historic unchecked unwrap.
- Map walks (`unMapData`).
- A list whose element is not `bytes(N)`. The list kind is tested, and the walk still returns at the first match.
- The older canonical surface: `cardalog compile --source`, and the family ports that use it (FC01 claim, FC01 port, FC07 port). Family programs with no `:- module` directive (FC00, FC01 refund, FC02, FC03, FC05, FC06) compile through that older surface. FC04 port and FC06 port do not compile.
- The narrowing surface `residual_sc_narrowing`.
- A transaction, script info, or datum left bound and never matched. The spent reference is still checked when `spending_script` is matched.
- Minting, certifying, voting, and proposing heads that do not decode these fields. A rewarding head that matches `rewarding_script` is a constructor of tag 2. The evaluator pinned before 2026-10-14, EP (`/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc`, SHA256 `3e9abb12f8c881f26a7b81e861958710078a6a01118fc8c18dbbc7b7a04d968f`) sends constructor tag 2 through `chooseData` to the list branch, so a kind test on that well-formed value is reject/check. Fixed evaluator E (SHA256 `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`) accepts unit on the same rewarding head. Both print `pluc version 0.2.0`. The reject/check result is EP, not a CardaLog law, and the kind test is unchanged.

DO: give the fixture a context whose key hashes are 28 bytes, whose validity lower bound is finite and closed or opened, and whose signatories are a list of those hashes. The locked vesting fixture on the accepting context prints `(program 1.1.0 (con unit ()))`. The same program accepts an empty transaction id with index -1, a closed finite bound at the deadline, an opened finite bound one millisecond before the deadline, and three signatories with the beneficiary last. `go(script_context(_Tx, _R, spending_script(_Ref, _D))).` accepts empty bytes with index -1, and 32-byte bytes with index 0. A vesting program that imports `:- scalar(tx_info, integer).`, `:- scalar(tx_out_ref, integer).`, or `:- scalar(validity_range, integer).`, before or after the library, accepts the same well-formed context. A named unused context, transaction, or reference under those scalars accepts it too. `fixed_datum("short", _)` with `fixed_blob` declared `bytes(5)` accepts a 5-byte field.

DON'T: pass a malformed value and expect a fault. These contexts all stop with `Evaluation error: Encountered error term`: a 27-byte beneficiary, a signatory list that is an integer, an extra integer after a valid signatory, a transaction that is an integer on the fixture (the fixture matches the transaction), a validity closure with a field, a negative-infinity lower bound, a positive-infinity lower bound, and a finite lower bound whose closure tag is 3. Closure tag -1 is a historical pinned EP input (`/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc`, SHA256 `3e9abb12f8c881f26a7b81e861958710078a6a01118fc8c18dbbc7b7a04d968f`): EP stops with that error term. Fixed evaluator E (SHA256 `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`) refuses the same argument while parsing (`Parse error: Constr tag must be non-negative`) and does not produce a script verdict. On the `go` program, constructor tag 1, a third field, and an integer in place of the spent reference are the same error term. `fixed_datum("x", _)` and `fixed_datum(_, "bad")` do not compile: each is a located `CLOG-E3103`. A 27-byte key hash was accepted before the width check; it is rejected now, as PasCard rejects it on this fixture.

---

residual-closure strictness work, closure lane (ruling 16 of 2026-10-14), lane family/pascard-strict-closure, author grok-4.7, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/pascard-closure/REVIEW.md`: REVISE, shared decoders and full Bool shape; `REVIEW-R2.md`: REVISE, two narrow items, checked by the controller), merged; applied from the lane's proposal.

**CLG-36 — The shared lower walks require a Bool closure (extends CLG-35).** Endpoint law unchanged: on a lower
bound tag 0 is open (`t + 1`) and tag 1 is closed (`t`); a malformed kind,
a non-empty field list or any other tag is the script's error term
(PAS-31 states the common rule).

`tx_lower_bound(N)` (`surface.ml`,
`compile_cardano_policy_with`) and `residual_sc_surface.ml`'s residual
plan reach `validity_lower_core`. The fragment walks in
`residual_sc_surface.ml`, `residual_sc_narrowing.ml`,
`constr_redeemer_head.ml`, `family_ports.ml` (including an extra
validity goal on the sha256-signer fragment), `fc01_live_cps.ml`,
`fc05_claim_cps.ml`, `fc05_dispatch_family.ml`, and
`fc06_dispatch_family.ml` reach `validity_starts_core` through
`validity_starts_at_or_after`, `validity_starts_at_or_after_bound`,
`validity_starts_after_bound`, and
`validity_starts_at_or_after_in_context`. `tx_lower_bound(1000).`
now rejects tag 3, `Constr 0 [I 5]`, `Constr 1 [I 5]`, and an integer
closure with the error term. Closed 1000 and open 999 still accept.

---

residual-closure strictness work, closure lane 10k (rulings 16 and 24 of 2026-10-14), lane family/closure-rest, author grok-4.7, reviewed by gpt-6.1-sol in three rounds (`lode/critical-review/cost-autoresearch/closure-rest/REVIEW.md`: REVISE, CardaLog recoverable misses and a cheaper kind check; `REVIEW-R2.md`: REVISE, scope the fatal check to the owned readers; `REVIEW-R3.md`: REVISE, remaining user-data faults), round 4 checked by the controller against the reviewer's round-3 probes, merged; applied from the lane's proposal. Worked rows run with the fixed evaluator (pluc-private `d35af1cc`).

**CLG-37 — The owned validity readers reject a non-Bool closure, and entry clauses run in source order (extends CLG-36).** CLG-36 covers the shared lower walks. This entry covers the library readers `lower_endpoint` and `upper_endpoint` in `src/cardalog/lib/cardano_plutus_v3.clog`, on the locked compile route. The fatal check runs only for a library clause of those two readers, and only for the closure Bool that schema `cardano_plutus_v3` declares (`opened` is index 0, `closed` is index 1, no fields). It runs in an ordinary clause, in the shared fork of those clauses, and in a fold, a count, or a negation of those readers. A user sum named `closure` is not this check: `draft`, `sealed`, and `archived` stay semidet, including under `count`. Constructor kind is tested before the one unwrap. The tag must be exactly 0 or 1, and the field list must be empty. Anything else is the script error `validity closure is not a Bool`. A well-formed closure whose endpoint misses the comparison is a failed read, so a later entry clause can accept and negation of that miss succeeds. An infinite bound does not read the closure. A semidet miss that is not this owned closure stays a plain false. Open lower stays `t + 1`. Open upper stays `t - 1`. Closed stays `t`.

Entry clauses run in source order. The first source entry clause is tried first. This is the entry assembly in `compile_program` only. Helper clauses and inlined library clauses, including the clauses of `lower_endpoint` and `upper_endpoint`, still run last-source-first: `inline_clauses` reverses the disjunction with `List.rev disjuncts`. Aggregate enumeration has its own lowering. A script error or a builtin fault in an earlier entry clause skips the later clauses. A plain false does not.

`redeemer_constr_tag/2`, `datum_constr_tag/2`, `datum_field_integer/3`, and `datum_field_bytes/3` read Data whose kind the program did not choose. A non-constructor is a plain false in a goal, not a builtin fault. This replaces the CLG-35 statement that `data_constr_tag` and `data_constr_field` fault on an integer or a list. A constructor is still unwrapped once. A tag that does not match is a plain false in a goal. The selected scalar field is kind-checked before the fold or count unwraps it: a bytes field where an integer is required, or an integer field where bytes are required, is the mode's failure under `count`, `sum`, and `not`, not an evaluator fault. The same failure applies to a constructor, a scalar, a list, or a map read of user datum or redeemer Data, including a short field list. A ledger-built input is not this rule. On a program whose only entry clause is `tx_redeemer_constr(0)`, an integer redeemer, a bytes redeemer, and constructor tag 1 are the script error. On the two-clause program whose second clause accepts any spending context, an integer redeemer and a bytes redeemer accept, and a constructor redeemer of tag 0 accepts. The same split holds for `datum_constr_tag(D, 0)` and `datum_field_integer(D, 0, 7)`. `count(datum_field_integer(D, 0, 7), N), N <= 0` accepts a bytes field. `count(datum_field_integer(D, 0, 7), N), N >= 1` on that bytes field, followed by an accepting entry clause, accepts. The one-clause form of that count is the script error. `not(datum_field_bytes(D, 0, "ab"))` accepts an integer field.

**DO** — `tx_validity_start(Tx, 1000)`. Both accept:

- Finite 1000, `Constr 1 []` (closed). Effective start 1000.
- Finite 999, `Constr 0 []` (open). Effective start 1000.

**DO** — `tx_validity_end(Tx, 2000)`. Both accept:

- Finite 2000, `Constr 1 []` (closed). Effective end 2000.
- Finite 2001, `Constr 0 []` (open). Effective end 2000.

A second clause that reads the raw finite instant accepts when the library clause misses and the closure is well formed. `tx_validity_start(Tx, 1000)` followed by that raw read of 1000 accepts finite 1000 open (effective start 1001). `not(tx_validity_start(Tx, 1000))` accepts finite 999 closed and finite 1000 open. `not(tx_validity_end(Tx, 2000))` accepts finite 2001 closed and finite 2000 open. Under negation, a negative-infinity lower bound and a positive-infinity upper bound accept even when the closure is tag 3, tag 127, or an integer: those arms never read the closure.

**DON'T** — the same programs reject with the error term:

- `tx_validity_start` at finite 999 closed, and at finite 1000 open.
- `tx_validity_end` at finite 2001 closed, and at finite 2000 open.
- `not(tx_validity_start(Tx, 1000))` at finite 1000 closed and at finite 999 open.
- `not(tx_validity_end(Tx, 2000))` at finite 2000 closed and at finite 2001 open.
- Finite 1000 on the start reader, and finite 2000 on the end reader, with `Constr 3 []`, `Constr 127 []`, `Constr 0 [I 5]`, `Constr 1 [I 5]`, or an integer closure. These reject by the script error on a positive call, on a call followed by an accepting raw clause, and under negation. They do not accept and they do not fault.

On the compilers at `c57493fb8`, the fallback rows for those five shapes accept, negation of open 999 and of open 2001 accepts, and negation of an integer closure is an evaluator fault. Those rows are reject/check on this lane (`cardalog-old/old.txt`, 22 diffs).

The added constructor-kind test, measured on the fixed evaluator before and after that edit alone, costs 618424 CPU and 2833 memory on both accepting programs. Flat size grows by 27 bytes and the witness by 27 bytes. Verdicts stay accept.

| Program | Text | Flat | Witness | CPU / memory |
|---|---:|---:|---:|---:|
| `order-fault.clog`, constructor redeemer, first clause accepts | 39058 → 40984 (+1926) | 1170 → 1197 (+27) | 1176 → 1203 (+27) | 19185960 / 75767 → 19804384 / 78600 |
| `datum-field.clog`, `datum_field_integer(D, 0, 7)` on `Constr 0 [I 7]` | 29152 → 31062 (+1910) | 756 → 783 (+27) | 762 → 789 (+27) | 19376884 / 78004 → 19995308 / 80837 |

Source order moves cost between arms. The kind test adds to each clause that contains one of those reads. Re-measured on the fixed evaluator after that test was added:

| Program / accepting arm | BASE CPU / memory | NEW CPU / memory | Flat |
|---|---:|---:|---:|
| CU-214, first-source RewardVote | 42105407 / 166100 | 23161873 / 91864 | 1494 → 1547 |
| CU-031 deployed, first-source ExecuteTx | 58700029 / 232036 | 39756495 / 157800 | 2770 → 2823 |
| CU-031 deployed, last-source Withdraw | 39138071 / 154967 | 59936877 / 237702 | 2770 → 2823 |

RewardVote and ExecuteTx each pay the kind test once (618424 CPU / 2833 memory over the pre-test source-order measurement). Withdraw misses the first clause and then accepts, so it pays the test twice (1236848 CPU / 5666 memory). The arm-to-arm gap on CU-031 is 20180382 CPU / 79902 memory. An integer redeemer and a bytes redeemer on the two-clause `order-fault.clog` program accept. A constructor redeemer accepts. No well-formed context in this table turns from accept to reject.

Round 4 adds the field and user-data checks on top of `c2029e1e0`. Both programs below accept before and after, on datum `Constr 0 [I 7]`. Before is the reviewer's UPLC compiled at 22:14 from that compiler. After is this lane's cardalog. Fixed evaluator, same path and hash as above.

| Program | Flat | Witness | CPU / memory |
|---|---:|---:|---:|
| `datum_field_integer-count`, `count(datum_field_integer(D, 0, 7), N), N >= 1` | 1258 → 1298 (+40) | 1264 → 1304 (+40) | 19801645 / 79607 → 20584402 / 83141 (+782757 / +3534) |
| `record-count`, `count(read_parcel(D, V), N), N >= 1` | 1167 → 1260 (+93) | 1173 → 1266 (+93) | 18942397 / 74736 → 20898393 / 83337 (+1955996 / +8601) |

---

residual-closure follow-up, list limits (rulings 14, 21, 22 and 23 of 2026-10-14), lane family/limits, author grok-4.7, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/limits/REVIEW.md`: REVISE, five changes; `REVIEW-R2.md`: code accepted, two register-text corrections applied by the controller), merged. Renumbered at application: the lane proposed ABA-43, KRD-38 and CLG-37, which lane 10k had taken; they are ABA-44, KRD-39 and CLG-38. Worked examples: compiled with the lane's compilers and run with the fixed evaluator (pluc-private `d35af1cc`); rows in the lane's `probe-rows.tsv` (rulings 14, 21, 22), `probe-r23-rows.tsv` (ruling 23) and `probe-review-rows.tsv` / `probe-review-run.log` (the large author caps and the withdrawal walk added after review). Planning records (`karda plan`) are not evaluator verdicts.

**CLG-38 — The older CardaLog walks have no profile list cap (extends CLG-36 and CLG-37).**

A signatory, output, input, or minting-policy walk on the older surface reads the whole list when the caller omits a maximum. Length alone never rejects.

- `:- traversal_bound(tx_signer/2, signatories_of(1)).` is a structural argument index. It is not a numeric list cap, and this entry does not change it.
- An outputs-sum call that omits `max_outputs` skips the preflight and walks every output. A negative bound is still `CLOG-E2831`. An explicit maximum stays an author cap, and one past that maximum still rejects.
- Planner finite bounds of 8 stay in the plan and in the reference executor. Nine eligible derived rows are still `CLOG-E2615`. `bounded_auth_plan` `max_rows` and `max_signatories` stay 8, so the reference executor can still report that a nine-element list exceeds the finite bound. The compiled UPLC of the same walk does not apply that number. `fc03_live_plan`, `fc01_live_plan`, `fc05_claim_plan`, `fc05_cancel_plan`, and `fc05_dispatch_plan` keep their planner row bounds. `max_datum_fields` of 8 is a datum-field bound, not one of the four lists.
- The family FC04 port does not compile (`CLOG-E2001`: predicate `authority_spent` is not declared). This entry records no inputs or policies verdict for that source.

**DO** — `examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog`. Two authorized signers accept (CPU 27598324, memory 116089). Nine, pair first, accept (CPU 47205898, memory 201923). Nine, pair last, accept (CPU 66813472, memory 287757). Forty, pair first, accept (CPU 134039440, memory 582045). Forty, pair last, accept (CPU 240480556, memory 1048001).

**DO** — `examples/family/contracts/FC05-vault-claim-cancel/cardalog/claim.clog`. Nine outputs, the payment in output 9, accept (CPU 215449393, memory 537039).

**DON'T** — one authorized signer on the FC03 port rejects by check. The nine-output claim without the payment rejects by check. The FC04 port is not a script verdict: compilation stops with `CLOG-E2001` at `port.clog:3:1`.

**CLG-39 — Run-time check classes can be turned off (rulings 17 to 20, 2026-10-14).** Three classes of run-time checks can be turned off; every class is on by default, and `-O` never changes a verdict. A class is off when the source or `--unchecked=CLASS[,CLASS...]` names it (`ledger-context`, `fault-guards`, `purpose`); `--checked=CLASS` or `--checked=all` turns classes back on and beats the source. An unknown class is an error that lists the three names. The compiler prints one warning per class that is off, with the directive's location or `command line`, and the uplc.map and the blueprint list the classes that are off; the UPLC carries no marker.

- `ledger-context` skips the shape checks of what the ledger builds: TxInfo and its fields, ScriptInfo fields, the validity range and its closure Bool, signatories, the spent output reference. The datum, the redeemer, parameters, other user Data and the program's own checks stay. The ScriptInfo purpose tag test belongs to `purpose`, not to this class.
Scope (user decision 2026-11-11): a no-purpose (R1) script ignores its argument and decodes nothing, so no `ledger-context` check is emitted for it — it accepts any argument under every flag.
- `fault-guards` drops a check only when a builtin that fails on the same inputs runs right after it on every path (a kind test before `unConstrData`/`unIData`/`unBData`/`unListData`/`unMapData`, an empty-list test before `headList`/`tailList`). The verdict stays; the reject kind may change from the error term to an evaluator fault. Exact-length checks, tag tests, checks on values read lazily or on some paths only, and checks whose failure selects another clause or alternative stay.
- `purpose` drops the check that the script runs under its declared purpose, including the ScriptInfo tag test.

The classes act on the locked route only (the route of `test/family/locked_fc01/`); every other route refuses a source or command line that leaves a class off with a located diagnostic that names the route.

In-source form in the closed directive list, after `:- module(...)`: `:- unchecked(ledger_context).`, `:- unchecked(fault_guards).`, `:- unchecked(purpose).` The product route `locked` applies them and emits `--blueprint` with the effective policy; `legacy`, `narrowing`, `typed`, `surface` and the public `typed`, `narrowing`, `legacy`, `line` routes refuse them (`CLOG-E2840`). Clause selection is never weakened: entry clauses run in source order (CLG-37) and only the last entry, the last alternative of a helper and their continuations are terminal points where `fault-guards` may drop a kind test; safe user-data reads in counts, sums and negations keep their miss in every class. The owned validity closure keeps its tag tests in every class; with `ledger-context` off its empty-field check is dropped, and an unknown tag such as `Constr 2 []` still rejects.

**DO** — `cardalog compile --unchecked=fault-guards`: the accepting context accepts; a bytes deadline rejects as an evaluator fault; in `pick(A, B, X), valid(X)` a wrong-kind B still falls through to A and accepts.

**DON'T** — `--unchecked=ledger-context` does not turn an unknown closure into a closed bound: `Constr 2 []` rejects by check with that class off and with all three off.

**CLG-40 — R1 always-accept scripts warn (ADDENDUM 13(6), user decision 2026-11-23; extended lane 94 r27 B5 per review r25 and the controller ruling under ADDENDUM 15).** A locked module whose compiled artifact accepts every transaction (no purpose declared, no context read: `main(_).` and its shapes — a named head variable, literal-only bodies, pure helpers, negation or count over context-free goals, any entry name) keeps compiling with exit 0 and a byte-identical artifact, and prints one located warning on stderr from `compile` (every `-O` level; `--flagship`, the public `--source` route, and the `Surface` fallback share the locked lowering) and from `check`: `cardalog compile: warning: CLOG-W3105: <file>:<line>:<col>: this script accepts every transaction (no purpose declared)`, located at the first entry clause (the validator header position, where a purpose would be declared). The verdict is decided per entry clause on the real backend term — the whole-artifact check strips the outer lambda spine (leading deployment binders, then the script-context entry parameter), requires no spine binder free in the body, and evaluates the program applied to unit argument(s) with the in-tree reference evaluator; when that check fails, each qualifying clause (head constrains nothing beyond well-formedness) is recompiled alone under an erased head at the same -O level, and the warning fires when the erased artifact accepts everything. A multi-clause entry with an unconditional accept in either position therefore warns at every -O level, and a purpose-agnostic (R2) entry whose body accepts unconditionally (bare or named script_context destructure, negation over an empty relation) warns too, since it accepts every well-formed transaction. Reject-all programs (`(lam ctx (error))`), R2 variable-head programs that read the transaction, and purposeful programs never warn. The tracked R1 set is exactly `test/cardalog/boundary_id/unused_ctx_after.clog` and `test/cardalog/boundary_id/unused_ctx_before.clog` (`go(_Ctx).`, warning at 6:1); the pinned pluc accepts unit, a spending context, and a minting context on their artifact. Lane 94 r23, r27; cells: `test/cardalog/test_r1_warning.ml` (30/30: warning text and span on every R1 shape; per-clause and R2-unconditional warns at every -O level and on check; silence on reject-all, context-reading R2, and purposeful programs; malformed twin; pluc battery: warned artifacts accept all six purposes, silent purposeful rejects minting).

**DO** — `go(_Ctx).` compiles with exit 0, warns `CLOG-W3105` at 6:1, artifact `(program 1.1.0 (lam ctx_0 (con unit ())))`, pluc exit 0 printing `(con unit ())` on unit, spending, and minting arguments.

**DON'T** — `main(_) :- 3 <= 2.` compiles silently with exit 0 to `(program 1.1.0 (lam ctx_0 (error)))`: it rejects every transaction, so no warning fires.
