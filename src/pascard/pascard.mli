(** PasCard frontend package — product track (Wave 4 Gate 3 / C01).

    Vertical path: line-oriented surface (optional) / host AST →
    [Lower.to_cps] ([Cps_builder], no [TSelect]) → [Compile.compile_from_cps]
    under [No_fields]. Also keeps the C00 [compile_smoke] fixture.
    No field selection. *)

(** Language id stamped into [Backend_input] / [Backend_config]. *)
val language_id : string

(** Frontend version string for this skeleton. *)
val language_version : string

type surface_version = V1 | V2

module Canonical_v2 : sig
  type flagship = Fc01 | Fc03
  type parsed = {
    surface : Surface_ast.v2_program;
    typed : Pascore.v2_program;
  }
  val parse :
    ?filename:string -> string -> (parsed, Surface_bridge.error) result
  val pretty : Surface_ast.v2_program -> string
  val compile_typed :
    ?config:Cabol_backend.Backend_config.t ->
    ?purpose:Cabol_kernel.Script_context.purpose option ->
    ?filename:string -> ?output_file:string -> source:string ->
    Pascore.v2_program -> Cabol_backend.Compile.compile_outcome
  val compile_source :
    ?config:Cabol_backend.Backend_config.t ->
    ?purpose:Cabol_kernel.Script_context.purpose option ->
    ?filename:string -> ?output_file:string -> string ->
    Cabol_backend.Compile.compile_outcome
  val compile_file :
    ?config:Cabol_backend.Backend_config.t ->
    ?purpose:Cabol_kernel.Script_context.purpose option ->
    ?output_file:string -> string ->
    Cabol_backend.Compile.compile_outcome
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
    | Cardano_signed_by_datum of string * int
        (** The required signer is field [snd] (0-based) of the spending
            datum, decoded as bytes, instead of a literal baked into the
            artifact. Declared via [params <name>: <Record>] plus
            [require Context.Tx.SignedBy(<name>.<PubKeyHash field>)]. *)
    | Cardano_validity_datum of string * int
        (** The validity lower bound is field [snd] (0-based) of the spending
            datum, decoded as an integer, instead of a literal. *)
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
            narrowing pass resolves [name] ([snd] = the require's line);
            rewritten to a [_datum] / [_redeemer] form or a located error
            before the program leaves the parser. *)
    | Cardano_validity_name of string * int
        (** Narrowing surface Validity twin of
            {!Pascard.Ast.cardano_predicate.Cardano_signed_by_name}. *)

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
    | Narrow_name of { name : string; line : int }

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

(** Constructor/tag list for [Enum]/[Variant]; [None] for [Record]. *)
val type_tags : Ast.type_decl -> string list option

(** {1 Definite assignment (PASC-2)} *)

module Assign : sig
  (** Check [body] (typically post-inject) against program params/functions. *)
  val check_program : Ast.program -> Ast.stmt -> (unit, string) result
end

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
    | Op_redeemer

  type lowered_program =
    | Cps of Cabol_cps.Cps_ast.program
    | Cardano of cardano_plan

  val lower_program : Ast.program -> (lowered_program, string) result
  val to_cps : Ast.program -> (Cabol_cps.Cps_ast.program, string) result
end

(** {1 Script-argument record residual (the script argument as a record)} *)

