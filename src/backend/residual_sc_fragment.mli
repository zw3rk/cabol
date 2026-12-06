(** DEPRECATED (Wave -1): retained only until Wave 2 removes it. Kept
    frontends (PasCard/CardaLog/Karda/AdaBasic) still lower through this
    module; Wave 2 deletes it once those callers are migrated.

    A4g-S1 — composable, source-attributed ScriptContext CPS fragments.

    This module is deliberately compile-free: it only constructs CPS terms
    and the exact name/location tables that a frontend can put into
    [Backend_input].  Since the S1 ABI migration the walks decode the REAL
    Plutus V3 ledger shapes:

    - ScriptContext field 0 is TxInfo;
    - TxInfo field 2 is [List Data] outputs;
    - a TxOut is [Constr 0 [Address, Value, ...]] with
      Address = [Constr 0 [Credential, Maybe Staking]] and
      Credential = Constr 0 [PubKeyHash] | Constr 1 [ScriptHash];
    - Value is the chain-shaped Map CurrencySymbol (Map TokenName Integer)
      (the legacy [Constr 0 [I lovelace]] stand-in survives only as the
      [Teaching_constr] fixture opt-in for fenced FE walks);
    - the validity walks decode the real Interval with closure booleans.

    Shared ScriptContext/TxInfo projections accept only the canonical Plutus V3
    constructor tags and exact field counts (3 and 16 respectively).  Arity is
    checked with a fixed number of tail projections plus one final null check,
    so malformed encodings fail closed without traversing attacker-supplied
    excess fields.

    It is live evaluation over supplied ScriptContext Data, not a full ledger
    Address/Value decoder. *)

type site = {
  stable_name : string;
  loc : Cabol_common.Ast.loc;
}

type scope

(** A context whose ScriptContext and TxInfo outer shapes have been checked,
    and whose selected raw fields are available only to an in-context
    callback. *)
type decoded_context

(** A source-declared Spending datum whose complete envelope has been checked
    inside one [decoded_context]. *)
type decoded_datum

type error = {
  code : string;
  message : string;
}

type fragment

(** One arm of a live redeemer-constructor dispatch. [constr_arity] is checked
    exactly before [constr_branch] runs; short and long field lists reject. *)
type constr_branch = {
  constr_tag : int;
  constr_arity : int;
  constr_site : site;
  constr_branch : fragment;
}

(** S-02: which script purpose a finalized route requires.

    All six V3 purposes. The type carried only Spending and Minting at first,
    which left four frontends each writing the same located refusal for the
    other four — a limitation of this module, worked around four times. *)
type guard_purpose =
  | Guard_spending
  | Guard_minting
  | Guard_rewarding
  | Guard_certifying
  | Guard_voting
  | Guard_proposing

val make_scope : string -> (scope, error) result
val scope : string -> (scope, error) result

val error_code : error -> string
val error_message : error -> string

(** Validate a CPS term before it is used as a supplied [No_fields]
    continuation.  This small seam is exposed so callers can test the same
    total recursive invariant enforced by every composing constructor. *)
val validate_no_fields_term :
  Cabol_cps.Cps_ast.term -> (unit, error) result

(** A successful fragment that halts with unit.  Its [site] is retained in
    the source-map evidence even though it introduces no CPS binder. *)
val unit_success : scope:scope -> site:site -> (fragment, error) result

(** {1 Leaf fragments from frontend-lowered terms}

    Every entry point above composes through [success]/[body], which made a
    leg a frontend could not state inexpressible: two W1 lanes (V-P, V-A)
    lowered their own value predicates with frontend walkers and then hit the
    mixing wall — such a leg cannot join a legacy fragment leg in one
    program, so each frontend refused the mixed body located instead.

    [leaf_term] is the seam they asked for: wrap the frontend-lowered CPS
    term as a leaf fragment and hand it to any leg's [success]/[body]. The
    module's own naming law keeps its generator names collision-free against
    the leaf's binders, so one program can lower some legs here and some in
    the frontend. *)

(** S-C gap01: the leaf-fragment constructor. Wrap a frontend-lowered
    predicate leg — a CPS term built with the frontend's own walkers — into a
    {!fragment} that composes with this module's legs: pass it as the
    [success] / [body] result of any other entry point, or continue it with
    {!unit_success}.

    Contracts:

    - [term] must satisfy the same [No_fields] invariant every composing
      constructor enforces; it is validated here, before anything composes.
    - The [site] is retained as source-map evidence for the leg (like
      {!unit_success}, it introduces no generated binder of its own).
    - The leaf records no purpose gate of its own — it is a leg, not a
      program. If [term] mentions [context_var], the leaf carries the S-02
      context obligation: finalizing it without any gating leg raises
      [A4G-E-UNGATED-CONTEXT] at {!term} instead of emitting a
      purpose-unguarded validator. Compose it under a leg that records a gate
      (the outermost explicit guard wins) or under an explicit
      {!declare_purpose}. A term that reads no context finalizes like
      {!unit_success}. *)
val leaf_term :
  scope:scope ->
  context_var:string ->
  site:site ->
  term:Cabol_cps.Cps_ast.term ->
  (fragment, error) result

(** Search the live signer list for [pkh] by first-match membership.

    The walk is: null → reject; head unBData equalsByteString [pkh] → success;
    else recurse on the tail. There is no remaining-counter and no teaching
    ceiling. A later matching signer is a member. Malformed elements after a
    match are not decoded. *)
val signer_present :
  scope:scope ->
  context_var:string ->
  pkh:bytes ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [signer_present_d2] is [signer_present] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val signer_present_d2 :
  scope:scope ->
  context_var:string ->
  pkh:bytes ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** Constant-key membership with a mandatory complete-list bound. The same
    preflight as {!signer_present_bound_with_max} runs before membership. *)
val signer_present_with_max :
  max_signatories:int ->
  overflow_site:site ->
  overflow_reject:string ->
  scope:scope ->
  context_var:string ->
  pkh:bytes ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [signer_present_with_max_d2] is [signer_present_with_max] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val signer_present_with_max_d2 :
  max_signatories:int ->
  overflow_site:site ->
  overflow_reject:string ->
  scope:scope ->
  context_var:string ->
  pkh:bytes ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** W10-D003 / S-02 Minting: accept iff the script runs for the Minting purpose
    and its own CurrencySymbol equals [policy].

    The finalized program is gated on ScriptInfo being [Constr 0] with exactly
    one field, so this route cannot be satisfied by a Spending context, and a
    Spending route cannot be satisfied by a Minting one. The comparison uses
    the exact CurrencySymbol bytes projected from ScriptInfo.

    This is a purpose and policy-identity check, not a complete one-shot NFT
    policy: it does not inspect TxInfo mint or inputs. *)
