(** Additive typed CardaLog IR. [check_program] retains source-order safety;
    [check_declarative_program] validates rule bodies without scheduling them. *)

module StringMap = Map.Make (String)
module StringSet = Set.Make (String)
type typ =
  | Integer
  | String
  | Named of string
type mode =
  | In
  | Out
type determinism =
  | Det
  | Semidet
  | Multi
  | Nondet
type multiplicity =
  | Set
  | Bag
type declaration_argument = {
  source : Syntax.argument;
  span : Syntax.span;
  typ : typ;
  mode : mode;
}
type declaration = {
  source : Syntax.predicate_decl;
  span : Syntax.span;
  name : string;
  arguments : declaration_argument list;
  determinism : determinism;
  multiplicity : multiplicity;
}
type term = {
  source : Syntax.term;
  span : Syntax.span;
  typ : typ;
}
type atom = {
  source : Syntax.atom;
  span : Syntax.span;
  predicate : string;
  arguments : term list;
}
type aggregate =
  | Count of {
      source : Syntax.aggregate;
      span : Syntax.span;
      result : term;
    }
  | Sum of {
      source : Syntax.aggregate;
      span : Syntax.span;
      value : term;
      result : term;
    }
type comparison = {
  source : Syntax.comparison;
  span : Syntax.span;
  left : term;
  operator : Syntax.comparison_operator;
  right : term;
}
type arithmetic = {
  source : Syntax.arithmetic;
  span : Syntax.span;
  left : term;
  operator : Syntax.arithmetic_operator;
  right : term;
  result : term;
}
type binding_state = string list
type goal = {
  source : Syntax.goal;
  span : Syntax.span;
  negated : bool;
  atom : atom;
  aggregate : aggregate option;
  comparison : comparison option;
  arithmetic : arithmetic option;
  binding_before : binding_state;
  binding_after : binding_state;
}
type rule = {
  source : Syntax.rule;
  span : Syntax.span;
  head : atom;
  body : goal list;
}
type query = {
  source : Syntax.goal Syntax.located list;
  span : Syntax.span;
  goals : goal list;
}
type statement_form =
  | Predicate of declaration
  | Fact of atom
  | Rule of rule
  | Query of query
type statement = {
  source : Syntax.statement;
  span : Syntax.span;
  form : statement_form;
}
type program = statement list
type error = {
  code : string;
  span : Syntax.span;
  message : string;
}
type signature = {
  arguments : declaration_argument list;
}
type variables = typ StringMap.t
type bound = StringSet.t
let string_of_typ = function
  | Integer -> "integer"
  | String -> "string"
  | Named name -> name
let string_of_mode = function In -> "in" | Out -> "out"
let string_of_determinism = function
  | Det -> "det"
  | Semidet -> "semidet"
  | Multi -> "multi"
  | Nondet -> "nondet"
let string_of_syntax_type = function
  | Syntax.Integer -> Integer
  | Syntax.String -> String
  | Syntax.Named name -> Named name
let string_of_syntax_mode = function
  | Syntax.In -> In
  | Syntax.Out -> Out
let string_of_syntax_determinism = function
  | Syntax.Det -> Det
  | Syntax.Semidet -> Semidet
  | Syntax.Multi -> Multi
  | Syntax.Nondet -> Nondet
let multiplicity_of_syntax = function
  | None -> Set
  | Some { Syntax.node = Syntax.Bag; _ } -> Bag
let typ_equal left right =
  match (left, right) with
  | Integer, Integer | String, String -> true
  | Named left, Named right -> String.equal left right
  | _ -> false
let make_error code span message = { code; span; message }
let format_error error =
  Printf.sprintf "%s: %s: %s" error.code
    (Syntax.string_of_span error.span)
    error.message
let string_of_error = format_error
let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let reserved_aggregate_error span name =
  match name with
  | "count" | "sum" ->
      Error
        (make_error "CLOG-E2012" span
           (Printf.sprintf "predicate `%s` is reserved as the aggregate builtin" name))
  | _ -> Ok ()
(* M-L (gap-closure 2026-10-03): `mul`/`div`/`mod` are reserved as the
   integer arithmetic evaluation builtins, exactly on the count/sum
   aggregate-builtin precedent (CLOG-E2012): a user declaration or ground
   fact under one of these names would silently lose its goals to the
   evaluation-builtin reading. *)
let reserved_arithmetic_error span name =
  match name with
  | "mul" | "div" | "mod" ->
      Error
        (make_error "CLOG-E2915" span
           (Printf.sprintf
              "predicate `%s` is reserved as the arithmetic evaluation builtin; spell the evaluation as `%s(Left, Right, Result)` in a rule body"
              name name))
  | _ -> Ok ()
let checked_argument (argument : Syntax.argument Syntax.located) =
  {
    source = argument.node;
    span = argument.span;
    typ = string_of_syntax_type argument.node.typ.node;
    mode = string_of_syntax_mode argument.node.mode.node;
  }
let checked_declaration
    (declaration : Syntax.predicate_decl Syntax.located) : declaration =
  {
    source = declaration.node;
    span = declaration.span;
    name = declaration.node.name.node;
    arguments = List.map checked_argument declaration.node.arguments;
    determinism = string_of_syntax_determinism declaration.node.determinism.node;
    multiplicity = multiplicity_of_syntax declaration.node.multiplicity;
  }
let declaration_signature declaration =
  { arguments = List.map checked_argument declaration.Syntax.arguments }

let syntax_type_of_checked = function
  | Integer -> Syntax.Integer
  | String -> Syntax.String
  | Named name -> Syntax.Named name

let syntax_mode_of_checked = function In -> Syntax.In | Out -> Syntax.Out

let implicit_argument span (typ, mode) : declaration_argument =
  let source : Syntax.argument =
    { typ = { node = syntax_type_of_checked typ; span };
      mode = { node = syntax_mode_of_checked mode; span } }
  in
  { source; span; typ; mode }

let implicit_signature span arguments =
  { arguments = List.map (implicit_argument span) arguments }

