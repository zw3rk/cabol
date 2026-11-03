(** PasCard frontend package — product track (Wave 4 Gate 3 / C01).

    {b Scope (LD-P1):} PasCard is a {e closed-world recognizer} for a small
    Pascal-shaped Cardano contract surface — not a Pascal. Only the
    documented v2 constructs are recognized; everything else is refused
    with a located diagnostic (see [Nongoal] exclusions and the retirement
    diagnostics). The recognizer will not grow toward general Pascal.

    Vertical path: line-oriented surface (optional) / host AST →
    [Lower.to_cps] ([Cps_builder], no [TSelect]) → [Compile.compile_from_cps]
    under [No_fields]. Also keeps the C00 [compile_smoke] fixture.
    No field selection. *)

(** Language id stamped into [Backend_input] / [Backend_config]. *)
val language_id : string

(** Frontend version string for this skeleton. *)
val language_version : string

(** Enrolled public-route purpose ledger (OX-E01). Internal product metadata;
    not a second compile entry. *)
module Route_capability : sig
  type purpose_claim = Enforced of Cabol_kernel.Script_context.purpose

  type enrolled = {
    id : string;
    rel_source : string;
    required_purpose : Cabol_kernel.Script_context.purpose;
    parsed_purposes : Cabol_kernel.Script_context.purpose list;
    claim : purpose_claim;
  }

  val enrolled : enrolled list
end

module Canonical_v2 : sig
  type flagship = Fc01 | Fc03
  type parsed = {
    surface : Surface_ast.v2_program;
    typed : Pascore.v2_program;
    warnings : Surface_ast.diagnostic list;
  }
  val parse :
    ?filename:string -> string -> (parsed, Surface_bridge.error) result
  val pretty : Surface_ast.v2_program -> string
  val compile_typed :
    ?config:Cabol_backend.Backend_config.t ->
    ?purpose:Cabol_kernel.Script_context.purpose option ->
    ?filename:string -> ?output_file:string -> source:string ->
    Pascore.v2_program -> Cabol_backend.Compile.compile_outcome

  (** [compile_typed] with an explicit optimization request for this call. *)
  val compile_typed_with :
    ?requested_optimization:Cabol_common.Optimization_level.t ->
    ?config:Cabol_backend.Backend_config.t ->
    ?purpose:Cabol_kernel.Script_context.purpose option ->
    ?filename:string -> ?output_file:string -> source:string ->
    Pascore.v2_program -> Cabol_backend.Compile.compile_outcome
  val compile_source :
    ?config:Cabol_backend.Backend_config.t ->
    ?purpose:Cabol_kernel.Script_context.purpose option ->
    ?filename:string -> ?output_file:string -> string ->
    Cabol_backend.Compile.compile_outcome

  (** [compile_source] with an explicit optimization request for this call. *)
  val compile_source_with :
    ?requested_optimization:Cabol_common.Optimization_level.t ->
    ?config:Cabol_backend.Backend_config.t ->
    ?purpose:Cabol_kernel.Script_context.purpose option ->
    ?filename:string -> ?output_file:string -> string ->
    Cabol_backend.Compile.compile_outcome
  val compile_file :
    ?config:Cabol_backend.Backend_config.t ->
    ?purpose:Cabol_kernel.Script_context.purpose option ->
    ?output_file:string -> string ->
    Cabol_backend.Compile.compile_outcome

  (** [compile_file] with an explicit optimization request for this call. *)
  val compile_file_with :
    ?requested_optimization:Cabol_common.Optimization_level.t ->
    ?config:Cabol_backend.Backend_config.t ->
    ?purpose:Cabol_kernel.Script_context.purpose option ->
    ?output_file:string -> string ->
    Cabol_backend.Compile.compile_outcome
  val check_typed :
    ?purpose:Cabol_kernel.Script_context.purpose option ->
    ?filename:string ->
    ?output_file:string ->
    source:string ->
    Pascore.v2_program ->
    Cabol_backend.Diagnostic.t list
  val check_source :
    ?purpose:Cabol_kernel.Script_context.purpose option ->
    ?filename:string ->
    ?output_file:string ->
    string ->
    Cabol_backend.Diagnostic.t list
  val flagship : Pascore.v2_program -> (flagship, string) result
end

(** {1 Host IR} *)

