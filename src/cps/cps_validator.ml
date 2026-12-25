(** CPS well-formedness check.

    Runs after CPS transform + optimize, before UPLC codegen. Catches
    a class of bugs that today only show up after UPLC generation:
    unbound TVar references (free variables), unbound TContApp
    continuation references, and any leftover desugared primops.

    The motivation is diagnostic quality. The downstream
    [Structural_validator.find_free_variables] already catches the
    same free-variable class against UPLC output, but by that point
    the CABOL identifier and statement context are gone — the user
    sees only a generated UPLC name like [case_scrut1_0] with no
    pointer back to the CABOL source. Running the check at CPS time
    means the error message can name the original CABOL identifier
    and gets us closer to a useful source location. *)

open Cps_ast

(* String sets for tracking bindings without quadratic List.exists. *)
module S = Set.Make (String)

(** Free variables retain the nearest enclosing source location. *)
type issue =
  | FreeVar of var * Cabol_common.Ast.loc option
  | FreeCont of cont
  | FfiTarget of primop

type result = { errors : issue list }

(** Free continuations: names of [TContApp k _] / [TPrimApp _ _ k]
    references that aren't bound by a [TLetCont]. Invoked by
    [validate_program]; any free cont is a compiler bug. *)
let rec free_conts bound = function
  | TLocated (_, term) -> free_conts bound term
  | TValue _ | TVar _ | TError _ -> S.empty
  | TLet (_, e1, e2) -> S.union (free_conts bound e1) (free_conts bound e2)
  | TLetCont (k, _, body, rest) ->
      (* R2 Shared: [TLetCont] scope is nonrecursive — the continuation
         name binds only in [rest]; its definition [body] still sees
         the OUTER binding of [k] (matching [optimize.ml]'s
         [count_contapp_uses] and codegen). Validating [body] under
         the post-binding set masked a free self-reference. *)
      let inner = S.add k bound in
      S.union (free_conts bound body) (free_conts inner rest)
  | TApp (f, args) ->
      List.fold_left
        (fun acc t -> S.union acc (free_conts bound t))
        (free_conts bound f) args
  | TContApp (k, args) ->
      let here = if S.mem k bound then S.empty else S.singleton k in
      List.fold_left
        (fun acc t -> S.union acc (free_conts bound t))
        here args
  | TPrimApp (_, args, k) ->
      let here = if S.mem k bound then S.empty else S.singleton k in
      List.fold_left
        (fun acc t -> S.union acc (free_conts bound t))
        here args
  | TIf (c, t, e) ->
      S.union (free_conts bound c)
        (S.union (free_conts bound t) (free_conts bound e))
  | TSelect (e, _) -> free_conts bound e
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc t -> S.union acc (free_conts bound t))
        S.empty fields
  | TCase (s, branches) ->
      List.fold_left
        (fun acc t -> S.union acc (free_conts bound t))
        (free_conts bound s) branches
  | THalt t -> free_conts bound t

(** Free variables with the nearest enclosing source location of
    their first occurrence (walk order). The location argument is
    the nearest [TLocated] span above the current node — a [TLocated]
    child overrides it for its own subtree only, so sibling terms
    never inherit each other's spans. First occurrence wins, so the
    report is deterministic. Empty-filename spans (generated terms
    wrapped in dummy locations) are dropped to [None].
    Lambda-builtin aware: the CPS encoding represents UPLC lambdas as
    [TApp (TValue (VBuiltin "lambda"), [TVar param; body])], and the
    parameter is treated as a BINDER, never a use. *)
module M = Map.Make (String)

