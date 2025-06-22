(** UPLC code generation with source location tracking *)

open Cabol_common
open Cabol_cps.Cps_ast
open Uplc_ast
open Uplc_ast_loc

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
    | None -> failwith (Printf.sprintf "Unbound variable: %s" var)

  let lookup_cont k env =
    match List.assoc_opt k env.conts with
    | Some term -> term
    | None -> failwith (Printf.sprintf "Unbound continuation: %s" k)
end

(** Convert primitive operations to UPLC built-in functions *)
let convert_primop = function
  | PAdd -> AddInteger
  | PSub -> SubtractInteger
  | PMul -> MultiplyInteger
  | PDiv -> DivideInteger
  | PEq -> EqualsInteger
  | PNeq -> failwith "PNeq should be desugared using PEq"
  | PLt -> LessThanInteger
  | PLte -> LessThanEqualsInteger
  | PGt -> failwith "PGt should be desugared using PLt"
  | PGte -> failwith "PGte should be desugared using PLte"
  | PConcat -> AppendByteString
  | PLength -> LengthOfByteString
  | PValidateSignature -> VerifyEd25519Signature
  | PValidateTimeAfter -> failwith "Time validation requires context access"
  | PValidateTimeBefore -> failwith "Time validation requires context access"
  | PAssertOutputHasValue -> failwith "Assertions require context access"
  | PAssertOutputHasDatum -> failwith "Assertions require context access"
  | PAssertOutputMatches -> failwith "Assertions require context access"
  | PAssertMintedValue -> failwith "Assertions require context access"
  | PGetDatum -> HeadList (* Simplified *)
  | PGetRedeemer -> HeadList (* Simplified *)
  | PGetScriptContext -> HeadList (* Simplified *)
  | PGetSignatories -> HeadList (* Simplified *)
  | PListContains -> failwith "PListContains handled specially in generate_term"
  | PListLength -> failwith "PListLength handled specially in generate_term"
  | PListNth -> failwith "PListNth handled specially in generate_term"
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
  | PError -> failwith "PError is handled specially"
  | PTrace -> Trace

(** Generate UPLC term from CPS value *)
let rec generate_value env = function
  | VInt n -> Constant (Integer (Z.of_int n))
  | VString s -> Constant (String s)
  | VBool b -> Constant (Bool b)
  | VUnit -> Constant Unit
  | VBuiltin b -> Builtin (Trace) (* Placeholder *)