val minting_policy_is :
  scope:scope ->
  context_var:string ->
  policy:bytes ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** W10-D003 / FC04 mint leg: accept iff, under this script's own
    CurrencySymbol, the transaction mints exactly one TokenName at quantity
    exactly one.

    The policy is projected from ScriptInfo, never supplied by the caller, so
    the check concerns this script's own policy. Unrelated policies in the same
    mint Value are allowed and skipped; a second entry for our own policy is
    rejected rather than merged.

    When [max_policies] is omitted the walk continues until the map is null.
    When it is supplied, exceeding that author-declared bound rejects rather
    than truncating. [max_policies] must be at least 1; there is no teaching
    ceiling.

    This is the mint half of a one-shot policy: it does not require the
    authority TxOutRef to be consumed, so it does not by itself make a policy
    one-shot.

    [fail_term], when [Some t], runs [t] on the leg-false verdicts (wrong
    quantity, wrong token count, policy absent) instead of the located
    [reject], so the leg honors [or]/[not]/[if] exactly like the signer
    leg; the duplicate-policy entry stays a located reject (a second entry
    for our policy is a malformed Value), and bound overflow and builtin
    faults are unchanged. [None] keeps every site bit-identical.

    When [~ti_fields_var] names a variable already bound to the TxInfo
    fields list decoded from the same context upstream, the mint tail
    walks off that variable instead of decoding the ScriptContext and
    TxInfo envelopes a second time (same tag, arity and length the
    upstream decode proves with the ledger checks on; with ledger-context
    off the skipped checks are the ledger-envelope checks the flag drops).
    The ScriptInfo policy projection is per-leg and unchanged. Omitted,
    the envelopes decode as before. *)
val minting_exactly_one_token :
  scope:scope ->
  context_var:string ->
  ?max_policies:int ->
  ?ti_fields_var:string ->
  site:site ->
  reject:string ->
  ?fail_term:Cabol_cps.Cps_ast.term ->
  success:fragment ->
  (fragment, error) result

(** [minting_exactly_one_token_d2] is [minting_exactly_one_token] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val minting_exactly_one_token_d2 :
  scope:scope ->
  context_var:string ->
  ?max_policies:int ->
  ?ti_fields_var:string ->
  d2_checks:bool ->
  site:site ->
  reject:string ->
  ?fail_term:Cabol_cps.Cps_ast.term ->
  success:fragment ->
  (fragment, error) result

(** W10-D003 / FC04 authority leg: accept iff the frozen authority reference
    occurs among [TxInfo.inputs] exactly once.

    Composed above {!minting_exactly_one_token} this gives a one-shot policy:
    the authority reference can be consumed only once on chain, so the mint it
    authorises cannot be repeated. A second occurrence rejects rather than
    counting as present.

    When [max_inputs] is omitted the walk continues until the input list is
    null. When it is supplied, exceeding that author-declared bound rejects
    rather than truncating. [max_inputs] must be at least 1; there is no
    teaching ceiling.

    Uses the ledger's real input encoding (S1 ABI migration):
    [TxInInfo = Constr 0 [TxOutRef, TxOut]] with
    [TxOutRef = Constr 0 [TxId ByteString, Integer]] — not the DEF-011
    teaching flat form [Constr 0 [B; I; TxOut]]. A non-Constr
    TxInInfo/TxOutRef fails the [PUnConstrData] builtin and the validator
    fails closed.

    [fail_term], when [Some t], runs [t] on the leg-false verdict (the
    reference is absent) instead of the located [reject], so the leg
    honors [or]/[not]/[if]; the exactly-once duplicate stays a located
    reject. [None] keeps every site bit-identical.

    When [~ti_fields_var] names a variable already bound to the TxInfo
    fields list decoded from the same context upstream, the inputs tail
    walks off that variable instead of decoding the ScriptContext and
    TxInfo envelopes a second time (same tag, arity and length the
    upstream decode proves with the ledger checks on; with ledger-context
    off the skipped checks are the ledger-envelope checks the flag drops).
    Omitted, the envelopes decode as before. *)
val minting_authority_input_spent :
  scope:scope ->
  context_var:string ->
  tx_id:bytes ->
  index:int ->
  ?max_inputs:int ->
  ?ti_fields_var:string ->
  site:site ->
  reject:string ->
  ?fail_term:Cabol_cps.Cps_ast.term ->
  success:fragment ->
  (fragment, error) result

(** [minting_authority_input_spent_d2] is [minting_authority_input_spent] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val minting_authority_input_spent_d2 :
  scope:scope ->
  context_var:string ->
  tx_id:bytes ->
  index:int ->
  ?max_inputs:int ->
  ?ti_fields_var:string ->
  d2_checks:bool ->
  site:site ->
  reject:string ->
  ?fail_term:Cabol_cps.Cps_ast.term ->
  success:fragment ->
  (fragment, error) result

(** W10-D001 / FC02: accept iff the ScriptContext redeemer is exactly
    [message].

    Compares the exact bytes of ScriptContext field 1, so a prefix, a suffix, a
    differing byte, or a redeemer that is not a byte string all reject. Composes
    with the signer legs through [success], which is how FC02 states "message
    ok AND owner signed". *)
val redeemer_message_is :
  scope:scope ->
  context_var:string ->
  message:bytes ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [redeemer_message_is_d2] is [redeemer_message_is] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val redeemer_message_is_d2 :
  scope:scope ->
  context_var:string ->
  message:bytes ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** {!redeemer_message_is} against an already decoded context: the same
    byte-string comparison runs over the context's own redeemer field, so no
    ScriptContext walk repeats on paths that already hold one. *)
val redeemer_message_is_in_context :
  context:decoded_context ->
  message:bytes ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [redeemer_message_is_in_context_d2] is [redeemer_message_is_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val redeemer_message_is_in_context_d2 :
  context:decoded_context ->
  message:bytes ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** W10-D004 / FC06: accept iff [sha256(redeemer)] equals [digest].

    The redeemer carries the preimage and [digest] is the frozen hashlock, so
    the hash is computed on chain rather than compared host-side. Only the
    digest is frozen; the preimage is whatever the spender supplies. Composes
    with the signer legs through [success]. *)
val redeemer_hash_is :
  scope:scope ->
  context_var:string ->
  digest:bytes ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [redeemer_hash_is_d2] is [redeemer_hash_is] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val redeemer_hash_is_d2 :
  scope:scope ->
  context_var:string ->
  digest:bytes ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** W10-D008 / W9-004: accept iff the validity lower bound is at least the
    deadline stored in the Spending datum.

    The ordinary validity leg compares against a deadline written into the
    frontend source; this one projects it from the datum, so the same compiled
    program enforces whatever deadline the locked output carries and changing
    the datum changes the decision. *)
val validity_lower_at_least_datum_deadline :
  scope:scope ->
  context_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** {1 Binding a field of the spending datum}

    Every leg above takes its comparison operand as a constant, which is why a
    frontend built only on them compiles one script per beneficiary. These
    three entry points let a value be read out of the datum instead and used
    where a literal was used.

    The walk is the V3 spending shape: ScriptContext field 2 is ScriptInfo,
    ScriptInfo field 1 is the Maybe Datum, its field 0 is the datum, and the
    datum's [index]th field is the value. Each step decodes rather than
    assumes, so a Minting context, a [Nothing] datum, or a datum with fewer
    fields fails closed. The route carries the S-02 spending purpose gate. *)

