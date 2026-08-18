%{
(** PasCard Menhir grammar (PASC-0 progressive surface). *)

open Ast

type body_item =
  | Bind of string * expr
  | Stmt of stmt
  | Fun of fun_decl
  (** Block function declared in the body stream ([function]…[end-function]). *)

let rec assemble_body = function
  | [] -> failwith "PasCard parse: missing body"
  | Fun _ :: rest -> assemble_body rest (* skip — collected separately *)
  | [ Stmt s ] -> s
  | [ Bind (x, _) ] ->
      failwith
        (Printf.sprintf "PasCard parse: let %s = … needs a following body" x)
  | Bind (x, e) :: rest -> Let (x, e, assemble_body rest)
  | Stmt s :: rest -> Seq (s, assemble_body rest)

(** Split body stream into statement items and block [Fun] decls (doc order). *)
let partition_body_items (items : body_item list) :
    body_item list * fun_decl list =
  let rec go stmts funs = function
    | [] -> (List.rev stmts, List.rev funs)
    | Fun f :: rest -> go stmts (f :: funs) rest
    | item :: rest -> go (item :: stmts) funs rest
  in
  go [] [] items

let nest_case scrut arms otherwise =
  let rec nest = function
    | [] -> otherwise
    | (pat, body) :: rest -> If (Eq (scrut, pat), body, nest rest)
  in
  nest arms

type hdr =
  | HParams of string list
  | HPurpose of Cabol_kernel.Script_context.purpose
  | HRedeemer of redeemer_tag
  | HSchema of schema_decl
  | HType of type_decl
  | HBound of string * int
  (** PASC-4 static collection bound [bound name max_len]. *)
  (** Functions are body-stream only ([Fun] items) to avoid FUNCTION
      shift/reduce between headers and body. *)

let reject_duplicate_names ~(kind : string) (names : string list) : unit =
  let rec find seen = function
    | [] -> ()
    | name :: rest ->
        if List.exists (String.equal name) seen then
          failwith
            (Printf.sprintf
               "PasCard parse: PASC-E2102: duplicate %s %S" kind name)
        else find (name :: seen) rest
  in
  find [] names

let apply_headers (hs : hdr list) =
  let params = ref [ "ctx" ] in
  let purpose = ref None in
  let redeemer = ref None in
  let schema = ref None in
  let types = ref [] in
  let bounds = ref [] in
  let params_seen = ref false in
  let purpose_seen = ref false in
  let redeemer_seen = ref false in
  let schema_seen = ref false in
  List.iter
    (function
      | HParams ids ->
          if !params_seen then failwith "PasCard parse: duplicate params line";
          params_seen := true;
          params := if ids = [] then [ "ctx" ] else ids
      | HPurpose p ->
          if !purpose_seen then
            failwith "PasCard parse: duplicate purpose line";
          purpose_seen := true;
          purpose := Some p
      | HRedeemer r ->
          if !redeemer_seen then
            failwith "PasCard parse: duplicate redeemer line";
          redeemer_seen := true;
          redeemer := Some r
      | HSchema s ->
          if !schema_seen then
            failwith "PasCard parse: duplicate schema line";
          schema_seen := true;
          schema := Some s
      | HType t -> types := t :: !types
      | HBound (name, max_len) ->
          if List.exists (fun (n, _) -> String.equal n name) !bounds then
            failwith
              (Printf.sprintf "PasCard parse: duplicate bound %S" name);
          if max_len < 0 then
            failwith
              (Printf.sprintf "PasCard parse: bound %S max_len must be ≥ 0"
                 name);
          bounds := (name, max_len) :: !bounds)
    hs;
  (!params, !purpose, !redeemer, !schema, List.rev !types, List.rev !bounds)

let builtins =
  [
    "Int";
    "Bool";
    "Unit";
    "PubKeyHash";
    "PosixTime";
    "CurrencySymbol";
    "TokenAmount";
    "ByteString";
    "Lovelace";
    "TokenName";
  ]

let known_type types typ =
  List.exists (String.equal typ) builtins
  || List.exists
       (function
         | Enum { name; _ } | Variant { name; _ } | Record { name; _ } ->
             String.equal name typ)
       types

let validate_canonical_component ~(path : string) ~(expected : string)
    (actual : string) : unit =
  if not (String.equal (String.lowercase_ascii actual) expected) then
    failwith
      (Printf.sprintf
         "PasCard parse: canonical path %s expects component %S, got %S" path
         expected actual)

(** Types from the current program header (set in [program] production).
    Used for Constr-style [when Tag] exhaustiveness on enum/variant. *)
let current_types : type_decl list ref = ref []

(** Static bounds from [bound name max] headers (PASC-4); used by
    [require-len] / [list]. *)
let current_bounds : (string * int) list ref = ref []

(** Expand [list name v1 v2 …] into binds + optional BOUND_EXCEEDED require.
    Injects [name_len] and [present] (count of non-zero weights) for threshold. *)
let list_body_items ~(name : string) (vals : int list) : body_item list =
  let len = List.length vals in
  let present =
    List.fold_left (fun acc x -> if x <> 0 then acc + 1 else acc) 0 vals
  in
  match List.assoc_opt name !current_bounds with
  | None ->
      failwith
        (Printf.sprintf
           "PasCard parse: list unknown bound %S (declare with 'bound %s \
            <max>')"
           name name)
  | Some max_len ->
      if len > max_len then
        [
          Bind (name ^ "_len", Int len);
          Bind ("present", Int present);
          Stmt
            (Require
               ( Bool false,
                 Printf.sprintf "BOUND_EXCEEDED: %s len %d > max %d" name len
                   max_len ));
        ]
      else
        [
          Bind (name ^ "_len", Int len);
          Bind ("present", Int present);
          Stmt (Require (Bool true, "list-ok"));
        ]

let tags_of_type_decl = function
  | Enum { tags; _ } | Variant { tags; _ } -> Some tags
  | Record _ -> None

(** If [pat_names] are constructor tags of one declared enum/variant, require
    every constructor appears or [has_otherwise]. Numeric [when] arms skip. *)
let check_case_exhaustiveness ~(has_otherwise : bool)
    (arms : (expr * stmt) list) : unit =
  let pat_names =
    List.filter_map
      (function Var name, _ -> Some name | _ -> None)
      arms
  in
  if pat_names = [] then ()
  else
    let rec find_owning = function
      | [] -> None
      | td :: rest -> (
          match tags_of_type_decl td with
          | None -> find_owning rest
          | Some tags ->
              if List.exists (fun p -> List.exists (String.equal p) tags) pat_names
              then Some tags
              else find_owning rest)
    in
    match find_owning !current_types with
    | None -> ()
    | Some all_tags ->
        (* Duplicates *)
        let rec dups seen = function
          | [] -> None
          | x :: xs ->
              if List.exists (String.equal x) seen then Some x
              else dups (x :: seen) xs
        in
        (match dups [] pat_names with
        | Some d ->
            failwith
              (Printf.sprintf "PasCard parse: duplicate when %s in case" d)
        | None -> ());
        let missing =
          List.filter
            (fun t -> not (List.exists (String.equal t) pat_names))
            all_tags
        in
        if missing <> [] && not has_otherwise then
          failwith
            (Printf.sprintf
               "PasCard parse: case not exhaustive (missing when %s; add \
                otherwise or cover all tags)"
               (String.concat ", " missing))

(** Resolve a constructor [label] to its 0-based tag index in the owning
    enum/variant in [!current_types], or [None] if not a declared tag. *)
let resolve_tag_index (label : string) : int option =
  let rec go = function
    | [] -> None
    | td :: rest -> (
        match tags_of_type_decl td with
        | None -> go rest
        | Some tags -> (
            match
              List.find_map
                (fun (i, t) -> if String.equal t label then Some i else None)
                (List.mapi (fun i t -> (i, t)) tags)
            with
            | Some i -> Some i
            | None -> go rest))
  in
  go !current_types

(** Resolve a constructor label and retain whether it belongs to a variant.
    Wirth cases preserve direct [Case] nodes. Bare variant labels therefore
    need to become [When_arm] rather than the scalar [Int] desugaring used by
    legacy and enum cases. *)
let resolve_tag_kind (label : string) : [ `Enum | `Variant ] * int option =
  let rec go = function
    | [] -> (`Enum, None)
    | td :: rest -> (
        match td with
        | Enum { tags; _ } | Variant { tags; _ } ->
            (match
               List.find_map
                 (fun (i, tag) ->
                   if String.equal tag label then Some i else None)
                 (List.mapi (fun i tag -> (i, tag)) tags)
             with
            | Some index ->
                ((match td with
                  | Enum _ -> `Enum
                  | Variant _ -> `Variant
                  | Record _ -> assert false),
                 Some index)
            | None -> go rest)
        | Record _ -> go rest)
  in
  go !current_types

let resolve_wirth_case_pattern (pat : expr)
    (binds : (string * expr) list) : expr =
  match pat with
  | Ast.Var label -> (
      match resolve_tag_kind label with
      | `Variant, Some tag ->
          When_arm
            {
              pat_tag = tag;
              pat_binds = List.mapi (fun i (name, _) -> (name, i)) binds;
              pat_label = label;
            }
      | `Enum, Some tag when binds = [] -> Ast.Int tag
      | `Enum, Some _ ->
          failwith
            (Printf.sprintf
               "PasCard parse: PASC-E2106: enum constructor %S cannot bind a payload"
               label)
      | _, None -> pat)
  | _ -> pat

let resolve_tag_owner (label : string) : (string * int) option =
  let rec go = function
    | [] -> None
    | td :: rest -> (
        match td with
        | Enum { name; tags } | Variant { name; tags } -> (
            match
              List.find_map
                (fun (i, t) -> if String.equal t label then Some (name, i) else None)
                (List.mapi (fun i t -> (i, t)) tags)
            with
            | Some owner -> Some owner
            | None -> go rest)
        | Record _ -> go rest)
  in
  go !current_types

(** W15 / PASC-1/2: rewrite [case] arms whose pattern is a constructor label
    into [When_arm] patterns carrying the on-chain tag index + field binds.
    A [when Tag(b0,b1,…)] payload attaches 0-based field indices; bare
    [when Tag] arms resolve to a nullary [When_arm] (no field projection).
    Numeric / non-label arms are left untouched (legacy host-equality).

    Returns the (possibly rewritten) arms list. *)
let resolve_case_arms (arms : (expr * (string * expr) list * stmt) list) :
    (expr * stmt) list =
  List.map
    (fun ((pat : Ast.expr), binds, body) ->
      match pat with
      | Var label -> (
          match resolve_tag_kind label with
          | `Variant, Some tag ->
              let pat_binds = List.mapi (fun i (n, _) -> (n, i)) binds in
              (When_arm { pat_tag = tag; pat_binds; pat_label = label }, body)
          | `Enum, Some tag when binds = [] -> (Ast.Int tag, body)
          | `Enum, Some _ ->
              failwith
                (Printf.sprintf
                   "PasCard parse: PASC-E2106: enum constructor %S cannot bind a payload"
                   label)
          | _, None ->
              (* Undeclared label: keep as legacy [Var] operand pattern. *)
              (pat, body))
      | _ -> (pat, body))
    arms

(** Build a [case] statement. When at least one arm has a field-bind payload
    ([when Tag(bind)]), all label arms are resolved to [When_arm] and a
    residual [Case] node is produced (on-chain Data decode). Otherwise the
    arms stay as operand patterns and the legacy [nest_case] host-equality
    chain is used (host-int / bare-tag scrutinees). *)
let build_case ~(scrut : expr)
    ~(raw_arms : (expr * (string * expr) list * stmt) list)
    ~(otherwise : stmt) : stmt =
  let has_field_binds =
    List.exists
      (function Var _, _ :: _, _ -> true | _ -> false)
      raw_arms
  in
  if (match scrut with Context_redeemer _ -> true | _ -> false) then
    let arms =
      if has_field_binds then resolve_case_arms raw_arms
      else List.map (fun (p, _binds, b) -> (p, b)) raw_arms
    in
    Case
      { scrut; arms; default = otherwise }
  else if has_field_binds then
    let arms = resolve_case_arms raw_arms in
    Case { scrut; arms; default = otherwise }
  else
    let arms =
      List.map (fun (p, _binds, b) -> (p, b)) raw_arms
    in
    nest_case scrut arms otherwise

let validate_scalar_case_labels (arms : (expr * (string * expr) list * stmt) list) :
    unit =
  let key (e : expr) =
    match e with
    | Ast.Int n -> Some ("tag:" ^ string_of_int n)
    | Ast.Bool b -> Some ("bool:" ^ string_of_bool b)
    | Ast.Var name -> (
        match resolve_tag_owner name with
        | Some (_owner, tag) -> Some ("tag:" ^ string_of_int tag)
        | None -> Some ("enum:" ^ name))
    | _ -> None
  in
  let owners =
    List.filter_map
      (fun (pat, _, _) ->
        match pat with
        | Ast.Var label -> (
            match resolve_tag_owner label with
            | Some (owner, _) -> Some owner
            | None -> None)
        | _ -> None)
      arms
  in
  (match owners with
  | owner :: rest when List.exists (fun other -> not (String.equal owner other)) rest ->
      failwith "PasCard parse: PASC-E2105: mixed enum case label owners"
  | _ -> ());
  let rec find seen = function
    | [] -> ()
    | (pat, _, _) :: rest -> (
        match key pat with
        | None -> find seen rest
        | Some label ->
            if List.exists (String.equal label) seen then
              failwith
                "PasCard parse: PASC-E2101: duplicate scalar case label"
            else find (label :: seen) rest)
  in
  find [] arms

let validate_wirth_case_arms ~(has_otherwise : bool)
    (arms : (expr * (string * expr) list * stmt) list) : unit =
  if arms = [] then
    failwith "PasCard parse: PASC-E2103: case needs at least one scalar arm";
  List.iter
    (fun (pat, _, _) ->
      match pat with
      | Ast.Var label ->
          if resolve_tag_index label = None then
            failwith
              (Printf.sprintf "PasCard parse: PASC-E2104: undeclared case label %S"
                 label)
      | _ -> ())
    arms;
  validate_scalar_case_labels arms;
  let arms_for_check = List.map (fun (p, _binds, b) -> (p, b)) arms in
  check_case_exhaustiveness ~has_otherwise arms_for_check

let merge_wirth_declarations
    (prep :
      string list * Cabol_kernel.Script_context.purpose option
      * redeemer_tag option * schema_decl option * type_decl list
      * (string * int) list)
    ((decl_types, decl_funs) : type_decl list * fun_decl list) =
  let params, purpose, redeemer, schema, types, bounds = prep in
  let names =
    List.map
      (function
        | Enum { name; _ } | Variant { name; _ } | Record { name; _ } -> name)
      types
  in
  let new_names =
    List.map
      (function
        | Enum { name; _ } | Variant { name; _ } | Record { name; _ } -> name)
      decl_types
  in
  reject_duplicate_names ~kind:"type name" (names @ new_names);
  List.iter
    (function
      | Enum { tags; _ } | Variant { tags; _ } ->
          reject_duplicate_names ~kind:"constructor tag" tags
      | Record _ -> ())
    (types @ decl_types);
  reject_duplicate_names ~kind:"constructor tag"
    (List.concat
       (List.filter_map
          (function
            | Enum { tags; _ } | Variant { tags; _ } -> Some tags
            | Record _ -> None)
          (types @ decl_types)));
  let fun_names = List.map (fun f -> f.fun_name) decl_funs in
  reject_duplicate_names ~kind:"function name" fun_names;
  (params, purpose, redeemer, schema, types @ decl_types, bounds), decl_funs

let validate_wirth_names
    (prep :
      string list * Cabol_kernel.Script_context.purpose option
      * redeemer_tag option * schema_decl option * type_decl list
      * (string * int) list)
    (funs : fun_decl list) =
  let params, _, _, _, types, _ = prep in
  reject_duplicate_names ~kind:"parameter" params;
  reject_duplicate_names ~kind:"type name"
    (List.map
       (function
         | Enum { name; _ } | Variant { name; _ } | Record { name; _ } -> name)
       types);
  reject_duplicate_names ~kind:"constructor tag"
    (List.concat
       (List.filter_map
          (function
            | Enum { tags; _ } | Variant { tags; _ } -> Some tags
            | Record _ -> None)
          types));
  reject_duplicate_names ~kind:"function name"
    (List.map (fun f -> f.fun_name) funs);
  List.iter
    (fun f -> reject_duplicate_names ~kind:"function parameter" f.fun_params)
    funs

(** Build a [program] record from shared header prep + a body statement and
    the function decls collected from the body stream. Used by both the
    line-oriented [program] and the Wirth [wirth_program] forms so they
    produce structurally identical AST. *)
let finish_program ~(name : string)
    ~(prep : string list * Cabol_kernel.Script_context.purpose option
             * redeemer_tag option * schema_decl option * type_decl list
             * (string * int) list)
    ~(body : stmt) ~(body_funs : fun_decl list) : program =
  let params, purpose, redeemer, schema, types, _bounds = prep in
  (match schema with
   | None -> ()
   | Some s ->
       List.iter
         (fun (fname, typ) ->
           if not (known_type types typ) then
             failwith
               (Printf.sprintf
                  "PasCard parse: schema field %S has unknown type %S"
                  fname typ))
         s.fields);
  {
    name;
    params;
    body;
    purpose;
    spending_view = None;
    redeemer;
    schema;
    types;
    functions = body_funs;
  }
%}

%token <int> INT
%token <string> V2_INT
%token <string> IDENT
%token <string> STRING
%token PROGRAM PARAMS PURPOSE REDEEMER SCHEMA TYPE ENUM VARIANT RECORD
%token FUNCTION END_FUNCTION CALL ADD
%token ACCEPT REJECT CONST LET
%token IF THEN
%token REQUIRE
%token REQUIRE_EQ REQUIRE_NE REQUIRE_LT REQUIRE_LE REQUIRE_GT REQUIRE_GE
%token REQUIRE_BETWEEN
%token REQUIRE_TRUE REQUIRE_FALSE
%token REQUIRE_SCHEMA_LOCK
%token REQUIRE_TX_SIGNED_BY REQUIRE_TX_SIGNER_COUNT
%token REQUIRE_TX_LOWER_BOUND REQUIRE_TX_VALUE_PAID_TO
%token REQUIRE_ALWAYS_ACCEPT
%token REQUIRE_TX_REDEEMER_MESSAGE REQUIRE_TX_REDEEMER_SHA256
%token REQUIRE_AUTHORITY REQUIRE_MINTS_ONE
%token IF_TRUE_ACCEPT IF_EQ_ACCEPT IF_NE_ACCEPT IF_GT_ACCEPT IF_GE_ACCEPT
%token IF_EQ IF_NE IF_LT IF_LE IF_GT IF_GE ELSE END_IF
%token CASE WHEN OTHERWISE END_CASE
%token BEGIN_KW END_KW
%token VAR_KW INTEGER_KW BOOLEAN_KW
%token LOVELACE_LEQ REQUIRE_VALUE_LEQ
%token BOUND REQUIRE_LEN LIST THRESHOLD OF AND
%token SPENDING MINTING REWARDING CERTIFYING VOTING PROPOSING
%token UNIT TRUE FALSE OPAQUE
%token EQ COLON LPAREN RPAREN COMMA
%token LT_OP LE_OP GT_OP GE_OP NE_OP PLUS MINUS
%token ASSIGN SEMI DOT
%token NEWLINE
%token EOF


%type <Ast.expr> wirth_expr wirth_comparison wirth_additive
%type <Ast.expr> wirth_signed_primary wirth_primary

%start <Ast.program> main
%%

main:
  | p = program EOF { p }
  | nl p = program EOF { p }
  | wp = wirth_program EOF { wp }
  | wp = wirth_program nl EOF { wp }
  | nl wp = wirth_program EOF { wp }
  | nl wp = wirth_program nl EOF { wp }
  ;

(** Headers + install [current_types]/[current_bounds] before body items. *)
program_prep:
  | headers = headers
    {
      let params, purpose, redeemer, schema, types, bounds =
        apply_headers headers
      in
      current_types := types;
      current_bounds := bounds;
      (params, purpose, redeemer, schema, types, bounds)
    }
  ;

program:
  | PROGRAM name = IDENT nl prep = program_prep items = body_items
    {
      let stmt_items, body_funs = partition_body_items items in
      let body =
        match stmt_items with
        | [] -> failwith "PasCard parse: missing body"
        | _ -> assemble_body stmt_items
      in
      finish_program ~name ~prep ~body ~body_funs
    }
  ;

(** W6-010: Wirth dual-parse form — [program P; begin … end.].

    Same AST as the line-oriented [program]; only the surface delimiter
    differs ([;]/[begin]/[end.] instead of newlines). Optional [;] after
    the program name, an optional [var] decl block (W6-011), then a
    [begin]/[end.] compound body whose statements are separated by [;]
    or newlines. [end.] (DOT) terminates the whole program. *)
wirth_program:
  (** [opt_sep] after the program name so [program P;\nvar …] / [program P;\nbegin]
      consumes the newline that empty [headers] would otherwise leave for [var]/[begin]. *)
  | PROGRAM name = IDENT   opt_semi opt_sep prep = program_prep
    decls = wirth_declarations
    var = wirth_var_decl_opt
    opt_sep BEGIN_KW opt_sep items = semi_body_items END_KW DOT
    {
      let prep, decl_funs = merge_wirth_declarations prep decls in
      current_types := (let _, _, _, _, types, _ = prep in types);
      let stmt_items, body_funs = partition_body_items (var @ items) in
      let body =
        match stmt_items with
        | [] -> failwith "PasCard parse: missing body"
        | _ -> assemble_body stmt_items
      in
      validate_wirth_names prep (decl_funs @ body_funs);
      finish_program ~name ~prep ~body
        ~body_funs:(decl_funs @ body_funs)
    }
  ;

(** Optional [;] after [program Name] in the Wirth form. *)
opt_semi:
  | { () }
  | SEMI { () }
  ;

(** Non-empty separator inside a Wirth compound: newline and/or [;].
    Must not be nullable — an empty [sep] cycles with [semi_body_items]. *)
sep:
  | nl { () }
  | SEMI { () }
  | SEMI nl { () }
  | nl SEMI { () }
  ;

(** Optional separator (nullable) — only at program/begin boundaries. *)
opt_sep:
  | { () }
  | sep { () }
  ;

(** W6-011: optional [var x: integer; y: integer; …] declaration block.

    The declared names become [Bind (name, default)] items prepended to the
    body so residual references lower to [TVar]. [integer] defaults to 0,
    [boolean] to false. The block is purely host sugar — there is no
    mutable on-chain store. *)
var_decl:
  | ids = separated_nonempty_list(COMMA, IDENT) COLON t = var_type
    {
      (* Qualify Ast.* — redeemer_tag also has Int/Bool constructors. *)
      let init : expr =
        match t with
        | `Integer -> Ast.Int 0
        | `Boolean -> Ast.Bool false
      in
      List.map (fun n -> Bind (n, init)) ids
    }
  ;

var_type:
  | INTEGER_KW { `Integer }
  | BOOLEAN_KW { `Boolean }
  ;

(** Wirth declarations may have a trailing separator before [begin]. Keep
    this list separate from the line-oriented declaration rules so a trailing
    semicolon cannot be mistaken for the start of another declaration. *)
wirth_var_decl_opt:
  | { [] }
  | VAR_KW d = var_decl rest = wirth_var_decl_tail { d @ rest }
  ;

wirth_var_decl_tail:
  | { [] }
  | sep rest = wirth_var_decl_after_sep { rest }
  ;

wirth_var_decl_after_sep:
  | d = var_decl rest = wirth_var_decl_tail { d @ rest }
  | { [] }
  ;

(** Canonical Wirth declarations live before the main [begin].  They remain
    separate from [headers] so the legacy line-oriented header grammar and
    block-function routes are unchanged. *)
wirth_declarations:
  | { ([], []) }
  | ds = wirth_decl_items { ds }
  ;

wirth_decl_items:
  | d = wirth_decl rest = wirth_decl_items
    {
      let types, funs = d in
      let rest_types, rest_funs = rest in
      (types @ rest_types, funs @ rest_funs)
    }
  | d = wirth_decl { d }
  ;

wirth_decl:
  | FUNCTION name = IDENT LPAREN params = separated_list(COMMA, IDENT)
      RPAREN EQ body = wirth_expr SEMI nl
    {
      reject_duplicate_names ~kind:"function parameter" params;
      ( [],
        [
          {
            fun_name = name;
            fun_params = params;
            fun_body = Pure body;
          };
        ] )
    }
  ;

(** Explicit Wirth scalar expression precedence. Comparisons have one
    non-associative layer; addition is left-associative; unary minus only
    accepts an integer literal so it cannot introduce subtraction. *)
wirth_expr:
  | e = wirth_comparison { e }
  ;

wirth_comparison:
  | e = wirth_additive { e }
  | a = wirth_additive EQ b = wirth_additive { Eq (a, b) }
  | a = wirth_additive NE_OP b = wirth_additive { Ne (a, b) }
  | a = wirth_additive LT_OP b = wirth_additive { Lt (a, b) }
  | a = wirth_additive LE_OP b = wirth_additive { Le (a, b) }
  | a = wirth_additive GT_OP b = wirth_additive { Lt (b, a) }
  | a = wirth_additive GE_OP b = wirth_additive { Le (b, a) }
  ;

wirth_additive:
  | e = wirth_signed_primary { e }
  | a = wirth_additive PLUS b = wirth_signed_primary { Add (a, b) }
  ;

wirth_signed_primary:
  | MINUS n = INT { Ast.Int (-n) }
  | e = wirth_primary { e }
  ;

wirth_primary:
  | n = INT { (Ast.Int n : Ast.expr) }
  | context = IDENT DOT REDEEMER
    {
      (Ast.Context_redeemer { context; projection = "Redeemer" } : Ast.expr)
    }
  | id = IDENT { (Ast.Var id : Ast.expr) }
  | TRUE { (Ast.Bool true : Ast.expr) }
  | FALSE { (Ast.Bool false : Ast.expr) }
  | id = IDENT LPAREN args = wirth_call_args RPAREN
    { (Ast.Call (id, args) : Ast.expr) }
  | LPAREN e = wirth_expr RPAREN { e }
  ;

wirth_call_args:
  | { [] }
  | args = separated_nonempty_list(COMMA, wirth_expr) { args }
  ;

(* One or more newlines (blank lines already skipped by lexer mostly). *)
nl:
  | NEWLINE { () }
  | NEWLINE nl { () }
  ;

headers:
  | { [] }
  | h = header nl rest = headers { h :: rest }
  ;

header:
  | PARAMS ids = idents { HParams ids }
  | PURPOSE p = purpose_tok { HPurpose p }
  | REDEEMER r = redeemer_tok { HRedeemer r }
  | TYPE name = IDENT EQ LPAREN tags = separated_nonempty_list(COMMA, IDENT)
      RPAREN SEMI
    { HType (Enum { name; tags }) }
  | TYPE name = IDENT EQ VARIANT LPAREN
      tags = separated_nonempty_list(COMMA, IDENT) RPAREN SEMI
    { HType (Variant { name; tags }) }
  | TYPE name = IDENT ENUM tags = idents
    {
      if tags = [] then
        failwith "PasCard parse: type expects 'type <Name> enum <Tag>…'";
      HType (Enum { name; tags })
    }
  | TYPE name = IDENT VARIANT tags = idents
    {
      if tags = [] then
        failwith "PasCard parse: type expects 'type <Name> variant <Tag>…'";
      HType (Variant { name; tags })
    }
  | TYPE name = IDENT RECORD fields = schema_fields
    {
      if fields = [] then
        failwith
          "PasCard parse: type expects 'type <Name> record field:Type …'";
      HType (Record { name; fields })
    }
  | SCHEMA name = IDENT ver = INT fields = schema_fields
    {
      HSchema
        { schema_name = name; schema_version = ver; fields }
    }
  | BOUND name = IDENT max_len = INT { HBound (name, max_len) }
  ;

purpose_tok:
  | SPENDING { Cabol_kernel.Script_context.Spending }
  | MINTING { Cabol_kernel.Script_context.Minting }
  | REWARDING { Cabol_kernel.Script_context.Rewarding }
  | CERTIFYING { Cabol_kernel.Script_context.Certifying }
  | VOTING { Cabol_kernel.Script_context.Voting }
  | PROPOSING { Cabol_kernel.Script_context.Proposing }
  | id = IDENT
    {
      match Cabol_kernel.Script_context.purpose_of_string id with
      | Some p -> p
      | None ->
          failwith
            (Printf.sprintf
               "PasCard parse: unknown purpose %S (expected spending | \
                minting | rewarding | certifying | voting | proposing)"
               id)
    }
  ;

redeemer_tok:
  | UNIT { Unit }
  | TRUE { Bool true }
  | FALSE { Bool false }
  | OPAQUE { Opaque }
  | n = INT { Int n }
  ;

idents:
  | { [] }
  | id = IDENT rest = idents { id :: rest }
  ;

schema_fields:
  | { [] }
  | name = IDENT COLON typ = IDENT rest = schema_fields
    { (name, typ) :: rest }
  ;

body_items:
  | { [] }
  | item = body_item nl rest = body_items { item :: rest }
  | items = list_line nl rest = body_items { items @ rest }
  ;

(** [list name v1 v2 …] — host int list against [bound]; injects [name_len]
    and [present] (non-zero count) for threshold residual. *)
list_line:
  | LIST name = IDENT vals = int_list
    {
      if vals = [] then
        failwith "PasCard parse: list expects at least one integer";
      list_body_items ~name vals
    }
  ;

int_list:
  | n = INT { [ n ] }
  | n = INT rest = int_list { n :: rest }
  ;

body_item:
  | LET id = IDENT EQ e = expr { Bind (id, e) }
  (** W6-011: Pascal-style [let x := e] dual-parse for [let x = e]. *)
  | LET id = IDENT ASSIGN e = expr { Bind (id, e) }
  | s = stmt { Stmt s }
  (** Pure expression function (same line as [=]). *)
  | FUNCTION name = IDENT fparams = idents EQ e = expr
    {
      Fun
        {
          fun_name = name;
          fun_params = fparams;
          fun_body = Pure e;
        }
    }
  (** Multi-stmt block function. *)
  | FUNCTION name = IDENT fparams = idents nl items = fun_block_items
    END_FUNCTION
    {
      let body = assemble_body items in
      Fun
        {
          fun_name = name;
          fun_params = fparams;
          fun_body = Block body;
        }
    }
  ;

(** W6-010: Wirth [begin … end.] body items — [semi_body_item] separated by
    one or more [;]/newline separators, with an optional trailing separator.
    [END_KW] (the closing [end]) is not a valid [semi_body_item] start, so the
    list terminates naturally there. An empty body yields a [missing body]
    error via [assemble_body]. Mirrors the existing [fun_block_items] shape to
    avoid empty-rules that reduce before body keywords. *)
semi_body_items:
  | { [] }
  | item = semi_body_item seps rest = semi_body_items { item :: rest }
  | item = semi_body_item { [ item ] }
  ;

(** One or more [;]/newline separators between two items. A single separator
    suffices; extras (e.g. [;;]) collapse harmlessly because empty bodies are
    caught later as [missing body]. *)
seps:
  | sep { () }
  | sep seps { () }
  ;

(** W6-011: bare Pascal assignment [x := e] inside a [begin … end] block
    desugars to the same [Bind] as [let x = e] (the remainder is wrapped as
    [Let (x, e, body)]). Otherwise identical to [body_item]. *)
semi_body_item:
  | CONST id = IDENT EQ e = wirth_expr { Bind (id, e) }
  | item = body_item { item }
  | id = IDENT ASSIGN e = wirth_expr { Bind (id, e) }
  ;

(** Block function body: ≥1 items (lets + full [stmt], so nested if/case).
    No empty rule — avoids S/R that reduces empty before body keywords.
    Nested [function] not allowed (only [stmt], not [body_item]). *)
fun_block_items:
  | item = fun_block_item NEWLINE rest = fun_block_items { item :: rest }
  | item = fun_block_item NEWLINE { [ item ] }
  | item = fun_block_item { [ item ] }
  ;

fun_block_item:
  | LET id = IDENT EQ e = expr { Bind (id, e) }
  | s = stmt { Stmt s }
  ;

(** Scalar expressions for let RHS and function bodies. *)
expr:
  | n = INT { Int n }
  | id = IDENT { Var id }
  | TRUE { Bool true }
  | FALSE { Bool false }
  | ADD a = operand b = operand { Add (a, b) }
  | CALL f = IDENT args = call_args { Call (f, args) }
  ;

call_args:
  | { [] }
  | a = operand rest = call_args { a :: rest }
  ;

(** One atomic require (no [and] chain). *)
simple_require:
  | REQUIRE_TX_SIGNED_BY signer = legacy_pkh
    { Require_cardano (Cardano_signed_by signer) }
  | REQUIRE_TX_SIGNER_COUNT threshold = INT
      authorized = legacy_pkhs
    { Require_cardano (Cardano_signer_count_at_least (threshold, authorized)) }
  | REQUIRE_TX_LOWER_BOUND n = INT
    { Require_cardano (Cardano_validity_starts_at_or_after n) }
  | REQUIRE_TX_VALUE_PAID_TO addr = legacy_pkh need = INT
    { Require_cardano (Cardano_value_paid_to_at_least (addr, need)) }
  | REQUIRE_ALWAYS_ACCEPT
    { Require_cardano Cardano_always_accept }
  | REQUIRE_TX_REDEEMER_MESSAGE message = STRING
    { Require_cardano (Cardano_redeemer_message message) }
  | REQUIRE_TX_REDEEMER_SHA256 digest = legacy_pkh
    { Require_cardano (Cardano_redeemer_sha256 digest) }
  | REQUIRE_AUTHORITY tx = legacy_pkh index = INT
    { Require_cardano (Cardano_authority (tx, index)) }
  | REQUIRE_MINTS_ONE
    { Require_cardano Cardano_mints_one }
  | REQUIRE context = IDENT DOT tx = IDENT DOT method_name = IDENT
      LPAREN signer = IDENT RPAREN
    {
      validate_canonical_component ~path:"Context.Tx.SignedBy"
        ~expected:"context" context;
      validate_canonical_component ~path:"Context.Tx.SignedBy" ~expected:"tx" tx;
      validate_canonical_component ~path:"Context.Tx.SignedBy"
        ~expected:"signedby" method_name;
      Require_cardano (Cardano_signed_by signer)
    }
  | REQUIRE context = IDENT DOT validity = IDENT DOT method_name = IDENT
      LPAREN n = INT RPAREN
    {
      validate_canonical_component ~path:"Context.Validity.StartsAtOrAfter"
        ~expected:"context" context;
      validate_canonical_component ~path:"Context.Validity.StartsAtOrAfter"
        ~expected:"validity" validity;
      validate_canonical_component ~path:"Context.Validity.StartsAtOrAfter"
        ~expected:"startsatorafter" method_name;
      Require_cardano (Cardano_validity_starts_at_or_after n)
    }
  | REQUIRE context = IDENT DOT tx = IDENT DOT method_name = IDENT
      LPAREN addr = IDENT COMMA n = INT RPAREN
    {
      validate_canonical_component ~path:"Context.Tx.ValuePaidToAtLeast"
        ~expected:"context" context;
      validate_canonical_component ~path:"Context.Tx.ValuePaidToAtLeast"
        ~expected:"tx" tx;
      validate_canonical_component ~path:"Context.Tx.ValuePaidToAtLeast"
        ~expected:"valuepaidtoatleast" method_name;
      Require_cardano (Cardano_value_paid_to_at_least (addr, n))
    }
  | REQUIRE context = IDENT DOT tx = IDENT DOT method_name = IDENT
      LPAREN threshold = INT COMMA authorized = separated_nonempty_list(COMMA, IDENT)
      RPAREN
    {
      validate_canonical_component ~path:"Context.Tx.SignerCountAtLeast"
        ~expected:"context" context;
      validate_canonical_component ~path:"Context.Tx.SignerCountAtLeast"
        ~expected:"tx" tx;
      validate_canonical_component ~path:"Context.Tx.SignerCountAtLeast"
        ~expected:"signercountatleast" method_name;
      Require_cardano (Cardano_signer_count_at_least (threshold, authorized))
    }
  | REQUIRE_TRUE { Require (Bool true, "require-true") }
  | REQUIRE_FALSE { Require (Bool false, "require-false") }
  | REQUIRE_EQ a = operand b = operand
    { Require (Eq (a, b), "require-eq") }
  | REQUIRE_NE a = operand b = operand
    { Require (Ne (a, b), "require-ne") }
  | REQUIRE_LT a = operand b = operand
    { Require (Lt (a, b), "require-lt") }
  | REQUIRE_LE a = operand b = operand
    { Require (Le (a, b), "require-le") }
  (** [a > b] ≡ [b < a]; [a ≥ b] ≡ [b ≤ a] (residual PLt/PLte only). *)
  | REQUIRE_GT a = operand b = operand
    { Require (Lt (b, a), "require-gt") }
  | REQUIRE_GE a = operand b = operand
    { Require (Le (b, a), "require-ge") }
  (** [lo ≤ x ≤ hi] as [require-le lo x and require-le x hi]. *)
  | REQUIRE_BETWEEN lo = operand x = operand hi = operand
    {
      Seq
        ( Require (Le (lo, x), "require-between-lo"),
          Require (Le (x, hi), "require-between-hi") )
    }
  | REQUIRE_SCHEMA_LOCK hex = IDENT
    { Require (Bool false, "schema-lock:" ^ String.lowercase_ascii hex) }
  | REQUIRE_LEN name = IDENT n = INT
    {
      match List.assoc_opt name !current_bounds with
      | None ->
          failwith
            (Printf.sprintf
               "PasCard parse: require-len unknown bound %S (declare with \
                'bound %s <max>')"
               name name)
      | Some max_len ->
          if n < 0 then
            failwith "PasCard parse: require-len length must be ≥ 0"
          else if n > max_len then
            Require
              ( Bool false,
                Printf.sprintf "BOUND_EXCEEDED: %s len %d > max %d" name n
                  max_len )
          else Require (Bool true, "require-len")
    }
  | THRESHOLD need = operand OF present = operand
    {
      (* Multi-sig / treasury: need ≤ present (residual PLte when Vars). *)
      Require (Le (need, present), "threshold")
    }
  | LOVELACE_LEQ need = INT have = INT
    {
      RequireLovelaceLeq
        { need; have; message = "lovelace-insufficient" }
    }
  | REQUIRE_VALUE_LEQ need = INT have = INT
    {
      RequireValueLeq
        {
          need_lovelace = need;
          have_lovelace = have;
          need_assets = [];
          have_assets = [];
          message = "value-insufficient";
        }
    }
  ;

legacy_pkh:
  | id = IDENT { id }
  | quoted = STRING { quoted }
  ;

legacy_pkhs:
  | pkh = legacy_pkh { [ pkh ] }
  | pkh = legacy_pkh rest = legacy_pkhs { pkh :: rest }
  ;

(** [require-eq a b and require-le c d and …] — desugars to nested [Seq]. *)
require_chain:
  | r = simple_require { r }
  | r = simple_require AND rest = require_chain { Seq (r, rest) }
  ;

stmt:
  | ACCEPT { Accept }
  | REJECT msg = reject_words { Reject msg }
  | REJECT LPAREN msg = STRING RPAREN { Reject msg }
  | CALL f = IDENT args = call_args { Call_stmt (f, args) }
  | REQUIRE LPAREN e = wirth_expr RPAREN { Require (e, "require") }
  | r = require_chain { r }
  | IF c = wirth_expr THEN opt_sep th = stmt opt_sep ELSE opt_sep el = stmt
    { If (c, th, el) }
  | BEGIN_KW opt_sep items = semi_body_items END_KW
    {
      match items with
      | [] ->
          failwith
            "PasCard parse: PASC-E2002: empty begin-end compound"
      | _ -> assemble_body items
    }
  | IF_TRUE_ACCEPT { If (Bool true, Accept, Reject "else") }
  | IF_EQ_ACCEPT a = operand b = operand
    { If (Eq (a, b), Accept, Reject "else") }
  | IF_NE_ACCEPT a = operand b = operand
    { If (Ne (a, b), Accept, Reject "else") }
  | IF_GT_ACCEPT a = operand b = operand
    { If (Lt (b, a), Accept, Reject "else") }
  | IF_GE_ACCEPT a = operand b = operand
    { If (Le (b, a), Accept, Reject "else") }
  | IF_EQ a = operand b = operand nl th = arm_body ELSE nl el = arm_body END_IF
    { If (Eq (a, b), th, el) }
  | IF_EQ a = operand b = operand nl th = arm_body END_IF
    { If (Eq (a, b), th, Reject "else") }
  | IF_NE a = operand b = operand nl th = arm_body ELSE nl el = arm_body END_IF
    { If (Ne (a, b), th, el) }
  | IF_NE a = operand b = operand nl th = arm_body END_IF
    { If (Ne (a, b), th, Reject "else") }
  | IF_LT a = operand b = operand nl th = arm_body ELSE nl el = arm_body END_IF
    { If (Lt (a, b), th, el) }
  | IF_LT a = operand b = operand nl th = arm_body END_IF
    { If (Lt (a, b), th, Reject "else") }
  | IF_LE a = operand b = operand nl th = arm_body ELSE nl el = arm_body END_IF
    { If (Le (a, b), th, el) }
  | IF_LE a = operand b = operand nl th = arm_body END_IF
    { If (Le (a, b), th, Reject "else") }
  | IF_GT a = operand b = operand nl th = arm_body ELSE nl el = arm_body END_IF
    { If (Lt (b, a), th, el) }
  | IF_GT a = operand b = operand nl th = arm_body END_IF
    { If (Lt (b, a), th, Reject "else") }
  | IF_GE a = operand b = operand nl th = arm_body ELSE nl el = arm_body END_IF
    { If (Le (b, a), th, el) }
  | IF_GE a = operand b = operand nl th = arm_body END_IF
    { If (Le (b, a), th, Reject "else") }
  | CASE scrut = operand nl arms = when_arms other = otherwise_opt END_CASE
    {
      if arms = [] then
        failwith "PasCard parse: case needs at least one when arm";
      let has_otherwise = match other with Some _ -> true | None -> false in
      (* Exhaustiveness check sees patterns without the bind lists. *)
      let arms_for_check =
        List.map (fun (p, _binds, b) -> (p, b)) arms
      in
      check_case_exhaustiveness ~has_otherwise arms_for_check;
      let o =
        match other with Some s -> s | None -> Reject "case-no-match"
      in
      build_case ~scrut ~raw_arms:arms ~otherwise:o
    }
  (** W6-012: Wirth [case scrut of pat: stmt; … else stmt; end] dual-parse.
      Arms are [pat : stmt] separated by [;]/newlines; an optional
      [else stmt] arm is the default; the construct closes with bare [end]
      ([END_KW]). Uses token [OF] (same as threshold-of) — not a second [of]
      keyword. Same AST as the [case]/[when]/[end-case] form. *)
  | CASE scrut = wirth_expr OF opt_sep arms = of_arms opt_sep other = of_else_opt
    opt_sep END_KW
    {
      let has_otherwise = match other with Some _ -> true | None -> false in
      validate_wirth_case_arms ~has_otherwise arms;
      let arms =
        List.map
          (fun (pat, binds, body) ->
            (resolve_wirth_case_pattern pat binds, binds, body))
          arms
      in
      let o =
        match other with Some s -> s | None -> Reject "case-no-match"
      in
      Case
        {
          scrut;
          arms = List.map (fun (pat, _, body) -> (pat, body)) arms;
          default = o;
        }
    }
  | CASE context = IDENT DOT REDEEMER OF opt_sep
      arms = of_arms opt_sep other = of_else_opt opt_sep END_KW
    {
      let has_otherwise = match other with Some _ -> true | None -> false in
      validate_wirth_case_arms ~has_otherwise arms;
      let arms =
        List.map
          (fun (pat, binds, body) ->
            (resolve_wirth_case_pattern pat binds, binds, body))
          arms
      in
      let o = match other with Some s -> s | None -> Reject "case-no-match" in
      let scrut =
        Ast.Context_redeemer { context; projection = "Redeemer" }
      in
      Case
        {
          scrut;
          arms = List.map (fun (pat, _, body) -> (pat, body)) arms;
          default = o;
        }
    }
  ;

(** W6-012: [pat : stmt] arms for [case … of … end], separated by [;]/nl.
      The pattern reuses [when_pat] (int | var | Tag(bind)). *)
of_arm:
  | pat = when_pat COLON body = arm_body { let (pe, binds) = pat in (pe, binds, body) }
  ;

of_arms:
  | { [] }
  | a = of_arm seps rest = of_arms { a :: rest }
  | a = of_arm { [ a ] }
  ;

of_else_opt:
  | { None }
  | ELSE seps body = arm_body { Some body }
  | ELSE body = arm_body { Some body }
  ;

(** Pattern: int | var | tag | [tag(bind,bind,…)] payload form. Binds are
    captured as [(bind_name, bind_expr)] so [resolve_case_arms] can attach
    0-based field indices to [When_arm] patterns. *)
when_pat:
  | p = operand { (p, []) }
  | MINUS n = INT { (Int (-n), []) }
  | tag = IDENT LPAREN binds = separated_nonempty_list(COMMA, IDENT) RPAREN
    { (Var tag, List.map (fun n -> (n, Var n)) binds) }
  ;

when_arms:
  | { [] }
  | WHEN pat = when_pat nl body = arm_body rest = when_arms
    { let (pe, binds) = pat in (pe, binds, body) :: rest }
  ;

otherwise_opt:
  | { None }
  | OTHERWISE nl body = arm_body { Some body }
  ;

(* Arm bodies: non-empty list of lets + full [stmt] (nested if/case allowed).
   Closers ELSE / END_IF / WHEN / OTHERWISE / END_CASE remain for the parent
   because they are not valid [arm_item] starts. *)
arm_body:
  | items = arm_items
    {
      match items with
      | [] -> failwith "PasCard parse: empty block body"
      | _ -> assemble_body items
    }
  ;

(* Prefer multi-item list; allow trailing newline after last item so
   WHEN/OTHERWISE/ELSE/END_* closers remain for the parent. *)
arm_items:
  | item = arm_item NEWLINE rest = arm_items { item :: rest }
  | item = arm_item NEWLINE { [ item ] }
  | item = arm_item { [ item ] }
  ;

(** Nested control uses full [stmt] (if-eq/case blocks), not only scalars. *)
arm_item:
  | LET id = IDENT EQ e = expr { Bind (id, e) }
  | s = stmt { Stmt s }
  ;

operand:
  | n = INT { Int n }
  | id = IDENT { Var id }
  | TRUE { Bool true }
  | FALSE { Bool false }
  ;

reject_words:
  | { "reject" }
  | w = word rest = words { String.concat " " (w :: rest) }
  ;

words:
  | { [] }
  | w = word rest = words { w :: rest }
  ;

word:
  | id = IDENT { id }
  | n = INT { string_of_int n }
  ;