module Script_record : sig
  (** Compile the [Lower.Script_record] plan — the V3 script argument bound
      as a named [ScriptContext] record, its datum reached by projection
      (m7) or by narrowing (m8), the redeemer bound by declaration or by
      narrowing [ctx.redeemer], and the declared [plutus …] target
      threaded into [Backend_config.target] (a V1/V2 declaration surfaces
      [BE-E011] from [compile_from_cps]) through
      [Cabol_backend.Residual_sc_fragment]. Composition keeps the outermost
      declared purpose: on the narrowing surface the [declare_purpose] wrap
      is outermost, so the narrowed variant is the program's purpose. *)

  val compile :
    purpose:Cabol_kernel.Script_context.purpose ->
    target:Ast.target_version ->
    redeemer:Ast.script_redeemer ->
    gated:bool ->
    signer:Lower.bound_operand ->
    validity:Lower.bound_operand ->
    unit ->
    Cabol_backend.Compile.compile_outcome
end

(** {1 Datum-bound residual (one artifact, many agreements)} *)

module Datum_bound : sig
  (** Compile the [Lower.Datum_bound] plan — beneficiary PubKeyHash and
      deadline PosixTime read from the V3 spending datum at run time —
      through [Cabol_backend.Residual_sc_fragment.with_datum_field] /
      [signer_present_bound] / [validity_starts_at_or_after_bound]. The
      route carries the S-02 Spending purpose gate, so a Minting context
      fails closed. *)

  val compile :
    beneficiary:(string * int) option ->
    deadline:(string * int) option ->
    unit ->
    Cabol_backend.Compile.compile_outcome
end

(** {1 Line-oriented surface (C01 step 5+)} *)

module Parse : sig
  val of_string : string -> (Ast.program, string) result
  val of_file : string -> (Ast.program, string) result
  val menhir_of_string : string -> (Ast.program, string) result

  (** First "line N" location embedded in a parse-error message, if any.
      Used to decide which parser (grammar vs residual scanner) best
      matches a failure and should own the reported diagnostic. *)
  val line_number_from_loc : string -> int option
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

(** Attach a filled (non-stub) [Spending.make] view for [tx_id] × [index].

    Lower injects [own_ref_index] / [spending_is_stub] lets (C01 post-surface
    host bridge; no Plutus Data decode). *)
val with_spending_view_index :
  tx_id:string -> index:int -> Ast.program -> Ast.program

(** Redeemer [Int tag] + [Require (Eq (Var "redeemer_tag", Int tag))].
    Residual [PEq] after metadata inject. *)
val require_redeemer_tag_ast :
  ?name:string ->
  ?params:string list ->
  tag:int ->
  unit ->
  Ast.program

(** Filled spending view + [Require (Eq (Var "own_ref_index", Int index))]. *)
val require_own_ref_index_ast :
  ?name:string ->
  ?params:string list ->
  tx_id:string ->
  index:int ->
  unit ->
  Ast.program

(** Default-ish [Backend_config.t] for PasCard smoke runs. *)
val default_config : unit -> Cabol_backend.Backend_config.t

(** Compile the C00 smoke program via [Compile.compile_from_cps].

    Success means [artifacts = Some _] and no [Error] diagnostics
    (warnings are allowed). *)
val compile_smoke :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Host-AST fixture: always [Accept].

    When [params] includes ["ctx"] (the default), lower rewrites bare
    [Accept] to [Let ("_", Var "ctx", Accept)] so the param is mentioned
    at CPS. *)
val always_accept_ast :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  unit ->
  Ast.program

(** Host-AST fixture: always [Reject message]. *)
val always_reject_ast :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?message:string ->
  unit ->
  Ast.program

(** Host-AST fixture: [If (Bool true, Accept, Reject _)]. *)
val if_true_accept_ast :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  unit ->
  Ast.program

(** [Seq (Require (Bool true, _), Accept)]. *)
val require_true_then_accept :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  unit ->
  Ast.program

(** [Seq (Require (Bool false, message), Accept)] — lowers to reject path. *)
val require_false_rejects :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?message:string ->
  unit ->
  Ast.program

(** Host lovelace check [need=5 ≤ have=10] then [Accept]. *)
val lovelace_leq_ok :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  unit ->
  Ast.program

(** Host lovelace check [need=10 ≤ have=5] fails → [Reject message]. *)
val lovelace_leq_fail :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?message:string ->
  unit ->
  Ast.program

(** [Seq (Require (Eq (Int 1, Int 1), "ne"), Accept)] — host-folds true. *)
val require_eq_ok :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  unit ->
  Ast.program

(** [Seq (Require (Eq (Int 1, Int 2), message), Accept)] — host-folds false. *)
val require_eq_fail :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?message:string ->
  unit ->
  Ast.program

(** [Seq (Require (Lt (Int 1, Int 2), "bad"), Accept)] — host-folds true. *)
val require_lt_ok :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  unit ->
  Ast.program

(** Multi-asset [RequireValueLeq] success (need ≤ have for lovelace + token). *)
val value_leq_ok :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  unit ->
  Ast.program

(** Multi-asset [RequireValueLeq] fail (token need > have). *)
val value_leq_fail :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?message:string ->
  unit ->
  Ast.program

(** C01 step 4: [Let ("x", Var "ctx", Accept)] with [params=["ctx"]]. *)
val param_ctx_mentioned_ast :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  unit ->
  Ast.program