type datum_element = Datum_int | Datum_bytes

(** Require the inline Spending datum to be exactly [Constr constr_tag] with
    [constr_arity] fields before continuing. This validates the datum envelope;
    use {!with_datum_field} to decode individual fields. *)
val guard_spending_datum_constr :
  scope:scope ->
  context_var:string ->
  constr_tag:int ->
  constr_arity:int ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [guard_spending_datum_constr_d2] is [guard_spending_datum_constr] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val guard_spending_datum_constr_d2 :
  scope:scope ->
  context_var:string ->
  constr_tag:int ->
  constr_arity:int ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** The binder [with_datum_field] introduces, computable before the call.

    A caller occasionally needs the name in order to build the fragment it is
    about to pass as [body]; this returns exactly the name that call will
    reserve. Prefer the name handed to the [body] callback. *)
val datum_field_binder : scope:scope -> site:site -> index:int -> string

(** Project field [index] of the spending datum, decode it at [element], bind
    it, and hand the binder to [body]. The fragment [body] returns becomes the
    continuation, so the bound value is in scope for everything it builds. *)
val with_datum_field :
  scope:scope ->
  context_var:string ->
  index:int ->
  element:datum_element ->
  site:site ->
  reject:string ->
  body:(string -> (fragment, error) result) ->
  (fragment, error) result

(** Enter one owned Spending-datum scope using the ScriptContext fields already
    held by {!with_decoded_context}. This checks the exact [Just] tag and arity,
    then the declared datum constructor tag and arity, exactly once. The datum
    is available only to [body], and the result must return through the owning
    decoded-context callback. *)
val with_spending_datum_in_context :
  context:decoded_context ->
  constr_tag:int ->
  constr_arity:int ->
  site:site ->
  reject:string ->
  body:(decoded_datum -> (fragment, error) result) ->
  (fragment, error) result

(** Project and decode one field from an exact {!decoded_datum}. This does not
    decode ScriptContext, ScriptInfo, Maybe, or the datum constructor again.
    [index] must be inside the arity declared by the owning datum scope. *)
val with_datum_field_in_decoded :
  datum:decoded_datum ->
  index:int ->
  element:datum_element ->
  site:site ->
  reject:string ->
  body:(string -> (fragment, error) result) ->
  (fragment, error) result

