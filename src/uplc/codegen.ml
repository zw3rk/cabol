(** Code generator from CPS AST to UPLC AST *)

open Cabol_cps.Cps_ast
open Uplc_ast
module Error = Codegen_error

(** Generate fresh variable names for UPLC *)
let fresh_var =
  let counter = ref 0 in
  fun prefix ->
    incr counter;
    Printf.sprintf "%s_%d" prefix !counter

(** Field position information *)
module FieldInfo = struct
  type t = {
    datum_fields : (string * int) list;
    redeemer_fields : (string * int) list;
    context_fields : (string * int) list;
  }

  let empty = { datum_fields = []; redeemer_fields = []; context_fields = [] }

  let lookup_field_position field_name record_name field_info =
    match record_name with
    | "datum" -> List.assoc_opt field_name field_info.datum_fields
    | "redeemer" -> List.assoc_opt field_name field_info.redeemer_fields
    | "scriptContext" -> List.assoc_opt field_name field_info.context_fields
    | _ -> None
end

(** Environment for tracking variable bindings during code generation *)
module Env = struct
  type t = {
    vars : (string * int) list; (* Maps CPS variables to DeBruijn indices *)
    conts : (string * term) list; (* Maps continuation names to UPLC terms *)
    field_info : FieldInfo.t; (* Field position information *)
  }

  let empty = { vars = []; conts = []; field_info = FieldInfo.empty }

  let bind_var var env =
    {
      env with
      vars = (var, 0) :: List.map (fun (v, idx) -> (v, idx + 1)) env.vars;
    }

  let bind_cont k cont_term env =
    { env with conts = (k, cont_term) :: env.conts }

  let with_field_info field_info env = { env with field_info }

  let lookup_var var env =
    match List.assoc_opt var env.vars with
    | Some idx -> idx
    | None -> Error.raise (UnboundVariable var)

  let lookup_cont k env =
    match List.assoc_opt k env.conts with
    | Some term -> term
    | None -> Error.raise (UnboundContinuation k)
end

(** Convert primitive operations to UPLC built-in functions *)
let convert_primop = function
  | PAdd -> AddInteger
  | PSub -> SubtractInteger
  | PMul -> MultiplyInteger
  | PDiv -> DivideInteger
  | PEq -> EqualsInteger
  | PNeq -> Error.raise (UnsupportedPrimitive "PNeq should be desugared using PEq")
  | PLt -> LessThanInteger
  | PLte -> LessThanEqualsInteger
  | PGt -> Error.raise (UnsupportedPrimitive "PGt should be desugared using PLt")
  | PGte -> Error.raise (UnsupportedPrimitive "PGte should be desugared using PLte")
  | PConcat -> AppendByteString
  | PLength -> LengthOfByteString
  | PValidateSignature -> VerifyEd25519Signature
  | PValidateTimeAfter -> Error.raise (UnsupportedPrimitive "PValidateTimeAfter requires context access")
  | PValidateTimeBefore -> Error.raise (UnsupportedPrimitive "PValidateTimeBefore requires context access")
  | PAssertOutputHasValue -> Error.raise (UnsupportedPrimitive "PAssertOutputHasValue requires context access")
  | PAssertOutputHasDatum -> Error.raise (UnsupportedPrimitive "PAssertOutputHasDatum requires context access")
  | PAssertOutputMatches -> Error.raise (UnsupportedPrimitive "PAssertOutputMatches requires context access")
  | PAssertMintedValue -> Error.raise (UnsupportedPrimitive "PAssertMintedValue requires context access")
  | PGetDatum -> HeadList (* Simplified *)
  | PGetRedeemer -> HeadList (* Simplified *)
  | PGetScriptContext -> HeadList (* Simplified *)
  | PGetSignatories -> HeadList (* Simplified *)
  | PListContains -> Error.raise (UnsupportedPrimitive "PListContains handled specially in generate_term")
  | PListLength -> Error.raise (UnsupportedPrimitive "PListLength handled specially in generate_term")
  | PListNth -> Error.raise (UnsupportedPrimitive "PListNth handled specially in generate_term")
  | PHeadList -> HeadList
  | PTailList -> TailList
  | PSha256 -> Sha2_256
  | PSha3_256 -> Sha3_256
  | PBlake2b_256 -> Blake2b_256
  | PVerifyEd25519Signature -> VerifyEd25519Signature
  | PAppendByteString -> AppendByteString
  | PSliceByteString -> SliceByteString
  | PLengthOfByteString -> LengthOfByteString
  | PEqualsByteString -> EqualsByteString
  | PLessThanByteString -> LessThanByteString
  | PError -> Error.raise (UnsupportedPrimitive "PError is handled specially")
  | PTrace -> Trace