let rec free_var_locs bound acc enclosing = function
  | TLocated (loc, term) -> free_var_locs bound acc (Some loc) term
  | TValue _ -> acc
  | TVar x -> (
      if S.mem x bound then acc
      else
        match M.find_opt x acc with
        | Some _ -> acc
        | None ->
            let here = match enclosing with
              | Some (loc : Cabol_common.Ast.loc) when loc.filename <> "" -> Some loc
              | _ -> None in
            M.add x here acc)
  | TLet (x, e1, e2) ->
      let acc = free_var_locs bound acc enclosing e1 in
      free_var_locs (S.add x bound) acc enclosing e2
  | TLetCont (_, params, body, rest) ->
      let inner = List.fold_left (fun s p -> S.add p s) bound params in
      let acc = free_var_locs inner acc enclosing body in
      free_var_locs bound acc enclosing rest
  | TApp (TValue (VBuiltin "lambda"), [TVar param; body]) ->
      free_var_locs (S.add param bound) acc enclosing body
  | TApp (f, args) ->
      let acc = free_var_locs bound acc enclosing f in
      List.fold_left
        (fun acc t -> free_var_locs bound acc enclosing t)
        acc args
  | TContApp (_, args) ->
      List.fold_left
        (fun acc t -> free_var_locs bound acc enclosing t)
        acc args
  | TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc t -> free_var_locs bound acc enclosing t)
        acc args
  | TIf (c, t, e) ->
      let acc = free_var_locs bound acc enclosing c in
      let acc = free_var_locs bound acc enclosing t in
      free_var_locs bound acc enclosing e
  | TSelect (e, _) -> free_var_locs bound acc enclosing e
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc t -> free_var_locs bound acc enclosing t)
        acc fields
  | TCase (s, branches) ->
      let acc = free_var_locs bound acc enclosing s in
      List.fold_left
        (fun acc t -> free_var_locs bound acc enclosing t)
        acc branches
  | THalt t -> free_var_locs bound acc enclosing t
  | TError _ -> acc

(** Top-level entry point. Treats [prog.params] as bound at the
    program boundary; everything else must be introduced by a
    binder inside the body. Both free VARIABLES and free
    CONTINUATIONS are reported; each free variable carries the
    nearest source span of its first occurrence ([None] when the
    lowered term kept none). *)

let ffi_primop_name = function
  | PFfiOpen -> "ffiOpen"
  | PFfiSym -> "ffiSym"
  | PFfiCall -> "ffiCall"
  | PFfiAlloc -> "ffiAlloc"
  | PFfiFree -> "ffiFree"
  | PFfiRead -> "ffiRead"
  | PFfiWrite -> "ffiWrite"
  | PFfiLoad32 -> "ffiLoad32"
  | PFfiStore32 -> "ffiStore32"
  | PFfiLoadI8 -> "ffiLoadI8"
  | PFfiStore8 -> "ffiStore8"
  | PFfiLoadU8 -> "ffiLoadU8"
  | PFfiLoad16 -> "ffiLoad16"
  | PFfiStore16 -> "ffiStore16"
  | PFfiLoad64 -> "ffiLoad64"
  | PFfiStore64 -> "ffiStore64"
  | PF32Add -> "f32Add"
  | PF32Sub -> "f32Sub"
  | PF32Mul -> "f32Mul"
  | PF32Div -> "f32Div"
  | PF32Lt -> "f32Lt"
  | PF64Add -> "f64Add"
  | PF64Sub -> "f64Sub"
  | PF64Mul -> "f64Mul"
  | PF64Div -> "f64Div"
  | PF64Lt -> "f64Lt"
  | PMemLoadI8 -> "memLoadI8"
  | PMemLoadU8 -> "memLoadU8"
  | PMemLoadI16 -> "memLoadI16"
  | PMemLoadU16 -> "memLoadU16"
  | PMemLoadI32 -> "memLoadI32"
  | PMemLoadU32 -> "memLoadU32"
  | PMemLoadI64 -> "memLoadI64"
  | PMemStore8 -> "memStore8"
  | PMemStore16 -> "memStore16"
  | PMemStore32 -> "memStore32"
  | PMemStore64 -> "memStore64"
  | PMemCopy -> "memCopy"
  | PMemMove -> "memMove"
  | PMemSet -> "memSet"
  | PMemCmp -> "memCmp"
  | PMemInit -> "memInit"
  | PI32Add -> "i32Add"
  | PI32Sub -> "i32Sub"
  | PI32Mul -> "i32Mul"
  | PI32DivS -> "i32DivS"
  | PI32DivU -> "i32DivU"
  | PI32RemS -> "i32RemS"
  | PI32RemU -> "i32RemU"
  | PI32And -> "i32And"
  | PI32Or -> "i32Or"
  | PI32Xor -> "i32Xor"
  | PI32Shl -> "i32Shl"
  | PI32ShrU -> "i32ShrU"
  | PI32Sar -> "i32Sar"
  | PFixedMul16 -> "fixedMul16"
  | PFixedDiv16 -> "fixedDiv16"
  | _ -> "<non-ffi primop>"

