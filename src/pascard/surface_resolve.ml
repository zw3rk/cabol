module S = Surface_ast
module P = Pascore

type counters = {
  next_type : int;
  next_constructor : int;
  next_binding : int;
}

type type_entry = {
  key : string;
  surface : S.type_decl;
  nominal : P.nominal;
}

type typed_expr = { term : P.expr; typ : P.typ }

let initial_counters =
  { next_type = 0; next_constructor = 0; next_binding = 0 }

let key name = String.lowercase_ascii name

let diagnostic ?related code primary message : S.diagnostic =
  { code; primary; message; related }

let scalar_type = function
  | S.Integer -> P.Scalar P.Integer
  | S.Boolean -> P.Scalar P.Boolean
  | S.PaymentKeyHash -> P.Scalar P.PaymentKeyHash
  | S.Lovelace -> P.Scalar P.Lovelace
  | S.PosixTime -> P.Scalar P.PosixTime
  | S.ScriptContext -> P.Scalar P.ScriptContext

let find_entry name entries =
  List.find_opt (fun entry -> String.equal entry.key (key name)) entries

let find_binding name scope =
  List.find_opt (fun (binding_name, _) -> String.equal binding_name (key name)) scope
  |> Option.map snd

let typ_equal a b =
  match a, b with
  | P.Scalar a, P.Scalar b -> a = b
  | P.Nominal a, P.Nominal b -> a.id = b.id
  | P.Scalar _, P.Nominal _ | P.Nominal _, P.Scalar _ -> false

let typ_name = function
  | P.Scalar P.Integer -> "Integer"
  | P.Scalar P.Boolean -> "Boolean"
  | P.Scalar P.PaymentKeyHash -> "PaymentKeyHash"
  | P.Scalar P.Lovelace -> "Lovelace"
  | P.Scalar P.PosixTime -> "PosixTime"
  | P.Scalar P.ScriptContext -> "ScriptContext"
  | P.Nominal nominal -> nominal.spelling

let resolve_type_ref entries = function
  | S.Scalar scalar -> Ok (scalar_type scalar)
  | S.Named name -> (
      match find_entry name.spelling entries with
      | Some entry -> Ok (P.Nominal entry.nominal)
      | None ->
          Error
            (diagnostic "PASC-P3-E005" name.span
               (Printf.sprintf "unknown type %S" name.spelling)))

let alloc_type counters (surface : S.type_decl) =
  let nominal =
    {
      P.id = counters.next_type;
      spelling = surface.S.name.spelling;
      kind =
        (match surface.S.kind with S.Enum _ -> P.Enum | S.Variant _ -> P.Variant);
      span = surface.S.span;
    }
  in
  ({ counters with next_type = counters.next_type + 1 }, nominal)

let allocate_type_entries counters types =
  let rec loop counters entries diagnostics = function
    | [] -> counters, List.rev entries, List.rev diagnostics
    | surface :: rest ->
        let counters, nominal = alloc_type counters surface in
        let entry = { key = key surface.S.name.spelling; surface; nominal } in
        let diagnostics =
          match find_entry surface.S.name.spelling entries with
          | None -> diagnostics
          | Some previous ->
              diagnostic ~related:previous.surface.S.name.span "PASC-P3-E001"
                surface.S.name.span
                (Printf.sprintf "duplicate type name %S" surface.S.name.spelling)
              :: diagnostics
        in
        loop counters (entry :: entries) diagnostics rest
  in
  loop counters [] [] types

let first_type_entries entries =
  let rec add seen = function
    | [] -> List.rev seen
    | entry :: rest ->
        if List.exists (fun prior -> String.equal prior.key entry.key) seen then
          add seen rest
        else add (entry :: seen) rest
  in
  add [] entries

let constructor_surface = function
  | S.Enum constructors | S.Variant constructors -> constructors