let narrowing_relation_signatures span =
  let named name = Named name in
  [ ("plutus", [ (named "plutus_version", In) ]);
    ("context", [ (named "script_context", Out) ]);
    ("residual_sc", []);
    ("script",
     [ (named "script_context", Out); (named "script_info_pattern", Out) ]);
    ("datum", [ (named "datum", In); (named "datum_pattern", Out) ]);
    ("redeemer",
     [ (named "script_context", In); (named "redeemer_pattern", Out) ]);
    ("tx", [ (named "script_context", In); (named "tx_info", Out) ]);
    ("signatories",
     [ (named "tx_info", In); (named "signatory_list", Out) ]);
    ("member",
     [ (named "payment_key_hash", In); (named "signatory_list", In) ]);
    ("validity_from", [ (named "tx_info", In); (Integer, Out) ]);
    ("mints_exactly_one", []);
    ("authority_spent", [ (String, In); (Integer, In) ]);
    ("always_accept", []);
    ("accept", []) ]
  |> List.fold_left
       (fun environment (name, arguments) ->
         StringMap.add name (implicit_signature span arguments) environment)
       StringMap.empty

let goal_predicate (goal : Syntax.goal Syntax.located) =
  match goal.node.comparison with
  | Some _ -> None
  | None -> Some goal.node.atom.node.predicate.node

let uses_narrowing_relations (source : Syntax.program) =
  List.exists
    (fun (statement : Syntax.statement Syntax.located) ->
      match statement.node with
      | Syntax.Query goals ->
          List.exists
            (fun goal ->
              match goal_predicate goal with
              | Some ("context" | "script") -> true
              | _ -> false)
            goals
      | Syntax.Predicate _ | Syntax.Fact _ | Syntax.Rule _ -> false)
    source

let goal_atom_predicate (goal : Syntax.goal Syntax.located) =
  goal.node.atom.node.predicate.node

let statement_uses_predicate (statement : Syntax.statement Syntax.located) name =
  match statement.node with
  | Syntax.Fact atom -> String.equal atom.node.predicate.node name
  | Syntax.Rule rule ->
      String.equal rule.head.node.predicate.node name
      || List.exists
           (fun goal -> String.equal (goal_atom_predicate goal) name)
           rule.body
  | Syntax.Query goals ->
      List.exists
        (fun goal -> String.equal (goal_atom_predicate goal) name)
        goals
  | Syntax.Predicate _ -> false

let predicate_is_used source name =
  List.exists
    (fun statement -> statement_uses_predicate statement name)
    source

let user_declares_predicate source name =
  List.exists
    (fun (statement : Syntax.statement Syntax.located) ->
      match statement.node with
      | Syntax.Predicate declaration ->
          String.equal declaration.name.node name
      | Syntax.Fact _ | Syntax.Rule _ | Syntax.Query _ -> false)
    source

(** Cardano script-purpose atoms. A source may state [purpose(certifying).]
    or [script_purpose(proposing).] without a user [pred] line; the argument
    is a kernel purpose atom, not an FC* catalog name. A user declaration of
    the same name keeps ownership (GEN-7 [pred purpose(string::in)]). *)
let add_purpose_implicits environment source span =
  let purpose_sig = implicit_signature span [ (Named "script_purpose", In) ] in
  List.fold_left
    (fun environment name ->
      if
        (not (StringMap.mem name environment))
        && (not (user_declares_predicate source name))
        && predicate_is_used source name
      then StringMap.add name purpose_sig environment
      else environment)
    environment [ "purpose"; "script_purpose" ]

let collect_declarations (source : Syntax.program) :
    (signature StringMap.t, error) result =
  let add_statement environment (statement : Syntax.statement Syntax.located) =
    match statement.node with
    | Syntax.Predicate declaration ->
        let name = declaration.name.node in
        let* () = reserved_aggregate_error declaration.name.span name in
        let* () = reserved_arithmetic_error declaration.name.span name in
        if StringMap.mem name environment then
          Error
            (make_error "CLOG-E2010" declaration.name.span
               (Printf.sprintf "duplicate predicate declaration `%s`" name))
        else
          Ok
            (StringMap.add name (declaration_signature declaration) environment)
    | Syntax.Fact _ | Syntax.Rule _ | Syntax.Query _ -> Ok environment
  in
  let initial =
    if uses_narrowing_relations source then
      match source with
      | statement :: _ -> narrowing_relation_signatures statement.span
      | [] -> StringMap.empty
    else StringMap.empty
  in
  let* environment =
    List.fold_left
      (fun result statement ->
        let* environment = result in
        add_statement environment statement)
      (Ok initial) source
  in
  let span =
    match source with
    | statement :: _ -> statement.span
    | [] ->
        {
          Syntax.start_pos = { filename = ""; line = 1; column = 1 };
          end_pos = { filename = ""; line = 1; column = 1 };
        }
  in
  Ok (add_purpose_implicits environment source span)

let signature_for (environment : signature StringMap.t)
    (predicate : string Syntax.located) ~arity : (signature, error) result =
  let* () = reserved_aggregate_error predicate.span predicate.node in
  let* () = reserved_arithmetic_error predicate.span predicate.node in
  match StringMap.find_opt predicate.node environment with
  | Some signature -> Ok signature
  | None when Nongoal.is_dynamic_database_shape predicate.node arity ->
      Error
        (make_error Nongoal.dynamic_database predicate.span
           (Nongoal.dynamic_database_message predicate.node))
  | None when Nongoal.is_meta_call_shape predicate.node arity ->
      Error
        (make_error Nongoal.meta_call predicate.span Nongoal.meta_call_message)
  | None ->
      Error
        (make_error "CLOG-E2001" predicate.span
           (Printf.sprintf "predicate `%s` is not declared" predicate.node))

let type_mismatch span expected actual =
  Error
    (make_error "CLOG-E2002" span
       (Printf.sprintf "expected type %s, found %s" (string_of_typ expected)
          (string_of_typ actual)))

let is_hex_digit = function
  | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
  | _ -> false

let payment_key_hash_literal_error =
  "quoted payment_key_hash literal must be exactly 56 hexadecimal characters \
   (28 bytes)"

let currency_symbol_literal_error =
  "quoted currency_symbol literal must be exactly 56 hexadecimal characters \
   (28 bytes)"

let token_name_literal_error =
  "quoted token_name literal must be 0-64 hexadecimal characters (0-32 bytes)"

let script_hash_literal_error =
  "quoted script_hash literal must be exactly 56 hexadecimal characters \
   (28 bytes)"