module Ast : sig
  type expr =
    | Unit
    | Bool of bool
    | Int of int
    | Var of string
    | Context_redeemer of { context : string; projection : string }
    | Eq of expr * expr
    | Ne of expr * expr
    | Lt of expr * expr
    | Le of expr * expr
    | Add of expr * expr
    | Call of string * expr list
    | Not of expr
        (** Boolean prefix [not e]. *)
    | Cardano of cardano_predicate
        (** First-class [ctx.tx.SignedBy(name)] (and twins) as a boolean. *)
    | When_arm of {
        pat_tag : int;
        pat_binds : (string * int) list;
        pat_label : string;
      }

  and cardano_predicate =
    | Cardano_signed_by of string
    | Cardano_signer_count_at_least of int * string list
    | Cardano_validity_starts_at_or_after of int
    | Cardano_value_paid_to_at_least of string * int
    | Cardano_always_accept
    | Cardano_redeemer_message of string
    | Cardano_redeemer_sha256 of string
    | Cardano_authority of string * int
    | Cardano_mints_one
    | Cardano_authority_txid of {
        tx_id : string;
            (** The DECODED 32-byte TxId payload: the dotted
                [Context.Tx.AuthoritySpent("<64-hex>", i)] era-clause form
                decodes at parse under the PASC-P5-E010 exactly-64-hex law. *)
        index : int;
        filename : string;
        line : int;
        col_start : int;
        col_end : int;
            (** Half-open 1-based span of the quoted TxId literal. *)
      }
        (** R3 mint wave (residual-closure 2026-10-05): additive era-clause
            twin of [Cardano_authority] for the dotted mint-view spelling —
            same lowering slot, payload already ledger-decoded. *)
    | Cardano_signed_by_datum of string * int
        (** The required signer is field [snd] (0-based) of the spending
            datum, decoded as bytes, instead of a literal baked into the
            artifact. Declared via [params <name>: <Record>] plus
            [require Context.Tx.SignedBy(<name>.<PubKeyHash field>)]. *)
    | Cardano_validity_datum of string * int
        (** The validity lower bound is field [snd] (0-based) of the spending
            datum, decoded as an integer, instead of a literal. *)
    | Cardano_signed_by_datum_record of {
        field : string;
        index : int;
        record : string;
        filename : string;
        line : int;
        col_start : int;
        col_end : int;
      }
    | Cardano_validity_datum_record of {
        field : string;
        index : int;
        record : string;
        filename : string;
        line : int;
        col_start : int;
        col_end : int;
      }
    | Cardano_signed_by_redeemer
        (** The required signer is the bound redeemer
            ([redeemer <name>: bytes]), decoded at run time, instead of a
            literal baked into the artifact. *)
    | Cardano_validity_redeemer
        (** The validity lower bound is the bound redeemer
            ([redeemer <name>: int]), decoded at run time, instead of a
            literal. *)
    | Cardano_signed_by_name of string * int
        (** Narrowing surface: [require ctx.tx.SignedBy(<name>)] before the
            narrowing pass resolves [name] ([snd] = require line);
            rewritten to a [_datum] / [_redeemer] form or a located error
            before the program leaves the parser. *)
    | Cardano_signed_by_name_located of {
        name : string;
        start_p : Lexing.position;
        end_p : Lexing.position;
      }
        (** Located twin of {!Pascard.Ast.cardano_predicate.Cardano_signed_by_name}. *)
    | Cardano_validity_name of string * int
        (** Narrowing surface Validity twin of
            {!Pascard.Ast.cardano_predicate.Cardano_signed_by_name}. *)
    | Cardano_validity_name_located of {
        name : string;
        start_p : Lexing.position;
        end_p : Lexing.position;
      }
        (** Located twin of {!Pascard.Ast.cardano_predicate.Cardano_validity_name}. *)

  type stmt =
    | Accept
    | Reject of string
    | If of expr * stmt * stmt
    | Seq of stmt * stmt
    | Let of string * expr * stmt
    | Require of expr * string
    | Require_cardano of cardano_predicate
    | RequireLovelaceLeq of { need : int; have : int; message : string }
    | RequireValueLeq of {
        need_lovelace : int;
        have_lovelace : int;
        need_assets : (string * string * int) list;
        have_assets : (string * string * int) list;
        message : string;
      }
    | Call_stmt of string * expr list
    | Case of { scrut : expr; arms : (expr * stmt) list; default : stmt }
    | Narrow of {
          nw_subject : narrow_subject;
          nw_claim : narrow_claim;
          nw_body : stmt;
      }
        (** m8 narrowing [with <subject> as <claim> do <body>]: proves a
            constructor, opens its fields into scope bounded by the body.
            Narrowing [ctx.script] states the purpose; narrowing [datum]
            discharges the Maybe. *)

  and narrow_subject =
    | Narrow_path of { root : string; selector : string; line : int }
    | Narrow_path_located of {
        root : string;
        selector : string;
        start_p : Lexing.position;
        end_p : Lexing.position;
      }
    | Narrow_name of { name : string; line : int }
    | Narrow_name_located of {
        name : string;
        start_p : Lexing.position;
        end_p : Lexing.position;
      }

  and narrow_claim =
    | Claim_variant of string
    | Claim_name of string

  type redeemer_tag =
    | Unit
    | Int of int
    | Bool of bool
    | Opaque

  type target_version =
    | Cardano_uplc_v1
    | Cardano_uplc_v2
    | Cardano_uplc_v3

  type redeemer_element =
    | Redelem_bytes
    | Redelem_int

  type script_redeemer =
    | Redeemer_ignored
    | Redeemer_bound of { name : string; element : redeemer_element }

  type script_argument = {
    context_name : string;
    redeemer : script_redeemer;
    narrowed : bool;
        (** True iff this binding is the m8 narrowing surface, whose
            compile gates the program with [declare_purpose] of the
            narrowed variant. *)
  }

  type schema_decl = {
    schema_name : string;
    schema_version : int;
    fields : (string * string) list;
  }

  type type_decl =
    | Enum of { name : string; tags : string list }
    | Variant of { name : string; tags : string list }
    | Record of { name : string; fields : (string * string) list }
    | Subrange of {
        name : string;
        lower : Z.t;
        upper : Z.t;
        filename : string;
        line : int;
        col_start : int;
        col_end : int;
        lower_col_start : int;
        lower_col_end : int;
        upper_col_start : int;
        upper_col_end : int;
      }

  type fun_body =
    | Pure of expr
    | Block of stmt

  type fun_decl = {
    fun_name : string;
    fun_params : string list;
    fun_body : fun_body;
  }

  type program = {
    name : string;
    params : string list;
    body : stmt;
    purpose : Cabol_kernel.Script_context.purpose option;
    target : target_version option;
    spending_view : Cabol_kernel.Spending.spending_view option;
    redeemer : redeemer_tag option;
    script_argument : script_argument option;
    schema : schema_decl option;
    types : type_decl list;
    functions : fun_decl list;
  }
