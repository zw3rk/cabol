(* EP-F1 M1 — the locked head walks, moved out of [Locked_surface]:
   the schema-driven entry-context walk (which also returns the clause's
   purpose), the declared-datum pattern walk, the pre-library inference
   fallback, and the purpose gate for body calls. *)

open Locked_core

let ( let* ) = Result.bind

(* {2 Head walks} *)

(* A datum-constructor application inside a `just(...)` position: variable
   fields bind at the head and pin their types by use across the file (the
   datum module is an imported name, not yet a resolvable schema product —
   CLG-15); `pkh('…')` constants pin their field to payment_key_hash. *)
let rec walk_datum_term (schema : Locked_core.schema_state) (env : Locked_core.var_env)
    (constructor : string) (position : int) (term : Syntax.term Syntax.located) :
    (Locked_typed.pattern, Locked_core.locked_error) result =
  let open Syntax in
  match term.node with
  | Variable "_" -> Ok Locked_typed.P_ignore
  | Variable field_name ->
      let key = (constructor, position) in
      if not (Hashtbl.mem env.var_origins field_name) then (
        Hashtbl.replace env.var_origins field_name (Datum_field key);
        env.bound <- StringSet.add field_name env.bound;
        match Hashtbl.find_opt schema.datum_fields key with
        | Some (pinned, _) -> ignore (Hashtbl.replace env.var_types field_name pinned)
        | None -> ());
      Ok (Locked_typed.P_var { name = field_name; typ = None; span = term.span })
  | Integer_literal value -> Ok (Locked_typed.P_int { value; span = term.span })
  | String_literal value -> Ok (Locked_typed.P_string { value; span = term.span })
  | Atom value -> Ok (Locked_typed.P_atom { value; span = term.span })
  | Compound { name; arguments = [ inner ]; _ } when name.node = "pkh" -> (
      let* typ = pkh_literal_type inner in
      let* () = pin_datum_field schema (constructor, position) typ term.span in
      match inner.node with
      | Atom value -> Ok (Locked_typed.P_pkh { value; span = term.span })
      | _ ->
          (* [pkh_literal_type] accepted, so the literal is a quoted atom. *)
          assert false)
  | Compound { name; arguments; _ } ->
      if not (is_lower_name name.node) then
        Error
          (err "CLOG-E3007" name.span
             (Printf.sprintf "invalid datum constructor name `%s`" name.node))
      else
        let* fields =
          List.fold_left
            (fun result (index, argument) ->
              let* patterns = result in
              let* pattern = walk_datum_term schema env name.node index argument in
              Ok (pattern :: patterns))
            (Ok [])
            (List.mapi (fun index argument -> (index, argument)) arguments)
        in
        Ok
          (Locked_typed.P_unresolved
             { ctor = name.node; fields = List.rev fields; span = term.span })

(* EP-F1 M1 — the schema-driven head walks.
   |
   |  The exported validator's head pattern is checked against the declared
   |  constructors of the resolved imports: `script_context/3`, the declared
   |  purpose shapes, `just/1`/`nothing/0`, and the datum constructors of
   |  resolved datum modules. Arities, indices, and field types come from
   |  the declarations; the shape names (`script_context`, `just`,
   |  `nothing`, `maybe`, `pkh`) and the purpose-field position are the
   |  locked V3 surface itself, which the checker owns.
   |
   |  A validator states its purpose by what it unifies the script info
   |  with: `_` (or a variable) for the whole context is [Purpose_none];
   |  a variable or `_` for the script info is [Purpose_any]; a declared
   |  purpose shape is [Purpose_named]. The walk returns the purpose the
   |  clause's body is checked under.
   |
   |  A (constructor, arity) the resolved modules do not declare keeps the
   |  pre-library inference walk ([walk_datum_term]), so an unresolvable
   |  datum module changes nothing at `check`. *)

(* Field types of [decl] at use site [expected]. A declaration whose head
   names the expected type instantiates its parameters; a parameter-free
   declaration under another head (a datum constructor under the opaque
   `datum`) is used as-is; anything else falls back to inference. *)
