(** Code generator from CPS AST to textual UPLC AST *)

open Cabol_cps.Cps_ast
open Cabol_cps.Field_analysis
open Uplc_ast

(** UPLC reserved words that cannot be used as variable names.
    Single-letter data constructors (I = Integer, B = ByteString) and
    keywords (con, lam, builtin, delay, force, error, program). *)
let uplc_reserved =
  [ "I"; "B"; "con"; "lam"; "builtin"; "delay"; "force"; "error"; "program" ]

(** Sanitize variable names for UPLC: replace hyphens with underscores,
    avoid leading underscores, and rename UPLC reserved words. *)
let sanitize_name name =
  let name = String.map (function '-' -> '_' | c -> c) name in
  if List.mem name uplc_reserved then name ^ "_v"
  else name

(** Generate fresh variable names for UPLC *)
let codegen_counter = ref 0

let reset_codegen_counter () = codegen_counter := 0

let plutus_v3_uplc_version = (1, 1, 0)

let fresh_var prefix =
  incr codegen_counter;
  (* Use single letters for internal variables to keep output clean *)
  match prefix with
  | "x_0" -> "x"
  | "y_1" -> "y"
  | "z_2" -> "z"
  | _ -> Printf.sprintf "%s%d" prefix !codegen_counter

(** Helper to extract field path from nested TSelect *)
let rec extract_field_path term =
  match term with
  | TSelect (inner, field) -> 
      (match extract_field_path inner with
       | Some (record_name, path) -> Some (record_name, path @ [field])
       | None -> None)
  | TVar record_name -> Some (record_name, [])
  | _ -> None

(** Environment for tracking variable bindings during code generation *)
module Env = struct
  type t = {
    vars : string list; (* Stack of variable names *)
    conts : (string * term) list; (* Maps continuation names to UPLC terms *)
    field_info : field_info; (* Field position information from field_analysis *)
  }

  let empty = { vars = []; conts = []; field_info = empty_field_info }
  let bind_var var env = { env with vars = var :: env.vars }

  let bind_cont k cont_term env =
    { env with conts = (k, cont_term) :: env.conts }

  let with_field_info fi env = { env with field_info = fi }

  let lookup_var var env =
    (* Find position in the stack *)
    let rec find_pos n = function
      | [] -> failwith (Printf.sprintf "Unbound variable: %s" var)
      | v :: _ when v = var -> n
      | _ :: rest -> find_pos (n + 1) rest
    in
    find_pos 0 env.vars

  let lookup_cont k env =
    match List.assoc_opt k env.conts with
    | Some term -> term
    | None -> failwith (Printf.sprintf "Unbound continuation: %s" k)
end

(** Number of Force applications needed for polymorphic UPLC builtins.
    Monomorphic builtins (all types concrete) need 0. Polymorphic builtins
    need one Force per type variable in their signature. *)
let builtin_force_count = function
  (* Polymorphic: ∀a b. ... → 2 forces *)
  | FstPair | SndPair | ChooseList -> 2
  (* Polymorphic: ∀a. ... → 1 force *)
  | HeadList | TailList | NullList | MkCons | IfThenElse
  | Trace | ChooseData | ChooseUnit -> 1
  (* Monomorphic → 0 forces *)
  | _ -> 0

(** Wrap a builtin term in the appropriate number of Force applications. *)
let force_builtin builtin =
  let n = builtin_force_count builtin in
  let base = Builtin builtin in
  let rec apply_force count term =
    if count <= 0 then term
    else apply_force (count - 1) (Force term)
  in
  apply_force n base