(* V-L (gap-closure 2026-10-03): the nominal types whose quoted literals are
   hex-decoded, exactly like the payment_key_hash precedent (FAM-2/LD-D4).
   currency_symbol is a 28-byte policy id; token_name is 0-32 arbitrary
   bytes. Atoms keep the untyped atom contract for every nominal except
   payment_key_hash (FAM-2/LD-D4: a free atom is never a key); only the
   quoted-literal spelling gains the typed decode. *)
(* I-L (gap-closure 2026-10-03): script_hash is the 28-byte credential
   payload nominal of the running validator's own Plutus V3 script
   credential; datum-declared credentials spell it as a quoted typed
   literal, and equality against the context-derived credential is bytewise
   on the decoded payload. *)
let nominal_accepts_hex_literal = function
  | "payment_key_hash" | "currency_symbol" | "token_name" | "script_hash" ->
      true
  | _ -> false

let hex_literal_error type_name =
  match type_name with
  | "currency_symbol" -> currency_symbol_literal_error
  | "token_name" -> token_name_literal_error
  | "script_hash" -> script_hash_literal_error
  | _ -> payment_key_hash_literal_error

let decode_hex_nominal_literal type_name (value : string) :
    (string, string) result =
  let n = String.length value in
  let exact =
    match type_name with
    | "token_name" -> n <= 64 && n mod 2 = 0
    | _ -> n = 56
  in
  if not (exact && String.for_all is_hex_digit value) then
    Error (hex_literal_error type_name)
  else if String.equal type_name "token_name" && n = 0 then
    (* DEBT-CLG-EMPTY-TOKEN-NAME: the ledger allows an empty token name,
       so the token-name spelling "" decodes to the empty byte string.
       Every other nominal keeps the shared decoder's nonempty contract —
       only this arm bypasses Hex.decode, which still refuses "". *)
    Ok ""
  else
    match Cabol_common.Hex.decode value with
    | Some bytes -> Ok (Bytes.to_string bytes)
    | None -> Error (hex_literal_error type_name)

let decode_payment_key_hash_literal (value : string) : (string, string) result =
  decode_hex_nominal_literal "payment_key_hash" value

let check_term (variables : variables) (expected : typ)
    (source : Syntax.term Syntax.located) : (term * variables, error) result =
  match source.node with
  | Syntax.Integer_literal _ ->
      if typ_equal expected Integer then
        Ok ({ source = source.node; span = source.span; typ = Integer }, variables)
      else type_mismatch source.span expected Integer
  | Syntax.String_literal value -> (
      match expected with
      | String ->
          Ok
            ( { source = source.node; span = source.span; typ = String },
              variables )
      | Named type_name when nominal_accepts_hex_literal type_name -> (
          match decode_hex_nominal_literal type_name value with
          | Ok _ ->
              Ok
                (
                  {
                    source = source.node;
                    span = source.span;
                    typ = Named type_name;
                  },
                  variables )
          | Error msg -> Error (make_error "CLOG-E2013" source.span msg))
      | Named _ ->
          (* Non-hex-literal Named types keep the prior atom-only contract. *)
          type_mismatch source.span expected String
      | Integer -> type_mismatch source.span expected String)
  | Syntax.Atom name -> (
      match expected with
      | Named nominal when String.equal nominal "payment_key_hash" ->
          (* FAM-2/LD-D4: a free atom is never a key. A payment_key_hash
             position takes only pkh('56-hex') or a declared key variable. *)
          Error
            (make_error "CLOG-E2013" source.span
               (Printf.sprintf
                  "free atom `%s` in a payment_key_hash position: a key \
                   position takes only pkh('56-hex') or a declared key \
                   variable (FAM-2/LD-D4)"
                  name))
      | Named nominal ->
          Ok
            ( {
                source = source.node;
                span = source.span;
                typ = Named nominal;
              },
              variables )
      | Integer | String ->
          type_mismatch source.span expected (Named name))
  | Syntax.Variable name -> (
      if String.equal name "_" then
        Error
          (make_error "CLOG-E2011" source.span
             "anonymous variables are deferred until occurrence-unique binding identity exists")
      else
      match StringMap.find_opt name variables with
      | None ->
          Ok
            ( { source = source.node; span = source.span; typ = expected },
              StringMap.add name expected variables )
      | Some previous when typ_equal previous expected ->
          Ok ({ source = source.node; span = source.span; typ = previous }, variables)
      | Some previous ->
          Error
            (make_error "CLOG-E2004" source.span
               (Printf.sprintf
                  "variable `%s` was previously used as %s and is used as %s here"
                  name (string_of_typ previous) (string_of_typ expected))))
  | Syntax.Compound _ -> (
      match expected with
      | Named ("script_info_pattern" | "datum_pattern" | "redeemer_pattern") ->
          (* Relational narrowing uses compounds as constructor patterns.
             The enclosing reserved relation owns the nominal type; variables
             inside the pattern are bound structurally by the Out position
             and receive their scalar type at their first typed use. *)
          Ok ({ source = source.node; span = source.span; typ = expected }, variables)
      | Integer | String | Named _ ->
          Error
            (make_error "CLOG-E2008" source.span
               "compound term typing is deferred until constructor declarations exist"))
let rec check_terms variables expected sources span =
  match (expected, sources) with
  | [], [] -> Ok ([], variables)
  | expected :: expected_rest, source :: source_rest ->
      let* checked, variables = check_term variables expected source in
      let* checked_rest, variables =
        check_terms variables expected_rest source_rest span
      in
      Ok (checked :: checked_rest, variables)
  | _ -> Error (make_error "CLOG-E2002" span "predicate argument arity does not match declaration")
let check_atom (environment : signature StringMap.t) (variables : variables)
    (source : Syntax.atom Syntax.located) : (atom * variables * signature, error) result =
  let* signature =
    signature_for environment source.node.predicate
      ~arity:(List.length source.node.arguments)
  in
  let expected =
    List.map (fun (argument : declaration_argument) -> argument.typ)
      signature.arguments
  in
  if List.length expected <> List.length source.node.arguments then
    Error
      (make_error "CLOG-E2002" source.node.predicate.span
         (Printf.sprintf "predicate `%s` expects arity %d, found %d"
            source.node.predicate.node (List.length expected)
            (List.length source.node.arguments)))
  else
    let* arguments, variables =
      check_terms variables expected source.node.arguments source.span
    in
    Ok
      ( {
          source = source.node;
          span = source.span;
          predicate = source.node.predicate.node;
          arguments;
        },
        variables,
        signature )