(** Resolve purpose stamp: explicit [~purpose] wins; else
    [Some (Option.value prog.purpose ~default:Spending)]. *)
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

(** Parse line-oriented source then [compile_program].

    Parse failure → [artifacts = None] + [PC-PARSE] Error diagnostic. *)
val compile_source :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?surface_version:surface_version ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** Parse [path] then [compile_program].

    I/O or parse failure → [artifacts = None] + [PC-PARSE] Error. *)
val compile_file :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?surface_version:surface_version ->
  ?output_file:string ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** [Let ("x", Int n, Seq (Require (Eq (Var "x", Int n), _), Accept))] —
    residual [Eq] → CPS [PEq] (not host-fold). *)
val require_eq_var_ok :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?n:int ->
  unit ->
  Ast.program

(** M3 vertical C01-shaped vesting/refund showcase: redeemer-tag residual
    [PEq] + host-folded deadline ([Lt]) + host-folded lovelace sufficiency,
    then [Accept]. [redeemer = Some Unit] so [Lower.inject_host_metadata]
    emits the [Let redeemer_tag = 0] binding the body compares against.
    Compiles green under [No_fields]. *)
val vesting_refund_ast :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  unit ->
  Ast.program

(** M3 vertical non-Spending purpose showcase (C06-shaped minting policy).
    Same require-chain shape as [vesting_refund_ast] but stamped
    [purpose = Some Minting] — exercises a non-Spending fixture that
    still compiles green under [No_fields]. *)
val minting_policy_c06_ast :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  unit ->
  Ast.program

(** C02 residual multi-sig: [Let n_signers] + [Require (Le threshold Var)]
    → CPS [PLte]. Not ScriptContext signer-list decode. *)
val multi_sig_threshold_c02_ast :
  ?name:string ->
  ?params:string list ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  threshold:int ->
  present:int ->
  unit ->
  Ast.program

(** C03 schema fingerprint host-fold + residual purpose_tag [PEq]. *)
val schema_purpose_lock_c03_ast :
  ?name:string -> ?params:string list -> unit -> Ast.program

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

(** Human-readable fixture-residual warning message (mentions [with_sc_fixture]
    and fixture-residual mode). *)
val fixture_residual_warning_message : string

(** The stable [PASC-FIXTURE-RESIDUAL] Warning diagnostic. *)
val fixture_residual_warning : Cabol_backend.Diagnostic.t

(** [true] iff [diags] carries the fixture-residual Warning. Queryable after
    [eval_with_sc_fixture] / [eval_with_sc_fixture_data]. *)
val has_fixture_residual_warning :
  Cabol_backend.Diagnostic.t list -> bool

(** Project residual ints from a ScriptContext [Data] blob via
    [Data_project] (redeemer; spending own_ref + deadline). *)
val project_sc_data_int_bindings :
  Cabol_uplc.Uplc_ast.data -> ((string * int) list, string) result

(** Inject Lets from [to_script_context_data] via [Data_project] (PASC-3).
    Lovelace fields are not in the minimal SC skeleton — use
    [with_sc_fixture] for those. *)
val with_sc_data_project :
  Cabol_kernel.Sc_fixture.t -> Ast.program -> (Ast.program, string) result

(** C01 residual using only SC-Data-projectable fields (redeemer+deadline). *)
val c01_sc_data_only_ast : ?name:string -> unit -> Ast.program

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

(** Compile fixture-injected program and BE-009-eval with Sc_fixture
    ScriptContext [Data] blob ([evaluate_validator_with_data]). Emits the
    stable [PASC-FIXTURE-RESIDUAL] Warning (W5-016). *)
val eval_with_sc_fixture_data :
  Cabol_kernel.Sc_fixture.t ->
  Ast.program ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** SC Data_project inject + compile + [evaluate_validator_with_data].
    Returns [(outcome, eval, inject_result)]. *)
val eval_with_sc_data_project :
  Cabol_kernel.Sc_fixture.t ->
  Ast.program ->
  Cabol_backend.Compile.compile_outcome
  * Cabol_backend.Eval_reference.t
  * (Ast.program, string) result

(** Residual CPS that [UnConstrData]s the [ctx] parameter (uses SC Data arg). *)
val residual_use_sc_data_cps :
  ?name:string -> unit -> Cabol_cps.Cps_ast.program

val compile_residual_use_sc_data :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