let build_nominal_decl entries counters entry =
  let rec constructors counters seen diagnostics result = function
    | [] -> counters, { P.nominal = entry.nominal; constructors = List.rev result; span = entry.surface.span }, List.rev diagnostics
    | (surface : S.constructor) :: rest ->
        let counters, constructor_id =
          counters, counters.next_constructor
        in
        let counters = { counters with next_constructor = constructor_id + 1 } in
        let diagnostics =
          match List.find_opt (fun (previous : P.constructor) -> String.equal (key previous.P.spelling) (key surface.S.label.spelling)) seen with
          | None -> diagnostics
          | Some previous ->
              diagnostic ~related:previous.P.span "PASC-P3-E006" surface.S.label.span
                (Printf.sprintf "duplicate constructor %S in type %S"
                   surface.S.label.spelling entry.surface.S.name.spelling)
              :: diagnostics
        in
        let fields, field_diagnostics =
          List.fold_right
            (fun field (fields, diagnostics) ->
              match resolve_type_ref entries field with
              | Ok typ -> typ :: fields, diagnostics
              | Error diagnostic -> P.Scalar P.Integer :: fields, diagnostic :: diagnostics)
            surface.S.fields ([], [])
        in
        let constructor =
          {
            P.id = constructor_id;
            owner = entry.nominal;
            spelling = surface.S.label.spelling;
            fields;
            span = surface.S.span;
          }
        in
        constructors counters
          (constructor :: seen)
          (List.rev_append field_diagnostics diagnostics)
          (constructor :: result) rest
  in
  constructors counters [] [] [] (constructor_surface entry.surface.S.kind)

let build_nominal_decls entries counters =
  let rec loop counters declarations diagnostics = function
    | [] -> counters, List.rev declarations, List.rev diagnostics
    | entry :: rest ->
        let counters, declaration, current =
          build_nominal_decl entries counters entry
        in
        loop counters (declaration :: declarations)
          (List.rev_append current diagnostics) rest
  in
  loop counters [] [] entries

let allocate_binding counters ~immutable name typ =
  let binding =
    {
      P.id = counters.next_binding;
      spelling = name.S.spelling;
      typ;
      immutable;
      declaration_span = name.S.span;
    }
  in
  ({ counters with next_binding = counters.next_binding + 1 }, binding)

let find_same_scope name bindings =
  List.find_opt (fun binding -> String.equal (key binding.P.spelling) (key name.S.spelling)) bindings

let resolve_declarations entries counters ~outer declarations =
  let rec loop counters local_env bindings diagnostics = function
    | [] -> counters, List.rev bindings, local_env, List.rev diagnostics
    | (declaration : S.declaration) :: rest ->
        let diagnostics =
          match find_same_scope declaration.S.name (List.map snd local_env) with
          | None -> diagnostics
          | Some previous ->
              diagnostic ~related:previous.P.declaration_span "PASC-P3-E001"
                declaration.S.name.span
                (Printf.sprintf "duplicate declaration %S" declaration.S.name.spelling)
              :: diagnostics
        in
        let typ, diagnostics =
          match resolve_type_ref entries declaration.S.typ with
          | Ok typ -> typ, diagnostics
          | Error diagnostic -> P.Scalar P.Integer, diagnostic :: diagnostics
        in
        let counters, binding =
          allocate_binding counters ~immutable:(not declaration.S.mutable_)
            declaration.S.name typ
        in
        loop counters
          ((key binding.P.spelling, binding) :: local_env)
          (binding :: bindings) diagnostics rest
  in
  loop counters outer [] [] declarations

let resolve_parameters entries counters parameters =
  let rec loop counters scope result diagnostics = function
    | [] -> counters, List.rev result, scope, List.rev diagnostics
    | (parameter : S.parameter) :: rest ->
        let diagnostics =
          match find_same_scope parameter.S.name (List.map snd scope) with
          | None -> diagnostics
          | Some previous ->
              diagnostic ~related:previous.P.declaration_span "PASC-P3-E001"
                parameter.S.name.span
                (Printf.sprintf "duplicate parameter %S" parameter.S.name.spelling)
              :: diagnostics
        in
        let typ, diagnostics =
          match resolve_type_ref entries parameter.S.typ with
          | Ok typ -> typ, diagnostics
          | Error diagnostic -> P.Scalar P.Integer, diagnostic :: diagnostics
        in
        let counters, binding =
          allocate_binding counters ~immutable:true parameter.S.name typ
        in
        loop counters ((key binding.P.spelling, binding) :: scope)
          (binding :: result) diagnostics rest
  in
  loop counters [] [] [] parameters

let fallback_expr span =
  { term = P.Integer_literal (Z.zero, span); typ = P.Scalar P.Integer }