end

(** Convert surface [schema_decl] to [Cabol_kernel.Schema.t]. *)
val schema_to_kernel : Ast.schema_decl -> Cabol_kernel.Schema.t

(** Content fingerprint of program schema, if present. *)
val schema_fingerprint : Ast.program -> string option

(** Host fingerprint of a [Record] type decl (KERN-007a layout), if record. *)
val record_type_fingerprint : Ast.type_decl -> string option

(** Like [record_type_fingerprint], but resolves nominal field types through
    [types] (Subrange bounds fold into the fingerprint). Additive. *)
val record_type_fingerprint_in_program :
  types:Ast.type_decl list -> Ast.type_decl -> string option

(** Constructor/tag list for [Enum]/[Variant]; [None] for [Record]. *)
val type_tags : Ast.type_decl -> string list option

(** {1 Lowering} *)

module Lower : sig
  type cardano_plan =
    | Scalar of {
        signers : string list;
        deadline : int option;
        paid : (string * int) option;
      }
    | Threshold of { threshold : int; authorized : string list }
    | Always_accept
    | Redeemer of {
        message : string option;
        sha256 : string option;
        signers : string list;
      }
    | Minting of { authority : (string * int) option; mints_one : bool }
    | Datum_bound of {
        beneficiary : (string * int) option;
            (** (field name, 0-based datum index), decoded as bytes. *)
        deadline : (string * int) option;
            (** (field name, 0-based datum index), decoded as an integer. *)
      }
        (** The vesting operands are read from the V3 spending datum
            ([Constr 0 [B beneficiary; I deadline]]) at run time, so one
            compiled artifact serves every agreement. Datum-bound legs
            compose with each other only. *)
    | Script_record of {
        purpose : Cabol_kernel.Script_context.purpose;
        target : Ast.target_version;
        redeemer : Ast.script_redeemer;
        signer : bound_operand;
        validity : bound_operand;
        gated : bool;
      }
        (** The script-argument record surface and its m8 narrowing twin:
            the signer and validity operands are read from the script
            argument (datum projection or the bound redeemer), never
            written as literals. [gated] marks the narrowing surface,
            where the narrowed variant is the S-02 gate. *)

  and bound_operand =
    | Op_none
    | Op_datum of string * int
    | Op_datum_subrange of string * int * datum_subrange
    | Op_datum_record of {
        field : string;
        index : int;
        record_shape : datum_record_shape;
        subrange : datum_subrange option;
      }
    | Op_redeemer

  and datum_record_shape = {
    record_name : string;
    constr_tag : int;
    field_count : int;
  }

  and datum_subrange = {
    lower : Z.t;
    upper : Z.t;
    type_name : string;
    filename : string;
    line : int;
    lower_col_start : int;
    lower_col_end : int;
    upper_col_start : int;
    upper_col_end : int;
    use_filename : string;
    use_line : int;
    use_col_start : int;
    use_col_end : int;
    record_field_count : int;
  }

  type lowered_program =
    | Cps of Cabol_cps.Cps_ast.program
    | Cardano of cardano_plan

  val lower_program : Ast.program -> (lowered_program, string) result
  val to_cps : Ast.program -> (Cabol_cps.Cps_ast.program, string) result