let convert_primop = function
  | PAdd -> AddInteger
  | PSub -> SubtractInteger
  | PMul -> MultiplyInteger
  | PDiv -> DivideInteger
  | PQuotient -> QuotientInteger
  | PRemainder -> RemainderInteger
  | PMod -> ModInteger
  | PEq -> EqualsInteger
  | PLt -> LessThanInteger
  | PLte -> LessThanEqualsInteger
  | PConcat -> AppendByteString
  | PLength -> LengthOfByteString
  | PListContains -> failwith "PListContains handled specially in generate_term"
  | PListLength -> failwith "PListLength handled specially in generate_term"
  | PListNth -> failwith "PListNth handled specially in generate_term"
  | PHeadList -> HeadList
  | PTailList -> TailList
  | PSha256 -> Sha2_256
  | PSha3_256 -> Sha3_256
  | PBlake2b_256 -> Blake2b_256
  | PBlake2b_224 -> Blake2b_224
  | PKeccak_256 -> Keccak_256
  | PVerifyEd25519Signature -> VerifyEd25519Signature
  | PVerifyEcdsaSecp256k1Signature -> VerifyEcdsaSecp256k1Signature
  | PVerifySchnorrSecp256k1Signature -> VerifySchnorrSecp256k1Signature
  (* BLS12-381 G1 *)
  | PBls12_381_G1_add -> Bls12_381_G1_add
  | PBls12_381_G1_neg -> Bls12_381_G1_neg
  | PBls12_381_G1_scalarMul -> Bls12_381_G1_scalarMul
  | PBls12_381_G1_equal -> Bls12_381_G1_equal
  | PBls12_381_G1_hashToGroup -> Bls12_381_G1_hashToGroup
  | PBls12_381_G1_compress -> Bls12_381_G1_compress
  | PBls12_381_G1_uncompress -> Bls12_381_G1_uncompress
  (* BLS12-381 G2 *)
  | PBls12_381_G2_add -> Bls12_381_G2_add
  | PBls12_381_G2_neg -> Bls12_381_G2_neg
  | PBls12_381_G2_scalarMul -> Bls12_381_G2_scalarMul
  | PBls12_381_G2_equal -> Bls12_381_G2_equal
  | PBls12_381_G2_hashToGroup -> Bls12_381_G2_hashToGroup
  | PBls12_381_G2_compress -> Bls12_381_G2_compress
  | PBls12_381_G2_uncompress -> Bls12_381_G2_uncompress
  (* BLS12-381 pairing *)
  | PBls12_381_millerLoop -> Bls12_381_millerLoop
  | PBls12_381_mulMlResult -> Bls12_381_mulMlResult
  | PBls12_381_finalVerify -> Bls12_381_finalVerify
  (* Bitwise ByteString *)
  | PAndByteString -> AndByteString
  | POrByteString -> OrByteString
  | PXorByteString -> XorByteString
  | PComplementByteString -> ComplementByteString
  | PShiftByteString -> ShiftByteString
  | PRotateByteString -> RotateByteString
  | PTestBitByteString -> TestBitByteString
  | PWriteBitByteString -> WriteBitByteString
  | PReplicateByte -> ReplicateByte
  | PConsByteString -> ConsByteString
  | PIndexByteString -> IndexByteString
  (* Conversion *)
  | PIntegerToByteString -> IntegerToByteString
  | PByteStringToInteger -> ByteStringToInteger
  | PAppendByteString -> AppendByteString
  | PSliceByteString -> SliceByteString
  | PLengthOfByteString -> LengthOfByteString
  | PEqualsByteString -> EqualsByteString
  | PLessThanByteString -> LessThanByteString
  | PLessThanEqualsByteString -> LessThanEqualsByteString
  | PUnConstrData -> UnConstrData
  | PFstPair -> FstPair
  | PSndPair -> SndPair
  | PNullList -> NullList
  | PUnIData -> UnIData
  | PUnBData -> UnBData
  | PConstrData -> ConstrData
  | PListData -> ListData
  | PUnListData -> UnListData
  | PUnMapData -> UnMapData
  | PIData -> IData
  | PBData -> BData
  | PMapData -> MapData
  | PMkPairData -> MkPairData
  | PEqualsData -> EqualsData
  | PSerialiseData -> SerialiseData
  | PMkNilData -> MkNilData
  | PMkCons -> MkCons
  | PError -> failwith "PError is handled specially"
  | PTrace -> Trace

