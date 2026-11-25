(* EP-F1 M1 — the CardaLog standard library as data.
   |
   |  Schema files (`src/cardalog/lib/*.clog`, embedded in the binary, and
   |  sibling datum modules beside an importing file) are bare directive
   |  files: `:- constructor/3`, `:- scalar/2` (`bytes(N)` names a width),
   |  `:- predicate/1`,
   |  `:- argument/4`, `:- determinism/2`. This module parses them, resolves
   |  `:- use_module(name).` (sibling file first, then the embedded library),
   |  and serves the declarations the checker and the lowerer read.
   |
   |  Modes, determinisms, and the compiler-primitive table live here so the
   |  checker holds no hard-coded schema. The M1 primitive table marks the
   |  relations whose meaning stays in the compiler; M3 empties it family by
   |  family as library clauses take over. *)

type mode = LIn | LOut
type det = LDet | LSemidet | LMulti | LNondet

(* Schema-level types. [SVar] is a declaration-site type parameter
   (uppercase in source, e.g. the T in `maybe(T)`); every type the checker
   pins is ground. *)
type styp =
  | SInteger
  | SString
  | SNamed of string
  | SApp of string * styp list
  | SVar of string

(* [Scalar_bytes_width n] is a byte string of exactly [n] bytes. A bare
   [Scalar_bytes] accepts any length. The width is part of the
   declaration, so a boundary check reads it from the owning schema. *)
type scalar_repr = Scalar_bytes | Scalar_bytes_width of int | Scalar_integer

type constructor_decl = {
  type_head : string;
  type_args : string list;
  index : int;
  ctor_name : string;
  field_types : styp list;
  span : Syntax.span;
  source : string;
}

type relation_sig = {
  rargs : (styp * mode) list;
  rdet : det;
}

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

let schema_error span message = Error { code = "CLOG-E3100"; span; message }

type schema_file = {
  module_name : string;
  (* EP-F1 M4: the module's source text, retained so the artifact
     fingerprint covers the library (not just the importing file). *)
  text : string;
  scalars : (string * scalar_repr) list;
  constructors : constructor_decl list;
  relations : (string * relation_sig) list;
  (* EP-F1 M3: `:- primitive/2` bindings (relation name to builtin) and
     library clauses in source order. A relation has clauses or a
     primitive, never both. *)
  primitives : (string * Locked_primitive.builtin) list;
  clauses : Locked_parse.clause list;
}

(* EP-F1 M4: the library fingerprint — the digest over the resolved
   modules' framed texts, in import order. Any library edit changes
   it; import order matters. *)
let library_fingerprint modules =
  let framed =
    List.map
      (fun (file : schema_file) -> file.module_name ^ "\000" ^ file.text)
      modules
  in
  Digest.to_hex (Digest.string (String.concat "" framed))

let find_constructor_in (file : schema_file) name arity =
  List.find_opt
    (fun decl ->
      String.equal decl.ctor_name name
      && List.length decl.field_types = arity)
    file.constructors

let find_scalar_in (file : schema_file) name = List.assoc_opt name file.scalars

let find_relation_in (file : schema_file) name = List.assoc_opt name file.relations

let find_primitive_in (file : schema_file) name = List.assoc_opt name file.primitives

(* {1 Schema-file parser} *)

(* EP-F1 M3: the cursor is the shared clause-parser cursor, so one
   file loop can interleave schema directives and library clauses. *)
type pstate = Locked_parse.pstate = {
  toks : Syntax.token array;
  mutable idx : int;
  filename : string;
}

exception Schema_parse_failure of Syntax.span * string

let peek st = st.toks.(st.idx)

let advance st =
  let tok = st.toks.(st.idx) in
  if st.idx < Array.length st.toks - 1 then st.idx <- st.idx + 1;
  tok

let at_kind st kind =
  let open Syntax in
  match (peek st).kind, kind with
  | Ident a, Ident b -> String.equal a b
  | Integer_token a, Integer_token b -> String.equal a b
  | a, b -> a = b

let token_description (tok : Syntax.token) =
  let open Syntax in
  match tok.kind with
  | Ident s -> Printf.sprintf "identifier `%s`" s
  | Integer_token s -> Printf.sprintf "integer `%s`" s
  | String_token _ -> "string literal"
  | Quoted_atom s -> Printf.sprintf "quoted atom `%s`" s
  | Left_bracket -> "`[`"
  | Right_bracket -> "`]`"
  | Slash -> "`/`"
  | Greater -> "`>`"
  | Left_paren -> "`(`"
  | Right_paren -> "`)`"
  | Comma -> "`,`"
  | Dot -> "`.`"
  | Neck -> "`:-`"
  | Query_mark -> "`?-`"
  | Colon -> "`:`"
  | Double_colon -> "`::`"
  | Question -> "`?`"
  | Greater_equal_token -> "`>=`"
  | Less_equal_token -> "`<=`"
  | Equals_token -> "`=`"
  | Eof -> "end of input"

