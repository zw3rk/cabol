(** Code generator from CPS AST to textual UPLC AST *)

open Cabol_cps.Cps_ast
open Cabol_cps.Field_analysis
open Uplc_ast

(** UPLC reserved words that cannot be used as variable names.
    Single-letter data constructors (I = Integer, B = ByteString) and
    keywords (con, lam, builtin, delay, force, error, program). *)
let uplc_reserved =
  [ "I"; "B"; "con"; "lam"; "builtin"; "delay"; "force"; "error"; "program" ]

(** Sanitize variable names for UPLC: replace hyphens with underscores and
    suffix the (lowercased) UPLC reserved words. It does NOT strip
    non-identifier characters generally and does not enforce a leading
    letter — the textual printer tolerates the result. *)
let sanitize_name name =
  let name = String.map (function '-' -> '_' | c -> c) name in
  if List.mem name uplc_reserved then name ^ "_v"
  else name

let plutus_v3_uplc_version = (1, 1, 0)

(** Default-off continuation statistics (lane 42 W1): with
    [CABOL_DEBUG_CONT_STATS=1], every [TLetCont] continuation used
    more than once reports its use count, one-copy sizes, and source
    line to stderr. Normal builds (flag unset) only pay one
    environment lookup per continuation binding. *)
let cont_stats_enabled () =
  Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_CONT_STATS" = Some "1"

(** Helper to extract field path from nested TSelect *)
let rec extract_field_path term =
  match term with
  | Cabol_cps.Cps_ast.TLocated (_, term) -> extract_field_path term
  | TSelect (inner, field) -> 
      (match extract_field_path inner with
       | Some (record_name, path) -> Some (record_name, path @ [field])
       | None -> None)
  | TVar record_name -> Some (record_name, [])
  | _ -> None

(** Environment for tracking variable bindings during code generation.
    Lane 86 r32 (review r30 B4): maps, not association lists. Lookups
    run once per variable/continuation occurrence; on deep join chains
    the association-list scan was O(depth) each — the codegen share of
    the B4 superlinearity. [Map.add] replaces, so shadowing keeps the
    latest binding exactly as the cons-cell version did. *)
module Env = struct
  module StringMap = Map.Make (String)

  type t = {
    conts : term StringMap.t; (* Maps continuation names to UPLC terms *)
    cont_uses : int StringMap.t;
    (* Total jumps (applied + result-position) to each bound
       continuation in its rest; consulted for the single-use move. *)
    vars : name StringMap.t; (* Maps CPS variables to exact UPLC binders *)
    field_info : field_info; (* Field position information from field_analysis *)
  }

  let empty =
    {
      conts = StringMap.empty;
      cont_uses = StringMap.empty;
      vars = StringMap.empty;
      field_info = empty_field_info;
    }

  let bind_cont k cont_term uses env =
    {
      env with
      conts = StringMap.add k cont_term env.conts;
      cont_uses = StringMap.add k uses env.cont_uses;
    }

  let with_field_info fi env = { env with field_info = fi }

  let bind_var source_name uplc_name env =
    { env with vars = StringMap.add source_name uplc_name env.vars }

  let lookup_var source_name env =
    match StringMap.find_opt source_name env.vars with
    | Some name -> name
    | None -> failwith (Printf.sprintf "Unbound CPS variable: %s" source_name)

  let lookup_cont k env =
    match StringMap.find_opt k env.conts with
    | Some term -> term
    | None -> failwith (Printf.sprintf "Unbound continuation: %s" k)

  let lookup_cont_uses k env =
    match StringMap.find_opt k env.cont_uses with
    | Some n -> n
    | None -> failwith (Printf.sprintf "Untracked continuation: %s" k)
end

let fresh_cps_name source_name = fresh_name (sanitize_name source_name)

(** Copy a term while assigning fresh uniques to its binders. Continuation
    terms are substituted at each application site, so sharing their original
    binder uniques would otherwise create duplicate binders in the program.
    Lane 86 r32 (review r30 B4): the renaming map replaces the
    association list (O(depth) per variable under shadowing scopes). *)
module NameMap = Map.Make (struct
  type t = name

  let compare = Stdlib.compare
end)