val eval_residual_use_sc_data :
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** W6 / NR-SC-DATA-CEK: residual that projects the redeemer integer from a
    ScriptContext Data blob and accepts iff it is [0]. Walks
    [UnConstrData]→[SndPair]→[TailList]→[HeadList]→[UnIData]→[PEq]→[TIf],
    using only BE-009 CEK primops. Same residual, two SC Data blobs with
    different redeemer fields → opposite outcomes (anti-theater for
    field-dependent CEK). *)
val residual_project_redeemer_cps :
  ?name:string -> unit -> Cabol_cps.Cps_ast.program

val compile_residual_project_redeemer :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

val eval_residual_project_redeemer :
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** W7 / NR-SC-DATA-CEK: residual that projects the vesting deadline integer
    from a ScriptContext Data blob (Spending) and accepts iff a teaching
    lower-bound (default [500]) is strictly less than the deadline. Walks
    [UnConstrData]→[SndPair]→[TailList]→[HeadList] past redeemer into
    [scriptInfo], then descends Spending [Constr 1] → Maybe Just →
    [VestingDatum] to reach the deadline integer, and compares with [PLt]
    ([lessThanInteger], in the BE-009 CEK fragment). All tags/indices come
    from [Cabol_kernel.Plutus]/[Sc_fixture]; the deadline field is
    [VestingDatum]'s second field. Same residual, two SC Data blobs with
    different deadline fields (accept 1000 / reject 400) → opposite outcomes
    (anti-theater for field-dependent CEK). *)
val residual_project_deadline_cps :
  ?name:string -> ?lower_bound:int -> unit -> Cabol_cps.Cps_ast.program

val compile_residual_project_deadline :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

val eval_residual_project_deadline :
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** W8 / NR-SC-DATA-CEK: combined residual that projects **both** the
    redeemer integer and the vesting deadline integer from one
    ScriptContext Data blob and accepts iff
    [redeemer == 0] **and** [teaching lower-bound 500 < deadline].

    The redeemer walk gates the deadline descent as a short-circuit
    conjunction over the BE-009 CEK fragment (the deadline chain re-projects
    from [ctx] using its own disjoint continuation names). Same compiled
    residual, three SC Data blobs (accept / reject redeemer / reject
    deadline) → opposite outcomes is the three-way anti-theater bar for
    field-dependent CEK. *)
val residual_project_redeemer_and_deadline_cps :
  ?name:string -> ?lower_bound:int -> unit -> Cabol_cps.Cps_ast.program

val compile_residual_project_redeemer_and_deadline :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

val eval_residual_project_redeemer_and_deadline :
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** W9 / NR-SC-DATA-CEK: residual that projects the **lovelace_have** integer
    from the TxInfo [fee] field (teaching convention: fee = [I lovelace_have],
    not a real chain fee) and accepts iff [need ≤ have] via [PLte].

    Walk descends depth-3 into the TxInfo field list to reach the fee field.
    Same residual, two SC Data blobs (accept have=10 / reject have=3) →
    opposite outcomes is the anti-theater bar for field-dependent CEK. *)
val residual_project_lovelace_cps :
  ?name:string -> ?need:int -> unit -> Cabol_cps.Cps_ast.program

val compile_residual_project_lovelace :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

val eval_residual_project_lovelace :
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** Tier-12 / W1 / X2: residual that projects the **lovelace of the first TxInfo
    output** from the outputs list (field 2 of TxInfo), rather than the legacy
    fee field (field 3) that {!residual_project_lovelace_cps} walks. Consumes
    the X2 shared [Sc_fixture] materialization (TxInfo field 2 = [DataList] of
    teaching TxOut carrying [lovelace_have]). Accepts iff [need ≤ have] via
    [PLte].

    With BE-009 residual CEK reducing [UnListData]/[ListData], evaluating the
    compiled residual yields full anti-theater: accept (have=10, need=5) → unit;
    reject lovelace (have=3, need=5) → Failure. The residual also compiles
    green; the X2 host projector
    [Sc_fixture.project_output_lovelaces_from_ctx] agrees with fixture lovelace
    on both blobs as dual evidence. *)
val residual_project_output_lovelace_cps :
  ?name:string -> ?need:int -> unit -> Cabol_cps.Cps_ast.program

val compile_residual_project_output_lovelace :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

