(** Minimal PasCard host IR — see [ast.mli]. *)

type expr =
  | Unit
  | Bool of bool
  | Int of int
  | Var of string
  | Context_redeemer of { context : string; projection : string }
  | Eq of expr * expr
  | Ne of expr * expr
  (** Inequality; host-fold or residual as inverted [PEq] path. *)
  | Lt of expr * expr
  | Le of expr * expr
  | Add of expr * expr
  (** Integer add: host-fold when both [Int]; residual → CPS [PAdd]. *)
  | Call of string * expr list
  (** Pure function call; inlined at lower / host_eval from [fun_decl]s. *)
  | When_arm of {
      pat_tag : int;
      (** Declared constructor tag index ([Claim]=0, [Refund]=1, …) resolved
          from [type … variant …] at parse time. *)
      pat_binds : (string * int) list;
      (** Field binds [when Tag(amount)] → [(amount, field-index)]. Index is
          0-based into the variant payload fields. Empty for nullary tags. *)
      pat_label : string;
      (** Source label of the constructor ([Claim]) for diagnostics. *)
    }
  (** Variant constructor pattern in a [case] arm (W15 / PASC-1/2). Carries
      the on-chain tag index + field binds so the residual lower can emit
      [PUnConstrData] → [PFstPair] tag dispatch + field projection without
      host injection. *)

type cardano_predicate =
  | Cardano_signed_by of string
  | Cardano_signer_count_at_least of int * string list
  | Cardano_validity_starts_at_or_after of int
  | Cardano_value_paid_to_at_least of string * int
  | Cardano_always_accept
      (** FC00: imposes no condition of its own, stated explicitly. It is NOT
          the same as omitting the predicate: a bare [accept] takes the host
          path and emits no residual at all (W10-D007), so the policy has to
          be sayable. The lowering still carries the S-02 purpose gate, so the
          program does read the ScriptContext and does decide on-chain. *)
  | Cardano_redeemer_message of string
      (** FC02: the redeemer must equal this message exactly. *)
  | Cardano_redeemer_sha256 of string
      (** FC06: the redeemer must be a preimage of this hex digest. *)
  | Cardano_authority of string * int
  (** FC04: this TxOutRef must be spent, which makes the mint one-shot. *)
  | Cardano_mints_one
  (** FC04: the policy must mint exactly one token. *)
  | Cardano_signed_by_datum of string * int
  (** The required signer is field [snd] (0-based) of the spending datum,
      decoded as bytes, instead of a literal baked into the artifact. The
      field is declared by the record named in [params <name>: <Record>]. *)
  | Cardano_validity_datum of string * int
  (** The validity lower bound is field [snd] (0-based) of the spending
      datum, decoded as an integer, instead of a literal. *)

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
  (** Statement call: inlines a [Block] function body with param [Let]s. *)
  | Case of { scrut : expr; arms : (expr * stmt) list; default : stmt }
  (** Variant [case scrut when Pat … end-case]. When [pat] is a
      [When_arm], the residual lower emits on-chain tag dispatch
      ([PUnConstrData]→[PFstPair]→[PEq]) + field projection binds; numeric
      / plain-operand patterns stay host-equality (legacy [nest_case]). *)

type redeemer_tag =
  | Unit
  | Int of int
  | Bool of bool
  | Opaque

type schema_decl = {
  schema_name : string;
  schema_version : int;
  fields : (string * string) list;
}

(** Surface type declaration (PASC-1): enums, variants, records.

    Records declare ordered [field:Type] layouts. Variants declare named
    constructors (tags). Host/schema identity only — no field select /
    Constr match in CPS under [No_fields] yet. *)
type type_decl =
  | Enum of { name : string; tags : string list }
  | Variant of { name : string; tags : string list }
  | Record of { name : string; fields : (string * string) list }

(** Function body (PASC-2): pure expression or multi-stmt block. *)
type fun_body =
  | Pure of expr
  (** [function name p… = <expr>] *)
  | Block of stmt
  (** [function name p…] … [end-function] statement block. *)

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
      (** [None] → [Spending] at compile when [compile_program] purpose
          not overridden. *)
  spending_view : Cabol_kernel.Spending.spending_view option;
      (** Optional host spending metadata (KERN-002a). [None] at parse;
          attach via [with_default_spending_view]. Not lowered into CPS. *)
  redeemer : redeemer_tag option;
      (** Optional host redeemer tag (fixture metadata). [None] at parse
          unless [redeemer …] header. Not lowered into CPS. *)
  schema : schema_decl option;
  types : type_decl list;
      (** [type Name enum|variant|record …] (PASC-1). *)
  functions : fun_decl list;
      (** Pure and/or block functions (PASC-2). *)
}
