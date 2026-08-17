(** In-tree UPLC reference evaluator — BE-009 (programme residual).

    Fragment for C00 and residual integer comparisons used by PasCard
    [PEq]/[If] lowerings:

    - Constants, lam/apply, Error
    - Saturated [equalsInteger] / [lessThanInteger] / [lessThanEqualsInteger]
    - Saturated [ifThenElse]
    - Other builtins, Delay/Force → [Unsupported]

    Uncosted; step-bounded; not a full Plutus conformance oracle. See
    [lode/language-family/m1/BE-009-CONF.md]. *)

open Cabol_uplc

(* -------------------------------------------------------------------------- *)
(* Values / report                                                            *)
(* -------------------------------------------------------------------------- *)

type env = {
  named : (string * Uplc_ast.unique * value) list;
  stack : value list;
}

and value =
  | VConst of Uplc_ast.constant
  | VClosure of env * Uplc_ast.name * Uplc_ast.term
  | VBuiltin of Uplc_ast.default_fun * value list
      (** Partially applied builtin (args collected left-to-right). *)
  | VDelay of env * Uplc_ast.term
      (** Suspended [Delay] body (forced by [Force]). *)

type t =
  | Success of value
  | Failure of string
  | Unsupported of string

let empty_env : env = { named = []; stack = [] }

let max_steps = 50_000

(* -------------------------------------------------------------------------- *)
(* Environment                                                                *)
(* -------------------------------------------------------------------------- *)

let extend (env : env) (name : Uplc_ast.name) (v : value) : env =
  match name with
  | Uplc_ast.Name (s, u) ->
      { named = (s, u, v) :: env.named; stack = v :: env.stack }
  | Uplc_ast.DeBruijn _ -> { env with stack = v :: env.stack }

let lookup (env : env) (name : Uplc_ast.name) : (value, string) result =
  match name with
  | Uplc_ast.Name (s, u) -> (
      match
        List.find_map
          (fun (s', u', v) -> if s = s' && u = u' then Some v else None)
          env.named
      with
      | Some v -> Ok v
      | None ->
          Error (Printf.sprintf "unbound name %s#%d" s u))
  | Uplc_ast.DeBruijn i -> (
      match List.nth_opt env.stack i with
      | Some v -> Ok v
      | None -> Error (Printf.sprintf "unbound de Bruijn index %d" i))

(* -------------------------------------------------------------------------- *)
(* Builtin arities + application                                              *)
(* -------------------------------------------------------------------------- *)

let builtin_arity = function
  | Uplc_ast.EqualsInteger | Uplc_ast.LessThanInteger
  | Uplc_ast.LessThanEqualsInteger | Uplc_ast.AddInteger
  | Uplc_ast.SubtractInteger | Uplc_ast.MultiplyInteger | Uplc_ast.MkCons
  | Uplc_ast.EqualsByteString | Uplc_ast.EqualsData ->
      2
  | Uplc_ast.IfThenElse -> 3
  (* DEF-027: chooseList xs a b — empty → a, non-empty → b (Plutus order). *)
  | Uplc_ast.ChooseList -> 3
  | Uplc_ast.Sha2_256 -> 1
  | Uplc_ast.HeadList | Uplc_ast.TailList | Uplc_ast.NullList
  | Uplc_ast.IData | Uplc_ast.UnIData | Uplc_ast.MkNilData
  | Uplc_ast.UnConstrData | Uplc_ast.FstPair | Uplc_ast.SndPair
  | Uplc_ast.UnListData | Uplc_ast.ListData | Uplc_ast.UnMapData
  | Uplc_ast.MapData | Uplc_ast.BData | Uplc_ast.UnBData ->
      1
  | Uplc_ast.ConstrData -> 2
      (* Integer tag → List Data → Constr Data (W15 table-row residual) *)
  | _ -> -1
      (* unknown / unsupported for saturated reduction *)

let as_integer = function
  | VConst (Uplc_ast.Integer z) -> Some z
  | _ -> None

let as_bool = function
  | VConst (Uplc_ast.Bool b) -> Some b
  | _ -> None

