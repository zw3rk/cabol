(** Generic Array-IR live residual fusion.

    Resolves [Let]/[Reference] nodes and consumes the entire [Require]
    predicate by typed semantic idiom and axis:

    - Input-axis txid/index conjunction → bool-to-int → sum → equals 1
      lowers to {!Cabol_backend.Residual_sc_fragment.minting_authority_input_spent}
    - Asset-axis [tx.mint.policy = script_info.current_policy] used for both
      bool-to-int sum equals 1 and quantity [Mask_where] sum equals 1
      lowers to {!Cabol_backend.Residual_sc_fragment.minting_exactly_one_token}
    - [Boolean_and] composes those fragments

    Available to any well-typed program with the same operations. Not an
    FC04 recognizer: no binding-name list, no filename marker, no mandatory
    extracted record, and every root node must be consumed. *)

module S = Syntax
module T = Typed
module I = Array_ir
module F = Cabol_backend.Residual_sc_fragment
module E = Cabol_backend.Enrolled_sc_fragment
module Cps_builder = Cabol_backend.Cps_builder
module Arts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Backend_input = Cabol_backend.Backend_input
module Backend_config = Cabol_backend.Backend_config

(** Keep the source's stable loop label without reconstructing use locations.
    Fragment declaration facts select a generated binder; substitution carries
    each existing node origin through the alpha-renaming unchanged. *)
let label_source_loop ~stable ~(locs : Backend_input.source_map_locs) program =
  let module C = Cabol_cps.Cps_ast in
  let children = function
    | C.TLocated (_, body) | C.TSelect (body, _) | C.THalt body -> [body]
    | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) -> [value; body]
    | C.TApp (fn, args) -> fn :: args
    | C.TContApp (_, args) | C.TPrimApp (_, args, _) -> args
    | C.TIf (cond, yes, no) -> [cond; yes; no]
    | C.TValue _ | C.TVar _ | C.TError _ -> []
  in
  let rec count name term =
    (match term with
      | C.TVar x | C.TLet (x, _, _) when x = name -> 1
      | C.TLetCont (k, params, _, _) ->
          (if k = name then 1 else 0) + List.length (List.filter ((=) name) params)
      | _ -> 0)
    + List.fold_left (fun n term -> n + count name term) 0 (children term)
  in
  let rec find expected term =
    match term with
    | C.TApp (C.TValue (C.VBuiltin "lambda"), [C.TVar name; body])
      when List.assoc_opt name locs.loc_map = Some expected && count name body >= 2 ->
        Some name
    | _ -> List.find_map (find expected) (children term)
  in
  let rec rename target = function
    | C.TApp (C.TValue (C.VBuiltin "lambda") as fn, [C.TVar name; body])
      when name = target ->
        C.TApp (fn, [C.TVar stable;
          Cabol_cps.Optimize.substitute name (C.TVar stable) body])
    | C.TLocated (loc, body) -> C.TLocated (loc, rename target body)
    | C.TLet (name, value, body) -> C.TLet (name, rename target value, rename target body)
    | C.TLetCont (name, params, value, body) ->
        C.TLetCont (name, params, rename target value, rename target body)
    | C.TApp (fn, args) -> C.TApp (rename target fn, List.map (rename target) args)
    | C.TContApp (name, args) -> C.TContApp (name, List.map (rename target) args)
    | C.TPrimApp (op, args, k) -> C.TPrimApp (op, List.map (rename target) args, k)
    | C.TIf (cond, yes, no) -> C.TIf (rename target cond, rename target yes, rename target no)
    | C.TSelect (body, field) -> C.TSelect (rename target body, field)
    | C.THalt body -> C.THalt (rename target body)
    | (C.TValue _ | C.TVar _ | C.TError _) as term -> term
  in
  if count stable program.C.body <> 0 then program
  else match List.assoc_opt stable locs.loc_map with
    | None -> program
    | Some expected -> match find expected program.body with
      | None -> program
      | Some target -> {program with body = rename target program.body}

(** Private source-aware residual constructors shared with the raw Array_core
    facades. Callers own every supplied span; no source is inferred by name. *)
module Residual_cps = struct
  module Cps_ast = Cabol_cps.Cps_ast

  let span_of_loc (loc : Cabol_common.Ast.loc) : Cps_builder.span =
    { filename = loc.filename; line_start = loc.line_start; line_end = loc.line_end;
      col_start = loc.col_start; col_end = loc.col_end }

let make_fresh_name () =
  let next = ref 0 in
  fun prefix ->
    incr next;
    Printf.sprintf "%s_%d" prefix !next

