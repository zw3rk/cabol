(* Residual-closure 2026-10-05, lane AD: the initialized datum-module DIM
   (ABAS-E2279 gate closure).

   [DIM <name> AS <Type> = <Ctx>.Datum] — the locked ABA-27 skeleton's
   datum decode — parses since route landing (QR-A) but was refused by the
   checked routes: the declared type resolved against source TYPE
   declarations only, so a USES-module type reported ABAS-E2201
   (basic_type_check.resolve_type_from_registry) and every other
   initialized shape hit the unconditional ABAS-E2279 gate
   (basic_check.check_item, Dim_init case).

   This pass closes the gate the additive way. It runs at the head of
   [Basic_check.check] and lowers the sanctioned form by rewriting it into
   the surface's EXISTING datum decode — [WITH DATUM AS <record>] — with
   the record SYNTHESIZED from the mined datum-module set (Family_datums,
   the lane D-S library; 135 mined modules — K3 resolved the karda side in
   R1 and extended the set by nothing, so this lane re-provisions
   nothing). After the rewrite the checked core is exactly the shape the
   WITH-DATUM routes already own (the lane T-A signer+fence route, the
   lane D-A continuation reads, the lane V-A value predicates), so the
   lowering reuses the substrate unchanged and inherits its fail-closed
   semantics: the own-datum decode pins Constr tag 0 and decodes every
   declared field positionally.

   Laws (all fail closed, located at the DIM or the offending USES line):

   - The form fires only as the FIRST body item of a SPENDING validator
     whose purpose line declared a CONTEXT (the locked ABA-27 skeleton
     shape); the initializer must read the context datum
     ([<Ctx>.Datum]). Every other initialized-DIM shape keeps the
     sharpened ABAS-E2279 gate.
   - The declared type must NOT be source-declared (a source RECORD keeps
     the existing spellings and gates) and must resolve through the
     program's USES lines: the first USES module whose mined schema
     records a constructor of that name (case-insensitive) supplies the
     shape. USES order is the import-order shadowing law.
   - ABAS-E2285: a USES line names a module the mined set does not carry.
   - ABAS-E2286: every USES module that could declare the type is mined
     but shape-unrecorded (the D-S law keeps an empty constructors list
     where no unit record pins a field list — never a fabricated shape).
   - ABAS-E2287: no USES module declares the type.
   - ABAS-E2289: the declared constructor's recorded Constr tag is not 0
     (the own-datum decode surface has no tag spelling).
   - ABAS-E2288: a recorded field type is outside the decode surface
     (byte-typed and integer-typed fields only: Integer, ByteString,
     PaymentKeyHash, PosixTime).

   The pass is total and pure: programs without the form come back
   unchanged; no parse or format route sees the rewrite (it lives inside
   check), so parse trees, format round trips and the corpus parse sweep
   are untouched. *)

open Syntax
open Syntax_ast

type error = Syntax.error

let ( let* ) = Result.bind

let error_at span code message = Error { code; message; span }

let key = String.lowercase_ascii

let datatype_is_source_declared (declared : type_name)
    (type_declarations : type_declaration list) =
  List.exists
    (fun (declaration : type_declaration) ->
      let name =
        match declaration.node with
        | Enum (name, _) | Record (name, _) | Constr (name, _, _)
        | List (name, _, _, _) -> name
      in
      String.equal (key name.spelling) (key declared.spelling))
    type_declarations

(* The mined field types the datum decode surface lowers (the lane D-A /
   T-A field laws: byte-typed and integer-typed fields only). *)
let field_type_spelling (ftype : Family_datums.plutus_type) =
  match ftype with
  | Family_datums.T_int -> Some "Integer"
  | Family_datums.T_bytes -> Some "ByteString"
  | Family_datums.T_pub_key_hash -> Some "PaymentKeyHash"
  | Family_datums.T_posix_time -> Some "PosixTime"
  | _ -> None