let is_lower_name s =
  let length = String.length s in
  length > 0 && s.[0] >= 'a' && s.[0] <= 'z'
  &&
  let rec scan index =
    if index = length then true
    else
      ((s.[index] >= 'a' && s.[index] <= 'z')
      || (s.[index] >= '0' && s.[index] <= '9')
      || s.[index] = '_')
      && scan (index + 1)
  in
  scan 1

let is_type_variable s =
  String.length s > 0 && ((s.[0] >= 'A' && s.[0] <= 'Z') || s.[0] = '_')

let failure_here st span message =
  let line = span.Syntax.start_pos.Syntax.line in
  let column = span.Syntax.start_pos.Syntax.column in
  raise (Schema_parse_failure (Syntax.point_span st.filename line column, message))

let expect_kind st kind description =
  if at_kind st kind then advance st
  else
    failure_here st (peek st).Syntax.span
      (Printf.sprintf "expected %s, found %s" description
         (token_description (peek st)))

let rec parse_type st =
  let open Syntax in
  match (peek st).kind with
  | Ident "integer" ->
      ignore (advance st);
      SInteger
  | Ident "string" ->
      ignore (advance st);
      SString
  | Ident name when is_lower_name name -> (
      let name_tok = advance st in
      ignore name_tok;
      if at_kind st Left_paren then (
        ignore (advance st);
        let arguments = parse_type_arguments st in
        ignore (expect_kind st Right_paren "`)` closing the type application");
        SApp (name, arguments))
      else SNamed name)
  | Ident name when is_type_variable name ->
      ignore (advance st);
      SVar name
  | _ ->
      failure_here st (peek st).span
        (Printf.sprintf
           "expected a type (integer, string, a named type, a type application, or a type variable); found %s"
           (token_description (peek st)))

and parse_type_arguments st =
  let open Syntax in
  if at_kind st Right_paren then []
  else
    let rec more acc =
      let typ = parse_type st in
      if at_kind st Comma then (
        ignore (advance st);
        if at_kind st Right_paren then
          failure_here st (peek st).span "expected a type after `,`";
        more (typ :: acc))
      else List.rev (typ :: acc)
    in
    more []

let parse_indicator st =
  let open Syntax in
  let name_tok = peek st in
  let name =
    match name_tok.kind with
    | Ident name when is_lower_name name -> name
    | _ ->
        failure_here st name_tok.span
          "expected a lower_snake_case predicate name in a predicate indicator"
  in
  ignore (advance st);
  ignore (expect_kind st Slash "`/` in the predicate indicator `name/arity`");
  let arity_tok = peek st in
  let arity =
    match arity_tok.kind with
    | Integer_token text -> (
        try Z.to_int (Z.of_string text)
        with _ ->
          failure_here st arity_tok.span
            (Printf.sprintf "invalid predicate indicator arity `%s`" text))
    | _ ->
        failure_here st arity_tok.span
          "expected the arity after `/` in the predicate indicator `name/arity`"
  in
  ignore (advance st);
  if arity < 0 then
    failure_here st arity_tok.span
      "predicate indicator arity must be non-negative";
  (name, arity)

let parse_nat st description =
  let open Syntax in
  let tok = peek st in
  match tok.kind with
  | Integer_token text -> (
      ignore (advance st);
      try
        let value = Z.to_int (Z.of_string text) in
        if value < 0 then
          failure_here st tok.span (Printf.sprintf "%s must be non-negative" description)
        else value
      with _ ->
        failure_here st tok.span (Printf.sprintf "invalid %s `%s`" description text))
  | _ ->
      failure_here st tok.span
        (Printf.sprintf "expected %s, found %s" description
           (token_description (peek st)))