let build_int_list_data_with ~(fresh_name : string -> string)
    (sp : Cps_builder.span) (xs : int list)
    (k_done : string -> Cps_ast.term) : Cps_ast.term =
  let rec build (xs : int list) (k_done : string -> Cps_ast.term) :
      Cps_ast.term =
    match xs with
    | [] ->
        let k_nil = fresh_name "k_nil" in
        let v = fresh_name "nil" in
        Cps_builder.letcont sp k_nil [ v ] (k_done v)
          (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_nil)
    | x :: rest ->
        let k_idata = fresh_name "k_idata" in
        let k_cons = fresh_name "k_cons" in
        let d = fresh_name "d" in
        build rest (fun tail_var ->
            Cps_builder.letcont sp k_idata [ d ]
              (Cps_builder.letcont sp k_cons [ "l" ] (k_done "l")
                 (Cps_builder.prim sp Cps_ast.PMkCons
                    [ Cps_builder.var sp d; Cps_builder.var sp tail_var ]
                    k_cons))
              (Cps_builder.prim sp Cps_ast.PIData [ Cps_builder.int sp x ]
                 k_idata))
  in
  build xs k_done

let build_flat_int_list_data_with ~(fresh_name : string -> string)
    (sp : Cps_builder.span) (xs : int list)
    (k_done : string -> Cps_ast.term) : Cps_ast.term =
  let rec build (xs : int list) (k_done : string -> Cps_ast.term) :
      Cps_ast.term =
    match xs with
    | [] ->
        let k_nil = fresh_name "k_tnil" in
        let v = fresh_name "tnil" in
        Cps_builder.letcont sp k_nil [ v ] (k_done v)
          (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_nil)
    | x :: rest ->
        let k_idata = fresh_name "k_tidata" in
        let k_cons = fresh_name "k_tcons" in
        let d = fresh_name "td" in
        build rest (fun tail_var ->
            Cps_builder.letcont sp k_idata [ d ]
              (Cps_builder.letcont sp k_cons [ "tl" ] (k_done "tl")
                 (Cps_builder.prim sp Cps_ast.PMkCons
                    [ Cps_builder.var sp d; Cps_builder.var sp tail_var ]
                    k_cons))
              (Cps_builder.prim sp Cps_ast.PIData [ Cps_builder.int sp x ]
                 k_idata))
  in
  build xs k_done