end

(** {1 Host scalar interpreter (PASC-2)} *)

module Host_eval : sig
  type outcome =
    | Accept
    | Reject of string

  val eval_program : Ast.program -> (outcome, string) result
  val is_accept : (outcome, string) result -> bool
  val is_reject : (outcome, string) result -> bool
end

(** {1 Host schema codec reference (PASC-1 fixtures)}

    Encode/decode ordered schema field maps as Plutus product
    [Constr 0 […]] (KERN-007a order). Fixture/reference only. *)

module Host_codec : sig
  type field_value =
    | VInt of int
    | VBytes of string
    | VBool of bool

  type value_map = (string * field_value) list

  val encode :
    Ast.schema_decl -> value_map -> (Cabol_uplc.Uplc_ast.data, string) result

  val decode :
    Ast.schema_decl ->
    Cabol_uplc.Uplc_ast.data ->
    (value_map, string) result

  val roundtrip_ok : Ast.schema_decl -> value_map -> bool
  val equal_value : field_value -> field_value -> bool
  val equal_map : value_map -> value_map -> bool
  val to_int_bindings : value_map -> (string * int) list
  val inject_lets : value_map -> Ast.program -> Ast.program
  val inject_int_bindings : (string * int) list -> Ast.program -> Ast.program

  val project_field_int :
    Cabol_uplc.Uplc_ast.data -> index:int -> (int, string) result

  val project_int_bindings :
    Cabol_uplc.Uplc_ast.data ->
    (string * int) list ->
    ((string * int) list, string) result

  val inject_from_constr_fields :
    fields:(string * int) list ->
    Cabol_uplc.Uplc_ast.data ->
    Ast.program ->
    (Ast.program, string) result

  val inject_from_data :
    Ast.schema_decl ->
    Cabol_uplc.Uplc_ast.data ->
    Ast.program ->
    (Ast.program, string) result

  val encode_or_fail : Ast.schema_decl -> value_map -> Cabol_uplc.Uplc_ast.data
  val vesting_datum_schema : Ast.schema_decl

  val vesting_datum_values :
    beneficiary:string -> deadline_ms:int -> value_map

  val constr_int_payload : tag:int -> int list -> Cabol_uplc.Uplc_ast.data

  (** Nested Constr: [Constr outer_tag [inner; I …]]. *)
  val constr_nested :
    outer_tag:int ->
    inner:Cabol_uplc.Uplc_ast.data ->
    ?outer_tail:int list ->
    unit ->
    Cabol_uplc.Uplc_ast.data

  (** Nested Constr path project → int ([Data_project] walk). *)
  val project_path_int :
    Cabol_uplc.Uplc_ast.data -> path:int list -> (int, string) result

  val project_path_bindings :
    Cabol_uplc.Uplc_ast.data ->
    (string * int list) list ->
    ((string * int) list, string) result

  (** Nested Constr residual inject (path → Let). *)
  val inject_from_nested_paths :
    fields:(string * int list) list ->
    Cabol_uplc.Uplc_ast.data ->
    Ast.program ->
    (Ast.program, string) result
end

(** {1 Host bounded collections (PASC-4 reference)}

    Static max-len lists; host map/filter/fold; residual threshold program. *)