type raw_directive =
  | Constructor of {
      typ : styp;
      index : int;
      ctor : string;
      fields : styp list;
      span : Syntax.span;
    }
  | Scalar of {
      name : string;
      repr : scalar_repr;
      span : Syntax.span;
    }
  | Predicate of {
      name : string;
      arity : int;
      span : Syntax.span;
    }
  | Argument of {
      name : string;
      arity : int;
      index : int;
      typ : styp;
      mode : mode;
      span : Syntax.span;
    }
  | Determinism of {
      name : string;
      arity : int;
      det : det;
      span : Syntax.span;
    }
  | Primitive of {
      name : string;
      arity : int;
      builtin : string;
      span : Syntax.span;
    }

let parse_directive st =
  let open Syntax in
  let neck = expect_kind st Neck "`:-` opening a schema directive" in
  let name_tok = peek st in
  let name =
    match name_tok.kind with
    | Ident value -> value
    | _ -> failure_here st name_tok.span "expected a directive name after `:-`"
  in
  ignore (advance st);
  let whole close = { start_pos = neck.span.start_pos; end_pos = close.span.end_pos } in
  let directive =
    match name with
    | "constructor" ->
        ignore (expect_kind st Left_paren "`(` after `constructor`");
        let typ = parse_type st in
        ignore (expect_kind st Comma "`,` between the type and its index");
        let index = parse_nat st "the constructor index" in
        ignore (expect_kind st Comma "`,` between the index and the shape");
        let ctor_tok = peek st in
        let ctor, fields =
          match ctor_tok.kind with
          | Ident ctor_name when is_lower_name ctor_name -> (
              ignore (advance st);
              if at_kind st Left_paren then (
                ignore (advance st);
                let fields = parse_type_arguments st in
                ignore
                  (expect_kind st Right_paren
                     "`)` closing the constructor shape");
                (ctor_name, fields))
              else (ctor_name, []))
          | _ ->
              failure_here st ctor_tok.span
                "expected a constructor shape `name(...)` or a bare constructor name"
        in
        let close = expect_kind st Right_paren "`)` closing the constructor directive" in
        Constructor { typ; index; ctor; fields; span = whole close }
    | "scalar" ->
        ignore (expect_kind st Left_paren "`(` after `scalar`");
        let name_tok = peek st in
        let scalar_name =
          match name_tok.kind with
          | Ident value when is_lower_name value -> value
          | _ -> failure_here st name_tok.span "expected a lower_snake_case scalar name"
        in
        ignore (advance st);
        ignore (expect_kind st Comma "`,` between the scalar name and its representation");
        let repr_tok = peek st in
        let repr =
          match repr_tok.kind with
          | Ident "bytes" ->
              ignore (advance st);
              if at_kind st Left_paren then (
                ignore (advance st);
                let width = parse_nat st "the byte width" in
                if width = 0 then
                  failure_here st (peek st).span "a byte width must be positive";
                ignore (expect_kind st Right_paren "`)` closing the byte width");
                Scalar_bytes_width width)
              else Scalar_bytes
          | Ident "integer" ->
              ignore (advance st);
              Scalar_integer
          | _ ->
              failure_here st repr_tok.span
                "invalid scalar representation: expected `bytes`, `bytes(N)`, or `integer`"
        in
        let close = expect_kind st Right_paren "`)` closing the scalar directive" in
        Scalar { name = scalar_name; repr; span = whole close }
    | "predicate" ->
        ignore (expect_kind st Left_paren "`(` after `predicate`");
        let name, arity = parse_indicator st in
        let close = expect_kind st Right_paren "`)` closing the predicate directive" in
        Predicate { name; arity; span = whole close }
    | "argument" ->
        ignore (expect_kind st Left_paren "`(` after `argument`");
        let name, arity = parse_indicator st in
        ignore (expect_kind st Comma "`,` between the relation and its argument index");
        let index = parse_nat st "the 1-based argument index" in
        if index < 1 then
          failure_here st (peek st).span "the argument index is 1-based";
        ignore (expect_kind st Comma "`,` between the argument index and its type");
        let typ = parse_type st in
        ignore (expect_kind st Comma "`,` between the type and its mode");
        let mode_tok = peek st in
        let mode =
          match mode_tok.kind with
          | Ident "in" -> LIn
          | Ident "out" -> LOut
          | _ -> failure_here st mode_tok.span "invalid mode: expected `in` or `out`"
        in
        ignore (advance st);
        let close = expect_kind st Right_paren "`)` closing the argument directive" in
        Argument { name; arity; index; typ; mode; span = whole close }
    | "determinism" ->
        ignore (expect_kind st Left_paren "`(` after `determinism`");
        let name, arity = parse_indicator st in
        ignore (expect_kind st Comma "`,` between the relation and its determinism");
        let det_tok = peek st in
        let det =
          match det_tok.kind with
          | Ident "det" -> LDet
          | Ident "semidet" -> LSemidet
          | Ident "multi" -> LMulti
          | Ident "nondet" -> LNondet
          | _ ->
              failure_here st det_tok.span
                "invalid determinism: expected `det`, `semidet`, `multi`, or `nondet`"
        in
        ignore (advance st);
        let close = expect_kind st Right_paren "`)` closing the determinism directive" in
        Determinism { name; arity; det; span = whole close }
    | "primitive" ->
        ignore (expect_kind st Left_paren "`(` after `primitive`");
        let name, arity = parse_indicator st in
        ignore (expect_kind st Comma "`,` between the relation and its builtin");
        let builtin_tok = peek st in
        let builtin =
          match builtin_tok.kind with
          | Ident value when is_lower_name value -> value
          | _ ->
              failure_here st builtin_tok.span
                "expected a lower_snake_case builtin name in the primitive directive"
        in
        ignore (advance st);
        let close = expect_kind st Right_paren "`)` closing the primitive directive" in
        Primitive { name; arity; builtin; span = whole close }
    | other ->
        failure_here st name_tok.span
          (Printf.sprintf
             "unknown schema directive `:- %s`: a schema file holds constructor/3, scalar/2, predicate/1, argument/4, determinism/2, and primitive/2"
             other)
  in
  ignore (expect_kind st Dot "`.` closing the directive");
  directive