let datum_field_types (decl : Locked_schema.constructor_decl)
    (expected : Locked_schema.styp) : Locked_schema.styp list option =
  match Locked_schema.instantiate_fields decl expected with
  | Some fields -> Some fields
  | None ->
      if decl.Locked_schema.type_args = [] then Some decl.Locked_schema.field_types
      else None

let rec walk_datum_pattern ~(schema_env : Locked_schema.env) ~(schema : Locked_core.schema_state)
    (env : Locked_core.var_env) (origin : string * int) (expected : Locked_schema.styp)
    (term : Syntax.term Syntax.located) :
    (Locked_typed.pattern, Locked_core.locked_error) result =
  let open Syntax in
  let inference_fallback name arguments =
    let* fields =
      List.fold_left
        (fun result (index, argument) ->
          let* patterns = result in
          let* pattern = walk_datum_term schema env name index argument in
          Ok (pattern :: patterns))
        (Ok [])
        (List.mapi (fun index argument -> (index, argument)) arguments)
    in
    Ok
      (Locked_typed.P_unresolved
         { ctor = name; fields = List.rev fields; span = term.span })
  in
  match term.node with
  | Variable name ->
      if String.equal name "_" then Ok Locked_typed.P_ignore
      else (
        env.bound <- StringSet.add name env.bound;
        let typ = Locked_schema.ltyp_of_styp expected in
        let* () = pin_variable schema env name typ term.span in
        Ok (Locked_typed.P_var { name; typ = Some typ; span = term.span }))
  | Integer_literal value -> (
      match expected with
      | Locked_schema.SInteger -> Ok (Locked_typed.P_int { value; span = term.span })
      | _ ->
          Error
            (err "CLOG-E3010" term.span
               (Printf.sprintf "integer literal in a datum field of type %s"
                  (Locked_schema.string_of_styp expected))))
  | String_literal value -> (
      let flat =
        match Locked_schema.flatten_type expected with
        | `Integer -> "integer"
        | `String -> "string"
        | `Named name -> name
      in
      match hex_literal_problem flat value with
      | Some problem ->
          let code =
            if String.equal flat "payment_key_hash" then "CLOG-E3011"
            else "CLOG-E3014"
          in
          Error (err code term.span problem)
      | None ->
          Ok
            (Locked_typed.P_string
               { value = literal_payload flat value; span = term.span }))
  | Atom value -> (
      (* EP-F1 M3: a bare atom in a declared position is a 0-arity
         constructor when one is declared (`closed`, `neg_inf`); an
         undeclared atom keeps the lenient reading — except in a
         payment_key_hash field (FAM-2/LD-D4: a free atom is never a key). *)
      match Locked_schema.find_constructor schema_env value 0 with
      | Some decl -> (
          match datum_field_types decl expected with
          | Some [] ->
              Ok
                (Locked_typed.P_constr
                   { ctor = decl.Locked_schema.ctor_name;
                     index = decl.Locked_schema.index;
                     type_head = decl.Locked_schema.type_head;
                     fields = [];
                     span = term.span;
                   })
          | _ -> Ok (Locked_typed.P_atom { value; span = term.span }))
      | None -> (
          match Locked_schema.flatten_type expected with
          | `Named "payment_key_hash" ->
              Error
                (err "CLOG-E3012" term.span
                   (Printf.sprintf
                      "free atom `%s` in a payment_key_hash datum field: a key \
                       field takes only pkh('56-hex') or a declared key \
                       variable (FAM-2/LD-D4)"
                      value))
          | _ -> Ok (Locked_typed.P_atom { value; span = term.span })))
  | Compound { name; arguments = [ _inner ]; _ } when String.equal name.node "pkh" ->
      (* The `pkh/1` typed constant keeps its pre-library reading
         everywhere: a validated literal pinning its field by use. *)
      walk_datum_term schema env (fst origin) (snd origin) term
  | Compound { name; arguments; _ } -> (
      let found = List.length arguments in
      match Locked_schema.find_constructor schema_env name.node found with
      | None -> inference_fallback name.node arguments
      | Some decl -> (
          match datum_field_types decl expected with
          | None -> inference_fallback name.node arguments
          | Some fields ->
              let* patterns =
                List.fold_left
                  (fun result (index, (argument, field)) ->
                    let* collected = result in
                    let* pattern =
                      walk_datum_pattern ~schema_env ~schema env
                        (decl.Locked_schema.ctor_name, index) field argument
                    in
                    Ok (pattern :: collected))
                  (Ok [])
                  (List.mapi
                     (fun index pair -> (index, pair))
                     (List.combine arguments fields))
              in
              Ok
                (Locked_typed.P_constr
                   { ctor = decl.Locked_schema.ctor_name;
                     index = decl.Locked_schema.index;
                     type_head = decl.Locked_schema.type_head;
                     fields = List.rev patterns;
                     span = term.span;
                   })))