type resolution = {
  declared_spelling : string;
      (* The artifact's spelling — the synthesized record is declared under
         the name the DIM wrote, so the WITH AS line (and every diagnostic)
         spells what the source spelled. *)
  module_name : string;
  constructor_name : string;
  fields : record_field list;
}

(* Synthesize the record fields from one mined constructor. A recorded
   field type outside the decode surface refuses, located at the DIM's
   type position (the module set carries no positions; the message names
   the module, the field, and the recorded type). *)
let fields_of_constructor ~(declared : type_name) (schema : Family_datums.schema)
    (constructor : Family_datums.constructor) : (record_field list, error) result =
  let mapped : (record_field, error) result list =
    List.map
      (fun (mined : Family_datums.field) ->
        match field_type_spelling mined.ftype with
        | None ->
            Error
              { code = "ABAS-E2288";
                span = declared.span;
                message =
                  Printf.sprintf
                    "module %S records datum field %S with type %s, outside \
                     the datum decode surface; the mined field types the \
                     datum routes lower are Integer, ByteString, \
                     PaymentKeyHash, and PosixTime"
                    schema.module_name mined.fname
                    (Family_datums.type_to_string mined.ftype) }
        | Some spelling ->
            Ok
              ({ name = { spelling = mined.fname; span = declared.span };
                 type_name = { spelling; span = declared.span };
                 span = declared.span }
              : record_field))
      constructor.cfields
  in
  let rec collect reversed = function
    | [] -> Ok (List.rev reversed)
    | Ok field :: rest -> collect (field :: reversed) rest
    | Error error :: _ -> Error error
  in
  collect [] mapped

(* Resolve [declared] through the program's USES lines against the mined
   module set. [Ok None] = "not this pass's form" (source-declared type or
   nothing to resolve against: the existing spellings and gates keep it);
   [Error] = the located module-set refusals. *)
let resolve_type ~uses ~(loaded_modules : Basic_module.loaded list)
    ~(declared : type_name) (type_declarations : type_declaration list) :
    (resolution option, error) result =
  if datatype_is_source_declared declared type_declarations then Ok None
  else if
    List.exists
      (fun name -> String.equal name (key declared.spelling))
      Basic_type_check.builtin_type_names
  then Ok None
      (* A built-in type never resolves through the module set; the check
         gate keeps it. *)
  else
    let declared_key = key declared.spelling in
    (* EP-ADABASIC M3: a module file's RECORD beats the mined set (first
       USES module wins). Only RECORDs resolve DIMs; a CONSTR-typed DIM
       keeps the mined-or-unknown path below. *)
    match Basic_module.find_record loaded_modules declared.spelling with
    | Some
        ( loaded,
          { node = Record ((record_name : identifier), fields); _ } ) ->
        Ok
          (Some
             { declared_spelling = declared.spelling;
               module_name = loaded.Basic_module.module_name;
               constructor_name = record_name.spelling;
               fields })
    | Some _ | None -> (
    let open Family_datums in
    let declared_shape =
      List.find_map
        (fun (use : identifier) ->
          match find use.spelling with
          | Some schema -> (
              match
                List.find_opt
                  (fun constructor ->
                    String.equal (key constructor.cname) declared_key)
                  schema.constructors
              with
              | Some constructor -> Some (schema, constructor)
              | None -> None)
          | None -> None)
        uses
    in
    match declared_shape with
    | Some (schema, constructor) -> (
        if constructor.ctag <> 0 then
          error_at declared.span "ABAS-E2289"
            (Printf.sprintf
               "module %S records %S with Constr tag %d; the datum decode \
                surface lowers the tag-0 record (the own-datum decode has no \
                tag spelling)"
               schema.module_name constructor.cname constructor.ctag)
        else
          match fields_of_constructor ~declared schema constructor with
          | Error error -> Error error
          | Ok fields ->
              Ok
                (Some
                   { declared_spelling = declared.spelling;
                     module_name = schema.module_name;
                     constructor_name = constructor.cname;
                     fields }))
    | None -> (
        (* Nothing resolved: name the sharpest defect the USES lines
           carry. EP-ADABASIC M3: nowhere-USES (ABAS-E2285) is reported
           up front by module loading, so every use here is file-backed
           or mined; file-backed uses skip the mined-only defects below. *)
        let file_backed (use : identifier) =
          List.exists
            (fun loaded ->
              String.equal
                (key loaded.Basic_module.module_name)
                (key use.spelling))
            loaded_modules
        in
        let shapeless =
          List.find_opt
            (fun (use : identifier) ->
              (not (file_backed use))
              &&
              match find use.spelling with
              | Some schema -> schema.constructors = []
              | None -> false)
            uses
        in
        match shapeless with
        | Some use -> (
            match find use.spelling with
            | Some schema ->
                error_at use.span "ABAS-E2286"
                  (Printf.sprintf
                     "USES datum module %S is mined but shape-unrecorded \
                      (no corpus unit record pins a field list for it, so \
                      the module set records no shape — mined, never \
                      invented)"
                     schema.module_name)
            | None -> Ok None)
        | None ->
            if uses = [] then Ok None
              (* No USES lines: the type is simply unknown to the
                 program — the pre-existing ABAS-E2201 route reports
                 it. *)
            else
              error_at declared.span "ABAS-E2287"
                (Printf.sprintf
                   "type %S is not declared by the USES datum modules (a \
                    datum-module DIM resolves its record against the USES \
                    module files, then the mined module set; no module \
                    file declares the RECORD and no mined module records \
                    a constructor of this name)"
                   declared.spelling)))