let binding_state (bound : bound) : binding_state = StringSet.elements bound

let make_checked_goal (source : Syntax.goal Syntax.located) ~negated ~atom
    ~aggregate ~comparison ~arithmetic ~binding_before
    ~binding_after =
  {
    source = source.node;
    span = source.span;
    negated;
    atom;
    aggregate;
    comparison;
    arithmetic;
    binding_before;
    binding_after;
  }

let variable_is_bound bound (source : Syntax.term Syntax.located) =
  match source.node with
  | Syntax.Variable name -> StringSet.mem name bound
  | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _
  | Syntax.Compound _ -> true
let count_key_is_ground bound (source : Syntax.term Syntax.located) =
  match source.node with
  | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _ -> true
  | Syntax.Variable name -> StringSet.mem name bound
  | Syntax.Compound _ -> false
let check_aggregate_relation ~ground_inputs ~value_name
    (environment : signature StringMap.t) (variables : variables) (bound : bound)
    (source : Syntax.atom Syntax.located) :
    (atom * variables * signature * term option, error) result =
  let* signature =
    signature_for environment source.node.predicate
      ~arity:(List.length source.node.arguments)
  in
  let expected = signature.arguments in
  if List.length expected <> List.length source.node.arguments then
    Error
      (make_error "CLOG-E2002" source.node.predicate.span
         (Printf.sprintf "predicate `%s` expects arity %d, found %d"
            source.node.predicate.node (List.length expected)
            (List.length source.node.arguments)))
  else
    let check_ground_filter (term : Syntax.term Syntax.located) name =
      if ground_inputs && not (StringSet.mem name bound) then
        Error
          (match value_name with
           | None ->
               make_error "CLOG-E2023" term.span
                 "counted relation In group keys must be literals or already-bound variables"
           | Some _ ->
               make_error "CLOG-E2003" term.span
                 (Printf.sprintf "sum filter variable `%s` is not bound before this goal"
                    name))
      else Ok ()
    in
    let rec loop variables checked selector arguments sources =
      match arguments, sources with
      | [], [] ->
          (match value_name, selector with
           | Some _, None ->
               Error
                 (make_error "CLOG-E2022" source.span
                    "sum value must occur exactly once at an Integer Out column")
           | _ -> Ok (List.rev checked, variables, selector))
      | (argument : declaration_argument) :: arguments,
        (term : Syntax.term Syntax.located) :: sources ->
          let anonymous = { source = term.node; span = term.span; typ = argument.typ } in
          let* checked_term, variables, selector =
            match value_name, term.node with
            | None, Syntax.Variable "_" ->
                if argument.mode = Out then Ok (anonymous, variables, selector)
                else
                  Error
                    (make_error "CLOG-E2023" term.span
                       "counted relation In group keys must be literals or already-bound variables")
            | None, _ when argument.mode = Out ->
                Error
                  (make_error "CLOG-E2022" term.span
                     "counted relation Out columns must be exactly anonymous `_`")
            | Some name, Syntax.Variable actual when String.equal name actual ->
                if argument.mode <> Out || argument.typ <> Integer then
                  Error
                    (make_error "CLOG-E2022" term.span
                       "sum value must occur exactly once at an Integer Out column")
                else if Option.is_some selector then
                  Error
                    (make_error "CLOG-E2022" term.span
                       "sum value occurs more than once in the target atom")
                else
                  let temporary = StringMap.add name Integer variables in
                  let* checked_term, _temporary = check_term temporary Integer term in
                  Ok (checked_term, StringMap.remove name variables, Some checked_term)
            | Some _, Syntax.Variable "_" -> Ok (anonymous, variables, selector)
            | _, Syntax.Variable name ->
                let* () =
                  if Option.is_some value_name then check_ground_filter term name
                  else if argument.mode = In && ground_inputs
                  then check_ground_filter term name
                  else Ok ()
                in
                let* checked_term, variables =
                  check_term variables argument.typ term
                in
                Ok (checked_term, variables, selector)
            | _, Syntax.Compound _ ->
                if Option.is_some value_name then
                  Error
                    (make_error "CLOG-E2008" term.span
                       "compound terms are unsupported in sum target atoms")
                else
                  let* checked_term, variables = check_term variables argument.typ term in
                  Ok (checked_term, variables, selector)
            | _, (Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _) ->
                let* checked_term, variables =
                  check_term variables argument.typ term
                in
                if argument.mode = In && ground_inputs
                   && not (count_key_is_ground bound term)
                then
                  Error
                    (make_error "CLOG-E2023" term.span
                       "counted relation In group keys must be literals or already-bound variables")
                else Ok (checked_term, variables, selector)
          in
          loop variables (checked_term :: checked) selector arguments sources
      | _ ->
          Error
            (make_error "CLOG-E2002" source.span
               "predicate argument arity does not match declaration")
    in
    let* arguments, variables, selector =
      loop variables [] None expected source.node.arguments
    in
    let variables =
      match value_name with
      | Some name -> StringMap.remove name variables
      | None -> variables
    in
    Ok
      ( { source = source.node; span = source.span;
          predicate = source.node.predicate.node; arguments },
        variables, signature, selector )
let aggregate_result_error aggregate_name span =
  make_error "CLOG-E2021" span
    (aggregate_name ^ " result must be a fresh, non-anonymous Integer variable")

type aggregate_descriptor = {
  name : string;
  value_name : string option;
  result_source : Syntax.term Syntax.located;
}

let check_aggregate_result ~aggregate_name ~selector_name ~bound
    (variables : variables) (source : Syntax.term Syntax.located) :
    (term * variables * bound, error) result =
  match source.node with
  | Syntax.Variable name ->
      if String.equal name "_" || Some name = selector_name then
        Error (aggregate_result_error aggregate_name source.span)
      else
        let* checked, variables = check_term variables Integer source in
        if StringSet.mem name bound then
          Error (aggregate_result_error aggregate_name source.span)
        else Ok (checked, variables, StringSet.add name bound)
  | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _
  | Syntax.Compound _ ->
      Error (aggregate_result_error aggregate_name source.span)