let as_const_list = function
  | VConst (Uplc_ast.List (ty, xs)) -> Some (ty, xs)
  | _ -> None

type step_err =
  | Step_fail of string
  | Step_unsup of string

let reduce_builtin (b : Uplc_ast.default_fun) (args : value list) :
    (value, step_err) result =
  match (b, args) with
  | Uplc_ast.EqualsInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Bool (Z.equal x y)))
      | _ -> Error (Step_fail "equalsInteger: non-integer args"))
  | Uplc_ast.LessThanInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Bool (Z.lt x y)))
      | _ -> Error (Step_fail "lessThanInteger: non-integer args"))
  | Uplc_ast.LessThanEqualsInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Bool (Z.leq x y)))
      | _ -> Error (Step_fail "lessThanEqualsInteger: non-integer args"))
  | Uplc_ast.AddInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Integer (Z.add x y)))
      | _ -> Error (Step_fail "addInteger: non-integer args"))
  | Uplc_ast.SubtractInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Integer (Z.sub x y)))
      | _ -> Error (Step_fail "subtractInteger: non-integer args"))
  | Uplc_ast.MultiplyInteger, [ a; c ] -> (
      match (as_integer a, as_integer c) with
      | Some x, Some y -> Ok (VConst (Uplc_ast.Integer (Z.mul x y)))
      | _ -> Error (Step_fail "multiplyInteger: non-integer args"))
  | Uplc_ast.IfThenElse, [ cond; th; el ] -> (
      match as_bool cond with
      | Some true -> Ok th
      | Some false -> Ok el
      | None -> Error (Step_fail "ifThenElse: non-bool condition"))
  (* DEF-027: deterministic list branch selection (empty vs non-empty). *)
  | Uplc_ast.ChooseList, [ xs; if_nil; if_cons ] -> (
      match as_const_list xs with
      | Some (_, []) -> Ok if_nil
      | Some (_, _) -> Ok if_cons
      | None -> Error (Step_fail "chooseList: non-list arg"))
  | Uplc_ast.NullList, [ xs ] -> (
      match as_const_list xs with
      | Some (_, []) -> Ok (VConst (Uplc_ast.Bool true))
      | Some (_, _) -> Ok (VConst (Uplc_ast.Bool false))
      | None -> Error (Step_fail "nullList: non-list arg"))
  | Uplc_ast.HeadList, [ xs ] -> (
      match as_const_list xs with
      | Some (_, []) -> Error (Step_fail "headList: empty list")
      | Some (_, h :: _) -> Ok (VConst h)
      | None -> Error (Step_fail "headList: non-list arg"))
  | Uplc_ast.TailList, [ xs ] -> (
      match as_const_list xs with
      | Some (_, []) -> Error (Step_fail "tailList: empty list")
      | Some (ty, _ :: t) -> Ok (VConst (Uplc_ast.List (ty, t)))
      | None -> Error (Step_fail "tailList: non-list arg"))
  | Uplc_ast.MkCons, [ h; t ] -> (
      match (h, as_const_list t) with
      | VConst hc, Some (ty, xs) ->
          Ok (VConst (Uplc_ast.List (ty, hc :: xs)))
      | _ -> Error (Step_fail "mkCons: head not const or tail not list"))
  | Uplc_ast.MkNilData, [ VConst Uplc_ast.Unit ] ->
      Ok (VConst (Uplc_ast.List (Uplc_ast.TyData, [])))
  | Uplc_ast.MkNilData, _ -> Error (Step_fail "mkNilData: expected unit")
  | Uplc_ast.IData, [ VConst (Uplc_ast.Integer z) ] ->
      Ok (VConst (Uplc_ast.Data (Uplc_ast.I z)))
  | Uplc_ast.IData, _ -> Error (Step_fail "iData: expected integer")
  | Uplc_ast.UnIData, [ VConst (Uplc_ast.Data (Uplc_ast.I z)) ] ->
      Ok (VConst (Uplc_ast.Integer z))
  | Uplc_ast.UnIData, _ -> Error (Step_fail "unIData: expected I Data")
  (* DEF-008: BData/UnBData so multicol B-key row residuals are CEK-observable. *)
  | Uplc_ast.BData, [ VConst (Uplc_ast.ByteString bs) ] ->
      Ok (VConst (Uplc_ast.Data (Uplc_ast.B bs)))
  (* W6-001/003: byte and Data equality for SC address/signer residual walks. *)
  (* W10-D004: the hashlock residuals need a real digest here, or every FC06
     program evaluates to Unsupported and its semantics cannot be observed.
     Delegates to Cabol_common.Sha256, which wraps digestif; no hand-rolled
     cryptography. *)
  | Uplc_ast.Sha2_256, [ a ] -> (
      match a with
      | VConst (Uplc_ast.ByteString x) ->
          let hex = Cabol_common.Sha256.hex_bytes x in
          let digest = Bytes.create (String.length hex / 2) in
          String.iteri
            (fun index _ ->
              if index mod 2 = 0 then
                Bytes.set digest (index / 2)
                  (Char.chr (int_of_string ("0x" ^ String.sub hex index 2))))
            hex;
          Ok (VConst (Uplc_ast.ByteString digest))
      | _ -> Error (Step_unsup "sha2_256 expects a byte string"))
  | Uplc_ast.EqualsByteString, [ a; c ] -> (
      match (a, c) with
      | VConst (Uplc_ast.ByteString x), VConst (Uplc_ast.ByteString y) ->
          Ok (VConst (Uplc_ast.Bool (Bytes.equal x y)))
      | _ -> Error (Step_fail "equalsByteString: non-bytestring args"))
  | Uplc_ast.EqualsData, [ a; c ] -> (
      match (a, c) with
      | VConst (Uplc_ast.Data x), VConst (Uplc_ast.Data y) ->
          Ok (VConst (Uplc_ast.Bool (x = y)))
      | _ -> Error (Step_fail "equalsData: non-Data args"))
  | Uplc_ast.BData, _ -> Error (Step_fail "bData: expected bytestring")
  | Uplc_ast.UnBData, [ VConst (Uplc_ast.Data (Uplc_ast.B bs)) ] ->
      Ok (VConst (Uplc_ast.ByteString bs))
  | Uplc_ast.UnBData, _ -> Error (Step_fail "unBData: expected B Data")  (* Tier-12: UnListData unwraps DataList into a walkable List Data (outputs
     residual / A1 FOR EACH). ListData is the inverse for residual builders. *)
  | Uplc_ast.UnListData, [ VConst (Uplc_ast.Data (Uplc_ast.DataList ds)) ] ->
      let consts = List.map (fun d -> Uplc_ast.Data d) ds in
      Ok (VConst (Uplc_ast.List (Uplc_ast.TyData, consts)))
  | Uplc_ast.UnListData, _ ->
      Error (Step_fail "unListData: expected Data (DataList _)")
  | Uplc_ast.ListData, [ VConst (Uplc_ast.List (Uplc_ast.TyData, xs)) ] ->
      let rec to_data acc = function
        | [] -> Ok (List.rev acc)
        | Uplc_ast.Data d :: rest -> to_data (d :: acc) rest
        | _ -> Error (Step_fail "listData: list elements not all Data")
      in
      (match to_data [] xs with
      | Error e -> Error e
      | Ok ds -> Ok (VConst (Uplc_ast.Data (Uplc_ast.DataList ds))))
  | Uplc_ast.ListData, _ ->
      Error (Step_fail "listData: expected List Data")
  (* DEF-002: UnMapData / MapData for Plutus-shaped Value residuals. *)
  | Uplc_ast.UnMapData, [ VConst (Uplc_ast.Data (Uplc_ast.Map pairs)) ] ->
      let pair_consts =
        List.map
          (fun (k, v) ->
            Uplc_ast.Pair
              (Uplc_ast.TyData, Uplc_ast.TyData, Uplc_ast.Data k, Uplc_ast.Data v))
          pairs
      in
      Ok
        (VConst
           (Uplc_ast.List
              (Uplc_ast.TyPair (Uplc_ast.TyData, Uplc_ast.TyData), pair_consts)))
  | Uplc_ast.UnMapData, _ ->
      Error (Step_fail "unMapData: expected Data (Map _)")
  | Uplc_ast.MapData, [ VConst (Uplc_ast.List (Uplc_ast.TyPair (TyData, TyData), xs)) ]
    ->
      let rec to_pairs acc = function
        | [] -> Ok (List.rev acc)
        | Uplc_ast.Pair (_, _, Uplc_ast.Data k, Uplc_ast.Data v) :: rest ->
            to_pairs ((k, v) :: acc) rest
        | _ -> Error (Step_fail "mapData: expected list of Data pairs")
      in
      (match to_pairs [] xs with
      | Error e -> Error e
      | Ok pairs -> Ok (VConst (Uplc_ast.Data (Uplc_ast.Map pairs))))
  | Uplc_ast.MapData, _ ->
      Error (Step_fail "mapData: expected List (Pair Data Data)")
  | Uplc_ast.ConstrData, [ tag_v; fields_v ] -> (
      match (as_integer tag_v, as_const_list fields_v) with
      | Some tag, Some (Uplc_ast.TyData, xs) ->
          let rec to_data acc = function
            | [] -> Ok (List.rev acc)
            | Uplc_ast.Data d :: rest -> to_data (d :: acc) rest
            | _ -> Error (Step_fail "constrData: field list not all Data")
          in
          (match to_data [] xs with
          | Error e -> Error e
          | Ok fields ->
              Ok (VConst (Uplc_ast.Data (Uplc_ast.Constr (tag, fields)))))
      | Some _, Some _ ->
          Error (Step_fail "constrData: expected list of Data")
      | _ -> Error (Step_fail "constrData: expected integer tag and list"))
  | Uplc_ast.UnConstrData, [ VConst (Uplc_ast.Data (Uplc_ast.Constr (tag, fields))) ]
    ->
      (* Pair Integer (List Data) as constant Pair *)
      let field_consts =
        List.map (fun d -> Uplc_ast.Data d) fields
      in
      Ok
        (VConst
           (Uplc_ast.Pair
              ( Uplc_ast.TyInteger,
                Uplc_ast.TyList Uplc_ast.TyData,
                Uplc_ast.Integer tag,
                Uplc_ast.List (Uplc_ast.TyData, field_consts) )))
  | Uplc_ast.UnConstrData, _ ->
      Error (Step_fail "unConstrData: expected Constr Data")
  | Uplc_ast.FstPair, [ VConst (Uplc_ast.Pair (_, _, a, _)) ] ->
      Ok (VConst a)
  | Uplc_ast.FstPair, _ -> Error (Step_fail "fstPair: expected pair")
  | Uplc_ast.SndPair, [ VConst (Uplc_ast.Pair (_, _, _, b)) ] ->
      Ok (VConst b)
  | Uplc_ast.SndPair, _ -> Error (Step_fail "sndPair: expected pair")
  | _ ->
      Error
        (Step_unsup
           (Printf.sprintf "Builtin %s (not in BE-009 residual fragment)"
              (Uplc_ast.string_of_builtin b)))