module Bound_coll : sig
  type t

  val make : name:string -> max_len:int -> int list -> (t, string) result
  val length : t -> int
  val items : t -> int list
  val max_len : t -> int
  val bound_name : t -> string
  val map : (int -> int) -> t -> (t, string) result
  val filter : (int -> bool) -> t -> (t, string) result
  val fold : (int -> int -> int) -> int -> t -> int
  val sum : t -> int
  val count_geq : threshold:int -> t -> int
  val threshold_met : min_weight:int -> need:int -> t -> bool
  val to_threshold_program : ?name:string -> need:int -> t -> Ast.program

  (** Max N for residual bulk-sum PAdd chains. *)
  val max_sum_residual_n : int

  (** Why HeadList residual fold is blocked; best path is PAdd unroll. *)
  val list_fold_unblock_note : string

  (** W13 / PASC-4: cost-formula note for the residual list-walk fold and
      fixed-N PAdd sum (linear in N; [uncosted-ledger-era] until a real
      Cardano era cost model is wired). *)
  val list_walk_cost_formula_note : string

  (** W14 / PASC-4: full bar statement for dossier bounded collections.
      Fixed-N unroll is the full bar; recursive/nullList-driven unbounded
      fold is out of bar (UPLC has no recursion; FE does not lower [PERFORM
      VARYING] to a fixed-N residual loop). BE-009 reduces [PNullList]. *)
  val bounded_collections_full_bar_note : string

  (** Fixed-length residual list sum + threshold ([PAdd] chain + [PLte]).
      Stronger than [to_threshold_program] (host scalar inject). Unrolled
      [PAdd], not list-walk ([HeadList]/[NullList]) — see
      [list_fold_unblock_note]. *)
  val to_sum_threshold_program :
    ?name:string ->
    ?reject_message:string ->
    threshold:int ->
    t ->
    Ast.program

  (** Residual list walk (mkNilData/iData/mkCons + head/tail/null/unIData). *)
  val to_list_walk_sum_cps :
    ?name:string ->
    ?reject_message:string ->
    threshold:int ->
    t ->
    Cabol_cps.Cps_ast.program

  val compile_list_walk_sum :
    ?config:Cabol_backend.Backend_config.t ->
    ?name:string ->
    threshold:int ->
    t ->
    Cabol_backend.Compile.compile_outcome

  (** [compile_list_walk_sum] with an explicit optimization request for this call. *)
  val compile_list_walk_sum_with :
    ?requested_optimization:Cabol_common.Optimization_level.t ->
    ?config:Cabol_backend.Backend_config.t ->
    ?name:string ->
    threshold:int ->
    t ->
    Cabol_backend.Compile.compile_outcome

  (** Tier-12 X6 / P1: recursive Z-combinator list-sum residual (NOT N≤8 unroll).

      Unlike the fixed-N unrolls above, this residual walks the list with a
      {e recursive} Z-combinator loop ([VBuiltin "fix"] + [PNullList]/
      [PHeadList]/[PTailList]/[PUnIData]/[PAdd]); the compiled UPLC is O(1) in
      list length, only CEK steps scale O(N). PasCard-stamped adaptation of the
      substrate X6 residual ([Cabol_backend.Residual_list_rec]); no
      [max_sum_residual_n] guard. Accepts iff [threshold ≤ sum items]. *)
  val to_recursive_sum_cps :
    ?name:string ->
    ?reject_message:string ->
    threshold:int ->
    t ->
    Cabol_cps.Cps_ast.program

  (** Compile {!to_recursive_sum_cps} stamped [language_id = "pascard"]
      (recursive Z-combinator; no N≤8 guard). *)
  val compile_recursive_sum :
    ?config:Cabol_backend.Backend_config.t ->
    ?name:string ->
    ?reject_message:string ->
    threshold:int ->
    t ->
    Cabol_backend.Compile.compile_outcome

  (** [compile_recursive_sum] with an explicit optimization request for this call. *)
  val compile_recursive_sum_with :
    ?requested_optimization:Cabol_common.Optimization_level.t ->
    ?config:Cabol_backend.Backend_config.t ->
    ?name:string ->
    ?reject_message:string ->
    threshold:int ->
    t ->
    Cabol_backend.Compile.compile_outcome
end

(** {1 Pretty-printer (PASC-0 formatter prototype)} *)

module Pretty : sig
  val of_program : Ast.program -> string

  val wirth_program : Ast.program -> (string, string) result
  (** Format the structurally round-trippable canonical Wirth subset. This
      currently covers program scaffolding, [params], [purpose], explicit
      Cardano predicates, [accept], and parser-safe [reject] messages. Scalar
      directives and control flow fail until native Pascal grammar exists. *)
end

(** {1 Smoke / compile helpers} *)

(** Minimal always-accept CPS program used by the smoke path. *)
val smoke_program : unit -> Cabol_cps.Cps_ast.program

