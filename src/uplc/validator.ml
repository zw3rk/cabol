(** UPLC Validator - Well-formedness and validation checks
    
    This module validates UPLC AST to ensure:
    1. Well-formedness (no free variables, proper structure)
    2. Correct builtin usage (right number of arguments)
    3. Proper constant construction
    4. Valid program structure
*)

open Uplc_ast

(** Validation errors *)
type validation_error =
  | FreeVariable of string * name
  | InvalidBuiltinArity of default_fun * int * int  (* builtin, expected, actual *)
  | InvalidConstant of string
  | InvalidProgramVersion of int * int * int
  | InvalidLambdaBody of string
  | InvalidApplicationStructure of string
  | UnboundDeBruijnIndex of int * int  (* index, max_depth *)
  | MalformedData of string
  | InvalidForceTarget of string
  | InvalidDelayContent of string
  | DuplicateVariableBinding of name
  | DuplicateBinderUnique of unique * name * name
  | InvalidBooleanConstant of string
  | UplcraneFfiNotAllowed of default_fun
      (** uplcrane builtin (tags 101..126) present while the target
          gate forbids it (FFI-E4001). *)

type validation_result = 
  | Valid
  | Invalid of validation_error list

module UniqueMap = Map.Make (Int)

(** Every named lambda binder must own one program-global unique. Variables
    may repeat that unique as occurrences, but a second binder may not. *)
let validate_binder_uniques term =
  let rec walk seen = function
    | TLocated (_, term) -> walk seen term
    | Lambda ((Name (_, unique) as name), body) ->
        let seen, errors =
          match UniqueMap.find_opt unique seen with
          | Some first ->
              (seen, [ DuplicateBinderUnique (unique, first, name) ])
          | None -> (UniqueMap.add unique name seen, [])
        in
        let seen, body_errors = walk seen body in
        (seen, errors @ body_errors)
    | Lambda (DeBruijn _, body) | Delay body | Force body -> walk seen body
    | Apply (f, x) ->
        let seen, f_errors = walk seen f in
        let seen, x_errors = walk seen x in
        (seen, f_errors @ x_errors)
    | Case (scrutinee, branches) ->
        let seen, scrutinee_errors = walk seen scrutinee in
        let seen, branch_errors =
          List.fold_left
            (fun (seen, acc) branch ->
              let seen, errors = walk seen branch in
              (seen, acc @ errors))
            (seen, []) branches
        in
        (seen, scrutinee_errors @ branch_errors)
    | Constr (_, fields) ->
        let seen, field_errors =
          List.fold_left
            (fun (seen, acc) field ->
              let seen, errors = walk seen field in
              (seen, acc @ errors))
            (seen, []) fields
        in
        (seen, field_errors)
    | Var _ | Constant _ | Error | Builtin _ -> (seen, [])
  in
  snd (walk UniqueMap.empty term)

