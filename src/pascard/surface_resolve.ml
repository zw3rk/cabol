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

(* Nominal identifiers compare by ASCII case-folding only.  Keep the source
   spelling in every AST value; this helper is for lookup and admission. *)
let key = String.lowercase_ascii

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
          | Some (previous : P.constructor) ->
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

let find_same_scope name (bindings : P.binding list) : P.binding option =
  List.find_opt
    (fun (binding : P.binding) ->
      String.equal (key binding.P.spelling) (key name.S.spelling))
    bindings

let resolve_declarations entries counters ~outer declarations =
  let rec loop counters local_env bindings diagnostics = function
    | [] -> counters, List.rev bindings, local_env, List.rev diagnostics
    | (declaration : S.declaration) :: rest ->
        let diagnostics =
          match find_same_scope declaration.S.name (List.map snd local_env) with
          | None -> diagnostics
          | Some (previous : P.binding) ->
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
  | S.String_literal { span; _ }
  | S.Datum_field_ref { span; _ }
  (* R-P redeemer reads and D-P output-datum reads are canonical-v2
     operands; this resolver serves the script-record surface, where they
     have no meaning — same fallback as the other non-expression shapes. *)
  | S.Redeemer_int_field { span; _ }
  | S.Redeemer_bytes_field { span; _ }
  | S.Redeemer_tag { span; _ }
  | S.Output_datum_tag { span; _ }
  | S.Output_datum_int_field { span; _ }
  | S.Output_datum_bytes_field { span; _ }
  (* I-P own-credential reads are canonical-v2 operands too (same
     script-record posture as the R-P reads). *)
  | S.Own_hash_ref { span; _ } ->
      (fallback_expr span, [])
  (* XR reward-credential reads are canonical-v2 operands too (the same
     posture; the script-record surface never constructs them). *)
  | S.Reward_cred_ref { span; _ } ->
      (fallback_expr span, [])
  (* M-P arithmetic is likewise a canonical-v2 operand form only; the
     script-record surface never constructs it. *)
  | S.Arith { span; _ } ->
      (fallback_expr span, [])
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
          (fun scope (binding : P.binding) ->
            (key binding.P.spelling, binding) :: scope)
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
        | (arm : S.case_arm) :: rest ->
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
  | Failure message ->
      (* adv0821 S6: a [Failure] escaping the resolver carries the real
         complaint (grammar [failwith]s name their policy and location).
         Report that message at the program span instead of collapsing every
         exception into one contentless code. *)
      Error
        [ diagnostic "PASC-P3-E998" program.S.span
            (Printf.sprintf "P3 resolution failed: %s" message) ]
  | exn ->
      (* Any other exception is an internal error of the resolver, not a
         defect of the source: it gets the honest internal series
         [PASC-P3-I999] (distinct from the E-series parse/refusal codes) and
         carries the exception payload so the report is actionable rather
         than a contentless E999 that pretends the source was parsed. *)
      Error
        [ diagnostic "PASC-P3-I999" program.S.span
            (Printf.sprintf
               "internal P3 resolution error (%s); no typed program was \
                produced — this is a resolver bug, not a source error"
               (Printexc.to_string exn)) ]

let v2_diagnostic ?related code primary message : S.diagnostic =
  { code; primary; message; related }

let v2_type_name = function
  | S.Scalar S.PaymentKeyHash -> "PaymentKeyHash"
  | S.Scalar S.ScriptContext -> "ScriptContext"
  | S.Scalar S.Integer -> "Integer"
  | S.Scalar S.Boolean -> "Boolean"
  | S.Scalar S.Lovelace -> "Lovelace"
  | S.Scalar S.PosixTime -> "PosixTime"
  | S.Named name -> name.S.spelling

(** Hex-alphabet check (Karda [Hex_literal] spirit). *)
let is_hex_alphabet value =
  String.length value > 0
  && String.for_all
       (function
         | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
         | _ -> false)
       value

(** Located-warning code for unbound non-hex identifiers that bake as UTF-8
    teaching atoms (P1 diagnostics lane, 2026-11-03). The fallback itself
    is the shipped T8 product law (teaching labels remain UTF-8 atoms); the
    warning names PAS-08 so a typo such as [owner] is visible instead of
    compiling silently into a short-byte credential check. *)
let teaching_atom_warning_code = "PASC-P5-W001"

let teaching_atom_warning_message ~label name =
  Printf.sprintf
    "undeclared identifier %S bakes as a UTF-8 teaching atom in this %s \
     slot; corpus artifacts must name every signer/credential via a \
     Datum.<field> or a declared constant (PAS-08)"
    name label

(** Near-digest PKH widths including exact 56. Unbound hex-shaped idents
    must not bake as UTF-8 teaching atoms. Short teaching labels such as
    ["bne"] / ["deadbeef"] stay teaching (with a [teaching_atom_warning_code]
    warning). *)
let pkh_hex_shaped value =
  let len = String.length value in
  is_hex_alphabet value && len >= 54 && len <= 58

(** Shared PASC-P5-E005 copy for unbound hex-shaped PKH idents (SignedBy
    operands and bounded-set members). *)
let hex_shaped_pkh_refusal_message value =
  let len = String.length value in
  if len = 56 then
    Printf.sprintf
      "undeclared hexadecimal PaymentKeyHash identifier %S must be a \
       quoted 56-hex literal or a declared constant (unquoted hex must \
       not become a UTF-8 teaching atom)"
      value
  else
    Printf.sprintf
      "PaymentKeyHash identifier %S looks like hexadecimal of length %d; \
       expected exactly 56 hexadecimal characters (28 bytes), a declared \
       constant, or a teaching label"
      value len

(** Decode a quoted hex source literal after the structural length gate.
    [normalize] is the shared Residual_line_dsl keyhash/TxId normalizer.
    Teaching (unquoted) literals never enter this helper. *)
let decode_quoted_hex_literal ~subject ~hex_len ~byte_len ~code ~normalize ~report
    ~(span : S.span) (value : string) : string option =
  let length_msg =
    Printf.sprintf
      "quoted %s must be exactly %d hexadecimal characters (%d bytes)"
      subject hex_len byte_len
  in
  if String.length value <> hex_len then (
    report code span length_msg;
    None)
  else
    match normalize ~line:span.start_pos.line value with
    | Ok decoded when String.length decoded = byte_len -> Some decoded
    | Error (msg, _) ->
        report code span msg;
        None
    | Ok _ ->
        report code span length_msg;
        None