val eval_residual_project_output_lovelace :
  Cabol_kernel.Sc_fixture.t ->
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

(** W12 / NR-SC-DATA-CEK (product rung, C06 minting): residual that projects
    the minting-policy axes the BE-009 CEK fragment can honestly decode — the
    redeemer integer and the lovelace_have integer (TxInfo fee field) — from a
    Minting-shaped ScriptContext [Data] blob and accepts iff
    [redeemer == 0] **and** [lovelace_need ≤ have].

    The minting ScriptContext shares the [Constr 0 [txInfo; redeemer;
    scriptInfo]] skeleton with Spending; the redeemer and TxInfo-fee axes live
    in the shared prefix, so the BE-009 CEK primop walks decode them without
    descending into the purpose-specific [scriptInfo]. The currency-symbol
    field (a Plutus [ByteString]) is **not** decoded — BE-009 CEK lacks
    [UnBData] / [equalsByteString] — so this residual gates on the two integer
    axes only. Stamped [purpose = Some Minting]. Same compiled residual, three
    SC Data blobs (accept / reject redeemer / reject lovelace) → opposite
    outcomes is the anti-theater bar for field-dependent CEK on C06. *)
val residual_project_mint_axes_cps :
  ?name:string ->
  ?lovelace_need:int ->
  unit ->
  Cabol_cps.Cps_ast.program

val compile_residual_project_mint_axes :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

val eval_residual_project_mint_axes :
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** W12 / NR-SC-DATA-CEK (product rung, C06 minting): surface C06 that
    evaluates via the **residual mint-axes** path on a Minting-shaped
    ScriptContext [Data] blob rather than the flat [Host_eval] scalar inject.
    Compiles the same residual as {!eval_residual_project_mint_axes} (stamped
    [purpose = Minting]) and evaluates it against the fixture's SC [Data] blob
    via {!Eval_reference.evaluate_validator_with_data}. The three-way accept /
    reject-redeemer / reject-lovelace anti-theater bar holds. Currency-symbol
    axis not decoded (BE-009 CEK lacks ByteString equality). *)
val eval_c06_residual_sc_data :
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** W10 / NR-CONSTR-CEK: residual that takes a bare product [Data] argument
    shaped [Constr 0 [ B beneficiary; I deadline ]] (e.g.
    [Sc_fixture.data_vesting_datum]) and projects field 1 (the deadline
    integer) directly, accepting iff a teaching lower-bound (default [500])
    is strictly less than the deadline.

    Unlike the W6–W9 residuals the program parameter is the product [Data]
    itself, not a full ScriptContext blob — the shallowest possible field
    projection over the BE-009 CEK fragment
    ([UnConstrData]→[SndPair]→[TailList]→[HeadList]→[UnIData]→[PLt]→[TIf]).
    Same compiled residual, two product Data blobs with different deadline
    fields (accept 1000 / reject 400) → opposite outcomes (anti-theater for
    field-dependent CEK at the Constr-product rung). *)
val residual_project_constr_field_cps :
  ?name:string -> ?lower_bound:int -> unit -> Cabol_cps.Cps_ast.program

val compile_residual_project_constr_field :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Apply the W10 Constr-field residual to a bare product [Data] blob
    ([datum] is the program's sole argument). *)
val eval_residual_project_constr_field :
  Cabol_uplc.Uplc_ast.data ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** W13 / PASC-1: residual [when Claim(amount)]-style Constr field bind.

    The residual counterpart to the host-only [Host_codec.inject_from_constr_fields]
    path: takes a Claim-payload [Data] blob of shape [Constr 0 [I amount]] and
    projects field 0 (amount) **in CEK** via BE-009 Data primops, accepting iff
    [amount ≤ max_amount] (default [100]). Shallowest field projection over
    [UnConstrData]→[SndPair]→[HeadList]→[UnIData]→[PLte]→[TIf]. Same compiled
    residual, two payload blobs (amount 50 accept / 200 reject) → opposite
    outcomes (anti-theater for field-dependent CEK at the variant-payload rung). *)
val residual_project_claim_amount_cps :
  ?name:string -> ?max_amount:int -> unit -> Cabol_cps.Cps_ast.program