let bulk_sum_list_walk_residual_program ~max_bulk_residual_n ~sp ~threshold_sp ~(name : string) ~(amounts : int list)
    ~(threshold : int) ~(reject_message : string) : Cps_ast.program =
  let n = List.length amounts in
  if n > max_bulk_residual_n then
    invalid_arg
      (Printf.sprintf
         "Array_core.bulk_sum_list_walk_residual_program: N=%d exceeds bound %d"
         n max_bulk_residual_n);
  let fresh_name = make_fresh_name () in
  let halt_ok = Cps_builder.halt sp (Cps_builder.unit sp) in
  let fail = Cps_builder.error sp reject_message in
  (* Residual [PLte threshold sum_var] under identity-cont, then TIf. *)
  let thr_check (sum_var : string) : Cps_ast.term =
    let sp = threshold_sp in
    let k = fresh_name "k_le" in
    let r = fresh_name "r_le" in
    Cps_builder.letcont sp k [ r ]
      (Cps_builder.if_ sp (Cps_builder.var sp r) halt_ok fail)
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp threshold; Cps_builder.var sp sum_var ]
         k)
  in
  (* After [List Data] is bound to [lst_var], unroll N head/tail/unI/add
     steps. Each step peels one IData element, unwraps it to an integer,
     and adds it onto [acc_var]. *)
  let rec walk (lst_var : string) (acc_var : string) (remain : int) :
      Cps_ast.term =
    if remain = 0 then thr_check acc_var
    else
      let k_head = fresh_name "k_h" in
      let k_tail = fresh_name "k_t" in
      let k_uni = fresh_name "k_u" in
      let k_add = fresh_name "k_a" in
      let hd = fresh_name "hd" in
      let tl = fresh_name "tl" in
      let i = fresh_name "i" in
      let acc2 = fresh_name "acc" in
      Cps_builder.letcont sp k_head [ hd ]
        (Cps_builder.letcont sp k_tail [ tl ]
           (Cps_builder.letcont sp k_uni [ i ]
              (Cps_builder.letcont sp k_add [ acc2 ]
                 (walk tl acc2 (remain - 1))
                 (Cps_builder.prim sp Cps_ast.PAdd
                    [ Cps_builder.var sp acc_var; Cps_builder.var sp i ]
                    k_add))
              (Cps_builder.prim sp Cps_ast.PUnIData
                 [ Cps_builder.var sp hd ] k_uni))
           (Cps_builder.prim sp Cps_ast.PTailList
              [ Cps_builder.var sp lst_var ] k_tail))
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp lst_var ] k_head)
  in
  (* Build [List Data] via the shared [build_int_list_data] helper, then walk
     it unrolled. *)
  let body =
    build_int_list_data_with ~fresh_name sp amounts (fun list_var ->
        Cps_builder.let_ sp "acc0" (Cps_builder.int sp 0)
          (walk list_var "acc0" n))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let tagged_sum_list_walk_residual_program ~max_bulk_residual_n ~sp ~projection_sp
    ~filter_sp ~sum_sp ~threshold_sp ~(name : string)
    ~(pairs : (int * int) list) ~(want_tag : int) ~(threshold : int)
    ~(reject_message : string) : Cps_ast.program =
  let n = List.length pairs in
  if n > max_bulk_residual_n then
    invalid_arg
      (Printf.sprintf
         "Array_core.tagged_sum_list_walk_residual_program: N=%d pairs exceeds \
          bound %d"
         n max_bulk_residual_n);
  let fresh_name = make_fresh_name () in
  let halt_ok = Cps_builder.halt threshold_sp (Cps_builder.unit threshold_sp) in
  let fail = Cps_builder.error threshold_sp reject_message in
  (* Residual [PLte threshold sum_var] under identity-cont, then TIf. *)
  let thr_check (sum_var : string) : Cps_ast.term =
    let sp = threshold_sp in
    let k = fresh_name "k_tle" in
    let r = fresh_name "r_tle" in
    Cps_builder.letcont sp k [ r ]
      (Cps_builder.if_ sp (Cps_builder.var sp r) halt_ok fail)
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp threshold; Cps_builder.var sp sum_var ]
         k)
  in
  (* Walk [lst_var] pair-by-pair, [remain] pairs left. Each pair peels two
     list elements (tag, amount): head tag + tail; head amount + tail. The tag
     is compared to [want_tag] with [PEq] under an identity-cont → [keep];
     [TIf keep (PAdd acc amount) acc] selects whether the pair's amount is
     added, then the next pair is walked. *)
  let rec walk (lst_var : string) (acc_var : string) (remain : int) :
      Cps_ast.term =
    if remain = 0 then thr_check acc_var
    else
      let k_htag = fresh_name "k_htag" in
      let k_ttag = fresh_name "k_ttag" in
      let k_hamt = fresh_name "k_hamt" in
      let k_tamt = fresh_name "k_tamt" in
      let k_unitag = fresh_name "k_unitag" in
      let k_uniamt = fresh_name "k_uniamt" in
      let k_keep = fresh_name "k_keep" in
      let k_added = fresh_name "k_added" in
      let hd_tag = fresh_name "hd_tag" in
      let tl_tag = fresh_name "tl_tag" in
      let hd_amt = fresh_name "hd_amt" in
      let tl_amt = fresh_name "tl_amt" in
      let tag = fresh_name "tag" in
      let amt = fresh_name "amt" in
      let keep = fresh_name "keep" in
      let acc2 = fresh_name "tacc" in
      Cps_builder.letcont sp k_htag [ hd_tag ]
        (Cps_builder.letcont sp k_ttag [ tl_tag ]
           (* Peel the amount head from the tag-tail. *)
           (Cps_builder.letcont sp k_hamt [ hd_amt ]
              (Cps_builder.letcont sp k_tamt [ tl_amt ]
                 (* Unwrap the tag Data → integer. *)
                 (Cps_builder.letcont projection_sp k_unitag [ tag ]
                    (* Unwrap the amount Data → integer. *)
                    (Cps_builder.letcont sp k_uniamt [ amt ]
                       (Cps_builder.letcont filter_sp k_keep [ keep ]
                          (* TIf keep ⇒ add amount, drop ⇒ carry acc. *)
                          (Cps_builder.if_ sp (Cps_builder.var sp keep)
                             (* keep: acc + amount, then walk the next pair. *)
                             (Cps_builder.letcont sum_sp k_added [ acc2 ]
                                (walk tl_amt acc2 (remain - 1))
                                (let sp = sum_sp in
                                 Cps_builder.prim sp Cps_ast.PAdd
                                   [ Cps_builder.var sp acc_var;
                                     Cps_builder.var sp amt ]
                                   k_added))
                             (* drop: carry acc unchanged, walk the next pair. *)
                             (walk tl_amt acc_var (remain - 1)))
                          (* Compute the keep bool: PEq want_tag tag. *)
                          (let sp = filter_sp in
                           Cps_builder.prim sp Cps_ast.PEq
                             [ Cps_builder.int sp want_tag;
                               Cps_builder.var sp tag ]
                             k_keep))
                       (* Unwrap the amount Data head → integer. *)
                       (Cps_builder.prim sp Cps_ast.PUnIData
                          [ Cps_builder.var sp hd_amt ] k_uniamt))
                    (* Unwrap the tag Data head → integer. *)
                    (let sp = projection_sp in
                     Cps_builder.prim sp Cps_ast.PUnIData
                       [ Cps_builder.var sp hd_tag ] k_unitag))
                 (* Peel the amount: tail of the tag-tail. *)
                 (Cps_builder.prim sp Cps_ast.PTailList
                    [ Cps_builder.var sp tl_tag ] k_tamt))
              (* Head of the tag-tail is the amount Data. *)
              (Cps_builder.prim sp Cps_ast.PHeadList
                 [ Cps_builder.var sp tl_tag ] k_hamt))
           (* Tail of the current list is the tag-tail (still has the amount). *)
           (Cps_builder.prim sp Cps_ast.PTailList
              [ Cps_builder.var sp lst_var ] k_ttag))
        (* Head of the current list is the tag Data. *)
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp lst_var ] k_htag)
  in
  (* Interleave pairs to [tag0; amt0; tag1; amt1; …] and build the list. *)
  let flat =
    List.concat_map (fun (tg, am) -> [ tg; am ]) pairs
  in
  let body =
    build_flat_int_list_data_with ~fresh_name sp flat (fun list_var ->
        Cps_builder.let_ sum_sp "tacc0" (Cps_builder.int sum_sp 0)
          (walk list_var "tacc0" n))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()