let resolve_expr nominal_declarations scope = function
  | S.Integer_literal { value; span } ->
      ({ term = P.Integer_literal (value, span); typ = P.Scalar P.Integer }, [])
  | S.Boolean_literal { value; span } ->
      ({ term = P.Boolean_literal (value, span); typ = P.Scalar P.Boolean }, [])
  | S.Payment_key_hash_literal { value; span } ->
      ({ term = P.Payment_key_hash_literal (value, span); typ = P.Scalar P.PaymentKeyHash }, [])
  | S.Lovelace_literal { value; span } ->
      ({ term = P.Lovelace_literal (value, span); typ = P.Scalar P.Lovelace }, [])
  | S.Posix_time_literal { value; span } ->
      ({ term = P.Posix_time_literal (value, span); typ = P.Scalar P.PosixTime }, [])
  | S.Identifier identifier -> (
      match find_binding identifier.S.spelling scope with
      | Some binding ->
          { term = P.Variable (binding, identifier.S.span); typ = binding.P.typ },
          []
      | None ->
          ( fallback_expr identifier.S.span,
            [ diagnostic "PASC-P3-E002" identifier.S.span
                (Printf.sprintf "unknown identifier %S" identifier.S.spelling) ] ))
  | S.Context_redeemer { context; projection; action_type; span } ->
      let context_binding = find_binding context.S.spelling scope in
      let context_diagnostics, context_binding =
        match context_binding with
        | Some binding when binding.P.typ = P.Scalar P.ScriptContext -> [], binding
        | Some binding ->
            [ diagnostic "PASC-P4-E001" context.S.span
                (Printf.sprintf "entry context %S must be ScriptContext, got %s"
                   context.S.spelling (typ_name binding.P.typ)) ], binding
        | None ->
            [ diagnostic "PASC-P3-E002" context.S.span
                (Printf.sprintf "unknown context binding %S" context.S.spelling) ],
            { P.id = -1; spelling = context.S.spelling;
              typ = P.Scalar P.ScriptContext; immutable = true;
              declaration_span = context.S.span }
      in
      let action_decl =
        List.find_opt
          (fun declaration ->
            String.equal (key declaration.P.nominal.spelling)
              (key action_type.S.spelling)) nominal_declarations
      in
      (match action_decl with
       | Some declaration ->
           let expected_projection = "redeemer" in
           let projection_diagnostics =
             if String.equal (key projection.S.spelling) expected_projection then []
             else
               [ diagnostic "PASC-P4-E002" projection.S.span
                   "unknown ScriptContext entry projection; expected Redeemer" ]
           in
           { term = P.Context_redeemer
               { context = context_binding; context_span = context.S.span;
                 projection_span = projection.S.span;
                 action_type = declaration.P.nominal; span };
             typ = P.Nominal declaration.P.nominal },
           context_diagnostics @ projection_diagnostics
       | None ->
           fallback_expr span,
           context_diagnostics
           @ [ diagnostic "PASC-P4-E003" action_type.S.span
                 (Printf.sprintf "unknown entry action type %S"
                    action_type.S.spelling) ])

let expect_type expected actual span diagnostics =
  if typ_equal expected actual then diagnostics
  else
    diagnostic "PASC-P3-E004" span
      (Printf.sprintf "expected %s, got %s" (typ_name expected) (typ_name actual))
    :: diagnostics

let resolve_requirement nominal_declarations scope requirement =
  let one expected expr diagnostics =
    let typed, current = resolve_expr nominal_declarations scope expr in
    typed, expect_type expected typed.typ (S.span_of_expr expr) (current @ diagnostics)
  in
  match requirement with
  | S.Signed_by { signer; _ } ->
      let signer, diagnostics = one (P.Scalar P.PaymentKeyHash) signer [] in
      P.Signed_by signer.term, diagnostics
  | S.Signer_count_at_least { threshold; authorized; _ } ->
      let threshold, diagnostics = one (P.Scalar P.Integer) threshold [] in
      let authorized, diagnostics =
        List.fold_right
          (fun expr (terms, diagnostics) ->
            let typed, current = one (P.Scalar P.PaymentKeyHash) expr diagnostics in
            typed.term :: terms, current)
          authorized ([], diagnostics)
      in
      P.Signer_count_at_least (threshold.term, authorized), diagnostics
  | S.Validity_starts_at_or_after { time; _ } ->
      let time, diagnostics = one (P.Scalar P.PosixTime) time [] in
      P.Validity_starts_at_or_after time.term, diagnostics
  | S.Value_paid_to_at_least { address; amount; _ } ->
      let address, diagnostics = one (P.Scalar P.PaymentKeyHash) address [] in
      let amount, diagnostics = one (P.Scalar P.Lovelace) amount diagnostics in
      P.Value_paid_to_at_least (address.term, amount.term), diagnostics

let find_nominal (nominal : P.nominal) (declarations : P.nominal_decl list) =
  List.find_opt (fun declaration -> declaration.P.nominal.id = nominal.P.id) declarations