(** Generate UPLC term from CPS term with source locations *)
let rec generate_term env (term : Cps_ast_loc.term) : term =
  let source = term.source in
  match term.node with
  | TVar v ->
      let idx = Env.lookup_var v env in
      mk_loc ?source (Var (DeBruijn idx))
  | TValue v ->
      mk_loc ?source (generate_value env v)
  | TLet (x, e1, e2) ->
      let e1_term = generate_term env e1 in
      let env' = Env.bind_var x env in
      let e2_term = generate_term env' e2 in
      mk_loc ?source (Apply (Lambda (Name (x, 0), strip_locs e2_term), strip_locs e1_term))
  | TLetCont (k, params, body, rest) ->
      (* Generate continuation as a lambda *)
      let env_with_params =
        List.fold_left (fun acc_env param -> Env.bind_var param acc_env) env params
      in
      let cont_body = generate_term env_with_params body in
      
      (* Create multi-parameter lambda *)
      let cont_lambda =
        List.fold_right
          (fun param acc -> mk_loc (Lambda (Name (param, 0), strip_locs acc)))
          params cont_body
      in
      
      (* Bind continuation in environment *)
      let env' = Env.bind_cont k cont_lambda env in
      generate_term env' rest
  
  | TApp (f, args) ->
      let f_term = generate_term env f in
      List.fold_left
        (fun acc arg ->
          let arg_term = generate_term env arg in
          mk_loc ?source (Apply (strip_locs acc, strip_locs arg_term)))
        f_term args
  
  | TContApp (k, args) ->
      let cont_term = Env.lookup_cont k env in
      let arg_terms = List.map (generate_term env) args in
      List.fold_left
        (fun acc arg -> mk_loc ?source (Apply (strip_locs acc, strip_locs arg)))
        cont_term arg_terms
  
  | TPrimApp (op, args, k) ->
      let cont_term = Env.lookup_cont k env in
      let result = match op with
        | PListContains ->
            let elem = List.nth args 0 in
            let list = List.nth args 1 in
            mk_loc ?source (List_helpers.generate_list_contains 
              (strip_locs (generate_term env elem))
              (strip_locs (generate_term env list)))
        | PListNth ->
            let list = List.nth args 0 in
            let idx = List.nth args 1 in
            mk_loc ?source (List_helpers.generate_list_nth
              (strip_locs (generate_term env list))
              (strip_locs (generate_term env idx)))
        | PListLength ->
            let list = List.nth args 0 in
            mk_loc ?source (List_helpers.generate_list_length
              (strip_locs (generate_term env list)))
        | PNeq ->
            let left = generate_term env (List.nth args 0) in
            let right = generate_term env (List.nth args 1) in
            let eq_result = mk_loc (Apply (Apply (mk_loc (Builtin EqualsInteger), left), right)) in
            mk_loc ?source (Apply (Apply (mk_loc (Builtin IfThenElse), eq_result),
                    mk_loc (Delay (mk_loc (Constant (Bool false)))),
                    mk_loc (Delay (mk_loc (Constant (Bool true))))))
        | PGt ->
            let left = generate_term env (List.nth args 0) in
            let right = generate_term env (List.nth args 1) in
            mk_loc ?source (Apply (Apply (mk_loc (Builtin LessThanInteger), right), left))
        | PGte ->
            let left = generate_term env (List.nth args 0) in
            let right = generate_term env (List.nth args 1) in
            mk_loc ?source (Apply (Apply (mk_loc (Builtin LessThanEqualsInteger), right), left))
        | PTrace ->
            let msg = generate_term env (List.nth args 0) in
            let value = generate_term env (List.nth args 1) in
            mk_loc ?source (Apply (Apply (mk_loc (Builtin Trace), msg), value))
        | _ ->
            let builtin_fn = convert_primop op in
            let arg_terms = List.map (generate_term env) args in
            List.fold_left
              (fun acc arg -> mk_loc ?source (Apply (strip_locs acc, strip_locs arg)))
              (mk_loc (Builtin builtin_fn)) arg_terms
      in
      mk_loc ?source (Apply (strip_locs cont_term, strip_locs result))
  
  | TIf (cond, then_branch, else_branch) ->
      let cond_term = generate_term env cond in
      let then_term = mk_loc (Delay (strip_locs (generate_term env then_branch))) in
      let else_term = mk_loc (Delay (strip_locs (generate_term env else_branch))) in
      mk_loc ?source (Force
        (Apply
           (Apply (Apply (mk_loc (Builtin IfThenElse), cond_term), then_term), else_term)))
  
  | TRecord fields ->
      let field_terms = List.map (fun (_, t) -> generate_term env t) fields in
      let result = List.fold_right
        (fun field acc ->
          let pair =
            mk_loc (Lambda
              ( Name ("x", 0),
                Lambda
                  ( Name ("y", 1),
                    Lambda
                      ( Name ("f", 2),
                        Apply
                          ( Apply (Var (Name ("f", 2)), Var (Name ("x", 0))),
                            Var (Name ("y", 1)) ) ) ) ))
          in
          mk_loc (Apply (Apply (pair, field), acc)))
        field_terms (mk_loc (Constant Unit))
      in
      result
  
  | TSelect (record, field) ->
      let record_term = generate_term env record in
      let record_name =
        match record.node with TVar name -> Some name | _ -> None
      in
      
      match record_name with
      | Some rname -> (
          match FieldInfo.lookup_field_position field rname env.field_info with
          | Some position ->
              if
                List.mem_assoc field env.field_info.datum_fields
                || List.mem_assoc field env.field_info.redeemer_fields
                || List.mem_assoc field env.field_info.context_fields
              then
                let rec apply_tail_n n term =
                  if n <= 0 then mk_loc ?source (Apply (mk_loc (Builtin HeadList), term))
                  else
                    let tail_result = mk_loc (Apply (mk_loc (Builtin TailList), term)) in
                    apply_tail_n (n - 1) tail_result
                in
                let unconstrd = mk_loc (Apply (mk_loc (Builtin UnConstrData), record_term)) in
                let fields_list = mk_loc (Apply (mk_loc (Builtin SndPair), unconstrd)) in
                apply_tail_n position fields_list
              else
                let rec extract_field n term =
                  if n = 0 then
                    mk_loc ?source (Apply (mk_loc (Builtin FstPair), term))
                  else
                    let rest = mk_loc (Apply (mk_loc (Builtin SndPair), term)) in
                    extract_field (n - 1) rest
                in
                extract_field position record_term
          | None -> record_term)
      | None -> record_term
  
  | TCase (scrutinee, cases, default) ->
      let scrutinee_term = generate_term env scrutinee in
      
      let generate_case_match pattern scrutinee_var body_env =
        match pattern with
        | PVar x ->
            let new_env = Env.bind_var x body_env in
            (mk_loc (Constant (Bool true)), new_env)
        | PValue v ->
            let value_term = mk_loc (generate_value env v) in
            let eq_check =
              match v with
              | VInt _ ->
                  mk_loc (Apply
                    (Apply (mk_loc (Builtin EqualsInteger), scrutinee_var), value_term))
              | VString _ ->
                  mk_loc (Apply (Apply (mk_loc (Builtin EqualsString), scrutinee_var), value_term))
              | VBool _ ->
                  mk_loc (Apply (Apply (mk_loc (Builtin EqualsBool), scrutinee_var), value_term))
              | _ -> mk_loc (Constant (Bool false))
            in
            (eq_check, body_env)
        | PRecord _ -> failwith "Record patterns not yet implemented"
        | PWildcard -> (mk_loc (Constant (Bool true)), body_env)
      in
      
      let rec generate_cases scrutinee_var = function
        | [] -> (
            match default with
            | Some def -> generate_term env def
            | None -> mk_loc (Error))
        | (pattern, body) :: rest ->
            let test, body_env = generate_case_match pattern scrutinee_var env in
            let body_term = generate_term body_env body in
            let rest_term = generate_cases scrutinee_var rest in
            mk_loc ?source (Force
              (Apply
                 ( Apply
                     ( Apply (mk_loc (Builtin IfThenElse), test),
                       mk_loc (Delay (strip_locs body_term)) ),
                   mk_loc (Delay (strip_locs rest_term)) )))
      in
      
      let scrutinee_var = fresh_var "case" in
      mk_loc ?source (Apply
        ( Lambda (Name (scrutinee_var, 0), strip_locs (generate_cases (mk_loc (Var (DeBruijn 0))) cases)),
          strip_locs scrutinee_term ))
  
  | THalt e -> generate_term env e
  | TError msg -> mk_loc ?source Error