(** Build a [Backend_input.t] (defaults: [No_fields], purpose
    [Some Script_context.Spending]).

    C01 step 1: spending-purpose metadata stamp. Pass [~purpose] to
    override (e.g. [None], or [Some Minting] for non-spending fixtures). *)
val make_input :
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  Cabol_cps.Cps_ast.program ->
  Cabol_backend.Backend_input.t

(** Host spending view stub via [Spending.of_purpose Spending]
    ([is_stub = true]). For docs/tests; not yet attached to CPS. *)
val default_spending_view : unit -> Cabol_kernel.Spending.spending_view

(** Attach [Some (default_spending_view ())] on [prog.spending_view].
    Does not change [purpose] or body; not used by [compile_program]
    CPS lower yet. *)
val with_default_spending_view : Ast.program -> Ast.program

(** Read [prog.spending_view] (metadata accessor). *)
val program_spending_view :
  Ast.program -> Cabol_kernel.Spending.spending_view option

(** Attach [Some tag] on [prog.redeemer] (metadata only; not in CPS). *)
val with_redeemer : Ast.redeemer_tag -> Ast.program -> Ast.program

(** Read [prog.redeemer] (metadata accessor). *)
val program_redeemer : Ast.program -> Ast.redeemer_tag option



(** Compile the C00 smoke program via [Compile.compile_from_cps].

    Success means [artifacts = Some _] and no [Error] diagnostics
    (warnings are allowed). *)
val compile_smoke :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_smoke] with an explicit optimization request for this call. *)
val compile_smoke_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome














(** Resolve purpose stamp (DEF-H-07, source-wins like the v2 routes): a
    program that declares a purpose keeps it; [~purpose] applies only when
    the program declares none. Omitting [~purpose] on a purpose-less
    program yields [Some Spending]; an explicit [~purpose:None] yields
    [None]. *)
val effective_purpose :
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  Ast.program ->
  Cabol_kernel.Script_context.purpose option

(** Compile a host [Ast.program] (lower → [compile_from_cps]).

    Lower failure yields [artifacts = None] + [PC-LOWER] Error diagnostic.
    [Reject] lowers to [TError] and still compiles to UPLC (artifacts Some).

    Purpose: [~purpose] override if given; else program field defaulting
    to [Spending]. *)
val compile_program :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  Ast.program ->
  Cabol_backend.Compile.compile_outcome

(** [compile_program] with an explicit optimization request for this call. *)
val compile_program_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  Ast.program ->
  Cabol_backend.Compile.compile_outcome

(** Like [compile_program], but threads source path / text for residual
    source-map sites (OX-E10 script-record). Additive. Pre-review public
    signature — [plutus] span falls back to line 1. *)
val compile_program_with_source :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  filename:string ->
  ?output_file:string ->
  source:string ->
  Ast.program ->
  Cabol_backend.Compile.compile_outcome

(** [compile_program_with_source] with an explicit optimization request for this call. *)
val compile_program_with_source_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  filename:string ->
  ?output_file:string ->
  source:string ->
  Ast.program ->
  Cabol_backend.Compile.compile_outcome

(** Additive located seam: same as [compile_program_with_source] but takes
    the parsed [plutus] primary from a detailed Menhir parse. *)
val compile_program_with_source_located :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  filename:string ->
  ?output_file:string ->
  source:string ->
  plutus_primary:Cabol_backend.Diagnostic.loc ->
  Ast.program ->
  Cabol_backend.Compile.compile_outcome

(** [compile_program_with_source_located] with an explicit optimization request for this call. *)
val compile_program_with_source_located_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  filename:string ->
  ?output_file:string ->
  source:string ->
  plutus_primary:Cabol_backend.Diagnostic.loc ->
  Ast.program ->
  Cabol_backend.Compile.compile_outcome

(** Scan [{$LEDGERCHECKS OFF}], [{$FAULTGUARDS OFF}] and
    [{$PURPOSECHECKS OFF}]. The string is a refusal when a route other
    than the locked surface still has a class off. *)
val resolve_check_policy :
  filename:string ->
  string ->
  Cabol_common.Check_policy.cli ->
  ( Cabol_common.Check_policy.t * string option,
    Cabol_backend.Diagnostic.t )
  result

(** Parse source then compile through the singular Menhir v2 product route.

    [params_sidecar] (PAS-26 / SUB-PARAM-1) is the deployment sidecar as
    [(path, text)]: the values are bound against the script parameters the
    program declares on its params line (locked surface) and ride
    [Backend_config.script_params] into the R4-P0 seam, which emits the
    applied instance — the only deployable artifact. With no sidecar a
    program that declares parameters compiles as the curried audit form and
    the outcome carries the [BE-PARAM-AUDIT] warning. A sidecar entry for a
    program that declares no parameters is a [BE-PARAM-ARITY] refusal.
    Sidecar diagnostics ([BE-PARAM-*]) are located in the sidecar file. *)