let resolve_v2_with_set_expr_spans ~set_expr_spans (program : S.v2_program) =
  let exception Resolve_refused in
  let diagnostics = ref [] in
  let warnings = ref [] in
  let add ?related code primary message =
    diagnostics := v2_diagnostic ?related code primary message :: !diagnostics
  in
  let warn code primary message =
    warnings := v2_diagnostic code primary message :: !warnings
  in
  try
  let report code span message = add code span message in
  let decode_quoted_pkh span value =
    decode_quoted_hex_literal ~subject:"PaymentKeyHash" ~hex_len:56 ~byte_len:28
      ~code:"PASC-P5-E005"
      ~normalize:Cabol_backend.Residual_line_dsl.normalize_source_keyhash
      ~report ~span value
  in
  let decode_quoted_txid span value =
    decode_quoted_hex_literal ~subject:"authority TxId" ~hex_len:64 ~byte_len:32
      ~code:"PASC-P5-E010"
      ~normalize:Cabol_backend.Residual_line_dsl.normalize_source_txid
      ~report ~span value
  in
  let find_ident name names =
    List.find_opt (fun (candidate, _) -> String.equal (key candidate) (key name)) names
    |> Option.map snd
  in
  let set_entries =
    List.mapi
      (fun id (decl : S.v2_set_decl) ->
        let entry = (decl.name.S.spelling, (id, decl)) in
        entry)
      program.S.sets
  in
  let rec duplicate_sets seen = function
    | [] -> ()
    | (decl : S.v2_set_decl) :: rest ->
        if List.exists (fun name -> String.equal name (key decl.S.name.S.spelling)) seen then
          let previous =
            List.find
              (fun (prior : S.v2_set_decl) ->
                String.equal (key prior.S.name.S.spelling)
                  (key decl.S.name.S.spelling))
              program.S.sets
          in
          add ~related:previous.S.name.S.span "PASC-P5-E001"
            decl.S.name.S.span
            (Printf.sprintf "duplicate bounded-set type %S" decl.S.name.S.spelling);
          duplicate_sets seen rest
        else duplicate_sets (key decl.S.name.S.spelling :: seen) rest
  in
  duplicate_sets [] program.S.sets;
  let rec duplicate_records seen = function
    | [] -> ()
    | (decl : S.v2_record_decl) :: rest ->
        if List.exists (fun name -> String.equal name (key decl.S.name.S.spelling)) seen then
          let previous =
            List.find
              (fun (prior : S.v2_record_decl) ->
                String.equal (key prior.S.name.S.spelling)
                  (key decl.S.name.S.spelling))
              program.S.records
          in
          add ~related:previous.S.name.S.span "PASC-P5-E001"
            decl.S.name.S.span
            (Printf.sprintf "duplicate record type %S" decl.S.name.S.spelling);
          duplicate_records seen rest
        else duplicate_records (key decl.S.name.S.spelling :: seen) rest
  in
  duplicate_records [] program.S.records;
  (match program.S.records with
   | [] | [ _ ] -> ()
   | first :: second :: _ ->
       add ~related:first.S.name.S.span "PASC-P5-E023" second.S.name.S.span
         "exactly one datum record is required; do not guess among multiple records");
  let record_field_scalar = function
    | S.Scalar S.PaymentKeyHash -> Some P.PaymentKeyHash
    | S.Scalar S.Integer -> Some P.Integer
    | S.Scalar S.PosixTime -> Some P.PosixTime
    | S.Scalar S.Lovelace -> Some P.Lovelace
    | _ -> None
  in
  let typed_records =
    List.map
      (fun (decl : S.v2_record_decl) ->
        let rec walk_fields seen acc = function
          | [] -> List.rev acc
          | (field : S.v2_record_field) :: rest ->
              let field_key = key field.S.field_name.S.spelling in
              if List.mem field_key seen then (
                add "PASC-P5-E001" field.S.field_name.S.span
                  (Printf.sprintf "duplicate record field %S"
                     field.S.field_name.S.spelling);
                walk_fields seen acc rest)
              else
                let typ =
                  match record_field_scalar field.S.typ with
                  | Some scalar -> scalar
                  | None ->
                      add "PASC-P5-E005" field.S.span
                        (Printf.sprintf
                           "record field %S must have type PaymentKeyHash, \
                            Integer, PosixTime, or Lovelace"
                           field.S.field_name.S.spelling);
                      P.Integer
                in
                let typed =
                  { P.name = field.S.field_name.S.spelling; typ;
                    span = field.S.span }
                in
                walk_fields (field_key :: seen) (typed :: acc) rest
        in
        { P.name = decl.S.name.S.spelling;
          fields = walk_fields [] [] decl.S.fields;
          span = decl.S.span })
      program.S.records
  in
  let find_record_field (name : S.ident) =
    match program.S.records with
    | [] ->
        add "PASC-P5-E023" name.S.span
          (Printf.sprintf
             "Datum.%s used but no record is declared; declare a record for \
              datum fields"
             name.S.spelling);
        None
    | _ :: _ :: _ ->
        add "PASC-P5-E023" name.S.span
          (Printf.sprintf
             "Datum.%s used but more than one record is declared; declare \
              exactly one datum record"
             name.S.spelling);
        None
    | [ record ] ->
        let rec find = function
          | [] ->
              add "PASC-P5-E023" name.S.span
                (Printf.sprintf "unknown datum field %S" name.S.spelling);
              None
          | (field : S.v2_record_field) :: rest ->
              if
                String.equal (key field.S.field_name.S.spelling)
                  (key name.S.spelling)
              then Some field
              else find rest
        in
        find record.S.fields
  in
  let set_types =
    List.map
      (fun ((id, decl) : int * S.v2_set_decl) ->
        let capacity_ok =
          if Z.compare decl.S.capacity Z.one >= 0 && Z.fits_int decl.S.capacity
          then Some decl.S.capacity
          else None
        in
        (match capacity_ok with
         | None ->
             add "PASC-P5-E007" decl.S.capacity_span
               "bounded-set capacity must be a positive finite integer"
         | Some _ -> ());
        (match decl.S.element with
         | S.Scalar S.PaymentKeyHash -> ()
         | element ->
             add "PASC-P5-E005" decl.S.span
               (Printf.sprintf "bounded-set element type must be PaymentKeyHash, got %s"
                  (v2_type_name element)));
        let capacity = Option.value capacity_ok ~default:Z.one in
        (key decl.S.name.S.spelling,
         { P.id = id; spelling = decl.S.name.S.spelling; element = P.PaymentKeyHash;
           capacity; span = decl.S.span }))
      (List.map (fun (_name, (id, decl)) -> (id, decl)) set_entries)
  in
  let parameter_scope, parameters =
    List.mapi
      (fun id (parameter : S.parameter) ->
        let typ =
          match parameter.S.typ with
          | S.Scalar S.ScriptContext -> P.Scalar P.ScriptContext
          | other ->
              add "PASC-P5-E003" parameter.S.name.S.span
                (Printf.sprintf "v2 context parameter must be ScriptContext, got %s"
                   (v2_type_name other));
              P.Scalar P.Integer
        in
        let binding =
          { P.id = id; spelling = parameter.S.name.S.spelling; typ; immutable = true;
            declaration_span = parameter.S.span }
        in
        (key parameter.S.name.S.spelling, binding), binding)
      program.S.parameters
    |> List.split
  in
  if List.length program.S.parameters <> 1 then
    add "PASC-P5-E012" program.S.span
      "v2 requires exactly one ScriptContext parameter";
  let context_binding =
    match find_ident "context" parameter_scope with
    | Some binding -> binding
    | None ->
        (match program.S.parameters with
         | parameter :: _ ->
             add "PASC-P5-E002" parameter.S.name.S.span
               "unknown v2 context parameter; expected Context"
         | [] -> add "PASC-P5-E002" program.S.span "missing v2 context parameter");
        { P.id = -1; spelling = "Context"; typ = P.Scalar P.ScriptContext;
          immutable = true; declaration_span = program.S.span }
  in
  let action_entries =
    List.mapi
      (fun id (decl : S.v2_action_decl) ->
        let nominal =
          { P.id = id; spelling = decl.S.name.S.spelling; kind = P.Enum;
            span = decl.S.span }
        in
        let constructors =
          List.mapi
            (fun tag (label : S.ident) ->
              { P.id = tag; owner = nominal; spelling = label.S.spelling;
                tag; span = label.S.span })
            decl.S.constructors
        in
        let action =
          { P.id = id; spelling = decl.S.name.S.spelling; constructors;
            span = decl.S.span }
        in
        (decl, action))
      program.S.actions
  in
  let duplicate_action_constructors (decl : S.v2_action_decl) =
    let rec loop seen = function
      | [] -> ()
      | (label : S.ident) :: rest ->
          if List.mem (key label.S.spelling) seen then (
            add "PASC-P5-E015" label.S.span
              (Printf.sprintf "duplicate action constructor %S" label.S.spelling);
            loop seen rest)
          else loop (key label.S.spelling :: seen) rest
    in
    loop [] decl.S.constructors
  in
  List.iter
    (fun (decl, _) -> duplicate_action_constructors decl)
    action_entries;
  let () =
    let rec walk seen = function
      | [] -> ()
      | (fn : S.v2_function_decl) :: rest -> (
          let name_key = key fn.S.name.S.spelling in
          match List.assoc_opt name_key seen with
          | Some previous_span ->
              add ~related:previous_span "PASC-P5-E001" fn.S.name.S.span
                (Printf.sprintf "duplicate function %S" fn.S.name.S.spelling);
              walk seen rest
          | None -> walk ((name_key, fn.S.name.S.span) :: seen) rest)
    in
    walk [] program.S.functions
  in
  let functions_by_name =
    List.map
      (fun (fn : S.v2_function_decl) -> (key fn.S.name.S.spelling, fn))
      program.S.functions
  in
  let rec expand_calls ~stack stmts =
    List.concat_map (expand_statement ~stack) stmts
  and expand_statement ~stack = function
    | S.V2_call { name; span } -> (
        let name_key = key name.S.spelling in
        if List.mem name_key stack then (
          add "PASC-P5-E024" span
            (Printf.sprintf
               "recursive call of function %S is not permitted"
               name.S.spelling);
          [])
        else
          match List.assoc_opt name_key functions_by_name with
          | None ->
              add "PASC-P5-E024" span
                (Printf.sprintf "unknown function %S" name.S.spelling);
              []
          | Some (fn : S.v2_function_decl) ->
              expand_calls ~stack:(name_key :: stack) fn.S.body)
    | S.V2_case { scrutinee; arms; default; span } ->
        [
          S.V2_case
            {
              scrutinee;
              arms =
                List.map
                  (fun (arm : S.v2_case_arm) ->
                    { arm with S.body = expand_calls ~stack arm.S.body })
                  arms;
              default = expand_calls ~stack default;
              span;
            };
        ]
    | (S.V2_accept _ | S.V2_require _) as stmt -> [ stmt ]
  in
  let expanded_body = expand_calls ~stack:[] program.S.body in
  let has_case =
    List.exists
      (function
        | S.V2_case _ -> true
        | S.V2_accept _ | S.V2_require _ | S.V2_call _ -> false)
      expanded_body
  in
  let case_span =
    List.find_map
      (function
        | S.V2_case { span; _ } -> Some span
        | S.V2_accept _ | S.V2_require _ | S.V2_call _ -> None)
      expanded_body
  in
  let admitted_action =
    if not has_case then None
    else
      match action_entries with
      | [] ->
          add "PASC-P5-E016"
            (Option.value ~default:program.S.span case_span)
            "case dispatch requires exactly one action type declaration";
          None
      | [ (_decl, action) ] when List.length action.P.constructors >= 2 ->
          Some action
      | [ (decl, _) ] ->
          add "PASC-P5-E016" decl.S.name.S.span
            "case action type must declare at least two constructors";
          None
      | (first_decl, _) :: (second_decl, _) :: _ ->
          add ~related:first_decl.S.name.S.span "PASC-P5-E016"
            second_decl.S.name.S.span
            "case dispatch admits exactly one action type declaration";
          None
  in
  let action_for_name name =
    match admitted_action with
    | Some action when String.equal (key action.P.spelling) (key name) ->
        Some action
    | Some _ -> None
    | None when has_case -> None
    | None ->
        List.find_opt
          (fun ((decl : S.v2_action_decl), _) ->
            String.equal (key decl.S.name.S.spelling) (key name))
          action_entries
        |> Option.map snd
  in
  let action_name_span (action : P.v2_action) =
    match
      List.find_opt
        (fun ((_decl : S.v2_action_decl), (candidate : P.v2_action)) ->
          candidate.P.id = action.P.id)
        action_entries
    with
    | Some (decl, _) -> decl.S.name.S.span
    | None -> action.P.span
  in
  let actions = List.map snd action_entries in
  let normalize (members : P.set_member list) =
    (* Decoded PaymentKeyHash values are opaque bytes. Do not pass them
       through identifier case-folding; exact byte equality preserves
       distinct keys such as 0x41… and 0x61…. Teaching residuals that are
       not 28-byte PKHs also compare exactly after resolution. *)
    let rec loop seen result = function
      | [] -> List.rev result
      | (member : P.set_member) :: rest ->
          if List.mem member.P.value seen then loop seen result rest
          else loop (member.P.value :: seen) (member :: result) rest
    in
    loop [] [] members
  in
  let constants, pkh_constants, int_constants =
    let pkh_constants =
      List.filter_map
        (fun (constant : S.v2_const_decl) ->
          match constant.S.typ with
          | S.Scalar S.PaymentKeyHash -> (
              let expr =
                match constant.S.elements with
                | [ expr ] -> Some expr
                | _ ->
                    add "PASC-P5-E005" constant.S.span
                      "PaymentKeyHash constant requires a single quoted 56-hex literal";
                    None
              in
              let decoded =
                match expr with
                | Some (S.String_literal { value; span }) ->
                    decode_quoted_pkh span value
                | Some expr ->
                    add "PASC-P5-E005" (S.span_of_expr expr)
                      "PaymentKeyHash constant requires a quoted 56-hex literal";
                    None
                | None -> None
              in
              match decoded with
              | None -> None
              | Some value ->
                  Some
                    { P.name = constant.S.name.S.spelling; value;
                      span = constant.S.span })
          | _ -> None)
        program.S.constants
    in
    let find_pkh_constant_name name =
      List.find_opt
        (fun (constant : P.pkh_constant) ->
          String.equal (key constant.P.name) (key name))
        pkh_constants
    in
    let teaching_or_hex_shaped_set_member span value =
      if pkh_hex_shaped value then (
        add "PASC-P5-E005" span (hex_shaped_pkh_refusal_message value);
        None)
      else (
        warn teaching_atom_warning_code span
          (teaching_atom_warning_message ~label:"bounded-set member" value);
        Some { P.value; span })
    in
    let resolve_set_member = function
      | S.Payment_key_hash_literal { value; span } -> (
          match find_pkh_constant_name value with
          | Some constant -> Some { P.value = constant.P.value; span }
          | None -> teaching_or_hex_shaped_set_member span value)
      | S.String_literal { value; span } -> (
          match decode_quoted_pkh span value with
          | Some decoded -> Some { P.value = decoded; span }
          | None -> None)
      | S.Identifier ident -> (
          match find_pkh_constant_name ident.S.spelling with
          | Some constant ->
              Some { P.value = constant.P.value; span = ident.S.span }
          | None ->
              teaching_or_hex_shaped_set_member ident.S.span ident.S.spelling)
      | expr ->
          add "PASC-P5-E005" (S.span_of_expr expr)
            "bounded-set members must have type PaymentKeyHash";
          None
    in
    let constants =
      List.filter_map
        (fun (constant : S.v2_const_decl) ->
          match constant.S.typ with
          | S.Named name -> (
              match find_ident name.S.spelling set_types with
              | None ->
                  add "PASC-P5-E004" name.S.span
                    (Printf.sprintf
                       "constant type %s is not PaymentKeyHash or a declared \
                        bounded set"
                       name.S.spelling);
                  None
              | Some set_type ->
                  let elements = constant.S.elements in
                  let raw_elements =
                    List.filter_map resolve_set_member elements
                  in
                  if Z.of_int (List.length elements) > set_type.P.capacity then
                    add "PASC-P5-E008" constant.S.span
                      (Printf.sprintf
                         "initializer contains %d raw member(s), capacity is %s"
                         (List.length elements)
                         (Z.to_string set_type.P.capacity));
                  let elements = normalize raw_elements in
                  if elements = [] then
                    add "PASC-P5-E006" constant.S.span
                      "configured bounded set must not be empty";
                  let set_expr_span =
                    match
                      List.find_opt
                        (fun (n, _) ->
                          String.equal (key n)
                            (key constant.S.name.S.spelling))
                        set_expr_spans
                    with
                    | Some (_, span) -> span
                    | None -> constant.S.span
                  in
                  Some
                    {
                      P.name = constant.S.name.S.spelling;
                      typ = set_type;
                      elements;
                      (* Aggregate [set(...)] expression span when provided via
                         the additive bridge sidecar; otherwise declaration span. *)
                      span = set_expr_span;
                    })
          | S.Scalar S.PaymentKeyHash
          | S.Scalar S.Integer
          | S.Scalar S.PosixTime
          | S.Scalar S.Lovelace ->
              None
          | _ ->
              add "PASC-P5-E004" constant.S.span
                (Printf.sprintf
                   "constant type %s is not PaymentKeyHash or a declared \
                    bounded set"
                   (v2_type_name constant.S.typ));
              None)
        program.S.constants
    in
    let int_constants =
      List.filter_map
        (fun (constant : S.v2_const_decl) ->
          match constant.S.typ with
          | S.Scalar (S.Integer | S.PosixTime | S.Lovelace) -> (
              match constant.S.elements with
              | [ S.Integer_literal { value; _ } ] ->
                  Some
                    (constant.S.name.S.spelling, value, constant.S.span)
              | [ expr ] ->
                  add "PASC-P5-E005" (S.span_of_expr expr)
                    "Integer, PosixTime, or Lovelace constant requires an \
                     integer literal";
                  None
              | _ ->
                  add "PASC-P5-E005" constant.S.span
                    "Integer, PosixTime, or Lovelace constant requires a \
                     single integer literal";
                  None)
          | _ -> None)
        program.S.constants
    in
    (constants, pkh_constants, int_constants)
  in
  (* One value namespace for scalar and bounded-set constants; report the
     second declaration in source order (with the first as related). *)
  let () =
    let rec walk seen = function
      | [] -> ()
      | (constant : S.v2_const_decl) :: rest -> (
          let name_key = key constant.S.name.S.spelling in
          match List.assoc_opt name_key seen with
          | Some previous_span ->
              add ~related:previous_span "PASC-P5-E001" constant.S.span
                (Printf.sprintf "duplicate configured constant %S"
                   constant.S.name.S.spelling);
              walk seen rest
          | None ->
              walk
                ((name_key, constant.S.span) :: seen)
                rest)
    in
    walk [] program.S.constants
  in
  List.iter
    (fun (constant : P.pkh_constant) ->
      match find_ident constant.P.name parameter_scope with
      | Some previous ->
          add ~related:previous.P.declaration_span "PASC-P5-E001"
            constant.P.span
            (Printf.sprintf
               "constant %S collides with entry parameter %S" constant.P.name
               previous.P.spelling)
      | None -> ())
    pkh_constants;
  List.iter
    (fun (constant : P.set_value) ->
      match find_ident constant.P.name parameter_scope with
      | Some previous ->
          add ~related:previous.P.declaration_span "PASC-P5-E001"
            constant.P.span
            (Printf.sprintf
               "constant %S collides with entry parameter %S" constant.P.name
               previous.P.spelling)
      | None -> ())
    constants;
  List.iter
    (fun (name, _, span) ->
      match find_ident name parameter_scope with
      | Some previous ->
          add ~related:previous.P.declaration_span "PASC-P5-E001" span
            (Printf.sprintf
               "constant %S collides with entry parameter %S" name
               previous.P.spelling)
      | None -> ())
    int_constants;
  let find_constant name =
    List.find_opt
      (fun (constant : P.set_value) ->
        String.equal (key constant.P.name) (key name))
      constants
  in
  let find_pkh_constant name =
    List.find_opt
      (fun (constant : P.pkh_constant) ->
        String.equal (key constant.P.name) (key name))
      pkh_constants
  in
  let find_int_constant name =
    List.find_opt
      (fun (constant_name, _, _) ->
        String.equal (key constant_name) (key name))
      int_constants
  in
  let expect_context ident =
    match find_ident ident.S.spelling parameter_scope with
    | Some binding when binding.P.typ = P.Scalar P.ScriptContext -> binding
    | Some binding ->
        add "PASC-P5-E003" ident.S.span
          (Printf.sprintf "context %S has type %s, expected ScriptContext"
             ident.S.spelling (typ_name binding.P.typ));
        binding
    | None ->
        add "PASC-P5-E002" ident.S.span
          (Printf.sprintf "unknown context %S" ident.S.spelling);
        context_binding
  in
  let refuse_hex_shaped_pkh span value =
    add "PASC-P5-E005" span (hex_shaped_pkh_refusal_message value);
    P.Bytes_lit ("<invalid>", span)
  in
  let teaching_or_hex_shaped_pkh span value =
    if pkh_hex_shaped value then refuse_hex_shaped_pkh span value
    else (
      warn teaching_atom_warning_code span
        (teaching_atom_warning_message ~label:"PaymentKeyHash" value);
      P.Bytes_lit (value, span))
  in
  (* R-P (2026-10-03): typed Constr redeemer reads. The accessor names its
     context binding like any other dotted path, and carries its own field
     index, so both are validated here — a wrong context spelling and a
     negative or out-of-range index are located diagnostics on the read
     itself. The read is a plain operand: it is valid exactly where its
     type fits, and each resolver refuses the wrong-typed accessors with
     the slot rule spelled out. *)
  let redeemer_field_index index_span index =
    if Z.sign index < 0 then (
      add "PASC-P5-E025" index_span
        (Printf.sprintf "redeemer field index must be non-negative, got %s"
           (Z.to_string index));
      None)
    else if not (Z.fits_int index) then (
      add "PASC-P5-E025" index_span
        (Printf.sprintf
           "redeemer field index is outside the finite backend integer \
            range: %s" (Z.to_string index));
      None)
    else Some (Z.to_int index)
  in
  (* D-P (2026-10-03): typed output-datum reads. The accessor names its
     context binding like any other dotted path and carries its own
     zero-based output index (into TxInfo.outputs) and field index (into
     the datum Constr), so all three are validated here — a wrong context
     spelling and a negative or out-of-range index are located diagnostics
     on the read itself. The read is a plain operand: it is valid exactly
     where its type fits, and each resolver refuses the wrong-typed
     accessors with the slot rule spelled out. *)
  let read_index ~what index_span index =
    if Z.sign index < 0 then (
      add "PASC-P5-E025" index_span
        (Printf.sprintf "output-datum %s index must be non-negative, got %s"
           what (Z.to_string index));
      None)
    else if not (Z.fits_int index) then (
      add "PASC-P5-E025" index_span
        (Printf.sprintf
           "output-datum %s index is outside the finite backend integer \
            range: %s" what (Z.to_string index));
      None)
    else Some (Z.to_int index)
  in
  let output_datum_operand ~context ~output ~output_span ~field ~field_span =
    ignore (expect_context context);
    let output =
      match read_index ~what:"output" output_span output with
      | Some output -> output
      | None -> 0
    in
    let field =
      match read_index ~what:"field" field_span field with
      | Some field -> field
      | None -> 0
    in
    (output, output_span, field, field_span)
  in
  let expect_bytes_operand expr =
    let use_span = S.span_of_expr expr in
    match expr with
    | S.Payment_key_hash_literal { value; span } -> (
        match find_pkh_constant value with
        | Some constant -> P.Bytes_lit (constant.P.value, span)
        | None -> (
            match find_int_constant value, find_constant value with
            | Some _, _ | _, Some _ ->
                add "PASC-P5-E005" span
                  "expected a PaymentKeyHash element or Datum.<field>";
                P.Bytes_lit ("<invalid>", span)
            | None, None -> teaching_or_hex_shaped_pkh span value))
    | S.String_literal { value; span } -> (
        match decode_quoted_pkh span value with
        | Some decoded -> P.Bytes_lit (decoded, span)
        | None -> P.Bytes_lit ("<invalid>", span))
    | S.Datum_field_ref { field; _ } ->
        (match find_record_field field with
         | None -> P.Bytes_datum field.S.spelling
         | Some declared -> (
             match declared.S.typ with
             | S.Scalar S.PaymentKeyHash -> P.Bytes_datum field.S.spelling
             | _ ->
                 add "PASC-P5-E005" field.S.span
                   (Printf.sprintf
                      "datum field %S has type %s, expected PaymentKeyHash"
                      field.S.spelling (v2_type_name declared.S.typ));
                 P.Bytes_datum field.S.spelling))
    | S.Identifier ident -> (
        match find_pkh_constant ident.S.spelling with
        | Some constant -> P.Bytes_lit (constant.P.value, ident.S.span)
        | None -> (
            match
              ( find_int_constant ident.S.spelling,
                find_constant ident.S.spelling )
            with
            | Some _, _ | _, Some _ ->
                add "PASC-P5-E005" ident.S.span
                  "expected a PaymentKeyHash element or Datum.<field>";
                P.Bytes_lit ("<invalid>", ident.S.span)
            | None, None ->
                teaching_or_hex_shaped_pkh ident.S.span ident.S.spelling))
    | S.Redeemer_bytes_field { context; index; index_span; _ } ->
        ignore (expect_context context);
        let index = match redeemer_field_index index_span index with
          | Some index -> index
          | None -> 0 in
        P.Bytes_redeemer_field { index; index_span }
    (* I-P lane (gap-closure 2026-10-03): [Ctx.OwnHash] — the running
       script's own credential payload as a bytes operand. The dotted path
       names its context binding like every other context read, so a wrong
       context spelling is a located diagnostic on the read. *)
    | S.Own_hash_ref { context; _ } ->
        ignore (expect_context context);
        P.Bytes_own_hash (S.span_of_expr expr)
    (* XR lane (gap-closure 2026-10-03): [Ctx.RewardCred] — the rewarding
       ScriptInfo's stake credential payload as a bytes operand. *)
    | S.Reward_cred_ref { context; _ } ->
        ignore (expect_context context);
        P.Bytes_reward_cred (S.span_of_expr expr)
    | S.Output_datum_bytes_field
        { context; output; output_span; field; field_span; _ } ->
        let output, output_span, field, field_span =
          output_datum_operand ~context ~output ~output_span ~field
            ~field_span
        in
        P.Bytes_output_datum_field { output; output_span; field; field_span }
    | S.Redeemer_int_field { span = read_span; _ } ->
        add "PASC-P5-E005" read_span
          "Context.Redeemer.IntField(n) reads an Integer — bytes slots take \
           a signer literal/const, Datum.<field>, \
           Context.Redeemer.BytesField(n), or \
           Context.Tx.OutputDatum(<output>).BytesField(<field>)";
        P.Bytes_lit ("<invalid>", read_span)
    | S.Redeemer_tag { span = read_span; _ } ->
        add "PASC-P5-E005" read_span
          "Context.Redeemer.Tag reads an Integer — bytes slots take a \
           signer literal/const, Datum.<field>, or \
           Context.Redeemer.BytesField(n)";
        P.Bytes_lit ("<invalid>", read_span)
    | S.Output_datum_int_field { span = read_span; _ } ->
        add "PASC-P5-E005" read_span
          "Context.Tx.OutputDatum(<output>).IntField(<field>) reads an \
           Integer — bytes slots take a signer literal/const, Datum.<field>, \
           Context.Redeemer.BytesField(n), or \
           Context.Tx.OutputDatum(<output>).BytesField(<field>)";
        P.Bytes_lit ("<invalid>", read_span)
    | S.Output_datum_tag { span = read_span; _ } ->
        add "PASC-P5-E005" read_span
          "Context.Tx.OutputDatum(<output>).Tag reads an Integer — bytes \
           slots take a signer literal/const, Datum.<field>, \
           Context.Redeemer.BytesField(n), or \
           Context.Tx.OutputDatum(<output>).BytesField(<field>)";
        P.Bytes_lit ("<invalid>", read_span)
    | _ ->
        add "PASC-P5-E005" use_span
          "expected a PaymentKeyHash element or Datum.<field>";
        P.Bytes_lit ("<invalid>", use_span)
  in
  let rec expect_int_operand expr =
    let named =
      match expr with
      | S.Payment_key_hash_literal { value; span } -> Some (value, span)
      | S.Identifier ident -> Some (ident.S.spelling, ident.S.span)
      | _ -> None
    in
    let refuse_literal_zero_divisor rhs rhs_term =
      match rhs_term with
      | P.Int_lit b when Z.equal b Z.zero ->
          add "PASC-P5-E026" (S.span_of_expr rhs)
            "literal zero divisor: division and modulo by 0 always reject at \
             run time — this static use is refused here, located, instead of \
             compiling a program that can only fail";
          true
      | _ -> false
    in
    match expr, named with
    | S.Integer_literal { value; _ }, _ -> P.Int_lit value
    | S.Lovelace_literal { value; _ }, _ -> P.Int_lit value
    | S.Posix_time_literal { value; _ }, _ -> P.Int_lit value
    | S.Datum_field_ref { field; _ }, _ ->
        (match find_record_field field with
         | None -> P.Int_datum field.S.spelling
         | Some declared -> (
             match declared.S.typ with
             | S.Scalar S.Integer | S.Scalar S.PosixTime | S.Scalar S.Lovelace ->
                 P.Int_datum field.S.spelling
             | _ ->
                 add "PASC-P5-E005" field.S.span
                   (Printf.sprintf
                      "datum field %S has type %s, expected Integer, PosixTime, \
                       or Lovelace"
                      field.S.spelling (v2_type_name declared.S.typ));
                 P.Int_datum field.S.spelling))
    | S.Redeemer_int_field { context; index; index_span; _ }, _ ->
        ignore (expect_context context);
        let index = match redeemer_field_index index_span index with
          | Some index -> index
          | None -> 0 in
        P.Int_redeemer_field { index; index_span }
    | S.Redeemer_tag { context; span }, _ ->
        ignore (expect_context context);
        P.Int_redeemer_tag span
    | S.Output_datum_int_field
        { context; output; output_span; field; field_span; _ }, _ ->
        let output, output_span, field, field_span =
          output_datum_operand ~context ~output ~output_span ~field
            ~field_span
        in
        P.Int_output_datum_field { output; output_span; field; field_span }
    | S.Output_datum_tag { context; output; output_span; _ }, _ ->
        ignore (expect_context context);
        let output =
          match read_index ~what:"output" output_span output with
          | Some output -> output
          | None -> 0
        in
        P.Int_output_datum_tag { output; output_span }
    | S.Redeemer_bytes_field { span = read_span; _ }, _ ->
        add "PASC-P5-E005" read_span
          "Context.Redeemer.BytesField(n) reads bytes — integer slots take \
           an integer literal/const, Datum.<field>, \
           Context.Redeemer.IntField(n), Context.Redeemer.Tag, or \
           Context.Tx.OutputDatum(<output>).IntField(<field>)";
        P.Int_lit Z.zero
    | S.Output_datum_bytes_field { span = read_span; _ }, _ ->
        add "PASC-P5-E005" read_span
          "Context.Tx.OutputDatum(<output>).BytesField(<field>) reads bytes \
           — integer slots take an integer literal/const, Datum.<field>, \
           Context.Redeemer.IntField(n), Context.Redeemer.Tag, or \
           Context.Tx.OutputDatum(<output>).IntField(<field>)";
        P.Int_lit Z.zero
    (* M-P (gap-closure 2026-10-03): infix integer arithmetic. Literal-only
       trees fold here with exact Z arithmetic — the truncating pair
       (Z.div toward zero, Z.rem sign of the dividend), matching the UPLC
       lowering (quotientInteger / remainderInteger, the backend DEF-A-01
       law). A literal zero divisor refuses at check time (PASC-P5-E026);
       dynamic trees carry [P.Int_arith] to the lowering routes. *)
    | S.Arith { op; lhs; rhs; span }, _ -> (
        let lhs_term = expect_int_operand lhs in
        let rhs_term = expect_int_operand rhs in
        let pascore_op =
          match op with
          | S.Mul -> P.AMul
          | S.Div -> P.ADiv
          | S.Mod -> P.AMod
        in
        match lhs_term, rhs_term with
        | P.Int_lit a, P.Int_lit b ->
            let folded =
              match op with
              | S.Mul -> P.Int_lit (Z.mul a b)
              | S.Div ->
                  if refuse_literal_zero_divisor rhs rhs_term then
                    P.Int_lit Z.zero
                  else P.Int_lit (Z.div a b)
              | S.Mod ->
                  if refuse_literal_zero_divisor rhs rhs_term then
                    P.Int_lit Z.zero
                  else P.Int_lit (Z.rem a b)
            in
            folded
        | _ ->
            if op <> S.Mul then
              ignore (refuse_literal_zero_divisor rhs rhs_term);
            P.Int_arith { op = pascore_op; lhs = lhs_term; rhs = rhs_term; span })
    | _, Some (name, span) -> (
        match find_int_constant name with
        | Some (_, value, _) -> P.Int_lit value
        | None ->
            add "PASC-P5-E005" span
              (match find_pkh_constant name, find_constant name with
               | Some _, _ | _, Some _ ->
                   "expected an integer literal, integer const, or Datum.<field>"
               | None, None ->
                   Printf.sprintf "unknown integer constant %S" name);
            P.Int_lit Z.zero)
    | _, None ->
        add "PASC-P5-E005" (S.span_of_expr expr)
          "expected an integer literal, integer const, or Datum.<field>";
        P.Int_lit Z.zero
  in
  let expect_digest_operand expr =
    let use_span = S.span_of_expr expr in
    match expr with
    | S.Payment_key_hash_literal { value; span } -> (
        (* R2 lane (review B2, 2026-11-03): an undeclared hex-alphabet
           name must not become digest bytes — refuse E005 (quote it or
           declare a constant), like the asset slots. Non-hex names keep
           the P1 W001 teaching warning. The odd-length case refuses
           here, naming the identifier, instead of the generic
           downstream E022. *)
        match find_pkh_constant value with
        | Some constant -> P.Bytes_lit (constant.P.value, span)
        | None ->
            if is_hex_alphabet value then (
              add "PASC-P5-E005" span
                (Printf.sprintf
                   "undeclared hexadecimal Sha256 digest identifier %S must \
                    be a quoted hex literal or a declared constant \
                    (unquoted hex must not become digest bytes)" value);
              P.Bytes_lit (value, span))
            else (
              warn teaching_atom_warning_code span
                (teaching_atom_warning_message ~label:"Sha256 digest" value);
              P.Bytes_lit (value, span)))
    | S.Identifier ident -> (
        match find_pkh_constant ident.S.spelling with
        | Some constant -> P.Bytes_lit (constant.P.value, ident.S.span)
        | None ->
            if is_hex_alphabet ident.S.spelling then (
              add "PASC-P5-E005" ident.S.span
                (Printf.sprintf
                   "undeclared hexadecimal Sha256 digest identifier %S must \
                    be a quoted hex literal or a declared constant \
                    (unquoted hex must not become digest bytes)"
                   ident.S.spelling);
              P.Bytes_lit (ident.S.spelling, ident.S.span))
            else (
              warn teaching_atom_warning_code ident.S.span
                (teaching_atom_warning_message ~label:"Sha256 digest"
                   ident.S.spelling);
              P.Bytes_lit (ident.S.spelling, ident.S.span)))
    | S.String_literal { value; span } -> P.Bytes_lit (value, span)
    | S.Datum_field_ref { field; _ } ->
        ignore (find_record_field field);
        P.Bytes_datum field.S.spelling
    | S.Own_hash_ref { span = read_span; _ } ->
        add "PASC-P5-E005" read_span
          "Ctx.OwnHash names the running script's own credential, not a \
           Sha256 digest — the digest operand is the expected hash bytes";
        P.Bytes_lit ("", read_span)
    | S.Reward_cred_ref { span = read_span; _ } ->
        add "PASC-P5-E005" read_span
          "Ctx.RewardCred names the stake credential being rewarded, not a \
           Sha256 digest — the digest operand is the expected hash bytes";
        P.Bytes_lit ("", read_span)
    | S.Redeemer_bytes_field { span = read_span; _ }
    | S.Redeemer_int_field { span = read_span; _ }
    | S.Redeemer_tag { span = read_span; _ } ->
        add "PASC-P5-E010" read_span
          "a Sha256 digest operand names the expected digest (literal or \
           Datum.<field>) — the preimage hashed is the redeemer itself, so \
           a Context.Redeemer read cannot be a digest";
        P.Bytes_lit ("", read_span)
    | S.Output_datum_bytes_field { span = read_span; _ }
    | S.Output_datum_int_field { span = read_span; _ }
    | S.Output_datum_tag { span = read_span; _ } ->
        add "PASC-P5-E010" read_span
          "a Sha256 digest operand names the expected digest (literal or \
           Datum.<field>) — the preimage hashed is the redeemer itself, so \
           a Context.Tx.OutputDatum read cannot be a digest";
        P.Bytes_lit ("", read_span)
    | _ ->
        add "PASC-P5-E010" use_span
          "expected a sha256 digest literal or Datum.<field>";
        P.Bytes_lit ("", use_span)
  in
  (* VP lane (gap-closure 2026-10-03): currency-symbol / token-name bytes.
     Quoted literals must be even-length lowercase/uppercase hex, at most
     32 bytes (the ledger's policy-id / token-name cap); the empty string
     is the empty byte string (the Ada pair is spelled ("", "")). Bare
     identifiers stay teaching raw-byte spellings (as with SignedBy) but a
     hex-shaped identifier refuses — baking hex text as UTF-8 bytes is the
     silent-bug class the PAS-08 law refuses for key hashes. *)
  let decode_asset_bytes ~label span value =
    let len = String.length value in
    let fail message =
      add "PASC-P5-E005" span
        (Printf.sprintf "%s: %s" label message);
      None
    in
    if len land 1 = 1 then
      fail (Printf.sprintf "quoted %s must be even-length hex" label)
    else if len > 64 then
      fail
        (Printf.sprintf
           "quoted %s exceeds the 32-byte ledger cap (64 hex characters)"
           label)
    else if
      not
        (String.for_all
           (function '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true | _ -> false)
           value)
    then fail (Printf.sprintf "quoted %s must be hexadecimal" label)
    else
      let decoded = Bytes.create (len / 2) in
      let digit c =
        match c with
        | '0' .. '9' -> Char.code c - Char.code '0'
        | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
        | _ -> Char.code c - Char.code 'A' + 10
      in
      String.iteri
        (fun i c ->
          if i land 1 = 0 then
            Bytes.set decoded (i / 2)
              (Char.chr ((digit c * 16) + digit value.[i + 1])))
        value;
      Some (Bytes.to_string decoded)
  in
  let refuse_hex_shaped_asset ~label span value =
    add "PASC-P5-E005" span
      (Printf.sprintf
         "undeclared hexadecimal %s identifier %S must be a quoted hex \
          literal or a declared constant (unquoted hex must not become a \
          UTF-8 teaching atom)"
         label value)
  in
  let expect_asset_bytes_operand ~label expr =
    let use_span = S.span_of_expr expr in
    match expr with
    | S.String_literal { value; span } -> (
        match decode_asset_bytes ~label span value with
        | Some decoded -> P.Bytes_lit (decoded, span)
        | None -> P.Bytes_lit ("", span))
    | S.Payment_key_hash_literal { value; span } -> (
        match find_pkh_constant value with
        | Some constant -> P.Bytes_lit (constant.P.value, span)
        | None ->
            if is_hex_alphabet value && String.length value land 1 = 0 then
              refuse_hex_shaped_asset ~label span value
            else
              (match find_int_constant value, find_constant value with
               | Some _, _ | _, Some _ ->
                   add "PASC-P5-E005" span
                     (Printf.sprintf
                        "expected a %s quoted hex literal, Datum.<field>, or \
                         declared constant" label)
               | None, None ->
                   warn teaching_atom_warning_code span
                     (teaching_atom_warning_message ~label value));
            P.Bytes_lit (value, span))
    | S.Identifier ident -> (
        match find_pkh_constant ident.S.spelling with
        | Some constant -> P.Bytes_lit (constant.P.value, ident.S.span)
        | None ->
            if is_hex_alphabet ident.S.spelling
               && String.length ident.S.spelling land 1 = 0 then
              refuse_hex_shaped_asset ~label ident.S.span ident.S.spelling
            else
              (match
                 ( find_int_constant ident.S.spelling,
                   find_constant ident.S.spelling )
               with
               | Some _, _ | _, Some _ ->
                   add "PASC-P5-E005" ident.S.span
                     (Printf.sprintf
                        "expected a %s quoted hex literal, Datum.<field>, or \
                         declared constant" label)
               | None, None ->
                   warn teaching_atom_warning_code ident.S.span
                     (teaching_atom_warning_message ~label ident.S.spelling));
            P.Bytes_lit (ident.S.spelling, ident.S.span))
    | S.Datum_field_ref { field; _ } -> (
        match find_record_field field with
        | None -> P.Bytes_datum field.S.spelling
        | Some declared -> (
            match declared.S.typ with
            | S.Scalar S.PaymentKeyHash -> P.Bytes_datum field.S.spelling
            | _ ->
                add "PASC-P5-E005" field.S.span
                  (Printf.sprintf
                     "datum field %S has type %s, expected PaymentKeyHash \
                      (the only evidenced byte field type on this surface)"
                     field.S.spelling (v2_type_name declared.S.typ));
                P.Bytes_datum field.S.spelling))
    (* I-P lane (gap-closure 2026-10-03): [Ctx.OwnHash] as an asset-bytes
       operand — the role-token spelling (a mint/policy key equal to the
       running script's own credential). *)
    | S.Own_hash_ref { context; _ } ->
        ignore (expect_context context);
        P.Bytes_own_hash (S.span_of_expr expr)
    | _ ->
        add "PASC-P5-E005" use_span
          (Printf.sprintf
             "expected a %s quoted hex literal, Datum.<field>, or declared \
              constant" label);
        P.Bytes_lit ("", use_span)
  in
  let validate_finite code label span value =
    if not (Z.fits_int value) then
      add code span (label ^ " is outside the finite backend integer range")
  in
  let validate_int_operand code label span = function
    | P.Int_lit value ->
        validate_finite code label span value;
        if Z.sign value < 0 then add code span (label ^ " must be non-negative")
    | P.Int_datum _ -> ()
    (* R-P redeemer reads and D-P output-datum reads carry no literal to
       range-check here; the indices were validated at resolution time
       (PASC-P5-E025) and the values are decoded (fail-closed) at run
       time. *)
    | P.Int_redeemer_field _ | P.Int_redeemer_tag _ -> ()
    | P.Int_output_datum_field _ | P.Int_output_datum_tag _ -> ()
    (* M-P: a dynamic arithmetic tree carries no single literal; its
       literal leaves are finite-range-checked, while the non-negative law
       stays a use-site law — a computed bound is checked live by the
       leg's [guard_non_negative] at run time. *)
    | P.Int_arith { lhs; rhs; _ } ->
        let rec leaf = function
          | P.Int_lit value -> validate_finite code label span value
          | P.Int_datum _ -> ()
          | P.Int_redeemer_field _ | P.Int_redeemer_tag _ -> ()
          | P.Int_output_datum_field _ | P.Int_output_datum_tag _ -> ()
          | P.Int_arith { lhs; rhs; _ } -> leaf lhs; leaf rhs
        in
        leaf lhs;
        leaf rhs
  in
  let resolve_requirement = function
    | S.V2_signed_by { context; signer; span; _ } ->
        P.V2_signed_by
          { context = expect_context context;
            signer = expect_bytes_operand signer; span }
    | S.V2_validity_starts_at_or_after { context; deadline; span; _ } ->
        let deadline_value = expect_int_operand deadline in
        validate_int_operand "PASC-P5-E009" "deadline"
          (S.span_of_expr deadline) deadline_value;
        P.V2_validity_starts_at_or_after
          { context = expect_context context; deadline = deadline_value; span }
    | S.V2_validity_starts_after { context; deadline; span; _ } ->
        let deadline_value = expect_int_operand deadline in
        validate_int_operand "PASC-P5-E009" "deadline"
          (S.span_of_expr deadline) deadline_value;
        P.V2_validity_starts_after
          { context = expect_context context; deadline = deadline_value; span }
    (* T-P lane (gap-closure 2026-10-03): upper-bound fences resolve their
       bound exactly like the Starts* deadline (integer literal/const,
       Datum.<field> typed Integer/PosixTime/Lovelace); the negative-literal
       law is the family's (PASC-P5-E009, "must be non-negative"). *)
    | S.V2_validity_ends_before { context; bound; span; _ } ->
        let bound_value = expect_int_operand bound in
        validate_int_operand "PASC-P5-E009" "bound" (S.span_of_expr bound)
          bound_value;
        P.V2_validity_ends_before
          { context = expect_context context; bound = bound_value; span }
    | S.V2_validity_ends_at_or_before { context; bound; span; _ } ->
        let bound_value = expect_int_operand bound in
        validate_int_operand "PASC-P5-E009" "bound" (S.span_of_expr bound)
          bound_value;
        P.V2_validity_ends_at_or_before
          { context = expect_context context; bound = bound_value; span }
    | S.V2_validity_datum_deadline { context; span; _ } ->
        ignore (find_record_field { S.spelling = "deadline"; span });
        P.V2_validity_datum_deadline { context = expect_context context; span }
    | S.V2_redeemer_message { context; message; span; _ } ->
        let message_value =
          match message with
          | S.String_literal { value; _ } -> value
          | _ ->
              add "PASC-P5-E010" (S.span_of_expr message)
                "expected a redeemer message string literal";
              ""
        in
        P.V2_redeemer_message
          { context = expect_context context; message = message_value; span }
    | S.V2_redeemer_sha256 { context; digest; span; _ } ->
        P.V2_redeemer_sha256
          { context = expect_context context;
            digest = expect_digest_operand digest; span }
    | S.V2_authority_spent { context; tx_id; index; index_span; span; _ } ->
        (* R2 lane (review B1, 2026-11-03): a bare name in TxId position is
           never raw-spelling bytes. A declared PaymentKeyHash const resolves
           to its bytes (which must be the 32-byte TxId, else E010); an
           unquoted hex-alphabet spelling refuses E005 (quote it); any other
           undeclared name refuses E010 naming the identifier. PAS-11
           amended: the TxId is a quoted 64-hex literal. *)
        let refuse_txid_undeclared ident_span name =
          if is_hex_alphabet name then (
            add "PASC-P5-E005" ident_span
              (Printf.sprintf
                 "undeclared hexadecimal authority TxId identifier %S must \
                  be a quoted 64-hex literal (quote it); unquoted hex must \
                  not become ASCII bytes" name);
            "")
          else (
            add "PASC-P5-E010" ident_span
              (Printf.sprintf
                 "unknown authority TxId %S: the TxId is a quoted 64-hex \
                  literal or a declared constant (PAS-11)" name);
            "")
        in
        let resolve_txid_name ident_span name =
          match find_pkh_constant name with
          | Some constant ->
              if String.length constant.P.value <> 32 then (
                add "PASC-P5-E010" ident_span
                  (Printf.sprintf
                     "declared constant %S is %d bytes, not the 32-byte \
                      authority TxId this slot requires (PAS-11)" name
                     (String.length constant.P.value));
                "")
              else constant.P.value
          | None -> (
              match find_int_constant name, find_constant name with
              | Some _, _ | _, Some _ ->
                  add "PASC-P5-E010" ident_span
                    (Printf.sprintf
                       "declared constant %S is not a 32-byte authority TxId \
                        (PAS-11)" name);
                  ""
              | None, None -> refuse_txid_undeclared ident_span name)
        in
        let tx_value =
          match tx_id with
          | S.Payment_key_hash_literal { value; span = name_span } ->
              resolve_txid_name name_span value
          | S.Identifier ident ->
              resolve_txid_name ident.S.span ident.S.spelling
          | S.String_literal { value; span = lit_span } -> (
              match decode_quoted_txid lit_span value with
              | Some decoded -> decoded
              | None -> "")
          | _ ->
              add "PASC-P5-E010" (S.span_of_expr tx_id)
                "expected an authority tx id literal";
              ""
        in
        if not (Z.fits_int index) then (
          add "PASC-P5-E010" index_span
            "authority index must be a finite integer";
          (* No [Z.to_int] and no substitute index — Ok is unreachable once
             diagnostics are non-empty. *)
          raise_notrace Resolve_refused);
        P.V2_authority_spent
          {
            context = expect_context context;
            tx_id = tx_value;
            index = Z.to_int index;
            span;
          }
    | S.V2_mints_exactly_one { context; span; _ } ->
        P.V2_mints_exactly_one { context = expect_context context; span }
    | S.V2_value_paid_to_at_least { context; beneficiary; amount; span; _ } ->
        let amount_value = expect_int_operand amount in
        validate_int_operand "PASC-P5-E009" "minimum amount"
          (S.span_of_expr amount) amount_value;
        P.V2_value_paid_to_at_least
          { context = expect_context context;
            beneficiary = expect_bytes_operand beneficiary;
            amount = amount_value; span }
    | S.V2_unique_count_at_least
        { context; runtime_bound; runtime_bound_span; set_name; threshold;
          threshold_span; span; _ } ->
        let set_value =
          match find_constant set_name.S.spelling with
          | Some value -> value
          | None ->
              add "PASC-P5-E004" set_name.S.span
                (Printf.sprintf "unknown configured bounded set %S" set_name.S.spelling);
              { P.name = set_name.S.spelling;
                typ = { P.id = -1; spelling = set_name.S.spelling;
                        element = P.PaymentKeyHash; capacity = Z.one; span = set_name.S.span };
                elements = []; span = set_name.S.span }
        in
        (match runtime_bound, runtime_bound_span with
        | None, _ -> ()
        | Some n, n_span ->
            let n_span = Option.value n_span ~default:span in
            if Z.compare n Z.one < 0 then
              add "PASC-P5-E010" n_span
                "runtime signatory bound must be a positive finite integer");
        if not (Z.fits_int threshold) then
          add "PASC-P5-E009" threshold_span
            "threshold is outside the finite backend integer range";
        if Z.compare threshold Z.one < 0
           || Z.compare threshold (Z.of_int (List.length set_value.P.elements)) > 0 then
          add "PASC-P5-E009" threshold_span
            "threshold must be positive and no greater than the normalized configured cardinality";
        P.V2_unique_count_at_least
          { context = expect_context context; set_value; runtime_bound; threshold;
            span; runtime_bound_span; threshold_span }
    | S.V2_output_pays_asset_at_least
        { context; party; symbol; token; quantity; span; _ } ->
        let quantity_value = expect_int_operand quantity in
        validate_int_operand "PASC-P5-E009" "asset quantity bound"
          (S.span_of_expr quantity) quantity_value;
        P.V2_output_pays_asset_at_least
          { context = expect_context context;
            party = expect_bytes_operand party;
            symbol = expect_asset_bytes_operand ~label:"currency symbol" symbol;
            token = expect_asset_bytes_operand ~label:"token name" token;
            quantity = quantity_value; span }
    | S.V2_asset_paid_to_at_least
        { context; party; symbol; token; bound; span; _ } ->
        let bound_value = expect_int_operand bound in
        validate_int_operand "PASC-P5-E009" "asset bound"
          (S.span_of_expr bound) bound_value;
        P.V2_asset_paid_to_at_least
          { context = expect_context context;
            party = expect_bytes_operand party;
            symbol = expect_asset_bytes_operand ~label:"currency symbol" symbol;
            token = expect_asset_bytes_operand ~label:"token name" token;
            bound = bound_value; span }
    | S.V2_output_pays_lovelace_at_least { context; party; lovelace; span; _ } ->
        let lovelace_value = expect_int_operand lovelace in
        validate_int_operand "PASC-P5-E009" "lovelace bound"
          (S.span_of_expr lovelace) lovelace_value;
        P.V2_output_pays_lovelace_at_least
          { context = expect_context context;
            party = expect_bytes_operand party;
            lovelace = lovelace_value; span }
    | S.V2_mints_asset_at_least { context; symbol; token; bound; span; _ } ->
        let bound_value = expect_int_operand bound in
        validate_int_operand "PASC-P5-E009" "mint bound"
          (S.span_of_expr bound) bound_value;
        P.V2_mints_asset_at_least
          { context = expect_context context;
            symbol = expect_asset_bytes_operand ~label:"currency symbol" symbol;
            token = expect_asset_bytes_operand ~label:"token name" token;
            bound = bound_value; span }
    (* R4MV: the exact-quantity mint read — the equality twin.  The
       quantity is an Integer slot of ANY sign (a negative quantity is a
       burn): finite-range literals only, no non-negative law. *)
    | S.V2_mints_asset_exactly { context; symbol; token; quantity; span; _ } ->
        let quantity_value = expect_int_operand quantity in
        (match quantity_value with
         | P.Int_lit value -> validate_finite "PASC-P5-E009" "mint quantity"
                               (S.span_of_expr quantity) value
         | P.Int_datum _ -> ()
         | P.Int_redeemer_field _ | P.Int_redeemer_tag _ -> ()
         | P.Int_output_datum_field _ | P.Int_output_datum_tag _ -> ()
         | P.Int_arith { lhs; rhs; _ } ->
             let rec leaf = function
               | P.Int_lit value ->
                   validate_finite "PASC-P5-E009" "mint quantity"
                     (S.span_of_expr quantity) value
               | P.Int_datum _ -> ()
               | P.Int_redeemer_field _ | P.Int_redeemer_tag _ -> ()
               | P.Int_output_datum_field _ | P.Int_output_datum_tag _ -> ()
               | P.Int_arith { lhs; rhs; _ } -> leaf lhs; leaf rhs
             in
             leaf lhs;
             leaf rhs);
        P.V2_mints_asset_exactly
          { context = expect_context context;
            symbol = expect_asset_bytes_operand ~label:"currency symbol" symbol;
            token = expect_asset_bytes_operand ~label:"token name" token;
            quantity = quantity_value; span }
    | S.V2_spends_asset_at_least { context; symbol; token; bound; span; _ } ->
        let bound_value = expect_int_operand bound in
        validate_int_operand "PASC-P5-E009" "input bound"
          (S.span_of_expr bound) bound_value;
        P.V2_spends_asset_at_least
          { context = expect_context context;
            symbol = expect_asset_bytes_operand ~label:"currency symbol" symbol;
            token = expect_asset_bytes_operand ~label:"token name" token;
            bound = bound_value; span }
    (* I-P lane (gap-closure 2026-10-03): own-credential equality. The
       expected credential is an ordinary bytes operand (datum field /
       const / quoted hex literal); the own side is derived from the
       transaction context at run time. *)
    | S.V2_own_hash_is { context; expected; span; _ } ->
        P.V2_own_hash_is
          { context = expect_context context;
            expected = expect_bytes_operand expected; span }
    (* XR lane (gap-closure 2026-10-03): the rewarding boundary. The
       credential operands resolve like any bytes operand (literal, const,
       or the context-derived RewardCred read); the lovelace bound is an
       ordinary integer operand with the finite/non-negative check. *)
    | S.V2_reward_cred_is { context; expected; span; _ } ->
        P.V2_reward_cred_is
          { context = expect_context context;
            expected = expect_bytes_operand expected; span }
    | S.V2_reward_cred_is_pub_key { context; span; _ } ->
        P.V2_reward_cred_is_pub_key
          { context = expect_context context; span }
    | S.V2_withdraws_from { context; cred; span; _ } ->
        P.V2_withdraws_from
          { context = expect_context context;
            cred = expect_bytes_operand cred; span }
    | S.V2_withdraws_at_least { context; cred; minimum; span; _ } ->
        let minimum_value = expect_int_operand minimum in
        validate_int_operand "PASC-P5-E009" "withdrawal minimum"
          (S.span_of_expr minimum) minimum_value;
        P.V2_withdraws_at_least
          { context = expect_context context;
            cred = expect_bytes_operand cred;
            minimum = minimum_value; span }
    (* XP lane (residual-closure R3 wave 2, 2026-10-08): the governance
       boundaries. Kind identifiers resolve against the fixed ledger
       spelling tables — an unknown name refuses located (E005) instead of
       parsing to a silent tag; the expected keys resolve like any bytes
       operand (quoted hex literal or typed const); the deposit bound is
       an ordinary integer operand with the non-negative law. *)
    | S.V2_cert_kind_is { context; kind; span; _ } -> (
        match
          Gov_boundary.kind_of_name ~table:Gov_boundary.cert_kinds
            kind.S.spelling
        with
        | Some tag ->
            P.V2_cert_kind_is
              {
                context = expect_context context;
                kind = tag;
                kind_name = kind.S.spelling;
                span;
              }
        | None ->
            add "PASC-P5-E005" kind.S.span
              (Printf.sprintf "unknown certificate kind %S (the sanctioned \
                               spellings are %s)"
                 kind.S.spelling
                 (Gov_boundary.sanctioned_spellings
                    ~table:Gov_boundary.cert_kinds));
            P.V2_cert_kind_is
              {
                context = expect_context context;
                kind = -1;
                kind_name = kind.S.spelling;
                span;
              })
    | S.V2_cert_cred_is { context; expected; span; _ } ->
        P.V2_cert_cred_is
          { context = expect_context context;
            expected = expect_bytes_operand expected; span }
    | S.V2_voter_kind_is { context; kind; span; _ } -> (
        match
          Gov_boundary.kind_of_name ~table:Gov_boundary.voter_kinds
            kind.S.spelling
        with
        | Some tag ->
            P.V2_voter_kind_is
              {
                context = expect_context context;
                kind = tag;
                kind_name = kind.S.spelling;
                span;
              }
        | None ->
            add "PASC-P5-E005" kind.S.span
              (Printf.sprintf
                 "unknown voter kind %S (the sanctioned spellings are %s)"
                 kind.S.spelling
                 (Gov_boundary.sanctioned_spellings
                    ~table:Gov_boundary.voter_kinds));
            P.V2_voter_kind_is
              {
                context = expect_context context;
                kind = -1;
                kind_name = kind.S.spelling;
                span;
              })
    | S.V2_voter_cred_is { context; expected; span; _ } ->
        P.V2_voter_cred_is
          { context = expect_context context;
            expected = expect_bytes_operand expected; span }
    | S.V2_proposal_action_is { context; kind; span; _ } -> (
        match
          Gov_boundary.kind_of_name ~table:Gov_boundary.action_kinds
            kind.S.spelling
        with
        | Some tag ->
            P.V2_proposal_action_is
              {
                context = expect_context context;
                kind = tag;
                kind_name = kind.S.spelling;
                span;
              }
        | None ->
            add "PASC-P5-E005" kind.S.span
              (Printf.sprintf
                 "unknown governance action kind %S (the sanctioned \
                  spellings are %s)"
                 kind.S.spelling
                 (Gov_boundary.sanctioned_spellings
                    ~table:Gov_boundary.action_kinds));
            P.V2_proposal_action_is
              {
                context = expect_context context;
                kind = -1;
                kind_name = kind.S.spelling;
                span;
              })
    | S.V2_proposal_deposit_at_least { context; minimum; span; _ } ->
        let minimum_value = expect_int_operand minimum in
        validate_int_operand "PASC-P5-E009" "proposal deposit bound"
          (S.span_of_expr minimum) minimum_value;
        P.V2_proposal_deposit_at_least
          { context = expect_context context;
            minimum = minimum_value; span }
  in
  let fallback_action =
    { P.id = -1; spelling = "<unknown-action>"; constructors = [];
      span = program.S.span }
  in
  let fallback_constructor action =
    { P.id = -1; owner =
        { P.id = action.P.id; spelling = action.P.spelling; kind = P.Enum;
          span = action.P.span };
      spelling = "<unknown-constructor>"; tag = -1; span = action.P.span }
  in
  let action_of_scrutinee = function
    | S.Context_redeemer { action_type; _ } -> (
        match action_for_name action_type.S.spelling with
        | Some action -> action
        | None -> fallback_action)
    | _ -> fallback_action
  in
  let resolve_scrutinee = function
    | S.Context_redeemer { context; projection; action_type; span } ->
        if not (String.equal (key projection.S.spelling) "redeemer") then
          add "PASC-P5-E018" projection.S.span
            "case projection must be Context.Redeemer";
        let action =
          match action_for_name action_type.S.spelling with
          | Some action -> action
          | None ->
              add "PASC-P5-E016" action_type.S.span
                (Printf.sprintf "unknown action type %S" action_type.S.spelling);
              fallback_action
        in
        let nominal =
          match action.P.constructors with
          | constructor :: _ -> constructor.P.owner
          | [] ->
              { P.id = action.P.id; spelling = action.P.spelling; kind = P.Enum;
                span = action.P.span }
        in
        P.Context_redeemer
          { context = expect_context context; context_span = context.S.span;
            projection_span = projection.S.span; action_type = nominal; span }
    | expr ->
        add "PASC-P5-E018" (S.span_of_expr expr)
          "case scrutinee must be Context.Redeemer";
        P.Integer_literal (Z.zero, S.span_of_expr expr)
  in
  let span_of_typed_statement = function
    | P.V2_accept span -> span
    | P.V2_require (_, span) -> span
    | P.V2_case { span; _ } -> span
  in
  let first_statement_after_accept_list body =
    let rec go = function
      | [] -> None
      | P.V2_accept _ :: next :: _ -> Some next
      | _ :: rest -> go rest
    in
    go body
  in
  let rec resolve_statement = function
    | S.V2_accept span -> P.V2_accept span
    | S.V2_require { requirement; span } ->
        P.V2_require (resolve_requirement requirement, span)
    | S.V2_call { span; name = _ } ->
        (* Unfolding already reported PASC-P5-E024; keep a located accept so
           later shape checks stay attached to the call site. *)
        P.V2_accept span
    | S.V2_case { scrutinee; arms; default; span } ->
        let action = action_of_scrutinee scrutinee in
        let typed_arms =
          List.map
            (fun (arm : S.v2_case_arm) ->
              let constructor =
                match List.find_opt
                        (fun (constructor : P.v2_action_constructor) ->
                          String.equal (key constructor.P.spelling)
                            (key arm.S.label.S.spelling))
                        action.P.constructors with
                | Some constructor -> constructor
                | None ->
                    add "PASC-P5-E017" arm.S.label.S.span
                      (Printf.sprintf "unknown action constructor %S"
                         arm.S.label.S.spelling);
                    fallback_constructor action
              in
              { P.constructor; body = List.map resolve_statement arm.S.body;
                span = arm.S.span })
            arms
        in
        let labels = List.map (fun (arm : S.v2_case_arm) -> key arm.S.label.S.spelling) arms in
        let rec duplicate_arm_labels seen = function
          | [] -> ()
          | (arm : S.v2_case_arm) :: rest ->
              if List.mem (key arm.S.label.S.spelling) seen then (
                add "PASC-P5-E021" arm.S.label.S.span
                  (Printf.sprintf "duplicate case arm %S" arm.S.label.S.spelling);
                duplicate_arm_labels seen rest)
              else duplicate_arm_labels (key arm.S.label.S.spelling :: seen) rest
        in
        duplicate_arm_labels [] arms;
        let missing_constructors =
          List.filter
            (fun (constructor : P.v2_action_constructor) ->
              not (List.mem (key constructor.P.spelling) labels))
            action.P.constructors
        in
        let missing_span =
          if missing_constructors = [] then action.P.span
          else if List.length action.P.constructors <> 2 then
            (* Non-pair declarations used to be refused at the type name
               ("exactly two constructors"). Exhaustive N-arm cases never
               reach here; incomplete ones keep that declaration site. *)
            action_name_span action
          else if
            List.length missing_constructors = List.length action.P.constructors
          then action_name_span action
          else action.P.span
        in
        List.iter
          (fun (constructor : P.v2_action_constructor) ->
            add "PASC-P5-E016" missing_span
              (Printf.sprintf "missing case arm %S" constructor.P.spelling))
          missing_constructors;
        (* Require shape is require* + accept. Enrolled predicates that have
           no case-arm residual (MintsExactlyOne, …) still parse so lowering
           can fail-close with PASC-P5-E022 rather than a statement-shape
           E019. Nested case / missing accept remain E019. *)
        let rec branch_shape body =
          match body with
          | [ P.V2_accept _ ] -> true
          | P.V2_require _ :: rest -> branch_shape rest
          | _ -> false
        in
        List.iter2
          (fun (surface_arm : S.v2_case_arm) (typed_arm : P.v2_case_arm) ->
            (* Post-accept statements are reported as located E012 by the
               recursive terminality walk; do not also emit E019 for the same
               arm when the shape failure is exactly non-terminal accept. *)
            match first_statement_after_accept_list typed_arm.P.body with
            | Some _ -> ()
            | None ->
                if not (branch_shape typed_arm.P.body) then
                  add "PASC-P5-E019" surface_arm.S.span
                    (Printf.sprintf "wrong statement shape for %s case arm"
                       surface_arm.S.label.S.spelling))
          arms typed_arms;
        if default <> [] then
          add "PASC-P5-E020" span "extra default case arm is not permitted";
        P.V2_case
          { scrutinee = resolve_scrutinee scrutinee; action; arms = typed_arms;
            default = List.map resolve_statement default; span }
  in
  let body = List.map resolve_statement expanded_body in
  let rec validate_accept_terminality stmts =
    (match first_statement_after_accept_list stmts with
    | Some stmt ->
        add "PASC-P5-E012" (span_of_typed_statement stmt)
          "accept must be the final statement"
    | None -> ());
    List.iter
      (function
        | P.V2_case { arms; default; _ } ->
            List.iter
              (fun (arm : P.v2_case_arm) ->
                validate_accept_terminality arm.P.body)
              arms;
            validate_accept_terminality default
        | P.V2_accept _ | P.V2_require _ -> ())
      stmts
  in
  let body_shape_ok body =
    match body with
    | [ P.V2_case _ ] -> true
    | _ -> (
        match List.rev body with
        | P.V2_accept _ :: prefix ->
            List.for_all (function P.V2_require _ -> true | _ -> false) prefix
        | _ -> false)
  in
  validate_accept_terminality body;
  if
    (match first_statement_after_accept_list body with
    | Some _ -> false
    | None -> not (body_shape_ok body))
  then
    add "PASC-P5-E012" program.S.span "wrong canonical v2 statement shape";
  let diagnostics = List.rev !diagnostics in
  if diagnostics <> [] then Error diagnostics
  else
    Ok
      ( { P.name = program.S.name.S.spelling; name_span = program.S.name.S.span;
          parameters; purpose = program.S.purpose; sets = List.map snd set_types;
          constants; pkh_constants; actions; records = typed_records; body;
          span = program.S.span },
        List.rev !warnings )
  with Resolve_refused -> Error (List.rev !diagnostics)

let resolve_v2 (program : S.v2_program) =
  resolve_v2_with_set_expr_spans ~set_expr_spans:[] program