end

type authority_once = {
  tx_id : string;
  index : int;
  span : S.span;
}

type mint_exactly_one = { span : S.span }

type fused =
  | Authority_once of authority_once
  | Mint_exactly_one of mint_exactly_one
  | Both of fused * fused

(** Stage (private; erased by public {!lower_source}):
    - [`Parser] — {!Syntax.parse} failure
    - [`Typing] — minting-array schema or {!Typed.check_program}
    - [`Lowering] — Array-IR lower or idiom fuse *)
type lower_stage = [ `Parser | `Typing | `Lowering ]

type plan = {
  path : string;
  source : string;
  guard_id : string;
  maximum : Z.t option;
  source_checked : T.checked_program;
  array_plan : I.plan;
  fused : fused;
}

(** Successful semantic classification (check + lower + fuse). [plan_of_classify]
    attaches path/source without re-running the pipeline. *)
type classify_ok = {
  source_checked : T.checked_program;
  array_plan : I.plan;
  fused : fused;
}

type staged_result = (plan, T.error * lower_stage) result

(** FL-W2 Surface single-pass guard: [lower_source_staged] must not run while
    the Surface array compile arm is consuming a staged carrier. *)
let surface_compile_array_route = ref false

(** Instrumentation: semantic classify passes (check + lower + fuse). *)
let classify_invocations = ref 0

let reset_classify_invocations () = classify_invocations := 0

let classify_invocation_count () = !classify_invocations

type compiled = {
  plan : plan;
  cps_program : Cabol_cps.Cps_ast.program;
  input : Backend_input.t;
  artifact : Arts.t;
}

let point =
  { S.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 } }

let make_error code span message = Error { T.code; span; message }

let string_of_error (error : T.error) =
  Printf.sprintf "%s %s: %s" error.code (S.string_of_span error.span)
    error.message

let program_span (program : S.program) =
  match program with
  | [] -> point
  | first :: rest ->
      List.fold_left
        (fun (span : S.span) (statement : S.statement S.located) ->
          { S.start_pos = span.start_pos; end_pos = statement.S.span.end_pos })
        first.S.span rest

let full_loc ~path (span : S.span) =
  { Cabol_common.Ast.filename = path;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = span.start_pos.column - 1;
    col_end = span.end_pos.column - 1 }

let site ~path name span : F.site =
  { F.stable_name = name; loc = full_loc ~path span }

(** Environment of resolved [Let] bodies (name → operation). *)
let let_env (plan : I.plan) =
  List.filter_map
    (fun op ->
      match I.node op with
      | I.Let (name, body) -> Some (name, body)
      | _ -> None)
    (I.operations plan)