(** Generate UPLC term from CPS value *)
let generate_value _env = function
  | VInt n -> Constant (Integer (Z.of_int n))
  | VBool b -> Constant (Bool b)
  | VString s -> Constant (String s)
  | VByteString b -> Constant (ByteString b)
  | VUnit -> Constant Unit
  | VBuiltin name -> (
      (* Map builtin names to UPLC builtins or implementations *)
      match name with
      | "fix" ->
          (* Z combinator (strict/call-by-value fixed-point):
             λf.(λx.f(λv.x x v))(λx.f(λv.x x v))
             Unlike the Y combinator (which uses Delay/Force), the Z combinator
             wraps self-application in a lambda, deferring evaluation until called.
             This means recursive calls via `self` work directly without Force. *)
          let f = "f" and x = "x" and v = "v" in
          Lambda
            ( Name (f, 0),
              Apply
                ( Lambda
                    ( Name (x, 0),
                      Apply
                        ( Var (Name (f, 0)),
                          Lambda
                            ( Name (v, 0),
                              Apply
                                ( Apply (Var (Name (x, 0)), Var (Name (x, 0))),
                                  Var (Name (v, 0)) ) ) ) ),
                  Lambda
                    ( Name (x, 0),
                      Apply
                        ( Var (Name (f, 0)),
                          Lambda
                            ( Name (v, 0),
                              Apply
                                ( Apply (Var (Name (x, 0)), Var (Name (x, 0))),
                                  Var (Name (v, 0)) ) ) ) ) ) )
      | "lambda" ->
          (* Identity function that just returns its argument *)
          (* This is used as a marker in the CPS, we handle it specially *)
          Lambda (Name ("x", 0), Var (Name ("x", 0)))
      | _ -> failwith (Printf.sprintf "Builtin %s not yet mapped" name))

