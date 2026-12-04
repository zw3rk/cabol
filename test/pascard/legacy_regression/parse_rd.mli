(** Test-only PasCard line-oriented surface with multi-line case/if (PASC-0).

    See [parse.mli]. Errors include [line N:] when a physical line is known.

    This interface freezes the complete HEAD inferred public surface
    (helpers included). Implementation is {!Parse_rd_core} instantiated
    with the historical string error sink. *)

val strip_one_block_comment : string -> string option
val strip_comment : string -> string
val trim : string -> string
val tokens : string -> string list
val lower_ascii : string -> string

type nline = { line : int; text : string }

val numbered_lines : string -> nline list

(** Historical installed fault helper. Exact type: optional line, then
    message, then [('a, string) result]. Does not take [filename], [code],
    or [text] labels. *)
val err : ?line:int -> string -> ('a, string) result

val parse_int : ctx:string -> line:int -> string -> (int, string) result

val parse_purpose_token :
  line:int -> string -> (Cabol_kernel.Script_context.purpose, string) result

val parse_redeemer_token :
  line:int -> string -> (Ast.redeemer_tag, string) result

type body_item = Bind of string * Ast.expr | Stmt of Ast.stmt

val is_reserved_ident : string -> bool
val current_bounds_rd : (string * int) list ref
val current_types_rd : Ast.type_decl list ref

val check_case_exhaustiveness_rd :
  line:int ->
  has_otherwise:bool ->
  (Ast.expr * Ast.stmt) list ->
  (unit, string) result

val resolve_tag_index_rd : string -> int option

val resolve_case_arms_rd :
  (Ast.expr * (string * Ast.expr) list * Ast.stmt) list ->
  (Ast.expr * Ast.stmt) list

val nest_case_rd :
  Ast.expr -> (Ast.expr * Ast.stmt) list -> Ast.stmt -> Ast.stmt

val build_case_rd :
  scrut:Ast.expr ->
  raw_arms:(Ast.expr * (string * Ast.expr) list * Ast.stmt) list ->
  otherwise:Ast.stmt ->
  Ast.stmt

val parse_let_id : line:int -> string -> (string, string) result

val parse_eq_operand :
  ctx:string -> line:int -> string -> (Ast.expr, string) result

val parse_when_pat :
  line:int -> string -> (Ast.expr * (string * Ast.expr) list, string) result

val parse_expr : line:int -> string list -> (Ast.expr, string) result
val builtin_type_names : string list
val schema_to_kernel : Ast.schema_decl -> Cabol_kernel.Schema.t
val split_on_and : string list -> string list list
val require_chain_seg_ok : string list -> bool

val parse_simple_stmt :
  line:int ->
  schema:Ast.schema_decl option ->
  string list ->
  (Ast.stmt, string) result

val parse_simple_stmt_one :
  line:int ->
  schema:Ast.schema_decl option ->
  string list ->
  (Ast.stmt, string) result

val assemble_body : body_item list -> (Ast.stmt, string) result

val parse_items_until :
  schema:Ast.schema_decl option ->
  functions:Ast.fun_decl list ref ->
  stop:(string list -> bool) ->
  nline list ->
  (body_item list * nline list, string) result

val items_to_stmt : line:int -> body_item list -> (Ast.stmt, string) result

val parse_case_block :
  schema:Ast.schema_decl option ->
  functions:Ast.fun_decl list ref ->
  nline ->
  nline list ->
  (Ast.stmt * nline list, string) result

val first_kw : nline -> string option

val parse_if_block :
  schema:Ast.schema_decl option ->
  functions:Ast.fun_decl list ref ->
  kw:string ->
  nline ->
  nline list ->
  (Ast.stmt * nline list, string) result

val is_header_keyword : string -> bool

val parse_schema_fields :
  line:int -> string list -> ((string * string) list, string) result

val known_type_name : Ast.type_decl list -> string -> bool

val validate_schema_field_types :
  line:int ->
  Ast.type_decl list ->
  (string * string) list ->
  (unit, string) result

val parse_headers :
  nline list ->
  ( string list
    * Cabol_kernel.Script_context.purpose option
    * Ast.redeemer_tag option
    * Ast.schema_decl option
    * Ast.type_decl list
    * Ast.fun_decl list
    * nline list,
    string )
  result

val source_has_begin_kw : string -> bool
val looks_like_wirth : string -> bool
val wirth_tokens : string -> string list
val wirth_parse_stmts : line:int -> string list -> (Ast.stmt, string) result
val wirth_of_string : string -> (Ast.program, string) result
val line_oriented_of_string : string -> (Ast.program, string) result
val of_string : string -> (Ast.program, string) result
val of_file : string -> (Ast.program, string) result
