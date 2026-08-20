(** KERN-003 — Plutus V3 ScriptContext surface (sketch).

    Thin host-side wrapper around the authoritative layout tables in
    [Cabol_common.Plutus_v3]. This slice does {e not} re-implement the
    CABOL CPS decoder ([generate_v3_preamble] / [Transform_v3_helpers]);
    those remain the live on-chain destructuring path until a later
    migration PR.

    {2 What is real vs stub}

    - {b Real:} [purpose] tags and all field-index constants (re-exported
      from [Cabol_common.Plutus_v3] so there is one source of truth).
    - {b Stub:} opaque [t] fixture construction and purpose-typed
      accessors that do not yet decode Plutus [Data]. They exist so
      frontends can start depending on a stable kernel API shape.

    {2 Plutus V3 ScriptContext layout}

    {[
      ScriptContext = Constr 0 [ TxInfo    (* idx 0 *)
                               ; Redeemer  (* idx 1 *)
                               ; ScriptInfo (* idx 2 *) ]
    ]}

    {2 ScriptInfo constructor tags (purpose)}

    {[
      MintingScript    = Constr 0 [ CurrencySymbol ]
      SpendingScript   = Constr 1 [ TxOutRef; Maybe Datum ]
      RewardingScript  = Constr 2 [ Credential ]
      CertifyingScript = Constr 3 [ Integer; TxCert ]
      VotingScript     = Constr 4 [ Voter ]
      ProposingScript  = Constr 5 [ Integer; ProposalProcedure ]
    ]}

    Tags are taken from [Cabol_common.Plutus_v3.ScriptInfo], which is the
    Conway-era ledger encoding (Haskell declaration order). CABOL's
    [Ast.script_purpose] names the same six purposes; compile-time purpose
    selection in the CPS preamble does not re-check runtime Constr tags.

    {2 TxInfo field indices (Conway)}

    See [Layout.TxInfo]. Map-typed fields (mint, wdrl, redeemers, datums,
    votes) require [UnMapData] rather than list walk — use
    [Layout.txinfo_field_is_map] / [Layout.txinfo_field_is_nested_map].

    {2 Spending purpose fields}

    {[
      SpendingScript fields: TxOutRef @ 0, Maybe Datum @ 1
      Maybe = Just Constr 0 [a] | Nothing Constr 1 []
    ]}

    Full purpose-typed views live in [Spending] ([KERN-002a]). *)

(** Six Plutus V3 script purposes (ScriptInfo Constr tags).

    Order of variants is host convenience; wire tags are via
    [script_info_tag] / [purpose_of_script_info_tag]. *)
type purpose =
  | Spending
  | Minting
  | Rewarding
  | Certifying
  | Voting
  | Proposing

(** The purpose a [Ledger_v3] ScriptInfo variant name selects.

    Every frontend that implements narrowing needs this — a source narrows
    [ctx.script] to a variant, and the backend gate takes a purpose — and
    every frontend was writing its own copy. It maps names rather than
    shapes, so a copy could not drift silently, but it is a mapping between
    two modules the controller owns.

    Case-insensitive, because surfaces spell it their own way: [SPENDING],
    [spending] and [Spending] all name the same variant and none is more
    correct than the others. *)
val purpose_of_variant_name : string -> purpose option

(** ScriptInfo Constr tag for [purpose] (0..5). *)
val script_info_tag : purpose -> int

(** Inverse of [script_info_tag]; [None] if not a known V3 purpose tag. *)
val purpose_of_script_info_tag : int -> purpose option

(** Stable printer for diagnostics / fixtures. *)
val purpose_to_string : purpose -> string

(** Inverse of [purpose_to_string]; [None] on unknown, never raises.

    Matches the exact outputs of [purpose_to_string]
    ({!"Spending"}, {!"Minting"}, {!"Rewarding"}, {!"Certifying"},
    {!"Voting"}, {!"Proposing"}) case-insensitively — so
    [purpose_of_string (purpose_to_string p) = Some p] for every [p].
    No aliases (e.g. "spend") are accepted: the two functions are a
    strict inverse pair, and accepting extra spellings would break
    that roundtrip contract. Use [purpose_to_string] output as the
    canonical spelling. *)
val purpose_of_string : string -> purpose option

(** Structural equality on [purpose]. *)
val purpose_equal : purpose -> purpose -> bool