(* EP-F1 M3: a schema file holds directives and library clauses,
   interleaved. Clauses define declared relations (and only those); the
   checker reads them with the same walk as user code. *)
let parse_directives ~filename source =
  match Syntax.lex_tokens ~filename source with
  | Error error -> schema_error error.Syntax.span error.Syntax.message
  | Ok tokens -> (
      let st = { toks = Array.of_list tokens; idx = 0; filename } in
      try
        let rec items directives clauses =
          if at_kind st Syntax.Eof then Ok (List.rev directives, List.rev clauses)
          else
            match (peek st).Syntax.kind with
            | Syntax.Neck -> items (parse_directive st :: directives) clauses
            | _ -> (
                try items directives (Locked_parse.parse_clause st :: clauses)
                with Locked_parse.Locked_parse_failure (span, message) ->
                  schema_error span
                    (Printf.sprintf "library clause: %s" message))
        in
        items [] []
      with Schema_parse_failure (span, message) -> schema_error span message)

(* {1 Closedness and environment} *)

let head_of_type = function
  | SNamed name -> Some (name, [])
  | SApp (name, args) ->
      let params =
        List.map
          (fun argument ->
            match argument with SVar param -> Some param | _ -> None)
          args
      in
      if List.for_all Option.is_some params then
        Some (name, List.filter_map Fun.id params)
      else None
  | _ -> None

let rec contains_variable = function
  | SVar _ -> true
  | SApp (_, arguments) -> List.exists contains_variable arguments
  | SInteger | SString | SNamed _ -> false

(* EP-F1 M3: `list` takes one argument and `map` two, everywhere a
   type is written. Returns the complaint, if any. *)
let list_map_arity_problem = function
  | SApp ("list", [ _ ]) | SApp ("map", [ _; _ ]) -> None
  | SApp ("list", arguments) ->
      Some
        (Printf.sprintf "`list` takes exactly one type argument, found %d"
           (List.length arguments))
  | SApp ("map", arguments) ->
      Some
        (Printf.sprintf "`map` takes exactly two type arguments, found %d"
           (List.length arguments))
  | _ -> None

let rec type_shape_problem = function
  | (SInteger | SString | SNamed _ | SVar _) -> None
  | SApp (_, arguments) as whole -> (
      match list_map_arity_problem whole with
      | Some _ as problem -> problem
      | None ->
          List.find_map type_shape_problem arguments)