(** Generate UPLC term from CPS term *)
let rec generate_term env = function
  | TValue v -> generate_value env v
  | TVar x ->
      (* Use the variable name directly for textual output, sanitized *)
      Var (Name (sanitize_name x, 0))
  | TLet (x, t1, t2) ->
      (* Let binding becomes lambda application: (λx. t2) t1 *)
      let t1_term = generate_term env t1 in
      let t2_term = generate_term (Env.bind_var x env) t2 in
      Apply (Lambda (Name (sanitize_name x, 0), t2_term), t1_term)
  | TLetCont (k, params, cont_body, body) ->
      (* Continuation binding - create a lambda for the continuation *)
      let cont_lambda =
        List.fold_right
          (fun param acc -> Lambda (Name (sanitize_name param, 0), acc))
          params
          (generate_term
             (List.fold_left (fun e p -> Env.bind_var p e) env params)
             cont_body)
      in
      let env' = Env.bind_cont k cont_lambda env in
      generate_term env' body
  | TApp (f, args) -> (
      (* Special case for builtin lambda application *)
      match (f, args) with
      | TValue (VBuiltin "lambda"), [ TVar param; body ] ->
          (* Transform (builtin:lambda param body) into Lambda.
             Sanitize the parameter name consistently with TVar references
             so the binder and uses agree (e.g., "I" → "I_v" everywhere). *)
          Lambda (Name (sanitize_name param, 0), generate_term (Env.bind_var param env) body)
      | _ ->
          (* Normal function application *)
          let f_term = generate_term env f in
          let args_terms = List.map (generate_term env) args in
          List.fold_left (fun acc arg -> Apply (acc, arg)) f_term args_terms)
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
            | _ -> failwith "PListContains expects exactly 2 arguments")
        | PListNth -> (
            (* Special handling for list nth *)
            match List.map (generate_term env) args with
            | [ index; list ] -> List_helpers.generate_list_nth index list
            | _ -> failwith "PListNth expects exactly 2 arguments")
        | PListLength -> (
            (* Special handling for list length *)
            match List.map (generate_term env) args with
            | [ list ] -> List_helpers.generate_list_length list
            | _ -> failwith "PListLength expects exactly 1 argument")
        | _ -> (
            let builtin = convert_primop op in
            let forced = force_builtin builtin in
            let args_terms = List.map (generate_term env) args in
            match args_terms with
            | [] -> forced
            | [ a ] -> Apply (forced, a)
            | [ a; b ] -> Apply (Apply (forced, a), b)
            | [ a; b; c ] -> Apply (Apply (Apply (forced, a), b), c)
            | _ -> failwith "Too many arguments for primitive")
      in
      (* The CPS well-formedness check ([cps_validator.ml]) guarantees
         every [TPrimApp ... k] reference is bound by an enclosing
         [TLetCont]. If we land here without a binding, it's a
         compiler bug we want loud — silent fallback would hide
         a stage-N regression behind a runtime "always returns
         unit" symptom. *)
      let cont_term = Env.lookup_cont k env in
      Apply (cont_term, result))
  | TIf (cond, then_branch, else_branch) ->
      (* If-then-else using Force/Delay for laziness.
         IfThenElse is polymorphic (∀a.) so needs Force, plus we Force the
         result to evaluate the chosen Delay branch. *)
      let cond_term = generate_term env cond in
      let then_term = Delay (generate_term env then_branch) in
      let else_term = Delay (generate_term env else_branch) in
      Force
        (Apply
           (Apply (Apply (force_builtin IfThenElse, cond_term),
              then_term), else_term))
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
                  ( Name ("y", 0),
                    Lambda
                      ( Name ("f", 0),
                        Apply
                          ( Apply (Var (Name ("f", 0)), Var (Name ("x", 0))),
                            Var (Name ("y", 0)) ) ) ) )
          in
          Apply (Apply (pair, field), acc))
        field_terms (Constant Unit)
      (* Empty record is unit *)
  | TSelect (record, field) -> (
      (* Field selection with proper offset-based extraction.
         Tries get_field_position_chain first for multi-level hierarchical access
         (needed for FIELD-INDEX groups). Falls back to get_field_position for
         single-level or when intermediate group entries are filtered out. *)
      match extract_field_path (TSelect (record, field)) with
      | Some (record_name, field_path) ->
          (* Resolve position(s) — try chain first, fall back to flat *)
          let position_chain =
            match get_field_position_chain env.field_info record_name field_path with
            | Some chain -> chain
            | None ->
                (* Chain failed (intermediate groups filtered out).
                   Fall back to leaf-only position lookup. *)
                match get_field_position env.field_info record_name field_path with
                | Some pos -> [pos]
                | None ->
                    failwith (Printf.sprintf
                      "Cannot resolve field '%s' in record '%s' — \
                       check LINKAGE SECTION declaration"
                      (String.concat "." field_path) record_name)
          in
          let record_term = generate_term env (TVar record_name) in
          let encoding =
            match List.assoc_opt record_name env.field_info.var_encodings with
            | Some enc -> enc
            | None ->
                if List.mem record_name env.field_info.linkage_param_names
                then Cabol_cps.Cps_ast.PlutusData
                else Cabol_cps.Cps_ast.ChurchEncoded
          in
          if encoding = Cabol_cps.Cps_ast.PlutusData then
            (* Chain destructuring at each level of the hierarchy.
               Each level: UnConstrData → SndPair → TailList^pos → HeadList.
               For single-level paths (chain = [4]), produces the same as before.
               For multi-level (chain = [4; 2]), chains two destructuring levels. *)
            let apply_tail_n n term =
              let rec go n term =
                if n <= 0 then Apply (force_builtin HeadList, term)
                else go (n - 1) (Apply (force_builtin TailList, term))
              in
              go n term
            in
            List.fold_left (fun term pos ->
              let unconstrd = Apply (Builtin UnConstrData, term) in
              let fields_list = Apply (force_builtin SndPair, unconstrd) in
              apply_tail_n pos fields_list
            ) record_term position_chain
          else
            (* ChurchEncoded: chain is always length 1, use flat access *)
            let position = List.hd position_chain in
            let rec extract_field n term =
              if n = 0 then Apply (force_builtin FstPair, term)
              else extract_field (n - 1) (Apply (force_builtin SndPair, term))
            in
            extract_field position record_term
      | None ->
          failwith (Printf.sprintf
            "Cannot resolve field '%s' — \
             check LINKAGE SECTION declaration" field))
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
            (* Value pattern — compare with a native primop that
               matches the value's type. Scrutinees that arrive as
               Data (LINKAGE fields) are unwrapped by
               Transform_evaluate before TCase, so by this point
               both sides are native. *)
            let value_term = generate_value env v in
            let eq_check =
              match v with
              | VInt _ ->
                  Apply
                    (Apply (Builtin EqualsInteger, scrutinee_var), value_term)
              | VByteString _ ->
                  Apply (Apply (Builtin EqualsByteString, scrutinee_var), value_term)
              | VString _ ->
                  Apply (Apply (Builtin EqualsString, scrutinee_var), value_term)
              | VBool _ ->
                  (* Bool compared via IfThenElse — but pluc 0.2 has
                     no equalsBool builtin; the dispatch table marks
                     this with EqualsByteString as a placeholder
                     (works iff scrutinee is also Bool-as-bytestring,
                     which is the historical CABOL encoding). *)
                  Apply
                    (Apply (Builtin EqualsByteString, scrutinee_var), value_term)
              | _ ->
                  Apply (Apply (Builtin EqualsData, scrutinee_var), value_term)
            in
            (eq_check, body_env)
        | PWildcard ->
            (* Wildcard always matches *)
            (Constant (Bool true), body_env)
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
                     (Apply (force_builtin IfThenElse, match_test),
                        Delay body_term),
                   Delay rest_term ))
      in

      (* Bind scrutinee to a variable to avoid re-evaluation.
         Both the Lambda BINDER and the inner Var REFERENCE must
         share the same fresh name — calling [fresh_var] twice
         produced [case_scrut2_0] for the binder and
         [case_scrut1_0] for the use, leaving the latter
         unbound (caught downstream as a free-variable structural
         error). *)
      let scrutinee_name = fresh_var "case_scrut" in
      let scrutinee_var = Var (Name (scrutinee_name, 0)) in
      Apply
        ( Lambda
            (Name (scrutinee_name, 0), build_cases scrutinee_var cases),
          scrutinee_term )
  | THalt t ->
      (* Halt just returns the value *)
      generate_term env t
  | TError _msg ->
      (* Errors use the Error builtin *)
      Error