let find_constructor (label : S.ident) (declaration : P.nominal_decl) =
  List.find_opt
    (fun (constructor : P.constructor) ->
      String.equal (key constructor.P.spelling) (key label.S.spelling))
    declaration.P.constructors

let find_any_constructor label (declarations : P.nominal_decl list) =
  List.find_map
    (fun declaration -> find_constructor label declaration
      |> Option.map (fun constructor -> declaration, constructor))
    declarations

let fallback_nominal span =
  { P.id = -1; spelling = "<invalid>"; kind = P.Variant; span }

let fallback_constructor span nominal =
  { P.id = -1; owner = nominal; spelling = "<invalid>"; fields = []; span }

let rec resolve_statements entries nominal_declarations counters scope statements =
  match statements with
  | [] -> counters, [], []
  | statement :: rest ->
      let counters, typed, diagnostics =
        resolve_statement entries nominal_declarations counters scope statement
      in
      let counters, typed_rest, diagnostics_rest =
        resolve_statements entries nominal_declarations counters scope rest
      in
      counters, typed :: typed_rest, diagnostics @ diagnostics_rest

and resolve_statement entries nominal_declarations counters scope statement =
  match statement with
  | S.Accept span -> counters, P.Accept span, []
  | S.Require { requirement; span } ->
      let predicate, diagnostics = resolve_requirement nominal_declarations scope requirement in
      counters, P.Require (predicate, span), diagnostics
  | S.Assign { target; value; span } ->
      let target_binding, target_diagnostics =
        match find_binding target.S.spelling scope with
        | Some binding -> binding, []
        | None ->
            ( { P.id = -1; spelling = target.S.spelling; typ = P.Scalar P.Integer;
                immutable = false; declaration_span = target.S.span },
              [ diagnostic "PASC-P3-E002" target.S.span
                  (Printf.sprintf "unknown assignment target %S" target.S.spelling) ] )
      in
      let immutable_diagnostics =
        if target_binding.P.immutable then
          [ diagnostic ~related:target_binding.P.declaration_span "PASC-P3-E003"
              target.S.span
              (Printf.sprintf "cannot assign to immutable binding %S" target.S.spelling) ]
        else []
      in
      let value, value_diagnostics = resolve_expr nominal_declarations scope value in
      let type_diagnostics =
        expect_type target_binding.P.typ value.typ (P.expr_span value.term) []
      in
      counters,
      P.Assign { target = target_binding; value = value.term; span },
      target_diagnostics @ immutable_diagnostics @ value_diagnostics @ type_diagnostics
  | S.Block { declarations; body; span } ->
      let counters, bindings, _nested_scope, declaration_diagnostics =
        resolve_declarations entries counters ~outer:[] declarations
      in
      let nested_scope =
        List.fold_left
          (fun scope binding -> (key binding.P.spelling, binding) :: scope)
          scope bindings
      in
      let counters, body, body_diagnostics =
        resolve_statements entries nominal_declarations counters nested_scope body
      in
      counters, P.Block { declarations = bindings; body; span },
      declaration_diagnostics @ body_diagnostics
  | S.Case { scrutinee; arms; default; span } ->
      let scrutinee, scrutinee_diagnostics = resolve_expr nominal_declarations scope scrutinee in
      let owner, owner_diagnostics =
        match scrutinee.typ with
        | P.Nominal (nominal : P.nominal) -> (
            match find_nominal nominal nominal_declarations with
            | Some declaration -> Some declaration, []
            | None -> None, [])
        | actual ->
            None,
            [ diagnostic "PASC-P3-E008" (P.expr_span scrutinee.term)
                (Printf.sprintf "case scrutinee must be a nominal variant, got %s"
                   (typ_name actual)) ]
      in
      let rec resolve_arms counters (seen : P.constructor list)
          (typed : P.case_arm list) diagnostics = function
        | [] -> counters, List.rev typed, List.rev diagnostics
        | arm :: rest ->
            let constructor, constructor_diagnostics =
              match owner with
              | Some declaration -> (
                  match find_constructor arm.S.label declaration with
                  | Some constructor -> Some constructor, []
                  | None -> (
                      match find_any_constructor arm.S.label nominal_declarations with
                      | Some (other, _) ->
                          ( None,
                            [ diagnostic ~related:other.P.nominal.span "PASC-P3-E008"
                                arm.S.label.span
                                (Printf.sprintf "constructor %S belongs to type %S, not %S"
                                   arm.S.label.spelling other.P.nominal.spelling
                                   declaration.P.nominal.spelling) ] )
                      | None ->
                          None,
                          [ diagnostic "PASC-P3-E007" arm.S.label.span
                              (Printf.sprintf "unknown constructor %S for type %S"
                                 arm.S.label.spelling declaration.P.nominal.spelling) ] ))
              | None -> None, []
            in
            let constructor =
              Option.value constructor
                ~default:(fallback_constructor arm.S.label.span
                            (Option.map (fun d -> d.P.nominal) owner
                            |> Option.value ~default:(fallback_nominal arm.S.label.span)))
            in
            let duplicate_diagnostics =
              if List.exists (fun (previous : P.constructor) -> previous.P.id = constructor.P.id) seen then
                [ diagnostic "PASC-P3-E009" arm.S.label.span
                    (Printf.sprintf "duplicate case label %S" arm.S.label.spelling) ]
              else []
            in
            let field_diagnostics =
              if List.length arm.S.bindings <> List.length constructor.P.fields then
                [ diagnostic ~related:constructor.P.span "PASC-P3-E010" arm.S.label.span
                    (Printf.sprintf "constructor %S expects %d field binding(s), got %d"
                       constructor.P.spelling (List.length constructor.P.fields)
                       (List.length arm.S.bindings)) ]
              else []
            in
            let counters, bindings, arm_scope, binding_diagnostics =
              let rec bind counters local bindings diagnostics names fields =
                match names, fields with
                | [], [] -> counters, List.rev bindings, local, List.rev diagnostics
                | name :: names, field :: fields ->
                    let diagnostics =
                      match find_same_scope name (List.map snd local) with
                      | None -> diagnostics
                      | Some previous ->
                          diagnostic ~related:previous.P.declaration_span "PASC-P3-E001"
                            name.S.span
                            (Printf.sprintf "duplicate case binding %S" name.S.spelling)
                          :: diagnostics
                    in
                    let counters, binding =
                      allocate_binding counters ~immutable:true name field
                    in
                    bind counters ((key binding.P.spelling, binding) :: local)
                      (binding :: bindings) diagnostics names fields
                | _ -> counters, List.rev bindings, local, diagnostics
              in
              bind counters [] [] [] arm.S.bindings constructor.P.fields
            in
            let arm_scope =
              List.fold_left
                (fun current (name, binding) -> (name, binding) :: current)
                scope arm_scope
            in
            let counters, body, body_diagnostics =
              resolve_statements entries nominal_declarations counters arm_scope arm.S.body
            in
            let typed_arm =
              { P.constructor; bindings; body; span = arm.S.span }
            in
            resolve_arms counters (constructor :: seen) (typed_arm :: typed)
              (diagnostics @ constructor_diagnostics @ duplicate_diagnostics
             @ field_diagnostics @ binding_diagnostics @ body_diagnostics) rest
      in
      let counters, typed_arms, arm_diagnostics =
        resolve_arms counters [] [] [] arms
      in
      let counters, typed_default, default_diagnostics =
        resolve_statements entries nominal_declarations counters scope default
      in
      counters,
      P.Case
        {
          scrutinee = scrutinee.term;
          arms = typed_arms;
          default = typed_default;
          span;
        },
      scrutinee_diagnostics @ owner_diagnostics @ arm_diagnostics @ default_diagnostics