let build_file ~filename:_ ~module_name ~source (directives : raw_directive list)
    (clauses : Locked_parse.clause list) : (schema_file, error) result =
  let errors = ref [] in
  let record span message =
    errors := { code = "CLOG-E3100"; span; message } :: !errors
  in
  let scalars = ref [] in
  let constructors = ref [] in
  let predicates = Hashtbl.create 16 in
  let arguments = Hashtbl.create 32 in
  let determinisms = Hashtbl.create 16 in
  let primitives = Hashtbl.create 16 in
  List.iter
    (fun directive ->
      match directive with
      | Scalar { name; repr; span } ->
          if List.mem_assoc name !scalars then
            record span (Printf.sprintf "duplicate scalar declaration `%s`" name)
          else scalars := (name, repr) :: !scalars
      | Constructor { typ; index; ctor; fields; span } -> (
          match head_of_type typ with
          | None ->
              record span
                "the constructor's type must be a named type or a type application over distinct type variables"
          | Some (type_head, type_args) ->
              let distinct =
                List.sort_uniq String.compare type_args
                |> List.length = List.length type_args
              in
              if not distinct then
                record span
                  (Printf.sprintf "type parameters of `%s` must be distinct" type_head)
              else if String.equal type_head "list" || String.equal type_head "map" then
                record span
                  (Printf.sprintf
                     "`%s` is a primitive type: constructors cannot extend it" type_head)
              else
                let unbound =
                  let bound param = List.mem param type_args in
                  let rec free = function
                    | SVar param when not (bound param) -> Some param
                    | SApp (_, inner) -> List.find_map free inner
                    | _ -> None
                  in
                  List.find_map free fields
                in
                (match unbound with
                | Some param ->
                    record span
                      (Printf.sprintf
                         "unbound type variable `%s` in the fields of `%s`: field variables come from the type's parameters"
                         param ctor)
                | None -> (
                    match List.find_map type_shape_problem fields with
                    | Some problem -> record span problem
                    | None ->
                        if
                          List.exists
                            (fun decl ->
                              String.equal decl.type_head type_head && decl.index = index)
                            !constructors
                        then
                          record span
                            (Printf.sprintf
                               "duplicate constructor index %d for type `%s`: a type is closed in its module and two constructors of one type cannot share an index"
                               index type_head)
                        else if
                          List.exists
                            (fun decl ->
                              String.equal decl.ctor_name ctor
                              && List.length decl.field_types = List.length fields)
                            !constructors
                        then
                          record span
                            (Printf.sprintf "duplicate constructor `%s/%d`" ctor
                               (List.length fields))
                        else
                          constructors :=
                            { type_head; type_args; index; ctor_name = ctor;
                              field_types = fields; span; source = module_name }
                            :: !constructors)))
      | Predicate { name; arity; span } ->
          if Hashtbl.mem predicates (name, arity) then
            record span
              (Printf.sprintf "duplicate `:- predicate(%s/%d).`" name arity)
          else Hashtbl.replace predicates (name, arity) span
      | Argument { name; arity; index; typ; mode; span } ->
          if not (Hashtbl.mem predicates (name, arity)) then
            record span
              (Printf.sprintf
                 "argument directive for undeclared relation `%s/%d`" name arity)
          else if index < 1 || index > arity then
            record span
              (Printf.sprintf "argument index %d out of range for `%s/%d`" index
                 name arity)
          else if Hashtbl.mem arguments (name, arity, index) then
            record span
              (Printf.sprintf "duplicate argument declaration at position %d for `%s/%d`"
                 index name arity)
          else if contains_variable typ then
            record span
              (Printf.sprintf
                 "argument %d of `%s/%d` is not ground: relation argument types carry no type variables"
                 index name arity)
          else
            (match type_shape_problem typ with
            | Some problem -> record span problem
            | None -> Hashtbl.replace arguments (name, arity, index) (typ, mode))
      | Determinism { name; arity; det; span } ->
          if not (Hashtbl.mem predicates (name, arity)) then
            record span
              (Printf.sprintf
                 "determinism directive for undeclared relation `%s/%d`" name arity)
          else if Hashtbl.mem determinisms (name, arity) then
            record span
              (Printf.sprintf "duplicate determinism declaration for `%s/%d`" name
                 arity)
          else Hashtbl.replace determinisms (name, arity) det
      | Primitive { name; arity; builtin; span } ->
          if not (Hashtbl.mem predicates (name, arity)) then
            record span
              (Printf.sprintf
                 "primitive directive for undeclared relation `%s/%d`" name arity)
          else if Hashtbl.mem primitives (name, arity) then
            record span
              (Printf.sprintf "duplicate primitive declaration for `%s/%d`" name
                 arity)
          else
            (match Locked_primitive.of_string builtin with
            | None ->
                let known =
                  String.concat ", "
                    (List.map Locked_primitive.to_string Locked_primitive.all)
                in
                record span
                  (Printf.sprintf "unknown builtin `%s`: the compiler knows %s"
                     builtin known)
            | Some builtin -> Hashtbl.replace primitives (name, arity) builtin))
    directives;
  (match !errors with
  | error :: _ -> Error error
  | [] -> (
      let relations = ref [] in
      Hashtbl.iter
        (fun (name, arity) pred_span ->
          let missing_argument =
            List.find_opt
              (fun index -> not (Hashtbl.mem arguments (name, arity, index)))
              (List.init arity (fun index -> index + 1))
          in
          match missing_argument with
          | Some index ->
              record pred_span
                (Printf.sprintf
                   "incomplete declaration of `%s/%d`: position %d has no `:- argument/4` directive"
                   name arity index)
          | None -> (
              match Hashtbl.find_opt determinisms (name, arity) with
              | None ->
                  record pred_span
                    (Printf.sprintf
                       "incomplete declaration of `%s/%d`: no `:- determinism/2` directive"
                       name arity)
              | Some det ->
                  let rargs =
                    List.init arity (fun position ->
                        Hashtbl.find arguments (name, arity, position + 1))
                  in
                  relations := (name, { rargs; rdet = det }) :: !relations))
        predicates;
      List.iter
        (fun (clause : Locked_parse.clause) ->
          let name = clause.head.node.predicate.node in
          let arity = List.length clause.head.node.arguments in
          if not (Hashtbl.mem predicates (name, arity)) then
            record clause.head.span
              (Printf.sprintf
                 "clause for undeclared relation `%s/%d`: declare it with `:- predicate/1`, `:- argument/4`, and `:- determinism/2` first"
                 name arity)
          else if Locked_parse.reserved_builtin_name name then
            record clause.head.span
              (Printf.sprintf
                 "clause for reserved builtin `%s`: aggregates and arithmetic builtins are not library-definable"
                 name)
          else if
            List.exists
              (fun decl -> String.equal decl.ctor_name name)
              !constructors
          then
            record clause.head.span
              (Printf.sprintf
                 "clause for schema constructor `%s`: constructors are patterns, not relations"
                 name)
          else if Hashtbl.mem primitives (name, arity) then
            record clause.head.span
              (Printf.sprintf
                 "clause for `%s/%d`, which is declared a compiler primitive: a relation has clauses or a primitive, never both"
                 name arity))
        clauses;
      (match !errors with
      | error :: _ -> Error error
      | [] ->
          let primitive_list =
            Hashtbl.fold
              (fun (name, _arity) builtin acc -> (name, builtin) :: acc)
              primitives []
            |> List.sort (fun (a, _) (b, _) -> String.compare a b)
          in
          Ok
            { module_name;
              text = source;
              scalars = List.rev !scalars;
              constructors = List.rev !constructors;
              relations = List.rev !relations;
              primitives = primitive_list;
              clauses })))

