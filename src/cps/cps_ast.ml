(** CPS (Continuation-Passing Style) AST for CABOL

    This module defines a simplified AST suitable for compilation to UPLC. All
    control flow is made explicit through continuations. *)

type var = string
(** Variable names in CPS form *)

type cont = string
(** Continuation identifiers *)

(** How a value is encoded at runtime.
    - [ChurchEncoded]: nested Church-pair encoding (FstPair/SndPair on lambdas)
      — used for WORKING-STORAGE records constructed by the compiler.
    - [PlutusData]: Plutus Data encoding (UnConstrData/SndPair/HeadList/TailList)
      — used for LINKAGE SECTION parameters passed from the Plutus ledger. *)
type value_encoding = ChurchEncoded | PlutusData

(** Primitive values *)
type value =
  | VInt of int (* Integer literal *)
  | VString of string (* String literal *)
  | VByteString of bytes (* Raw byte string literal *)
  | VBool of bool (* Boolean literal *)
  | VUnit (* Unit value *)
  | VBuiltin of string (* Built-in function name *)

(** Primitive operations *)
type primop =
  (* Arithmetic *)
  | PAdd
  | PSub
  | PMul
  | PDiv
  (* Comparison — PGt/PGte/PNeq are desugared during CPS transform *)
  | PEq
  | PLt
  | PLte
  (* String operations *)
  | PConcat
  | PLength
  (* List operations *)
  | PListContains
  | PListLength
  | PListNth
  | PHeadList
  | PTailList
  (* Cryptographic operations *)
  | PSha256
  | PSha3_256
  | PBlake2b_256
  | PVerifyEd25519Signature
  (* ByteString operations *)
  | PAppendByteString
  | PSliceByteString
  | PLengthOfByteString
  | PEqualsByteString
  | PLessThanByteString
  (* Data destructuring — used for V3 ScriptContext access *)
  | PUnConstrData    (* Data -> Pair Integer (List Data) *)
  | PFstPair         (* Pair a b -> a *)
  | PSndPair         (* Pair a b -> b *)
  | PNullList        (* List a -> Bool *)
  | PUnIData         (* Data -> Integer *)
  | PUnBData         (* Data -> ByteString *)
  | PConstrData      (* Integer -> List Data -> Data *)
  | PListData        (* List Data -> Data *)
  | PUnListData      (* Data -> List Data *)
  | PUnMapData       (* Data -> List (Pair Data Data) *)
  | PIData           (* Integer -> Data *)
  | PBData           (* ByteString -> Data *)
  | PMapData         (* List (Pair Data Data) -> Data *)
  | PMkPairData      (* Data -> Data -> Pair Data Data *)
  | PEqualsData      (* Data -> Data -> Bool *)
  (* List construction *)
  | PMkNilData       (* Unit -> List Data *)
  | PMkCons          (* a -> List a -> List a *)
  (* Error *)
  | PError
  (* Debug/Trace *)
  | PTrace

(** CPS terms *)
type term =
  | TValue of value (* A simple value *)
  | TVar of var (* Variable reference *)
  | TLet of var * term * term (* Let binding: let var = term1 in term2 *)
  | TLetCont of cont * var list * term * term
    (* Continuation binding: letcont k(vars) = term1 in term2 *)
  | TApp of term * term list (* Function application *)
  | TContApp of cont * term list (* Continuation application *)
  | TPrimApp of primop * term list * cont
    (* Primitive operation with continuation *)
  | TIf of term * term * term (* Conditional: if test then term1 else term2 *)
  | TRecord of (string * term) list (* Record construction *)
  | TSelect of term * string (* Record field selection *)
  | TCase of term * (pattern * term) list * term option
    (* Pattern matching with optional default *)
  | THalt of term (* Terminate with a value *)
  | TError of string
(* Error with message *)

and pattern =
  | PVar of var (* Variable pattern *)
  | PValue of value (* Literal pattern *)
  | PRecord of (string * pattern) list (* Record pattern *)
  | PWildcard
(* Wildcard pattern *)

type program = {
  name : string; (* Contract name *)
  params : var list; (* Parameters (datum, redeemer, context) *)
  body : term; (* Main body *)
  var_encodings : (var * value_encoding) list;
    (** Encoding for each variable: LINKAGE params → PlutusData,
        WORKING-STORAGE records → ChurchEncoded. Used by codegen
        to select the correct field-access pattern. *)
}
(** Top-level CPS program *)

(** Smart constructors *)
let mk_value v = TValue v

let mk_var x = TVar x
let mk_let x e1 e2 = TLet (x, e1, e2)
let mk_app f args = TApp (f, args)
let mk_if test t f = TIf (test, t, f)
let mk_halt v = THalt v
let mk_error msg = TError msg

(** Generate fresh variable names *)
let fresh_var_counter = ref 0

(** Common variable name sequence *)
let var_names =
  [|
    "x";
    "y";
    "z";
    "a";
    "b";
    "c";
    "d";
    "e";
    "f";
    "g";
    "h";
    "m";
    "n";
    "p";
    "q";
    "r";
    "s";
    "t";
    "u";
    "v";
    "w";
  |]

(** Loop variable names *)
let loop_var_names = [| "i"; "j"; "k" |]

let loop_counter = ref 0