(** [with_datum_field_in_decoded_d2] is [with_datum_field_in_decoded] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val with_datum_field_in_decoded_d2 :
  datum:decoded_datum ->
  index:int ->
  element:datum_element ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  body:(string -> (fragment, error) result) ->
  (fragment, error) result

(** Build the checked Spending datum envelope together with the decoded
    context nested inside it, and hand [body] the envelope's own datum
    handle already adopted for that context, for
    {!with_datum_field_in_decoded} projections and
    {!dispatch_redeemer_constr_in_context} arms. The unrestricted
    re-stamping is private to the backend: a datum handle captured from any
    other envelope still fails inside this context with [A4G-E-OWNERSHIP].
    Emitted order is purpose gate -> one Maybe/datum envelope ->
    context/TxInfo decode -> dispatch. *)
val with_spending_datum_checked_in_context :
  scope:scope ->
  context_var:string ->
  constr_tag:int ->
  constr_arity:int ->
  envelope_site:site ->
  envelope_reject:string ->
  decoder_use_site:site ->
  stable_projection_site:site option ->
  context_reject:string ->
  body:(decoded_datum -> decoded_context -> (fragment, error) result) ->
  (fragment, error) result

(** [with_spending_datum_checked_in_context_d2] is [with_spending_datum_checked_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val with_spending_datum_checked_in_context_d2 :
  scope:scope ->
  context_var:string ->
  constr_tag:int ->
  constr_arity:int ->
  envelope_site:site ->
  envelope_reject:string ->
  decoder_use_site:site ->
  stable_projection_site:site option ->
  context_reject:string ->
  d2_checks:bool ->
  body:(decoded_datum -> decoded_context -> (fragment, error) result) ->
  (fragment, error) result

(** Decode the ScriptContext once, then check the inline Spending datum
    envelope under that decoded context, and hand [body] the datum handle
    for {!with_datum_field_in_decoded} projections together with the context
    for the shared signer/validity legs. The envelope checks are exactly
    {!with_spending_datum_checked}'s — the [Just] tag test, the explicit
    [Nothing] rejection, the exact Maybe arity, the datum tag, and the exact
    datum arity — owned by the decoded context. Emitted order is purpose
    gate -> ScriptContext/TxInfo tags and shapes -> datum envelope ->
    fields -> legs, the baseline order that
    {!with_spending_datum_checked_in_context} inverts. Call this only when
    [body] projects at least one field; an empty callback must use the
    baseline nesting with {!guard_spending_datum_constr} instead. *)
val with_context_then_checked_spending_datum :
  purpose:guard_purpose ->
  scope:scope ->
  context_var:string ->
  constr_tag:int ->
  constr_arity:int ->
  envelope_site:site ->
  envelope_reject:string ->
  decoder_use_site:site ->
  stable_projection_site:site option ->
  context_reject:string ->
  body:(decoded_datum -> decoded_context -> (fragment, error) result) ->
  (fragment, error) result

(** [with_context_then_checked_spending_datum_d2] is [with_context_then_checked_spending_datum] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val with_context_then_checked_spending_datum_d2 :
  purpose:guard_purpose ->
  scope:scope ->
  context_var:string ->
  constr_tag:int ->
  constr_arity:int ->
  envelope_site:site ->
  envelope_reject:string ->
  decoder_use_site:site ->
  stable_projection_site:site option ->
  context_reject:string ->
  d2_checks:bool ->
  body:(decoded_datum -> decoded_context -> (fragment, error) result) ->
  (fragment, error) result

(** Decode the inline Spending datum once and project every field from the
    shared decoded pair: the {!guard_spending_datum_constr} checks run once
    and [body] receives a {!decoded_datum} for {!with_datum_field_in_decoded}
    projections. The explicit [Nothing] rejection the old per-field walks
    each carried is retained once, shared across every projected field, next
    to the [Just] test. Carries the S-02 Spending purpose gate.

    Call this only when [body] projects at least one field; an empty
    callback must use {!guard_spending_datum_constr} instead and keep the
    legacy envelope-only behaviour.

    Hygiene: the field-list binder is computed before [body] runs and
    reserved with [bind_downstream_name]; every other binder is allocated
    with [fresh] against the callback term, so an unintended capture fails
    with the duplicate-name diagnostic. Evidence: [body]'s fragment is the
    downstream, so the result retains outer evidence then callback evidence
    (and likewise for generated names), preserving order, uniqueness and
    ownership. *)
val with_spending_datum_checked :
  scope:scope ->
  context_var:string ->
  constr_tag:int ->
  constr_arity:int ->
  site:site ->
  reject:string ->
  body:(decoded_datum -> (fragment, error) result) ->
  (fragment, error) result

(** [with_spending_datum_checked_d2] is [with_spending_datum_checked] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val with_spending_datum_checked_d2 :
  scope:scope ->
  context_var:string ->
  constr_tag:int ->
  constr_arity:int ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  body:(decoded_datum -> (fragment, error) result) ->
  (fragment, error) result

(** Decode the Spending datum walk once, without checking its constructor
    envelope (the {!with_datum_field} checks, run once), and project every
    field from the shared decoded pair through
    {!with_datum_field_in_decoded}. [arity] feeds only the bounds check
    there; pass one more than the highest projected index. Carries the S-02
    Spending purpose gate.

    Hygiene: the field-list binder is computed before [body] runs and
    reserved with [bind_downstream_name]; every other binder is allocated
    with [fresh] against the callback term, so an unintended capture fails
    with the duplicate-name diagnostic. Evidence: [body]'s fragment is the
    downstream, so the result retains outer evidence then callback evidence
    (and likewise for generated names), preserving order, uniqueness and
    ownership. *)
val with_spending_datum_unchecked :
  scope:scope ->
  context_var:string ->
  arity:int ->
  site:site ->
  reject:string ->
  body:(decoded_datum -> (fragment, error) result) ->
  (fragment, error) result

(** Declare the script's purpose without reading anything else.

    The gate used to be reachable only as a side effect of a leg that wanted
    something else — [signer_present] records Spending, a redeemer binding or
    a mint fact records Minting, [with_decoded_context] records what it is
    told but decodes TxInfo on the way. A minting policy whose every leg is a
    signature check therefore had no way to state its purpose at its true
    cost, and two frontends refused to compile one rather than mis-gate it.

    This is the gate alone. It composes like any leg, and since the outermost
    explicit guard wins, wrapping a composition declares the purpose of the
    whole program whatever the inner legs record. *)
val declare_purpose :
  purpose:guard_purpose ->
  scope:scope ->
  context_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** The spent-output-reference intent, discharged fused into the purpose
    gate (lane 96 r4 item 2). Records [Some (site, reject)] on the returned
    fragment and emits no walk itself: {!term} discharges the recorded
    Spending guard with the reference check spliced into the gate's own
    ScriptInfo walk (tag and arity proven first, then the head of the
    ScriptInfo fields — the spent TxOutRef — proven well-formed with the
    [PP.Txoutref] check set, failing in [reject] at [site]), instead of a
    separate fragment re-decoding ScriptContext/ScriptInfo around the gate.
    Composes inside or outside {!declare_purpose}; finalizing without a
    Spending guard, with [skip_guard], or under [Purpose_tag_only] is a
    programming error [term] fails with [invalid_arg]. *)
val with_spent_ref_checked :
  scope:scope ->
  context_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** {1 Comparing bound values}

    The projections bind values, but until now the only checks consuming a
    bound one were signer membership and the validity bound — so a surface
    could offer [ctx.spending.ref] and then do nothing with it. Three lanes
    reported that: two refused to surface the path rather than lead somewhere
    dead, and one made it work through membership, which type-checks and asks
    a question nobody wants.

    Equality is what makes a projection the start of a policy: the redeemer
    must name the output being spent, the minted token must be under this
    script's own policy, the redeemer must equal exactly N. The right-hand
    side is either a literal or another bound value, so bound-to-bound
    comparisons — neither side known at compile time — are expressible. *)

val bound_bytes_equal :
  scope:scope ->
  context_var:string ->
  left_var:string ->
  right:[ `Literal of bytes | `Bound of string ] ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** {!bound_bytes_equal} over an already decoded context. Both operands are
    already bound variables, so no ScriptContext/TxInfo decode is emitted. *)
val bound_bytes_equal_in_context :
  context:decoded_context ->
  left_var:string ->
  right:[ `Literal of bytes | `Bound of string ] ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

val bound_int_equal :
  scope:scope ->
  context_var:string ->
  left_var:string ->
  right:[ `Literal of int | `Bound of string ] ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** {!bound_int_equal} over an already decoded context. Both operands are
    already bound variables, so no ScriptContext/TxInfo decode is emitted. *)
val bound_int_equal_in_context :
  context:decoded_context ->
  left_var:string ->
  right:[ `Literal of int | `Bound of string ] ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** S-C gap01 (R-K follow-up): accept iff the bound integer in [left_var] is
    at least the right operand — [left >= right]. [right] is a residual
    integer literal or another bound variable, so bound-vs-bound payload
    comparisons (redeemer amount vs datum minimum) are expressible. Equality
    accepts; anything less rejects with [reject]. *)
val bound_int_at_least :
  scope:scope ->
  context_var:string ->
  left_var:string ->
  right:[ `Literal of int | `Bound of string ] ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** S-C gap01 (R-K follow-up): the strict twin of {!bound_int_at_least} —
    accept iff [left > right]. Equality rejects with [reject]. *)