let alpha_freshen term =
  let rec go bindings = function
    | Uplc_ast.TLocated (loc, term) ->
        Uplc_ast.TLocated (loc, go bindings term)
    | Var name ->
        Var (Option.value ~default:name (NameMap.find_opt name bindings))
    | Lambda (name, body) ->
        let fresh =
          match name with
          | Name (text, _) -> fresh_name text
          | DeBruijn index -> DeBruijn index
        in
        Lambda (fresh, go (NameMap.add name fresh bindings) body)
    | Apply (f, x) ->
        Apply (go bindings f, go bindings x)
    | Delay body ->
        Delay (go bindings body)
    | Force body ->
        Force (go bindings body)
    | Case (scrutinee, branches) ->
        Case (go bindings scrutinee, List.map (go bindings) branches)
    | Constr (tag, fields) ->
        Constr (tag, List.map (go bindings) fields)
    | (Constant _ | Error | Builtin _) as leaf ->
        leaf
  in
  go NameMap.empty term

(** Lane 86 r32 (review r30 B4): single-use continuations move instead
    of copying. Copying re-freshens the whole continuation per jump; on
    nested join chains every jump re-copies all inner jumps' results
    (850M nodes copied for a 315k-node term on the f10 probe) — and the
    same nested copying is the codegen memory blowup (1.6GB RSS for an
    88KB artifact). A continuation jumped to exactly once owns its
    binders uniquely (codegen binders are globally fresh), so moving it
    is sound: no duplicate binders, no capture — the same argument the
    share path relies on. Shared ([Var]) continuations keep the copy
    (one node, and the share site owns the numbering). Moving changes
    binder numbering versus the freshened copies, so artifacts renumber
    (values identical); goldens/sweeps re-pin with rationale. *)
let take_cont k env =
  let cont = Env.lookup_cont k env in
  match cont with
  | Var _ -> alpha_freshen cont
  (* Historical byte comparisons predate lane 86's single-use move.
     Replay the original alpha-renaming order for those comparisons.
     Release builds always keep the linear path. *)
  | _ when Env.lookup_cont_uses k env = 1
           && not (Cabol_common.Debug_env.is_enabled "CABOL_DEBUG_CONT_MOVE_DISABLE") ->
      cont
  | _ -> alpha_freshen cont

(** Number of Force applications needed for polymorphic UPLC builtins.
    Monomorphic builtins (all types concrete) need 0. Polymorphic builtins
    need one Force per type variable in their signature. *)
let builtin_force_count = function
  (* Polymorphic: ∀a b. ... → 2 forces *)
  | FstPair | SndPair | ChooseList -> 2
  (* Polymorphic: ∀a. ... → 1 force *)
  | HeadList | TailList | NullList | MkCons | IfThenElse
  | Trace | ChooseData | ChooseUnit | DropList -> 1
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

(* DEF-A-01 / decision D-1(a): COBOL [DIVIDE] truncates toward zero, so
   [PDiv] lowers to [quotientInteger] (truncating), not [divideInteger]
   (floor). The AST keeps [PDiv] and [PQuotient] distinct as surface
   constructors even though both lower to [quotientInteger]. *)