(* The initializer must read the purpose line's context datum:
   [<Ctx>.Datum] (the locked skeleton spelling; the language is
   case-insensitive). *)
let is_context_datum_read (context : identifier) (init_expr : expr) =
  match init_expr.node with
  | Field_projection (receiver, field) -> (
      match receiver.node with
      | Identifier owner ->
          String.equal (key field.spelling) "datum"
          && String.equal (key owner.spelling) (key context.spelling)
      | _ -> false)
  | _ -> false

(* Rewrite the DIM scope's qualified field reads ([ClaimDatum.Beneficiary])
   into the opened record field names ([Beneficiary]) the WITH-DATUM form
   binds — the exact shape the WITH routes resolve against their planned
   binders. The rewrite is lexical and dies at the block end; nested blocks
   are traversed. An unknown field refuses with the record checker's own
   unknown-field code, located at the field (the DIM name itself is not a
   core binding — the decode opens the fields, exactly like WITH DATUM). *)
let rewrite_scope ~record_name dim_key (fields : record_field list)
    (items : item list) :
    (item list, error) result =
  let field_for_spelling spelling =
    List.find_opt
      (fun (candidate : record_field) ->
        String.equal (key candidate.name.spelling) (key spelling))
      fields
  in
  let rec rewrite_expr (expression : expr) : (expr, error) result =
    match expression.node with
    | Field_projection (receiver, field) -> (
        match receiver.node with
        | Identifier owner when String.equal (key owner.spelling) dim_key -> (
            match field_for_spelling field.spelling with
            | Some field_record ->
                Ok { node = Identifier field_record.name; span = expression.span }
            | None ->
                error_at field.span "ABAS-E2218"
                  (Printf.sprintf "unknown field %S in datum record %S"
                     field.spelling record_name))
        | _ ->
            let* receiver = rewrite_expr receiver in
            Ok
              { expression with
                node = Field_projection (receiver, field) })
    | Call (name, arguments) ->
        let rec walk_arguments = function
          | [] -> Ok []
          | argument :: rest ->
              let* argument = rewrite_expr argument in
              let* rest = walk_arguments rest in
              Ok (argument :: rest)
        in
        let* arguments = walk_arguments arguments in
        Ok { expression with node = Call (name, arguments) }
    | Parenthesized inner ->
        let* inner = rewrite_expr inner in
        Ok { expression with node = Parenthesized inner }
    | Unary (operator, inner) ->
        let* inner = rewrite_expr inner in
        Ok { expression with node = Unary (operator, inner) }
    | Binary (operator, left, right) ->
        let* left = rewrite_expr left in
        let* right = rewrite_expr right in
        Ok { expression with node = Binary (operator, left, right) }
    | Membership (left, right) ->
        let* left = rewrite_expr left in
        let* right = rewrite_expr right in
        Ok { expression with node = Membership (left, right) }
    | Integer _ | Boolean _ | String _ | Identifier _ | Transaction_outputs _ ->
        Ok expression
  and rewrite_statement (statement : statement) : (statement, error) result =
    match statement.node with
    | Require condition ->
        let* condition = rewrite_expr condition in
        Ok { statement with node = Require condition }
    | Assign (name, value) ->
        let* value = rewrite_expr value in
        Ok { statement with node = Assign (name, value) }
    | Compute (name, type_name, value) ->
        let* value = rewrite_expr value in
        Ok { statement with node = Compute (name, type_name, value) }
    | Sum_into (value, name) ->
        let* value = rewrite_expr value in
        Ok { statement with node = Sum_into (value, name) }
    | If (condition, then_block, else_block) ->
        let* condition = rewrite_expr condition in
        let* then_block = rewrite_block then_block in
        let* else_block = rewrite_block else_block in
        Ok { statement with node = If (condition, then_block, else_block) }
    | Select (scrutinee, cases, otherwise) ->
        let* scrutinee = rewrite_expr scrutinee in
        let rec walk_cases = function
          | [] -> Ok []
          | (arm : case_arm) :: rest ->
              let* body = rewrite_block arm.body in
              let* rest = walk_cases rest in
              Ok ({ arm with body } :: rest)
        in
        let* cases = walk_cases cases in
        let* otherwise =
          match otherwise with
          | None -> Ok None
          | Some (arm : default_arm) ->
              let* body = rewrite_block arm.body in
              Ok (Some { arm with body })
        in
        Ok { statement with node = Select (scrutinee, cases, otherwise) }
    | For_each (name, iterable, body) ->
        let* iterable = rewrite_expr iterable in
        let* body = rewrite_block body in
        Ok { statement with node = For_each (name, iterable, body) }
    | With_as (path, type_name, body) ->
        let* path = rewrite_expr path in
        let* body = rewrite_block body in
        Ok { statement with node = With_as (path, type_name, body) }
    | Match_as (path, arms, default) ->
        let* path = rewrite_expr path in
        let rec walk_arms = function
          | [] -> Ok []
          | (arm : match_arm) :: rest ->
              let* body = rewrite_block arm.body in
              let* rest = walk_arms rest in
              Ok ({ arm with body } :: rest)
        in
        let* arms = walk_arms arms in
        let* default_body = rewrite_block default.body in
        Ok
          { statement with
            node = Match_as (path, arms, { default with body = default_body }) }
    | Accept | Reject _ -> Ok statement
  and rewrite_block (block : block) : (block, error) result =
    let* items = rewrite_items block.items in
    Ok { block with items }
  and rewrite_items items =
    let rec walk acc = function
      | [] -> Ok (List.rev acc)
      | Declaration declaration :: rest -> walk (Declaration declaration :: acc) rest
      | Statement statement :: rest -> (
          match rewrite_statement statement with
          | Error error -> Error error
          | Ok statement -> walk (Statement statement :: acc) rest)
    in
    walk [] items
  in
  rewrite_items items