(* -------------------------------------------------------------------------- *)
(* Eval                                                                       *)
(* -------------------------------------------------------------------------- *)

let rec eval (steps : int) (env : env) (term : Uplc_ast.term) :
    (value, step_err) result =
  if steps <= 0 then Error (Step_fail "step budget exhausted")
  else
    let steps = steps - 1 in
    match term with
    | Uplc_ast.Constant c -> Ok (VConst c)
    | Uplc_ast.Lambda (n, body) -> Ok (VClosure (env, n, body))
    | Uplc_ast.Var n -> (
        match lookup env n with
        | Ok v -> Ok v
        | Error msg -> Error (Step_fail msg))
    | Uplc_ast.Builtin b -> Ok (VBuiltin (b, []))
    | Uplc_ast.Apply (f, x) -> (
        match eval steps env f with
        | Error e -> Error e
        | Ok (VClosure (env', n, body)) -> (
            match eval steps env x with
            | Error e -> Error e
            | Ok xv -> eval steps (extend env' n xv) body)
        | Ok (VBuiltin (b, acc)) -> (
            match eval steps env x with
            | Error e -> Error e
            | Ok xv ->
                let acc' = acc @ [ xv ] in
                let ar = builtin_arity b in
                if ar < 0 then
                  Error
                    (Step_unsup
                       (Printf.sprintf
                          "Builtin %s (not in BE-009 residual fragment)"
                          (Uplc_ast.string_of_builtin b)))
                else if List.length acc' < ar then Ok (VBuiltin (b, acc'))
                else if List.length acc' = ar then reduce_builtin b acc'
                else Error (Step_fail "builtin: over-applied"))
        | Ok (VConst _) ->
            Error (Step_fail "applied non-function (constant)")
        | Ok (VDelay _) ->
            Error (Step_fail "applied non-function (delay)"))
    | Uplc_ast.Error -> Error (Step_fail "error term")
    | Uplc_ast.Delay body -> Ok (VDelay (env, body))
    | Uplc_ast.Force t -> (
        match eval steps env t with
        | Error e -> Error e
        | Ok (VDelay (env', body)) -> eval steps env' body
        | Ok (VBuiltin _ as v) ->
            (* Monomorphic residual fragment: Force around a builtin value is
               identity (polymorphic instantiation no-op). *)
            Ok v
        | Ok (VConst _ as v) -> Ok v
        | Ok (VClosure _ as v) -> Ok v)

let of_step = function
  | Ok v -> Success v
  | Error (Step_fail msg) -> Failure msg
  | Error (Step_unsup msg) -> Unsupported msg

let run (program : Uplc_ast.program) : t =
  of_step (eval max_steps empty_env program.term)

let run_applied (program : Uplc_ast.program) (args : Uplc_ast.constant list) :
    t =
  let term =
    List.fold_left
      (fun t c -> Uplc_ast.Apply (t, Uplc_ast.Constant c))
      program.term args
  in
  of_step (eval max_steps empty_env term)

let evaluate_artifacts (arts : Backend_artifacts.t) : t =
  run arts.uplc_program

(** C00-style validator entry: apply one dummy [Unit] argument (ScriptContext
    placeholder). Does not decode real ScriptContext Data. *)
let evaluate_validator (arts : Backend_artifacts.t) : t =
  run_applied arts.uplc_program [ Uplc_ast.Unit ]

(** S1: apply a real Plutus [Data] ScriptContext (or any Data arg) as the
    sole validator argument. Residual FE programs that ignore the arg still
    evaluate; programs that pattern-match Data need BE-009 Data builtins. *)
let evaluate_validator_with_data (arts : Backend_artifacts.t)
    (ctx : Uplc_ast.data) : t =
  run_applied arts.uplc_program [ Uplc_ast.Data ctx ]

let is_unit_success = function
  | Success (VConst Uplc_ast.Unit) -> true
  | _ -> false

let is_failure = function Failure _ -> true | _ -> false

let is_unsupported = function Unsupported _ -> true | _ -> false

let pp_value ppf = function
  | VConst Uplc_ast.Unit -> Format.fprintf ppf "unit"
  | VConst (Uplc_ast.Bool b) -> Format.fprintf ppf "%b" b
  | VConst (Uplc_ast.Integer z) -> Format.fprintf ppf "%s" (Z.to_string z)
  | VConst (Uplc_ast.String s) -> Format.fprintf ppf "%S" s
  | VConst (Uplc_ast.ByteString _) -> Format.fprintf ppf "<bytes>"
  | VConst _ -> Format.fprintf ppf "<const>"
  | VClosure _ -> Format.fprintf ppf "<closure>"
  | VBuiltin (b, args) ->
      Format.fprintf ppf "<builtin %s/%d>"
        (Uplc_ast.string_of_builtin b)
        (List.length args)
  | VDelay _ -> Format.fprintf ppf "<delay>"

let pp_outcome ppf = function
  | Success v -> Format.fprintf ppf "Success(%a)" pp_value v
  | Failure msg -> Format.fprintf ppf "Failure(%S)" msg
  | Unsupported msg -> Format.fprintf ppf "Unsupported(%S)" msg

let string_of_outcome t = Format.asprintf "%a" pp_outcome t