let walk_entry_context ~(schema_env : Locked_schema.env) ~(schema : Locked_core.schema_state)
    (env : Locked_core.var_env) (argument : Syntax.term Syntax.located) :
    (Locked_schema.purpose * Locked_typed.pattern, Locked_core.locked_error) result =
  let open Syntax in
  let bind_position name typ span =
    if String.equal name "_" then Ok ()
    else (
      env.bound <- StringSet.add name env.bound;
      pin_variable schema env name typ span)
  in
  let arity_message (decl : Locked_schema.constructor_decl) found =
    let arity = List.length decl.Locked_schema.field_types in
    Printf.sprintf "schema constructor `%s` carries exactly %d field%s (%s %d/%d), found %d"
      decl.Locked_schema.ctor_name arity
      (if arity = 1 then "" else "s")
      decl.Locked_schema.type_head decl.Locked_schema.index arity found
  in
  (* A field of a declared shape whose type is opaque here (scalars,
     integers, undeclared names): a variable position, bound at the
     declared type. G2 (lane 91): the redeemer position additionally
     takes a string literal, the head-spelled FC02 hello message; every
     other opaque position keeps the E3007 variable-only refusal. *)
  let is_redeemer_position = function
    | Locked_schema.SNamed name -> String.equal name "redeemer"
    | _ -> false
  in
  let opaque_field_walk shape_name field_no expected field =
    match field.node with
    | Variable "_" -> Ok Locked_typed.P_ignore
    | Variable name ->
        let typ = Locked_schema.ltyp_of_styp expected in
        let* () = bind_position name typ field.span in
        Ok (Locked_typed.P_var { name; typ = Some typ; span = field.span })
    | String_literal value when is_redeemer_position expected -> (
        match hex_literal_problem "redeemer" value with
        | Some problem -> Error (err "CLOG-E3011" field.span problem)
        | None ->
            Ok
              (Locked_typed.P_string
                 { value = literal_payload "redeemer" value; span = field.span }))
    | _ ->
        Error
          (err "CLOG-E3007" field.span
             (Printf.sprintf "%s field %d (%s) is a variable position" shape_name
                field_no
                (Locked_schema.string_of_styp expected)))
  in
  (* The datum-option walk for a `maybe(...)` field of a purpose shape. *)
  let datum_option_walk shape_name field_no element datum_option =
    match datum_option.node with
    | Variable "_" -> Ok Locked_typed.P_ignore
    | Variable value ->
        let typ = Locked_schema.ltyp_of_styp (Locked_schema.SApp ("maybe", [ element ])) in
        let* () = bind_position value typ datum_option.span in
        Ok (Locked_typed.P_var { name = value; typ = Some typ; span = datum_option.span })
    | Atom "nothing" -> (
        match Locked_schema.find_constructor schema_env "nothing" 0 with
        | Some decl when String.equal decl.Locked_schema.type_head "maybe" ->
            Ok
              (Locked_typed.P_constr
                 { ctor = decl.Locked_schema.ctor_name;
                   index = decl.Locked_schema.index;
                   type_head = decl.Locked_schema.type_head;
                   fields = [];
                   span = datum_option.span;
                 })
        | _ ->
            Error
              (err "CLOG-E3007" datum_option.span
                 "`nothing` is not a declared `maybe` shape in the imported schema modules"))
    | Atom other ->
        Error
          (err "CLOG-E3007" datum_option.span
             (Printf.sprintf
                "`%s` is not a locked datum-option constructor: the datum option is `just(datum)`, `nothing`, or an ignored variable (CLG-04)"
                other))
    | Compound { name; arguments = [ datum ]; _ } when String.equal name.node "just" -> (
        match Locked_schema.find_constructor schema_env "just" 1 with
        | Some decl when String.equal decl.Locked_schema.type_head "maybe" -> (
            let* inner =
              match
                Locked_schema.instantiate_fields decl
                  (Locked_schema.SApp ("maybe", [ element ]))
              with
              | Some [ instantiated ] ->
                  walk_datum_pattern ~schema_env ~schema env ("__just__", 0)
                    instantiated datum
              | _ -> walk_datum_term schema env "__just__" 0 datum
            in
            Ok
              (Locked_typed.P_constr
                 { ctor = decl.Locked_schema.ctor_name;
                   index = decl.Locked_schema.index;
                   type_head = decl.Locked_schema.type_head;
                   fields = [ inner ];
                   span = datum_option.span;
                 }))
        | _ ->
            Error
              (err "CLOG-E3007" datum_option.span
                 "`just/1` is not a declared `maybe` shape in the imported schema modules"))
    | Compound { name; _ } ->
        Error
          (err "CLOG-E3007" datum_option.span
             (Printf.sprintf
                "`%s` is not a locked datum-option constructor: the datum option is `just(datum)`, `nothing`, or an ignored variable (CLG-04)"
                name.node))
    | _ ->
        Error
          (err "CLOG-E3007" datum_option.span
             (Printf.sprintf
                "%s field %d is a datum option: `just(datum)`, `nothing`, or an ignored variable (CLG-04)"
                shape_name field_no))
  in
  let purpose_walk script_info_ty purpose =
    match purpose.node with
    | Variable "_" -> Ok (Locked_schema.Purpose_any, Locked_typed.P_ignore)
    | Variable value ->
        let typ = Locked_schema.ltyp_of_styp script_info_ty in
        let* () = bind_position value typ purpose.span in
        Ok
          ( Locked_schema.Purpose_any,
            Locked_typed.P_var { name = value; typ = Some typ; span = purpose.span } )
    | Atom other ->
        Error
          (err "CLOG-E3007" purpose.span
             (Printf.sprintf
                "bare atom `%s` is not a declared purpose shape: the purpose is one of the declared `script_info` shapes or an ignored variable"
                other))
    | Compound { name; arguments; _ } -> (
        let found = List.length arguments in
        match Locked_schema.find_constructor schema_env name.node found with
        | Some decl -> (
            let head_matches =
              match Locked_schema.head_name script_info_ty with
              | Some head -> String.equal decl.Locked_schema.type_head head
              | None -> false
            in
            if not head_matches then
              Error
                (err "CLOG-E3007" purpose.span
                   (Printf.sprintf
                      "schema constructor `%s` is not a purpose shape of type %s"
                      name.node
                      (Locked_schema.string_of_styp script_info_ty)))
            else
              let fields =
                match Locked_schema.instantiate_fields decl script_info_ty with
                | Some fields -> fields
                | None -> decl.Locked_schema.field_types
              in
              let* patterns =
                List.fold_left
                  (fun result (index, (field, expected)) ->
                    let* collected = result in
                    let* pattern =
                      match Locked_schema.maybe_element expected with
                      | Some element ->
                          datum_option_walk decl.Locked_schema.ctor_name (index + 1)
                            element field
                      | None ->
                          opaque_field_walk decl.Locked_schema.ctor_name (index + 1)
                            expected field
                    in
                    Ok (pattern :: collected))
                  (Ok [])
                  (List.mapi
                     (fun index pair -> (index, pair))
                     (List.combine arguments fields))
              in
              Ok
                ( Locked_schema.Purpose_named decl.Locked_schema.ctor_name,
                  Locked_typed.P_constr
                    { ctor = decl.Locked_schema.ctor_name;
                      index = decl.Locked_schema.index;
                      type_head = decl.Locked_schema.type_head;
                      fields = List.rev patterns;
                      span = purpose.span;
                    } ))
        | None -> (
            match Locked_schema.constructors_named schema_env name.node with
            | decl :: _ ->
                Error (err "CLOG-E3007" purpose.span (arity_message decl found))
            | [] ->
                Error
                  (err "CLOG-E3007" purpose.span
                     (Printf.sprintf
                        "script purpose constructor `%s` is not declared: the purpose is one of the declared `script_info` shapes or an ignored variable"
                        name.node))))
    | _ ->
        Error
          (err "CLOG-E3007" purpose.span
             "script_context field 3 is the script purpose: a declared `script_info` shape or an ignored variable")
  in
  match argument.node with
  | Variable name ->
      (* `main(_).` — the validator ignores its context. A named variable
         binds the whole context so helpers can carry it; either way the
         clause runs for no purpose and its body may not call a context
         relation. *)
      if String.equal name "_" then Ok (Locked_schema.Purpose_none, Locked_typed.P_ignore)
      else
        let typ = named "script_context" in
        let* () =
          env.bound <- StringSet.add name env.bound;
          pin_variable schema env name typ argument.span
        in
        Ok
          ( Locked_schema.Purpose_none,
            Locked_typed.P_var { name; typ = Some typ; span = argument.span } )
  | Compound { name; arguments; _ } when String.equal name.node "script_context" -> (
      let found = List.length arguments in
      match Locked_schema.find_constructor schema_env "script_context" found with
      | None -> (
          match Locked_schema.constructors_named schema_env "script_context" with
          | decl :: _ ->
              Error (err "CLOG-E3007" argument.span (arity_message decl found))
          | [] ->
              Error
                (err "CLOG-E3007" argument.span
                   "`script_context` is not a declared schema constructor in the imported modules"))
      | Some decl -> (
          let fields =
            match
              Locked_schema.instantiate_fields decl
                (Locked_schema.SNamed decl.Locked_schema.type_head)
            with
            | Some fields -> fields
            | None -> decl.Locked_schema.field_types
          in
          match (arguments, fields) with
          | [ tx_info; redeemer; purpose ], [ tx_ty; redeemer_ty; script_info_ty ] ->
              let* tx_pattern = opaque_field_walk "script_context" 1 tx_ty tx_info in
              let* redeemer_pattern =
                opaque_field_walk "script_context" 2 redeemer_ty redeemer
              in
              let* purpose, purpose_pattern = purpose_walk script_info_ty purpose in
              Ok
                ( purpose,
                  Locked_typed.P_constr
                    { ctor = decl.Locked_schema.ctor_name;
                      index = decl.Locked_schema.index;
                      type_head = decl.Locked_schema.type_head;
                      fields = [ tx_pattern; redeemer_pattern; purpose_pattern ];
                      span = argument.span;
                    } )
          | _ ->
              (* find_constructor matched the arity, so both lists have
                 [found] elements; unreachable. *)
              assert false))
  | _ ->
      Error
        (err "CLOG-E3007" argument.span
           "the exported validator's head argument must be a `script_context(...)` application or `_` (CLG-04)")

