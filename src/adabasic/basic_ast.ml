(** AdaBasic surface AST (structured QuickBASIC / Classic VB).

    Pure syntax: no name resolution and no types beyond the spelled
    [tyref]. Keywords and identifiers are case-insensitive; the spelling
    is kept for diagnostics and the lookup key is [norm]. *)

type loc = Cabol_backend.Diagnostic.loc

(** Case-insensitive lookup key of a spelled name. *)
let norm = String.lowercase_ascii

type tyref =
  | TyName of string * loc
  | TyList of tyref * loc  (** [LIST OF T] *)
  | TyOption of tyref * loc  (** [OPTION OF T] *)
  | TyMap of tyref * tyref * loc  (** [MAP OF K TO V] *)
  | TyCallback of tyref list * tyref * loc
      (** [CALLBACK(T1, ...) AS R]: a higher-order parameter type; the
          concrete callback is supplied by [AddressOf] / a function name
          and statically specialised at the call site. *)

type expr = { e : expr_desc; loc : loc }

and expr_desc =
  | Int of Z.t
  | Str of string
  | Bool of bool
  | Var of string
  | Field of expr * string  (** [X.Name] *)
  | Call of string * expr list
      (** [Name(args)]: helper, constructor, conversion or intrinsic. *)
  | Neg of expr
  | Not of expr
  | Binop of string * expr * expr
      (** [+ - * \ MOD & = <> < <= > >= AND OR] *)
  | In of expr * expr  (** [x IN collection] *)
  | AddressOf of string  (** [AddressOf Name]: function reference *)
  | FoldTree of expr * tyref * fold_arm list
      (** [FOLD SELECT root AS RetTy ... CASE Ctor(fields) ... END FOLD] *)

and fold_field =
  | TfLeafS of string * tyref * loc (** [<name> AS <Ty>]: decoded leaf *)
  | TfChildS of string * loc (** [<name>]: recursive child result *)
  | TfChildListS of string * loc
      (** [CHILDREN <name>]: list of recursive child results *)

and fold_arm = {
  fa_name : string;
  fa_fields : fold_field list;
  fa_body : stmt list;
  fa_loc : loc;
}

and pattern =
  | PCtor of string * string list * loc  (** [CASE Ctor(a, b)] / [CASE Ctor] *)
  | PInt of Z.t * loc  (** [CASE 3] *)

and stmt = { s : stmt_desc; sloc : loc }

and stmt_desc =
  | Dim of string * tyref * expr  (** [DIM x AS T = e] *)
  | Assign of string * expr  (** [x = e] / [LET x = e] *)
  | If of (expr * stmt list) list * stmt list option
      (** [IF .. ELSEIF .. ELSE .. END IF] flattened. *)
  | Select of expr * case_arm list
  | For of string * expr * expr * expr option * stmt list
      (** [FOR i = a TO b [STEP s] .. NEXT i] *)
  | ForEach of string * string option * expr * stmt list
      (** [FOR EACH x [AT i] IN coll .. NEXT x] *)
  | Require of expr
  | Accept
  | Reject of string option
  | Return of expr option
  | CallSub of string * expr list  (** [CALL Name(args)] *)
  | MatchList of expr * list_arm list
      (** [SELECT LIST x / MATCH LIST x ... CASE EMPTY / CASE CONS hd, tl
          ... END SELECT|MATCH] *)

and case_arm = {
  pats : pattern list;  (** empty means [CASE ELSE] *)
  body : stmt list;
  arm_loc : loc;
}

and list_arm = {
  la_kind : [ `Empty | `Cons | `Else ];
  la_head : string option;  (** [CASE CONS hd, tl] *)
  la_tail : string option;
  la_body : stmt list;
  la_loc : loc;
}

type field_decl = { fname : string; fty : tyref; floc : loc }

type choice_arm = {
  cname : string;
  cfields : field_decl list;
  ctag : int;
  cloc : loc;
}

type param = { pname : string; pty : tyref; ploc : loc }

type decl =
  | Const of string * tyref * expr * loc
  | Type of string * int * bool * field_decl list * loc
      (** [TYPE N CONSTR tag [OPEN]]: [open_] selects an open tag-shape
          ([Cardano_ir.Open_arity]): the tag must match and at least the
          declared fields must be present, while trailing fields are
          accepted and ignored (positional reads). This renders source
          decoders that test the constructor index only (Plutus
          [unsafeReconstructCase] for nullary constructors, OpShin
          positional attribute reads). *)
  | Enum of string * (string * int * loc) list * loc
  | Choice of string * choice_arm list * loc
  | Function of {
      name : string;
      params : param list;
      ret : tyref option;  (** [None] for [SUB]. *)
      body : stmt list;
      loc : loc;
    }
  | Validator of {
      name : string;
      purpose : string option;  (** spelled purpose keyword, upper-cased *)
      multi : bool;  (** [VALIDATOR N MULTI]: purpose dispatch via [EDispatch] *)
      ctx : string option;
      script_params : param list;  (** [PARAMETER x AS T] (SUB-PARAM-1) *)
      body : stmt list;
      loc : loc;
    }

type contract = {
  cname : string;
  target : string;
  lenient : bool;  (** [OPTION LENIENT] selects [Lenient_lengths]. *)
  checks : Cabol_common.Check_policy.source_directive list;
      (** [PRAGMA SUPPRESS <class>_CHECK] lines after TARGET, in source
          order (the shared [Check_policy] source directives). *)
  decls : decl list;
  contract_loc : loc;
}