(** Layout constants — thin re-exports of [Cabol_common.Plutus_v3].

    Prefer these names from the kernel so future migration of the tables
    into [cabol.kernel] does not break frontend call sites. *)
module Layout : sig
  (** [ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo]]. *)
  module ScriptContext : sig
    val constr_tag : int
    val txinfo_idx : int
    val redeemer_idx : int
    val script_info_idx : int
  end

  (** [TxInfo] Constr field positions (Conway / Plutus V3). *)
  module TxInfo : sig
    val constr_tag : int
    val inputs : int
    val reference_inputs : int
    val outputs : int
    val fee : int
    val mint : int
    val tx_certs : int
    val wdrl : int
    val valid_range : int
    val signatories : int
    val redeemers : int
    val datums : int
    val tx_id : int
    val votes : int
    val proposal_procedures : int
    val current_treasury_amount : int
    val treasury_donation : int
  end

  (** ScriptInfo Constr tags and purpose-local field indices. *)
  module ScriptInfo : sig
    val minting_tag : int
    val spending_tag : int
    val rewarding_tag : int
    val certifying_tag : int
    val voting_tag : int
    val proposing_tag : int

    (** [SpendingScript = Constr 1 [TxOutRef; Maybe Datum]]. *)
    module Spending : sig
      val tx_out_ref_idx : int
      val maybe_datum_idx : int
    end

    (** [MintingScript = Constr 0 [CurrencySymbol]]. *)
    module Minting : sig
      val currency_symbol_idx : int
    end
  end

  (** Plutus [Maybe]: Just = Constr 0, Nothing = Constr 1. *)
  module Maybe : sig
    val just_tag : int
    val nothing_tag : int
    val just_value_idx : int
  end

  (** [TxOut = Constr 0 [address; value; datum; referenceScript]]. *)
  module TxOut : sig
    val constr_tag : int
    val address : int
    val value : int
    val datum : int
    val reference_script : int
  end

  (** Output datum variants on [TxOut.datum]. *)
  module OutputDatum : sig
    val no_datum_tag : int
    val datum_hash_tag : int
    val inline_datum_tag : int
    val datum_value_idx : int
  end

  (** POSIX validity interval layout (bounds / extended). *)
  module Interval : sig
    val constr_tag : int
    val lower_bound_idx : int
    val upper_bound_idx : int

    module Bound : sig
      val constr_tag : int
      val extended_idx : int
      val closure_idx : int
    end

    module Extended : sig
      val neg_inf_tag : int
      val finite_tag : int
      val pos_inf_tag : int
      val finite_value_idx : int
    end
  end

  (** [true] when TxInfo field [idx] is Plutus [Map]-typed. *)
  val txinfo_field_is_map : int -> bool

  (** [true] when TxInfo field [idx] is a nested Map (mint, votes). *)
  val txinfo_field_is_nested_map : int -> bool

  (** Resolve COBOL-style FIELD-INDEX name to TxInfo index. *)
  val txinfo_field_of_name : string -> int option
end

(** Opaque host sketch of a script context.

    Fixture-only in this slice: carries a [purpose] tag so unit tests and
    future purpose views have a construction point. No Plutus [Data]
    payload yet. *)
type t

(** Build a stub context for [purpose] (no Data). *)
val make_stub : purpose -> t

(** Purpose tag stored on the stub context. *)
val purpose : t -> purpose

(** {1 Spending-related accessors (stubs)}

    Real decoding of [TxOutRef] / [Maybe Datum] from ScriptInfo remains in
    the CABOL CPS preamble. These stubs only enforce purpose gating and
    document the intended kernel surface. *)

(** [spending_tx_out_ref_idx] — field index of [TxOutRef] inside
    SpendingScript (always [Layout.ScriptInfo.Spending.tx_out_ref_idx]). *)
val spending_tx_out_ref_idx : int

(** [spending_maybe_datum_idx] — field index of [Maybe Datum] inside
    SpendingScript. *)
val spending_maybe_datum_idx : int

(** Stub: succeeds only when [purpose t = Spending], returning the
    layout index of the out-ref field (not a decoded TxOutRef).
    [Error] for non-spending purposes. *)
val spending_out_ref_field : t -> (int, string) result

(** Stub: succeeds only when [purpose t = Spending], returning the
    layout index of the maybe-datum field. [Error] otherwise. *)
val spending_maybe_datum_field : t -> (int, string) result