val bound_int_greater_than :
  scope:scope ->
  context_var:string ->
  left_var:string ->
  right:[ `Literal of int | `Bound of string ] ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** Accept iff a bound integer lies between the inclusive [lower] and [upper]
    bounds. Bounds are arbitrary-precision [Z.t] values and remain residual
    UPLC integer constants. A declaration with [lower > upper] is rejected
    with [A4G-E-INT-RANGE] before an artifact is built. *)
val bound_int_inclusive_range :
  scope:scope ->
  context_var:string ->
  value_var:string ->
  lower:Z.t ->
  upper:Z.t ->
  lower_site:site ->
  upper_site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** Compute [sha2_256] over a bound byte string and compare the result with a
    second bound byte string. Neither operand is embedded in the artifact.

    [fail_term], when [Some t], runs [t] on a digest mismatch instead of
    the located [reject]. [None] keeps the site bit-identical. *)
val sha2_256_bound_equals :
  scope:scope ->
  context_var:string ->
  preimage_var:string ->
  digest_var:string ->
  site:site ->
  reject:string ->
  ?fail_term:Cabol_cps.Cps_ast.term ->
  success:fragment ->
  (fragment, error) result

(** {!sha2_256_bound_equals} over an already decoded context. Both operands
    are already bound variables, so no ScriptContext/TxInfo decode is
    emitted. *)
val sha2_256_bound_equals_in_context :
  context:decoded_context ->
  preimage_var:string ->
  digest_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** {1 Binding the other ScriptInfo variant fields}

    The datum was the first variant field that could be bound rather than only
    compared. Two others were still checkable-but-not-bindable: the spending
    TxOutRef, which appeared only inside {!minting_authority_input_spent} as a
    comparison, and the minting CurrencySymbol, which {!minting_policy_is}
    compares against a constant.

    A surface that presents every variant field as a path needs all of them
    projectable, or two of the paths it promises must be refused in each
    frontend for a reason that lives here. Both infer their purpose — a
    TxOutRef exists only under Spending, a CurrencySymbol only under Minting —
    so unlike the redeemer there is nothing to declare. *)

val spending_ref_binder : scope:scope -> site:site -> index:int -> string

(** Bind a field of the spending TxOutRef: field 0 is the transaction id as
    bytes, field 1 the output index as an integer. [TxOutRef] is
    [Constr 0 [TxId; Integer]] — the real Plutus V3 ledger TxOutRef shape
    (S1 ABI migration; it was previously mislabelled the DEF-011 teaching
    encoding, which is the flat [Constr 0 [B; I; TxOut]] TxInInfo form). *)
val with_spending_ref_field :
  scope:scope ->
  context_var:string ->
  index:int ->
  element:datum_element ->
  site:site ->
  reject:string ->
  body:(string -> (fragment, error) result) ->
  (fragment, error) result

val minting_policy_binder : scope:scope -> site:site -> string

(** Bind this script's own CurrencySymbol. {!minting_policy_is} compares it
    against a constant; this binds it, so a policy can use its own symbol as a
    value. *)
val with_minting_policy :
  scope:scope ->
  context_var:string ->
  site:site ->
  reject:string ->
  body:(string -> (fragment, error) result) ->
  (fragment, error) result

(** {1 Binding the redeemer}

    The redeemer is ScriptContext field 1. Unlike the datum it needs no
    purpose gate: every script has a redeemer whatever it runs for, whereas a
    datum exists only for Spending.

    Two entry points, because a redeemer is not always a record — FC02's is a
    bare byte string, FC06's a bare preimage — and demanding a field index
    would make that common case unstateable. Both decode rather than assume,
    so a redeemer of the wrong shape fails closed. *)

(** [purpose] is required on both entry points and never defaulted: the
    redeemer exists under every purpose, so this route cannot infer one, and a
    context-reading program with no declared purpose is the S-02 defect
    itself. The datum route needs no such parameter because a datum implies
    Spending.

    The binder [with_redeemer_value] / [with_redeemer_field] introduces,
    computable before the call. Prefer the name handed to [body]. *)
val redeemer_field_binder : scope:scope -> site:site -> index:int -> string

(** Bind the redeemer itself, decoded at [element], for a redeemer that is a
    bare value rather than a record. *)
val with_redeemer_value :
  purpose:guard_purpose ->
  scope:scope ->
  context_var:string ->
  element:datum_element ->
  site:site ->
  reject:string ->
  body:(string -> (fragment, error) result) ->
  (fragment, error) result

(** Bind field [index] of a record redeemer, decoded at [element].
    When [~d2_checks] the element kind is probed before its unwrap; the
    tail walk and the head need no proofs because the redeemer dispatch
    that selects the arm already null-proved the exact arity walk of the
    same redeemer value (same contract as
    {!with_redeemer_field_in_context}); at default the raw steps stand. *)
val with_redeemer_field :
  purpose:guard_purpose ->
  scope:scope ->
  context_var:string ->
  index:int ->
  element:datum_element ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  body:(string -> (fragment, error) result) ->
  (fragment, error) result

(** Bind field [index] of a record redeemer from an already decoded
    ScriptContext, without walking ScriptContext again. The redeemer Data
    value comes from {!with_decoded_context}; only it is decoded, once per
    field. The dispatch that selects the arm has already established the
    constructor tag and exact arity. The bound name matches
    {!with_redeemer_field}'s at the same scope/site/index. This is the
    redeemer analogue of {!with_datum_field_in_decoded}: the element decode
    matches {!with_redeemer_field}, so moving a read here changes cost, not
    checks. When [~d2_checks] the retained field's kind is probed before
    its unwrap; the tail/head walk needs no proofs there because the
    dispatch already null-proved the exact arity walk of the same redeemer
    value. *)
val with_redeemer_field_in_context :
  context:decoded_context ->
  index:int ->
  element:datum_element ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  body:(string -> (fragment, error) result) ->
  (fragment, error) result

(** Bind the Constr tag of a record redeemer, as an integer variable.

    The same half of the UnConstrData pair {!dispatch_redeemer_constr}
    dispatches on, bound for reading instead: the variable handed to [body]
    holds a plain integer (the tag), usable wherever a decoded integer is
    consumed. A redeemer that is not a Constr fails closed at UnConstrData.
    The binder name is distinct from {!with_redeemer_value}' /
    {!with_redeemer_field}'s at the same site, so an arm may read both the
    tag and fields. *)
val with_redeemer_tag :
  purpose:guard_purpose ->
  scope:scope ->
  context_var:string ->
  site:site ->
  reject:string ->
  body:(string -> (fragment, error) result) ->
  (fragment, error) result