let convert_primop = function
  | PAdd -> AddInteger
  | PSub -> SubtractInteger
  | PMul -> MultiplyInteger
  | PDiv -> QuotientInteger
  | PQuotient -> QuotientInteger
  | PRemainder -> RemainderInteger
  | PMod -> ModInteger
  | PEq -> EqualsInteger
  | PLt -> LessThanInteger
  | PLte -> LessThanEqualsInteger
  | PConcat -> AppendByteString
  | PLength -> LengthOfByteString
  (* H5 exposure of the UPLC String-value builtins. *)
  | PAppendString -> AppendString
  | PEqualsString -> EqualsString
  | PEncodeUtf8 -> EncodeUtf8
  | PDecodeUtf8 -> DecodeUtf8
  | PChooseData -> ChooseData
  | PChooseUnit -> ChooseUnit
  | PMkNilPairData -> MkNilPairData
  | PListContains -> failwith "PListContains handled specially in generate_term"
  | PListLength -> failwith "PListLength handled specially in generate_term"
  | PListNth -> failwith "PListNth handled specially in generate_term"
  | PHeadList -> HeadList
  | PTailList -> TailList
  | PDropList -> DropList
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
  (* Chang-era population-count, bit-search, RIPEMD-160, modular exponentiation *)
  | PCountSetBits -> CountSetBits
  | PFindFirstSetBit -> FindFirstSetBit
  | PRipemd_160 -> Ripemd_160
  | PExpModInteger -> ExpModInteger
  | PMkNilIntegerList -> failwith "PMkNilIntegerList handled specially in generate_term"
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
  | PLookupCoin -> LookupCoin
  | PMkNilData -> MkNilData
  | PMkCons -> MkCons
  | PError -> failwith "PError is handled specially"
  | PTrace -> Trace
  | PFfiOpen -> FfiOpen
  | PFfiSym -> FfiSym
  | PFfiCall -> FfiCall
  | PFfiAlloc -> FfiAlloc
  | PFfiFree -> FfiFree
  | PFfiRead -> FfiRead
  | PFfiWrite -> FfiWrite
  | PFfiLoad32 -> FfiLoad32
  | PFfiStore32 -> FfiStore32
  | PFfiLoadI8 -> FfiLoadI8
  | PFfiStore8 -> FfiStore8
  | PFfiLoadU8 -> FfiLoadU8
  | PFfiLoad16 -> FfiLoad16
  | PFfiStore16 -> FfiStore16
  | PFfiLoad64 -> FfiLoad64
  | PFfiStore64 -> FfiStore64
  | PF32Add -> F32Add
  | PF32Sub -> F32Sub
  | PF32Mul -> F32Mul
  | PF32Div -> F32Div
  | PF32Lt -> F32Lt
  | PF64Add -> F64Add
  | PF64Sub -> F64Sub
  | PF64Mul -> F64Mul
  | PF64Div -> F64Div
  | PF64Lt -> F64Lt
  | PMemLoadI8 -> MemLoadI8
  | PMemLoadU8 -> MemLoadU8
  | PMemLoadI16 -> MemLoadI16
  | PMemLoadU16 -> MemLoadU16
  | PMemLoadI32 -> MemLoadI32
  | PMemLoadU32 -> MemLoadU32
  | PMemLoadI64 -> MemLoadI64
  | PMemStore8 -> MemStore8
  | PMemStore16 -> MemStore16
  | PMemStore32 -> MemStore32
  | PMemStore64 -> MemStore64
  | PMemCopy -> MemCopy
  | PMemMove -> MemMove
  | PMemSet -> MemSet
  | PMemCmp -> MemCmp
  | PMemInit -> MemInit
  | PI32Add -> I32Add
  | PI32Sub -> I32Sub
  | PI32Mul -> I32Mul
  | PI32DivS -> I32DivS
  | PI32DivU -> I32DivU
  | PI32RemS -> I32RemS
  | PI32RemU -> I32RemU
  | PI32And -> I32And
  | PI32Or -> I32Or
  | PI32Xor -> I32Xor
  | PI32Shl -> I32Shl
  | PI32ShrU -> I32ShrU
  | PI32Sar -> I32Sar
  | PFixedMul16 -> FixedMul16
  | PFixedDiv16 -> FixedDiv16

(** Generate UPLC term from CPS value *)
let generate_value _env = function
  | VInt n -> Constant (Integer (Z.of_int n))
  | VInteger z -> Constant (Integer z)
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
          let f = fresh_name "f" in
          let x1 = fresh_name "x" in
          let v1 = fresh_name "v" in
          let x2 = fresh_name "x" in
          let v2 = fresh_name "v" in
          Lambda
            ( f,
              Apply
                ( Lambda
                    ( x1,
                      Apply
                        ( Var f,
                          Lambda
                            ( v1,
                              Apply
                                ( Apply (Var x1, Var x1),
                                  Var v1 ) ) ) ),
                  Lambda
                    ( x2,
                      Apply
                        ( Var f,
                          Lambda
                            ( v2,
                              Apply
                                ( Apply (Var x2, Var x2),
                                  Var v2 ) ) ) ) ) )
      | "lambda" ->
          (* Identity function that just returns its argument *)
          (* This is used as a marker in the CPS, we handle it specially *)
          let x = fresh_name "x" in
          Lambda (x, Var x)
      | _ -> failwith (Printf.sprintf "Builtin %s not yet mapped" name))

(** Generate a UPLC term while carrying the nearest enclosing CPS origin.
    Origins attach to variable and constant leaves. Optimizers look through
    these wrappers when matching constant redexes. A nested [TLocated]
    replaces the inherited origin for exactly its subtree. *)