let rec resolve env (op : I.operation) : I.operation =
  match I.node op with
  | I.Reference name -> (
      match List.assoc_opt name env with
      | Some bound -> resolve env bound
      | None -> op)
  | _ -> op

let integer_one (op : I.operation) =
  match I.node op with
  | I.Constant checked -> (
      match checked.T.form with
      | T.Checked_integer_literal n when Z.equal n Z.one -> true
      | _ -> false)
  | _ -> false

let string_literal (op : I.operation) =
  match I.node op with
  | I.Constant checked -> (
      match checked.T.form with
      | T.Checked_string_literal value -> Some (value, checked.T.source.S.span)
      | _ -> None)
  | _ -> None

let integer_literal (op : I.operation) =
  match I.node op with
  | I.Constant checked -> (
      match checked.T.form with
      | T.Checked_integer_literal n when Z.fits_int n ->
          Some (Z.to_int n, checked.T.source.S.span)
      | _ -> None)
  | _ -> None

let projection_path (op : I.operation) =
  match I.node op with
  | I.Projection path -> Some path
  | _ -> None

let rec ops_equal env left right =
  let left = resolve env left in
  let right = resolve env right in
  match I.node left, I.node right with
  | I.Projection a, I.Projection b -> a = b
  | I.Constant a, I.Constant b -> a.T.form = b.T.form
  | I.Equality_each (a1, a2), I.Equality_each (b1, b2)
  | I.Equality (a1, a2), I.Equality (b1, b2)
  | I.Boolean_and (a1, a2), I.Boolean_and (b1, b2)
  | I.Boolean_or (a1, a2), I.Boolean_or (b1, b2)
  | I.Mask_where (a1, a2), I.Mask_where (b1, b2)
  | I.Membership_each (a1, a2), I.Membership_each (b1, b2)
  | I.Greater_equal (a1, a2), I.Greater_equal (b1, b2) ->
      ops_equal env a1 b1 && ops_equal env a2 b2
  | I.Bool_to_int_each a, I.Bool_to_int_each b
  | I.Sum a, I.Sum b
  | I.Credential_each a, I.Credential_each b
  | I.Lovelace_of a, I.Lovelace_of b -> ops_equal env a b
  | I.Reference a, I.Reference b -> String.equal a b
  | _ -> false

(** [tx.mint.policy = script_info.current_policy] (either order). *)
let as_under_current env (op : I.operation) =
  let op = resolve env op in
  match I.node op with
  | I.Equality_each (left, right) ->
      let left = resolve env left in
      let right = resolve env right in
      (match projection_path left, projection_path right with
       | Some [ "tx"; "mint"; "policy" ],
         Some [ "script_info"; "current_policy" ]
       | Some [ "script_info"; "current_policy" ],
         Some [ "tx"; "mint"; "policy" ] ->
           Some op
       | _ -> None)
  | _ -> None

(** [Sum (Bool_to_int_each mask)] *)
let as_count_of env (op : I.operation) =
  let op = resolve env op in
  match I.node op with
  | I.Sum inner -> (
      match I.node (resolve env inner) with
      | I.Bool_to_int_each mask -> Some (resolve env mask)
      | _ -> None)
  | _ -> None

(** [sum = 1] or [1 = sum], returning the sum operand. *)
let as_equals_one env (op : I.operation) =
  let op = resolve env op in
  match I.node op with
  | I.Equality (left, right) ->
      let left = resolve env left in
      let right = resolve env right in
      if integer_one left then Some right
      else if integer_one right then Some left
      else None
  | _ -> None

(** Input-axis [txid = lit] Equality_each. *)
let as_txid_eq env (op : I.operation) =
  let op = resolve env op in
  match I.node op with
  | I.Equality_each (left, right) ->
      let left = resolve env left in
      let right = resolve env right in
      (match projection_path left, string_literal right with
       | Some [ "tx"; "inputs"; "txid" ], Some lit -> Some lit
       | _ -> (
           match string_literal left, projection_path right with
           | Some lit, Some [ "tx"; "inputs"; "txid" ] -> Some lit
           | _ -> None))
  | _ -> None

(** Input-axis [index = n] Equality_each. *)
let as_index_eq env (op : I.operation) =
  let op = resolve env op in
  match I.node op with
  | I.Equality_each (left, right) ->
      let left = resolve env left in
      let right = resolve env right in
      (match projection_path left, integer_literal right with
       | Some [ "tx"; "inputs"; "index" ], Some lit -> Some lit
       | _ -> (
           match integer_literal left, projection_path right with
           | Some lit, Some [ "tx"; "inputs"; "index" ] -> Some lit
           | _ -> None))
  | _ -> None