(** {!signer_present} with the key read from a bound variable holding decoded
    bytes, rather than from a literal. *)
val signer_present_bound :
  scope:scope ->
  context_var:string ->
  pkh_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [signer_present_bound_d2] is [signer_present_bound] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val signer_present_bound_d2 :
  scope:scope ->
  context_var:string ->
  pkh_var:string ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** {!signer_present_bound} with an author-declared maximum for the complete
    transaction signer list.

    The list cardinality is checked before membership.  A match in an early
    position therefore cannot hide an element beyond [max_signatories].  The
    cardinality pass does not decode signer elements, so the first-match
    behavior of {!signer_present} is otherwise unchanged. *)
val signer_present_bound_with_max :
  max_signatories:int ->
  overflow_site:site ->
  overflow_reject:string ->
  scope:scope ->
  context_var:string ->
  pkh_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [signer_present_bound_with_max_d2] is [signer_present_bound_with_max] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val signer_present_bound_with_max_d2 :
  max_signatories:int ->
  overflow_site:site ->
  overflow_reject:string ->
  scope:scope ->
  context_var:string ->
  pkh_var:string ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** {!validity_starts_at_or_after} with the deadline read from a bound
    variable holding a decoded integer. *)
val validity_starts_at_or_after_bound :
  scope:scope ->
  context_var:string ->
  deadline_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [validity_starts_at_or_after_bound_d2] is [validity_starts_at_or_after_bound] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val validity_starts_at_or_after_bound_d2 :
  scope:scope ->
  context_var:string ->
  deadline_var:string ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** Require the effective validity lower endpoint to be strictly greater than
    a deadline read from a bound decoded integer.  Equality rejects. *)
val validity_starts_after_bound :
  scope:scope ->
  context_var:string ->
  deadline_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [validity_starts_after_bound_d2] is [validity_starts_after_bound] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val validity_starts_after_bound_d2 :
  scope:scope ->
  context_var:string ->
  deadline_var:string ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** Dispatch the live integer redeemer in ScriptContext field 1.  The teaching
    context is [Constr [txInfo; redeemer; purpose]], so this fragment performs
    one outer [UnConstrData], [SndPair], [TailList], [HeadList], and [UnIData]
    path, then compares the resulting integer against exactly two compile-time
    tags.  (The selected branch may independently project the context.)
    Both branches are peers: their evidence and generated names are retained
    in projection/first/second/dispatch order, and duplicate names are errors.
    The branch bodies are required to use the same [scope] and satisfy the
    [No_fields] invariant. *)
val dispatch_redeemer_int :
  scope:scope ->
  context_var:string ->
  projection_site:site ->
  first_tag:int ->
  first_branch_site:site ->
  first_branch:fragment ->
  second_tag:int ->
  second_branch_site:site ->
  second_branch:fragment ->
  dispatch_site:site ->
  reject:string ->
  (fragment, error) result

(** Dispatch ScriptContext field 1 as constructor Data. Constructor tags must
    be distinct and non-negative. Each arm enforces its exact field arity
    before entering the supplied fragment; unknown tags reject. *)
val dispatch_redeemer_constr :
  purpose:guard_purpose ->
  scope:scope ->
  context_var:string ->
  projection_site:site ->
  branches:constr_branch list ->
  dispatch_site:site ->
  reject:string ->
  (fragment, error) result