let checked_aggregate_marker (aggregate : Syntax.aggregate Syntax.located)
    (descriptor : aggregate_descriptor) value result =
  match descriptor.value_name, value with
  | None, None ->
      Ok (Count { source = aggregate.node; span = aggregate.span; result })
  | Some _, Some value ->
      Ok (Sum { source = aggregate.node; span = aggregate.span; value; result })
  | _ ->
      Error
        (make_error "CLOG-E2404" aggregate.span
           "checked aggregate marker kind does not match its source")

let aggregate_name = function Syntax.Count _ -> "count" | Syntax.Sum _ -> "sum"

let aggregate_descriptor ~bound (aggregate : Syntax.aggregate Syntax.located) =
  match aggregate.node with
  | Syntax.Count { result; _ } ->
      Ok { name = "count"; value_name = None; result_source = result }
  | Syntax.Sum { value; result; _ } ->
      (match value.node with
      | Syntax.Variable name when not (String.equal name "_") ->
          if StringSet.mem name bound then
            Error
              (make_error "CLOG-E2021" value.span
                 "sum value must be fresh and unbound before the aggregate")
          else Ok { name = "sum"; value_name = Some name; result_source = result }
      | _ ->
          Error
            (make_error "CLOG-E2021" value.span
               "sum value must be a fresh, non-anonymous variable"))

let checked_comparison_atom (source : Syntax.goal Syntax.located) =
  {
    source = source.node.atom.node;
    span = source.node.atom.span;
    predicate = "<comparison>";
    arguments = [];
  }

let check_comparison ~bound (_environment : signature StringMap.t)
    (variables : variables) (source : Syntax.goal Syntax.located)
    (comparison : Syntax.comparison Syntax.located) :
    (goal * variables * bound, error) result =
  if source.node.negated then
    Error
      (make_error "CLOG-E2026" source.span
         "comparison goals cannot be negated")
  else
    let* () =
      match comparison.node.operator.node with
      | Syntax.Greater_equal | Syntax.Less_equal -> Ok ()
    in
    let before = Option.value bound ~default:StringSet.empty |> binding_state in
    let check_operand variables operand =
      let* checked, variables = check_term variables Integer operand in
      let* () =
        match bound, operand.node with
        | Some bound, Syntax.Variable name when not (StringSet.mem name bound) ->
            Error
              (make_error "CLOG-E2003" operand.span
                 (Printf.sprintf
                    "comparison input variable `%s` is not bound before this goal"
                    name))
        | _ -> Ok ()
      in
      Ok (checked, variables)
    in
    let* left, variables = check_operand variables comparison.node.left in
    let* right, variables = check_operand variables comparison.node.right in
    let checked_comparison =
      {
        source = comparison.node;
        span = comparison.span;
        left;
        operator = comparison.node.operator.node;
        right;
      }
    in
    Ok
      ( make_checked_goal source ~negated:false
          ~atom:(checked_comparison_atom source) ~aggregate:None
          ~comparison:(Some checked_comparison) ~arithmetic:None ~binding_before:before
          ~binding_after:before,
        variables, Option.value bound ~default:StringSet.empty )
let checked_arithmetic_atom (source : Syntax.goal Syntax.located) =
  {
    source = source.node.atom.node;
    span = source.node.atom.span;
    predicate = "<arithmetic>";
    arguments = [];
  }

let arithmetic_result_error span =
  make_error "CLOG-E2912" span
    "arithmetic result must be a fresh, unbound Integer variable"

(* M-L (gap-closure 2026-10-03): the checked evaluation form for integer
   `mul`/`div`/`mod` (WO-M-L). Both operands must be ground BEFORE the goal
   (CLG-07 "arithmetic after grounding") — bound variables or integer
   literals; the result must be a fresh, unbound Integer variable, which the
   goal binds (so a later >=/<= comparison can consume it). `div`/`mod` by a
   LITERAL zero divisor is refused here, at check time, with a located
   diagnostic (the static half of the division-by-zero law); a zero divisor
   that only appears at runtime is refused fail-closed by the reference
   executor (CLOG-E2918). `div` truncates toward zero; `mod` is the
   remainder of that truncating division (sign follows the dividend), the
   exact pair UPLC `divideInteger`/`remainderInteger` lower to. *)
let check_arithmetic ~bound (_environment : signature StringMap.t)
    (variables : variables) (source : Syntax.goal Syntax.located)
    (arithmetic : Syntax.arithmetic Syntax.located) :
    (goal * variables * bound, error) result =
  if source.node.negated then
    Error
      (make_error "CLOG-E2910" source.span
         "arithmetic goals cannot be negated")
  else
    let bound_set = Option.value bound ~default:StringSet.empty in
    let before = binding_state bound_set in
    let check_operand variables operand =
      let* checked, variables = check_term variables Integer operand in
      let* () =
        match bound, operand.node with
        | Some bound, Syntax.Variable name
          when not (StringSet.mem name bound) ->
            Error
              (make_error "CLOG-E2911" operand.span
                 (Printf.sprintf
                    "arithmetic input variable `%s` is not bound before this goal"
                    name))
        | _ -> Ok ()
      in
      Ok (checked, variables)
    in
    let* left, variables = check_operand variables arithmetic.node.left in
    let* () =
      match arithmetic.node.operator.node, arithmetic.node.right.node with
      | (Syntax.Div | Syntax.Mod) as operator, Syntax.Integer_literal value
        when Z.equal value Z.zero ->
          let code, verb =
            match operator with
            | Syntax.Div -> ("CLOG-E2913", "division")
            | Syntax.Mod -> ("CLOG-E2914", "modulo")
            | Syntax.Mul -> assert false
          in
          Error
            (make_error code arithmetic.node.right.span
               (Printf.sprintf
                  "%s by the literal integer 0 divisor is refused at check time; %s by zero is undefined"
                  verb verb))
      | _ -> Ok ()
    in
    let* right, variables = check_operand variables arithmetic.node.right in
    let* result, variables, bound_after =
      match arithmetic.node.result.node with
      | Syntax.Variable name when not (String.equal name "_") ->
          if StringSet.mem name bound_set then
            Error (arithmetic_result_error arithmetic.node.result.span)
          else
            let* checked, variables =
              check_term variables Integer arithmetic.node.result
            in
            Ok (checked, variables, StringSet.add name bound_set)
      | _ -> Error (arithmetic_result_error arithmetic.node.result.span)
    in
    let checked_arithmetic =
      {
        source = arithmetic.node;
        span = arithmetic.span;
        left;
        operator = arithmetic.node.operator.node;
        right;
        result;
      }
    in
    Ok
      ( make_checked_goal source ~negated:false
          ~atom:(checked_arithmetic_atom source) ~aggregate:None ~comparison:None
          ~arithmetic:(Some checked_arithmetic) ~binding_before:before
          ~binding_after:(binding_state bound_after),
        variables, bound_after )