val compile_source :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?params_sidecar:string * string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** [compile_source] with an explicit optimization request for this call. *)
val compile_source_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?params_sidecar:string * string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** Static admission + Typing + lowering check — no backend compile and no
    artifacts. Additive. *)
val check_source :
  ?filename:string -> string -> Cabol_backend.Diagnostic.t list

val check_file : string -> Cabol_backend.Diagnostic.t list

(** Parse [path] then compile through the singular Menhir v2 product route.

    I/O or parse failure → [artifacts = None] + one located v2 Error.
    [params_sidecar] (PAS-26 / SUB-PARAM-1) threads the deployment sidecar
    as [(path, text)] — see [compile_source]. *)
val compile_file :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?output_file:string ->
  ?params_sidecar:string * string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** [compile_file] with an explicit optimization request for this call. *)
val compile_file_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?output_file:string ->
  ?params_sidecar:string * string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  string ->
  Cabol_backend.Compile.compile_outcome






(** The [Backend_input.t] that [compile_program] feeds to
    [Compile.compile_from_cps]: [Lower.to_cps] then [make_input] stamped
    with [effective_purpose]. Lower failure → [Error msg]. Use to assert
    the purpose stamp reaches the backend input on non-Spending fixtures
    (the real compile path, not just the parsed program field). *)
val program_backend_input :
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  Ast.program ->
  (Cabol_backend.Backend_input.t, string) result

(** Inject [Sc_fixture] flat int params + purpose/view/redeemer metadata. *)
val with_sc_fixture :
  Cabol_kernel.Sc_fixture.t -> Ast.program -> Ast.program

(** {1 W5-016: fixture-residual warning (PASC-FIXTURE-RESIDUAL)} *)

(** Stable diagnostic code for the fixture-residual Warning emitted by the
    [with_sc_fixture] / [eval_with_sc_fixture*] paths. *)
val fixture_residual_warning_code : string

(** [true] iff [diags] carries the fixture-residual Warning. Queryable after
    [eval_with_sc_fixture] / [eval_with_sc_fixture_data]. *)
val has_fixture_residual_warning :
  Cabol_backend.Diagnostic.t list -> bool

(** Project residual ints from a ScriptContext [Data] blob via
    [Data_project] (redeemer; spending own_ref + deadline). *)
val project_sc_data_int_bindings :
  Cabol_uplc.Uplc_ast.data -> ((string * int) list, string) result


(** C01 vesting-shaped program bound to fixture scalar names. *)
val c01_from_sc_fixture : Cabol_kernel.Sc_fixture.t -> Ast.program

(** Compile fixture-injected program and BE-009-eval (Unit dummy entry).
    Emits the stable [PASC-FIXTURE-RESIDUAL] Warning (W5-016) on the
    outcome's diagnostics — [with_sc_fixture] injects flat host int
    bindings, not pure surface SC Data residual alone. *)
val eval_with_sc_fixture :
  Cabol_kernel.Sc_fixture.t ->
  Ast.program ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t










(** W9 / NR-SC-DATA-CEK: combined residual that projects **all three** axes —
    redeemer, vesting deadline, and lovelace_have (TxInfo fee field) — and
    accepts iff [redeemer == 0] **and** [deadline_lower_bound < deadline]
    **and** [lovelace_need ≤ have]. Each axis re-projects from [ctx] with
    disjoint continuation names (short-circuit conjunction over the BE-009
    CEK fragment). Same compiled residual, four SC Data blobs (accept /
    reject redeemer / reject deadline / reject lovelace) → opposite outcomes
    is the four-way anti-theater bar for combined field-dependent CEK. *)
val residual_project_three_axes_cps :
  ?name:string ->
  ?deadline_lower_bound:int ->
  ?lovelace_need:int ->
  unit ->
  Cabol_cps.Cps_ast.program

val compile_residual_project_three_axes :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_residual_project_three_axes] with an explicit optimization request for this call. *)
val compile_residual_project_three_axes_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