let parse_schema ~filename ~module_name source =
  match parse_directives ~filename source with
  | Error _ as error -> error
  | Ok (directives, clauses) ->
      build_file ~filename ~module_name ~source directives clauses

(* {1 Resolution} *)

let embedded_text = function
  | "cardano_plutus_v3" -> Some Locked_library_data.cardano_plutus_v3
  | "vesting_datum_v1" -> Some Locked_library_data.vesting_datum_v1
  | "gift_datum_v1" -> Some Locked_library_data.gift_datum_v1
  | "vault_datum_v1" -> Some Locked_library_data.vault_datum_v1
  | "htlc_datum_v1" -> Some Locked_library_data.htlc_datum_v1
  | "campaign_contributor_datum_v1" ->
      Some Locked_library_data.campaign_contributor_datum_v1
  | "crowdfunding_datum_v1" ->
      Some Locked_library_data.crowdfunding_datum_v1
  | "ask_datum_v1" -> Some Locked_library_data.ask_datum_v1
  | "swap_datum_v1" -> Some Locked_library_data.swap_datum_v1
  | "payment_channel_datum_v1" ->
      Some Locked_library_data.payment_channel_datum_v1
  | "uada_datum_v1" -> Some Locked_library_data.uada_datum_v1
  | "ping_pong_state_v1" -> Some Locked_library_data.ping_pong_state_v1
  | "yield_farming_datum_v1" ->
      Some Locked_library_data.yield_farming_datum_v1
  | "listing_datum_v1" -> Some Locked_library_data.listing_datum_v1
  | "escrow_v1" -> Some Locked_library_data.escrow_v1
  | "cu021_htlc_datum_v1" -> Some Locked_library_data.cu021_htlc_datum_v1
  | "cu039_vault_datum_v1" -> Some Locked_library_data.cu039_vault_datum_v1
  | "stablecoin_state_v1" -> Some Locked_library_data.stablecoin_state_v1
  | "cfd_state_v1" -> Some Locked_library_data.cfd_state_v1
  | _ -> None