(** Generate UPLC term from CPS value *)
let generate_value _env = function
  | VInt n -> Constant (Integer (Z.of_int n))
  | VBool b ->
      (* Booleans are encoded as Church booleans in UPLC *)
      (* true = \t.\f.t, false = \t.\f.f *)
      if b then
        Lambda (Name ("t", 0), Lambda (Name ("f", 1), Var (Name ("t", 0))))
      else Lambda (Name ("t", 0), Lambda (Name ("f", 1), Var (Name ("f", 1))))
  | VString s -> Constant (String s)
  | VUnit -> Constant Unit
  | VBuiltin name ->
      (* Map builtin names to UPLC builtins *)
      Error.raise (UnknownBuiltin name)

(** Generate UPLC term from CPS term *)
let rec generate_term env = function
  | TValue v -> generate_value env v
  | TVar x ->
      let idx = Env.lookup_var x env in
      (* Use Name with the De Bruijn index to preserve the original name *)
      Var (Name (x, idx))
  | TLet (x, t1, t2) -> (
      (* Special handling for datum/redeemer/scriptContext bindings *)
      match (x, t1) with
      | "datum", TPrimApp (PGetDatum, [], _)
      | "redeemer", TPrimApp (PGetRedeemer, [], _)
      | "scriptContext", TPrimApp (PGetScriptContext, [], _) ->
          (* These are already bound as parameters, just continue *)
          generate_term env t2
      | _ ->
          (* Normal let binding becomes lambda application *)
          let t1_term = generate_term env t1 in
          let t2_term = generate_term (Env.bind_var x env) t2 in
          Apply (Lambda (Name (fresh_var x, 0), t2_term), t1_term))
  | TLetCont (k, params, cont_body, body) ->
      (* Continuation binding - create a lambda for the continuation *)
      let cont_lambda =
        List.fold_right
          (fun param acc -> Lambda (Name (fresh_var param, 0), acc))
          params
          (generate_term
             (List.fold_left (fun e p -> Env.bind_var p e) env params)
             cont_body)
      in
      let env' = Env.bind_cont k cont_lambda env in
      generate_term env' body
  | TApp (f, args) ->
      (* Function application *)
      let f_term = generate_term env f in
      let args_terms = List.map (generate_term env) args in
      List.fold_left (fun acc arg -> Apply (acc, arg)) f_term args_terms
  | TContApp (k, args) ->
      (* Continuation application *)
      let cont_term = Env.lookup_cont k env in
      let args_terms = List.map (generate_term env) args in
      List.fold_left (fun acc arg -> Apply (acc, arg)) cont_term args_terms
  | TPrimApp (op, args, k) -> (
      (* Primitive operation followed by continuation *)
      let result =
        match op with
        | PError -> Error
        | PListContains -> (
            (* Special handling for list contains *)
            match List.map (generate_term env) args with
            | [ elem; list ] -> List_helpers.generate_list_contains elem list
            | _ -> Error.raise (InvalidPrimitiveArgs { op = "PListContains"; expected = 2; got = List.length args }))
        | PListNth -> (
            (* Special handling for list nth *)
            match List.map (generate_term env) args with
            | [ index; list ] -> List_helpers.generate_list_nth index list
            | _ -> Error.raise (InvalidPrimitiveArgs { op = "PListNth"; expected = 2; got = List.length args }))
        | PListLength -> (
            (* Special handling for list length *)
            match List.map (generate_term env) args with
            | [ list ] -> List_helpers.generate_list_length list
            | _ -> Error.raise (InvalidPrimitiveArgs { op = "PListLength"; expected = 1; got = List.length args }))
        | _ -> (
            let builtin = convert_primop op in
            let args_terms = List.map (generate_term env) args in
            match args_terms with
            | [] -> Builtin builtin
            | [ a ] -> Apply (Builtin builtin, a)
            | [ a; b ] -> Apply (Apply (Builtin builtin, a), b)
            | [ a; b; c ] -> Apply (Apply (Apply (Builtin builtin, a), b), c)
            | _ -> Error.raise (InvalidPrimitiveArgs { op = "builtin"; expected = 3; got = List.length args_terms }))
      in
      (* Try to apply continuation if it exists *)
      try
        let cont_term = Env.lookup_cont k env in
        Apply (cont_term, result)
      with Failure _ ->
        (* If continuation not found, just return the result *)
        result)
  | TIf (cond, then_branch, else_branch) ->
      (* If-then-else using Force/Delay for laziness *)
      let cond_term = generate_term env cond in
      let then_term = Delay (generate_term env then_branch) in
      let else_term = Delay (generate_term env else_branch) in
      Force
        (Apply
           (Apply (Apply (Builtin IfThenElse, cond_term), then_term), else_term))
  | TRecord fields ->
      (* Records are encoded as nested pairs (right-associated) *)
      let field_terms = List.map (fun (_, t) -> generate_term env t) fields in
      List.fold_right
        (fun field acc ->
          (* Pair constructor: \x.\y.\f.f x y *)
          let pair =
            Lambda
              ( Name ("x", 0),
                Lambda
                  ( Name ("y", 1),
                    Lambda
                      ( Name ("f", 2),
                        Apply
                          ( Apply (Var (Name ("f", 2)), Var (Name ("x", 0))),
                            Var (Name ("y", 1)) ) ) ) )
          in
          Apply (Apply (pair, field), acc))
        field_terms (Constant Unit)
      (* Empty record is unit *)
  | TSelect (record, field) -> (
      (* Field selection with proper offset-based extraction *)
      let record_term = generate_term env record in

      (* Try to extract record name from TVar if possible *)
      let record_name =
        match record with TVar name -> Some name | _ -> None
      in

      (* Look up field position if we have record name *)
      match record_name with
      | Some rname -> (
          match FieldInfo.lookup_field_position field rname env.field_info with
          | Some position ->
              (* Generate field access using position *)
              (* For Plutus Data structures (all LINKAGE SECTION params), we need to destructure *)
              (* Check if this is one of the linkage parameters by checking field info *)
              if
                List.mem_assoc field env.field_info.datum_fields
                || List.mem_assoc field env.field_info.redeemer_fields
                || List.mem_assoc field env.field_info.context_fields
              then
                (* Assume these are Data values encoded as lists *)
                (* Apply tailList position times, then headList *)
                let rec apply_tail_n n term =
                  if n <= 0 then Apply (Builtin HeadList, term)
                  else
                    let tail_result = Apply (Builtin TailList, term) in
                    apply_tail_n (n - 1) tail_result
                in
                (* First unConstrData to get the list of fields *)
                let unconstrd = Apply (Builtin UnConstrData, record_term) in
                (* Get the second element of the pair (the list of fields) *)
                let fields_list = Apply (Builtin SndPair, unconstrd) in
                apply_tail_n position fields_list
              else
                (* For regular records encoded as nested pairs *)
                let rec extract_field n term =
                  if n = 0 then
                    (* First field - apply fst *)
                    Apply (Builtin FstPair, term)
                  else
                    (* Apply snd to get rest, then recurse *)
                    let rest = Apply (Builtin SndPair, term) in
                    extract_field (n - 1) rest
                in
                extract_field position record_term
          | None ->
              (* No position info - fall back to returning the record *)
              record_term)
      | None ->
          (* Can't determine record name - return the record itself *)
          record_term)
  | TCase (scrutinee, cases, default) ->
      (* Pattern matching implemented as nested if-then-else *)
      let scrutinee_term = generate_term env scrutinee in

      (* Helper to generate pattern matching for a single case *)
      let generate_case_match pattern scrutinee_var body_env =
        match pattern with
        | PVar x ->
            (* Variable pattern always matches, binds the value *)
            let new_env = Env.bind_var x body_env in
            (Constant (Bool true), new_env)
        | PValue v ->
            (* Value pattern - check equality *)
            let value_term = generate_value env v in
            let eq_check =
              match v with
              | VInt _ ->
                  Apply
                    (Apply (Builtin EqualsInteger, scrutinee_var), value_term)
              | VString _ ->
                  Apply (Apply (Builtin EqualsString, scrutinee_var), value_term)
              | VBool _ ->
                  Apply
                    (Apply (Builtin EqualsByteString, scrutinee_var), value_term)
              | _ ->
                  Apply (Apply (Builtin EqualsData, scrutinee_var), value_term)
            in
            (eq_check, body_env)
        | PWildcard ->
            (* Wildcard always matches *)
            (Constant (Bool true), body_env)
        | PRecord _ ->
            (* Record patterns not yet supported *)
            Error.raise (UnimplementedFeature "Record patterns")
      in

      (* Build nested if-then-else chain for cases *)
      let rec build_cases scrutinee_var = function
        | [] -> (
            (* No more cases - use default or error *)
            match default with
            | Some def -> generate_term env def
            | None -> Error)
        | (pattern, body) :: rest ->
            let match_test, body_env =
              generate_case_match pattern scrutinee_var env
            in
            let body_term = generate_term body_env body in
            let rest_term = build_cases scrutinee_var rest in
            Force
              (Apply
                 ( Apply
                     (Apply (Builtin IfThenElse, match_test), Delay body_term),
                   Delay rest_term ))
      in

      (* Bind scrutinee to a variable to avoid re-evaluation *)
      let scrutinee_var = Var (Name (fresh_var "case_scrut", 0)) in
      Apply
        ( Lambda
            (Name (fresh_var "case_scrut", 0), build_cases scrutinee_var cases),
          scrutinee_term )
  | THalt t ->
      (* Halt just returns the value *)
      generate_term env t
  | TError _msg ->
      (* Errors use the Error builtin *)
      Error

let generate cps_term = generate_term Env.empty cps_term

let generate_with_field_info field_info cps_term =
  let env = Env.with_field_info field_info Env.empty in
  generate_term env cps_term

let generate_program cps_term =
  let version = (1, 0, 0) in
  (* UPLC version 1.0.0 *)
  (* Just generate the term directly - the CPS already has the right structure *)
  { version; term = generate_term Env.empty cps_term }

let generate_program_with_field_info field_info cps_term =
  let version = (1, 0, 0) in
  (* UPLC version 1.0.0 *)
  let env = Env.with_field_info field_info Env.empty in
  { version; term = generate_term env cps_term }

let generate_validator_program params body =
  let version = (1, 0, 0) in
  (* UPLC version 1.0.0 *)
  (* Use the actual parameters as provided *)
  let validator_params = params in
  (* Build initial environment with parameter bindings *)
  (* Parameters are bound in reverse order for De Bruijn indices *)
  let init_env =
    let rec bind_params env params idx =
      match params with
      | [] -> env
      | p :: rest ->
          let env' = Env.bind_var p env in
          bind_params env' rest (idx + 1)
    in
    bind_params Env.empty (List.rev validator_params) 0
  in
  (* Generate the body with proper environment *)
  let body_term = generate_term init_env body in
  (* Wrap body in lambdas for each parameter *)
  let rec wrap_params params body_term =
    match params with
    | [] -> body_term
    | p :: rest -> Lambda (Name (fresh_var p, 0), wrap_params rest body_term)
  in
  let validator_term = wrap_params validator_params body_term in
  { version; term = validator_term }

let generate_validator_program_with_field_info field_info params body =
  let version = (1, 0, 0) in
  (* UPLC version 1.0.0 *)
  (* Use the actual parameters as provided *)
  let validator_params = params in
  (* Build initial environment with parameter bindings and field info *)
  let init_env =
    let rec bind_params env params idx =
      match params with
      | [] -> env
      | p :: rest ->
          let env' = Env.bind_var p env in
          bind_params env' rest (idx + 1)
    in
    let env = Env.with_field_info field_info Env.empty in
    bind_params env (List.rev validator_params) 0
  in
  (* Generate the body with proper environment *)
  let body_term = generate_term init_env body in
  (* Wrap body in lambdas for each parameter *)
  let rec wrap_params params body_term =
    match params with
    | [] -> body_term
    | p :: rest -> Lambda (Name (fresh_var p, 0), wrap_params rest body_term)
  in
  let validator_term = wrap_params validator_params body_term in
  { version; term = validator_term }
