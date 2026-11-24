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

*Historical (lane 90 r19, 2026-11-22): the older plan-shaped route is retired — every non-locked source refuses located `KARD-SURFACE-RETIRED` and writes no artifact; only the locked surface above compiles.*

*Historical (lane 90 r24, ADDENDUM 12 (8), user decisions 2026-11-23; closed over every route — direct `=`/`<>` in either order, the `in` haystack, bound names, helper arguments at any nesting depth, dispatch arms including nested dispatch and helpers called from arms): the locked txid slot (the spent inputs' txids AND the script's own TxOutRef txid) is an allow-list by origin — only (i) a 64-hex literal (decoded to 32 bytes), (ii) a txid-typed declared constant or script parameter, or (iii) a value read from the ledger context is accepted; any other compile-time-known byte value (a quoted literal of another width, a 0x key of another width, a concat/slice/bytes-view result of known bytes) refuses located `KARD-E2823` (`quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes), got 6 characters`, e.g. `"abc123"`; `a payment-key literal (0x followed by 56 hex characters, 28 bytes) is not a transaction id: ...`; `a compile-time-known bytes[`concat] result (3 bytes) is not a transaction id: ...`). Lane 90 r25 closes the four remaining route classes: computed slice bounds (`1+2`, `2*3`, `bytes[`len(...)]`), `first` over a literal list (a 64-hex head decodes like the direct form), an `in` needle against a haystack holding the own txid, and the own TxOutRef `id` through `cast[PlutusV3.TxOutRef; ...]` / `PlutusV3.TxOutRef $ ...` (the `$` ledger-nominal fault is fixed: it casts the cell directly); (ii) has no Karda spelling today, and the `KARD-E2823` text says so.*