(** Get expected arity for builtins *)
let builtin_arity = function
  (* Binary operations *)
  | AddInteger | SubtractInteger | MultiplyInteger | DivideInteger 
  | QuotientInteger | RemainderInteger | ModInteger 
  | EqualsInteger | LessThanInteger | LessThanEqualsInteger -> 2
  
  (* ByteString binary operations *)
  | AppendByteString | EqualsByteString | LessThanByteString 
  | LessThanEqualsByteString -> 2

  (* Bitwise operations take a fill/rounding Bool first (CORRECTNESS-4):
     Bool -> ByteString -> ByteString -> ByteString, as evaluated
     (Eval_reference), emitted (ternary_primop) and judged
     (static_arity). *)
  | AndByteString | OrByteString | XorByteString -> 3
  
  (* ByteString unary operations *)
  | LengthOfByteString | ComplementByteString | Sha2_256 | Sha3_256 
  | Blake2b_256 | Blake2b_224 | Keccak_256 -> 1
  
  (* ByteString ternary operations *)
  | SliceByteString -> 3
  
  (* ByteString special operations *)
  | ConsByteString | IndexByteString | ShiftByteString 
  | RotateByteString | TestBitByteString -> 2
  | WriteBitByteString -> 3
  | ReplicateByte -> 2
  
  (* Conversion operations *)
  | IntegerToByteString -> 3  (* Bool -> Integer -> Integer -> ByteString *)
  | ByteStringToInteger -> 2  (* Bool -> ByteString -> Integer *)
  (* Chang-era population-count, bit-search, RIPEMD-160, modular exponentiation *)
  | CountSetBits -> 1  (* ByteString -> Integer *)
  | FindFirstSetBit -> 1  (* ByteString -> Integer *)
  | Ripemd_160 -> 1  (* ByteString -> ByteString *)
  | ExpModInteger -> 3  (* Integer -> Integer -> Integer -> Integer *)
  
  (* Cryptographic verification *)
  | VerifyEd25519Signature | VerifyEcdsaSecp256k1Signature 
  | VerifySchnorrSecp256k1Signature -> 3
  
  (* String operations *)
  | AppendString | EqualsString -> 2
  | EncodeUtf8 | DecodeUtf8 -> 1
  
  (* Control flow *)
  | IfThenElse -> 3
  | ChooseUnit -> 2
  | Trace -> 2
  
  (* Pair operations *)
  | FstPair | SndPair -> 1
  
  (* List operations *)
  | ChooseList -> 3
  | MkCons -> 2
  | HeadList | TailList | NullList -> 1
  (* PV11 / CIP-132: dropList takes the count plus the list. *)
  | DropList -> 2
  
  (* Data operations *)
  (* chooseData is applied to the scrutinee plus six branch lambdas
     (constr/map/list/integer/bytestring/string) — the in-tree
     7-term-arg emission convention the codegen documents and emits
     (codegen_textual.ml PChooseData). Plutus' real arity is 6; this
     check only refuses MORE arguments than the arity, so a real
     6-argument application already passes, and 7 is kept so the O1
     7-argument emission still validates. *)
  | ChooseData -> 7
  | ConstrData -> 2
  | MapData | ListData | IData | BData -> 1
  | UnConstrData | UnMapData | UnListData | UnIData | UnBData -> 1
  | EqualsData -> 2
  | SerialiseData -> 1
  (* PV11: lookupCoin is ByteString -> ByteString -> Value -> Integer;
     unValueData is Data -> Value. *)
  | LookupCoin -> 3
  | UnValueData -> 1
  | MkPairData -> 2
  | MkNilData | MkNilPairData -> 1
  
  (* BLS12-381 G1 operations *)
  | Bls12_381_G1_add | Bls12_381_G1_equal -> 2
  | Bls12_381_G1_neg | Bls12_381_G1_compress -> 1
  | Bls12_381_G1_scalarMul | Bls12_381_G1_hashToGroup -> 2
  | Bls12_381_G1_uncompress -> 1
  
  (* BLS12-381 G2 operations *)
  | Bls12_381_G2_add | Bls12_381_G2_equal -> 2
  | Bls12_381_G2_neg | Bls12_381_G2_compress -> 1
  | Bls12_381_G2_scalarMul | Bls12_381_G2_hashToGroup -> 2
  | Bls12_381_G2_uncompress -> 1
  
  (* BLS12-381 pairing operations *)
  | Bls12_381_millerLoop | Bls12_381_mulMlResult | Bls12_381_finalVerify -> 2

  (* uplcrane builtins (tags 101..126) *)
  | FfiOpen | FfiAlloc | FfiFree -> 1
  | FfiSym | FfiRead | FfiWrite | FfiLoad32 | FfiLoadI8 | FfiLoadU8
  | FfiLoad16 | FfiLoad64 -> 2
  | FfiCall | FfiStore32 | FfiStore8 | FfiStore16 | FfiStore64 -> 3
  | F32Add | F32Sub | F32Mul | F32Div | F32Lt
  | F64Add | F64Sub | F64Mul | F64Div | F64Lt -> 2
  | MemLoadI8 | MemLoadU8 | MemLoadI16 | MemLoadU16 | MemLoadI32
  | MemLoadU32 | MemLoadI64 -> 1
  | MemStore8 | MemStore16 | MemStore32 | MemStore64 | MemInit | I32Add
  | I32Sub | I32Mul | I32DivS | I32DivU | I32RemS | I32RemU | I32And
  | I32Or | I32Xor | I32Shl | I32ShrU | I32Sar | FixedMul16 | FixedDiv16 ->
      2
  | MemCopy | MemMove | MemSet | MemCmp -> 3

