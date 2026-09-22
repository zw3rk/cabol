# Style guide — Karda (`.karda`, CLI `karda`)

Campaign: `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` T-06.
Exemplars: locked fixture `test/family/locked_fc01/family_vesting_claim.karda`
(sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`,
verified 2026-09-22), the FC00–FC07 `karda/` examples, dossier
`10-KARDA-LANGUAGE-PLAN.md`, and the Phase 8 authority
`PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab…f9bf4`, §"Karda actions",
LD-K1/K2/K3). Rule IDs `KRD-nn` are citable from work orders and reviews.
Code spans below use doubled backticks wherever the quoted Karda source itself
contains a backtick.

**Two surface layers (read first).** The locked surface is q/K-shaped: slash
comments, ``name:expr`` bindings, bracket application, symbol-key lookup,
``require["msg";cond]``, and the ``spendingValidator``/``exportValidator``
combinator pair (fixture lines 1–16). The FC00–FC07 examples are **pre-lock**
artifacts on the older plan-shaped route — percent comments, ``plutus: v3``
preambles, ``on Tag:`` dispatch (authority lines 1040–1041: "Current Karda
examples use the older plan-shaped route and percent comments"). Artifacts
target the **locked** surface; where the current route rejects a locked form,
use `accepted-pending-route` (checklist A6) — never rewrite the artifact into
pre-lock spelling to please the route (HARNESS.md §Surface-baseline caveat).

## Rules

**KRD-01 — One layer per artifact.** DO: model the whole file on the locked
fixture's shape (comment, ``imports:``, policy lambda, combinator, export —
``test/family/locked_fc01/family_vesting_claim.karda:1-16``). DON'T: mix
layers — e.g. a locked combinator plus a pre-lock ``plutus: v3`` /
``ctx: ScriptContext`` preamble
(``examples/family/contracts/FC07-gift-simple/karda/port.karda:2-6``), or
percent-comment headers on a locked-surface body. Cite the chosen layer in the
artifact header.

**KRD-02 — Comments and header provenance.** DO: write the A1 provenance block
(unit id, corpus row, repo+commit+path, source sha256, license, base commit,
date, lane, reviewer, purpose) as q slash comments, one ``/`` per line, exactly
like the fixture's ``/ Pure business logic receives checked TxInfo and
VestingDatum values.`` (``family_vesting_claim.karda:1``). Slash starts a
comment at line start or after whitespace; ``// text`` after whitespace stays a
comment; an attached slash as in ``+/amounts`` is the iterator, not a comment;
a trailing comment slash needs whitespace on its left (authority lines
983–985 and 437–438). DON'T: ``% FC01 vesting claim — …`` percent headers
(``examples/family/contracts/FC01-vesting/karda/claim.karda:1``) — "Karda
applies q slash-comment rules and does not treat percent as a comment"
(authority line 1208).

**KRD-03 — Validator skeleton: four locked parts.** DO: (1) import the adapter
and datum module: ``imports:`PlutusV3`VestingDatumV1;`` (fixture:2); (2) a
named pure policy lambda: ``claimLogic:{[tx;datum] …  1b`` then `` };``
(fixture:3-7); (3) apply the combinator, which "fixes purpose, raw ABI, datum
presence, and datum type" (fixture comment, line 9):
``compiledValidator:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum; claimLogic];``
(fixture:10-13); (4) register the entry explicitly:
``PlutusV3.exportValidator[`compiledValidator;compiledValidator];``
(fixture:16). Spending purpose is stated by the *call site* of
``spendingValidator``, not by a keyword (LD-K3, authority lines 893–902).
DON'T: the pre-lock boundary shape ``s: Spending $ ctx`script`` /
``d: GiftDatum $ s`datum``
(``examples/family/contracts/FC07-gift-simple/karda/port.karda:6-7``) — that
narrowing is retired plan-route vocabulary, not the locked entry form.

**KRD-04 — Policy purity.** DO: let the policy touch only checked values —
``[tx;datum]`` of type ``[TxInfo; VestingDatum] -> Bool``, verified by the
checker from the combinator application (LD-K3: "``claimLogic`` has no raw
boundary operations", authority lines 896–898). Context decoding,
required-Just datum handling, and Boolean-to-Unit conversion belong to the
imported combinator. DON'T: hand-decode inside the policy body — ``cast``,
``constrTag``, ``unwrapJust`` are *library* code in the published PlutusV3
adapter (authority lines 908–927), never artifact code; and never write a
policy whose result is a vector or non-Boolean — "The adapter statically
rejects a policy function with a non-Boolean result" (authority lines
939–940).

**KRD-05 — Entry selection is explicit and name-blind.** DO: select exactly one
entry via the two-argument registration
``exportValidator[`compiledValidator;compiledValidator]`` (fixture:16).
DON'T: rely on the binding spelling — "No entry is selected from the spelling
``compiledValidator``, and there is no contract-wide schema dictionary"
(authority lines 441–443); renaming bindings is semantics-free only when the
registration is updated (authority lines 900–902).