(** Conjunction of txid and index equalities (either order). *)
let as_authority_match env (op : I.operation) =
  let op = resolve env op in
  match I.node op with
  | I.Boolean_and (left, right) -> (
      match as_txid_eq env left, as_index_eq env right with
      | Some tx, Some ix -> Some (tx, ix)
      | _ -> (
          match as_index_eq env left, as_txid_eq env right with
          | Some ix, Some tx -> Some (tx, ix)
          | _ -> None))
  | _ -> None

(** Idiom (1): count(authority_match) = 1 *)
let match_authority_once env (op : I.operation) =
  match as_equals_one env op with
  | Some summed -> (
      match as_count_of env summed with
      | Some mask -> (
          match as_authority_match env mask with
          | Some ((raw_txid, span), (index, _)) ->
              Some (raw_txid, index, span, op)
          | None -> None)
      | None -> None)
  | None -> None

(** [Sum (Mask_where (tx.mint.quantity, mask))] *)
let as_masked_quantity_sum env (op : I.operation) =
  let op = resolve env op in
  match I.node op with
  | I.Sum inner -> (
      match I.node (resolve env inner) with
      | I.Mask_where (source, mask) ->
          let source = resolve env source in
          let mask = resolve env mask in
          (match projection_path source with
           | Some [ "tx"; "mint"; "quantity" ] -> Some mask
           | _ -> None)
      | _ -> None)
  | _ -> None

(** Idiom (2): count(under_current) = 1 AND sum(quantity where under_current) = 1 *)
let match_mint_exactly_one env (op : I.operation) =
  let op = resolve env op in
  match I.node op with
  | I.Boolean_and (left, right) ->
      let try_pair a b =
        match as_equals_one env a, as_equals_one env b with
        | Some sum_a, Some sum_b -> (
            match as_count_of env sum_a, as_masked_quantity_sum env sum_b with
            | Some mask_count, Some mask_qty
              when ops_equal env mask_count mask_qty -> (
                match as_under_current env mask_count with
                | Some _ -> Some op
                | None -> None)
            | _ -> (
                match as_masked_quantity_sum env sum_a, as_count_of env sum_b with
                | Some mask_qty, Some mask_count
                  when ops_equal env mask_count mask_qty -> (
                    match as_under_current env mask_count with
                    | Some _ -> Some op
                    | None -> None)
                | _ -> None))
        | _ -> None
      in
      (match try_pair left right with
       | Some _ as ok -> ok
       | None -> try_pair right left)
  | _ -> None

let unsupported op message =
  make_error "KARD-E2620" (I.span op) message

(** Fuse the require predicate; every node of a matched idiom is consumed. *)
let rec fuse env (op : I.operation) : (fused, T.error) result =
  match match_authority_once env op with
  | Some (raw_txid, index, span, _) -> (
      match Hex_literal.decode_txid ~span raw_txid with
      | Error _ as e -> e
      | Ok tx_id -> Ok (Authority_once { tx_id; index; span }))
  | None -> (
      match match_mint_exactly_one env op with
      | Some matched -> Ok (Mint_exactly_one { span = I.span matched })
      | None -> (
          match I.node (resolve env op) with
          | I.Boolean_and (left, right) -> (
              match fuse env left, fuse env right with
              | Ok a, Ok b -> Ok (Both (a, b))
              | Error e, _ | _, Error e -> Error e)
          | _ ->
              unsupported op
                "array-live fusion: unsupported or incomplete predicate \
                 idiom at this node"))

let collect_authority fused =
  let rec loop = function
    | Authority_once a -> [ a ]
    | Mint_exactly_one _ -> []
    | Both (a, b) -> loop a @ loop b
  in
  loop fused

let collect_mint fused =
  let rec loop = function
    | Mint_exactly_one m -> [ m ]
    | Authority_once _ -> []
    | Both (a, b) -> loop a @ loop b
  in
  loop fused

let fuse_plan (plan : I.plan) =
  let env = let_env plan in
  match I.node (I.root plan) with
  | I.Require (_message, predicate) -> fuse env predicate
  | _ ->
      make_error "KARD-E2621" (I.span (I.root plan))
        "array-live fusion requires a Require root"