(** Check if a name is bound in the environment *)
let is_bound env name =
  match name with
  | Name _ -> List.mem name env
  | DeBruijn idx -> idx >= 0 && idx < List.length env

(** Validate well-formedness of a term *)
let rec validate_term env depth term =
  match term with
  | TLocated (_, term) -> validate_term env depth term
  | Var name ->
      (match name with
       | DeBruijn idx ->
           if idx < 0 || idx >= depth then
             [UnboundDeBruijnIndex (idx, depth)]
           else []
       | Name _ ->
           if not (is_bound env name) then
             [FreeVariable ("Unbound variable", name)]
           else [])
  
  | Lambda (name, body) ->
      (* Check for shadowing *)
      let shadow_errors = 
        if List.mem name env then [DuplicateVariableBinding name] else []
      in
      let body_errors = validate_term (name :: env) (depth + 1) body in
      shadow_errors @ body_errors
  
  | Apply (f, x) ->
      let f_errors = validate_term env depth f in
      let x_errors = validate_term env depth x in
      f_errors @ x_errors
  
  | Delay t ->
      validate_term env depth t
  
  | Force t ->
      (* Check if this is a valid force pattern *)
      let rec is_valid_force_target = function
        | TLocated (_, term) -> is_valid_force_target term
        | Delay _ -> true
        | Builtin _ -> true
        (* DEF-A-02 (mirrors the M16 structural_validator fix): generated
           code FORCES polymorphic builtins — IfThenElse is emitted as
           Force (Apply (Apply (Apply (Force (Builtin IfThenElse), …)))).
           The old pattern only matched UNFORCED builtin heads, so the
           spine recursion ended on a [Force] node and false-rejected
           almost every compiled program with a conditional. Look through
           [Force] the same way as through [Apply]. *)
        | Force t -> is_valid_force_target t
        (* DEF-A-02: at O2/O3 share_forced_builtins binds each multiply-
           occurring forced builtin to a lambda parameter and call sites
           become Force (Var f_…) spines; laziness lowers IF branches to
           Delay values that are likewise reached through a Var. The walk
           is env-free, so a Var force target cannot be resolved here —
           accept it (forcing a bound builtin/delay is the generated
           shape); Force of a literal constant/lambda/error is still
           rejected below. *)
        | Var _ -> true
        | Apply (Builtin IfThenElse, _) -> true
        | Apply (Apply (Builtin IfThenElse, _), _) -> true
        | Apply (Apply (Apply (Builtin IfThenElse, _), _), _) -> true
        | Apply (Builtin ChooseList, _) -> true
        | Apply (Apply (Builtin ChooseList, _), _) -> true
        | Apply (Apply (Apply (Builtin ChooseList, _), _), _) -> true
        | Apply (Builtin ChooseUnit, _) -> true
        | Apply (Apply (Builtin ChooseUnit, _), _) -> true
        | Apply (Builtin ChooseData, _) -> true
        | Apply (f, _) -> is_valid_force_target f
        (* PV11: the O3 ifThenElse->case rewrite keeps the outer force,
           so Force (Case (...)) is a generated shape. *)
        | Case _ -> true
        | _ -> false
      in
      if is_valid_force_target t then
        validate_term env depth t
      else
        let errors = validate_term env depth t in
        InvalidForceTarget "Force applied to non-delay/non-builtin" :: errors
  
  | Constant c ->
      validate_constant c
  
  | Error -> []
  
  | Builtin _ -> []  (* Builtins are always valid on their own *)

  | Constr (tag, fields) ->
      let tag_errors =
        if tag < 0 then
          [ MalformedData "CIP-85 constructor tag must be non-negative" ]
        else []
      in
      tag_errors
      @ List.concat_map (validate_term env depth) fields
  | Case (scrutinee, branches) ->
      validate_term env depth scrutinee
      @ List.concat_map (validate_term env depth) branches

and validate_constant = function
  | Integer _ -> []
  | ByteString _ -> []
  | String _ -> []
  | Unit -> []
  | Bool _ -> []
  | Data d -> validate_data d
  | List (_ty, consts) ->
      List.concat_map validate_constant consts
  | Pair (_, _, c1, c2) ->
      validate_constant c1 @ validate_constant c2