let check_positive_inputs (bound : bound)
    (arguments : declaration_argument list)
    (sources : Syntax.term Syntax.located list) (span : Syntax.span) :
    (unit, error) result =
  let rec loop arguments sources =
    match (arguments, sources) with
    | [], [] -> Ok ()
    | argument :: arguments, source :: sources ->
        let* () =
          match argument.mode with
          | In ->
              if variable_is_bound bound source then Ok ()
              else
                Error
                  (make_error "CLOG-E2003" source.span
                     (match source.node with
                     | Syntax.Variable name ->
                         Printf.sprintf
                           "input variable `%s` is not bound before this goal"
                           name
                     | _ -> "input argument is not ground before this goal"))
          | Out -> Ok ()
        in
        loop arguments sources
    | _ ->
        Error
          (make_error "CLOG-E2002" span
             "predicate argument arity does not match declaration")
  in
  loop arguments sources

let check_positive_outputs (bound : bound)
    (arguments : declaration_argument list)
    (sources : Syntax.term Syntax.located list) (span : Syntax.span) :
    (bound, error) result =
  let anonymous_pattern_name name =
    String.length name > 0 && name.[0] = '_'
  in
  let rec bind_pattern call_bound seen (source : Syntax.term Syntax.located) =
    match source.node with
    | Syntax.Variable name when anonymous_pattern_name name ->
        Ok (call_bound, seen)
    | Syntax.Variable name
      when not (StringSet.mem name call_bound)
           && not (StringSet.mem name seen) ->
        Ok (StringSet.add name call_bound, StringSet.add name seen)
    | Syntax.Variable _ ->
        Error
          (make_error "CLOG-E2009" source.span
             "positive out pattern variables must be fresh")
    | Syntax.Compound { arguments; _ } ->
        List.fold_left
          (fun result argument ->
            let* call_bound, seen = result in
            bind_pattern call_bound seen argument)
          (Ok (call_bound, seen)) arguments
    | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _ ->
        Ok (call_bound, seen)
  in
  let rec loop call_bound seen arguments sources =
    match (arguments, sources) with
    | [], [] -> Ok call_bound
    | argument :: arguments, (source : Syntax.term Syntax.located) :: sources -> (
        match argument.mode with
        | In -> loop call_bound seen arguments sources
        | Out -> (
            match source.node with
            | Syntax.Variable name
              when not (StringSet.mem name call_bound)
                   && not (StringSet.mem name seen) ->
                loop (StringSet.add name call_bound) (StringSet.add name seen)
                  arguments sources
            | Syntax.Compound _ as pattern ->
                let* call_bound, seen =
                  bind_pattern call_bound seen { source with node = pattern }
                in
                loop call_bound seen arguments sources
            | _ ->
                Error
                  (make_error "CLOG-E2009" source.span
                     "positive out arguments must be fresh variables")))
    | _ ->
        Error
          (make_error "CLOG-E2002" span
             "predicate argument arity does not match declaration")
  in
  loop bound StringSet.empty arguments sources
let rec check_negated_variables (bound : bound)
    (source : Syntax.term Syntax.located) : (unit, error) result =
  match source.node with
  | Syntax.Variable name when not (StringSet.mem name bound) ->
      Error
        (make_error "CLOG-E2006" source.span
           (Printf.sprintf
              "negated goal contains unbound variable `%s`" name))
  | Syntax.Compound { arguments; _ } ->
      let rec loop = function
        | [] -> Ok ()
        | term :: rest ->
            let* () = check_negated_variables bound term in
            loop rest
      in
  loop arguments
  | Syntax.Atom _ | Syntax.Variable _ | Syntax.Integer_literal _
  | Syntax.String_literal _ -> Ok ()

let check_aggregate_goal (environment : signature StringMap.t)
    (variables : variables) (bound : bound)
    (source : Syntax.goal Syntax.located)
    (aggregate : Syntax.aggregate Syntax.located) ~ground_inputs :
    (goal * variables * bound, error) result =
  if source.node.negated then
    Error
      (make_error "CLOG-E2020" source.span
         (aggregate_name aggregate.node ^ " aggregates cannot be negated"))
  else
    let* descriptor = aggregate_descriptor ~bound aggregate in
    let before = binding_state bound in
    let* atom, variables, _signature, target_value =
      check_aggregate_relation ~ground_inputs
        ~value_name:descriptor.value_name environment variables bound source.node.atom
    in
    let* value =
      match aggregate.node, target_value with
      | Syntax.Count _, None -> Ok None
      | Syntax.Sum { value = source; _ }, Some value ->
          Ok (Some { source = source.node; span = source.span; typ = value.typ })
      | _ ->
          Error
            (make_error "CLOG-E2404" aggregate.span
               "aggregate selector does not match its target relation")
    in
    let* result, variables, bound_after =
      check_aggregate_result ~aggregate_name:descriptor.name
        ~selector_name:descriptor.value_name ~bound variables descriptor.result_source
    in
    let* aggregate = checked_aggregate_marker aggregate descriptor value result in
    Ok
      ( make_checked_goal source ~negated:false ~atom ~aggregate:(Some aggregate)
          ~comparison:None ~arithmetic:None ~binding_before:before
          ~binding_after:(binding_state bound_after),
        variables, bound_after )
let rec reject_aggregate_local locals (source : Syntax.term Syntax.located) =
  match source.node with
  | Syntax.Variable name when StringSet.mem name locals ->
      Error
        (make_error "CLOG-E2021" source.span
           (Printf.sprintf "aggregate-local Sum selector `%s` cannot be reused" name))
  | Syntax.Compound { arguments; _ } ->
      List.fold_left
        (fun result term -> let* () = result in reject_aggregate_local locals term)
        (Ok ()) arguments
  | Syntax.Atom _ | Syntax.Variable _ | Syntax.Integer_literal _
  | Syntax.String_literal _ -> Ok ()