*Historical (lane 90 r27, 2026-11-24, closing review r25 REVISE B1-B4; `src/karda/locked_check.ml:171-196` rule, `425` trigger, `470` read path, `511` gate, arms `1053`/`1178`, `$` cast `2205`): the strict reading of ADDENDUM 12(8) "a value read from the ledger". A comparison or membership is a txid comparison when either side, or any haystack element, derives from a txid source through ANY operation or binding (input txids, the own TxOutRef `id` positional / `cast[...]` / `$`, `first[[o]]`, `[first[l]]`, `concat(o;"")`, helper results, dispatch arms) — the old "has a ledger leaf" test was gameable (`concat("abc"; slice(t;0;0))` still spelled `"abc"`). In a txid comparison EACH side must be exactly (i) a 64-hex literal decoded to 32 bytes, or (iii) a ledger read path (bindings, field projections, indexing, first/element selection and casts only — NO byte computation); everything else refuses located `KARD-E2823`: `a txid comparison takes a 64-hex literal (32 bytes) or a value read from the ledger (Karda has no txid-typed constant or script-parameter spelling); computed bytes (concat, slice, sha256, arithmetic-dependent widths) are not allowed`. The `$` cast keeps the `Just` unwrap for every datum/redeemer subject (BASE behaviour: `PlutusV3.TxOutRef $ s`datum` with datum `Just(TxOutRef(T,7))` accepts); only the spending outref casts directly. No tracked source, corpus unit, example or test that compiles on BASE uses a computed value in a txid comparison, so nothing shipped moves.*

*Historical (lane 90 r30, 2026-11-24, closing review r27 REVISE B1-B5): the spelling-based trigger is replaced by ONE semantic analysis over the normalised form (`src/karda/locked_check.ml:171-198` rule, `430` lattice, `465` normaliser, `527` classifier, `598` judge, `580` slot rule, arms `1105`/`1268`). The own txid behind a bound outref, a helper parameter or result, or `first[constrFields[...]]`, and a txid-derived element-wise scalar against the mint-policy rows, are txid comparisons by construction (abstract value, not spelling). Every installed flagship source-ingesting entry (`Fc01_live` / `Fc03_live` / `Fc05_live` / `Fc01_residual` / `Fc03_residual` / `Fc05.lower_source`) and `karda plan` / `audit-normalize --flagship` refuse located `KARD-SURFACE-RETIRED` with no artifact. Wrong-width comparisons on NON-txid fixed-width ledger fields (mint policy of another width, integer views of the txid) stay compiling and are recorded as the next class.*

*Historical (lane 90 r32, 2026-11-24, ADDENDUM 12(1)): the next class is closed — wrong-width dead checks on NON-txid fixed-width ledger fields refuse located `KARD-E2823` (one analysis `ledger_field_width_of` over the r30 normalised form, one code, default refuse for known-wrong): mint-policy rows (28), signatory scalar needles (28), declared `PubKeyHash` reads (28), and `bytes[`len]` views of the own txid (32) and of declared keys (28). Real output: `a mint policy id is 28 bytes; this compile-time-known value is 3 bytes, so the check can never match`; len: `the transaction id is 32 bytes; this compile-time-known length is 3, so the check can never match`. Right-width, ledger-vs-ledger and unknown-width pairs compile byte-identical to before; FAM-2 key slots keep their codes; the txid slot keeps the r30 allow-list. Deliberate non-gated shapes: paid-to filter keys and single-needle list membership (the `"ben"`/`"seller"` teaching fragments), token names (capped at 32 bytes, `KARD-E2827`, pre-existing), datum hashes (no byte view on the surface), DRep/committee and pool-id raw reads (user-typed cells only), direct unbound nominal `len` subjects, `bytes[`at]` ranges, and `<>` with an equal bound.*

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

**Amendment to KRD-14 (residual-closure R1 lane K3, 2026-10-07).**

**KRD-14 amendment (residual-closure lane K3, 2026-10-07): module
resolution prefers the exact canonical spelling.** DO: spell the imported
datum module exactly as the installed module set canonically names it —
the census spelling of the unit's own mined module. The checker resolves
an exact canonical CamelCase/snake spelling to its own constrType records
first and falls back to the case-insensitive either-spelling lookup, so
two case-colliding CamelCase siblings in the mined set
(`MultiSigDatumV1`/`MultisigDatumV1`,
`HoloLockerStateV1`/`HololockerStateV1`) each resolve to their own
record instead of the data-order first match shadowing the other.
DO (CU-061, route-verified):
`imports:`PlutusV3`MultisigDatumV1;` …
`compiledValidator:PlutusV3.spendingValidator[MultisigDatumV1.MultisigDatum; policy];`
DON'T: use a case variant to reach a sibling module's shape — under the
canonical `MultisigDatumV1` spelling the sibling's constructor name
refuses located (`MultisigDatumV1.MultiSigDatum` → `KARD-E2830 … the
module's constrType records declare MultisigDatum`), and an undeclared
type never guesses a wire shape (KRD-14). Where NO module records the
shape (name-resolvable, shape-unrecorded), the reference stays refused
and the row records the gap — provisioning lands in the module set
(controller-owned), never inline in the artifact (KRD-22 DON'T).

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

## v1.1 additions (2026-09-23, post-pilot)

Added after the Stage 1 pilot and the T-17 whole-pilot review
(`reviews/pilot-t17/REVIEW.md`, verdict REVISE, all five blocking findings
applied). Numbering continues KRD-01..KRD-15.

**KRD-16 — Pinned helper mappings (per helper, not per language).** The
boundary reading of a source time-fence helper is pinned BY THE HELPER, never
re-judged per cell or per language: this surface can spell both readings
(``>`` vs ``>=`` over the effective validity view), so the source helper
decides. Ground (T-17 F-1/F-2 and the thread-(a) adjudication,
`reviews/pilot-t17/REVIEW.md` §2 and §4a):

- vodka/cocktail ``valid_after(t)`` (sidan-lab/vodka **0.1.23**, the
  templates' aiken.lock pin) is **STRICT** on the effective lower bound F
  (the ``tx[`validity;`from]`` checked view: closed ``t``→``t``, open
  ``t``→``t+1`` ms, KRD-09): closed arm ``b > t``, open arm ``b >= t`` ⇔
  ``b+1 > t``, non-finite → False — every finite arm reduces to ``F > t``.
  Spell it with **``>`` over the effective validity view**. DO (CU-041
  ``.karda:44``, the F-1 sibling re-spell, r2 WebFetch-confirmed):
  ``require["too early";tx[`validity;`from]>datum`lock_until];`` DON'T:
  ``>=`` for this helper — one tick fail-open on the closed-bound class.
  ``valid_before(t)`` is the mirror image on the effective upper bound:
  ``< t``.
- opshin ``contains(make_from(d), r)`` is **INCLUSIVE** — the whole validity
  range at or after ``d``, ``F >= d``. Spell the ``>=`` family (CU-112
  ``.karda:39``, r1 ACCEPT): ``require["deadline not reached";tx[`validity;`from]>=datum`deadline];``
  Preserve the helper difference: the same datum deadline takes ``>`` under
  vodka and ``>=`` under opshin.

Ground each mapping in the artifact's records with one citation: the pilot
review dossier (F-1/F-2), the CU-005/CU-041 strict precedents, and the pinned
corpus's own off-chain drivers, which state the strict requirement in terms
(`vesting/offchain/meshjs/vesting.ts:217,219` "invalidBefore strictly after
lockShortSlot", `lockShortSlot + 1`;
`vesting/offchain/pycardano/vesting.py:452,474` "validity_start must be
strictly after lock_until_slot (valid_after check)").

**Amendment to KRD-16 (residual-closure R1 lane K4, 2026-10-07).** In the CU-041 DO example, the datum key
reads `datum\`deadline\` (the declared VestingDatumV1 spelling of the
unlock-time slot; the source names it lock_until — KRD-26 alignment); the
pinned strict `>` is unchanged.

**KRD-17 — Posture ladder for inexpressible legs.** When a source policy leg
cannot be expressed on this surface, take the highest rung of the ladder and
record the choice: (a) **expressible-subset faithful translation** — the
default, as ``require["msg";cond]`` guards ending ``1b`` (KRD-07); (b)
**fail-closed** — a guard no admissible input satisfies — when the leg cannot
be expressed and accepting would authorize unverified state transitions; (c)
**documented fail-open** ONLY when the source's own leg is a no-op-ish accept
this surface cannot constrain (the CU-084 pascard bare-accept case). When the
whole policy is inexpressible, reject-all and no-export are permitted
postures: reject-all as a policy lambda that never admits, no-export as
withholding the ``exportValidator`` registration — DO (CU-084/CU-201 karda):
no minting combinator exists (KRD-15(2)), so the artifact records the gap and
registers no entry. Every LIMITATIONS language section must state the net
acceptance relation against the source — weaker / stronger / "neither weaker
nor stronger" (the CU-017 cardalog wording round-1 review forced in place of
a false "fail-closed" claim; pilot-t17 §5). DON'T: leave a leg's direction
implicit, or claim fail-closed without the net relation sentence.

**KRD-18 — Row-subject selection rule for contract-free rows.** When the
pinned source defines no on-chain validator (off-chain tx builders, native
scripts, wallet drivers), render the strongest on-chain policy the row
actually contains — a native m-of-n script outranks a plain wallet-signature
leg — disclose the subject choice in the slash-comment header and LIMITATIONS
together with the dropped alternative, and keep the choice consistent across
the unit's languages (the controller reconciles per unit). Recorded near-miss:
CU-032, where this language rendered the single-owner wallet leg (the
m-of-n ``required=1`` degeneration recorded as the bridge) while three
sibling languages rendered the MultiSigWallet ``Timelock.MOf`` m-of-n policy
— individually disclosed, but the unit told two policy stories (pilot-t17
§4b, thread (b)).

**KRD-19 — Campaign conventions (reviewer tokens, lane ids, parameter
relocation).** (1) The provenance header's reviewer field is written
``queued`` by lanes and filled ONLY by the controller, per A11/A12, after
ACCEPT (pilot census S-7: 49/50 accepted artifacts correctly carried
``queued``; never self-fill). (2) Lane ids are unit-based,
``wave-<unit-slug>-karda``, matching coverage.jsonl; the pilot's CC-row-based
``pilot-cc-NNNN-karda`` header ids are retired (S-9). (3) A source validator
parameter with no locked construct relocates to the datum module's
``constrType`` record by default — disclosed in the header and LIMITATIONS as
an instance/trust-model change (parameter selection moves to output-datum
configuration). This surface has no sanctioned identity-literal spelling
(KRD-12, open decision), so NO placeholder-literal alternative exists: where
datum relocation would change the policy, record the gap (KRD-15) — don't
embed a fabricated key hash and don't leave the parameter an unresolved
symbol.


---

## Gap-closure W1 stage additions (2026-10-03)

Applied verbatim from lane VK's REGISTER PROPOSAL (review-ACCEPTed;
full evidence in `lode/language-family/gap-closure-2026-10-03/lanes/VK-REPORT.md`).

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(controller applies; numbering continues KRD-01..KRD-19):

---

**KRD-20 — Checked TxInfo value views (`` tx[`domain;`key(args)] ``).**
DO: read TxInfo value quantities as checked views in the locked
index-at-depth idiom, and consume them only in `require` comparisons
against integer literals (composed with `&` / `|`):
```
purpose: spending
paid: tx[`outputs;`lovelace_at("<56-hex payment credential>")]
locked: tx[`outputs;`asset_at("<56-hex>";"<56-hex policy>";"<hex token name>")]
anywhere: tx[`outputs;`asset("<56-hex policy>";"<hex token name>")]
spent: tx[`inputs;`lovelace_at("<56-hex>")]
minted: tx[`mint;`asset("<56-hex policy>";"<hex token name>")]
mine: tx[`outputs;`count_at("<56-hex>")]
require["funded"] (paid >= 2000000) & (locked >= 1)
```
Keys are lowercase underscore backtick symbols (`lovelace_at`, `asset_at`,
`asset`, `count_at` over `outputs` / `inputs` / `mint`); identities are
quoted hex (56-hex credentials and policies, even-length hex token names ≤
32 bytes) checked at access — unknown keys and malformed identities are
located refusals with no fallback (extends KRD-06 to value domains).
`lovelace_at` views are Lovelace and compare only with Lovelace or integer
literals (KRD-09); all other views are Integer. Strict `>` is sanctioned
over views with KRD-16's helper-pinned mappings. Absent assets and absent
parties read 0; malformed ledger structure fails the transaction (fail-
closed); walks traverse the complete list with no numeric cap (KRD-10).
DON'T: treat a view as a fold (`+/ tx[...]` refuses — views are reads, not
user-code traversals), key a view at `` `script `` (own-script identity is
unsanctioned until the I-* substrate lands — record the gap per KRD-15),
spell keys with hyphens or uppercase (`` `lovelace-at ``, `` `Outputs ``
refuse), or consume a view outside a require comparison (equality,
membership, `where`, array literals refuse).

**Amendment to KRD-15(5)/(6)** (rows narrowed by KRD-20): ledger traversal
views for output/input/mint value sums and presence/count are now
sanctioned as KRD-20 views; the remaining unsanctioned traversal shapes in
(5) are the `where`-mask folds over pre-lock vector syntax, `credential'` /
`lovelace'` / `int'` / `sha256'` in-policy operators, and views keyed at
the running script (own-script identity); in (6), redeemers and
`script_info` inspection remain pre-lock only.

---

## 8. MERGE-GATE FIX (2026-10-03)

**Finding** (controller merge gate, fl-w2-installed-client cases 1 and 8 on
the merged tree): this lane's `Value_view` addition to `canonical_route`
(`src/karda/surface.mli:103-104`) left the fl-w2 api-compat client's
exhaustive route match without an arm
(`test/karda/clients/ox_fl_w2_api_compat_client.ml:210-212` — the only
`canonical_route` match in the client; grep-confirmed), so the client
compile fails with warning 8 (partial-match). Case 8 (`public API delta`)
also failed because `test/karda/installed_api_baseline.json` lacked
`src/karda/value_view.mli` entirely (the suite's `digest_of` hard-fails on
a missing entry, `test/karda/test_fl_w2_installed_client.ml:530-534`, and
the `.mli`-set equality check at lines 556-558 rejects the new file).

**Fix** (commit `cdafa229d`, both files under `test/karda/`):

- Added `` `Value_view `` to the client's route-match arm
  (`ox_fl_w2_api_compat_client.ml:212`).
- Added `value_view.mli` to `installed_filenames` and a `digests` entry
  (`8d368de4660db4840183545c78ed49bf` — `Digest.to_hex (Digest.string …)`
  of the `.mli` bytes, i.e. `md5 -q`, verified to reproduce existing
  manifest entries for `array_core.mli` and `compile_stage_probe.mli`).
- While rerunning the suite, three further stale digests surfaced — the
  same case-8 manifest mechanism, all from this lane's own WO-VK commits
  (`6f886c520`, `ab71835dd`) touching `array_ir.mli` / `syntax.mli` /
  `typed.mli` without reconciliation. Updated all three in the same
  manifest (`7efdd8b3d47a0c6c2e65c821ea4877e2`,
  `1a101bc6ca09f2ec41afe8afbd70442a`, `a1bb300bf801d46067fb74224e667e33`).

**Evidence** (lane worktree, serialized as required):

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0, no
  diagnostics (api-compat client is a dep of `test_fl_w2_installed_client`,
  `test/karda/dune:224`, so it compiles in this build).
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda/ --force` —
  exit 0, every suite `OK`; `fl-w2-installed-client` included: `Ran: 10
  tests in: 9.33 seconds. OK` (the identical 10-test suite failed
  `Failures: 1` on the pre-fix manifest). No `FAILED`/`Error:` lines in
  the run log.


---

## Gap-closure W1 stage additions (2026-10-03)

Applied verbatim from lane RK's REGISTER PROPOSAL (review-ACCEPTed;
full evidence in `lode/language-family/gap-closure-2026-10-03/lanes/RK-REPORT.md`).

Amendment to `lode/language-family/corpus-translation-2026-09-17/sections/karda.md`,
amending rule **KRD-15(4)** (in-policy constructor dispatch). Paste-ready
text; the numbering and cross-reference style follow the existing file.
Controller applies; this lane does not edit register files.

---

**KRD-15(4) — amendment (RK lane, 2026-10-03): in-policy constructor
dispatch with payload binds is sanctioned on the checked constr-case
route.** A `plutus: v3` artifact that declares its datum record and
`Constr` tags/arities may read a multi-field redeemer in one validator:
each `on <Constr>:` arm's `require` may consume its own Constr's payload
binds in equality comparisons — `<intField> = <int-literal>`,
`<intField> = d`<datumField>` (Integer-typed both sides),
`<bytesField> = d`<datumField>` or `= "<ascii>"` (Bytes/PubKeyHash/
CurrencySymbol on the redeemer side) — exactly one side of each
comparison is the redeemer bind; comparisons without a redeemer side
keep the `KARD-E2626` refusal, cross-type comparisons refuse
`KARD-E2627`, redeemer-vs-redeemer refuses `KARD-E2628`, and an
out-of-host-range literal refuses `KARD-E2615`. The `other: reject "…"`
fallback stays mandatory and fail-closed (unknown tag, non-Constr
redeemer, short field list, wrong field type all reject). **This is an
additional sanctioned option, not a replacement**: the family idiom of
separate artifacts per decision path (``FC06-htlc-hashlock/karda/
refund.karda``) remains valid and attested. Still open on this rule:
the q-shaped locked surface itself (``spendingValidator`` passes no
redeemer to the policy — the recorded corpus workaround remains
redeemer-blind `0b`/`1b` bodies until the route lands that surface),
and strict payload comparisons (`>=`/`>`) await a backend
bound-vs-bound integer primitive.

DO (one validator, two decision paths, payload-checked):

```
plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; expected_index: Integer]
Claim: Constr 0 [index: Integer; approver: PubKeyHash]
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  index_ok: index = d`expected_index
  approver_ok: approver = d`beneficiary
  ok: signed & index_ok & approver_ok
  require["claim payload mismatch"] ok
on Cancel:
  signed: d`beneficiary in ctx`tx`signatories
  require["cancel unauthorized"] signed
other: reject "unknown vault action"
```

DON'T (no redeemer side — still `KARD-E2626`; and not the pre-lock
`on Tag:` plan-route spelling, which named undeclared tags):

```
on Claim:
  ok: d`expected_index = d`minimum   / refused: payload equality needs a
  require["..."] ok                  / redeemer side (KARD-E2626)
```

---

*Prepared by the R-K lane worker (GLM-5.3-Flash); expect independent
GLM-5.3 review per COMMON-LAWS.*


---

## Gap-closure W2 stage additions (2026-10-03)

Applied verbatim from lane I-K's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/IK-REPORT.md`).

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(controller applies; numbering continues KRD-01..KRD-20):

---

**KRD-21 — Own-script identity views (`` `script `` party / policy id).**
DO: read the running script's own credential as a context-derived view
argument — the symbolic `` `script `` spelling in **party slots** and
**policy-id (currency-symbol) slots** of the KRD-20 views:
```
purpose: spending
mine: tx[`outputs;`count_at(`script)]           # outputs at MY script
paid: tx[`outputs;`lovelace_at(`script)]        # lovelace at MY script
locked: tx[`outputs;`asset_at(`script;"<56-hex policy>";"<hex tn>")]
token: tx[`outputs;`asset(`script;"<hex tn>")]  # my own policy's token
minted: tx[`mint;`asset(`script;"<hex tn>")]    # my own policy's mint
ownin: tx[`inputs;`count_at(`script)]           # my own input is spent
require["self"] (ownin >= 1) & (mine >= 1)
```
Identity comes from the transaction context only (FAM-2): under
`purpose: spending` the checked view derives the script hash from the
ScriptInfo's own TxOutRef resolved against `tx.inputs` (a complete
no-cap walk; the resolved output's payment credential must be the Script
credential); under `purpose: minting` it is the ScriptInfo's currency
symbol. Credential equality is typed (constructor tag) and bytewise on
the payload — a PubKey address carrying the own hash bytes never
matches. Malformed shapes fail closed (own reference absent from the
inputs; a PubKey credential at the own address; a ScriptInfo shape
without a derivable credential). Consumption is the KRD-20 law
(require comparisons, `&`/`|`, strict `>` per KRD-16); the hash is
derived once per require and shared by every own view in the predicate.
DON'T: write `` `script `` in a token-name slot (a token name is data,
never identity — a located refusal), treat the own script hash as a
signatory (script credentials are not signatories), or spell the own
identity as ANY literal (no 56-hex self-hash literal exists; KRD-12's
open literal decision is not needed for the own position). A standalone
own-credential = datum-field equality awaits the datum-at-script views
(KRD-15(5) remainder, lane-owned); until then spell the role-token and
outputs-at-MY-script policies with the party views above.

**Amendment to KRD-20 (DON'T clause).** The clause "key a view at
`` `script `` (own-script identity is unsanctioned until the I-*
substrate lands — record the gap per KRD-15)" is superseded by KRD-21:
`` `script `` party and policy-id views are sanctioned; that DON'T
narrows to the token-name slot and to non-context identities.

**Amendment to KRD-15(5)/(6).** In the rows narrowed by KRD-20, the
remaining "views keyed at the running script (own-script identity)" gap
is closed by KRD-21 for the value domains; the other unsanctioned
traversal shapes in (5) and the redeemer/`script_info` inspection shapes
in (6) stand as recorded.

---

---

Applied verbatim from lane D-K's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/DK-REPORT.md`).

*(controller applies; numbering continues KRD-01..KRD-19)*

---

**KRD-40 — Continuation datum reads are checked `tx[...]` views, fail-closed
and exactly-one.** (renumbered from KRD-20 on 2026-10-14, ruling 12) DO: read the unique datum-carrying output at a party
credential as a checked view — ``tx[`outputs;`datum_tag_at("cred56")]`` for
the datum's Constr tag, ``tx[`outputs;`datum_field_at("cred56"; tag; index;
`int)]`` for a declared-typed integer field — and consume it in `require` as
a policy bound (`>=`, or the attested strict `>` of KRD-16) or as the exact
next state (`=` against an integer literal):
```
/ Escrow ladder: the continuation output declares the next state and deadline.
next: tx[`outputs;`datum_field_at("cred56"; 1; 0; `int)]
require["wrong next state"] next = 2
```
The party is the validator's own script credential (own script's outputs
first); a datum-carrying pubkey output at the same spelling reads
identically. The read consumes EXACTLY ONE datum-carrying output at the
party: zero is a missing datum and two or more an ambiguous continuation —
both reject fail-closed at the read, never a silent default; a DatumHash
resolves through `tx.datums` and an unresolvable hash is missing. DON'T:
spell a field read without its declared type
(``datum_field_at(…; 1; 0)`` — arity refusal), compare a datum view with a
second view or a computed bound, or accept on an ambiguous continuation —
a wrong declared tag, an index beyond the datum's arity, and a non-`` `int ``
field all fail the read fail-closed.

**KRD-15(5) amendment** — append to row 5: *"Datum reads on outputs are no
longer in this row: the checked datum views (`datum_tag_at` /
`datum_field_at`, KRD-40) are sanctioned on the current route
(2026-10-03 gap-closure, lane D-K). The row keeps the remaining pre-lock
traversal views (`where` masks, `credential'`, `int'`, `sha256'` beyond the
checked-view set)."*

---

### Gate-run transcript pointers

All gates were executed in this session, after the two implementation
commits and before this report's commit: the full serialized suite (log
`/tmp/dk_full_test.log`), the after-pin `shasum -a 256` (five digests above,
byte-identical to the before-pins), the five after-pin route exits (all 1,
karda's diagnostic verbatim-identical to the baseline), and the two CLI
routes on an escrow-ladder program (both exit 0). The base-commit
demonstration for the five pre-existing failures ran in a throwaway clone at
`ac04a625e` (deleted afterwards; no controller-repo write).

**Round 2** (at the fixed head, before this commit): `dune build -j 1`
→ exit 0; `dune build @install` → exit 0; `dune runtest -j 1 --force
--display=short test/karda` → exit 0 (69 executables; log
`/tmp/dk2_forced_runtest.log`, decisive blocks quoted in §3);
`test_datum_views.exe` direct → `Ran: 13 tests in: 0.95 seconds. OK`;
`test_audit_plan.exe` direct → exit 1, `FAILED: Cases: 6 Tried: 6 …
Failures: 3` (both from the worktree root and from
`_build/default/test/karda` — the F3 artifact, reproduced this round);
after-pin `shasum -a 256` → five digests byte-identical to the table above;
the five after-pin route exits → all 1 (cabol `CABOL-SYNTAX-ERROR` 10:36,
pascard `PASC-E2001`, adabasic `ABAS-E2101`, karda `karda syntax line 1,
column 1-line 1, column 1: unexpected character` verbatim, cardalog
`CLOG-LC2-E-PARSE`). The stray `typescript` worktree-root file was deleted
(F4); the transcript paste inside round-1 commit `6f24c9b35` is recorded in
§6 finding 9, history not rewritten.

---

Applied verbatim from lane T-K's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/TK-REPORT.md`).

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(amends KRD-06/KRD-09/KRD-15/KRD-16; continues the v1.1 numbering with
KRD-41 — the controller owns the file and final numbering).

```markdown
**KRD-41 — Validity upper-bound view and fences (post gap-closure
2026-10-03).** (renumbered from KRD-20 on 2026-10-14, ruling 12) The checked-view idiom covers both validity endpoints:
``tx[`validity;`to]`` reads the effective *finite* upper bound in POSIX ms
— closed ``t`` ("valid through ``t``") reads as ``t``, open ``t`` ("valid
before ``t``") reads as ``t−1`` — the mirror of ``tx[`validity;`from]``
(KRD-06/KRD-09: closed ``t``→``t``, open ``t``→``t+1``). DO: fence the
upper bound bound-first against a literal (or a name bound to one) —
``require["expired";deadline >= tx[`validity;`to]]`` (inclusive through-t)
or, for the vodka ``valid_before(t)`` mapping, STRICT:
``require["expired";deadline > tx[`validity;`to]]`` (KRD-16 mirror law:
the helper's pinned strictness carries over — opshin-contains stays
inclusive on the lower bound with ``tx[`validity;`from]``, vodka
``valid_after``/``valid_before`` stay strict). View-first spellings
(``tx[`validity;`to] >= d``) are sanctioned on the value-view route.
DON'T: read an unbounded interval's upper endpoint as a value — when the
interval's upper bound is infinite (``PosInf``) or degenerate (``NegInf``)
EVERY fence over ``tx[`validity;`to]`` is FALSE (fail-closed: never
substitute the current slot time, never a sentinel integer; a policy
demanding a readable expiry rejects unbounded intervals — net relation
"stronger than the mathematical reading"); DON'T expect ``from`` to
fail-closed the same way — an infinite *lower* bound still REJECTS ON
ACCESS (KRD-06), the asymmetry is pinned by test
(``test/karda/test_karda_validity_upper.ml``); DON'T bound an upper fence
with a datum field on the checked-view route — datum-bound fences still
need the datum-schema products (KRD-15), record the gap. This amends
KRD-15: the validity endpoints are no longer "views beyond the documented
set" (KRD-15(5)/(6) validity row closed for karda).
```

Controller note (recorded collision, 2026-10-13, not renumbered): the
register carries three entries numbered KRD-20: Checked TxInfo value views
(lane VK, line 382); Continuation datum reads are checked
`tx[...]` views (lane D-K, line 612); Validity upper-bound view
and fences (lane T-K, line 683). Cite them by title or lane, not
by number alone.

---

Applied verbatim from lane M-K's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/MK-REPORT.md`).

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(controller applies; numbering continues at the controller's discretion —
the W1 lanes' proposals landed as KRD-20 on the integration branch, so
this is written as KRD-42 there; renumber freely, the ID is cited
nowhere else):

---

**KRD-42 — Integer arithmetic `` * `` / `` / `` / `` mod ``.** (renumbered from KRD-21 on 2026-10-14, ruling 12) DO: state
fee/price/bond math as integer-width arithmetic in `require` comparisons
over checked views (KRD-20), with the bound a literal, a name bound to
one, an integer view, or arithmetic over those:

```
purpose: spending
paid: tx[`outputs;`lovelace_at("<56-hex payment credential>")]
price: 1000
qty: 2
require["fee short"] paid >= price * qty
require["half escrow"] paid / 2 >= 1000000
```

`/` truncates toward zero and `mod` keeps the dividend's sign
(`quotientInteger`/`remainderInteger`), so ``(a / b) * b + a mod b = a``
for every sign combination — `-7 / 2` is `-3` and `-7 mod 2` is `-1`.
A Lovelace width scales or divides by an integer and stays Lovelace;
`%` is NOT a modulo spelling (it is the canonical line comment, KRD-02's
comment law on the canonical lexer) — modulo spells the keyword `mod`, and
a `/` that opens a line is the q-slash comment header, not an operator.
A comparison's constant bound narrows to a host integer: a literal (or
name bound to one) outside the host integer domain, or a constant that
only exceeds it by folding (`5000000000000 * 5000000000000`), refuses
`KARD-E2704` located instead of compiling at full precision.
Constant zero divisors are refused at check time (`KARD-E2031`, located
at the divisor); a divisor known only at execution is guarded at runtime
and rejects the transaction — never a default, never a partial program.
DON'T: multiply or divide two Lovelace amounts (no unit — `KARD-E2030`),
do PosixTime arithmetic, exponentiate, widen the comparison set, expect
`%` to divide (it comments out the rest of the line), fold a
non-constant bound (`+/ …` sums are another route's fold and refuse
`KARD-E2704` in view arithmetic), or bound a comparison beyond the host
integer domain — a 10^32 literal or a folded 2.5e25 product refuses
`KARD-E2704`, it does not widen the comparison's range.

**Amendment to the KRD-15 preamble** (attested-operator set): the locked
surface's sanctioned expression set now additionally includes the KRD-42
arithmetic operators `` * `` / `` / `` / `` mod `` over integer widths in
require comparisons; the expressibility-gap rows KRD-15(5)/(6) as amended
by KRD-20 are unchanged, and subtraction/addition remain unsanctioned on
this surface (the class is "arithmetic beyond +/-" because neither ever
existed here — a translation needing them still records the gap).

Controller note (recorded collision, 2026-10-13, not renumbered): the
register carries two entries numbered KRD-21: Own-script identity views
(lane I-K, line 554); Integer arithmetic `*` `/` `/` `/` `mod`
(lane M-K, line 733). Cite them by title or lane, not by number
alone.

---

---

## Gap-closure Q-R stage additions (2026-10-04)

Applied verbatim from lane QR-karda's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/QRkarda-REPORT.md`).


Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(controller applies; numbering continues KRD-01..KRD-21):

---

**KRD-22 — Route landing (2026-10-03, lane QR-karda): the base route
accepts the locked module form.** `karda check` (and compile / plan /
audit-normalize) accepts and lowers the locked q-shaped surface — the
route-landing item is closed, and checklist A6's
`accepted-pending-route` annotation is RETIRED for these forms (new
locked-form artifacts verify on the route directly):

- `/` slash comments (KRD-02 — `%` still refuses, located `KARD-E2800`);
- `imports:`PlutusV3`<Module>;` resolving through the installed module
  set (KRD-14; unknown modules refuse `KARD-E2810`, undeclared types
  `KARD-E2830`);
- policy lambdas `{[tx;datum] … }` with two-argument
  `require["msg";cond];` (KRD-07 — one scalar Boolean; an unreduced
  membership VECTOR refuses `KARD-E2822`);
- symbol-key lookup and the index-at-depth validity views
  `tx[`validity;`from]` / `tx[`validity;`to]` (KRD-06/KRD-09 and the
  T-K upper-bound law: an infinite lower bound rejects on access, an
  infinite upper bound makes every fence FALSE);
- membership `in` (KRD-10 — the complete no-cap validated walk;
  list-left membership is the KRD-08 threshold vector, consumed only by
  a fused `+/` / `&/` reduction);
- comparisons `>` `>=` `<` `<=` `=` `<>` — ordering is integer-width
  only (PosixTime/integer; byte arrays have only bytewise equality,
  `KARD-E2823` on cross-unit), equality is bytewise on bytes; a Boolean
  NEVER equals an unchecked datum field (no pinned Boolean wire
  encoding — `KARD-E2823` located, round 2);
- `&` `|`, and `+` on integer widths (the CU-039:88
  `(datum`waitTime)+datum`lockTime` window fence — this is the
  q-surface's attested addition, distinct from KRD-42's canonical-route
  arithmetic law, which stays as written);
- `1b`/`0b` atoms, the `spendingValidator[M.T; policy]` combinator
  (fixes purpose, required-Just datum presence, and the datum's Constr
  tag + exact arity — absent/malformed datums reject fail-closed), and
  the `exportValidator[`name; value]` registration (KRD-05).

DO (the locked fixture's own shape, now route-verified):

```
/ Pure business logic receives checked TxInfo and VestingDatum values.
imports:`PlutusV3`VestingDatumV1;
claimLogic:{[tx;datum]
  require["unauthorized";(datum`beneficiary) in tx`signatories];
  require["too early";tx[`validity;`from]>=datum`deadline];
  1b
 };
compiledValidator:PlutusV3.spendingValidator[
  VestingDatumV1.VestingDatum;
  claimLogic
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

DON'T: write `module`/`constrType`/`cast` in an artifact (module-side
vocabulary — imports resolve through the installed module set; the census
attests them only inside comments); call a helper lambda (`f[…]` refuses
`KARD-E2829` — helpers are registered records, "contract records, not
entries", until a call is attested); comment with `%` (`KARD-E2800`,
KRD-02); compare a Boolean with an unchecked datum field (`KARD-E2823`
located — no Boolean wire encoding is pinned; round 2); or register no
entry (a KRD-17 no-export posture refuses `KARD-E2832` — it records the
gap in LIMITATIONS, it does not check green).

---

## Gap-closure W3 stage additions (2026-10-05)

Applied verbatim from lane XR-karda's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/XRkarda-REPORT.md`). Numbering: **KRD-23 as drafted** —
the round-1 dossier's "next free is KRD-22" triviality predates this
pass's Q-R application of KRD-22 above; no renumber is needed.


Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(controller applies; numbering continues at the controller's discretion —
written as the next KRD number):

---

**KRD-23 — The rewarding purpose boundary (`rewardingValidator`).** The
locked four-part module form (KRD-03) extends additively: the purpose
combinator family gains `name:PlutusV3.rewardingValidator[Module.Type;
policy];` with the policy lambda exactly `{[tx;cred]}` — `tx` is the
checked TxInfo, `cred` is the reward credential (the stake credential the
reward is paid to — the withdrawals view, identity-from-context only,
FAM-2; the boundary never fabricates identity and there is no literal
spelling for it, KRD-12). The declared record `Module.Type` is the
**datum-declared credential**: the imported datum module declares the
reward credential's shape, the combinator fixes its Constr tag and exact
arity at runtime (mirroring "the combinator fixes datum type"), and
`cred`<field>`` reads the declared fields through the schema-typed
datum-field machinery (unknown keys refuse `KARD-E2826` located; byte
fields decode at the use). The V3 Credential shapes are
PubKeyCredential `Constr 0 [B]` and ScriptCredential `Constr 1 [B]`, so a
tag-0 single-PubKeyHash record (e.g. the mined
`BeneficiaryDatumV1.BeneficiaryDatum`) declares exactly the stake-key
credential and a tag-1 single-ScriptHash record the script-stake
credential — the declared shape IS the pubkey/stake-key predicate, one
artifact per decision path. The policy body keeps every locked law
(KRD-06/07/08/09/10): the sanctioned rewarding legs are the declared
payload's membership in `tx`signatories``, its bytewise equality against
a byte-typed value, and the validity fences. ScriptInfo must be the
rewarding shape `Constr 2 [Credential]` — a wrong-purpose shape rejects
fail-closed at the boundary, as does a credential that mismatches the
declared record. Exactly one purpose combinator per artifact (spending XOR
rewarding, KRD-05); the export names the combinator binding.

DO (the claim-authorization policy: the stake key holder signs):

```
/ reward claim policy: the stake key holder signs
imports:`PlutusV3`BeneficiaryDatumV1;
claimReward:{[tx;cred]
  require["unauthorized";cred`beneficiary in tx`signatories];
  1b
 };
compiledValidator:PlutusV3.rewardingValidator[
  BeneficiaryDatumV1.BeneficiaryDatum;
  claimReward
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

DON'T: compare the BARE `cred` (it is not a byte value — it reads only
through its declared views; `cred in tx`signatories`` refuses
`KARD-E2825`); order or integer-compare the payload (`cred`beneficiary>=5`
refuses `KARD-E2823` — bytes have only bytewise equality, KRD-09); spell
the expected recipient as a 28-byte literal (KRD-12's open decision —
"reward to the datum's beneficiary" stays a recorded gap: the rewarding
ScriptInfo carries no datum instance, so the cross-purpose
datum-declared-recipient equality is NOT expressible here; net relation:
weaker than the source policy, fail-closed on the unreadable leg); read
the withdrawn lovelace quantity (`tx.wdrl` has no locked view — record
the gap, KRD-17); or apply both purpose combinators in one artifact
(`KARD-E2831`).

**Amendment to KRD-15(2).** The non-Spending purposes row narrows:
`rewardingValidator` is sanctioned (this rule); the row's remainder —
minting, certifying, voting, proposing combinators — stands as recorded.

---

residual-closure R1 lane K1 (2026-10-07), reviewed ACCEPT, merged; KRD-24 as drafted.

**KRD-24 — The library-only module posture.** A source module that
declares NO on-chain endpoint (a pattern/utility library: no validator,
no policy, no script purpose of any kind) translates as pure
helper-lambda records only: no `imports:` line is fabricated for it, no
purpose combinator is applied, and no `exportValidator` registration is
written. The route's `KARD-E2832` refusal of such an artifact is the
SANCTIONED RECORD of the posture, not a lane failure: KRD-17's
no-export rung records the gap in the unit's LIMITATIONS — for a
library the net relation is "deploys nothing; accepts nothing and
rejects nothing; neither weaker nor stronger, the source defines no
endpoint" — and the posture is regression-pinned by a test asserting
the refusal.

DO (the library shape; helpers as records, no endpoint):

```
/ purpose: none (library module -- no validator or script purpose in source)
transferScopeCovers:{[proofNodeIndices;ownRegistryNodeIdx]
  coveredCount:+/ownRegistryNodeIdx=proofNodeIndices;
  coveredCount>=1
 };
```

DON'T: fabricate a purpose combinator for a library (a
`spendingValidator` registration invents an entry and a required-Just
datum the source does not declare — the CU-084/CU-160 ground); state
"none" by surrogate (a threshold or membership over live context data
teaches a condition where the source states none — KRD-10's DON'T); or
read this rule as license to weaken the four-part law for
endpoint-bearing modules — `KARD-E2832` remains the law for any
artifact whose SOURCE declares an endpoint this surface can state: a
no-export posture on a statable endpoint records a gap, it never checks
green.