type validator_change = {
  injected : type_declaration;
  validator : Syntax_ast.validator;
}

(* Lower one validator's leading datum-module DIM, if it is the sanctioned
   shape. [Ok None] = unchanged validator. The gate classification covers
   the validator's FIRST initialized DIM wherever it sits: a module-
   resolvable type whose shape is not the sanctioned decode refuses with
   the sharpened ABAS-E2279 gate (never the misleading ABAS-E2201 "unknown
   type" — the USES modules DO declare it); source-declared types and
   USES-less programs keep their existing routes. *)
let gate_message =
  "initialized DIM has no checked lowering for this shape; the sanctioned \
   datum form is `DIM <name> AS <type> = <Ctx>.Datum` as the first body \
   item of a SPENDING validator whose USES module declares <type>"

let first_dim_init items =
  List.find_map
    (function
      | Declaration ({ node = Dim_init _; _ } as declaration) -> Some declaration
      | _ -> None)
    items

let expand_validator ~uses ~(loaded_modules : Basic_module.loaded list)
    ~type_declarations ~(validator : Syntax_ast.validator) :
    (validator_change option, error) result =
  match first_dim_init validator.items with
  | None -> Ok None
  | Some ({ node = Dim_init (name, declared, init_expr); span = dim_span; _ }
          as declaration) -> (
      if datatype_is_source_declared declared type_declarations then Ok None
      else
        let dim_key = key name.spelling in
        match
          resolve_type ~uses ~loaded_modules ~declared type_declarations
        with
        | Error error -> Error error
        | Ok None -> Ok None
        | Ok Some resolution -> (
            (* EP-ADABASIC M1: a datum DIM needs SPENDING. A resolved
               type under any other purpose reports the table refusal,
               never the shape gate. *)
            let core_purpose =
              match validator.purpose with
              | None -> Some None
              | Some Syntax_ast.Any -> Some (Some Basic_core.Any)
              | Some Syntax_ast.Spending -> None
              | Some Syntax_ast.Minting -> Some (Some Basic_core.Minting)
              | Some Syntax_ast.Certifying -> Some (Some Basic_core.Certifying)
              | Some Syntax_ast.Rewarding -> Some (Some Basic_core.Rewarding)
              | Some Syntax_ast.Voting -> Some (Some Basic_core.Voting)
              | Some Syntax_ast.Proposing -> Some (Some Basic_core.Proposing)
              | Some (Syntax_ast.Unsupported_purpose _) -> None
            in
            (* EP-ADABASIC M4: the Datum requirement comes from the
               shipped module. *)
            let datum_requirement =
              match Basic_purpose_read.of_context_field "datum" with
              | Some requirement -> requirement
              | None -> Basic_purpose_read.Named Basic_core.Spending
            in
            match core_purpose with
            | Some validator_purpose ->
                Error
                  (Basic_purpose_read.refuse dim_span ~validator_purpose
                     ~read:"DIM … = … .Datum" datum_requirement)
            | None ->
            let sanctioned_shape =
              validator.purpose = Some Spending
              && (match validator.context with
                  | Some context -> is_context_datum_read context init_expr
                  | None -> false)
              &&
              (match validator.items with
               | Declaration first :: _ -> first == declaration
               | _ -> false)
            in
            if not sanctioned_shape then
              error_at dim_span "ABAS-E2279" gate_message
            else
              match
                rewrite_scope ~record_name:resolution.declared_spelling dim_key
                  resolution.fields
                  (List.tl validator.items)
              with
              | Error error -> Error error
              | Ok rewritten ->
                  let with_as =
                    Statement
                      { leading = []; trailing = None;
                        node =
                          With_as
                            ( { node =
                                  Identifier
                                    { spelling = "DATUM"; span = init_expr.span };
                                span = init_expr.span },
                              { spelling = resolution.declared_spelling;
                                span = declared.span },
                              { items = rewritten; span = dim_span } );
                        span = dim_span }
                  in
                  Ok
                    (Some
                       { injected =
                           { node =
                               Record
                                 ( { spelling = resolution.declared_spelling;
                                     span = declared.span },
                                   resolution.fields );
                             span = declared.span };
                         validator =
                           { validator with items = [ with_as ] } })))
  (* Unreachable — [first_dim_init] only ever yields [Dim_init]
     declarations — but required for exhaustiveness ([declaration_node]
     also carries [Dim]/[Let]/[Const]/[Typed_const]), so the remaining
     constructors are enumerated explicitly: a future constructor fails
     the build here instead of silently passing through a wildcard. *)
  | Some { node = Dim _ | Let _ | Const _ | Typed_const _; _ } -> Ok None

let declaration_name (declaration : type_declaration) =
  match declaration.node with
  | Enum (name, _) | Record (name, _) | Constr (name, _, _)
  | List (name, _, _, _) ->
      key name.spelling

(* Merge the synthesized records into the program's declarations. Two
   validators DIMming one spelling to two different modules' shapes is the
   existing duplicate-type defect, located at the second spelling (never a
   silent last-write). Two validators DIMming the SAME spelling to the
   SAME mined shape merge as one declaration: their synthesized records
   differ only in spans (each DIM carries its own declaration span), so
   the comparison is shape-relevant fields only — the record's name
   spelling and the ordered (field spelling, type spelling) pairs — never
   spans. Case-differing spellings of one name stay the duplicate-type
   refusal (the surface's own case-folded-duplicate law). *)
let same_shape (a : type_declaration) (b : type_declaration) =
  match (a.node, b.node) with
  | Record (name_a, fields_a), Record (name_b, fields_b) ->
      String.equal name_a.spelling name_b.spelling
      && List.length fields_a = List.length fields_b
      && List.for_all2
           (fun (x : record_field) (y : record_field) ->
             String.equal x.name.spelling y.name.spelling
             && String.equal x.type_name.spelling y.type_name.spelling)
           fields_a fields_b
      (* Injections are always records; any other pair keeps the exact
         structural comparison (fail closed). *)
  | _ -> a = b

let merge_injections (declarations : type_declaration list)
    (injections : type_declaration list) : (type_declaration list, error) result
  =
  List.fold_left
    (fun acc (declaration : type_declaration) ->
      match acc with
      | Error error -> Error error
      | Ok declarations -> (
          let name_key = declaration_name declaration in
          match
            List.find_opt
              (fun (existing : type_declaration) ->
                String.equal (declaration_name existing) name_key)
              declarations
          with
          | Some existing when same_shape existing declaration ->
              Ok declarations
          | Some _ ->
              let name =
                match declaration.node with
                | Record (name, _) -> name
                | Enum (name, _) | Constr (name, _, _) | List (name, _, _, _) ->
                    name
              in
              error_at name.span "ABAS-E2213"
                (Printf.sprintf
                   "duplicate or case-folded type name %S (two validators \
                    DIM this datum type under spellings that collide \
                    case-insensitively; one case-folded name carries one \
                    declaration — spell the type identically in every \
                    validator to share the mined shape)"
                   name.spelling)
          | None -> Ok (declarations @ [ declaration ])))
    (Ok declarations) injections

let expand ?(filename : string option) (program : Syntax_ast.program) :
    (Syntax_ast.program, error) result =
  (* EP-ADABASIC M3: load every USES module first (nowhere names fail
     here, at the USES line), then merge their CONSTRs/FUNCTIONs. *)
  match Basic_module.load ~filename program.uses with
  | Error error -> Error error
  | Ok loaded_modules -> (
      let program = Basic_module.merge program loaded_modules in
      let type_declarations = program.type_declarations in
      let rec walk injections reversed = function
        | [] -> Ok (List.rev injections, List.rev reversed)
        | validator :: rest -> (
            match
              expand_validator ~uses:program.uses ~loaded_modules ~type_declarations
                ~validator
            with
        | Error error -> Error error
        | Ok None -> walk injections (validator :: reversed) rest
        | Ok Some { injected; validator } ->
            walk (injected :: injections) (validator :: reversed) rest)
  in
  match walk [] [] program.validators with
  | Error error -> Error error
  | Ok ([], validators) -> Ok { program with validators }
  | Ok (injections, validators) -> (
      match merge_injections type_declarations injections with
      | Error error -> Error error
      | Ok type_declarations ->
          Ok { program with type_declarations; validators }))