let classify_program_staged ?(guard_id = "karda-array-live") ?maximum
    (program : S.program) : (classify_ok, T.error * lower_stage) result =
  classify_invocations := !classify_invocations + 1;
  match T.minting_array_schema ~guard_id ?maximum () with
  | Error schema ->
      Error
        ( { T.code = schema.code;
            span = program_span program;
            message = schema.message },
          `Typing )
  | Ok schema -> (
      match T.check_program ~schema program with
      | Error error -> Error (error, `Typing)
      | Ok source_checked -> (
          (* M36: refuse parsed-but-unlowerable forms with a precise named
             diagnostic before the lowerer runs, so `&/`, `|/`, and `lookup`
             never surface as a late KARD-E2213 from [Array_ir.lower]. *)
          match I.audit_lowerable source_checked with
          | Error error -> Error (error, `Typing)
          | Ok () -> (
              match I.lower_program source_checked with
              | Error error -> Error (error, `Lowering)
              | Ok array_plan -> (
                  match fuse_plan array_plan with
                  | Error error -> Error (error, `Lowering)
                  | Ok fused -> Ok { source_checked; array_plan; fused }))))

let plan_of_classify ~path ~source ~guard_id ?maximum (ok : classify_ok) : plan
    =
  {
    path;
    source;
    guard_id;
    maximum;
    source_checked = ok.source_checked;
    array_plan = ok.array_plan;
    fused = ok.fused;
  }

(** Staged lower on an already-parsed program — one semantic pass (FL-W2). *)
let lower_program_staged ~path ~guard_id ?maximum ~source (program : S.program)
    : staged_result =
  match classify_program_staged ~guard_id ?maximum program with
  | Ok ok -> Ok (plan_of_classify ~path ~source ~guard_id ?maximum ok)
  | Error (error, stage) -> Error (error, stage)

(** [true] when minting-array schema check, {!Array_ir.lower_program}, and
    idiom fuse all succeed. Authority-only programs qualify; unrelated scalars
    do not. Shares {!classify_program_staged} — no duplicate semantic pass. *)
let recognises_program ?(guard_id = "karda-array-live") ?maximum
    (program : S.program) =
  match classify_program_staged ~guard_id ?maximum program with
  | Ok _ -> true
  | Error _ -> false

let lower_source_staged ~path ~guard_id ?maximum source : staged_result =
  if !surface_compile_array_route then
    invalid_arg
      "FL-W2: Surface array route must not call Array_live_impl.lower_source_staged";
  match S.parse source with
  | Error parse ->
      Error
        ( { T.code = "KARD-E2000"; span = parse.span; message = parse.message },
          `Parser )
  | Ok syntax -> lower_program_staged ~path ~guard_id ?maximum ~source syntax

(** Public helper: same as {!lower_source_staged} but erases the stage. *)
let lower_source ~path ~guard_id ?maximum source =
  match lower_source_staged ~path ~guard_id ?maximum source with
  | Ok plan -> Ok plan
  | Error (error, _) -> Error error

let optional_host_int ~span ~label = function
  | None -> Ok None
  | Some value when Z.sign value < 0 ->
      make_error "KARD-E2625" span
        (Printf.sprintf "%s must be non-negative, got %s" label
           (Z.to_string value))
  | Some value when not (Z.fits_int value) ->
      make_error "KARD-E2625" span
        (Printf.sprintf "%s is outside the host integer domain" label)
  | Some value -> Ok (Some (Z.to_int value))

(** Build fragments. [F.error] stays in the fragment domain until mapped at
    this boundary; fusion shape failures are [Typed.error] directly. *)
let compile_fused ~path ~maximum ~require_message ~require_span fused :
    (F.fragment, T.error) result =
  let of_fragment = function
    | Error (e : F.error) ->
        make_error "KARD-E2622" require_span (F.error_message e)
    | Ok fragment -> Ok fragment
  in
  match optional_host_int ~span:require_span ~label:"array-live walk bound"
          maximum
  with
  | Error _ as e -> e
  | Ok max_walk -> (
      (* Explicit teaching bounds retain their source-owned contract. The
         enrolled unannotated route always selects the sealed profile. *)
      let mint_fragment = match max_walk with
        | None -> E.minting_exactly_one_token ~bounds:E.bounds
        | Some n -> F.minting_exactly_one_token ~max_policies:n
            ?ti_fields_var:None ?fail_term:None
      in
      let authority_fragment = match max_walk with
        | None -> E.minting_authority_input_spent ~bounds:E.bounds
        | Some n -> F.minting_authority_input_spent ~max_inputs:n
            ?ti_fields_var:None ?fail_term:None
      in
      match F.scope "karda-array-live" with
      | Error e -> of_fragment (Error e)
      | Ok scope -> (
          match
            F.unit_success ~scope ~site:(site ~path "require" require_span)
          with
          | Error e -> of_fragment (Error e)
          | Ok success -> (
              let authorities = collect_authority fused in
              let mints = collect_mint fused in
              match authorities, mints with
              | [ auth ], [ mint ] ->
                  of_fragment
                    (match
                       mint_fragment ~scope ~context_var:"ctx"

                         ~site:(site ~path "mint-under-current" mint.span)
                         ~reject:require_message ~success
                     with
                     | Error _ as e -> e
                     | Ok with_mint ->
                         authority_fragment ~scope
                           ~context_var:"ctx"
                           ~tx_id:(Bytes.of_string auth.tx_id)
                           ~index:auth.index
                           ~site:(site ~path "authority-once" auth.span)
                           ~reject:require_message ~success:with_mint)
              | [], [ mint ] ->
                  of_fragment
                    (mint_fragment ~scope ~context_var:"ctx"

                       ~site:(site ~path "mint-under-current" mint.span)
                       ~reject:require_message ~success)
              | [ auth ], [] ->
                  of_fragment
                    (authority_fragment ~scope ~context_var:"ctx"
                       ~tx_id:(Bytes.of_string auth.tx_id) ~index:auth.index

                       ~site:(site ~path "authority-once" auth.span)
                       ~reject:require_message ~success)
              | _ ->
                  make_error "KARD-E2620" require_span
                    "array-live fusion: expected at most one authority-once \
                     and one mint-exactly-one idiom in the require predicate")))

let compile_with ?requested_optimization ?(output_file : string option) (plan : plan) =
  let output_file =
    Option.value output_file ~default:(plan.path ^ ".uplc")
  in
  let fused = plan.fused in
  match I.node (I.root plan.array_plan) with
  | I.Require (require_message, _) -> (
      match
        compile_fused ~path:plan.path ~maximum:plan.maximum ~require_message
          ~require_span:(I.span (I.root plan.array_plan))
          fused
      with
      | Error _ as e -> e
      | Ok fragment ->
          (* Lane 67 (ruling 18, D2): the fused guard proves the TxInfo
             envelope and the Minting payload (currency kind) in its own
             walk. The mint/authority legs read TxInfo fields and the
             currency through raw walks, so without it a malformed
             envelope or currency faulted builtins instead of the named
             check, and long/tagged envelopes accepted. The fused gate is
             unconditional; this route refuses [--unchecked] outright, so
             the route contract is unchanged. *)
          let cps_program =
            Cps_builder.program ~name:"karda-array-live" ~params:[ "ctx" ]
              ~body:(F.term ~payload:true fragment) ()
          in
          (match F.to_source_map_locs ~output_file fragment with
           | Error e ->
               make_error "KARD-E2622" (I.span (I.root plan.array_plan))
                 (F.error_message e)
           | Ok source_map_locs ->
               let input =
                 {
                   Backend_input.program = cps_program;
                   source_files =
                     [ { path = plan.path; content = Some plan.source } ];
                   field_strategy = Backend_input.No_fields;
                   language_id = "karda";
                   language_version = "0.0.0";
                   purpose = Some Cabol_kernel.Script_context.Minting;
                   source_map_locs = Some { source_map_locs with use_locs = []; use_site_names = [] };
                 }
               in
               let config =
                 let c = Backend_config.default () in
                 {
                   c with
                   language_id = "karda";
                   language_version = "0.0.0";
                   compiler_version = "karda-array-live";
                   deterministic_seed = "karda-array-live";
                   residual_mode = Some Arts.Residual;
                   emit_source_map = true;
                 }
               in
               let outcome = Compile.compile_from_cps ?requested_optimization config input in
               (match outcome.artifacts with
                | None ->
                    let message =
                      String.concat "; "
                        (List.map Cabol_backend.Diagnostic.to_string
                           outcome.diagnostics)
                    in
                    make_error "KARD-E2623" (I.span (I.root plan.array_plan))
                      (if message = "" then
                         "array-live backend produced no artifact"
                       else message)
                | Some artifact -> Ok { plan; cps_program; input; artifact })))
  | _ ->
      make_error "KARD-E2621" (I.span (I.root plan.array_plan))
        "array-live fusion requires a Require root"

let compile ?output_file __p1 =
  compile_with ?output_file __p1

let array_plan (plan : plan) = plan.array_plan
let checked_program (plan : plan) = plan.source_checked
let source (plan : plan) = plan.source
let path (plan : plan) = plan.path
let artifact compiled = compiled.artifact
let plan compiled = compiled.plan

(** True when Family_policy does not own the source (anti-specialization). *)
let family_policy_declines source =
  match S.parse source with
  | Error _ -> true
  | Ok program -> Family_policy.recognise program = None