let generate cps_term = generate_term Env.empty cps_term

let generate_program cps_term =
  let version = plutus_v3_uplc_version in
  (* Plutus V3 validators use UPLC version 1.1.0. *)
  (* Just generate the term directly - the CPS already has the right structure *)
  { version; term = generate_term Env.empty cps_term }

let generate_program_with_field_info field_info cps_term =
  let version = plutus_v3_uplc_version in
  (* Plutus V3 validators use UPLC version 1.1.0. *)
  let env = Env.with_field_info field_info Env.empty in
  { version; term = generate_term env cps_term }

let generate_validator_program params body =
  let version = plutus_v3_uplc_version in
  (* Plutus V3 validators use UPLC version 1.1.0. *)
  (* Use the actual parameters as provided *)
  let validator_params = params in
  (* Build initial environment with parameter bindings *)
  let init_env =
    List.fold_left
      (fun env p -> Env.bind_var p env)
      Env.empty
      (List.rev validator_params)
  in
  (* Generate the body with proper environment *)
  let body_term = generate_term init_env body in
  (* Wrap body in lambdas for each parameter *)
  let rec wrap_params params body_term =
    match params with
    | [] -> body_term
    | p :: rest -> Lambda (Name (sanitize_name p, 0), wrap_params rest body_term)
  in
  let validator_term = wrap_params validator_params body_term in
  { version; term = validator_term }

let generate_validator_program_with_field_info field_info params body =
  let version = plutus_v3_uplc_version in
  (* Plutus V3 validators use UPLC version 1.1.0. *)
  (* Use the actual parameters as provided *)
  let validator_params = params in
  (* Build initial environment with parameter bindings and field info *)
  let init_env =
    let env = Env.with_field_info field_info Env.empty in
    List.fold_left
      (fun env p -> Env.bind_var p env)
      env
      (List.rev validator_params)
  in
  (* Generate the body with proper environment *)
  let body_term = generate_term init_env body in
  (* Wrap body in lambdas for each parameter *)
  let rec wrap_params params body_term =
    match params with
    | [] -> body_term
    | p :: rest -> Lambda (Name (sanitize_name p, 0), wrap_params rest body_term)
  in
  let validator_term = wrap_params validator_params body_term in
  { version; term = validator_term }