(* EP-F1 M1: the entry clause states its purpose by its head shape; an
   imported (context) relation whose purpose requirement the clause's
   purpose does not allow is a located refusal. Helper bodies carry no
   purpose ([None]): they are checked purpose-agnostic. *)
let check_purpose_allows (purpose : Locked_schema.purpose option)
    (atom : Syntax.atom Syntax.located) : (unit, locked_error) result =
  let open Syntax in
  let name = atom.node.predicate.node in
  let arity = List.length atom.node.arguments in
  match purpose with
  | None -> Ok ()
  | Some current ->
      let requirement = Locked_schema.purpose_requirement_of_relation name in
      if Locked_schema.purpose_allows current requirement then Ok ()
      else
        let purpose_name = function
          | Locked_schema.Purpose_none -> "no purpose (the head ignores its context)"
          | Locked_schema.Purpose_any -> "any purpose (the head leaves its purpose open)"
          | Locked_schema.Purpose_named shape -> Printf.sprintf "the `%s` purpose" shape
        in
        let requirement_name = function
          | Locked_schema.Req_any -> "any purpose"
          | Locked_schema.Req_named -> "a narrowed purpose"
          | Locked_schema.Req_specific shape -> Printf.sprintf "the `%s` purpose" shape
        in
        Error
          (err "CLOG-E3101" atom.span
             (Printf.sprintf
                "relation `%s/%d` requires %s, but this clause runs for %s"
                name arity (requirement_name requirement)
                (purpose_name current)))