let fresh_var hint =
  (* Special cases that should keep their names *)
  match hint with
  | "datum" | "redeemer" | "scriptContext" -> hint
  | "loop" ->
      (* Special handling for loop variables *)
      let n = !loop_counter in
      incr loop_counter;
      if n < Array.length loop_var_names then loop_var_names.(n)
      else Printf.sprintf "loop_%d" (n - Array.length loop_var_names)
  | _ ->
      let n = !fresh_var_counter in
      incr fresh_var_counter;
      let num_vars = Array.length var_names in
      let base_idx = n mod num_vars in
      let cycle = n / num_vars in
      let base_name =
        (* If hint is already a single letter, try to use it *)
        if String.length hint = 1 && hint.[0] >= 'a' && hint.[0] <= 'z' then
          hint
        else var_names.(base_idx)
      in
      if cycle = 0 then base_name else Printf.sprintf "%s_%d" base_name cycle

let reset_fresh_vars () =
  fresh_var_counter := 0;
  loop_counter := 0

(** Generate fresh continuation names *)
let fresh_cont_counter = ref 0

let fresh_cont hint =
  let n = !fresh_cont_counter in
  incr fresh_cont_counter;
  if n = 0 then "k" ^ hint (* First continuation: karith, kcmp, etc. *)
  else Printf.sprintf "k%s_%d" hint n

let reset_fresh_conts () = fresh_cont_counter := 0

(** Check if a term is a value (doesn't need evaluation) *)
let rec is_value = function
  | TValue _ -> true
  | TVar _ -> true
  | TRecord fields -> List.for_all (fun (_, t) -> is_value t) fields
  | _ -> false

(** Free variables in a term *)
let rec free_vars = function
  | TValue _ -> []
  | TVar x -> [ x ]
  | TLet (x, e1, e2) -> free_vars e1 @ List.filter (( <> ) x) (free_vars e2)
  | TLetCont (_, params, e1, e2) ->
      let fv1 = List.filter (fun v -> not (List.mem v params)) (free_vars e1) in
      fv1 @ free_vars e2
  | TApp (f, args) ->
      (* Recognize lambda builtin pattern: TApp(VBuiltin "lambda", [TVar param; body]).
         TVar param is a binder — param is bound in body, not free. *)
      (match (f, args) with
       | TValue (VBuiltin "lambda"), [TVar param; body] ->
           List.filter (( <> ) param) (free_vars body)
       | _ -> free_vars f @ List.concat_map free_vars args)
  | TContApp (_, args) -> List.concat_map free_vars args
  | TPrimApp (_, args, _) -> List.concat_map free_vars args
  | TIf (test, t, f) -> free_vars test @ free_vars t @ free_vars f
  | TRecord fields -> List.concat_map (fun (_, t) -> free_vars t) fields
  | TSelect (e, _) -> free_vars e
  | TCase (e, cases, default) ->
      let case_fvs =
        List.concat_map
          (fun (p, t) ->
            let bound = bound_vars_pattern p in
            List.filter (fun v -> not (List.mem v bound)) (free_vars t))
          cases
      in
      let default_fvs =
        match default with Some t -> free_vars t | None -> []
      in
      free_vars e @ case_fvs @ default_fvs
  | THalt e -> free_vars e
  | TError _ -> []

and bound_vars_pattern = function
  | PVar x -> [ x ]
  | PValue _ -> []
  | PRecord fields ->
      List.concat_map (fun (_, p) -> bound_vars_pattern p) fields
  | PWildcard -> []

(** Substitute a term for a variable *)
let rec subst x s = function
  | TValue v -> TValue v
  | TVar y -> if x = y then s else TVar y
  | TLet (y, e1, e2) ->
      let e1' = subst x s e1 in
      if x = y then TLet (y, e1', e2) else TLet (y, e1', subst x s e2)
  | TLetCont (k, params, e1, e2) ->
      let e1' = if List.mem x params then e1 else subst x s e1 in
      TLetCont (k, params, e1', subst x s e2)
  | TApp (f, args) ->
      (* Recognize lambda builtin pattern: TApp(VBuiltin "lambda", [TVar param; body]).
         TVar param is a binder — don't substitute it, respect shadowing. *)
      (match (f, args) with
       | TValue (VBuiltin "lambda"), [TVar param; body] ->
           if x = param then TApp (f, args)
           else TApp (f, [TVar param; subst x s body])
       | _ -> TApp (subst x s f, List.map (subst x s) args))
  | TContApp (k, args) -> TContApp (k, List.map (subst x s) args)
  | TPrimApp (op, args, k) -> TPrimApp (op, List.map (subst x s) args, k)
  | TIf (test, t, f) -> TIf (subst x s test, subst x s t, subst x s f)
  | TRecord fields -> TRecord (List.map (fun (l, t) -> (l, subst x s t)) fields)
  | TSelect (e, l) -> TSelect (subst x s e, l)
  | TCase (e, cases, default) ->
      let cases' =
        List.map
          (fun (p, t) ->
            let bound = bound_vars_pattern p in
            if List.mem x bound then (p, t) else (p, subst x s t))
          cases
      in
      let default' = Option.map (subst x s) default in
      TCase (subst x s e, cases', default')
  | THalt e -> THalt (subst x s e)
  | TError msg -> TError msg