and validate_data = function
  | Constr (tag, fields) ->
      if Z.sign tag < 0 then
        [MalformedData "Constructor tag must be non-negative"]
      else
        List.concat_map validate_data fields
  | Map pairs ->
      List.concat_map (fun (k, v) -> validate_data k @ validate_data v) pairs
  | DataList items ->
      List.concat_map validate_data items
  | I _ -> []
  | B _ -> []

(** Validate builtin applications *)
let rec validate_builtin_apps term =
  match term with
  | TLocated (_, term) -> validate_builtin_apps term
  | Apply (f, x) ->
      (match count_builtin_args f [x] with
       | Some (builtin, args) ->
           let expected = builtin_arity builtin in
           let actual = List.length args in
           if actual > expected then
             [InvalidBuiltinArity (builtin, expected, actual)]
           else
             (* Also validate the arguments *)
             List.concat_map validate_builtin_apps (f :: args)
       | None ->
           validate_builtin_apps f @ validate_builtin_apps x)
  
  | Lambda (_, body) -> validate_builtin_apps body
  | Delay t -> validate_builtin_apps t
  | Force t -> validate_builtin_apps t
  | Constr (_, fields) -> List.concat_map validate_builtin_apps fields
  | Case (scrutinee, branches) ->
      validate_builtin_apps scrutinee
      @ List.concat_map validate_builtin_apps branches
  | _ -> []

and count_builtin_args term acc =
  match term with
  | TLocated (_, term) -> count_builtin_args term acc
  (* DEF-A-02: forced builtins are the generated form of every
     polymorphic builtin application; without this case the arity check
     below never fired for them. *)
  | Force t -> count_builtin_args t acc
  | Builtin b -> Some (b, acc)
  | Apply (f, x) -> count_builtin_args f (x :: acc)
  | _ -> None