let resolve_impl (program : S.program) =
  let counters, allocated_types, type_diagnostics =
    allocate_type_entries initial_counters program.S.types
  in
  let type_entries = first_type_entries allocated_types in
  let counters, nominal_declarations, nominal_diagnostics =
    build_nominal_decls type_entries counters
  in
  let counters, parameters, parameter_scope, parameter_diagnostics =
    resolve_parameters type_entries counters program.S.parameters
  in
  let counters, declarations, top_scope, declaration_diagnostics =
    resolve_declarations type_entries counters ~outer:parameter_scope
      program.S.declarations
  in
  let _counters, body, body_diagnostics =
    resolve_statements type_entries nominal_declarations counters top_scope
      program.S.body
  in
  let diagnostics =
    type_diagnostics @ nominal_diagnostics @ parameter_diagnostics
    @ declaration_diagnostics @ body_diagnostics
  in
  if diagnostics <> [] then Error diagnostics
  else
    Ok
      {
        P.name = program.S.name.spelling;
        name_span = program.S.name.span;
        parameters;
        types = nominal_declarations;
        declarations;
        body;
        purpose = program.S.purpose;
        span = program.S.span;
      }

let resolve program =
  try resolve_impl program with
  | _ ->
      Error
        [ diagnostic "PASC-P3-E999" program.S.span
            "internal P3 resolution failure; no typed program was produced" ]