residual-closure R1 lane K2 (2026-10-07), reviewed ACCEPT, merged; renumbered KRD-24 (as drafted) → KRD-25.

**KRD-25 — Code-less (records-only) artifacts refuse fail-closed; the
no-export family never checks green.** A `.karda` artifact whose significant
(non-comment) source is empty — a pure gap-recording artifact — is owned by
no route: the locked q-surface gate, the narrowing and script-argument
splits, and the canonical parser all decline it, and the vector-legs
fallback scans zero non-comment lines and refuses fail-closed `KARD-E2400`
(`karda vector: empty`, EOF span — the single producer of that message,
`src/karda/surface.ml:445-450`; a code-bearing artifact can never produce
it). This is the upstream half of KRD-22's no-export law ("it records the
gap in LIMITATIONS, it does not check green"): a code-bearing no-export
artifact refuses `KARD-E2832`; a code-less one refuses `KARD-E2400` at
route selection. DO: keep a wholly-inexpressible row comment-only with the
full contract-as-prose header (the CU-084/CU-086/CU-201 disposition family),
and verify it by the recorded refusal — diagnostic code and first stderr
line — never by exiting green. DON'T: expect `karda check` to pass a
comment-only artifact or file its refusal as a route bug (the fail-closed
is the posture working); classify a `KARD-E2400` row as the R4
list-traversal class — the vector-empty refusal is decided before any
operand exists, and list-shaped operands in code-bearing artifacts refuse
at parse/type level (KARD-E2801 on the symbol-vector spelling, KARD-E2822
on the attested vector-leg shape), never `vector: empty`; or trim an
inexpressible leg into a purpose-swapping surrogate to clear the route.