let embedded name =
  match embedded_text name with
  | None ->
      Error
        { code = "CLOG-E3100";
          span = Syntax.point_span "<embedded>" 1 1;
          message = Printf.sprintf "no embedded library module `%s`" name }
  | Some text ->
      parse_schema
        ~filename:(Printf.sprintf "%s.clog (embedded)" name)
        ~module_name:name text

type resolution =
  | Embedded of string
  | File of string
  | Missing

let resolve_import ~importing_file name =
  let sibling =
    Filename.concat (Filename.dirname importing_file) (name ^ ".clog")
  in
  if
    (try Sys.file_exists sibling with Sys_error _ -> false)
    &&
    try not (Sys.is_directory sibling) with Sys_error _ -> false
  then File sibling
  else if embedded_text name <> None then Embedded name
  else Missing

let read_file path =
  try
    let channel = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr channel)
      (fun () ->
        let length = in_channel_length channel in
        Ok (really_input_string channel length))
  with Sys_error message -> Error message

let load_import ~importing_file name =
  match resolve_import ~importing_file name with
  | Missing -> Ok None
  | Embedded embedded_name -> (
      match embedded embedded_name with
      | Ok file -> Ok (Some file)
      | Error _ as error -> error)
  | File path -> (
      match read_file path with
      | Error message ->
          Error
            { code = "CLOG-E3100";
              span = Syntax.point_span path 1 1;
              message = Printf.sprintf "cannot read `%s`: %s" path message }
      | Ok text -> (
          match parse_schema ~filename:path ~module_name:name text with
          | Ok file -> Ok (Some file)
          | Error _ as error -> error))

(* {1 Instantiation} *)

let rec substitute subst = function
  | SVar param -> (
      match List.assoc_opt param subst with Some typ -> typ | None -> SVar param)
  | SApp (name, arguments) -> SApp (name, List.map (substitute subst) arguments)
  | (SInteger | SString | SNamed _) as ground -> ground

(* Match [decl] against the expected head type: the head names must agree and
   the declaration's parameters bind to ground types. [None] is not an error —
   the caller falls back (datum inference) or reports the mismatch. *)
let instantiate_fields (decl : constructor_decl) (expected : styp) :
    styp list option =
  let actual_arguments =
    match expected with
    | SNamed name when String.equal name decl.type_head -> Some []
    | SApp (name, arguments)
      when String.equal name decl.type_head
           && List.length arguments = List.length decl.type_args ->
        Some arguments
    | _ -> None
  in
  match actual_arguments with
  | None -> None
  | Some arguments ->
      if List.exists contains_variable arguments then None
      else
        let subst = List.combine decl.type_args arguments in
        let fields = List.map (substitute subst) decl.field_types in
        if List.exists contains_variable fields then None else Some fields

(* {1 Compiler primitives (M1)} *)

(* EP-F1 M3: the M1 compiler-primitive table is empty and deleted —
   every imported relation is library clauses over the 10 builtins now. *)

(* {1 Purpose} *)

(* R1: no context. R2: the raw context. Named: one script-info shape. *)
type purpose =
  | Purpose_none
  | Purpose_any
  | Purpose_named of string

type purpose_requirement =
  | Req_any
  | Req_named
  | Req_specific of string

let purpose_allows purpose requirement =
  match (purpose, requirement) with
  | Purpose_none, _ -> false
  | _, Req_any -> true
  | Purpose_any, _ -> false
  | Purpose_named _, Req_named -> true
  | Purpose_named name, Req_specific wanted -> String.equal name wanted

let purpose_equal left right =
  match (left, right) with
  | Purpose_none, Purpose_none | Purpose_any, Purpose_any -> true
  | Purpose_named left, Purpose_named right -> String.equal left right
  | _ -> false

(* M1: every imported relation reads the transaction or the redeemer, hence
   runs in any role — except the own-script identity, whose derivation is
   per-purpose and which requires a narrowed ScriptInfo, and the minting
   purpose head, which reads the MINTING ScriptInfo and requires exactly
   that purpose. *)
let purpose_requirement_of_relation = function
  | "own_script_hash" -> Req_named
  | "mint_policy_id" -> Req_specific "minting_script"
  | _ -> Req_any

(* {1 Checking environment} *)