let aggregate_local_name (goal : goal) =
  match goal.aggregate with
  | Some (Sum { value = { source = Syntax.Variable name; _ }; _ }) -> Some name
  | Some (Count _) | Some (Sum _) | None -> None

let check_goal ~aggregate_locals (environment : signature StringMap.t)
    (variables : variables) (bound : bound) (source : Syntax.goal Syntax.located) :
    (goal * variables * bound, error) result =
  let aggregate_terms =
    match source.node.aggregate with
    | Some { node = Syntax.Count { result; _ }; _ } -> [ result ]
    | Some { node = Syntax.Sum { value; result; _ }; _ } -> [ value; result ]
    | None -> []
  in
  let* () =
    List.fold_left
      (fun result term -> let* () = result in reject_aggregate_local aggregate_locals term)
      (Ok ())
      (source.node.atom.node.arguments @ aggregate_terms)
  in
  let* () =
    match source.node.comparison with
    | None -> Ok ()
    | Some comparison ->
        let* () = reject_aggregate_local aggregate_locals comparison.node.left in
        reject_aggregate_local aggregate_locals comparison.node.right
  in
  match source.node.comparison, source.node.aggregate, source.node.arithmetic with
  | Some comparison, None, None ->
      check_comparison ~bound:(Some bound) environment variables source comparison
  | Some _, Some _, _ ->
      Error (make_error "CLOG-E2026" source.span "comparison goal cannot carry an aggregate marker")
  | Some _, None, Some _ ->
      Error (make_error "CLOG-E2026" source.span "comparison goal cannot carry an arithmetic marker")
  | None, Some _, Some _ ->
      Error
        (make_error "CLOG-E2917" source.span
           "arithmetic goal cannot carry an aggregate marker")
  | None, Some ({ node = (Syntax.Count _ | Syntax.Sum _); _ } as aggregate), None ->
      check_aggregate_goal environment variables bound source aggregate
        ~ground_inputs:true
  | None, None, Some arithmetic ->
      check_arithmetic ~bound:(Some bound) environment variables source arithmetic
  | None, None, None ->
  let rec check_anonymous = function
    | [] -> Ok ()
    | term :: rest -> (
        match term.Syntax.node with
        | Syntax.Variable "_" ->
            Error
              (make_error "CLOG-E2011" term.span
                 "anonymous variables are deferred until occurrence-unique binding identity exists")
        | _ -> check_anonymous rest)
  in
  let* () = check_anonymous source.node.atom.node.arguments in
  let* atom, variables, signature =
    check_atom environment variables source.node.atom
  in
  let* () =
    if source.node.negated then
      let rec check_modes (arguments : declaration_argument list)
          (sources : Syntax.term Syntax.located list) : (unit, error) result =
        match (arguments, sources) with
        | [], [] -> Ok ()
        | argument :: arguments, term :: sources -> (
            match argument.mode with
            | In -> check_modes arguments sources
            | Out ->
                Error
                  (make_error "CLOG-E2009" term.span
                     "negated calls must have only in arguments"))
        | _ ->
            Error
              (make_error "CLOG-E2002" source.node.atom.span
                 "predicate argument arity does not match declaration")
      in
      check_modes signature.arguments source.node.atom.node.arguments
    else Ok ()
  in
  let before = binding_state bound in
  if source.node.negated then
    let rec check_all = function
      | [] -> Ok ()
      | term :: rest ->
          let* () = check_negated_variables bound term in
          check_all rest
    in
    let* () = check_all source.node.atom.node.arguments in
    Ok
      ( make_checked_goal source ~negated:true ~atom ~aggregate:None
          ~comparison:None ~arithmetic:None ~binding_before:before ~binding_after:before,
        variables,
        bound )
  else
    let* () =
      check_positive_inputs bound signature.arguments
        source.node.atom.node.arguments source.node.atom.span
    in
    let* bound_after =
      check_positive_outputs bound signature.arguments
        source.node.atom.node.arguments source.node.atom.span
    in
    Ok
      ( make_checked_goal source ~negated:false ~atom ~aggregate:None
          ~comparison:None ~arithmetic:None ~binding_before:before
          ~binding_after:(binding_state bound_after),
        variables,
        bound_after )

let rec first_unbound_head_variable bound =
  function
  | [] -> None
  | source :: rest -> (
      match source.Syntax.node with
      | Syntax.Variable name when not (StringSet.mem name bound) ->
          Some source
      | Syntax.Compound { arguments; _ } -> (
          match first_unbound_head_variable bound arguments with
          | Some source -> Some source
          | None -> first_unbound_head_variable bound rest)
      | Syntax.Atom _ | Syntax.Variable _ | Syntax.Integer_literal _
      | Syntax.String_literal _ -> first_unbound_head_variable bound rest)
let check_rule (environment : signature StringMap.t) (source : Syntax.rule)
    (span : Syntax.span) : (rule, error) result =
  let* head, variables, _ = check_atom environment StringMap.empty source.head in
  let rec check_body locals variables bound checked = function
    | [] -> (
        match
          first_unbound_head_variable bound source.head.node.arguments
        with
        | Some term ->
            Error
              (make_error "CLOG-E2007" term.span
                 "head variable is not bound by a successful positive body goal")
        | None ->
            Ok
              {
                source;
                span;
                head;
                body = List.rev checked;
              })
    | goal :: rest ->
        let* checked_goal, variables, bound =
          check_goal ~aggregate_locals:locals environment variables bound goal
        in
        let locals =
          match aggregate_local_name checked_goal with
          | Some name -> StringSet.add name locals
          | None -> locals
        in
        check_body locals variables bound (checked_goal :: checked) rest
  in
  check_body StringSet.empty variables StringSet.empty [] source.body
