(** UPLC code generation with location tracking *)

open Cabol_cps
open Uplc_loc_ast

(** Exception for field extraction errors *)
exception FieldNotFound of string

(** Field position information *)
module FieldInfo = struct
  type t = {
    datum_fields : (string * int) list;
    redeemer_fields : (string * int) list;
    context_fields : (string * int) list;
    datum_param_name : string option;
    redeemer_param_name : string option;
    context_param_name : string option;
  }

  let empty = { 
    datum_fields = []; 
    redeemer_fields = []; 
    context_fields = [];
    datum_param_name = None;
    redeemer_param_name = None;
    context_param_name = None;
  }

  let lookup_field_position field_name record_name field_info =
    (* Check if record_name matches one of the parameter names *)
    let check_param_name param_name fields =
      match param_name with
      | Some name when name = record_name -> List.assoc_opt field_name fields
      | _ -> None
    in
    (* First try exact match with "datum", "redeemer", "scriptContext" *)
    match record_name with
    | "datum" -> List.assoc_opt field_name field_info.datum_fields
    | "redeemer" -> List.assoc_opt field_name field_info.redeemer_fields
    | "scriptContext" -> List.assoc_opt field_name field_info.context_fields
    | _ ->
        (* Then try matching against actual parameter names *)
        match check_param_name field_info.datum_param_name field_info.datum_fields with
        | Some pos -> Some pos
        | None ->
            match check_param_name field_info.redeemer_param_name field_info.redeemer_fields with
            | Some pos -> Some pos
            | None -> check_param_name field_info.context_param_name field_info.context_fields
end

(** Environment for code generation *)
module Env = struct
  type t = {
    vars : (string * int) list; (* Maps CPS variables to DeBruijn indices *)
    field_info : FieldInfo.t; (* Field position information *)
  }

  let empty = { vars = []; field_info = FieldInfo.empty }
  
  let with_field_info field_info env = { env with field_info }

  let bind_var var env =
    { env with vars = (var, 0) :: List.map (fun (v, idx) -> (v, idx + 1)) env.vars }

  let lookup_var var env =
    match List.assoc_opt var env.vars with
    | Some idx -> idx
    | None -> failwith (Printf.sprintf "Unbound variable: %s" var)
end

(** Convert CPS value to UPLC constant *)
let convert_value = function
  | Cps_ast.VInt n -> Uplc_ast.Integer (Z.of_int n)
  | Cps_ast.VString s -> Uplc_ast.String s
  | Cps_ast.VBool b -> Uplc_ast.Bool b
  | Cps_ast.VUnit -> Uplc_ast.Unit
  | Cps_ast.VBuiltin _ -> failwith "Builtin values not yet supported"