val compile_residual_project_claim_amount :
  ?config:Cabol_backend.Backend_config.t ->
  ?max_amount:int ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Apply the W13 Claim-amount residual to a variant-payload [Data] blob
    ([claim] is the program's sole argument). *)
val eval_residual_project_claim_amount :
  Cabol_uplc.Uplc_ast.data ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** {1 W15 / PASC-1: real surface when-bind residual path} *)

(** W15 / PASC-1: surface source for the [when Claim(amount)] residual shape.

    The [max_amount] is baked into the source so a different max yields a
    different compiled residual (anti-theater). Parsed + lowered by
    [compile_surface_claim_when]. *)
val surface_claim_when_source : ?max_amount:int -> unit -> string

(** W15 / PASC-1: compile the real surface [when Claim(amount)] residual.

    Parses the surface source (built from [max_amount]) and lowers it through
    the product [Lower] path — no hand-built residual. The residual
    [UnConstrData]s the [claim] Constr, reads the tag, and on Claim projects
    field 0 amount then [PLte amount max] under [TIf]. *)
val compile_surface_claim_when :
  ?max_amount:int -> unit -> Cabol_backend.Compile.compile_outcome

(** W15 / PASC-1: evaluate the real surface [when Claim(amount)] residual on a
    product [Data] blob ([claim] is the program's sole argument). Accepts iff
    the blob is a Claim (tag 0) whose field-0 amount is ≤ [max_amount]
    (default [100]); rejects otherwise. [surface_source] overrides the
    default source (parsed + lowered the same way). *)
val eval_surface_claim_when :
  ?max_amount:int ->
  ?surface_source:string ->
  Cabol_uplc.Uplc_ast.data ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** {1 W14 / PASC-2: multi-path residual on projected Constr tag} *)

(** W14 / PASC-2: residual Claim/Refund multipath on Constr tag + field.

    [UnConstrData]s the applied [Data], reads the tag via [PFstPair], and
    dispatches: tag 0 (Claim) projects field 0 amount via
    [PSndPair]→[PHeadList]→[PUnIData] and accepts iff [amount ≤ max_amount]
    (default [100]); any other tag (Refund) rejects. Tag dispatch is a
    residual [PEq] ([equalsInteger]) under [TIf] — no host branch selection.
    The same compiled residual applied to different blobs yields different
    outcomes (anti-theater). *)
val residual_claim_refund_multipath_cps :
  ?name:string -> ?max_amount:int -> unit -> Cabol_cps.Cps_ast.program

val compile_residual_claim_refund_multipath :
  ?config:Cabol_backend.Backend_config.t ->
  ?max_amount:int ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Apply the W14 Claim/Refund multipath residual to a variant [Data] blob
    ([claim] is the program's sole argument). *)
val eval_residual_claim_refund_multipath :
  Cabol_uplc.Uplc_ast.data ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** {1 W14 / PASC-4: nullList termination residual} *)

(** W14 / PASC-4: residual [PNullList] termination residual.

    Proves BE-009 reduces [PNullList] and that a residual can branch on
    list-emptiness on-chain: [xs → PNullList → is_empty → TIf is_empty (halt
    unit) (error "list-nonempty")]. Same compiled residual applied to an
    empty ([ListData []]) vs non-empty ([ListData [I 1]]) list yields
    opposite outcomes (anti-theater). Recursive/nullList-driven unbounded
    fold remains out of bar — see {!Bound_coll.bounded_collections_full_bar_note}. *)
val residual_nulllist_termination_cps :
  ?name:string -> unit -> Cabol_cps.Cps_ast.program

val compile_residual_nulllist_termination :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Apply the W14 nullList-termination residual to a raw list constant
    ([xs] is applied directly as a [List] constant via [run_applied]).
    BE-009 reduces [NullList] on a [List] constant but not [UnListData], so
    the residual must receive a [List], not [Data (List)]. Pass e.g.
    [List (TyData, [])] (empty → accept) or
    [List (TyData, [Data (I 1)])] (non-empty → reject). *)
val eval_residual_nulllist_termination :
  Cabol_uplc.Uplc_ast.constant ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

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

(** Ledger-era execution units via [pluc --costs-stdout].

    Writes the program UPLC text to a temp file and runs
    [pluc --costs-stdout --arg '(con unit ())'] on it. Returns
    [Some (cpu, mem)] when pluc parses a [({cpu: N | mem: M})] cost line, or
    [None] when pluc is absent / the program fails to evaluate. Callers use
    [None] to fall back to the honest non-ledger text-size unit. *)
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