(** Generate UPLC code from CPS program with source map *)
let generate prog =
  (* Create field info from transform module if available *)
  let field_info = FieldInfo.empty in (* TODO: Get from transform *)
  
  (* Initialize environment *)
  let env = Env.with_field_info field_info Env.empty in
  
  (* Create parameter bindings *)
  let env_with_params, param_list =
    List.fold_left
      (fun (acc_env, acc_params) param ->
        (Env.bind_var param acc_env, param :: acc_params))
      (env, []) prog.params
  in
  
  (* Generate body *)
  let body_term = generate_term env_with_params (Cps_ast_loc.add_locs_to_term prog.body) in
  
  (* Wrap in lambdas for parameters *)
  let full_term =
    List.fold_left
      (fun acc param -> mk_loc (Lambda (Name (param, 0), strip_locs acc)))
      body_term (List.rev prog.params)
  in
  
  (* Create source map *)
  let source_map = Source_map.create 
    ~output_file:(prog.name ^ ".uplc")
    ~source_files:[prog.name ^ ".cabol"] in
  
  (* Collect mappings from the generated term *)
  let mappings = collect_mappings full_term in
  
  (* Add all mappings to source map *)
  let final_source_map = List.fold_left
    (fun acc_map mapping ->
      Source_map.add_mapping acc_map
        ~generated_line:mapping.Source_map.generated_line
        ~generated_col:mapping.generated_col
        ~source_info:mapping.source)
    source_map mappings
  in
  
  (full_term, final_source_map)