(** Check if constant matches type *)
let constant_matches_type ty const =
  match (ty, const) with
  | (TyInteger, Integer _) -> true
  | (TyByteString, ByteString _) -> true
  | (TyString, String _) -> true
  | (TyUnit, Unit) -> true
  | (TyBool, Bool _) -> true
  | (TyData, Data _) -> true
  | (TyList ty', List (ty'', _)) -> ty' = ty''
  | (TyPair (t1, t2), Pair (t1', t2', _, _)) -> t1 = t1' && t2 = t2'
  | _ -> false

(** Check if constants are well-typed *)
let validate_constant_types term =
  let rec check = function
    | TLocated (_, term) -> check term
    | Constant (List (ty, items)) ->
        let type_errors = List.filter_map (fun item ->
          if not (constant_matches_type ty item) then
            Some (InvalidConstant (Printf.sprintf "List element type mismatch"))
          else None
        ) items in
        type_errors @ List.concat_map (fun c -> check (Constant c)) items
    
    | Constant (Pair (ty1, ty2, c1, c2)) ->
        let errors = [] in
        let errors = if not (constant_matches_type ty1 c1) then
          InvalidConstant "First pair element type mismatch" :: errors
        else errors in
        let errors = if not (constant_matches_type ty2 c2) then
          InvalidConstant "Second pair element type mismatch" :: errors
        else errors in
        errors @ check (Constant c1) @ check (Constant c2)
    
    | Apply (f, x) -> check f @ check x
    | Lambda (_, body) -> check body
    | Delay t -> check t
    | Force t -> check t
    | Constr (_, fields) -> List.concat_map check fields
    | Case (scrutinee, branches) ->
        check scrutinee @ List.concat_map check branches
    | _ -> []
  in
  check term

(** Validate program version *)
let validate_version (major, minor, patch) =
  if major = 1 && minor = 0 && patch = 0 then []
  else if major = 1 && minor = 1 && patch = 0 then []
  else [InvalidProgramVersion (major, minor, patch)]

(** Collect uplcrane builtins the given gates forbid. [~allow_uplcrane_ffi]
    admits upstream tags 101..110; [~allow_uplcrane_ext] additionally
    admits companion tags 111..126. Both default false (Cardano
    fail-closed). *)
let find_uplcrane_violations ?(allow_uplcrane_v2 = false)
    ~allow_uplcrane_ffi ~allow_uplcrane_ext term =
  let rec walk acc = function
    | TLocated (_, t) -> walk acc t
    | Builtin b ->
        let disallowed =
          (Uplc_ast.is_uplcrane_ffi b && not allow_uplcrane_ffi)
          || (Uplc_ast.is_uplcrane_ext_builtin b && not allow_uplcrane_ext)
          || (Uplc_ast.is_uplcrane_v2_builtin b && not allow_uplcrane_v2)
        in
        if disallowed then UplcraneFfiNotAllowed b :: acc else acc
    | Apply (f, x) -> walk (walk acc f) x
    | Lambda (_, body) | Delay body | Force body -> walk acc body
    | Constr (_, fields) -> List.fold_left walk acc fields
    | Case (s, branches) -> List.fold_left walk (walk acc s) branches
    | Var _ | Constant _ | Error -> acc
  in
  List.rev (walk [] term)

(** Main validation function *)
let validate_program_gated ?(allow_uplcrane_v2 = false) ~allow_uplcrane_ffi
      ~allow_uplcrane_ext prog =
  let version_errors = validate_version prog.version in
  let unique_errors = validate_binder_uniques prog.term in
  let term_errors = validate_term [] 0 prog.term in
  let builtin_errors = validate_builtin_apps prog.term in
  let type_errors = validate_constant_types prog.term in
  
  let ffi_errors =
    find_uplcrane_violations ~allow_uplcrane_v2 ~allow_uplcrane_ffi
      ~allow_uplcrane_ext prog.term
  in
  let all_errors =
    version_errors @ unique_errors @ term_errors @ builtin_errors @ type_errors
    @ ffi_errors
  in

  if all_errors = [] then Valid
  else Invalid all_errors

let validate_program prog =
  validate_program_gated ~allow_uplcrane_ffi:false ~allow_uplcrane_ext:false
    prog

(** Pretty print validation errors *)
let string_of_validation_error = function
  | FreeVariable (msg, name) ->
      Printf.sprintf "%s: %s" msg (string_of_name name)
  | InvalidBuiltinArity (builtin, expected, actual) ->
      Printf.sprintf "Builtin %s expects %d arguments but got %d" 
        (string_of_builtin builtin) expected actual
  | InvalidConstant msg ->
      Printf.sprintf "Invalid constant: %s" msg
  | InvalidProgramVersion (major, minor, patch) ->
      Printf.sprintf "Invalid program version: %d.%d.%d (expected 1.0.0 or 1.1.0)" 
        major minor patch
  | InvalidLambdaBody msg ->
      Printf.sprintf "Invalid lambda body: %s" msg
  | InvalidApplicationStructure msg ->
      Printf.sprintf "Invalid application: %s" msg
  | UnboundDeBruijnIndex (idx, depth) ->
      Printf.sprintf "Unbound DeBruijn index %d (max depth: %d)" idx depth
  | MalformedData msg ->
      Printf.sprintf "Malformed data: %s" msg
  | InvalidForceTarget msg ->
      Printf.sprintf "Invalid force: %s" msg
  | InvalidDelayContent msg ->
      Printf.sprintf "Invalid delay: %s" msg
  | DuplicateVariableBinding name ->
      Printf.sprintf "Duplicate variable binding: %s" (string_of_name name)
  | DuplicateBinderUnique (unique, first, duplicate) ->
      Printf.sprintf "Binder unique %d is reused by %s and %s" unique
        (string_of_name first) (string_of_name duplicate)
  | InvalidBooleanConstant msg ->
      Printf.sprintf "Invalid boolean constant: %s" msg
  | UplcraneFfiNotAllowed b ->
      Printf.sprintf
        "FFI-E4001: uplcrane builtin %s requires target uplcrane-v1 / uplcrane-v1-ext / \
         uplcrane-v2; refusing on Cardano target"
        (string_of_builtin b)

let string_of_validation_result = function
  | Valid -> "Valid UPLC program"
  | Invalid errors ->
      let error_strs = List.map string_of_validation_error errors in
      Printf.sprintf "Invalid UPLC program:\n%s" 
        (String.concat "\n" (List.map (fun s -> "  - " ^ s) error_strs))

(** Validate and report *)
let validate_and_report prog =
  let result = validate_program prog in
  match result with
  | Valid -> true
  | Invalid _errors ->
      Printf.eprintf "%s\n" (string_of_validation_result result);
      false