(** Generate UPLC term from CPS term with locations *)
let rec generate_term env term =
  let loc = Loc_wrapper.loc_of term in
  (* loc contains source location if available *)
  let desc = match Loc_wrapper.value_of term with
    | Cps_loc_ast.TVar v ->
        let idx = Env.lookup_var v env in
        Var (DeBruijn idx)
    | Cps_loc_ast.TValue v ->
        Constant (convert_value v)
    | Cps_loc_ast.TLet (x, e1, e2) ->
        let e1_term = generate_term env e1 in
        let env' = Env.bind_var x env in
        let e2_term = generate_term env' e2 in
        (* let x = e1 in e2 becomes (λx. e2) e1 *)
        Apply (with_loc ?loc (Lambda (Name (x, 0), e2_term)), e1_term)
    | Cps_loc_ast.TApp (f, args) ->
        let f_term = generate_term env f in
        let result = List.fold_left (fun acc arg ->
          with_loc ?loc (Apply (acc, generate_term env arg))
        ) f_term args in
        Loc_wrapper.value_of result
    | Cps_loc_ast.TIf (cond, then_t, else_t) ->
        let cond_term = generate_term env cond in
        let then_term = generate_term env then_t in
        let else_term = generate_term env else_t in
        Apply (
          with_loc ?loc (Apply (
            with_loc ?loc (Apply (
              with_loc ?loc (Builtin Uplc_ast.IfThenElse),
              cond_term)),
            with_loc ?loc (Delay then_term))),
          with_loc ?loc (Delay else_term))
    | Cps_loc_ast.TError _msg ->
        Error
    | Cps_loc_ast.THalt e ->
        Loc_wrapper.value_of (generate_term env e)
    | Cps_loc_ast.TPrimApp (op, args, _k) ->
        (* Generate builtin application - ignore continuation for now *)
        let result = match op with
          | Cps_ast.PError -> Error
          | Cps_ast.PLt -> 
              let builtin = with_loc ?loc (Builtin Uplc_ast.LessThanInteger) in
              let result = List.fold_left (fun acc arg ->
                with_loc ?loc (Apply (acc, generate_term env arg))
              ) builtin args in
              Loc_wrapper.value_of result
          | Cps_ast.PLte -> 
              let builtin = with_loc ?loc (Builtin Uplc_ast.LessThanEqualsInteger) in
              let result = List.fold_left (fun acc arg ->
                with_loc ?loc (Apply (acc, generate_term env arg))
              ) builtin args in
              Loc_wrapper.value_of result
          | _ -> failwith (Printf.sprintf "Primop not yet implemented: %s" 
                            (match op with
                             | Cps_ast.PAdd -> "PAdd"
                             | Cps_ast.PSub -> "PSub" 
                             | Cps_ast.PMul -> "PMul"
                             | Cps_ast.PDiv -> "PDiv"
                             | Cps_ast.PEq -> "PEq"
                             | Cps_ast.PLt -> "PLt"
                             | Cps_ast.PLte -> "PLte"
                             | Cps_ast.PError -> "PError"
                             | _ -> "Unknown"))
        in
        result
    | Cps_loc_ast.TSelect (record, field) ->
        (* Field selection with proper offset-based extraction *)
        let record_term = generate_term env record in
        
        (* Try to extract record name from TVar if possible *)
        let record_name = match record.value with 
          | Cps_loc_ast.TVar name -> Some name 
          | _ -> None 
        in
        
        (* Look up field position if we have record name *)
        begin match record_name with
        | Some rname -> (
            match FieldInfo.lookup_field_position field rname env.field_info with
            | Some position ->
                (* Generate field access using position *)
                (* For Plutus Data structures (all LINKAGE SECTION params), we need to destructure *)
                (* Check if this is one of the linkage parameters by checking field info *)
                if List.mem_assoc field env.field_info.datum_fields
                   || List.mem_assoc field env.field_info.redeemer_fields
                   || List.mem_assoc field env.field_info.context_fields
                then
                  (* Assume these are Data values encoded as lists *)
                  (* Apply tailList position times, then headList *)
                  let rec apply_tail_n n term =
                    if n <= 0 then 
                      Apply (with_loc ?loc (Builtin HeadList), term)
                    else
                      let tail_result = Apply (with_loc ?loc (Builtin TailList), term) in
                      apply_tail_n (n - 1) (with_loc ?loc tail_result)
                  in
                  (* First unConstrData to get the list of fields *)
                  let unconstrd = Apply (with_loc ?loc (Builtin UnConstrData), record_term) in
                  (* Get the second element of the pair (the list of fields) *)
                  let fields_list = Apply (with_loc ?loc (Builtin SndPair), with_loc ?loc unconstrd) in
                  apply_tail_n position (with_loc ?loc fields_list)
                else
                  (* For regular records encoded as nested pairs *)
                  let rec extract_field n term =
                    if n = 0 then
                      (* First field - apply fst *)
                      Apply (with_loc ?loc (Builtin FstPair), term)
                    else
                      (* Get rest of pairs with snd, then recurse *)
                      let rest = Apply (with_loc ?loc (Builtin SndPair), term) in
                      extract_field (n - 1) (with_loc ?loc rest)
                  in
                  extract_field position record_term
            | None ->
                (* No field position found - generate error *)
                raise (FieldNotFound (Printf.sprintf "Field '%s' not found in record '%s'" field rname))
        )
        | None ->
            (* Can't determine record name - generate error *)
            raise (FieldNotFound (Printf.sprintf "Cannot determine record for field '%s'" field))
        end
    | Cps_loc_ast.TLetCont (k, params, body, rest) ->
        (* letcont k(params) = body in rest *)
        (* becomes: let k = λparams. body in rest *)
        let body_env = List.fold_left (fun env param ->
          Env.bind_var param env
        ) env (List.rev params) in
        let body_term = generate_term body_env body in
        let k_lambda = List.fold_left (fun acc param ->
          with_loc ?loc (Lambda (Name (param, 0), acc))
        ) body_term params in
        let env' = Env.bind_var k env in
        let rest_term = generate_term env' rest in
        Apply (with_loc ?loc (Lambda (Name (k, 0), rest_term)), k_lambda)
    | term -> 
        let term_str = match term with
          | Cps_loc_ast.TLetCont _ -> "TLetCont"
          | Cps_loc_ast.TContApp _ -> "TContApp"
          | Cps_loc_ast.TPrimApp _ -> "TPrimApp"
          | Cps_loc_ast.TRecord _ -> "TRecord"
          | Cps_loc_ast.TSelect _ -> "TSelect"
          | Cps_loc_ast.TCase _ -> "TCase"
          | _ -> "Unknown"
        in
        failwith (Printf.sprintf "Not yet implemented: %s" term_str)
  in
  with_loc ?loc desc

(** Generate UPLC from CPS program *)
let generate prog =
  let env = Env.empty in
  (* Add parameter bindings *)
  let env_with_params = List.fold_left (fun env param ->
    Env.bind_var param env
  ) env (List.rev prog.Cps_loc_ast.params) in
  
  (* Generate body *)
  let body = generate_term env_with_params prog.Cps_loc_ast.body in
  
  (* Wrap in lambdas for parameters *)
  List.fold_left (fun acc param ->
    with_loc (Lambda (Name (param, 0), acc))
  ) body prog.Cps_loc_ast.params