val eval_residual_project_three_axes :
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** W11 / NR-SC-DATA-CEK (product rung): surface C01 that evaluates via the
    **residual three-axis** path on ScriptContext [Data]
    ([redeemer == 0 ∧ deadline_lower_bound < deadline ∧ lovelace_need ≤ have])
    rather than the flat [Host_eval] scalar inject. Compiles the same residual
    as {!eval_residual_project_three_axes} and evaluates it against the
    fixture's SC [Data] blob via
    {!Eval_reference.evaluate_validator_with_data}. The four-way accept /
    reject-redeemer / reject-deadline / reject-lovelace anti-theater bar holds.

    This is the **residual product path** (C01 requirements lowered directly
    to residual CEK primops on SC Data); the full lower-from-surface
    multi-require lowering is still partial. *)
val eval_c01_residual_sc_data :
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t




(** {1 W14 / PASC-2: multi-path residual on projected Constr tag} *)


(** {1 W14 / PASC-4: nullList termination residual} *)


(** {1 Tier-12 / DEF-007: product-hard public recursive sum path} *)

(** Tier-12 / DEF-007 product-hard P1: compile a recursive Z-combinator list-sum
    residual through the {e public} PasCard facade (not [Bound_coll] internals).

    This is the first-class product surface for the recursive P1 path: callers
    pass a raw [items] list and a [threshold], and get back a stamped
    ([language_id = "pascard"]) compiled validator whose residual folds the list
    with a recursive Z-combinator loop ([VBuiltin "fix"] + [PNullList]/
    [PHeadList]/[PTailList]/[PUnIData]/[PAdd]), then accepts iff
    [threshold ≤ sum items]. The compiled UPLC is O(1) in list length; only the
    CEK step count scales O(N).

    Unlike the fixed-N unrolled teaching paths
    ({!Bound_coll.to_sum_threshold_program} / {!Bound_coll.to_list_walk_sum_cps}),
    the recursive residual has no N≤8 cap — it is the product bulk residual for
    N>8; the unrolled N≤8 teaching paths remain. The internal [max_len] is sized
    to the items length (at least 1) so any list is admissible.

    Honest residual cap: this path lowers the recursive Z-combinator fold
    residual (substrate X6 shape), {e not} the full surface [PERFORM VARYING]
    parse → recursive-residual lowering. The FE does not yet lower surface
    [PERFORM VARYING] / [FOR EACH] to this recursive residual — see
    {!Bound_coll.bounded_collections_full_bar_note}. *)
val compile_surface_recursive_sum :
  ?name:string ->
  ?reject_message:string ->
  threshold:int ->
  items:int list ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Tier-12 / DEF-007 product-hard P1: compile + BE-009 evaluate the public
    recursive sum residual via {!compile_surface_recursive_sum} (no
    [Bound_coll] internals). Accepts iff [threshold ≤ sum items]; otherwise the
    [Eval_reference.t] is [Failure]. Assert on the returned reference (not a
    hardcoded constant) for anti-theater: accept vs reject thresholds on the
    same residual yield opposite outcomes. *)
val eval_surface_recursive_sum :
  ?reject_message:string ->
  threshold:int ->
  items:int list ->
  unit ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** {1 PASC-5 artifacts (cost report + blueprint)} *)

val pluc_costs : string -> (int * int) option

(** Compact JSON cost report from a compile outcome.

    Reports UPLC / source-map **character lengths** and build fingerprint.
    When [pluc] is on PATH, also appends ledger-era execution units as
    [{"cpu":N,"mem":M,"unit":"pluc-exunits"}] (measured by
    [pluc --costs-stdout]); when pluc is absent or the program fails to
    evaluate, the report stays honest with
    [{"unit":"text-chars-not-ledger"}] and the character counts (no fake
    budget). Always returns a JSON object; [ok] is [false] when
    [artifacts = None]. *)
val cost_report_json : Cabol_backend.Compile.compile_outcome -> string

(** CIP-57-shaped blueprint JSON for a successful compile.

    Monorepo [Cabol_common.Cip57] targets CABOL surface AST (identification /
    LINKAGE); PasCard emits a native minimal stub instead. [None] when
    compile produced no artifacts. [compiledCode] is the real double-CBOR
    hex via [pluc] flat-encode when pluc is present; [pascardStub] is
    [false] then. Without pluc, [compiledCode] is empty and
    [pascardStub] is [true]. The {Js {blueprint_json}} name below aliases
    this function for callers that want the non-stub spelling once pluc is
    wired. *)
val blueprint_stub_json :
  title:string -> Cabol_backend.Compile.compile_outcome -> string option

(** Alias for [blueprint_stub_json]. Same implementation; the stub flag
    ([pascardStub]) is [false] when [pluc] produces a real [compiledCode]. *)
val blueprint_json :
  title:string -> Cabol_backend.Compile.compile_outcome -> string option