let rec generate_term_with_origin origin env = function
  | Cabol_cps.Cps_ast.TLocated (loc, term) ->
      generate_term_with_origin (Some loc) env term
  | TValue v ->
      let value = generate_value env v in
      (match origin, value with
       | Some loc, Constant _ -> Uplc_ast.TLocated (loc, value)
       | _ -> value)
  | TVar x ->
      let var = Var (Env.lookup_var x env) in
      (match origin with Some loc -> Uplc_ast.TLocated (loc, var) | None -> var)
  | TLet (x, t1, t2) ->
      (* Let binding becomes lambda application: (λx. t2) t1 *)
      let t1_term = generate_term_with_origin origin env t1 in
      let name = fresh_cps_name x in
      let t2_term =
        generate_term_with_origin origin (Env.bind_var x name env) t2
      in
      Apply (Lambda (name, t2_term), t1_term)
  | TLetCont (k, params, cont_body, body) ->
      (* Continuation binding - create a lambda for the continuation *)
      let param_bindings =
        List.map (fun param -> (param, fresh_cps_name param)) params
      in
      let cont_env =
        List.fold_left
          (fun current (param, name) -> Env.bind_var param name current)
          env param_bindings
      in
      let cont_lambda =
        List.fold_right
          (fun (_, name) acc -> Lambda (name, acc))
          param_bindings
          (generate_term_with_origin origin cont_env cont_body)
      in
      (* Lane 42 W4: a continuation used more than once is emitted
         once as a UPLC lambda bound at the [TLetCont] site and applied
         at each use, instead of a freshened copy per use. Sound: the
         lambda is a value (strict evaluation is effect-free), its free
         variables are bound outside the site and stay in scope at every
         use (lexical scoping with fresh binders), and each use applies
         the same arguments the inline copy received. The gate is the
         binder name (lane 42 R2 option B): [sweep_shared_continuations]
         is the main producer of the ["shared"] fresh prefix
         ([shared_k_<n>]), and sweep-created names survive the optimizer
         to codegen (verified on CU-044: [shared_k_140]/[shared_k_148]/
         [shared_k_168] emit once). Lane 67r2 B1(a) is the second
         producer: the CardaLog purpose gate binds its Maybe/tag
         join points as [shared_k_clog_join_<n>] so a many-node body
         shared by two check branches emits once at every level
         (the profit test passes overwhelmingly there). The UPLC-node profit test alone does
         not predict flat bytes — measured: two tiny natural multi-use
         continuations (7 and 18 CPS nodes) net +2114 flat bytes on FC02
         hello-owner AdaBasic via de Bruijn index shifts — so natural
         multi-use continuations keep the historical
         freshened-copy-per-use shape (lane-41-identical bytes). Sharing
         applies only when strictly profitable in UPLC nodes:
         [(uses-1)*|cont| - uses*nargs - 2 > 0]. Single-use bindings
         keep the historical substituted shape byte-identically (a
         variable reference would only add overhead there). *)
      let is_sweep_shared =
        String.length k >= 9 && String.sub k 0 9 = "shared_k_"
      in
      (* Lane 86 r28 (review r26 B1): join continuations for checked
         statements ([lane86_share_join_rest] mints ["lane86join_k_..."])
         are the third producer of shared continuations (after the
         sweep and lane 67r2 B1(a)): a checked join is used twice (one
         jump per arm) with a tail that grows down the statement list,
         so copy-per-use rebuilds the backend's exponential. They take
         the same share path under the same profit test; single-use and
         unprofitable bindings keep their historical shapes. *)
      let is_lane86_join =
        String.length k >= 13 && String.sub k 0 13 = "lane86join_k_"
      in
      (* Wave 1B: the shared Cardano IR lowering ([Cardano_ir_lower.join])
         binds [cirjoin_k_<n> [x] = k x] once per multi-use site so a
         validator tail is never copied per branch. Same share path and
         profit test; the gate is keyed by name, so every other language
         keeps its historical bytes. *)
      let is_cir_join =
        String.length k >= 10 && String.sub k 0 10 = "cirjoin_k_"
      in
      let uses =
        Cabol_cps.Optimize.count_contapp_uses k body
        + Cabol_cps.Optimize.count_primapp_uses k body
      in
      let share_profitable =
        (is_sweep_shared || is_lane86_join || is_cir_join)
        && uses > 1
        && (uses - 1) * node_count cont_lambda
             - uses * List.length param_bindings - 2
            > 0
      in
      let env' =
        if share_profitable then
          let kvar = fresh_cps_name ("k_" ^ k) in
          Env.bind_cont k (Var kvar) uses env
        else Env.bind_cont k cont_lambda uses env
      in
      let body' = generate_term_with_origin origin env' body in
      let body'' =
        if share_profitable then
          match Env.lookup_cont k env' with
          | Var kvar -> Apply (Lambda (kvar, body'), cont_lambda)
          | _ -> body'
        else body'
      in
      (if cont_stats_enabled () then
         if uses > 1 then
           let line = Cabol_cps.Cps_sweep.cont_stats_line cont_body in
           Printf.eprintf
             "cont-stats letcont k=%s uses=%d cps_nodes=%d uplc_nodes=%d \
              line=%d shared=%d\n\
              %!"
             k uses
             (Cabol_cps.Cps_sweep.cps_node_count cont_body)
             (node_count cont_lambda)
             line
             (if share_profitable then 1 else 0));
      body''
  | TApp (f, args) -> (
      (* Special case for builtin lambda application *)
      match (Cabol_cps.Cps_ast.strip_locations f, args) with
      | TValue (VBuiltin "lambda"), [ param_term; body ] -> (
          match Cabol_cps.Cps_ast.strip_locations param_term with
          | TVar param ->
          (* Transform (builtin:lambda param body) into Lambda.
             Sanitize the parameter name consistently with TVar references
             so the binder and uses agree (e.g., "I" → "I_v" everywhere). *)
          let name = fresh_cps_name param in
          Lambda
            (name,
             generate_term_with_origin origin
               (Env.bind_var param name env) body)
          | _ ->
              let f_term = generate_term_with_origin origin env f in
              let args_terms =
                List.map (generate_term_with_origin origin env) args
              in
              List.fold_left (fun acc arg -> Apply (acc, arg)) f_term args_terms)
      | _ ->
          (* Normal function application *)
          let f_term = generate_term_with_origin origin env f in
          let args_terms =
            List.map (generate_term_with_origin origin env) args
          in
          List.fold_left (fun acc arg -> Apply (acc, arg)) f_term args_terms)
  | TContApp (k, args) ->
      (* Continuation application *)
      let cont_term = take_cont k env in
      let args_terms = List.map (generate_term_with_origin origin env) args in
      List.fold_left (fun acc arg -> Apply (acc, arg)) cont_term args_terms
  | TPrimApp (op, args, k) -> (
      (* Primitive operation followed by continuation *)
      let result =
        match op with
        | PError -> Error
        | PListContains -> (
            (* Special handling for list contains *)
            match List.map (generate_term_with_origin origin env) args with
            | [ elem; list ] -> List_helpers.generate_list_contains elem list
            | _ -> failwith "PListContains expects exactly 2 arguments")
        | PListNth -> (
            (* Special handling for list nth *)
            match List.map (generate_term_with_origin origin env) args with
            | [ index; list ] -> List_helpers.generate_list_nth index list
            | _ -> failwith "PListNth expects exactly 2 arguments")
        | PListLength -> (
            (* Special handling for list length *)
            match List.map (generate_term_with_origin origin env) args with
            | [ list ] -> List_helpers.generate_list_length list
            | _ -> failwith "PListLength expects exactly 1 argument")
        | PMkNilIntegerList -> (
            (* Empty native [List Integer]: the writeBits indices base.
               There is no empty-list builtin, so the constant is emitted
               directly (mirrors the flat encoder's empty-list shape). *)
            match List.map (generate_term_with_origin origin env) args with
            | [ _unit ] -> Constant (List (TyInteger, []))
            | _ -> failwith "PMkNilIntegerList expects exactly 1 argument")
        | PChooseData -> (
            (* In-tree 7-argument convention: the inspected Data plus
               six *branch lambdas* (constr/map/list/int/bytestring/
               string). The CALL surface is eager, so each compiled
               branch value is wrapped in a trivial lambda. Plutus'
               real chooseData has arity 6 and returns the selected
               branch value; the selected lambda (which ignores its
               argument) is then applied to the sixth branch,
               recovering the value. The O3 choosedata pass rewrites
               this to the real 6-argument form. *)
            match List.map (generate_term_with_origin origin env) args with
            | [ data_term; b_constr; b_map; b_list; b_int; b_bs; b_str ] ->
                let branch t = Lambda (fresh_name "choose_data_case", t) in
                let forced = force_builtin ChooseData in
                List.fold_left (fun acc a -> Apply (acc, a)) forced
                  [
                    data_term;
                    branch b_constr;
                    branch b_map;
                    branch b_list;
                    branch b_int;
                    branch b_bs;
                    branch b_str;
                  ]
            | _ ->
                failwith
                  "PChooseData expects exactly 7 arguments (data + 6 branches)")
        | PLookupCoin -> (
            (* PV11: [(builtin lookupCoin) currency token
               [(builtin unValueData) data]] — both builtins are
               monomorphic (0 forces). The Data argument is converted
               to a Value by unValueData at this site, so callers pass
               the raw Data value; a malformed Value Data fails in
               unValueData exactly as on-chain. *)
            match List.map (generate_term_with_origin origin env) args with
            | [ currency; token; value ] ->
                Apply
                  ( Apply
                      (Apply (force_builtin LookupCoin, currency), token),
                    Apply (force_builtin UnValueData, value) )
            | _ ->
                failwith
                  "PLookupCoin expects exactly 3 arguments (currency, token, data)")
        | _ -> (
            let builtin = convert_primop op in
            (* Operands may have different origins from their consuming operation. *)
            let forced =
              match origin with
              | Some loc -> Uplc_ast.TLocated (loc, force_builtin builtin)
              | None -> force_builtin builtin
            in
            let args_terms =
              List.map (generate_term_with_origin origin env) args
            in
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
      let cont_term = take_cont k env in
      Apply (cont_term, result))
  | TIf (cond, then_branch, else_branch) ->
      (* If-then-else using Force/Delay for laziness.
         IfThenElse is polymorphic (∀a.) so needs Force, plus we Force the
         result to evaluate the chosen Delay branch. *)
      let cond_term = generate_term_with_origin origin env cond in
      let then_term =
        Delay (generate_term_with_origin origin env then_branch)
      in
      let else_term =
        Delay (generate_term_with_origin origin env else_branch)
      in
      Force
        (Apply
           (Apply (Apply (force_builtin IfThenElse, cond_term),
              then_term), else_term))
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
          let record_term =
            generate_term_with_origin origin env (TVar record_name)
          in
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
            (* ChurchEncoded: chain is always length 1, use flat access.
               DEF-A-05: don't trust the invariant with [List.hd] — a
               multi-level chain here would silently extract the wrong
               field; fail loudly instead. *)
            (match position_chain with
             | [ position ] ->
                 let rec extract_field n term =
                   if n = 0 then Apply (force_builtin FstPair, term)
                   else extract_field (n - 1) (Apply (force_builtin SndPair, term))
                 in
                 extract_field position record_term
             | _ ->
                 failwith
                   (Printf.sprintf
                      "codegen_textual: Church-encoded field access expects a \
                       single-level position chain, got %d levels for field '%s'"
                      (List.length position_chain)
                      field))
      | None ->
          failwith (Printf.sprintf
            "Cannot resolve field '%s' — \
             check LINKAGE SECTION declaration" field))
  | TConstr (tag, fields) ->
      Constr
        (tag, List.map (generate_term_with_origin origin env) fields)
  | TCase (scrutinee, branches) ->
      Case
        ( generate_term_with_origin origin env scrutinee,
          List.map (generate_term_with_origin origin env) branches )
  | THalt t ->
      (* Halt just returns the value *)
      generate_term_with_origin origin env t
  | TError _msg ->
      (* Errors use the Error builtin *)
      Error

let generate_term env term = generate_term_with_origin None env term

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
  let validator_params =
    List.map (fun param -> (param, fresh_cps_name param)) params
  in
  let init_env =
    List.fold_left
      (fun env (param, name) -> Env.bind_var param name env)
      Env.empty validator_params
  in
  let body_term = generate_term init_env body in
  (* Wrap body in lambdas for each parameter *)
  let validator_term =
    List.fold_right
      (fun (_, name) nested -> Lambda (name, nested))
      validator_params body_term
  in
  { version; term = validator_term }

let generate_validator_program_with_field_info field_info params body =
  let version = plutus_v3_uplc_version in
  (* Plutus V3 validators use UPLC version 1.1.0. *)
  let validator_params =
    List.map (fun param -> (param, fresh_cps_name param)) params
  in
  let init_env =
    List.fold_left
      (fun env (param, name) -> Env.bind_var param name env)
      (Env.with_field_info field_info Env.empty)
      validator_params
  in
  (* Generate the body with proper environment *)
  let body_term = generate_term init_env body in
  (* Wrap body in lambdas for each parameter *)
  let validator_term =
    List.fold_right
      (fun (_, name) nested -> Lambda (name, nested))
      validator_params body_term
  in
  { version; term = validator_term }