Minimal DO (a records-only artifact, verified by its refusal):

```
/ unit-id: CU-086-parameter-validation
/ ... provenance header ...
/ Mapping: the source declares no validator entry ... nothing is exported.
(whole file comments; `karda check` exits 1, `karda vector: empty` — the recorded evidence)
```

DON'T (forcing the route green by fabricating an entry the source does not
have):

```
compiledValidator:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;
  claimLogic];                                   / purpose swap: the source is
PlutusV3.exportValidator[`compiledValidator;     / minting/library — forbidden
  compiledValidator];
```

residual-closure R1 lane K4 (2026-10-07), reviewed ACCEPT, merged; renumbered KRD-24 (as drafted) → KRD-26; its one-line KRD-16 amendment is applied in the KRD-16 section above.

**KRD-26 — Datum reads name the imported record's declared fields
(alignment doctrine).** A symbol-key datum read resolves against the
imported module's declared field set (KRD-06); an artifact whose policy
reads a key the record does not declare is aligned, never silenced: the
sanctioned fixes are (a) renaming the read to the declared name of the SAME
record position with the same type — datum reads compile by field index, so
a same-position rename is wire-equivalent (the compiled read is
`LDatumField(index, …)`; positions come from the mined record's ordered
field list, and a unit whose record names a position differently is the
module's recorded `alternates` entry, citable evidence for the alignment);
(b) re-targeting the `imports:` line to ANOTHER INSTALLED module that
actually declares the field — sanctioned when that module was mined from
the SAME unit's records (its `shape_source` cites the unit), and the
combinator then names that module's declared constructor; (c) otherwise the
row records the gap: the field, the full declared set it misses, and the
unblocking stage — extending the mined module set is a CONTROLLER decision
(`src/family_datums/` is outside every FE lane's ACL). DON'T: rename a read
to a declared field of a different slot (a POSIX deadline slot is not a
vesting start; a byte beacon field is not a signer key — the substitution
compiles and silently re-writes the policy); inline-declare a datum shape
(KRD-14); or treat the census row (which module an artifact imported at
mining time) as a restriction on which installed module an artifact may
import.

DO (CU-163, the position-0 rename; CU-211, the same-unit import re-target):

```
imports:`PlutusV3`CrowdfundDatumV1;        / declares beneficiary: PubKeyHash
require["unauthorized";(datum`beneficiary) in tx`signatories];

imports:`PlutusV3`VestingV1;               / this unit's own mined state record
compiledValidator:PlutusV3.spendingValidator[ VestingV1.vesting; vestingLogic ];
```

DON'T (the slot substitution — compiles, wrong policy):

```
imports:`PlutusV3`VestingDatumV1;          / declares {beneficiary; deadline} only
require["claim before vesting start";tx[`validity;`from]>datum`deadline];
/ refused by honesty, not by the checker: reads the deadline slot as the
/ vesting start — a declared field is not thereby THIS field (KRD-06 law
/ extended from keys to slots; the unknown-key refusal itself stays)
```

residual-closure R3 lane MK (2026-10-08), reviewed ACCEPT, merged; KRD-27 as
drafted, with its KRD-15(2) amendment and KRD-23 note supersession below.

**KRD-27 — The minting purpose boundary (`mintingValidator`) and the
mint value view.** The locked four-part module form (KRD-03) extends
additively: the purpose combinator family gains
`name:PlutusV3.mintingValidator[Module.Type; policy];` with the policy
lambda exactly `{[tx;policy]}`. The declared record `Module.Type` is the
**datum-declared policy id**: the minting ScriptInfo is itself a Constr
(`Constr 0 [CurrencySymbol]`), the combinator fixes its Constr tag and
exact arity against the imported record at runtime — a wrong-purpose
shape (spending Constr 1, rewarding Constr 2, certifying Constr 3, …)
and a declared arity the minting shape cannot have both reject
fail-closed at the boundary — and `policy`<field>`` reads the declared
fields off the ScriptInfo's own field list (field 0 IS the
context-derived own policy id — identity from context only, FAM-2;
unknown keys refuse `KARD-E2826` located with the policy noun; a
single-PubKeyHash/ScriptHash record declares exactly that shape). The
policy body keeps every locked law (KRD-06/07/08/09/10) and gains the
**mint value view**: `tx[`mint;`asset(`script;"<token-name>")]` — the
minted quantity of one token under the context-derived own policy id.
The policy slot is the symbolic `` `script `` ONLY: a literal or other
symbol refuses located (`KARD-E2827`, FAM-2; KRD-12's literal posture
stands — identity literals are unspelled on this surface). Token names
are even-length hex up to 32 bytes, possibly empty (the KRD-20
value-view identity law); the view is an Integer width consumed by the
require-comparison machinery (strict `>` per KRD-16), absent assets read
0, and `+/` over it refuses (a view is a read, not a fold — KRD-20).
Malformed own identity fails closed (an own reference not among the
inputs; a PubKey credential at the own address; the view under a
rewarding host). Exactly one purpose combinator per artifact (spending
XOR rewarding XOR minting, KRD-05); the export names the combinator
binding.

DO (the NFT one-shot policy: at most one token of this policy's empty-named asset):

```
/ minting policy: mint at most one empty-named nft of this policy
imports:`PlutusV3`BeneficiaryDatumV1;
mintNft:{[tx;policy]
  require["mint cap";tx[`mint;`asset(`script;"")] <= 1];
  1b
 };