let check_query (environment : signature StringMap.t)
    (sources : Syntax.goal Syntax.located list) (span : Syntax.span) :
    (query, error) result =
  let rec loop variables bound checked = function
    | [] -> Ok { source = sources; span; goals = List.rev checked }
    | (source : Syntax.goal Syntax.located) :: rest ->
        (match source.node.aggregate with
        | Some ({ node = (Syntax.Count _ | Syntax.Sum _); _ } as aggregate) ->
            Error
              (make_error "CLOG-E2025" source.span
                 (aggregate_name aggregate.node
                 ^ " aggregates in source Queries are deferred until query scheduling exists"))
        | None when Option.is_some source.node.arithmetic ->
            Error
              (make_error "CLOG-E2916" source.span
                 "arithmetic evaluation goals in source Queries are deferred \
                  until query scheduling exists; use them in rule bodies")
        | None ->
            let* goal, variables, bound =
              check_goal ~aggregate_locals:StringSet.empty environment variables bound source
            in
            loop variables bound (goal :: checked) rest)
  in
  loop StringMap.empty StringSet.empty [] sources
let check_fact (environment : signature StringMap.t)
    (source : Syntax.atom Syntax.located) : (atom, error) result =
  let rec first_variable (terms : Syntax.term Syntax.located list) =
    match terms with
    | [] -> None
    | term :: rest -> (
        match term.node with
        | Syntax.Variable "_" -> Some (`Anonymous, term)
        | Syntax.Variable _ -> Some (`Variable, term)
        | Syntax.Compound _ -> first_variable rest
        | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _ ->
            first_variable rest)
  in
  let* () = reserved_aggregate_error source.node.predicate.span source.node.predicate.node in
  let* () =
    reserved_arithmetic_error source.node.predicate.span source.node.predicate.node
  in
  match first_variable source.node.arguments with
  | Some (`Anonymous, term) ->
      Error
        (make_error "CLOG-E2011" term.span
           "anonymous variables are deferred until occurrence-unique binding identity exists")
  | Some (`Variable, term) ->
      Error (make_error "CLOG-E2005" term.span "facts must be ground")
  | None ->
  let* atom, _variables, _ = check_atom environment StringMap.empty source in
  Ok atom
let check_statement (environment : signature StringMap.t)
    (source : Syntax.statement Syntax.located) : (statement, error) result =
  match source.node with
  | Syntax.Predicate declaration ->
      Ok
        {
          source = source.node;
          span = source.span;
          form = Predicate (checked_declaration { node = declaration; span = source.span });
        }
  | Syntax.Fact atom ->
      let* atom = check_fact environment atom in
      Ok { source = source.node; span = source.span; form = Fact atom }
  | Syntax.Rule rule ->
      let* rule = check_rule environment rule source.span in
      Ok { source = source.node; span = source.span; form = Rule rule }
  | Syntax.Query goals ->
      let* query = check_query environment goals source.span in
      Ok { source = source.node; span = source.span; form = Query query }

let check_program (source : Syntax.program) : (program, error) result =
  let* environment = collect_declarations source in
  let rec loop checked = function
    | [] -> Ok (List.rev checked)
    | statement :: rest ->
        let* checked_statement = check_statement environment statement in
        loop (checked_statement :: checked) rest
  in
  loop [] source
let check_declarative_goal (environment : signature StringMap.t)
    (variables : variables) (source : Syntax.goal Syntax.located) :
    (goal * variables, error) result =
  match source.node.comparison, source.node.aggregate, source.node.arithmetic with
  | Some comparison, None, None ->
      check_comparison ~bound:None environment variables source comparison
      |> Result.map (fun (goal, variables, _bound) -> (goal, variables))
  | Some _, Some _, _ ->
      Error (make_error "CLOG-E2026" source.span "comparison goal cannot carry an aggregate marker")
  | Some _, None, Some _ ->
      Error (make_error "CLOG-E2026" source.span "comparison goal cannot carry an arithmetic marker")
  | None, Some _, Some _ ->
      Error
        (make_error "CLOG-E2917" source.span
           "arithmetic goal cannot carry an aggregate marker")
  | None, Some ({ node = (Syntax.Count _ | Syntax.Sum _); _ } as aggregate), None ->
      let* goal, variables, _bound =
        check_aggregate_goal environment variables StringSet.empty source aggregate
          ~ground_inputs:false
      in
      Ok ({ goal with binding_before = []; binding_after = [] }, variables)
  | None, None, Some arithmetic ->
      let* goal, variables, _bound =
        check_arithmetic ~bound:None environment variables source arithmetic
      in
      Ok ({ goal with binding_before = []; binding_after = [] }, variables)
  | None, None, None ->
      let* atom, variables, _signature =
        check_atom environment variables source.node.atom
      in
      Ok
        ( make_checked_goal source ~negated:source.node.negated ~atom
            ~aggregate:None ~comparison:None ~arithmetic:None ~binding_before:[]
            ~binding_after:[],
          variables )

let check_declarative_rule (environment : signature StringMap.t)
    (source : Syntax.rule) (span : Syntax.span) : (rule, error) result =
  let* head, variables, _signature =
    check_atom environment StringMap.empty source.head
  in
  let rec check_body variables checked = function
    | [] -> Ok { source; span; head; body = List.rev checked }
    | goal :: rest ->
        let* checked_goal, variables =
          check_declarative_goal environment variables goal
        in
        check_body variables (checked_goal :: checked) rest
  in
  check_body variables [] source.body
let check_declarative_statement (environment : signature StringMap.t)
    (source : Syntax.statement Syntax.located) : (statement, error) result =
  match source.node with
  | Syntax.Predicate declaration ->
      Ok
        {
          source = source.node;
          span = source.span;
          form = Predicate (checked_declaration { node = declaration; span = source.span });
        }
  | Syntax.Fact atom ->
      let* atom = check_fact environment atom in
      Ok { source = source.node; span = source.span; form = Fact atom }
  | Syntax.Rule rule ->
      let* rule = check_declarative_rule environment rule source.span in
      Ok { source = source.node; span = source.span; form = Rule rule }
  | Syntax.Query goals ->
      let* query = check_query environment goals source.span in
      Ok { source = source.node; span = source.span; form = Query query }

let check_declarative_program (source : Syntax.program) : (program, error) result =
  let* environment = collect_declarations source in
  let rec loop checked = function
    | [] -> Ok (List.rev checked)
    | statement :: rest ->
        let* checked_statement =
          check_declarative_statement environment statement
        in
        loop (checked_statement :: checked) rest
  in
  loop [] source