**KRD-06 — Datum/context access: symbol-key lookup with explicit depth.** DO:
single key bracketless, parenthesized when left of an infix operator:
``require["unauthorized";(datum`beneficiary) in tx`signatories];``
(fixture:4); nested paths by index-at-depth: ``tx[`validity;`from]``
(fixture:5) — a documented checked view returning the effective *finite*
lower validity bound (authority lines 977–981). DON'T: read
``tx`validity`from`` as a nested lookup — under the locked surface it
"selects the two top-level keys in the symbol vector `` `validity`from ``; it
is not a nested lookup" (authority lines 432–434); don't use dot paths —
``datum.beneficiary`` "denotes a namespace path rather than a field on a
local value" (authority lines 435–437); don't guess keys — "Unknown keys fail
checking; there is no fallback to a global name" (authority line 969).

**KRD-07 — Control flow is guard-clause ``require``, not branching.** DO:
sequence independent conditions as separate ``require["msg";cond];``
statements with *distinct* messages, then end the lambda with the Boolean atom
``1b`` (fixture:4-6). ``require`` "accepts one scalar Boolean, aborts on
false, preserves statement order, and returns ledger Unit on true"; ``0b``
rejects, ``1b`` becomes the V3 Unit success (authority lines 936–940). DON'T:
invent imperative branching (``if/then/else``, the ``validator … { … }`` block
form of dossier ``10-KARDA-LANGUAGE-PLAN.md:456-463`` — that §11 form is
design material, not locked surface); don't hand a vector to ``require``.

**KRD-08 — Boolean vectors need an explicit reduction.** DO: reduce masks with
K reductions — ``amounts:outputs[`lovelace];`` ``total:+/amounts;``
``allPositive:&/0<amounts;`` (authority lines 878–880, LD-K1 supplemental
fragment) and the canonical threshold: ``flags: int' signed`` /
``count: +/ flags`` / ``enough: count >= 2``
(``examples/family/contracts/FC03-multisig-threshold/karda/port.karda:30-32``).
DON'T: pass a mask to ``require`` without ``+/``/``&/``, or bare truthiness —
a Boolean vector is not a scalar Boolean (KRD-07).

**KRD-09 — Timing/deadline idiom.** DO: read the agreement's deadline from the
datum and compare PosixTime to PosixTime —
``require["too early";tx[`validity;`from]>=datum`deadline];`` (fixture:5);
for a refunded-after deadline keep the source's comparison direction (`>`
strictly after: ``ctx`tx`validity`from > d`deadline`` in
``examples/family/contracts/FC06-htlc-hashlock/karda/port.karda:19``,
pre-lock route). ``tx[`validity;`from]`` maps closed ``t``→``t``, open
``t``→``t+1`` ms, and rejects infinite/malformed bounds on access (authority
lines 977–981). A validity floor that is itself policy may be a literal
(``tx`validity`from >= 1000`` in
``examples/family/contracts/FC05-vault-claim-cancel/karda/claim.karda:19``).
DON'T: hardcode an agreement-carried deadline — "The deadline is read from the
datum, never written into the source, so one artifact serves every agreement"
(``FC06-htlc-hashlock/karda/refund.karda:8-9``); don't compare across units —
"Lovelace and PosixTime are units rather than widths … Two projections of
different units still do not compare"
(``FC01-vesting/karda/claim.karda:13-14``).