(** [dispatch_redeemer_constr_d2] is [dispatch_redeemer_constr] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val dispatch_redeemer_constr_d2 :
  purpose:guard_purpose ->
  scope:scope ->
  context_var:string ->
  projection_site:site ->
  branches:constr_branch list ->
  dispatch_site:site ->
  d2_checks:bool ->
  reject:string ->
  (fragment, error) result

(** Decode the raw ScriptContext/TxInfo outer prefix once.  The callback may
    return a standalone fragment or one owned by this exact context; the
    returned fragment is closed.  [decoder_use_site] is used only for the
    generated decoder binders.

    S-02: the finalized program carries a purpose gate. This entry point
    records one itself unless [body] already supplied a stronger one, so a
    context-consuming program cannot be built ungated by omission.
    [purpose] is required, so it is never chosen by omission. *)
val with_decoded_context :
  purpose:guard_purpose ->
  scope:scope ->
  context_var:string ->
  decoder_use_site:site ->
  stable_projection_site:site option ->
  reject:string ->
  body:(decoded_context -> (fragment, error) result) ->
  (fragment, error) result

(** [with_decoded_context_d2] is [with_decoded_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val with_decoded_context_d2 :
  purpose:guard_purpose ->
  scope:scope ->
  context_var:string ->
  decoder_use_site:site ->
  stable_projection_site:site option ->
  reject:string ->
  d2_checks:bool ->
  body:(decoded_context -> (fragment, error) result) ->
  (fragment, error) result

(** Project the ScriptContext/TxInfo fields without proving any envelope
    shape (lane 96 r4, ruling 18 opt-out). The callback receives the same
    [decoded_context] record [with_decoded_context] hands out, so every
    [in_context] leg runs unchanged; the projections are raw walks, so a
    malformed envelope faults a builtin or runs the legs instead of
    ending in an error term — exactly the general route's unchecked
    projection. The purpose gate is still recorded; [term] discharges it
    tag-only when the frontend passes [`Purpose_tag_only]. *)
val with_projected_context :
  purpose:guard_purpose ->
  scope:scope ->
  context_var:string ->
  decoder_use_site:site ->
  stable_projection_site:site option ->
  reject:string ->
  body:(decoded_context -> (fragment, error) result) ->
  (fragment, error) result

(** First-match signer membership using an already decoded context.  When
    [max_signatories] is supplied, the complete list cardinality is checked
    before membership, so an early match cannot hide an over-bound suffix.
    The cardinality pass does not decode elements. *)
val signer_present_in_context :
  ?max_signatories:int ->
  ?overflow_site:site ->
  ?overflow_reject:string ->
  context:decoded_context ->
  pkh:bytes ->
  site:site ->
  reject:string ->
  success:fragment ->
  unit ->
  (fragment, error) result

(** [signer_present_in_context_d2] is [signer_present_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val signer_present_in_context_d2 :
  ?max_signatories:int ->
  ?overflow_site:site ->
  ?overflow_reject:string ->
  context:decoded_context ->
  pkh:bytes ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  unit ->
  (fragment, error) result

(** {!signer_present_in_context} with the expected key read from a bound
    bytes variable. *)
val signer_present_bound_in_context :
  ?max_signatories:int ->
  ?overflow_site:site ->
  ?overflow_reject:string ->
  context:decoded_context ->
  pkh_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  unit ->
  (fragment, error) result

(** [signer_present_bound_in_context_d2] is [signer_present_bound_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val signer_present_bound_in_context_d2 :
  ?max_signatories:int ->
  ?overflow_site:site ->
  ?overflow_reject:string ->
  context:decoded_context ->
  pkh_var:string ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  unit ->
  (fragment, error) result

val validity_starts_at_or_after_in_context :
  context:decoded_context ->
  deadline:int ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [validity_starts_at_or_after_in_context_d2] is [validity_starts_at_or_after_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val validity_starts_at_or_after_in_context_d2 :
  context:decoded_context ->
  deadline:int ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** {!validity_starts_at_or_after_in_context} with the deadline read from a
    bound integer variable. *)
val validity_starts_at_or_after_bound_in_context :
  context:decoded_context ->
  deadline_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [validity_starts_at_or_after_bound_in_context_d2] is [validity_starts_at_or_after_bound_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val validity_starts_at_or_after_bound_in_context_d2 :
  context:decoded_context ->
  deadline_var:string ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** Strict counterpart of {!validity_starts_at_or_after_bound_in_context}:
    accept iff the effective validity lower endpoint is strictly greater
    than the deadline read from a bound integer variable. Equality rejects.
    Runs over the already decoded context, so no ScriptContext or TxInfo
    decode repeats on paths that already hold one. *)
val validity_starts_after_bound_in_context :
  context:decoded_context ->
  deadline_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [validity_starts_after_bound_in_context_d2] is [validity_starts_after_bound_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val validity_starts_after_bound_in_context_d2 :
  context:decoded_context ->
  deadline_var:string ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

val dispatch_redeemer_int_in_context :
  context:decoded_context ->
  first_tag:int ->
  first_branch_site:site ->
  first_branch:fragment ->
  second_tag:int ->
  second_branch_site:site ->
  second_branch:fragment ->
  dispatch_site:site ->
  reject:string ->
  (fragment, error) result

val dispatch_redeemer_constr_in_context :
  context:decoded_context ->
  branches:constr_branch list ->
  dispatch_site:site ->
  reject:string ->
  (fragment, error) result

(** [dispatch_redeemer_constr_in_context_d2] is [dispatch_redeemer_constr_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val dispatch_redeemer_constr_in_context_d2 :
  context:decoded_context ->
  branches:constr_branch list ->
  dispatch_site:site ->
  reject:string ->
  d2_checks:bool ->
  (fragment, error) result

(** Count the distinct compile-time [authorized] axis whose members occur in
    the live [TxInfo.signatories] list, then require the count to be at least
    [threshold].  Each authorized key contributes at most one even when the
    runtime list contains duplicates.

    [authorized] is a compile-time list of positive distinct nonempty keys;
    there is no teaching ceiling on its length. [threshold] is in [0, M].

    When [max_signatories] is omitted the live list is validated until it is
    null. When it is supplied, exceeding that author-declared bound rejects
    rather than truncating. [max_signatories] must be non-negative; there is
    no teaching ceiling. *)
val bounded_authorized_signer_count_at_least :
  scope:scope ->
  context_var:string ->
  authorized:bytes list ->
  threshold:int ->
  ?max_signatories:int ->
  loop_site:site ->
  membership_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

(** [bounded_authorized_signer_count_at_least_d2] is [bounded_authorized_signer_count_at_least] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val bounded_authorized_signer_count_at_least_d2 :
  scope:scope ->
  context_var:string ->
  authorized:bytes list ->
  threshold:int ->
  ?max_signatories:int ->
  d2_checks:bool ->
  loop_site:site ->
  membership_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

(** [max_signatories], when supplied, is the author cap at full integer
    precision. Omitted, the walk reads the whole list. *)
val bounded_authorized_signer_count_at_least_in_context :
  context:decoded_context ->
  authorized:bytes list ->
  threshold:int ->
  ?max_signatories:Z.t ->
  loop_site:site ->
  membership_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

(** [bounded_authorized_signer_count_at_least_in_context_d2] is [bounded_authorized_signer_count_at_least_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val bounded_authorized_signer_count_at_least_in_context_d2 :
  context:decoded_context ->
  authorized:bytes list ->
  threshold:int ->
  ?max_signatories:Z.t ->
  d2_checks:bool ->
  loop_site:site ->
  membership_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

(** S-C gap01 (R-P follow-up): {!bounded_authorized_signer_count_at_least}
    with the CountUnique threshold read from a bound variable holding a
    decoded integer — e.g. a redeemer field bound through
    {!with_redeemer_field} — instead of a compile-time constant, so one
    compiled program enforces whatever threshold the transaction supplies.

    There is no compile-time range to check, so the live failure modes are
    handled at run time, fail closed: a negative live threshold rejects with
    [reject] (a negative [threshold <= count] would be trivially true), and a
    live threshold above the authorized cardinality is simply never
    satisfied — the count can never exceed the distinct-key cardinality of
    [authorized]. *)
val bounded_authorized_signer_count_at_least_bound :
  scope:scope ->
  context_var:string ->
  authorized:bytes list ->
  threshold_var:string ->
  ?max_signatories:int ->
  loop_site:site ->
  membership_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

(** [bounded_authorized_signer_count_at_least_bound_d2] is [bounded_authorized_signer_count_at_least_bound] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val bounded_authorized_signer_count_at_least_bound_d2 :
  scope:scope ->
  context_var:string ->
  authorized:bytes list ->
  threshold_var:string ->
  ?max_signatories:int ->
  d2_checks:bool ->
  loop_site:site ->
  membership_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

(** {!bounded_authorized_signer_count_at_least_bound} against an already
    decoded context: the threshold comparison runs over the context's own
    validated signer list. The trailing [unit] mirrors
    {!signer_present_bound_in_context}: it lets the optional
    [max_signatories] erase. *)
val bounded_authorized_signer_count_at_least_bound_in_context :
  context:decoded_context ->
  authorized:bytes list ->
  threshold_var:string ->
  ?max_signatories:int ->
  loop_site:site ->
  membership_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  unit ->
  (fragment, error) result

(** [bounded_authorized_signer_count_at_least_bound_in_context_d2] is [bounded_authorized_signer_count_at_least_bound_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val bounded_authorized_signer_count_at_least_bound_in_context_d2 :
  context:decoded_context ->
  authorized:bytes list ->
  threshold_var:string ->
  ?max_signatories:int ->
  loop_site:site ->
  membership_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  d2_checks:bool ->
  success:fragment ->
  unit ->
  (fragment, error) result

val validity_starts_at_or_after :
  scope:scope ->
  context_var:string ->
  deadline:int ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [validity_starts_at_or_after_d2] is [validity_starts_at_or_after] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val validity_starts_at_or_after_d2 :
  scope:scope ->
  context_var:string ->
  deadline:int ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** Strict counterpart of {!validity_starts_at_or_after} for a literal
    deadline: accept iff the effective validity lower endpoint is strictly
    greater than [deadline]. Equality rejects. Shares the same proven walk
    ([validity_starts_gen]); only the strictness flag and the literal
    deadline term differ. Added for PasCard WP2 F2 (user decision
    2026-11-03): strict StartsAfter lowers everywhere its inclusive twin
    is sanctioned. *)
val validity_starts_after :
  scope:scope ->
  context_var:string ->
  deadline:int ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

(** [validity_starts_after_d2] is [validity_starts_after] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val validity_starts_after_d2 :
  scope:scope ->
  context_var:string ->
  deadline:int ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** Fold [TxInfo.outputs] until the list is null, summing lovelace paid to
    [beneficiary_credential], then require the sum to be at least [minimum].

    When [max_outputs] is omitted the fold walks until [PNullList]. When it is
    supplied, a remaining-counter overflow rejects a non-empty remainder
    before projecting element n+1. [max_outputs] must be non-negative; there
    is no teaching ceiling. *)
val bounded_value_paid_to_at_least :
  scope:scope ->
  context_var:string ->
  beneficiary_credential:bytes ->
  minimum:int ->
  ?max_outputs:int ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

(** [bounded_value_paid_to_at_least_d2] is [bounded_value_paid_to_at_least] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val bounded_value_paid_to_at_least_d2 :
  scope:scope ->
  context_var:string ->
  beneficiary_credential:bytes ->
  minimum:int ->
  ?max_outputs:int ->
  d2_checks:bool ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

(** {!bounded_value_paid_to_at_least} with both policy operands read from
    bound variables. A negative live minimum rejects.

    When [~ti_fields_var] names a variable already bound to the TxInfo
    fields list decoded from the same context upstream, the walk projects
    outputs off that variable instead of decoding the ScriptContext and
    TxInfo envelopes a second time (same tag, arity and length the
    upstream decode proves with the ledger checks on; with ledger-context
    off the skipped checks are the ledger-envelope checks the flag drops).
    Omitted, the envelopes decode as before.

    [fail_term], when [Some t], runs [t] on the leg-false verdict (paid
    below the minimum) instead of the located [reject]; the per-output
    shape checks, the overflow and the negative-minimum guards stay
    located rejects. [None] keeps every site bit-identical. *)
val bounded_value_paid_to_at_least_bound :
  scope:scope ->
  context_var:string ->
  beneficiary_var:string ->
  minimum_var:string ->
  ?max_outputs:int ->
  ?ti_fields_var:string ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  ?fail_term:Cabol_cps.Cps_ast.term ->
  success:fragment ->
  (fragment, error) result

(** [bounded_value_paid_to_at_least_bound_d2] is [bounded_value_paid_to_at_least_bound] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val bounded_value_paid_to_at_least_bound_d2 :
  scope:scope ->
  context_var:string ->
  beneficiary_var:string ->
  minimum_var:string ->
  ?max_outputs:int ->
  ?ti_fields_var:string ->
  d2_checks:bool ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  ?fail_term:Cabol_cps.Cps_ast.term ->
  success:fragment ->
  (fragment, error) result

(** [max_outputs], when supplied, is the author cap at full integer
    precision. Omitted, the walk reads the whole list. *)
val bounded_value_paid_to_at_least_in_context :
  context:decoded_context ->
  beneficiary_credential:bytes ->
  minimum:int ->
  ?max_outputs:Z.t ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

(** [bounded_value_paid_to_at_least_in_context_d2] is [bounded_value_paid_to_at_least_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val bounded_value_paid_to_at_least_in_context_d2 :
  context:decoded_context ->
  beneficiary_credential:bytes ->
  minimum:int ->
  ?max_outputs:Z.t ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** [max_outputs], when supplied, is the author cap at full integer
    precision. Omitted, the walk reads the whole list. *)
val bounded_value_paid_to_at_least_bound_in_context :
  context:decoded_context ->
  beneficiary_var:string ->
  minimum_var:string ->
  ?max_outputs:Z.t ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

(** [bounded_value_paid_to_at_least_bound_in_context_d2] is [bounded_value_paid_to_at_least_bound_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val bounded_value_paid_to_at_least_bound_in_context_d2 :
  context:decoded_context ->
  beneficiary_var:string ->
  minimum_var:string ->
  ?max_outputs:Z.t ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result

(** Ledger-context opt-out for the envelope decodes and the discharged
    purpose gate (lane 96 r4, ruling 18). Every entry point below
    defaults to [`All], so the checked artifacts are unchanged; a
    frontend proving the same verdicts without the ledger-context
    class passes [`Purpose_tag_only]. *)
type ledger_checks = Purpose_gate.ledger_checks

(** The CPS body, with the frontend-supplied context variable expected as its
    sole parameter. Lane 63: [~payload:true] (default [false]) fuses the
    ScriptInfo payload checks into the discharged guard's own walk;
    [~skip_guard:true] (default [false]) discharges nothing, for callers
    whose outer policy gate already covers tag, arity and payload. Lane
    96 r4: [~ledger_checks:`Purpose_tag_only] (default [`All])
    discharges the recorded guard with only the purpose tag proven;
    [~payload:true] with [`Purpose_tag_only] is a programming error. Lane 88:
    [?guard_reject_term:(Some t)] runs [t] on every purpose-guard failure
    instead of the located error (a guard failure means the leg cannot hold
    in this purpose); [None] (the default) discharges the guard exactly as
    before. [guard_reject_term] with [`Purpose_tag_only] is a programming
    error. *)
val term :
  ?payload:bool ->
  ?skip_guard:bool ->
  ?ledger_checks:ledger_checks ->
  ?guard_reject_term:Cabol_cps.Cps_ast.term ->
  fragment ->
  Cabol_cps.Cps_ast.term

(** Convert the retained evidence to the backend input shape.  This validates
    [output_file] and never synthesizes or overwrites mappings. *)
val to_source_map_locs :
  output_file:string -> fragment -> (Backend_input.source_map_locs, error) result