(* The resolved `:- use_module` imports of one validator, in import order.
   A name that resolves to no file is absent: the checker keeps its
   pre-library behaviour for it, and `compile` refuses it. *)
type env = { modules : schema_file list }

let empty_env = { modules = [] }

let load_env ~importing_file imports =
  let rec load acc = function
    | [] -> Ok { modules = List.rev acc }
    | name :: rest -> (
        match load_import ~importing_file name with
        | Error _ as error -> error
        | Ok None -> load acc rest
        | Ok (Some file) -> load (file :: acc) rest)
  in
  load [] imports

let find_constructor env name arity =
  List.find_map (fun file -> find_constructor_in file name arity) env.modules

let constructors_named env name =
  List.concat_map
    (fun file ->
      List.filter
        (fun decl -> String.equal decl.ctor_name name)
        file.constructors)
    env.modules

let find_relation env name =
  List.find_map (fun file -> find_relation_in file name) env.modules

let find_primitive env name =
  List.find_map (fun file -> find_primitive_in file name) env.modules

let find_scalar env name =
  List.find_map (fun file -> find_scalar_in file name) env.modules

(* R30 (review r28 B1/N1): a nominal with a declared shape — some
   constructor builds this head — is a record, not scalar bytes.
   Scalars and undeclared names are not records. The width walk seeds
   record binders so a string joined to them refuses (a record
   compared against a string can never match). *)
let is_record_head env name =
  List.exists
    (fun file ->
      List.exists
        (fun decl -> String.equal decl.type_head name)
        file.constructors)
    env.modules

(* Flatten a schema type to the checker's nominal reading. Relation
   arguments are ground and flat; type applications (today only
   `maybe(datum)` in head patterns) flatten to their head name — the
   head walk matches the shape structurally instead. *)
let flatten_type = function
  | SInteger -> `Integer
  | SString -> `String
  | SNamed name -> `Named name
  | SApp (name, _) -> `Named name
  | SVar param -> `Named param

(* {1 Checker bridge} *)

(* EP-F1 M3: the schema-signature converters, moved here from
   [Locked_core] so the core depends on nothing. `list(T)` and `map(K,
   V)` are structural in the checker; every other application flattens
   to its head name. *)
let rec ltyp_of_styp = function
  | SInteger -> Locked_core.LInteger
  | SString -> Locked_core.LString
  | SNamed name -> Locked_core.LNamed name
  | SApp ("list", [ element ]) -> Locked_core.LList (ltyp_of_styp element)
  | SApp ("map", [ key; value ]) ->
      Locked_core.LMap (ltyp_of_styp key, ltyp_of_styp value)
  | SApp (name, _) -> Locked_core.LNamed name
  | SVar param -> Locked_core.LNamed param

(* The inverse on ground types: relation argument and constructor field
   types round-trip exactly, so helper-head patterns can read the schema
   type back from a declaration. *)
let rec styp_of_ltyp = function
  | Locked_core.LInteger -> SInteger
  | Locked_core.LString -> SString
  | Locked_core.LNamed name -> SNamed name
  | Locked_core.LList element -> SApp ("list", [ styp_of_ltyp element ])
  | Locked_core.LMap (key, value) -> SApp ("map", [ styp_of_ltyp key; styp_of_ltyp value ])

let lmode_of_schema = function LIn -> Locked_core.LIn | LOut -> Locked_core.LOut

let ldet_of_schema = function
  | LDet -> Locked_core.LDet
  | LSemidet -> Locked_core.LSemidet
  | LMulti -> Locked_core.LMulti
  | LNondet -> Locked_core.LNondet

let signature_of_schema (signature : relation_sig) : Locked_core.signature =
  { sargs =
      List.map
        (fun (typ, mode) -> (ltyp_of_styp typ, lmode_of_schema mode))
        signature.rargs;
    sdet = ldet_of_schema signature.rdet;
  }

let rec string_of_styp = function
  | SInteger -> "integer"
  | SString -> "string"
  | SNamed name -> name
  | SApp (name, arguments) ->
      Printf.sprintf "%s(%s)" name
        (String.concat ", " (List.map string_of_styp arguments))
  | SVar param -> param

(* The element type of a `maybe(...)` field, if this is one. *)
let maybe_element = function
  | SApp ("maybe", [ element ]) -> Some element
  | _ -> None

(* The head name of a type application or named type, if it has one. *)
let head_name = function
  | SNamed name -> Some name
  | SApp (name, _) -> Some name
  | SInteger -> Some "integer"
  | SString -> Some "string"
  | SVar _ -> None