**KRD-10 — Signer checks.** DO: single signer by plain membership —
``(datum`beneficiary) in tx`signatories`` (fixture:4); membership "traverses
the complete decoded signatory list with its runtime length and no numeric
cap. Every element is validated before the membership result is used"
(authority lines 969–971), so a malformed later signer still rejects
(authority line 1216). N-of-M thresholds use the KRD-08 count idiom over an
authorized vector (``FC03-.../karda/port.karda:28-32``). DON'T: state "no
condition" by surrogate threshold — "a comparison over live context data (a
0-of-1 threshold count) says 'no condition' only by surrogate — it teaches a
threshold where the policy states none"
(``FC00-always-accept/karda/port.karda:13-14``).

**KRD-11 — Naming.** DO: lowerCamelCase for functions and entries —
``claimLogic``, ``compiledValidator`` (fixture:3,10), ``unwrapJust``,
``spendingValidatorApply`` (authority lines 908, 915); short lowercase
per-leg bindings for boolean legs (``signed``, ``unlocked``, ``enough`` —
fixture:4-5, ``FC03-.../karda/port.karda:29-32``; snake_case legs like
``signer_ok`` are attested on the current route,
``FC02-hello-owner/karda/port.karda:15``). DON'T: capitalize values to look
like types — "``PubKeyHash`` is the PlutusV3 name for the family's exact
28-byte payment-key hash type … **Capitalization alone never creates a
type**" (authority lines 956–958).

**KRD-12 — Literals and identities.** DO: use ``1b``/``0b`` Boolean atoms
(fixture:6) and arbitrary-precision integer literals (fixture header comment,
lines 13–14). DON'T: embed a 28-byte payment-key-hash literal under the locked
surface — its spelling is an *open decision*: "The exact AdaBasic and Karda
constant-literal spellings remain open decisions outside the locked FC01
fixtures" (authority lines 190–192, 1280–1281); the pre-lock bare string keys
``"070aaad…"`` / ``"ben"``
(``FC03-.../karda/port.karda:28``,
``FC05-vault-claim-cancel/karda/claim.karda:14``) are route attestations, not
a frozen locked spelling, and "a symbol or character vector used as a key" is
the *rejected* design (authority line 188). Record the gap (KRD-15).

**KRD-13 — Dossier and retired syntax are not surface.** DON'T: use any of —
dossier-only algebra ``select … by … from``, ``join``, ``align``,
``lookup[...]``, ``covers``, ``0v``, typed axes/tables ``Payout[row]``
(dossier ``10-KARDA-LANGUAGE-PLAN.md:91-94,300,419,456-463``); the retired
vector-leg route ``SIGNER-COUNT 2 OF "a1" "a2" "a3"``
(``FC03-.../karda/port.karda:8-11`` explains why the canonical array route is
the product route); or any glyph/Unicode syntax — LD-K1 removed "the invented
policy, witness, invariant, arrow, and Unicode set syntax" and "unsupported
general k operations receive located refusals" (authority lines 871–875);
retired shapes get ``KARD-SURFACE-RETIRED`` (LD-K2, authority lines 885–888).
Campaign law: no invented syntax (plan §3). DO: if a translation seems to need
these, it has hit a capability gap — record it (KRD-15).

**KRD-14 — Datum types come from imported modules, not inline declarations.**
DO: import the datum module (``imports:`…`;`` fixture:2) whose type is built
with the locked ``constrType`` form — explicit tag, unique ordered field keys,
matching type count:
``VestingDatum:PlutusV3.constrType[0; `beneficiary`deadline!(PlutusV3.PubKeyHash; PlutusV3.POSIXTime)];``
(authority lines 947–953) — and reference it qualified as
``VestingDatumV1.VestingDatum`` (fixture:11). ``module``, top-level
``imports:``, ``constrType``, checked ``cast``, and ``exportValidator`` are
the deliberate extensions with fixed grammar; "a backtick symbol does not load
a module or become a type by itself" (authority lines 959–964). DON'T:
redeclare datum shapes inline in the artifact —
``VaultDatum: [beneficiary: PaymentKeyHash; …]`` / ``Claim: Constr 0 []``
(``FC05-vault-claim-cancel/karda/port.karda:6-8``) is pre-lock plan-route
declaration syntax, not the locked module form.

**KRD-15 — Expressibility gaps of the locked surface (record, never invent).**
The locked fixture + authority sanction only: q
bindings/lambdas/application, symbol-key lookup and index-at-depth, membership,
comparisons, ``+/``/``&/`` reductions, ``require``, Boolean atoms, the
``module``/``imports:``/``constrType``/``cast``/``spendingValidator``/
``exportValidator`` extensions, and the documented TxInfo checked views (e.g.
``tx[`validity;`from]``). Everything below does **not** exist in the locked
surface; a corpus translation that needs one records it in ``LIMITATIONS.md``
and translates the expressible subset faithfully (plan §3, checklist A2):

1. Identity literals (28-byte PKH / 32-byte TxId): no frozen source spelling —
   open decision (authority lines 190–192, 1280–1281).
2. Non-Spending purposes: only ``spendingValidator`` has a locked contract; no
   minting/certifying/rewarding/voting/proposing combinators are sanctioned
   (the frozen extension list is exactly
   module/``imports:``/``constrType``/``cast``/``spendingValidator``/
   ``exportValidator`` — authority lines 1267–1269).
3. Datum-less spending: the locked combinator always fixes a required-Just
   datum type (fixture:10-13; authority lines 920, 934–935); a no-datum
   spending validator is unattested.
4. In-policy constructor dispatch (redeemer/action dispatch, ``on Tag:`` …
   ``other: reject "…"``: ``FC05-vault-claim-cancel/karda/port.karda:13-27``)
   — pre-lock route only; the family idiom is separate artifacts per decision
   path (``FC06-htlc-hashlock/karda/refund.karda:11-13``).
5. Ledger traversal views — output/value sums, ``where`` masks,
   ``credential'``, ``lovelace'``, ``int'``, ``sha256'``
   (``FC05-.../karda/claim.karda:8-13``,
   ``FC04-nft-mint-one-shot/karda/port.karda:13-21``,
   ``FC06-htlc-hashlock/karda/port.karda:14``) — attested only on the
   pre-lock route; not in the locked contract.
6. Mint/policy/redeemer inspection (``tx`mint``,
   ``script_info`current_policy``, ``redeemer`message``:
   ``FC04-.../karda/port.karda:18-21``,
   ``FC02-.../karda/port.karda:16``) — pre-lock only; TxInfo views beyond the
   documented ones (e.g. validity start) are unsanctioned guesses (KRD-06).
7. Relational/table algebra (``select``/``join``/``align``/``lookup``/
   ``covers``, named axes, tables, bounds) — dossier design (dossier §5, §7,
   §9), not implemented in the locked surface (KRD-13).
8. Named always-accept statements (``require_always_accept[…]``,
   ``FC00-.../karda/port.karda:15``) — pre-lock vocabulary; under the locked
   forms an unconditional policy degenerates to the constant Boolean result, a
   combination not attested in any locked source — confirm with review.

## Verification note

Syntax route (HARNESS.md): ``dune exec karda -- check <file>``. At the
campaign base commit the route still speaks the pre-lock surface and
**rejects the locked fixture** (``dune exec karda -- check
test/family/locked_fc01/family_vesting_claim.karda`` exited 1 with
``karda syntax line 1, column 1-line 1, column 1: unexpected character``,
2026-09-22, HARNESS.md §Baseline route evidence). `parse` is not a karda
subcommand (exits 1 with `unknown command "parse"` usage error, not a
diagnostic). Locked-form artifacts are therefore verified per A6
(``accepted-pending-route`` with reproduced diagnostics), and re-verified at
each wave's integration gate. (Correction record: Qwen round-2 review
R2-F1, 2026-09-22 — this note originally recorded the nonexistent `parse`
route.)