let is_ext_primop = function
  | PFfiStore8 | PFfiLoadU8 | PFfiLoad16 | PFfiStore16 | PFfiLoad64
  | PFfiStore64 | PF32Add | PF32Sub | PF32Mul | PF32Div | PF32Lt | PF64Add
  | PF64Sub | PF64Mul | PF64Div | PF64Lt ->
      true
  | _ -> false

let is_v2_primop = Cps_ast.is_uplcrane_v2_primop

let find_ffi_violations ?(allow_uplcrane_v2 = false) ~allow_uplcrane_ffi
    ~allow_uplcrane_ext term =
  let rec walk acc = function
    | TLocated (_, t) -> walk acc t
    | TPrimApp (op, args, _k) ->
        let acc =
          if is_ffi_primop op then
            let disallowed =
              (is_v2_primop op && not allow_uplcrane_v2)
              || (is_ext_primop op && not allow_uplcrane_ext)
              || ((not (is_ext_primop op) && not (is_v2_primop op))
                  && not allow_uplcrane_ffi)
            in
            if disallowed then FfiTarget op :: acc else acc
          else acc
        in
        List.fold_left walk acc args
    | TLet (_, e1, e2) -> walk (walk acc e1) e2
    | TLetCont (_, _, body, rest) -> walk (walk acc body) rest
    | TApp (f, args) -> List.fold_left walk (walk acc f) args
    | TContApp (_, args) -> List.fold_left walk acc args
    | TIf (c, t, e) -> walk (walk (walk acc c) t) e
    | TSelect (t, _) -> walk acc t
    | TConstr (_, fields) -> List.fold_left walk acc fields
    | TCase (s, branches) -> List.fold_left walk (walk acc s) branches
    | THalt t -> walk acc t
    | TValue _ | TVar _ | TError _ -> acc
  in
  List.rev (walk [] term)

let validate_program_gated ?(allow_uplcrane_v2 = false) ~allow_uplcrane_ffi
      ~allow_uplcrane_ext (prog : program) =
  let bound = List.fold_left (fun s p -> S.add p s) S.empty prog.params in
  let locs = free_var_locs bound M.empty None prog.body in
  let var_errors =
    List.map (fun (v, l) -> FreeVar (v, l)) (M.bindings locs)
  in
  let fcs = free_conts S.empty prog.body in
  let cont_errors = List.map (fun k -> FreeCont k) (S.elements fcs) in
  let ffi_errors =
    find_ffi_violations ~allow_uplcrane_v2 ~allow_uplcrane_ffi
      ~allow_uplcrane_ext prog.body
  in
  { errors = var_errors @ cont_errors @ ffi_errors }

let validate_program prog =
  validate_program_gated ~allow_uplcrane_ffi:false ~allow_uplcrane_ext:false
    prog

(* A primitive result needs a bound continuation, even for the identity
   continuation. Code generation treats any free continuation as a bug. *)

(** Render an [issue] for diagnostic output. A located free variable
    is a user program error under the lane-69 exact-spelling rule
    (controller decision 2026-11-17, rule 3): the read names no
    declaration, loop counter or binder that reaches it. An
    unlocated one keeps the historical compiler-bug text. Lane 69
    r21: the backend gates this user-facing text to CABOL
    source-level reads ([Compile.cps_wf_diagnostics]); other
    languages and internal free variables keep the compiler-bug
    class there. *)
let string_of_issue = function
  | FreeVar (v, None) ->
      Printf.sprintf "Free variable in CPS (compiler bug): %s" v
  | FreeVar (v, Some _) ->
      Printf.sprintf "%s is read where no declaration or loop counter reaches it"
        v
  | FreeCont k ->
      Printf.sprintf "Free continuation in CPS (compiler bug): %s" k
  | FfiTarget op ->
      Printf.sprintf
        "FFI-E4001 (BE-FFI-TARGET): foreign primitive %s requires target \
         uplcrane-v1 / uplcrane-v1-ext"
        (ffi_primop_name op)