compiledValidator:PlutusV3.mintingValidator[
  BeneficiaryDatumV1.BeneficiaryDatum;
  mintNft
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

DON'T: spell the policy id as a literal (`tx[`mint;`asset("<56-hex>";"6e6674")]`
refuses `KARD-E2827` — KRD-12's open decision is not opened by this rule;
the own id arrives from the context); read the whole mint census (a
"nothing else minted under my policy" leg is the R4 whole-map class —
record it, KRD-17); compare the BARE `policy` (it is not a byte value —
`policy in tx`signatories`` refuses `KARD-E2825`); order the policy id
(`policy`beneficiary>=5` refuses `KARD-E2823`); or apply both purpose
combinators in one artifact (`KARD-E2831`).

**Amendment to KRD-15(2).** The non-Spending purposes row narrows again:
`mintingValidator` is sanctioned (this rule); the row's remainder —
certifying, voting, proposing combinators — stands as recorded (the
CERTIFYING/VOTING/PROPOSING wave is the goal's next R3 lane batch).

**Amendment to KRD-23's X-R note.** The minting design note recorded
there ("every real minting policy would degenerate … no minted-amount
views") is superseded by this rule: the minted value (asset name +
quantity) is a sanctioned locked-surface policy leg, and the K2
recorded-gap rows' hosting gap is closed (their remaining legs are
assessed in the R3-MK lane report §5).

---

residual-closure R3 wave-2 lane XK (2026-10-08), reviewed ACCEPT, merged; KRD-28 as drafted, with its KRD-15(2) closure amendment below.

**KRD-28 — The certifying, voting, and proposing purpose boundaries
(`certifyingValidator`, `votingValidator`, `proposingValidator`).**
The locked four-part module form (KRD-03) extends additively: the
purpose combinator family gains
`name:PlutusV3.certifyingValidator[Module.Type; policy];`,
`name:PlutusV3.votingValidator[Module.Type; policy];`, and
`name:PlutusV3.proposingValidator[Module.Type; policy];` with the
policy lambda exactly `{[tx;cert]}` / `{[tx;voter]}` /
`{[tx;proposal]}`.  Each combinator fixes ITS purpose's ScriptInfo
shape (certifying: Constr 3 [Integer; TxCert], exact arity 2; voting:
Constr 4 [Voter], exact arity 1; proposing: Constr 5 [Integer;
ProposalProcedure], exact arity 2) and the declared record is the
DATUM-DECLARED SUBJECT CELL: the declared Constr tag + exact arity are
fixed at runtime against the purpose's cell — the certifying TxCert
(field 1), the voting Voter (field 0), the proposing ProposalProcedure
(field 1; the V3 shape is Constr 0 [deposit; returnAddr;
governanceAction], so a record declares it field-order-mapped) — a
wrong-purpose ScriptInfo, a wrong ScriptInfo arity, and a subject
shape the declared record cannot have all reject fail-closed at the
boundary (the declared shape IS the runtime predicate: "which cert
kind" / "which role voted" — the rewarding credential law).  The
policy's second parameter reads the subject's declared fields
(`cert`field`` / `voter`field`` / `proposal`field``; unknown keys
refuse `KARD-E2826` located with the certificate/voter/proposal
noun).  The policy body keeps every locked law (KRD-06/07/08/09/10).
Context-only value legs (FAM-2): a bytes-typed subject field walks
`tx`signatories` membership (`voter`key in tx`signatories` — "the
voter signed this tx"); a bare-Integer field fences
(`proposal`lockUntil>=500` on the REAL lovelace deposit); the validity
fence
works under all three.  A field whose runtime value is a nested
Constr (a Credential; the governance action) is opaque: a byte use
compares false, an integer use fails the CEK — fail-closed (the
governance action has NO shape views on this surface; record the
gap, KRD-17).  The mint view checks under these purposes and fails
closed at runtime (no derivable own policy id — FAM-2; KRD-27's
mint boundary is untouched).  Exactly one purpose combinator per
artifact (spending XOR rewarding XOR minting XOR certifying XOR
voting XOR proposing, KRD-05); the export names the combinator
binding.

DO (a voting policy: accept only when a committee-member voter whose
key signs this transaction voted):

```
/ voting policy: the committee voter must have signed this tx
imports:`PlutusV3`BeneficiaryDatumV1;
committeeSigns:{[tx;voter]
  require["the voter did not sign";voter`beneficiary in tx`signatories];
  1b
 };
compiledValidator:PlutusV3.votingValidator[
  BeneficiaryDatumV1.BeneficiaryDatum;
  committeeSigns
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

DON'T: declare a voter/procedure record whose field order does not map
the V3 cell's positional shape (a `[price; vendor; owner]` record under
proposing reads the return address from the GOVERNANCE ACTION slot —
the field mapping is positional, KRD-14's declared-shape law); expect
a governance-action leg (`proposal`beneficiary = …` on its Constr never
passes — no shape views; record the gap, KRD-17); read the certifying
ScriptInfo's Integer index (no surface spelling — the boundary's honest
extent); apply both purpose combinators in one artifact (`KARD-E2831`).

**Amendment to KRD-15(2).** The non-Spending purposes row CLOSES:
`rewardingValidator` (X-R), `mintingValidator` (KRD-27), and now
`certifyingValidator` / `votingValidator` / `proposingValidator`
(KRD-28) are all sanctioned — every Plutus V3 script purpose carries a
locked-surface boundary.  The row's recorded remainder is empty; the
K1 recorded-gap rows of these purposes keep their artifact-level
dispositions (their residual blocking forms — multi-entry modules,
constructor dispatch, data traversal, identity literals — are the
R4/queued classes, not purpose-hosting gaps).

---

residual-closure R4-P1 lane R4P1K (2026-10-13), reviewed ACCEPT, merged; KRD-29 as drafted.

**KRD-29 — Script parameters (deployment sidecar; applied instance).**

> **KRD-29 — A karda script parameter is declared in a `params:` block
> (`params:`fee`minimum`) and valued ONLY from the deployment sidecar at
> compile time (SUB-PARAM-1: `karda compile file.karda --params
> deployment.json`); the applied instance is the only deployable
> artifact.** The block is a backtick symbol vector of names in
> declaration order — the locked surface's own name-vector idiom
> (`imports:`PlutusV3`VestingDatumV1;`); ``params:[a; b]`` is an ordinary
> binding and stays one. Declared names are LEADING entry binders: the
> compiler substitutes the sidecar's raw-Plutus-Data values before
> optimization and emits the instance whose only remaining binder is
> `ctx`; its own hash (hash-after-apply) is the deployment hash — never
> hash the curried form. A declared-but-unvalued block compiles as the
> curried AUDIT form with the `BE-PARAM-AUDIT` warning: not deployable.
> A declared name consumes as a unit-free integer bound (read through
> `unIData`; any other Data rejects fail-closed) — the parameter channel
> is DATA ONLY: it must not carry functions (CC-0238 posture) and must
> never derive identity — policy ids, key hashes, script hashes still
> arrive only from the script context (FAM-2 unchanged); identity
> literals remain unsanctioned in source AND sidecars (KRD-12). A
> constrType-typed parameter spelling is NOT sanctioned until a
> parameter-consuming expression form exists (parameter datum
> destructuring); an annotation without a consumer is documentation-only
> surface (the KRD-19(3) gap class).

DO (a deployment-parameterized threshold; `dune exec karda -- compile
claim.karda --params claim.sidecar.json`):

```karda
purpose: spending
params:`minimum
paid: tx[`outputs;`lovelace_at("aaaa…56-hex…")]
require["too little"] paid >= minimum
```

```json
{"params": [{"name": "minimum", "data": "1864"}]}
```

→ applied instance `λctx. … (unIData (con data (i 100))) …`, deployed BY
ITS OWN HASH; the same source with `"data":"18c8"` is a different
instance that rejects what the first accepts.

DON'T: inline a parameter value into source or a comment (that is the
FAM-2 placeholder-mutation failure; KRD-19(3) relocation stays the
default where a parameter would change the policy); deploy or hash the
curried audit form; spell the block `params:[a; b]` (an array-literal
binding, not the block); name a parameter `ctx` (the entry binder) or
collide it with a binding; apply out of declaration order (binder-order
law); or use a sidecar value as a policy id / key hash / script hash — a
sidecar configures what the policy checks, never what the script IS.

---

residual-closure R4-P2 lane R4P2K (2026-10-13), reviewed ACCEPT after fix
round (round-2 re-review), merged; KRD-29 amendment as drafted.

**KRD-29 amendment (append to the existing row's law text):**

> The parameter channel carries deployment CONFIGURATION, and the corpus
> records its two consumption walls: a declared name consumes as a
> unit-free integer bound (`unIData`; any other Data rejects fail-closed
> at the CEK), and no value in source or sidecar may be an identity
> (KRD-12; FAM-2 unchanged). A `params:` block on an artifact that states
> no consuming entry is documentation-only surface — the KRD-19(3) gap
> class — and MUST NOT be written to turn a recorded gap green: the
> applied instance is evidence only when a stated entry's predicate
> consumes the parameter.

DO (the class the corpus now attests as served-when-unblocked):

```karda
purpose: spending
params:`minimum
paid: tx[`outputs;`lovelace_at("aaaa…56-hex…")]
require["too little"] paid >= minimum
```

DON'T: decorate a no-export or comment-only artifact with a `params:`
block to flip its census class (the module still applies none —
KARD-E2832 — and the declaration is documentation-only surface); supply
a sidecar value that is a policy id / key hash / credential / script hash
(identity arrives only from the script context, KRD-12/SUB-PARAM-1);
expect a ByteArray/TxOutRef/Value parameter to work — the channel reads
integer bounds, and a parameter-consuming form for non-integer Data is
the recorded unblocking stage (CU-113/CU-166 notes name their rows'
stages).

---

residual-closure R4 census lane R4MV (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; KRD-30 as drafted (final id equals the draft id).

**KRD-30 — The mint census views (`count_at`, `count` over `` `mint ``).**
The checked value-view grammar (KRD-20) and the locked module surface
(KRD-27) gain the census half of the mint view: `tx[`mint;`count_at(p)]`
— the number of DISTINCT token names minted under the policy `p`
(`` `script `` = the context-derived own policy id, FAM-2; a 56-hex
literal is the checked route's keyed spelling) — and `tx[`mint;`count]`
— the number of distinct (policy, token) assets of the WHOLE mint map.
Burn entries count; an absent policy reads 0; the walks are the
complete no-cap fix traversals (KRD-10). Consumption follows the value
views: require comparisons against integer literals (KRD-20's law),
`=` included — an exact census is a read, not a fold. The locked
surface refuses a literal census policy slot with the mint view's own
wording (KARD-E2827, FAM-2/KRD-12). The whole-map composition states
"nothing else minted": `(tx[`mint;`count_at(`script)] = 1) &
(tx[`mint;`count] = 1)` — the R3-MK-deferred whole-Value singleton
leg.

```q
purpose: spending
under: tx[`mint;`count_at(`script)]
whole: tx[`mint;`count]
require["nothing else minted"] (under = 1) & (whole = 1)
```

DON'T: key the locked-surface census with a literal policy slot (the
E2827 FAM-2 refusal), or treat an absent policy's 0 as a whole-map
reading (`count` is the whole map; `count_at` is per-policy).

---

residual-closure R4 census lane R4RI (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; renumbered KRD-30 (as drafted) → KRD-31. Amends KRD-15(5)/(6) (the old entry is not edited). Application-time presentation correction: the proposal's two heading lines are joined into one bold register title.

**KRD-31 — The `reference_inputs` checked views: the read side of the ledger, never spent.**

**DO** — read the reference inputs as checked views in the locked
index-at-depth idiom (KRD-20's law, over TxInfo field 1; reference
inputs are TxInInfo rows — read, never spent):

```
purpose: spending
refs: tx[`reference_inputs;`count_at("<56-hex>")]
refpaid: tx[`reference_inputs;`lovelace_at("<56-hex>")]
reflocked: tx[`reference_inputs;`asset_at("<56-hex>";"<56-hex cs>";"<hex tn>")]
referenced: tx[`reference_inputs;`asset("<56-hex cs>";"<hex tn>")]
require["settings referenced"] referenced >= 1
```

Keys: `count_at` / `lovelace_at` / `asset_at` at a party (the
inputs-domain set) plus the party-less `asset` fold (the outputs-key
mirror). Parties are KRD-20 parties (quoted 56-hex, or `` `script ``);
consumption is the KRD-20 law (require comparisons over views and
integer bounds, `&`/`|`, strict `>` per KRD-16). Absent parties and
absent assets read 0; malformed ledger structure fails the
transaction at the CEK; walks are complete (no numeric cap, KRD-10).
This amends KRD-15(5)/(6): the reference-input VALUE and PRESENCE
views are sanctioned; the reference-input DATUM read stays recorded
(the datum views are outputs-only).

DON'T: treat a reference input as spendable state (`` `inputs `` and
 `` `reference_inputs `` are distinct domains — a token SPENT in
 `inputs` never satisfies a `reference_inputs` read, pinned by test);
consume a view outside a require comparison; key a view at a token
name; or expect a pubkey-credentialed reference input to match a
script party (typed credential equality, KRD-20's law).

---

residual-closure R4 census lane R4PI (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; renumbered KRD-30 (as drafted) → KRD-32. Posture entry: it records the positional-I/O posture and sanctions nothing new.

**KRD-32 — Positional I/O posture: index-at-depth is a TxInfo checked
view only.** DO: read ledger facts through the sanctioned checked views
(KRD-06/KRD-20) and count idioms (KRD-08); a positional read
(`list.at`, `!!`, `inputs[i]`, redeemers-by-index) has no locked
spelling — keep the source's fetch protocol as contract prose (KRD-17)
naming the position. DON'T: extend the view vocabulary with positional
keys (`tx[`inputs; 0]` refuses — unknown-key law, KRD-06) or guess a
redeemers view (KRD-15(6)).

---

residual-closure R4 census lane R4CL (2026-10-13), reviewed ACCEPT by gpt-6.1-sol (round-3 review after fix rounds 1 and 2), merged; renumbered KRD-30 (as drafted) → KRD-33. Application-time correction: the lane text said that `+/` or `&/` over an unchecked datum list does not compile (KARD-E2801 [BE-CPS-WF], lk_red_head). Two compiler fixes have landed since (f633e1d24: the reduction walker binds the list head, so `+/` sums the elements and `&/` is true when every element is non-zero, a non-integer element or a non-list operand failing closed at run time; 2336d13d6: `&/` over a membership vector is the all-hold fold, the empty vector holds, while `+/` over a membership vector counts). The sentences now state that behaviour (probed with karda check and compile; tests test/karda/test_karda_reduce_unchecked.ml and test_karda_reduce_membership.ml), and the report-internal pointer "see Fix round 2" is removed. The point that `count[...]` reads no element stands.

**KRD-33 — The list-length operator `count[...]` counts a data list;
bare `count` stays a name.** DO: read the number of elements of a
data-list value — a datum's list-typed field
(`n:count[datum`signers];` over a `T_list T_pub_key_hash` field), a
Constr field list, the signatory view
(`ns:count[tx`signatories];`), or an unchecked datum field — and
consume it in the usual integer comparisons/compositions. The length
walk inspects no elements: `count` is a length, not a sum or a
validation — the `+/` and `&/` reductions read every element (the KRD-08
division of labor). Over a Boolean membership vector
(`signed:(datum`signers) in tx`signatories;`) `+/signed` counts the
needles present and `&/signed` is true when every needle is in the list
(the empty vector holds). Over an unchecked datum list (`s:+/datum`data;`,
`a:&/datum`data;`, or through a bound name `xs:datum`data; s:+/xs;`) `+/`
sums the elements and `&/` is true when every element is non-zero; a
non-integer element or a non-list operand fails closed at run time.
`count[...]` reads nothing per element. An empty list counts 0; a non-list operand
faults the CEK at the untag — fail-closed, never a zero count.
Scalars, Booleans, membership vectors, and `tx[...]` views refuse
located (`KARD-E2905`: "`count` counts a data list (a signatory
list, Constr fields, or an unchecked list field)" — a view is a read,
never a traversal). Operand law (landed): `TBytesList | TDataList |
TUnknown`. The bracket application `count[...]` is the documented
spelling (the landed M4 prim also accepts juxtaposition, as in
`count constrFields ctx`redeemer`); `count` NOT applied is never the
operator — it stays an ordinary name, so the canonical threshold idiom
`count:+/signed; enough:count>=datum`minNumSignatures` keeps its exact
reading, and a bare `count` read with no binding refuses (`KARD-E2821`).
DO (the declared-quorum guard, CU-061's
`signers_nr >= threshold` shape):

```
n:count[datum`signers];
require["no signers declared";n>0];
require["quorum of declared signers";n>=datum`threshold];
```

DON'T: read `count` unapplied expecting the operator (`n:count;`
refuses `KARD-E2821`, "primitive `count` is not a value: call it, as
in count[...]"); count a vector or a view (`count[signed]`,
`count[tx[`validity;`from]]` refuse — reduce the vector, read the
view); call the prim after binding the name — under KRD-06's ordering
law a program VALUE binding named `count` shadows the prim, so a
`count[...]` call after `count:+/signed;` refuses located
(`KARD-E2905` — "bound to data, not a function"); when both appear,
call the prim first (`c2:count[datum`signers]; count:+/signed; …`
checks green); or substitute the membership sum for the length:
signers `[a; a; dud]` count 3 while `+/((datum`signers) in tx`signatories)`
counts 2 — a `>=3` quorum is TRUE under one and FALSE under the other
on the same context (the value-pinned discriminator).

---

residual-closure R4 census lane R4BS (2026-10-13), reviewed ACCEPT by gpt-6.1-sol (round-4 review after fix rounds 1 to 3), merged; renumbered KRD-30 (as drafted) → KRD-34. Application-time example correction: the named guard uses > 4 rather than >= 4 so that a four-byte label with an empty body rejects, as the caption requires.

**KRD-34 — The locked route's byte views: computations over byte values,
spelled `bytes[`key(args)]`.** The reserved domain word `bytes` admits
exactly five views with fixed arities: `bytes[`len(x)]` (the byte length
of x, Integer), `bytes[`at(x;i)]` (the byte at Integer index i, Integer),
`bytes[`slice(x;from;to)]` (x[from,to), bytes — the Aiken reading, lower
inclusive / upper exclusive), `bytes[`concat(x;y)]` (x ++ y, bytes), and
`bytes[`int(x)]` (the big-endian unsigned integer decode of x, Integer).
Operands are BYTE VALUES: a declared bytes-shaped datum field (bytes /
pub_key_hash / script_hash), a quoted-string byte operand (the sanctioned
bytewise-equality operand class), or another byte view's byte result.
Index/length arguments are Integer widths (an unchecked field is
admissible and decodes at the use); PosixTime and Boolean refuse
`KARD-E2833` located (a byte index is a width, not a unit — KRD-09).
Byte results consume ONLY as byte values: bytewise `=`/`<>` and `in
tx`signatories``; integer results consume as Integer widths (`>`/`>=`/
`<`/`<=`/`=`/`<>`/`+`). Lowering is the UPLC byte builtins
(lengthOfByteString/indexByteString/sliceByteString(start, to−from)/
appendByteString/byteStringToInteger big-endian). Fail-closed: an
out-of-range `at` index faults the CEK on every context; an inverted
slice yields the empty byte string (the builtin's clamp law — a value,
pinned); a non-bytes field faults the UnBData decode at the use. NO new
byte literal is sanctioned (KRD-12/FAM-2 stand); NO encode direction
exists (no int-to-bytes, no consByteString — record the gap). Unknown
byte-view keys and malformed arities refuse `KARD-E2801` located at the
parse; bare `bytes` (no bracket) remains an ordinary name.

DO (the CIP-68 token-name census leg, end-to-end on declared bytes:
the 4-byte CIP-68 label must match the policy's own label field and the
body must be non-empty):

```
imports:`PlutusV3`AuctionDatumV1;
labelCheck:{[tx;datum]
  require["label"; bytes[`slice(datum`asset_name; 0; 4)]
                      = bytes[`slice(datum`asset_policy; 0; 4)]];
  require["named"; bytes[`len(datum`asset_name)] > 4];
  1b
 };
c:PlutusV3.spendingValidator[
  AuctionDatumV1.AuctionDatum;
  labelCheck
 ];
PlutusV3.exportValidator[`c;c];
```

DON'T: spell a byte index as a time (`bytes[`at(x; datum`expiration)]`
refuses `KARD-E2833` — PosixTime is a unit, KRD-09); order computed bytes
(`bytes[`slice(…)] < bytes[`slice(…)]` refuses `KARD-E2823` — byte
arrays have only bytewise equality); expect a byte literal or an
int-to-bytes form (KRD-12/FAM-2 open; the encode direction is recorded,
not shipped); consume a byte result as an integer (`bytes[`concat(…)]
>= 1` refuses); key the domain with anything but the five views
(`bytes[`nosuch(x)]` refuses `KARD-E2801`).

---

explicit-purpose follow-up (2026-10-13): user ruling of 2026-10-13 (lode/language-family/explicit-purpose-2026-10-12/DECISION.md, "PasCard rulings of 2026-10-13" and "Sidecar value rule in the other languages"); implemented by Claude Sonnet 5.5 agents, verified by the controller (Claude Opus 5.5) with value probes and the full test gate; KRD-29 amendment.

**KRD-29 amendment (sidecar value type):**

> Every Karda parameter is read as an integer. A sidecar value that is not
> integer Data is now a compile error with the code `BE-PARAM-TYPE`; no
> artifact is written. This replaces the sentence of the earlier amendment
> that such a value "rejects fail-closed at the CEK": a deployment file
> with a wrong value no longer compiles to a script that rejects every
> transaction. Unknown names, a wrong count and a malformed sidecar keep
> their codes (`BE-PARAM-NAME`, `BE-PARAM-ARITY`, `BE-PARAM-SIDECAR`,
> `BE-PARAM-DATA`) and are reported first.

DO: give each declared parameter an integer, for example
`{"params":[{"name":"minimum","data":"1864"}]}` (CBOR for 100).

DON'T: give a byte string, a list, a map or a constructor. The compiler
answers, located in the sidecar file:
`[BE-PARAM-TYPE] parameter 'minimum' must be an integer (Karda reads every parameter as an integer), but the sidecar value is a byte string`.

---

cost research, strictness equalization (ruling 1 of 2026-10-13), lane family/eq-karda (2026-10-14), author grok-4.7, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/eq-karda/REVIEW.md`: REVISE; `REVIEW-R2.md`: ACCEPT), merged; KRD-35 as proposed. Application-time correction from the review: "every program" is qualified as every program that uses the shipped `PlutusV3` adapter. The reviewer ran the 70 DO and DON'T rows on the merged compiler.

**KRD-35 — The spending combinator validates the spent output reference.** Every program that uses `PlutusV3.spendingValidator` of the shipped `PlutusV3` adapter (`src/karda/lib/PlutusV3.karda`) casts `spending`txOutRef` to `TxOutRef` before the datum. The cell must be a constructor, constructor tag 0, with exactly two fields: bytes of any length, then an integer of any sign. A miss ends at the script's Error term.

DO: write the policy with `PlutusV3.spendingValidator`. A well-formed reference passes this cast and the policy runs, including an empty transaction id, a negative index, and a transaction id that is not 28 or 32 bytes (`c01tx` passes).

DON'T: spend against constructor tag 1, a third field, an integer in place of the constructor, a non-bytes id, a non-integer index, or a one-field reference. Each of those rejects with the error term on every program that uses the combinator. The older `s: Spending` boundary reads a reference field only when the program names it, and it does not perform this check.

A helper in the program whose name is a library primitive (`cast`, `constrTag`, `constrFields`, `count`, `first`) does not capture calls written in the shipped `PlutusV3` adapter: those calls resolve in the library's own scope. A callback passed to the combinator still runs, and a call the program itself writes still uses the program's lambda of that name.

---

residual-closure strictness work, round 2 (rulings 5, 9 and 16 of 2026-10-14), lane family/eq-karda, author grok-4.7, reviewed by gpt-6.1-sol in three rounds (`lode/critical-review/cost-autoresearch/eq-karda/REVIEW-ID.md`: REVISE, four changes; `REVIEW-ID-R2.md`: REVISE, a scope leak; `REVIEW-ID-R3.md`: ACCEPT, register text checked), merged; KRD-36 as proposed. Application-time correction: statements about "the pinned evaluator" name the evaluator pinned before 2026-10-14; the pin moved that day.

**KRD-36 — The locked boundary checks the script context before it unwraps it.** Parity with PasCard is the fixture's 118 rows, and only those rows. On this compiler the fixture matrix is 48 accept and 70 reject by check under both evaluators.

The evaluator pinned before 2026-10-14 (pluc-private `aff38dcc`) sends constructor tag 2 to the list branch, and its `unConstrData` faults on tags 7 to 126. The matrix under that evaluator matches `target-pascard-matrix.json` on all 118 rows. The fixed evaluator, pinned since 2026-10-14, is pluc-private `d35af1cc`, at `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. Under that evaluator the same 118 rows are 48 accept and 70 reject by check. Measured on installed karda `3cba8a249b1e17aa72efaf51bf877be8c1a3a89a511c78f1139a89882045eb18`, commits `4266a11e9` (opening scope) and `9f6a8fbcc` (strict closure).

History, before the strict closure law: the fixed evaluator accepted the lower closure whose tag is 2 (`mutate.vesting_claim.root.0.7.0.1:wrong_tag`), so that measurement was 49 accept and 69 reject by check. The evaluator pinned before 2026-10-14 already rejected that row. Those counts were taken on commit 387483014. They are not the current law. A closure tag other than 0 or 1 is now the script error on both evaluators, and the fixed matrix is 48 accept and 70 reject by check.

Beyond the fixture Karda keeps its own law.

A cast checks a declared scalar `PubKeyHash` (exactly 28 bytes) and a declared `POSIXTime` (an integer) when the cast runs, including a field the policy does not read. PasCard checks those scalars when the policy reads them. A malformed unused declared `PubKeyHash` or `POSIXTime` rejects on Karda and can accept on PasCard. That difference stays.

Other declared fields are left raw at the cast. An ordinary `Bytes`, `ScriptHash`, string, list, or `Data` field, and a nested nominal record inside a field, are not deeply checked. Adapter shape checks are a different contract: a `TxOutRef` id is bytes of any length, and its index is an integer of any sign. Those checks are not applied to an ordinary datum-schema scalar.

A transaction view the policy does not read is not decoded. A malformed validity range or a malformed signatory list can pass a policy that never reads that view.

Signatory elements are validated by membership. The walk has no length limit and continues after a match, so a malformed later element rejects. Exactly 28 bytes, after a bytes kind test, applies to the signatories view and to a list declared to contain `PubKeyHash`. A miss is the script error. A count of the signatories, or a binding of that view that does not walk the elements, checks that the field is a list and does not check the elements. An ordinary `Bytes`, `ScriptHash`, or string list, and a raw Data byte list, keep any byte width. A non-bytes element on that path is `unBData`. That path does not promise a total kind decode.

The upper bound, when the policy reads it:

- A finite point has one integer. Its closure is Constr 0 [] (open) or Constr 1 [] (closed), with no fields. Open subtracts one. Closed keeps the time. Any other tag is the script error. This is the strict closure law, the same law in all five languages. PasCard was changed to it as well (PAS-31).
- Constructor 0 and constructor 2 are infinite. A fence comparison is false. The fields and the closure of that infinite point are not checked. A policy that requires the fence rejects by the require. A policy that requires the comparison to be false accepts. A direct read of the infinite upper bound, outside a comparison, is the script error.
- Any other constructor tag is the script error.
- An integer, a list, a map, or bytes in place of the extended point is the script error. The upper point uses the same constructor-kind test as the lower point.

Under the evaluator pinned before 2026-10-14, constructor tag 2 failed that kind test, so a well-formed positive infinity rejects both fence policies by check. The fixed evaluator treats tag 2 as a constructor. The compiler follows the fixed evaluator.

The lower bound, when the policy reads it, must be finite with one integer. An infinite lower bound is the script error. Its closure uses the same two tags: open adds one, closed keeps the time, and any other tag is the script error.

The rows that changed from accept to reject by check include an extra field on the lower Finite, an extra field on the lower closure, and an extra field on the lower Bound. The lower closure whose tag is 2 also changes: under the old evaluator the kind test rejects it, and under the fixed evaluator the strict tag check rejects it. The enclosing interval is a different record: an extra field there was already a rejection.

A purpose combinator casts the declared credential, voter, certificate, or procedure even when the policy is constant. PasCard's named gates leave those payloads as Data. A 27-byte hash, or a tag that does not match the declared record, rejects on Karda and can accept on PasCard. The spending combinator also casts the spent reference when the policy does not open the datum. That is the round-1 difference and stays.

DO: write the policy with `PlutusV3.spendingValidator`. On a well-formed context the policy runs. That includes a closed, open, negative-infinity, or positive-infinity upper bound when the policy does not read it; one or several 28-byte signatories including the beneficiary; an empty transaction id; output index 0 and a negative index; and a negative deadline when the lower bound is at or after it.

DON'T: put an integer where the context, the transaction, the datum, the Maybe, the interval, or the read lower bound is a constructor; drop or add a field on those records; put a non-integer in the declared `POSIXTime` or in the Finite time of the bound the policy reads; put a non-bytes value or a short bytes value in the declared `PubKeyHash` or in a signatory the membership walk reaches; add a field on the lower Finite, the lower closure, or the lower Bound; or give a finite bound's closure a tag other than 0 or 1. Each rejects with the error term.

These are not rejections: a short or non-bytes element seen only by a count or an unused binding of the signatories; a field or a closure on an infinite upper bound when the policy requires the fence to be false; a one-byte element of a declared `list Bytes`. A closure tag other than 0 or 1 on a finite bound the policy reads is a rejection. That loose reading is withdrawn.

Surfaces that have these laws: the locked emit route, `src/karda/locked_emit.ml`. That is the `ScriptContext` cast, the `TxInfo` check on that cast, `constrTag` and `constrFields`, the purpose and datum casts, the signatories view, and `validity.from` / `validity.to` for the bound that is read.

Surfaces that do not have these laws:

- The older `s: Spending` boundary (`src/karda/narrowing_impl.ml`), including the FC05, FC06, and FC07 ports. The older eight-signer cap stays there.
- The array and typed residual lowering, including `src/karda/value_view.ml` and its own validity walk. FC00 through FC04, the array sources, and FC05 cancel stay on that route.
- Mint map decoding. It is raw `UnMapData`. The nested walks are not a total decode.
- Own-policy dispatch and resolution. A mint asset or count-at view unwraps `ScriptInfo` with raw `UnConstrData` before the later purpose cast. The input, address, and credential walk that resolves the policy id is unguarded.
- A schema scalar, list, or Data field a cast did not prove, and a nested nominal record inside a field. A later integer, bytes, or list unwrap, or a field projection, can fault.
- `first` on an empty list. That includes a list whose kind was proved, `constrFields` of an empty constructor, and empty signatories. Nonemptiness is a separate proof. Count walks a proved list and does not validate its elements.
- The signatory count and bind paths. They check the list kind, not the elements.
- The fields and the closure of an infinite upper bound.

No new call was added in `src/karda/lib/PlutusV3.karda`. Calls already written there still resolve in the library's own scope (KRD-35). A callback passed to the combinator still runs, and a call the program itself writes still uses the program's lambda of that name.

---

residual-closure strictness work, closure lane (ruling 16 of 2026-10-14), lane family/pascard-strict-closure, author grok-4.7, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/pascard-closure/REVIEW.md`: REVISE, shared decoders and full Bool shape; `REVIEW-R2.md`: REVISE, two narrow items, checked by the controller), merged; applied from the lane's proposal.

**KRD-37 — The shared lower walks require a Bool closure (shared routes; extends KRD-36).** Endpoint law unchanged: on a lower
bound tag 0 is open (`t + 1`) and tag 1 is closed (`t`); a malformed kind,
a non-empty field list or any other tag is the script's error term
(PAS-31 states the common rule).

The shared routes became strict. `VALID-LOWER >= n`
(`surface.ml`, `compile_validity_lower_ok`) and a deadline on
`compile_residual_sc_legs_with` reach `validity_lower_core`. The FC02
redeemer walk, the other surface fragment legs, `constr_dispatch.ml`
(`Validity_ge` / `Validity_gt`), `fc01_live_core.ml`,
`fc05_live_core.ml`, `narrowing_impl.ml`, and `script_argument_impl.ml`
reach `validity_starts_core` through `validity_starts_at_or_after`,
`validity_starts_at_or_after_bound`, `validity_starts_after_bound`,
`validity_starts_at_or_after_in_context`, and
`validity_lower_at_least_datum_deadline`. `VALID-LOWER >= 1000` now
rejects tag 3, `Constr 0 [I 5]`, `Constr 1 [I 5]`, and an integer
closure with the error term. Closed 1000 and open 999 still accept.
This lane did not change `value_view.validity_endpoint`, because it is
outside this lane's assigned files, and Karda's own locked lane did not
touch its value view. On `purpose: spending` policies that use
`` tx[`validity;`from] `` or `` tx[`validity;`to] ``, tags 3 and 7 and
both fielded closures still accept. An integer closure there is
reject/evaluator. Ruling 16 is not fully shipped for Karda. A follow-up
lane makes that decoder strict.

---

residual-closure strictness work, closure lane 10k (rulings 16 and 24 of 2026-10-14), lane family/closure-rest, author grok-4.7, reviewed by gpt-6.1-sol in three rounds (`lode/critical-review/cost-autoresearch/closure-rest/REVIEW.md`: REVISE, CardaLog recoverable misses and a cheaper kind check; `REVIEW-R2.md`: REVISE, scope the fatal check to the owned readers; `REVIEW-R3.md`: REVISE, remaining user-data faults), round 4 checked by the controller against the reviewer's round-3 probes, merged; applied from the lane's proposal. Worked rows run with the fixed evaluator (pluc-private `d35af1cc`).

**KRD-38 — The validity value view requires a Bool closure (extends KRD-37).** `value_view.validity_endpoint` (`tx[`validity;`from]` and `tx[`validity;`to]` on `purpose: spending`) now requires the same Bool. A finite bound's closure is constructor kind, tag 0 or tag 1, and zero fields. Anything else is the script error `karda validity view: the tx validity interval is not a readable Plutus V3 Interval`. The infinite extended arm is unchanged: it does not read the closure. Open on `from` stays `t + 1`. Open on `to` stays `t - 1`. Closed stays `t`.

**DO** — `require["too early"] tx[`validity;`from] >= start` with `start: 1000`. Both accept:

- Finite 1000, `Constr 1 []` (closed). Effective start 1000.
- Finite 999, `Constr 0 []` (open). Effective start 1000.

**DO** — `require["expired"] deadline >= tx[`validity;`to]` with `deadline: 4999`. Both accept:

- Finite 4999, `Constr 1 []` (closed). Effective end 4999.
- Finite 5000, `Constr 0 []` (open). Effective end 4999.

**DON'T** — both programs reject with the error term:

- `from` at finite 999, `Constr 1 []` (closed). Effective start 999, too early.
- `to` at finite 5000, `Constr 1 []` (closed). Effective end 5000, past the deadline.
- `from` at finite 1000, and `to` at finite 4999, with `Constr 2 []`, `Constr 3 []`, `Constr 7 []`, `Constr 127 []`, `Constr 0 [I 5]`, `Constr 1 [I 5]`, or an integer closure. These are not a Bool.

---

residual-closure follow-up, list limits (rulings 14, 21, 22 and 23 of 2026-10-14), lane family/limits, author grok-4.7, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/limits/REVIEW.md`: REVISE, five changes; `REVIEW-R2.md`: code accepted, two register-text corrections applied by the controller), merged. Renumbered at application: the lane proposed ABA-43, KRD-38 and CLG-37, which lane 10k had taken; they are ABA-44, KRD-39 and CLG-38. Worked examples: compiled with the lane's compilers and run with the fixed evaluator (pluc-private `d35af1cc`); rows in the lane's `probe-rows.tsv` (rulings 14, 21, 22), `probe-r23-rows.tsv` (ruling 23) and `probe-review-rows.tsv` / `probe-review-run.log` (the large author caps and the withdrawal walk added after review). Planning records (`karda plan`) are not evaluator verdicts.

**KRD-39 — No signer maximum means no limit (extends KRD-37 and KRD-38).**

KRD-36 recorded that the older eight-signer cap stays on the narrowing boundary and on the array residual. This entry removes that profile cap from those walks. An author maximum stays a cap:

- FC03 `plan.maximum` is the library author cap on `Fc03_live`. The caller passes `?maximum` to `lower_source`. `None` reads the whole signatory list. `Some n` rejects a longer list. A negative maximum is still `KARD-E2420`. `karda compile` has no `--maximum` flag.
- `karda plan` and `karda audit-normalize` take `--maximum N` as planning configuration for the named flagship. The option records that maximum in the plan. It is not a compile flag and it is not an evaluator verdict.
- FC01 and FC05 `output_maximum` and `signer_maximum`, when the caller supplies them.
- The public `compile_auto` FC03 path no longer injects a maximum of 8. The family port has no maximum.

**DO** — `examples/family/contracts/FC03-multisig-threshold/karda/port.karda`, no maximum. Two authorized signers accept (CPU 28482178, memory 119249). Nine, pair first, accept (CPU 48089752, memory 205083). Nine, pair last, accept (CPU 67697326, memory 290917). Forty, pair first, accept (CPU 134923294, memory 585205). Forty, pair last, accept (CPU 241364410, memory 1051161).

**DO** — planning configuration on that same source: `karda plan --flagship fc03 --guard-id limits-review --maximum 8` and `karda audit-normalize` with the same options. Both exit 0 and record maximum 8. `karda compile` of that source with `--maximum 8` is rejected as an unknown flag. These are plan records, not evaluator verdicts.

**DO** — `examples/family/contracts/FC05-vault-claim-cancel/karda/claim.karda`, no output maximum. Nine outputs, the payment in output 9, accept (CPU 229336060, memory 586699).

**DO** — `examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda`. Sixty-five inputs, the authority input last, accept (CPU 177453262, memory 717176). Sixty-five minting policies, the current policy last, accept (CPU 124873102, memory 521336).

**DON'T** — one authorized signer on the FC03 port rejects by check. The nine-output claim without the payment rejects by check. Sixty-five inputs with the authority absent reject by check. Sixty-five policies with the current policy absent reject by check. A caller that still passes a maximum of 8 keeps that cap: a ninth element on that plan still rejects.

**KRD-43 — Run-time check classes can be turned off (rulings 17 to 20, 2026-10-14).** Three classes of run-time checks can be turned off; every class is on by default, and `-O` never changes a verdict. A class is off when the source or `--unchecked=CLASS[,CLASS...]` names it (`ledger-context`, `fault-guards`, `purpose`); `--checked=CLASS` or `--checked=all` turns classes back on and beats the source. An unknown class is an error that lists the three names. The compiler prints one warning per class that is off, with the directive's location or `command line`, and the uplc.map and the blueprint list the classes that are off; the UPLC carries no marker.

- `ledger-context` skips the shape checks of what the ledger builds: TxInfo and its fields, ScriptInfo fields, the validity range and its closure Bool, signatories, the spent output reference. The datum, the redeemer, parameters, other user Data and the program's own checks stay. The ScriptInfo purpose tag test belongs to `purpose`, not to this class.
Scope (user decision 2026-11-11): a no-purpose (R1) script ignores its argument and decodes nothing, so no `ledger-context` check is emitted for it — it accepts any argument under every flag.
- `fault-guards` drops a check only when a builtin that fails on the same inputs runs right after it on every path (a kind test before `unConstrData`/`unIData`/`unBData`/`unListData`/`unMapData`, an empty-list test before `headList`/`tailList`). The verdict stays; the reject kind may change from the error term to an evaluator fault. Exact-length checks, tag tests, checks on values read lazily or on some paths only, and checks whose failure selects another clause or alternative stay.
- `purpose` drops the check that the script runs under its declared purpose, including the ScriptInfo tag test.

The classes act on the locked route only (the route of `test/family/locked_fc01/`); every other route refuses a source or command line that leaves a class off with a located diagnostic that names the route.

In-source form, a header line in the style of `imports:`: ``unchecked:`ledgerContext`faultGuards`purpose;`` (spaces and line breaks inside it act like the unspaced form). Suppression follows the trusted library origin and the ledger-built position of a check, never a message text or a type name: a user `require` with any message, and user types named `TxInfo` or `SpendingScript`, stay checked. The `constr`, `narrowing`, `script-argument` and `canonical` routes refuse the classes (`KARD-E2840`).

**DO** — `karda compile --unchecked=ledger-context`: the accepting context accepts and a closure `Constr 2 []` accepts; a rewarding context still rejects by check.

**DON'T** — `--unchecked=fault-guards` keeps the datum-arity check and the kind check of a user field that is read on some paths only or not at all; a bytes deadline only changes its reject kind.

compiler-backlog lane family/compiler-backlog-20261024 (2026-10-24), commit 1db3d9aad; DEBT-RC-KARDA-RAW-INTERNAL. Five locked-surface shapes passed the checker and died in code generation with a raw internal message (no code, no span); the checker now refuses each with a located diagnostic. The emitter is unchanged, so no emitted artifact changes: every newly refused program failed closed before, without an artifact. Regression: test/karda/test_karda_locked_internal_refusals.ml (11 tests: 8 located refusals with code, line and column pins, 2 narrowness controls, CLI exit status over 5 repros). Value semantics of the neighboring accepted forms stand on test_karda_byte_views_route, test_karda_reduce_unchecked, test_karda_reduce_membership and test_karda_validity_upper (all green on the lane compiler with the fixed evaluator).

**KRD-44 — Byte views refuse a data-list head (extends KRD-33 and KRD-34).** A byte view's byte operand must be a shape the emitter lowers: a declared bytes-shaped datum field, a quoted-string byte operand, another byte view's byte result, a bound name, or a nominal field (decode-at-the-use). `first[…]` reads a data-list head, not a byte value, and the emitter has no lowering for it, so it refuses located with KARD-E2833, naming the view and the head: read the bytes through a declared bytes-shaped field (cast the cell and read the field) instead of `first`.

**DON'T** — `n:bytes[`len(first constrFields ctx`redeemer)];` refuses: `KARD-E2833 line 3, column 10-line 3, column 49: bytes[`len(…)] reads a byte value — …; this operand reads `first[…]` (the head of a data list), not a byte value: read the bytes through a declared bytes-shaped field (cast the cell and read the field) instead of `first` (KRD-09)` (before: `locked_surface: emit_as_rawbytes on a non-bytes operand`). The same rule refuses `bytes[`at(first …; 0)]`, `bytes[`slice(first …)]` and `bytes[`concat(first …; y)]` at the view's span.

**DO** — `bytes[`len("ab")]` and `bytes[`len(datum`asset_name)]` (a declared bytes-shaped field) still compile; the bytewise-equality and length rows of test_karda_byte_views_route are unchanged.

**KRD-45 — Integer positions refuse a data-list head (extends KRD-09).** An integer position — an addition operand, an integer comparison side, a byte view's index/length argument — must be a shape the emitter lowers as an integer: an integer-valued expression, a bound name, or a nominal field (decode-at-the-use). `first[…]` reads a data-list head, not an integer, so it refuses located with KARD-E2823 (comparisons and addition) or KARD-E2833 (byte-view index/length): bind the integer first, or read it through a declared integer field.

**DON'T** — `require["x"; first constrFields ctx`redeemer >= 0]` refuses: `KARD-E2823 line 3, column 48-line 3, column 50: integer comparisons hold between integer widths (PosixTime and integer); this side reads `first[…]` (the head of a data list), not an integer: bind the integer first, or read it through a declared integer field (KRD-09)` (before: `locked_surface: emit_as_int on a non-integer operand`). The same rule refuses `1 + first …` (addition) and `bytes[`at("ab"; first …)]` (index) at their spans.

**DO** — fences of one endpoint against an integer bound still compile, and the bound rows of test_karda_validity_upper accept and reject as pinned there.

**KRD-46 — Reductions refuse a data-list head (extends KRD-08).** `+/` and `&/` reduce a fused membership vector or count an unknown-width list. `first[…]` reads one element, not a vector, so it refuses located with KARD-E2828.

**DON'T** — `n:+/first constrFields ctx`redeemer;` refuses: `KARD-E2828 line 3, column 5-line 3, column 7: the +/ reduction reduces a Boolean vector or an integer list; `first[…]` reads a data-list head, not a vector: reduce a vector (as in &/signed) or count an unknown list (as in +/datum`field) — a list head is neither (KRD-08)` (before: `locked_surface: reduce over a non-vector operand`).

**DO** — `+/datum`data` over an unchecked list still compiles and sums at run time (test_karda_reduce_unchecked); `&/signed` over a bound membership vector still compiles and folds (test_karda_reduce_membership).

**KRD-47 — Reductions refuse an unfused vector name (extends KRD-08).** A reduction fuses through bound names to the underlying membership vector. A Boolean vector passed through a lambda parameter does not fuse — the parameter's binding materializes nothing — so the emitter would meet an unbound name. It refuses located with KARD-E2828, naming the parameter: reduce the vector where it is built, or apply the helper to the membership test directly.

**DON'T** — `allHold:{[mask] &/mask}; … allHold[signed]` (with `signed:(datum`signers) in tx`signatories`) refuses: `KARD-E2828 line 2, column 17-line 2, column 19: this reduction's operand is a Boolean vector passed through the name `mask`: a vector passed through a lambda parameter (or any name the checker cannot fuse) does not fuse to the underlying membership test — reduce the vector where it is built (as in &/signed), or apply the helper to the membership test directly (as in allHold[(datum`signers) in tx`signatories]) (KRD-08)` (before: `locked_surface: unbound name mask`).

**DO** — `allHold[(datum`signers) in tx`signatories]` still compiles (the helper applied to a direct vector fuses); `&/signed` at the definition site still compiles and folds (test_karda_reduce_membership).

**KRD-48 — A validity fence takes one endpoint (extends KRD-09).** A fence compares one validity endpoint against an integer bound; the emitter walks one endpoint against the bound and has no two-endpoint lowering. Comparing two endpoints refuses located with KARD-E2823.

**DON'T** — `require["fence"; tx[`validity;`from] >= tx[`validity;`to]]` refuses: `KARD-E2823 line 3, column 40-line 3, column 42: a validity fence compares one endpoint against an integer bound (as in tx[`validity;`from] >= 1790000000); two endpoints do not compare with each other: compare one endpoint against an integer bound instead (KRD-09)` (before: `locked_surface: two validity fence operands`).

**DO** — `tx[`validity;`from] >= 1790000000` and the symmetric upper fence still compile, accept and reject as pinned in test_karda_validity_upper.

**KRD-49 — R1 always-accept warning (lane 90 r28, ADDENDUM 13(6)).** An R1 script (no purpose declared, nullary policy, reads no context) compiles to `(lam ctx (con unit ()))` and accepts any argument, under every flag — and now carries the located warning `KARD-W001` at the `validator` header: `this script accepts every transaction (no purpose declared)`. The warning goes to stderr as a warning (exit 0, artifact unchanged byte-for-byte) and is printed by `compile`, `check` and every `-O` level. Only an unconditionally-accepting nullary policy warns: the gate (`src/karda/locked_program.ml`, `r1_unconditional_accept`) folds the closed policy body exactly (constants, comparisons, byte views, `sha256`, membership, reductions, `count`/`first`, bindings, helper calls, short-circuit `&`/`|`), so the warning is present exactly where pluc accepts. The R1 set among tracked sources is empty (no tracked source uses `PlutusV3.validator[`); every R1 shape is covered by `test/karda/test_karda_r1_warning.ml`. Silent: R1 shapes that reject (`{[] 0b}`, a false comparison, an out-of-bounds byte view, a failing `require`), R2 (`anyValidator`, even with a trivially-true policy), and purposeful scripts.

**DO** — real compiler output (exit 0, default and `-O1` artifacts byte-identical to the unwarned build):

```text
always_accept.karda:3:28: warning: [KARD-W001] this script accepts every transaction (no purpose declared)
```

**DON'T** — expect the warning on `PlutusV3.anyValidator[p]`, on a purposeful `spendingValidator`, or on `{[] 0b}`: none warns.
